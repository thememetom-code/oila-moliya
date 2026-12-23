import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:uuid/uuid.dart';

import 'seed.dart';

part 'database.g.dart';

/// Every record gets its id on the phone (a UUID), so it can be made with no
/// internet. `updatedAt` and `deleted` are kept so that stage 3 can sync the
/// phone's records with the server; deleting only marks a record.

class Currencies extends Table {
  TextColumn get id => text()();

  /// UZS, USD, RUB and so on.
  TextColumn get code => text()();
  TextColumn get name => text()();
  TextColumn get symbol => text()();

  /// soʻm has 0 decimals, dollars 2. Amounts are stored as whole numbers in
  /// the smallest unit.
  IntColumn get decimals => integer().withDefault(const Constant(0))();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();
  DateTimeColumn get updatedAt => dateTime()();
  BoolColumn get deleted => boolean().withDefault(const Constant(false))();

  @override
  Set<Column> get primaryKey => {id};
}

class Accounts extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();

  /// cash, card or savings.
  TextColumn get type => text()();
  TextColumn get currencyId => text()();

  /// Money already in the account when it was added to the app.
  IntColumn get openingBalance => integer().withDefault(const Constant(0))();
  BoolColumn get archived => boolean().withDefault(const Constant(false))();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
  BoolColumn get deleted => boolean().withDefault(const Constant(false))();

  @override
  Set<Column> get primaryKey => {id};
}

class Categories extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();

  /// expense or income.
  TextColumn get kind => text()();
  TextColumn get icon => text()();
  IntColumn get color => integer()();
  BoolColumn get hidden => boolean().withDefault(const Constant(false))();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();
  DateTimeColumn get updatedAt => dateTime()();
  BoolColumn get deleted => boolean().withDefault(const Constant(false))();

  @override
  Set<Column> get primaryKey => {id};
}

/// One expense, income or transfer ("amal").
class Entries extends Table {
  TextColumn get id => text()();

  /// expense, income or transfer.
  TextColumn get type => text()();

  /// Whole number in the currency's smallest unit, always positive.
  IntColumn get amount => integer()();
  TextColumn get currencyId => text()();
  TextColumn get accountId => text()();
  TextColumn get categoryId => text().nullable()();

  /// Transfers only: the receiving account and the amount that arrived there
  /// (in that account's currency, so the rate used is kept too).
  TextColumn get toAccountId => text().nullable()();
  IntColumn get toAmount => integer().nullable()();

  /// The day the money moved (local date at midnight).
  DateTimeColumn get date => dateTime()();
  TextColumn get note => text().withDefault(const Constant(''))();
  TextColumn get createdBy => text().withDefault(const Constant(''))();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
  BoolColumn get deleted => boolean().withDefault(const Constant(false))();

  @override
  Set<Column> get primaryKey => {id};
}

/// Small phone-only settings: the main currency, the last account and
/// categories used.
class Settings extends Table {
  TextColumn get key => text()();
  TextColumn get value => text()();

  @override
  Set<Column> get primaryKey => {key};
}

enum EntryType { expense, income, transfer }

enum AccountType { cash, card, savings }

const settingMainCurrency = 'main_currency';
const settingLastAccount = 'last_account';
String settingLastCategory(EntryType type) => 'last_category_${type.name}';

/// An account with its balance worked out from its entries.
class AccountBalance {
  const AccountBalance(this.account, this.balance);
  final Account account;
  final int balance;
}

const _uuid = Uuid();
String newId() => _uuid.v4();

/// Midnight of the given day, so entries group by day.
DateTime dayOf(DateTime d) => DateTime(d.year, d.month, d.day);

@DriftDatabase(tables: [Currencies, Accounts, Categories, Entries, Settings])
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.e, {this.currentUser = _noUser});

  /// The phone's own database file.
  factory AppDatabase.onPhone({String Function() currentUser = _noUser}) =>
      AppDatabase(
        driftDatabase(name: 'oila_moliya'),
        currentUser: currentUser,
      );

  /// Who is signed in, saved on each entry they make.
  final String Function() currentUser;

  static String _noUser() => '';

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) async {
      await m.createAll();
      await insertStartingData(this);
    },
  );

  // ---------------------------------------------------------------- settings

  Future<String?> getSetting(String key) async {
    final row = await (select(
      settings,
    )..where((s) => s.key.equals(key))).getSingleOrNull();
    return row?.value;
  }

  Future<void> setSetting(String key, String value) => into(
    settings,
  ).insertOnConflictUpdate(SettingsCompanion.insert(key: key, value: value));

  Stream<String?> watchSetting(String key) => (select(
    settings,
  )..where((s) => s.key.equals(key))).watchSingleOrNull().map((r) => r?.value);

  // -------------------------------------------------------------- currencies

  Stream<List<Currency>> watchCurrencies() =>
      (select(currencies)
            ..where((c) => c.deleted.equals(false))
            ..orderBy([(c) => OrderingTerm(expression: c.sortOrder)]))
          .watch();

  Future<void> saveCurrency({
    String? id,
    required String code,
    required String name,
    required String symbol,
    required int decimals,
  }) async {
    final now = DateTime.now();
    if (id == null) {
      final count = await currencies.count().getSingle();
      await into(currencies).insert(
        CurrenciesCompanion.insert(
          id: newId(),
          code: code,
          name: name,
          symbol: symbol,
          decimals: Value(decimals),
          sortOrder: Value(count),
          updatedAt: now,
        ),
      );
    } else {
      await (update(currencies)..where((c) => c.id.equals(id))).write(
        CurrenciesCompanion(
          code: Value(code),
          name: Value(name),
          symbol: Value(symbol),
          decimals: Value(decimals),
          updatedAt: Value(now),
        ),
      );
    }
  }

  /// True when an account or entry uses this currency.
  Future<bool> currencyInUse(String id) async {
    final a =
        await (select(accounts)
              ..where((x) => x.currencyId.equals(id) & x.deleted.equals(false))
              ..limit(1))
            .get();
    if (a.isNotEmpty) return true;
    final e =
        await (select(entries)
              ..where((x) => x.currencyId.equals(id) & x.deleted.equals(false))
              ..limit(1))
            .get();
    return e.isNotEmpty;
  }

  Future<void> deleteCurrency(String id) =>
      (update(currencies)..where((c) => c.id.equals(id))).write(
        CurrenciesCompanion(
          deleted: const Value(true),
          updatedAt: Value(DateTime.now()),
        ),
      );

  // ---------------------------------------------------------------- accounts

  /// Accounts with balances, worked out from the opening balance and entries.
  Stream<List<AccountBalance>> watchAccountBalances() {
    return customSelect(
      '''
SELECT a.*,
  a.opening_balance
  + COALESCE((SELECT SUM(CASE e.type WHEN 'income' THEN e.amount ELSE -e.amount END)
      FROM entries e WHERE e.account_id = a.id AND e.deleted = 0), 0)
  + COALESCE((SELECT SUM(e.to_amount)
      FROM entries e WHERE e.to_account_id = a.id AND e.type = 'transfer'
        AND e.deleted = 0), 0) AS balance
FROM accounts a
WHERE a.deleted = 0
ORDER BY a.sort_order, a.created_at
''',
      readsFrom: {accounts, entries},
    ).watch().map(
      (rows) => [
        for (final row in rows)
          AccountBalance(accounts.map(row.data), row.read<int>('balance')),
      ],
    );
  }

  Future<String> saveAccount({
    String? id,
    required String name,
    required AccountType type,
    required String currencyId,
    required int openingBalance,
    bool archived = false,
  }) async {
    final now = DateTime.now();
    if (id == null) {
      final newAccountId = newId();
      final count = await accounts.count().getSingle();
      await into(accounts).insert(
        AccountsCompanion.insert(
          id: newAccountId,
          name: name,
          type: type.name,
          currencyId: currencyId,
          openingBalance: Value(openingBalance),
          sortOrder: Value(count),
          createdAt: now,
          updatedAt: now,
        ),
      );
      return newAccountId;
    }
    await (update(accounts)..where((a) => a.id.equals(id))).write(
      AccountsCompanion(
        name: Value(name),
        type: Value(type.name),
        currencyId: Value(currencyId),
        openingBalance: Value(openingBalance),
        archived: Value(archived),
        updatedAt: Value(now),
      ),
    );
    return id;
  }

  Future<bool> accountHasEntries(String id) async {
    final e =
        await (select(entries)
              ..where(
                (x) =>
                    (x.accountId.equals(id) | x.toAccountId.equals(id)) &
                    x.deleted.equals(false),
              )
              ..limit(1))
            .get();
    return e.isNotEmpty;
  }

  Future<void> deleteAccount(String id) =>
      (update(accounts)..where((a) => a.id.equals(id))).write(
        AccountsCompanion(
          deleted: const Value(true),
          updatedAt: Value(DateTime.now()),
        ),
      );

  // -------------------------------------------------------------- categories

  Stream<List<Category>> watchCategories() =>
      (select(categories)
            ..where((c) => c.deleted.equals(false))
            ..orderBy([(c) => OrderingTerm(expression: c.sortOrder)]))
          .watch();

  Future<String> saveCategory({
    String? id,
    required String name,
    required EntryType kind,
    required String icon,
    required int color,
    bool hidden = false,
  }) async {
    final now = DateTime.now();
    if (id == null) {
      final newCategoryId = newId();
      final count = await categories.count().getSingle();
      await into(categories).insert(
        CategoriesCompanion.insert(
          id: newCategoryId,
          name: name,
          kind: kind.name,
          icon: icon,
          color: color,
          sortOrder: Value(count),
          updatedAt: now,
        ),
      );
      return newCategoryId;
    }
    await (update(categories)..where((c) => c.id.equals(id))).write(
      CategoriesCompanion(
        name: Value(name),
        icon: Value(icon),
        color: Value(color),
        hidden: Value(hidden),
        updatedAt: Value(now),
      ),
    );
    return id;
  }

  Future<bool> categoryInUse(String id) async {
    final e =
        await (select(entries)
              ..where((x) => x.categoryId.equals(id) & x.deleted.equals(false))
              ..limit(1))
            .get();
    return e.isNotEmpty;
  }

  Future<void> deleteCategory(String id) =>
      (update(categories)..where((c) => c.id.equals(id))).write(
        CategoriesCompanion(
          deleted: const Value(true),
          updatedAt: Value(DateTime.now()),
        ),
      );

  // ----------------------------------------------------------------- entries

  /// Entries from [from] up to (not including) [to], newest first.
  Stream<List<Entry>> watchEntries({DateTime? from, DateTime? to, int? limit}) {
    final q = select(entries)..where((e) => e.deleted.equals(false));
    if (from != null) q.where((e) => e.date.isBiggerOrEqualValue(from));
    if (to != null) q.where((e) => e.date.isSmallerThanValue(to));
    q.orderBy([
      (e) => OrderingTerm.desc(e.date),
      (e) => OrderingTerm.desc(e.createdAt),
    ]);
    if (limit != null) q.limit(limit);
    return q.watch();
  }

  /// Adds a new entry, or changes the one with [id].
  Future<String> saveEntry({
    String? id,
    required EntryType type,
    required int amount,
    required String accountId,
    String? categoryId,
    String? toAccountId,
    int? toAmount,
    required DateTime date,
    String note = '',
  }) async {
    if (amount <= 0) throw ArgumentError('amount must be positive');
    final account = await (select(
      accounts,
    )..where((a) => a.id.equals(accountId))).getSingle();
    final isTransfer = type == EntryType.transfer;
    if (isTransfer) {
      if (toAccountId == null || toAccountId == accountId) {
        throw ArgumentError('a transfer needs two different accounts');
      }
      final to = await (select(
        accounts,
      )..where((a) => a.id.equals(toAccountId))).getSingle();
      if (to.currencyId == account.currencyId) toAmount = amount;
      if (toAmount == null || toAmount <= 0) {
        throw ArgumentError('a transfer between currencies needs both amounts');
      }
    } else if (categoryId == null) {
      throw ArgumentError('an expense or income needs a category');
    }
    final now = DateTime.now();
    final values = EntriesCompanion(
      type: Value(type.name),
      amount: Value(amount),
      currencyId: Value(account.currencyId),
      accountId: Value(accountId),
      categoryId: Value(isTransfer ? null : categoryId),
      toAccountId: Value(isTransfer ? toAccountId : null),
      toAmount: Value(isTransfer ? toAmount : null),
      date: Value(dayOf(date)),
      note: Value(note.trim()),
      updatedAt: Value(now),
    );
    final entryId = id ?? newId();
    await transaction(() async {
      if (id == null) {
        await into(entries).insert(
          values.copyWith(
            id: Value(entryId),
            createdBy: Value(currentUser()),
            createdAt: Value(now),
          ),
        );
      } else {
        await (update(entries)..where((e) => e.id.equals(id))).write(values);
      }
      await setSetting(settingLastAccount, accountId);
      if (!isTransfer) {
        await setSetting(settingLastCategory(type), categoryId!);
      }
    });
    return entryId;
  }

  /// Deleting only marks the entry, so it can be undone and sync never
  /// loses it.
  Future<void> deleteEntry(String id, {bool deleted = true}) =>
      (update(entries)..where((e) => e.id.equals(id))).write(
        EntriesCompanion(
          deleted: Value(deleted),
          updatedAt: Value(DateTime.now()),
        ),
      );
}
