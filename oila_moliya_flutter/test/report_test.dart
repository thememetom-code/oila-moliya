import 'package:drift/drift.dart' show DatabaseConnection, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oila_moliya/data/budget_math.dart';
import 'package:oila_moliya/data/database.dart';
import 'package:oila_moliya/data/rates.dart';
import 'package:oila_moliya/data/report_math.dart';

import 'sync_db_test.dart' show openDb, pass;

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  late AppDatabase db;
  late Account cash;
  late String uzs;
  late Currency usd;
  late String dollars;
  late Category food;
  late Category market;
  late Category salary;

  setUp(() async {
    db = openDb('tom');
    cash = (await db.watchAccountBalances().first).single.account;
    uzs = cash.currencyId;
    await db.saveCurrency(
      code: 'USD',
      name: 'dollar',
      symbol: r'$',
      decimals: 2,
    );
    usd = (await db.watchCurrencies().first).firstWhere((c) => c.code == 'USD');
    dollars = await db.saveAccount(
      name: 'Dollar',
      type: AccountType.cash,
      currencyId: usd.id,
      openingBalance: 0,
    );
    final cats = await db.watchCategories().first;
    food = cats.firstWhere((c) => c.name == 'Oziq-ovqat');
    market = cats.firstWhere((c) => c.name == 'Bozor');
    salary = cats.firstWhere((c) => c.kind == EntryType.income.name);
  });
  tearDown(() => db.close());

  Future<RateBook> book() async => RateBook(
    rates: await db.watchRates().first,
    currencies: await db.watchCurrencies().first,
    mainCurrencyId: uzs,
  );

  Future<void> add(
    EntryType type,
    Category c,
    int amount,
    DateTime day, {
    String? acc,
  }) => db.saveEntry(
    type: type,
    amount: amount,
    accountId: acc ?? cash.id,
    categoryId: c.id,
    date: day,
  );

  test('a month with no rate uses the last rate typed before it', () async {
    await db.saveRate(
      currencyId: usd.id,
      month: '2026-10',
      rate: '12700',
      baseCurrencyId: uzs,
    );
    await db.saveRate(
      currencyId: usd.id,
      month: '2026-12',
      rate: '12850.5',
      baseCurrencyId: uzs,
    );
    var rates = await book();
    expect(rates.rateFor(usd.id, '2026-11')!.month, '2026-10');
    expect(rates.rateFor(usd.id, '2027-02')!.rate, '12850.5');
    // Before the first rate, the first one is used.
    expect(rates.rateFor(usd.id, '2026-01')!.month, '2026-10');
    // $25.00 at 12 850,5 = 321 262,5, rounded to 321 263 soʻm.
    expect(rates.toMain(2500, usd.id, '2026-12'), 321263);
    expect(rates.toMain(2500, usd.id, '2026-11'), 317500);
    expect(rates.toMain(45000, uzs, '2026-11'), 45000);
    expect(rates.convert(321263, uzs, usd.id, '2026-12'), 2500);

    // Typing November's rate changes November only.
    await db.saveRate(
      currencyId: usd.id,
      month: '2026-11',
      rate: '12800',
      baseCurrencyId: uzs,
    );
    rates = await book();
    expect(rates.toMain(2500, usd.id, '2026-11'), 320000);
    expect(rates.toMain(2500, usd.id, '2026-12'), 321263);

    // Taken off again, November goes back to October's.
    await db.deleteRate(usd.id, '2026-11');
    expect((await book()).toMain(2500, usd.id, '2026-11'), 317500);
  });

  test('rates typed for another main currency are not used', () async {
    await db.saveRate(
      currencyId: usd.id,
      month: '2026-12',
      rate: '0.9',
      baseCurrencyId: 'eur',
    );
    expect((await book()).toMain(2500, usd.id, '2026-12'), isNull);
    expect(
      () => db.saveRate(
        currencyId: usd.id,
        month: '2026-12',
        rate: '0',
        baseCurrencyId: uzs,
      ),
      throwsArgumentError,
    );
  });

  test('typed rates are read the Uzbek way', () {
    expect(cleanRate('12 800'), '12800');
    expect(cleanRate('142,50'), '142.5');
    expect(cleanRate('0012800.000'), '12800');
    expect(cleanRate('0'), isNull);
    expect(cleanRate('-5'), isNull);
    expect(cleanRate('oʻn'), isNull);
    expect(showRate('12800'), '12\u00A0800');
    expect(showRate('142.5'), '142,5');
  });

  test('December\'s report with two currencies matches a hand count', () async {
    await db.saveRate(
      currencyId: usd.id,
      month: '2026-12',
      rate: '12800',
      baseCurrencyId: uzs,
    );
    // December, in soʻm: food 45 000, market 120 000, salary 5 000 000.
    await add(EntryType.expense, food, 45000, DateTime(2026, 12, 3));
    await add(EntryType.expense, market, 120000, DateTime(2026, 12, 9));
    await add(EntryType.income, salary, 5000000, DateTime(2026, 12, 1));
    // In dollars: food $25.00 (320 000 soʻm), salary $100.00 (1 280 000).
    await add(
      EntryType.expense,
      food,
      2500,
      DateTime(2026, 12, 20),
      acc: dollars,
    );
    await add(
      EntryType.income,
      salary,
      10000,
      DateTime(2026, 12, 31),
      acc: dollars,
    );
    // Not counted: a transfer, a deleted entry, January.
    await db.saveEntry(
      type: EntryType.transfer,
      amount: 128000,
      accountId: cash.id,
      toAccountId: dollars,
      toAmount: 1000,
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
    await add(EntryType.expense, food, 99000, DateTime(2027, 1, 1));
    // November: $10.00 of food, before any November rate (uses December's).
    await add(
      EntryType.expense,
      food,
      1000,
      DateTime(2026, 11, 30),
      acc: dollars,
    );

    final months = monthsEnding(DateTime(2026, 12), 6);
    expect(months.first, DateTime(2026, 7));
    final entries = await db
        .watchEntries(from: months.first, to: DateTime(2027, 1))
        .first;
    final reports = buildReports(
      rows: rowsFromEntries(entries, months),
      months: [for (final m in months) monthKey(m)],
      rates: await book(),
    );
    final dec = reports['2026-12']!;
    expect(dec.expense, 45000 + 120000 + 320000);
    expect(dec.income, 5000000 + 1280000);
    expect(dec.net, 6280000 - 485000);
    expect(dec.expenseByCategory[food.id], 365000);
    expect(dec.expenseByCategory[market.id], 120000);
    expect(dec.incomeByCategory[salary.id], 6280000);
    expect(dec.expenseByMember['tom'], 485000);
    expect(dec.unconverted, isEmpty);
    expect(dec.ratesUsed[usd.id]!.month, '2026-12');
    final nov = reports['2026-11']!;
    expect(nov.expense, 128000);
    expect(nov.ratesUsed[usd.id]!.month, '2026-12');
    expect(reports['2026-07']!.isEmpty, isTrue);

    // With no rate at all, dollars stay out and are listed apart.
    final none = buildReports(
      rows: rowsFromEntries(entries, months),
      months: ['2026-12'],
      rates: RateBook(
        rates: const [],
        currencies: await db.watchCurrencies().first,
        mainCurrencyId: uzs,
      ),
    )['2026-12']!;
    expect(none.expense, 165000);
    expect(none.unconverted, {usd.id: 2500 + 10000});
  });

  test('a child\'s report has only the entries they made', () async {
    final tom = openDb('tom');
    final child = openDb('child');
    addTearDown(tom.close);
    addTearDown(child.close);
    await pass(tom, child, 'tom');
    final acc = (await tom.watchAccountBalances().first).first.account;
    final cat = (await tom.watchCategories().first).first;
    await tom.saveEntry(
      type: EntryType.expense,
      amount: 50000,
      accountId: acc.id,
      categoryId: cat.id,
      date: DateTime(2026, 12, 5),
    );
    await pass(tom, child, 'tom');
    await child.saveEntry(
      type: EntryType.expense,
      amount: 8000,
      accountId: acc.id,
      categoryId: cat.id,
      date: DateTime(2026, 12, 6),
    );
    final entries = await child.watchEntries().first;
    expect(entries, hasLength(2));
    final rows = rowsFromEntries(
      entries,
      [DateTime(2026, 12)],
      onlyBy: 'child',
    );
    expect(rows.single.amount, 8000);
    final unsent = rowsFromEntries(
      entries,
      [DateTime(2026, 12)],
      onlyUnsent: true,
    );
    expect(unsent.single.createdBy, 'child');
  });

  test(
    'dollar spending counts in the budget bar at the month\'s rate',
    () async {
      await db.saveBudget(
        categoryId: food.id,
        month: '2026-12',
        amount: 1000000,
        currencyId: uzs,
      );
      await add(EntryType.expense, food, 450000, DateTime(2026, 12, 3));
      await add(
        EntryType.expense,
        food,
        2000,
        DateTime(2026, 12, 5),
        acc: dollars,
      );
      final spent = await db.spentOnPhone(DateTime(2026, 12), DateTime(2027));
      final cats = await db.watchCategories().first;

      var f = budgetLines(
        categories: cats,
        budgets: await db.watchBudgets().first,
        spent: spent,
        month: '2026-12',
        mainCurrencyId: uzs,
        rates: await book(),
      ).firstWhere((l) => l.category.id == food.id);
      expect(f.spent, 450000);
      expect(f.otherCurrencies, {usd.id: 2000});

      await db.saveRate(
        currencyId: usd.id,
        month: '2026-12',
        rate: '12800',
        baseCurrencyId: uzs,
      );
      f = budgetLines(
        categories: cats,
        budgets: await db.watchBudgets().first,
        spent: spent,
        month: '2026-12',
        mainCurrencyId: uzs,
        rates: await book(),
      ).firstWhere((l) => l.category.id == food.id);
      expect(f.spent, 450000 + 256000);
      expect(f.left, 1000000 - 706000);
      expect(f.otherCurrencies, isEmpty);
      expect(f.converted, {usd.id: 2000});
    },
  );

  test('rates sync between phones', () async {
    final tom = openDb('tom');
    final soliha = openDb('soliha');
    addTearDown(tom.close);
    addTearDown(soliha.close);
    final main = (await tom.watchCurrencies().first).first.id;
    await tom.saveCurrency(
      code: 'USD',
      name: 'dollar',
      symbol: r'$',
      decimals: 2,
    );
    final usdId = (await tom.watchCurrencies().first)
        .firstWhere((c) => c.code == 'USD')
        .id;
    await tom.saveRate(
      currencyId: usdId,
      month: '2026-12',
      rate: '12800',
      baseCurrencyId: main,
    );
    final kinds = {for (final c in await tom.dirtyRecords()) c.kind};
    expect(kinds, contains(kindRate));
    await pass(tom, soliha, 'tom');
    final got = (await soliha.watchRates().first).single;
    expect(got.rate, '12800');
    expect(got.enteredBy, 'tom');
    expect(await tom.dirtyRecords(), isEmpty);
  });

  test('a stage 4 phone keeps its data and fetches everything again', () async {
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
CREATE TABLE settings ("key" TEXT NOT NULL PRIMARY KEY, value TEXT NOT NULL);
INSERT INTO currencies VALUES ('uzs','UZS','soʻm','soʻm',0,0,1766000000,0,0);
INSERT INTO accounts VALUES ('cash','Naqd pul','cash','uzs',250000,0,0,1766000000,1766000000,0,0,NULL);
INSERT INTO categories VALUES ('food','Oziq-ovqat','expense','food',4279410000,0,0,1766000000,0,0);
INSERT INTO entries VALUES ('e1','expense',45000,'uzs','cash','food',NULL,NULL,1766000000,'',
  'tom',1766000000,1766000000,0,1);
INSERT INTO budgets VALUES ('food:2026-12','food','2026-12',900000,'uzs',1766000000,0,0);
INSERT INTO settings VALUES ('main_currency','uzs');
INSERT INTO settings VALUES ('sync_since','91');
PRAGMA user_version = 3;
''');
          },
        ),
        closeStreamsSynchronously: true,
      ),
      currentUser: () => 'tom',
    );
    addTearDown(old.close);
    expect((await old.watchAccountBalances().first).single.balance, 205000);
    expect((await old.watchBudgets().first).single.amount, 900000);
    expect(await old.watchRates().first, isEmpty);
    expect(await old.getSetting(settingSyncSince), '0');
    expect((await old.dirtyRecords()).single.id, 'e1');
  });
}
