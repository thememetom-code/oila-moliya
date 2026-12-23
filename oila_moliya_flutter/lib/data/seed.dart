import 'package:drift/drift.dart';

import 'database.dart';

/// Colours a category can have (ARGB).
const categoryColors = <int>[
  0xFF12A150, // green
  0xFF2E7DD7, // blue
  0xFFF29D38, // orange
  0xFF8E5BD6, // purple
  0xFFE0567A, // pink
  0xFF1FA8A0, // teal
  0xFFD9A400, // yellow
  0xFF6B7A89, // grey
];

/// Currencies offered in one tap on the Currencies screen.
const commonCurrencies =
    <({String code, String name, String symbol, int decimals})>[
      (code: 'UZS', name: 'Oʻzbek soʻmi', symbol: 'soʻm', decimals: 0),
      (code: 'USD', name: 'AQSh dollari', symbol: r'$', decimals: 2),
      (code: 'EUR', name: 'Yevro', symbol: '€', decimals: 2),
      (code: 'RUB', name: 'Rossiya rubli', symbol: '₽', decimals: 2),
      (code: 'KZT', name: 'Qozogʻiston tengesi', symbol: '₸', decimals: 2),
      (code: 'CNY', name: 'Xitoy yuani', symbol: '¥', decimals: 2),
      (code: 'TRY', name: 'Turk lirasi', symbol: '₺', decimals: 2),
      (code: 'KRW', name: 'Koreya voni', symbol: '₩', decimals: 0),
    ];

const _expenseCategories = <(String, String, int)>[
  ('Oziq-ovqat', 'food', 0xFF12A150),
  ('Bozor', 'market', 0xFFF29D38),
  ('Transport', 'transport', 0xFF2E7DD7),
  ('Kommunal', 'utilities', 0xFFD9A400),
  ('Maktab', 'school', 0xFF8E5BD6),
  ('Sogʻliq', 'health', 0xFFE0567A),
  ('Kiyim', 'clothes', 0xFF1FA8A0),
  ('Toʻy va sovgʻalar', 'gift', 0xFFE0567A),
  ('Boshqa', 'other', 0xFF6B7A89),
];

const _incomeCategories = <(String, String, int)>[
  ('Ish haqi', 'salary', 0xFF12A150),
  ('Biznes', 'business', 0xFF2E7DD7),
  ('Sovgʻa', 'gift', 0xFFE0567A),
  ('Boshqa daromad', 'other', 0xFF6B7A89),
];

/// What a new phone starts with: soʻm as the main currency, one cash account
/// and the Uzbek categories from the plan. All of it can be renamed, added to
/// or hidden in the app.
Future<void> insertStartingData(AppDatabase db) async {
  final now = DateTime.now();
  final uzsId = newId();
  await db
      .into(db.currencies)
      .insert(
        CurrenciesCompanion.insert(
          id: uzsId,
          code: 'UZS',
          name: 'Oʻzbek soʻmi',
          symbol: 'soʻm',
          updatedAt: now,
        ),
      );
  await db.setSetting(settingMainCurrency, uzsId);
  final cashId = newId();
  await db
      .into(db.accounts)
      .insert(
        AccountsCompanion.insert(
          id: cashId,
          name: 'Naqd pul',
          type: AccountType.cash.name,
          currencyId: uzsId,
          createdAt: now,
          updatedAt: now,
        ),
      );
  await db.setSetting(settingLastAccount, cashId);
  var order = 0;
  for (final (kind, list) in [
    (EntryType.expense, _expenseCategories),
    (EntryType.income, _incomeCategories),
  ]) {
    for (final (name, icon, color) in list) {
      await db
          .into(db.categories)
          .insert(
            CategoriesCompanion.insert(
              id: newId(),
              name: name,
              kind: kind.name,
              icon: icon,
              color: color,
              sortOrder: Value(order++),
              updatedAt: now,
            ),
          );
    }
  }
}
