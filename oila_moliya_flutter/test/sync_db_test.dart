import 'package:drift/drift.dart' show DatabaseConnection, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oila_moliya/data/database.dart';

AppDatabase openDb(String user) => AppDatabase(
  DatabaseConnection(NativeDatabase.memory(), closeStreamsSynchronously: true),
  currentUser: () => user,
);

/// Sends everything [from] has not sent yet to [to], the way the server
/// passes records between phones (the server sets who made each entry).
Future<void> pass(AppDatabase from, AppDatabase to, String fromUser) async {
  final changes = await from.dirtyRecords(limit: 1000);
  await to.applyRemote([
    for (final c in changes)
      RemoteRecord(
        kind: c.kind,
        id: c.id,
        data: c.data,
        deleted: c.deleted,
        updatedAt: c.updatedAt,
        createdBy:
            c.kind == kindEntry || c.kind == kindDebt || c.kind == kindRecurring
            ? fromUser
            : null,
      ),
  ]);
  await from.markSent(changes);
}

void main() {
  // Two phones in one test: two databases on purpose.
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  test(
    'a phone updated from stage 2 keeps its records and sends them all',
    () async {
      // The stage 2 database (schema 1), with one entry, then opened by the
      // new app.
      final db = AppDatabase(
        DatabaseConnection(
          NativeDatabase.memory(
            setup: (raw) {
              raw.execute('''
CREATE TABLE currencies (id TEXT NOT NULL PRIMARY KEY, code TEXT NOT NULL, name TEXT NOT NULL,
  symbol TEXT NOT NULL, decimals INTEGER NOT NULL DEFAULT 0, sort_order INTEGER NOT NULL DEFAULT 0,
  updated_at INTEGER NOT NULL, deleted INTEGER NOT NULL DEFAULT 0);
CREATE TABLE accounts (id TEXT NOT NULL PRIMARY KEY, name TEXT NOT NULL, type TEXT NOT NULL,
  currency_id TEXT NOT NULL, opening_balance INTEGER NOT NULL DEFAULT 0,
  archived INTEGER NOT NULL DEFAULT 0, sort_order INTEGER NOT NULL DEFAULT 0,
  created_at INTEGER NOT NULL, updated_at INTEGER NOT NULL, deleted INTEGER NOT NULL DEFAULT 0);
CREATE TABLE categories (id TEXT NOT NULL PRIMARY KEY, name TEXT NOT NULL, kind TEXT NOT NULL,
  icon TEXT NOT NULL, color INTEGER NOT NULL, hidden INTEGER NOT NULL DEFAULT 0,
  sort_order INTEGER NOT NULL DEFAULT 0, updated_at INTEGER NOT NULL,
  deleted INTEGER NOT NULL DEFAULT 0);
CREATE TABLE entries (id TEXT NOT NULL PRIMARY KEY, type TEXT NOT NULL, amount INTEGER NOT NULL,
  currency_id TEXT NOT NULL, account_id TEXT NOT NULL, category_id TEXT NULL,
  to_account_id TEXT NULL, to_amount INTEGER NULL, date INTEGER NOT NULL,
  note TEXT NOT NULL DEFAULT '', created_by TEXT NOT NULL DEFAULT '',
  created_at INTEGER NOT NULL, updated_at INTEGER NOT NULL, deleted INTEGER NOT NULL DEFAULT 0);
CREATE TABLE settings ("key" TEXT NOT NULL PRIMARY KEY, value TEXT NOT NULL);
INSERT INTO currencies VALUES ('uzs','UZS','soʻm','soʻm',0,0,1766000000,0);
INSERT INTO accounts VALUES ('cash','Naqd pul','cash','uzs',250000,0,0,1766000000,1766000000,0);
INSERT INTO categories VALUES ('food','Oziq-ovqat','expense','food',4279410000,0,0,1766000000,0);
INSERT INTO entries VALUES ('e1','expense',45000,'uzs','cash','food',NULL,NULL,1766000000,'',
  'tom',1766000000,1766000000,0);
INSERT INTO settings VALUES ('main_currency','uzs');
PRAGMA user_version = 1;
''');
            },
          ),
          closeStreamsSynchronously: true,
        ),
        currentUser: () => 'tom',
      );
      addTearDown(db.close);
      final accounts = await db.watchAccountBalances().first;
      expect(accounts.single.balance, 250000 - 45000);
      expect(accounts.single.account.ownerUserId, isNull);
      final dirty = await db.dirtyRecords();
      expect(
        {for (final c in dirty) c.id},
        {'uzs', 'cash', 'food', 'e1'},
      );
      // Setup goes before entries, so the server knows the account.
      expect(dirty.last.kind, kindEntry);
      expect(dirty.last.data['createdBy'], 'tom');
      expect(dirty.last.data.containsKey('dirty'), isFalse);
    },
  );

  test(
    'two phones see each other\'s entries through the same records',
    () async {
      final tom = openDb('tom');
      final child = openDb('child');
      addTearDown(tom.close);
      addTearDown(child.close);
      // Joining empties the second phone; the family's records arrive.
      await child.wipeAll();
      await pass(tom, child, 'tom');
      expect(await tom.dirtyRecords(), isEmpty);

      final cash = (await child.watchAccountBalances().first).single.account;
      final food = (await child.watchCategories().first).first;
      await child.saveEntry(
        type: EntryType.expense,
        amount: 12000,
        accountId: cash.id,
        categoryId: food.id,
        date: DateTime(2026, 12, 24),
      );
      await pass(child, tom, 'child');
      final onTom = await tom.watchEntries().first;
      expect(onTom.single.amount, 12000);
      expect(onTom.single.createdBy, 'child');
      expect(onTom.single.dirty, isFalse);
      expect((await tom.watchAccountBalances().first).single.balance, -12000);
    },
  );

  test('a later change on the phone is kept over an older one from the '
      'server', () async {
    final db = openDb('tom');
    addTearDown(db.close);
    final cash = (await db.watchAccountBalances().first).single.account;
    final food = (await db.watchCategories().first).first;
    final id = await db.saveEntry(
      type: EntryType.expense,
      amount: 5000,
      accountId: cash.id,
      categoryId: food.id,
      date: DateTime(2026, 12, 24),
    );
    final mine = (await db.dirtyRecords()).firstWhere((c) => c.id == id);
    await db.applyRemote([
      RemoteRecord(
        kind: kindEntry,
        id: id,
        data: {...mine.data, 'amount': 1},
        deleted: false,
        updatedAt: mine.updatedAt.subtract(const Duration(hours: 1)),
        createdBy: 'tom',
      ),
    ]);
    expect((await db.watchEntries().first).single.amount, 5000);

    // A newer server copy wins.
    await db.applyRemote([
      RemoteRecord(
        kind: kindEntry,
        id: id,
        data: {...mine.data, 'amount': 7000},
        deleted: false,
        updatedAt: mine.updatedAt.add(const Duration(hours: 1)),
        createdBy: 'tom',
      ),
    ]);
    final e = (await db.watchEntries().first).single;
    expect(e.amount, 7000);
    expect(e.dirty, isFalse);
  });

  test('dropping synced records keeps changes not yet sent', () async {
    final db = openDb('tom');
    addTearDown(db.close);
    await db.markSent(await db.dirtyRecords(limit: 1000));
    final cash = (await db.watchAccountBalances().first).single.account;
    final food = (await db.watchCategories().first).first;
    await db.saveEntry(
      type: EntryType.expense,
      amount: 3000,
      accountId: cash.id,
      categoryId: food.id,
      date: DateTime(2026, 12, 24),
    );
    await db.dropSynced();
    expect(await db.watchAccountBalances().first, isEmpty);
    expect((await db.watchEntries().first).single.amount, 3000);
    expect(await db.entryCount(), 1);
  });

  test(
    'an entry the Telegram bot made arrives whole and knows its source',
    () async {
      final db = openDb('u1');
      addTearDown(db.close);
      final t = DateTime.utc(2027, 1, 2, 4);
      await db.applyRemote([
        RemoteRecord(
          kind: kindEntry,
          id: 'bot-1',
          data: {
            'id': 'bot-1',
            'type': 'expense',
            'amount': 50000,
            'currencyId': 'uzs',
            'accountId': 'cash',
            'categoryId': 'c1',
            'toAccountId': null,
            'toAmount': null,
            'debtId': null,
            'recurringId': null,
            'date': DateTime.utc(2027, 1, 1, 19).millisecondsSinceEpoch,
            'note': 'bozor',
            'createdBy': 'u1',
            'createdAt': t.millisecondsSinceEpoch,
            'source': 'telegram',
          },
          deleted: false,
          updatedAt: t,
          createdBy: 'u1',
        ),
      ]);
      final e = await (db.select(
        db.entries,
      )..where((e) => e.id.equals('bot-1'))).getSingle();
      expect(e.amount, 50000);
      expect(e.source, 'telegram');
      expect(e.note, 'bozor');
    },
  );
}
