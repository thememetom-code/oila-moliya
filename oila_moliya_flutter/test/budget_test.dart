import 'package:drift/drift.dart' show DatabaseConnection, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oila_moliya/data/budget_math.dart';
import 'package:oila_moliya/data/database.dart';
import 'package:oila_moliya/ui/goal_sheet.dart' show monthsUntil;

import 'database_test.dart' show openTestDb;
import 'sync_db_test.dart' show openDb, pass;

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  late AppDatabase db;
  late Account cash;
  late String uzs;
  late Category food;
  late Category market;
  setUp(() async {
    db = openTestDb();
    cash = (await db.watchAccountBalances().first).single.account;
    uzs = cash.currencyId;
    final cats = await db.watchCategories().first;
    food = cats.firstWhere((c) => c.name == 'Oziq-ovqat');
    market = cats.firstWhere((c) => c.name == 'Bozor');
  });
  tearDown(() => db.close());

  Future<void> spend(Category c, int amount, DateTime day, {String? acc}) =>
      db.saveEntry(
        type: EntryType.expense,
        amount: amount,
        accountId: acc ?? cash.id,
        categoryId: c.id,
        date: day,
      );

  test('a limit holds for its month and the months after, until changed '
      'or taken off', () async {
    await db.saveBudget(
      categoryId: food.id,
      month: '2026-11',
      amount: 2000000,
      currencyId: uzs,
    );
    await db.saveBudget(
      categoryId: food.id,
      month: '2027-02',
      amount: 2500000,
      currencyId: uzs,
    );
    await db.saveBudget(
      categoryId: food.id,
      month: '2027-05',
      amount: 0,
      currencyId: uzs,
    );
    final all = await db.watchBudgets().first;
    expect(limitFor(all, food.id, '2026-10'), isNull);
    expect(limitFor(all, food.id, '2026-11')!.amount, 2000000);
    expect(limitFor(all, food.id, '2027-01')!.amount, 2000000);
    expect(limitFor(all, food.id, '2027-04')!.amount, 2500000);
    expect(limitFor(all, food.id, '2027-05'), isNull);
    expect(limitFor(all, market.id, '2027-01'), isNull);

    // Setting the same month again changes the one record.
    await db.saveBudget(
      categoryId: food.id,
      month: '2026-11',
      amount: 1800000,
      currencyId: uzs,
    );
    final again = await db.watchBudgets().first;
    expect(again, hasLength(3));
    expect(limitFor(again, food.id, '2026-12')!.amount, 1800000);
  });

  test('this month\'s bars match the entries counted by hand', () async {
    final usd = await () async {
      await db.saveCurrency(
        code: 'USD',
        name: 'dollar',
        symbol: r'$',
        decimals: 2,
      );
      return (await db.watchCurrencies().first).firstWhere(
        (c) => c.code == 'USD',
      );
    }();
    final dollars = await db.saveAccount(
      name: 'Dollar',
      type: AccountType.cash,
      currencyId: usd.id,
      openingBalance: 50000,
    );
    await db.saveBudget(
      categoryId: food.id,
      month: '2026-12',
      amount: 1000000,
      currencyId: uzs,
    );
    await db.saveBudget(
      categoryId: market.id,
      month: '2026-11',
      amount: 300000,
      currencyId: uzs,
    );
    // December: food 450 000 + 380 000, market 250 000 + 120 000 (over),
    // and $20 on food that stays out of the bar.
    await spend(food, 450000, DateTime(2026, 12, 3));
    await spend(food, 380000, DateTime(2026, 12, 31));
    await spend(market, 250000, DateTime(2026, 12, 10));
    await spend(market, 120000, DateTime(2026, 12, 20));
    await spend(food, 2000, DateTime(2026, 12, 5), acc: dollars);
    // Not counted: November, January, income, a transfer, a deleted entry.
    await spend(food, 99000, DateTime(2026, 11, 30));
    await spend(food, 99000, DateTime(2027, 1, 1));
    final cats = await db.watchCategories().first;
    await db.saveEntry(
      type: EntryType.income,
      amount: 5000000,
      accountId: cash.id,
      categoryId: cats.firstWhere((c) => c.kind == 'income').id,
      date: DateTime(2026, 12, 15),
    );
    await db.saveEntry(
      type: EntryType.transfer,
      amount: 1000,
      accountId: cash.id,
      toAccountId: dollars,
      toAmount: 10,
      date: DateTime(2026, 12, 15),
    );
    final gone = await db.saveEntry(
      type: EntryType.expense,
      amount: 77000,
      accountId: cash.id,
      categoryId: food.id,
      date: DateTime(2026, 12, 15),
    );
    await db.deleteEntry(gone);

    final spent = await db.spentOnPhone(
      DateTime(2026, 12),
      DateTime(2027, 1),
    );
    final lines = budgetLines(
      categories: cats,
      budgets: await db.watchBudgets().first,
      spent: spent,
      month: '2026-12',
      mainCurrencyId: uzs,
    );
    final f = lines.firstWhere((l) => l.category.id == food.id);
    expect(f.limit!.amount, 1000000);
    expect(f.spent, 830000);
    expect(f.left, 170000);
    expect(f.over, isFalse);
    expect(f.otherCurrencies, {usd.id: 2000});
    final m = lines.firstWhere((l) => l.category.id == market.id);
    expect(m.spent, 370000);
    expect(m.over, isTrue);
    expect(m.left, -70000);
    expect(m.share, 1.0);
    // Categories with no limit are still listed with their spending.
    expect(
      lines.where((l) => l.limit == null).every((l) => l.spent == 0),
      isTrue,
    );
  });

  test(
    'family totals from the server add the phone\'s unsent entries',
    () async {
      await spend(food, 10000, DateTime(2026, 12, 3));
      await db.markSent(await db.dirtyRecords(limit: 1000));
      await spend(food, 5000, DateTime(2026, 12, 4));
      final unsent = await db.spentOnPhone(
        DateTime(2026, 12),
        DateTime(2027, 1),
        onlyUnsent: true,
      );
      expect(unsent, {
        food.id: {uzs: 5000},
      });
      // The server counted 10 000 from this phone and 40 000 from others.
      final merged = mergeSpent({
        food.id: {uzs: 50000},
      }, unsent);
      expect(merged[food.id]![uzs], 55000);
    },
  );

  test('a goal\'s saved money is its account\'s balance', () async {
    final savings = await db.saveAccount(
      name: 'Mashina',
      type: AccountType.savings,
      currencyId: uzs,
      openingBalance: 0,
    );
    final id = await db.saveGoal(
      name: 'Mashina',
      target: 50000000,
      accountId: savings,
      targetDate: DateTime(2027, 12, 31),
    );
    await db.saveEntry(
      type: EntryType.transfer,
      amount: 2000000,
      accountId: cash.id,
      toAccountId: savings,
      date: DateTime(2026, 12, 24),
    );
    final goal = (await db.watchGoals().first).single;
    expect(goal.id, id);
    expect(goal.currencyId, uzs);
    final balance = (await db.watchAccountBalances().first)
        .firstWhere((a) => a.account.id == savings)
        .balance;
    expect(balance, 2000000);
    expect(monthsUntil(DateTime(2027, 12, 31), DateTime(2026, 12, 24)), 12);

    await db.deleteGoal(id);
    expect(await db.watchGoals().first, isEmpty);
    // The account and its money stay.
    expect(
      (await db.watchAccountBalances().first).any(
        (a) => a.account.id == savings && a.balance == 2000000,
      ),
      isTrue,
    );
  });

  test('limits and goals reach the other phone', () async {
    final tom = openDb('tom');
    final child = openDb('child');
    addTearDown(tom.close);
    addTearDown(child.close);
    await child.wipeAll();
    final acc = (await tom.watchAccountBalances().first).single.account;
    final cat = (await tom.watchCategories().first).first;
    await tom.saveBudget(
      categoryId: cat.id,
      month: '2026-12',
      amount: 900000,
      currencyId: acc.currencyId,
    );
    await tom.saveGoal(name: 'Toʻy', target: 10000000, accountId: acc.id);
    final kinds = [for (final c in await tom.dirtyRecords()) c.kind];
    expect(kinds, containsAll([kindBudget, kindGoal]));
    await pass(tom, child, 'tom');
    expect((await child.watchBudgets().first).single.amount, 900000);
    expect((await child.watchGoals().first).single.name, 'Toʻy');
    expect(await tom.dirtyRecords(), isEmpty);
  });

  test('a stage 3 phone keeps its data and fetches everything again', () async {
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
CREATE TABLE settings ("key" TEXT NOT NULL PRIMARY KEY, value TEXT NOT NULL);
INSERT INTO currencies VALUES ('uzs','UZS','soʻm','soʻm',0,0,1766000000,0,0);
INSERT INTO accounts VALUES ('cash','Naqd pul','cash','uzs',250000,0,0,1766000000,1766000000,0,0,NULL);
INSERT INTO categories VALUES ('food','Oziq-ovqat','expense','food',4279410000,0,0,1766000000,0,0);
INSERT INTO entries VALUES ('e1','expense',45000,'uzs','cash','food',NULL,NULL,1766000000,'',
  'tom',1766000000,1766000000,0,1);
INSERT INTO settings VALUES ('main_currency','uzs');
INSERT INTO settings VALUES ('sync_since','57');
PRAGMA user_version = 2;
''');
          },
        ),
        closeStreamsSynchronously: true,
      ),
      currentUser: () => 'tom',
    );
    addTearDown(old.close);
    expect((await old.watchAccountBalances().first).single.balance, 205000);
    expect(await old.watchBudgets().first, isEmpty);
    expect(await old.getSetting(settingSyncSince), '0');
    // The unsent entry is still waiting to go.
    expect((await old.dirtyRecords()).single.id, 'e1');
  });
}
