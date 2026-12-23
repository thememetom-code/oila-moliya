import 'package:drift/drift.dart' show DatabaseConnection;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oila_moliya/data/database.dart';

AppDatabase openTestDb() => AppDatabase(
  DatabaseConnection(NativeDatabase.memory(), closeStreamsSynchronously: true),
  currentUser: () => 'tom',
);

void main() {
  late AppDatabase db;
  setUp(() => db = openTestDb());
  tearDown(() => db.close());

  test('a new phone starts with soʻm, a cash account and categories', () async {
    final currencies = await db.watchCurrencies().first;
    expect(currencies.single.code, 'UZS');
    expect(await db.getSetting(settingMainCurrency), currencies.single.id);
    final accounts = await db.watchAccountBalances().first;
    expect(accounts.single.account.name, 'Naqd pul');
    expect(accounts.single.balance, 0);
    final categories = await db.watchCategories().first;
    expect(categories.where((c) => c.kind == 'expense').length, 9);
    expect(categories.where((c) => c.kind == 'income').length, 4);
  });

  test('balances follow expenses, income, transfers and deletes', () async {
    final uzs = (await db.watchCurrencies().first).single;
    final cash = (await db.watchAccountBalances().first).single.account;
    final card = await db.saveAccount(
      name: 'Humo',
      type: AccountType.card,
      currencyId: uzs.id,
      openingBalance: 1000000,
    );
    final categories = await db.watchCategories().first;
    final food = categories.firstWhere((c) => c.name == 'Oziq-ovqat');
    final salary = categories.firstWhere((c) => c.name == 'Ish haqi');

    await db.saveEntry(
      type: EntryType.income,
      amount: 5000000,
      accountId: card,
      categoryId: salary.id,
      date: DateTime(2026, 12, 1),
    );
    final lunch = await db.saveEntry(
      type: EntryType.expense,
      amount: 45000,
      accountId: cash.id,
      categoryId: food.id,
      date: DateTime(2026, 12, 2, 13, 30),
      note: ' tushlik ',
    );
    await db.saveEntry(
      type: EntryType.transfer,
      amount: 500000,
      accountId: card,
      toAccountId: cash.id,
      date: DateTime(2026, 12, 3),
    );

    Map<String, int> balances(List<AccountBalance> l) => {
      for (final a in l) a.account.name: a.balance,
    };
    expect(balances(await db.watchAccountBalances().first), {
      'Naqd pul': 455000,
      'Humo': 5500000,
    });

    final saved = (await db.watchEntries().first).firstWhere(
      (e) => e.id == lunch,
    );
    expect(saved.date, DateTime(2026, 12, 2));
    expect(saved.note, 'tushlik');
    expect(saved.createdBy, 'tom');
    expect(saved.currencyId, uzs.id);

    // Editing changes the amount; deleting removes it from the balance.
    await db.saveEntry(
      id: lunch,
      type: EntryType.expense,
      amount: 60000,
      accountId: cash.id,
      categoryId: food.id,
      date: DateTime(2026, 12, 2),
    );
    expect(balances(await db.watchAccountBalances().first)['Naqd pul'], 440000);
    await db.deleteEntry(lunch);
    expect(balances(await db.watchAccountBalances().first)['Naqd pul'], 500000);
    expect((await db.watchEntries().first).length, 2);
    await db.deleteEntry(lunch, deleted: false);
    expect((await db.watchEntries().first).length, 3);

    expect(await db.getSetting(settingLastAccount), cash.id);
    expect(
      await db.getSetting(settingLastCategory(EntryType.expense)),
      food.id,
    );
  });

  test('a transfer between currencies keeps both amounts', () async {
    final uzs = (await db.watchCurrencies().first).single;
    final cash = (await db.watchAccountBalances().first).single.account;
    await db.saveCurrency(
      code: 'USD',
      name: 'AQSh dollari',
      symbol: r'$',
      decimals: 2,
    );
    final usd = (await db.watchCurrencies().first).firstWhere(
      (c) => c.code == 'USD',
    );
    final dollars = await db.saveAccount(
      name: 'Dollar',
      type: AccountType.cash,
      currencyId: usd.id,
      openingBalance: 20000, // 200.00 $
    );
    expect(
      () => db.saveEntry(
        type: EntryType.transfer,
        amount: 10000,
        accountId: dollars,
        toAccountId: cash.id,
        date: DateTime(2026, 12, 5),
      ),
      throwsArgumentError,
    );
    await db.saveEntry(
      type: EntryType.transfer,
      amount: 10000, // 100.00 $
      accountId: dollars,
      toAccountId: cash.id,
      toAmount: 1280000, // 1 280 000 soʻm
      date: DateTime(2026, 12, 5),
    );
    final b = {
      for (final a in await db.watchAccountBalances().first)
        a.account.name: a.balance,
    };
    expect(b, {'Naqd pul': 1280000, 'Dollar': 10000});
    expect(await db.currencyInUse(usd.id), isTrue);
    expect(uzs.decimals, 0);
  });

  test('entries are listed by month, newest first', () async {
    final cash = (await db.watchAccountBalances().first).single.account;
    final food = (await db.watchCategories().first).first;
    for (final day in [30, 1, 15]) {
      await db.saveEntry(
        type: EntryType.expense,
        amount: day * 1000,
        accountId: cash.id,
        categoryId: food.id,
        date: DateTime(2026, 11, day),
      );
    }
    await db.saveEntry(
      type: EntryType.expense,
      amount: 1,
      accountId: cash.id,
      categoryId: food.id,
      date: DateTime(2026, 12, 1),
    );
    final nov = await db
        .watchEntries(from: DateTime(2026, 11), to: DateTime(2026, 12))
        .first;
    expect(nov.map((e) => e.date.day), [30, 15, 1]);
  });
}
