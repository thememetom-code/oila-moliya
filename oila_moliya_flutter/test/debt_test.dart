import 'package:drift/drift.dart' show DatabaseConnection, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oila_moliya/data/database.dart';
import 'package:oila_moliya/data/debt_math.dart';

import 'database_test.dart' show openTestDb;
import 'sync_db_test.dart' show openDb, pass;

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  late AppDatabase db;
  late Account cash;
  late String uzs;
  setUp(() async {
    db = openTestDb();
    cash = (await db.watchAccountBalances().first).single.account;
    uzs = cash.currencyId;
    await db.saveAccount(
      name: 'Naqd pul',
      type: AccountType.cash,
      currencyId: uzs,
      openingBalance: 2000000,
      id: cash.id,
    );
  });
  tearDown(() => db.close());

  Future<int> balance([String? id]) async =>
      (await db.watchAccountBalances().first)
          .firstWhere((a) => a.account.id == (id ?? cash.id))
          .balance;

  Future<List<DebtStatus>> statuses() async => debtStatuses(
    await db.watchDebts().first,
    await db.watchDebtEntries().first,
  );

  test('lending takes money out, repayments bring it back in parts, and '
      'debts never count as spending', () async {
    final id = await db.saveDebt(
      direction: DebtDirection.lent,
      personName: ' Akmal ',
      amount: 500000,
      accountId: cash.id,
      date: DateTime(2026, 12, 20, 15),
      dueDate: DateTime(2027, 1, 10),
    );
    expect(await balance(), 1500000);
    var d = (await statuses()).single;
    expect(d.debt.personName, 'Akmal');
    expect(d.debt.currencyId, uzs);
    expect(d.left, 500000);
    expect(d.movedMoney, isTrue);
    expect(debtTotals([d], DebtDirection.lent), {uzs: 500000});

    await db.addRepayment(
      debtId: id,
      amount: 200000,
      accountId: cash.id,
      date: DateTime(2026, 12, 25),
    );
    d = (await statuses()).single;
    expect(d.repaid, 200000);
    expect(d.left, 300000);
    expect(await balance(), 1700000);

    await db.addRepayment(
      debtId: id,
      amount: 300000,
      accountId: cash.id,
      date: DateTime(2026, 12, 28),
    );
    d = (await statuses()).single;
    expect(d.closed, isTrue);
    expect(await balance(), 2000000);
    expect(debtTotals([d], DebtDirection.lent), isEmpty);
    expect(d.daysLeft(DateTime(2027, 1, 10)), isNull);

    // Nothing of it is spending.
    final spent = await db.spentOnPhone(
      DateTime(2026, 12),
      DateTime(2027, 1),
    );
    expect(spent, isEmpty);
  });

  test('borrowing puts money in and paying back takes it out', () async {
    final id = await db.saveDebt(
      direction: DebtDirection.borrowed,
      personName: 'Akam',
      amount: 1000000,
      accountId: cash.id,
      date: DateTime(2026, 12, 1),
    );
    expect(await balance(), 3000000);
    await db.addRepayment(
      debtId: id,
      amount: 400000,
      accountId: cash.id,
      date: DateTime(2026, 12, 15),
    );
    expect(await balance(), 2600000);
    final d = (await statuses()).single;
    expect(d.left, 600000);
    expect(debtTotals([d], DebtDirection.borrowed), {uzs: 600000});
  });

  test('a debt only written down leaves the accounts alone, and changing '
      'it later can move the money', () async {
    final id = await db.saveDebt(
      direction: DebtDirection.lent,
      personName: 'Qoʻshni',
      amount: 300000,
      currencyId: uzs,
      date: DateTime(2025, 6, 1),
    );
    expect(await balance(), 2000000);
    expect((await statuses()).single.movedMoney, isFalse);

    await db.saveDebt(
      id: id,
      direction: DebtDirection.lent,
      personName: 'Qoʻshni',
      amount: 350000,
      accountId: cash.id,
      date: DateTime(2025, 6, 1),
    );
    expect(await balance(), 1650000);
    final d = (await statuses()).single;
    expect(d.movements.length, 1);
    expect(d.left, 350000);

    // Back to only written down: the money goes back.
    await db.saveDebt(
      id: id,
      direction: DebtDirection.lent,
      personName: 'Qoʻshni',
      amount: 350000,
      currencyId: uzs,
      date: DateTime(2025, 6, 1),
    );
    expect(await balance(), 2000000);
  });

  test('deleting a debt takes back every movement of its money', () async {
    final id = await db.saveDebt(
      direction: DebtDirection.lent,
      personName: 'Akmal',
      amount: 500000,
      accountId: cash.id,
      date: DateTime(2026, 12, 20),
    );
    await db.addRepayment(
      debtId: id,
      amount: 100000,
      accountId: cash.id,
      date: DateTime(2026, 12, 22),
    );
    expect(await balance(), 1600000);
    await db.deleteDebt(id);
    expect(await statuses(), isEmpty);
    expect(await balance(), 2000000);
  });

  test('a repayment must be in the debt\'s currency', () async {
    final usd = await db
        .into(db.currencies)
        .insertReturning(
          CurrenciesCompanion.insert(
            id: 'usd',
            code: 'USD',
            name: 'dollar',
            symbol: r'$',
            updatedAt: DateTime(2026),
          ),
        );
    final dollars = await db.saveAccount(
      name: 'Dollar',
      type: AccountType.cash,
      currencyId: usd.id,
      openingBalance: 10000,
    );
    final id = await db.saveDebt(
      direction: DebtDirection.lent,
      personName: 'Akmal',
      amount: 5000,
      accountId: dollars,
      date: DateTime(2026, 12, 20),
    );
    expect((await statuses()).single.debt.currencyId, 'usd');
    expect(await balance(dollars), 5000);
    expect(
      () => db.addRepayment(
        debtId: id,
        amount: 100,
        accountId: cash.id,
        date: DateTime(2026, 12, 21),
      ),
      throwsArgumentError,
    );
  });

  test('due dates: overdue first, then the nearest, then none', () {
    Debt debt(String id, DateTime? due) => Debt(
      id: id,
      direction: 'lent',
      personName: id,
      amount: 100,
      currencyId: 'uzs',
      date: DateTime(2026, 12, 1),
      dueDate: due,
      note: '',
      createdBy: 'tom',
      createdAt: DateTime(2026, 12, 1),
      updatedAt: DateTime(2026, 12, 1),
      deleted: false,
      dirty: false,
    );
    final today = DateTime(2026, 12, 28, 18);
    final list = debtStatuses([
      debt('none', null),
      debt('soon', DateTime(2026, 12, 30)),
      debt('late', DateTime(2026, 12, 20)),
      debt('today', DateTime(2026, 12, 28)),
    ], const []);
    expect(
      [for (final d in list) d.debt.id],
      [
        'late',
        'today',
        'soon',
        'none',
      ],
    );
    expect(list[0].daysLeft(today), -8);
    expect(list[0].isDue(today), isTrue);
    expect(list[1].isDue(today), isTrue);
    expect(list[2].isSoon(today), isTrue);
    expect(list[2].isDue(today), isFalse);
    expect(list[3].isDue(today), isFalse);
  });

  test('debts and their money reach the other phone', () async {
    final tom = openDb('tom');
    final admin = openDb('zilola');
    addTearDown(tom.close);
    addTearDown(admin.close);
    await pass(tom, admin, 'tom');
    final tomCash = (await tom.watchAccountBalances().first).single.account;
    final id = await tom.saveDebt(
      direction: DebtDirection.lent,
      personName: 'Akmal',
      amount: 500000,
      accountId: tomCash.id,
      date: DateTime(2026, 12, 20),
      dueDate: DateTime(2027, 1, 5),
    );
    await tom.addRepayment(
      debtId: id,
      amount: 100000,
      accountId: tomCash.id,
      date: DateTime(2026, 12, 21),
    );
    final kinds = {for (final c in await tom.dirtyRecords()) c.kind};
    expect(kinds, containsAll([kindDebt, kindEntry]));
    await pass(tom, admin, 'tom');
    final got = debtStatuses(
      await admin.watchDebts().first,
      await admin.watchDebtEntries().first,
    ).single;
    expect(got.debt.createdBy, 'tom');
    expect(got.debt.dueDate, DateTime(2027, 1, 5));
    expect(got.left, 400000);
    expect(await tom.dirtyRecords(), isEmpty);
  });

  test('a stage 5 phone keeps its data and fetches everything again', () async {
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
  deleted INTEGER NOT NULL DEFAULT 0, dirty INTEGER NOT NULL DEFAULT 1);
CREATE TABLE entries (id TEXT NOT NULL PRIMARY KEY, type TEXT NOT NULL, amount INTEGER NOT NULL,
  currency_id TEXT NOT NULL, account_id TEXT NOT NULL, category_id TEXT NULL,
  to_account_id TEXT NULL, to_amount INTEGER NULL, date INTEGER NOT NULL,
  note TEXT NOT NULL DEFAULT '', created_by TEXT NOT NULL DEFAULT '',
  created_at INTEGER NOT NULL, updated_at INTEGER NOT NULL, deleted INTEGER NOT NULL DEFAULT 0,
  dirty INTEGER NOT NULL DEFAULT 1);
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
INSERT INTO categories VALUES ('food','Oziq-ovqat','expense','food',4279410000,0,0,1766000000,0,0);
INSERT INTO entries VALUES ('e1','expense',45000,'uzs','cash','food',NULL,NULL,1766000000,'',
  'tom',1766000000,1766000000,0,1);
INSERT INTO budgets VALUES ('food:2026-12','food','2026-12',900000,'uzs',1766000000,0,0);
INSERT INTO settings VALUES ('main_currency','uzs');
INSERT INTO settings VALUES ('sync_since','91');
PRAGMA user_version = 4;
''');
          },
        ),
        closeStreamsSynchronously: true,
      ),
      currentUser: () => 'tom',
    );
    addTearDown(old.close);
    expect((await old.watchAccountBalances().first).single.balance, 205000);
    expect(await old.watchDebts().first, isEmpty);
    expect(await old.getSetting(settingSyncSince), '0');
    expect((await old.dirtyRecords()).single.id, 'e1');
    final id = await old.saveDebt(
      direction: DebtDirection.lent,
      personName: 'Akmal',
      amount: 5000,
      accountId: 'cash',
      date: DateTime(2026, 12, 28),
    );
    expect((await old.watchAccountBalances().first).single.balance, 200000);
    expect((await old.watchDebtEntries().first).single.debtId, id);
  });
}
