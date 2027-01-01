import 'package:drift/drift.dart' show DatabaseConnection, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oila_moliya/data/database.dart';
import 'package:oila_moliya/data/recurring_math.dart';
import 'package:oila_moliya/notify/recurring_reminders.dart';

import 'database_test.dart' show openTestDb;
import 'sync_db_test.dart' show openDb, pass;

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  group('due days', () {
    test('a monthly payment on the 31st falls on the last day of shorter '
        'months and comes back to the 31st', () {
      final start = DateTime(2027, 1, 31);
      expect(
        [
          for (var n = 0; n < 4; n++)
            occurrenceDate(start, Frequency.monthly, n),
        ],
        [
          DateTime(2027, 1, 31),
          DateTime(2027, 2, 28),
          DateTime(2027, 3, 31),
          DateTime(2027, 4, 30),
        ],
      );
      // Across the new year.
      expect(
        occurrenceDate(DateTime(2026, 11, 5), Frequency.monthly, 3),
        DateTime(2027, 2, 5),
      );
    });

    test('weekly is every 7 days and yearly keeps the day (29 February '
        'falls on the 28th in other years)', () {
      expect(
        occurrenceDate(DateTime(2026, 12, 28), Frequency.weekly, 2),
        DateTime(2027, 1, 11),
      );
      expect(
        occurrenceDate(DateTime(2028, 2, 29), Frequency.yearly, 1),
        DateTime(2029, 2, 28),
      );
      expect(
        occurrenceDate(DateTime(2028, 2, 29), Frequency.yearly, 4),
        DateTime(2032, 2, 29),
      );
    });
  });

  group('on one phone', () {
    late AppDatabase db;
    late Account cash;
    late String tutorId;
    setUp(() async {
      db = openTestDb();
      cash = (await db.watchAccountBalances().first).single.account;
      await db.saveAccount(
        name: 'Naqd pul',
        type: AccountType.cash,
        currencyId: cash.currencyId,
        openingBalance: 3000000,
        id: cash.id,
      );
      final school = (await db.watchCategories().first).firstWhere(
        (c) => c.name == 'Maktab',
      );
      tutorId = await db.saveCategory(
        name: 'Repetitor',
        kind: EntryType.expense,
        icon: 'school',
        color: school.color,
        parentId: school.id,
      );
    });
    tearDown(() => db.close());

    Future<int> balance() async =>
        (await db.watchAccountBalances().first).single.balance;

    Future<RecurringStatus> status(DateTime today) async => recurringStatus(
      (await db.watchRecurrings().first).single,
      await db.watchRecurringEntryIds().first,
      today,
    );

    test('nothing is added by itself: a due payment waits, one tap adds it '
        'with the changed amount, and a skip moves no money', () async {
      await db.saveRecurring(
        type: EntryType.expense,
        frequency: Frequency.monthly,
        amount: 600000,
        accountId: cash.id,
        categoryId: tutorId,
        startDate: DateTime(2026, 12, 5),
        note: 'Ingliz tili',
      );
      // On 10 January the December and January payments wait.
      var s = await status(DateTime(2027, 1, 10, 18));
      expect(s.due, [DateTime(2026, 12, 5), DateTime(2027, 1, 5)]);
      expect(s.next, DateTime(2027, 2, 5));
      expect(await balance(), 3000000);

      await db.addDuePayment(s.plan, s.due.first);
      await db.addDuePayment(s.plan, s.due.last, amount: 650000);
      expect(await balance(), 3000000 - 600000 - 650000);
      final entries = await db.watchEntries().first;
      expect(entries, hasLength(2));
      expect(entries.map((e) => e.recurringId).toSet(), {s.plan.id});
      expect(entries.map((e) => e.categoryId).toSet(), {tutorId});
      expect(entries.first.note, 'Ingliz tili');
      s = await status(DateTime(2027, 1, 10));
      expect(s.isDue, isFalse);

      // Adding the same day again changes that one entry.
      await db.addDuePayment(s.plan, DateTime(2027, 1, 5), amount: 700000);
      expect(await db.watchEntries().first, hasLength(2));
      expect(await balance(), 3000000 - 600000 - 700000);

      // February is skipped: no money moves and it is no longer due.
      await db.skipDuePayment(s.plan, DateTime(2027, 2, 5));
      s = await status(DateTime(2027, 2, 20));
      expect(s.isDue, isFalse);
      expect(s.next, DateTime(2027, 3, 5));
      expect(await balance(), 3000000 - 600000 - 700000);
    });

    test('a deleted payment stays handled, and stopping the plan keeps what '
        'was added', () async {
      final id = await db.saveRecurring(
        type: EntryType.expense,
        frequency: Frequency.weekly,
        amount: 50000,
        accountId: cash.id,
        categoryId: tutorId,
        startDate: DateTime(2027, 1, 1),
      );
      var s = await status(DateTime(2027, 1, 1));
      final entryId = await db.addDuePayment(s.plan, DateTime(2027, 1, 1));
      expect(entryId, occurrenceId(id, DateTime(2027, 1, 1)));
      await db.deleteEntry(entryId);
      s = await status(DateTime(2027, 1, 3));
      expect(s.isDue, isFalse);
      await db.addDuePayment(s.plan, DateTime(2027, 1, 1));
      expect(await balance(), 3000000 - 50000);

      await db.deleteRecurring(id);
      expect(await db.watchRecurrings().first, isEmpty);
      expect(await db.watchEntries().first, hasLength(1));
    });

    test('a changed amount counts from then on; past entries stay', () async {
      final id = await db.saveRecurring(
        type: EntryType.expense,
        frequency: Frequency.monthly,
        amount: 600000,
        accountId: cash.id,
        categoryId: tutorId,
        startDate: DateTime(2027, 1, 5),
      );
      var s = await status(DateTime(2027, 1, 5));
      await db.addDuePayment(s.plan, DateTime(2027, 1, 5));
      await db.saveRecurring(
        id: id,
        type: EntryType.expense,
        frequency: Frequency.monthly,
        amount: 700000,
        accountId: cash.id,
        categoryId: tutorId,
        startDate: s.plan.startDate,
      );
      s = await status(DateTime(2027, 2, 5));
      expect(s.due, [DateTime(2027, 2, 5)]);
      expect(s.plan.amount, 700000);
      expect((await db.watchEntries().first).single.amount, 600000);
    });

    test('income and transfers repeat too', () async {
      final savings = await db.saveAccount(
        name: 'Jamgʻarma',
        type: AccountType.savings,
        currencyId: cash.currencyId,
        openingBalance: 0,
      );
      final salary = (await db.watchCategories().first).firstWhere(
        (c) => c.kind == 'income',
      );
      await db.saveRecurring(
        type: EntryType.income,
        frequency: Frequency.monthly,
        amount: 8000000,
        accountId: cash.id,
        categoryId: salary.id,
        startDate: DateTime(2027, 1, 10),
      );
      await db.saveRecurring(
        type: EntryType.transfer,
        frequency: Frequency.monthly,
        amount: 1000000,
        accountId: cash.id,
        toAccountId: savings,
        startDate: DateTime(2027, 1, 10),
      );
      final all = recurringStatuses(
        await db.watchRecurrings().first,
        await db.watchRecurringEntryIds().first,
        DateTime(2027, 1, 10),
      );
      for (final s in all) {
        await db.addDuePayment(s.plan, s.due.single);
      }
      final balances = {
        for (final a in await db.watchAccountBalances().first)
          a.account.id: a.balance,
      };
      expect(balances[cash.id], 3000000 + 8000000 - 1000000);
      expect(balances[savings], 1000000);
    });
  });

  test('a payment set up on one phone is added once, whichever phone adds '
      'it', () async {
    final tom = openDb('tom');
    final wife = openDb('wife');
    addTearDown(tom.close);
    addTearDown(wife.close);
    await pass(tom, wife, 'tom');
    final cash = (await tom.watchAccountBalances().first).single.account;
    final food = (await tom.watchCategories().first).first;
    await tom.saveRecurring(
      type: EntryType.expense,
      frequency: Frequency.monthly,
      amount: 300000,
      accountId: cash.id,
      categoryId: food.id,
      startDate: DateTime(2027, 1, 5),
    );
    final kinds = {for (final c in await tom.dirtyRecords()) c.kind};
    expect(kinds, contains(kindRecurring));
    await pass(tom, wife, 'tom');
    final plan = (await wife.watchRecurrings().first).single;
    expect(plan.createdBy, 'tom');

    // Both phones add January's payment before they sync.
    await tom.addDuePayment(plan, DateTime(2027, 1, 5));
    await wife.addDuePayment(plan, DateTime(2027, 1, 5), amount: 320000);
    await pass(wife, tom, 'wife');
    await pass(tom, wife, 'tom');
    final onTom = await tom.watchEntries().first;
    final onWife = await wife.watchEntries().first;
    expect(onTom, hasLength(1));
    expect(onWife, hasLength(1));
    expect(onTom.single.id, onWife.single.id);

    // A skip on one phone is known on the other.
    await wife.skipDuePayment(plan, DateTime(2027, 2, 5));
    await pass(wife, tom, 'wife');
    final s = recurringStatus(
      plan,
      await tom.watchRecurringEntryIds().first,
      DateTime(2027, 2, 6),
    );
    expect(s.isDue, isFalse);
  });

  group('reminders', () {
    Recurring plan(String by, DateTime start) => Recurring(
      id: 'p1',
      type: 'expense',
      frequency: 'monthly',
      amount: 100,
      currencyId: 'uzs',
      accountId: 'cash',
      startDate: start,
      note: '',
      createdBy: by,
      createdAt: start,
      updatedAt: start,
      deleted: false,
      dirty: false,
    );

    test('only the person who set it up gets them, at 9:00 on the next due '
        'days, and not for a day already added', () {
      final now = DateTime(2027, 1, 5, 8);
      final mine = recurringStatus(plan('tom', DateTime(2027, 1, 5)), {}, now);
      final theirs = recurringStatus(
        plan('wife', DateTime(2027, 1, 5)),
        {},
        now,
      );
      final list = RecurringReminders.plan(
        [mine, theirs],
        (r) => r.plan.createdBy == 'tom',
        (r) => 'x',
        now,
      );
      expect(list.map((r) => r.at), [
        DateTime(2027, 1, 5, 9),
        DateTime(2027, 2, 5, 9),
        DateTime(2027, 3, 5, 9),
      ]);

      // Added before 9:00: today's reminder goes.
      final added = recurringStatus(plan('tom', DateTime(2027, 1, 5)), {
        occurrenceId('p1', DateTime(2027, 1, 5)),
      }, now);
      expect(
        RecurringReminders.plan([added], (_) => true, (r) => 'x', now).first.at,
        DateTime(2027, 2, 5, 9),
      );

      // After 9:00 today's is past; the next ones are set.
      expect(
        RecurringReminders.plan(
          [mine],
          (_) => true,
          (r) => 'x',
          DateTime(2027, 1, 5, 10),
        ).first.at,
        DateTime(2027, 2, 5, 9),
      );
    });
  });

  test('a phone on the last version keeps its data and fetches everything '
      'again', () async {
    final old = AppDatabase(
      DatabaseConnection(
        NativeDatabase.memory(
          setup: (raw) {
            raw.execute('''
CREATE TABLE currencies (id TEXT NOT NULL PRIMARY KEY, code TEXT NOT NULL, name TEXT NOT NULL,
  symbol TEXT NOT NULL, decimals INTEGER NOT NULL DEFAULT 0, sort_order INTEGER NOT NULL DEFAULT 0,
  updated_at INTEGER NOT NULL, deleted INTEGER NOT NULL DEFAULT 0,
  dirty INTEGER NOT NULL DEFAULT 1);
CREATE TABLE accounts (id TEXT NOT NULL PRIMARY KEY, name TEXT NOT NULL, type TEXT NOT NULL,
  currency_id TEXT NOT NULL, opening_balance INTEGER NOT NULL DEFAULT 0,
  archived INTEGER NOT NULL DEFAULT 0, sort_order INTEGER NOT NULL DEFAULT 0,
  created_at INTEGER NOT NULL, updated_at INTEGER NOT NULL, deleted INTEGER NOT NULL DEFAULT 0,
  dirty INTEGER NOT NULL DEFAULT 1, owner_user_id TEXT NULL);
CREATE TABLE categories (id TEXT NOT NULL PRIMARY KEY, name TEXT NOT NULL, kind TEXT NOT NULL,
  icon TEXT NOT NULL, color INTEGER NOT NULL, hidden INTEGER NOT NULL DEFAULT 0,
  sort_order INTEGER NOT NULL DEFAULT 0, updated_at INTEGER NOT NULL,
  deleted INTEGER NOT NULL DEFAULT 0, dirty INTEGER NOT NULL DEFAULT 1, parent_id TEXT NULL);
CREATE TABLE entries (id TEXT NOT NULL PRIMARY KEY, type TEXT NOT NULL, amount INTEGER NOT NULL,
  currency_id TEXT NOT NULL, account_id TEXT NOT NULL, category_id TEXT NULL,
  to_account_id TEXT NULL, to_amount INTEGER NULL, date INTEGER NOT NULL,
  note TEXT NOT NULL DEFAULT '', created_by TEXT NOT NULL DEFAULT '',
  created_at INTEGER NOT NULL, updated_at INTEGER NOT NULL, deleted INTEGER NOT NULL DEFAULT 0,
  dirty INTEGER NOT NULL DEFAULT 1, debt_id TEXT NULL);
CREATE TABLE debts (id TEXT NOT NULL PRIMARY KEY, direction TEXT NOT NULL, person_name TEXT NOT NULL,
  amount INTEGER NOT NULL, currency_id TEXT NOT NULL, date INTEGER NOT NULL, due_date INTEGER NULL,
  note TEXT NOT NULL DEFAULT '', created_by TEXT NOT NULL DEFAULT '', created_at INTEGER NOT NULL,
  updated_at INTEGER NOT NULL, deleted INTEGER NOT NULL DEFAULT 0, dirty INTEGER NOT NULL DEFAULT 1);
CREATE TABLE budgets (id TEXT NOT NULL PRIMARY KEY, category_id TEXT NOT NULL, month TEXT NOT NULL,
  amount INTEGER NOT NULL, currency_id TEXT NOT NULL, updated_at INTEGER NOT NULL,
  deleted INTEGER NOT NULL DEFAULT 0, dirty INTEGER NOT NULL DEFAULT 1);
CREATE TABLE goals (id TEXT NOT NULL PRIMARY KEY, name TEXT NOT NULL, target INTEGER NOT NULL,
  currency_id TEXT NOT NULL, account_id TEXT NOT NULL, target_date INTEGER NULL,
  sort_order INTEGER NOT NULL DEFAULT 0, created_at INTEGER NOT NULL, updated_at INTEGER NOT NULL,
  deleted INTEGER NOT NULL DEFAULT 0, dirty INTEGER NOT NULL DEFAULT 1);
CREATE TABLE rates (id TEXT NOT NULL PRIMARY KEY, currency_id TEXT NOT NULL, month TEXT NOT NULL,
  rate TEXT NOT NULL, base_currency_id TEXT NOT NULL, entered_by TEXT NOT NULL DEFAULT '',
  updated_at INTEGER NOT NULL, deleted INTEGER NOT NULL DEFAULT 0, dirty INTEGER NOT NULL DEFAULT 1);
CREATE TABLE settings ("key" TEXT NOT NULL PRIMARY KEY, value TEXT NOT NULL);
INSERT INTO currencies VALUES ('uzs','UZS','soʻm','soʻm',0,0,1766000000,0,0);
INSERT INTO accounts VALUES ('cash','Naqd pul','cash','uzs',250000,0,0,1766000000,1766000000,0,0,NULL);
INSERT INTO categories VALUES ('food','Oziq-ovqat','expense','food',4279410000,0,0,1766000000,0,0,NULL);
INSERT INTO entries VALUES ('e1','expense',45000,'uzs','cash','food',NULL,NULL,1766000000,'',
  'tom',1766000000,1766000000,0,0,NULL);
INSERT INTO settings VALUES ('main_currency','uzs');
INSERT INTO settings VALUES ('sync_since','91');
PRAGMA user_version = 6;
''');
          },
        ),
        closeStreamsSynchronously: true,
      ),
      currentUser: () => 'tom',
    );
    addTearDown(old.close);
    expect((await old.watchAccountBalances().first).single.balance, 205000);
    expect(await old.watchRecurrings().first, isEmpty);
    expect(await old.getSetting(settingSyncSince), '0');
    expect((await old.watchEntries().first).single.recurringId, isNull);
    final id = await old.saveRecurring(
      type: EntryType.expense,
      frequency: Frequency.yearly,
      amount: 900000,
      accountId: 'cash',
      categoryId: 'food',
      startDate: DateTime(2027, 3, 1),
    );
    expect((await old.watchRecurrings().first).single.id, id);
  });
}
