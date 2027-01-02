import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:uuid/uuid.dart';

import 'recurring_math.dart';
import 'seed.dart';
import 'shopping_catalog.dart';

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

  /// True until the server has this version of the record.
  BoolColumn get dirty => boolean().withDefault(const Constant(true))();

  @override
  Set<Column> get primaryKey => {id};
}

class Accounts extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();

  /// cash, card or savings.
  TextColumn get type => text()();
  TextColumn get currencyId => text()();

  /// The member (auth user id) the account belongs to; empty when it is
  /// shared by the family.
  TextColumn get ownerUserId => text().nullable()();

  /// Money already in the account when it was added to the app.
  IntColumn get openingBalance => integer().withDefault(const Constant(0))();
  BoolColumn get archived => boolean().withDefault(const Constant(false))();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
  BoolColumn get deleted => boolean().withDefault(const Constant(false))();

  /// True until the server has this version of the record.
  BoolColumn get dirty => boolean().withDefault(const Constant(true))();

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

  /// The main category this one sits under, or null for a main category.
  /// Only one level: a subcategory has no subcategories of its own.
  TextColumn get parentId => text().nullable()();
  DateTimeColumn get updatedAt => dateTime()();
  BoolColumn get deleted => boolean().withDefault(const Constant(false))();

  /// True until the server has this version of the record.
  BoolColumn get dirty => boolean().withDefault(const Constant(true))();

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

  /// Debt entries only (debtOut, debtIn): the debt whose money moved.
  TextColumn get debtId => text().nullable()();

  /// An entry added from a repeating payment: that payment's id. Its own id
  /// is the payment's id and the due day (see occurrenceId), so two phones
  /// adding the same due payment change one entry.
  TextColumn get recurringId => text().nullable()();

  /// Where the entry was made, when not in the app: 'telegram' for the bot.
  TextColumn get source => text().nullable()();

  /// The day the money moved (local date at midnight).
  DateTimeColumn get date => dateTime()();
  TextColumn get note => text().withDefault(const Constant(''))();
  TextColumn get createdBy => text().withDefault(const Constant(''))();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
  BoolColumn get deleted => boolean().withDefault(const Constant(false))();

  /// True until the server has this version of the record.
  BoolColumn get dirty => boolean().withDefault(const Constant(true))();

  @override
  Set<Column> get primaryKey => {id};
}

/// Money lent to someone ("lent") or borrowed from someone ("borrowed").
/// Each family member keeps their own; a debt between two members is written
/// by each of them on their own side. The money that moved is kept as
/// entries with the debt's id: lending and paying back a borrowed debt take
/// money out of an account (debtOut), borrowing and being paid back put it in
/// (debtIn). Debts never count as spending or income.
class Debts extends Table {
  TextColumn get id => text()();

  /// lent or borrowed.
  TextColumn get direction => text()();

  /// Who the money went to or came from, as typed.
  TextColumn get personName => text()();

  /// How much was lent or borrowed, in the currency's smallest unit.
  IntColumn get amount => integer()();
  TextColumn get currencyId => text()();

  /// The day it was lent or borrowed.
  DateTimeColumn get date => dateTime()();

  /// The day it should be paid back, if one was agreed.
  DateTimeColumn get dueDate => dateTime().nullable()();
  TextColumn get note => text().withDefault(const Constant(''))();
  TextColumn get createdBy => text().withDefault(const Constant(''))();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
  BoolColumn get deleted => boolean().withDefault(const Constant(false))();

  /// True until the server has this version of the record.
  BoolColumn get dirty => boolean().withDefault(const Constant(true))();

  @override
  Set<Column> get primaryKey => {id};
}

/// A repeating payment ("takroriy toʻlov"): an expense, income or transfer
/// that comes due every week, month or year from [startDate] on. Nothing is
/// added by itself: on the due day the person who set it up is reminded, and
/// whoever may add to its account adds it with one tap (or skips it). Each
/// due day handled leaves an entry with the occurrence id, a deleted one for
/// a skipped day.
class Recurrings extends Table {
  TextColumn get id => text()();

  /// expense, income or transfer.
  TextColumn get type => text()();

  /// weekly, monthly or yearly.
  TextColumn get frequency => text()();

  /// Whole number in the account currency's smallest unit, always positive.
  IntColumn get amount => integer()();
  TextColumn get currencyId => text()();
  TextColumn get accountId => text()();
  TextColumn get categoryId => text().nullable()();
  TextColumn get toAccountId => text().nullable()();
  IntColumn get toAmount => integer().nullable()();

  /// The first due day; the later ones follow from it (a monthly payment on
  /// the 31st falls on the last day of shorter months).
  DateTimeColumn get startDate => dateTime()();
  TextColumn get note => text().withDefault(const Constant(''))();
  TextColumn get createdBy => text().withDefault(const Constant(''))();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
  BoolColumn get deleted => boolean().withDefault(const Constant(false))();

  /// True until the server has this version of the record.
  BoolColumn get dirty => boolean().withDefault(const Constant(true))();

  @override
  Set<Column> get primaryKey => {id};
}

/// A monthly spending limit for one category. The limit set for a month
/// also holds for the months after it, until another is set; a limit of 0
/// means no limit from that month on. The id is the category id and the month joined by ":", so
/// two phones setting the same month change one record.
class Budgets extends Table {
  TextColumn get id => text()();
  TextColumn get categoryId => text()();

  /// The first month it holds for, as "2026-12".
  TextColumn get month => text()();

  /// Whole number in the currency's smallest unit; 0 = no limit.
  IntColumn get amount => integer()();
  TextColumn get currencyId => text()();
  DateTimeColumn get updatedAt => dateTime()();
  BoolColumn get deleted => boolean().withDefault(const Constant(false))();

  /// True until the server has this version of the record.
  BoolColumn get dirty => boolean().withDefault(const Constant(true))();

  @override
  Set<Column> get primaryKey => {id};
}

/// The rate of one currency for one month: how many whole units of the main
/// currency one whole unit of it was worth ("12800" for a dollar in soʻm).
/// A month with no rate uses the last rate typed before it. The id is the
/// currency id and the month joined by ":", so two phones typing the same
/// month change one record.
class Rates extends Table {
  TextColumn get id => text()();
  TextColumn get currencyId => text()();

  /// "2026-12".
  TextColumn get month => text()();

  /// A decimal number written with a dot, such as "12800" or "142.5".
  TextColumn get rate => text()();

  /// The main currency the rate is to. A rate typed before the family
  /// changed its main currency is not used.
  TextColumn get baseCurrencyId => text()();
  TextColumn get enteredBy => text().withDefault(const Constant(''))();
  DateTimeColumn get updatedAt => dateTime()();
  BoolColumn get deleted => boolean().withDefault(const Constant(false))();

  /// True until the server has this version of the record.
  BoolColumn get dirty => boolean().withDefault(const Constant(true))();

  @override
  Set<Column> get primaryKey => {id};
}

/// A savings goal. The money saved is the balance of its account, filled by
/// transfers into it.
class Goals extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();

  /// Whole number in the account currency's smallest unit.
  IntColumn get target => integer()();
  TextColumn get currencyId => text()();
  TextColumn get accountId => text()();
  DateTimeColumn get targetDate => dateTime().nullable()();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
  BoolColumn get deleted => boolean().withDefault(const Constant(false))();

  /// True until the server has this version of the record.
  BoolColumn get dirty => boolean().withDefault(const Constant(true))();

  @override
  Set<Column> get primaryKey => {id};
}

/// One item on the family's shopping list (bozorlik roʻyxati), typed as
/// free text such as "Sut 2 l". Everyone in the family adds, ticks, changes
/// and removes items; ticked items stay on the list, greyed, until the trip
/// is finished or they are cleared.
class ShoppingItems extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  BoolColumn get checked => boolean().withDefault(const Constant(false))();

  /// The catalog product's key ("sabzi"), the family's own product's id
  /// ("o:…"), or null for an item that is only text (from before the
  /// catalog, or from the Telegram bot), which is read with
  /// parseShoppingLine when shown.
  TextColumn get productId => text().nullable()();
  RealColumn get quantity => real().nullable()();

  /// A unit key from shopping_catalog.dart (kg, g, l, dona, bog, quti).
  TextColumn get unit => text().nullable()();

  /// The group it is listed under (shopping_catalog.dart).
  TextColumn get groupKey => text().nullable()();

  /// Who ticked it (auth user id), empty when not ticked.
  TextColumn get checkedBy => text().withDefault(const Constant(''))();
  TextColumn get createdBy => text().withDefault(const Constant(''))();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
  BoolColumn get deleted => boolean().withDefault(const Constant(false))();

  /// True until the server has this version of the record.
  BoolColumn get dirty => boolean().withDefault(const Constant(true))();

  @override
  Set<Column> get primaryKey => {id};
}

/// A product the family keeps: one they typed that is not in the catalog
/// (id "o:" and its name), or a catalog product they made a favourite (id
/// is its catalog key).
class ShoppingProducts extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get groupKey => text()();
  TextColumn get unit => text()();
  BoolColumn get favorite => boolean().withDefault(const Constant(false))();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
  BoolColumn get deleted => boolean().withDefault(const Constant(false))();
  BoolColumn get dirty => boolean().withDefault(const Constant(true))();

  @override
  Set<Column> get primaryKey => {id};
}

/// A saved list, such as "Haftalik bozor", that fills the list again.
class ShoppingTemplates extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();

  /// The items, as a JSON list of ShopLine.
  TextColumn get itemsJson => text()();
  TextColumn get createdBy => text().withDefault(const Constant(''))();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
  BoolColumn get deleted => boolean().withDefault(const Constant(false))();
  BoolColumn get dirty => boolean().withDefault(const Constant(true))();

  @override
  Set<Column> get primaryKey => {id};
}

/// A finished shopping trip: what was bought, when, by whom, and the
/// expense it was saved as.
class ShoppingTrips extends Table {
  TextColumn get id => text()();
  DateTimeColumn get finishedAt => dateTime()();

  /// The expense the trip was saved as, if any (the first, when it was
  /// split into one per category).
  TextColumn get entryId => text().nullable()();

  /// Every expense it was saved as, comma-separated.
  TextColumn get entryIds => text().nullable()();

  /// The store, from the cheque.
  TextColumn get store => text().nullable()();

  /// What the whole trip cost, in soʻm.
  IntColumn get total => integer().nullable()();

  /// The items, as a JSON list of ShopLine.
  TextColumn get itemsJson => text()();
  TextColumn get createdBy => text().withDefault(const Constant(''))();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
  BoolColumn get deleted => boolean().withDefault(const Constant(false))();
  BoolColumn get dirty => boolean().withDefault(const Constant(true))();

  @override
  Set<Column> get primaryKey => {id};
}

/// Which expense category a shopping group's items are saved in when a trip
/// is split (id is the group's key). A group with none goes to the food
/// category.
class ShoppingGroupCategories extends Table {
  TextColumn get id => text()();
  TextColumn get categoryId => text()();
  DateTimeColumn get updatedAt => dateTime()();
  BoolColumn get deleted => boolean().withDefault(const Constant(false))();
  BoolColumn get dirty => boolean().withDefault(const Constant(true))();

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

/// debtOut and debtIn move a debt's money; they are made from the Qarzlar
/// screen, never from the Add sheet.
enum EntryType {
  expense,
  income,
  transfer,
  debtOut,
  debtIn;

  bool get isDebt => this == debtOut || this == debtIn;
}

enum DebtDirection { lent, borrowed }

/// How often a repeating payment comes due.
enum Frequency { weekly, monthly, yearly }

enum AccountType { cash, card, savings }

const settingMainCurrency = 'main_currency';
const settingLastAccount = 'last_account';

/// Where the next sync fetches from; 0 fetches everything again.
const settingSyncSince = 'sync_since';
String settingLastCategory(EntryType type) => 'last_category_${type.name}';

/// An account with its balance worked out from its entries.
class AccountBalance {
  const AccountBalance(this.account, this.balance);
  final Account account;
  final int balance;
}

/// Kinds of record synced with the server.
const kindCurrency = 'currency';
const kindAccount = 'account';
const kindCategory = 'category';
const kindBudget = 'budget';
const kindGoal = 'goal';
const kindRate = 'rate';
const kindDebt = 'debt';
const kindRecurring = 'recurring';
const kindEntry = 'entry';
const kindShopping = 'shopping_item';
const kindShopProduct = 'shopping_product';
const kindShopTemplate = 'shopping_template';
const kindShopTrip = 'shopping_trip';
const kindShopGroup = 'shopping_group';

/// The most items a template or a trip keeps (the server's limit).
const shopLinesMax = 300;

/// The longest text one shopping list item may have (the server's limit).
const shoppingNameMax = 200;

/// "2026-12" for December 2026.
String monthKey(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}';

/// Each subcategory's main category, by id, among [categories] (deleted ones
/// left out). A category whose parent is missing, is itself a subcategory or
/// is of another kind counts as a main category.
Map<String, String> subcategoryParents(Iterable<Category> categories) {
  final byId = {
    for (final c in categories)
      if (!c.deleted) c.id: c,
  };
  return {
    for (final c in byId.values)
      if (c.parentId case final p?)
        if (byId[p] case final parent?)
          if (parent.id != c.id &&
              parent.parentId == null &&
              parent.kind == c.kind)
            c.id: parent.id,
  };
}

/// Spending per category and currency: category id -> currency id -> amount.
typedef SpentByCategory = Map<String, Map<String, int>>;

void addSpent(SpentByCategory into, String category, String currency, int v) {
  final m = into.putIfAbsent(category, () => {});
  m[currency] = (m[currency] ?? 0) + v;
}

/// A record to send to the server.
class LocalChange {
  LocalChange(this.kind, this.id, this.data, this.deleted, this.updatedAt);

  factory LocalChange.of(
    String kind,
    String id,
    Map<String, dynamic> json,
    DateTime updatedAt,
  ) {
    final data = Map<String, dynamic>.of(json)..remove('dirty');
    final deleted = data.remove('deleted') == true;
    return LocalChange(kind, id, data, deleted, updatedAt);
  }

  final String kind;
  final String id;
  final Map<String, dynamic> data;
  final bool deleted;
  final DateTime updatedAt;
}

/// A record fetched from the server.
class RemoteRecord {
  RemoteRecord({
    required this.kind,
    required this.id,
    required this.data,
    required this.deleted,
    required this.updatedAt,
    this.createdBy,
  });

  final String kind;
  final String id;
  final Map<String, dynamic> data;
  final bool deleted;
  final DateTime updatedAt;
  final String? createdBy;
}

/// One shopping list item's text, tidied: spaces joined, the first letter
/// made capital, cut at [shoppingNameMax].
String cleanShoppingName(String text) {
  var t = text.trim().replaceAll(RegExp(r'\s+'), ' ');
  if (t.isEmpty) return t;
  t = t[0].toUpperCase() + t.substring(1);
  return t.length > shoppingNameMax ? t.substring(0, shoppingNameMax) : t;
}

/// Splits typed text into items, at new lines and commas. A comma between
/// digits ("1,5 kg") is a decimal, not a split.
List<String> splitShoppingText(String text) => [
  for (final piece in text.split(RegExp(r'\n|,(?!\d)|(?<!\d),')))
    if (cleanShoppingName(piece) case final n when n.isNotEmpty) n,
];

/// A shopping list item as the list shows it: its product worked out, for
/// items typed before the catalog or in the Telegram bot too.
class ShopView {
  const ShopView({
    required this.item,
    required this.name,
    required this.productId,
    required this.group,
    required this.quantity,
    required this.unit,
  });

  final ShoppingItem item;
  final String name;
  final String? productId;
  final ShopGroup group;
  final double? quantity;
  final String? unit;

  String get emoji => productByKey(productId)?.shownEmoji ?? group.emoji;

  /// "2 kg", or empty.
  String get qty => qtyLabel(quantity, unit);

  /// "Sariq sabzi 2 kg".
  String get label => qty.isEmpty ? name : '$name $qty';

  ShopLine get line => ShopLine(
    name: name,
    groupKey: group.key,
    productId: productId,
    quantity: quantity,
    unit: unit,
  );
}

/// [item] as the list shows it. [own] is the family's own products by id,
/// whose groups they may have changed.
ShopView shopViewOf(ShoppingItem item, Map<String, ShoppingProduct> own) {
  if (item.productId case final id?) {
    final product = productByKey(id);
    return ShopView(
      item: item,
      name: item.name,
      productId: id,
      group: groupByKey(
        own[id]?.groupKey ?? item.groupKey ?? product?.group,
      ),
      quantity: item.quantity,
      unit: item.unit,
    );
  }
  final parsed = parseShoppingLine(item.name);
  final id = parsed.product?.key ?? ownProductId(parsed.name);
  return ShopView(
    item: item,
    name: parsed.name,
    productId: id,
    group: groupByKey(own[id]?.groupKey ?? parsed.groupKey),
    quantity: parsed.quantity,
    unit: parsed.unit,
  );
}

const _uuid = Uuid();
String newId() => _uuid.v4();

bool _sameEntries(List<Entry> a, List<Entry> b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}

/// Midnight of the given day, so entries group by day.
DateTime dayOf(DateTime d) => DateTime(d.year, d.month, d.day);

@DriftDatabase(
  tables: [
    Currencies,
    Rates,
    Accounts,
    Categories,
    Entries,
    Budgets,
    Goals,
    Debts,
    Recurrings,
    ShoppingItems,
    ShoppingProducts,
    ShoppingTemplates,
    ShoppingTrips,
    ShoppingGroupCategories,
    Settings,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.e, {this.currentUser = _noUser});

  /// The phone's own database file.
  factory AppDatabase.onPhone({String Function() currentUser = _noUser}) =>
      AppDatabase(
        driftDatabase(
          name: 'oila_moliya',
          // The Telegram Mini App (web build) keeps its copy in the browser;
          // build-miniapp puts these two files beside index.html.
          web: DriftWebOptions(
            sqlite3Wasm: Uri.parse('sqlite3.wasm'),
            driftWorker: Uri.parse('drift_worker.js'),
          ),
        ),
        currentUser: currentUser,
      );

  /// Who is signed in, saved on each entry they make.
  final String Function() currentUser;

  static String _noUser() => '';

  @override
  int get schemaVersion => 11;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) async {
      await m.createAll();
      await insertStartingData(this);
    },
    onUpgrade: (m, from, to) async {
      if (from < 2) {
        // Stage 3: every record made so far is new to the server, so it
        // starts dirty and is sent when the family is created.
        await m.addColumn(currencies, currencies.dirty);
        await m.addColumn(accounts, accounts.dirty);
        await m.addColumn(categories, categories.dirty);
        await m.addColumn(entries, entries.dirty);
        await m.addColumn(accounts, accounts.ownerUserId);
      }
      if (from < 3) {
        // Stage 4: limits and goals. The app before this one skipped them
        // when they came from the server, so everything is fetched again.
        await m.createTable(budgets);
        await m.createTable(goals);
        await customStatement(
          "UPDATE settings SET value = '0' WHERE key = '$settingSyncSince'",
        );
      }
      if (from < 4) {
        // Stage 5: monthly rates, which the app before this one skipped.
        await m.createTable(rates);
        await customStatement(
          "UPDATE settings SET value = '0' WHERE key = '$settingSyncSince'",
        );
      }
      if (from < 5) {
        // Debts. The server sends them only to this version of the app, so
        // everything is fetched again to get them.
        await m.createTable(debts);
        await m.addColumn(entries, entries.debtId);
        await customStatement(
          "UPDATE settings SET value = '0' WHERE key = '$settingSyncSince'",
        );
      }
      if (from < 6) {
        // Subcategories. The app before this one dropped a category's
        // parent when it came from the server, so categories are fetched
        // again to get it.
        await m.addColumn(categories, categories.parentId);
        await customStatement(
          "UPDATE settings SET value = '0' WHERE key = '$settingSyncSince'",
        );
      }
      if (from < 7) {
        // Repeating payments, which the app before this one skipped when
        // they came from the server, so everything is fetched again.
        await m.createTable(recurrings);
        await m.addColumn(entries, entries.recurringId);
        await customStatement(
          "UPDATE settings SET value = '0' WHERE key = '$settingSyncSince'",
        );
      }
      if (from < 8) {
        // Where an entry was made (the Telegram bot). Entries are fetched
        // again, so those the bot made before this show where they came from.
        await m.addColumn(entries, entries.source);
        await customStatement(
          "UPDATE settings SET value = '0' WHERE key = '$settingSyncSince'",
        );
      }
      if (from < 9) {
        // The shopping list, which the app before this one skipped when its
        // items came from the server, so everything is fetched again.
        await m.createTable(shoppingItems);
        await customStatement(
          "UPDATE settings SET value = '0' WHERE key = '$settingSyncSince'",
        );
      }
      if (from < 10) {
        // The Smart list: products, quantities, templates and trips.
        // Tables made just above already have the new columns.
        if (from >= 9) {
          await m.addColumn(shoppingItems, shoppingItems.productId);
          await m.addColumn(shoppingItems, shoppingItems.quantity);
          await m.addColumn(shoppingItems, shoppingItems.unit);
          await m.addColumn(shoppingItems, shoppingItems.groupKey);
        }
        await m.createTable(shoppingProducts);
        await m.createTable(shoppingTemplates);
        await m.createTable(shoppingTrips);
      }
      if (from < 11) {
        // Smart list prices: a trip's store, total and expenses, and the
        // category of each group.
        if (from >= 10) {
          await m.addColumn(shoppingTrips, shoppingTrips.entryIds);
          await m.addColumn(shoppingTrips, shoppingTrips.store);
          await m.addColumn(shoppingTrips, shoppingTrips.total);
        }
        await m.createTable(shoppingGroupCategories);
      }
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
          dirty: const Value(true),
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
          dirty: const Value(true),
          deleted: const Value(true),
          updatedAt: Value(DateTime.now()),
        ),
      );

  // ------------------------------------------------------------------- rates

  Stream<List<Rate>> watchRates() =>
      (select(rates)..where((r) => r.deleted.equals(false))).watch();

  /// Sets [currencyId]'s rate for [month] to [rate] whole units of
  /// [baseCurrencyId] (the main currency) for one whole unit.
  Future<void> saveRate({
    required String currencyId,
    required String month,
    required String rate,
    required String baseCurrencyId,
  }) async {
    final value = num.tryParse(rate);
    if (value == null || value <= 0) {
      throw ArgumentError('a rate must be a positive number');
    }
    await into(rates).insertOnConflictUpdate(
      RatesCompanion.insert(
        id: '$currencyId:$month',
        currencyId: currencyId,
        month: month,
        rate: rate,
        baseCurrencyId: baseCurrencyId,
        enteredBy: Value(currentUser()),
        updatedAt: DateTime.now(),
        deleted: const Value(false),
        dirty: const Value(true),
      ),
    );
  }

  /// Takes the rate typed for [currencyId] in [month] off; the month then
  /// uses the last rate before it.
  Future<void> deleteRate(String currencyId, String month) =>
      (update(rates)..where((r) => r.id.equals('$currencyId:$month'))).write(
        RatesCompanion(
          dirty: const Value(true),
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
  + COALESCE((SELECT SUM(CASE WHEN e.type IN ('income', 'debtIn') THEN e.amount ELSE -e.amount END)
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
    String? ownerUserId,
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
          ownerUserId: Value(ownerUserId),
          sortOrder: Value(count),
          createdAt: now,
          updatedAt: now,
        ),
      );
      return newAccountId;
    }
    await (update(accounts)..where((a) => a.id.equals(id))).write(
      AccountsCompanion(
        dirty: const Value(true),
        name: Value(name),
        type: Value(type.name),
        currencyId: Value(currencyId),
        openingBalance: Value(openingBalance),
        ownerUserId: Value(ownerUserId),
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
          dirty: const Value(true),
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
    String? parentId,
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
          parentId: Value(parentId),
          updatedAt: now,
        ),
      );
      return newCategoryId;
    }
    await (update(categories)..where((c) => c.id.equals(id))).write(
      CategoriesCompanion(
        dirty: const Value(true),
        name: Value(name),
        icon: Value(icon),
        color: Value(color),
        hidden: Value(hidden),
        parentId: Value(parentId),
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
          dirty: const Value(true),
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
    String? recurringId,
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
      dirty: const Value(true),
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
      // An id given for an entry not on the phone yet is a repeating
      // payment's due day being added.
      final exists =
          id != null &&
          await (select(
                entries,
              )..where((e) => e.id.equals(id))).getSingleOrNull() !=
              null;
      if (!exists) {
        await into(entries).insert(
          values.copyWith(
            id: Value(entryId),
            createdBy: Value(currentUser()),
            createdAt: Value(now),
            recurringId: Value(recurringId),
          ),
        );
      } else {
        await (update(entries)..where((e) => e.id.equals(id))).write(
          values.copyWith(deleted: const Value(false)),
        );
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
          dirty: const Value(true),
          deleted: Value(deleted),
          updatedAt: Value(DateTime.now()),
        ),
      );

  // ----------------------------------------------------------------- budgets

  Stream<List<Budget>> watchBudgets() =>
      (select(budgets)..where((b) => b.deleted.equals(false))).watch();

  /// Sets [categoryId]'s limit from [month] on (0 removes it from then on).
  Future<void> saveBudget({
    required String categoryId,
    required String month,
    required int amount,
    required String currencyId,
  }) async {
    if (amount < 0) throw ArgumentError('a limit cannot be negative');
    await into(budgets).insertOnConflictUpdate(
      BudgetsCompanion.insert(
        id: '$categoryId:$month',
        categoryId: categoryId,
        month: month,
        amount: amount,
        currencyId: currencyId,
        updatedAt: DateTime.now(),
        deleted: const Value(false),
        dirty: const Value(true),
      ),
    );
  }

  /// Expenses on this phone from [from] up to (not including) [to], added up
  /// per category and currency. With [onlyUnsent], only those the server
  /// does not have yet.
  Future<SpentByCategory> spentOnPhone(
    DateTime from,
    DateTime to, {
    bool onlyUnsent = false,
  }) async {
    final q = select(entries)
      ..where(
        (e) =>
            e.deleted.equals(false) &
            e.type.equals(EntryType.expense.name) &
            e.categoryId.isNotNull() &
            e.date.isBiggerOrEqualValue(from) &
            e.date.isSmallerThanValue(to),
      );
    if (onlyUnsent) q.where((e) => e.dirty.equals(true));
    final out = <String, Map<String, int>>{};
    for (final e in await q.get()) {
      addSpent(out, e.categoryId!, e.currencyId, e.amount);
    }
    return out;
  }

  // ------------------------------------------------------------------- goals

  Stream<List<Goal>> watchGoals() =>
      (select(goals)
            ..where((g) => g.deleted.equals(false))
            ..orderBy([
              (g) => OrderingTerm(expression: g.sortOrder),
              (g) => OrderingTerm(expression: g.createdAt),
            ]))
          .watch();

  Future<String> saveGoal({
    String? id,
    required String name,
    required int target,
    required String accountId,
    DateTime? targetDate,
  }) async {
    if (target <= 0) throw ArgumentError('a goal needs a target');
    final account = await (select(
      accounts,
    )..where((a) => a.id.equals(accountId))).getSingle();
    final now = DateTime.now();
    final values = GoalsCompanion(
      dirty: const Value(true),
      name: Value(name.trim()),
      target: Value(target),
      currencyId: Value(account.currencyId),
      accountId: Value(accountId),
      targetDate: Value(targetDate == null ? null : dayOf(targetDate)),
      updatedAt: Value(now),
    );
    if (id == null) {
      final goalId = newId();
      final count = await goals.count().getSingle();
      await into(goals).insert(
        values.copyWith(
          id: Value(goalId),
          sortOrder: Value(count),
          createdAt: Value(now),
        ),
      );
      return goalId;
    }
    await (update(goals)..where((g) => g.id.equals(id))).write(values);
    return id;
  }

  /// Removes the goal; its account and the money in it stay.
  Future<void> deleteGoal(String id) =>
      (update(goals)..where((g) => g.id.equals(id))).write(
        GoalsCompanion(
          dirty: const Value(true),
          deleted: const Value(true),
          updatedAt: Value(DateTime.now()),
        ),
      );

  // -------------------------------------------------------------- recurring

  Stream<List<Recurring>> watchRecurrings() =>
      (select(recurrings)
            ..where((r) => r.deleted.equals(false))
            ..orderBy([(r) => OrderingTerm(expression: r.createdAt)]))
          .watch();

  /// The ids of every entry made from a repeating payment, deleted ones
  /// included: each stands for a due day already handled (added or skipped).
  Stream<Set<String>> watchRecurringEntryIds() {
    final q = selectOnly(entries)
      ..addColumns([entries.id])
      ..where(entries.recurringId.isNotNull());
    // Only a change of the ids counts, so deleting an ordinary entry does
    // not rebuild every screen while its list is still catching up.
    return q
        .watch()
        .map((rows) => {for (final r in rows) r.read(entries.id)!})
        .distinct((a, b) => a.length == b.length && a.containsAll(b));
  }

  /// Adds a repeating payment, or changes the one with [id]. A change
  /// counts from [startDate] on; entries already added stay as they are.
  Future<String> saveRecurring({
    String? id,
    required EntryType type,
    required Frequency frequency,
    required int amount,
    required String accountId,
    String? categoryId,
    String? toAccountId,
    int? toAmount,
    required DateTime startDate,
    String note = '',
  }) async {
    if (amount <= 0) throw ArgumentError('amount must be positive');
    if (type.isDebt) throw ArgumentError('debts do not repeat');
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
    final values = RecurringsCompanion(
      dirty: const Value(true),
      type: Value(type.name),
      frequency: Value(frequency.name),
      amount: Value(amount),
      currencyId: Value(account.currencyId),
      accountId: Value(accountId),
      categoryId: Value(isTransfer ? null : categoryId),
      toAccountId: Value(isTransfer ? toAccountId : null),
      toAmount: Value(isTransfer ? toAmount : null),
      startDate: Value(dayOf(startDate)),
      note: Value(note.trim()),
      updatedAt: Value(now),
    );
    final planId = id ?? newId();
    if (id == null) {
      await into(recurrings).insert(
        values.copyWith(
          id: Value(planId),
          createdBy: Value(currentUser()),
          createdAt: Value(now),
        ),
      );
    } else {
      await (update(recurrings)..where((r) => r.id.equals(id))).write(values);
    }
    return planId;
  }

  /// Stops a repeating payment. Entries already added stay.
  Future<void> deleteRecurring(String id) =>
      (update(recurrings)..where((r) => r.id.equals(id))).write(
        RecurringsCompanion(
          dirty: const Value(true),
          deleted: const Value(true),
          updatedAt: Value(DateTime.now()),
        ),
      );

  /// Adds [plan]'s payment due on [due] with the amounts and day given (the
  /// plan's own unless changed).
  Future<String> addDuePayment(
    Recurring plan,
    DateTime due, {
    int? amount,
    int? toAmount,
    DateTime? date,
    String? note,
    String? categoryId,
  }) => saveEntry(
    id: occurrenceId(plan.id, due),
    recurringId: plan.id,
    type: EntryType.values.byName(plan.type),
    amount: amount ?? plan.amount,
    accountId: plan.accountId,
    categoryId: categoryId ?? plan.categoryId,
    toAccountId: plan.toAccountId,
    toAmount: toAmount ?? plan.toAmount,
    date: date ?? due,
    note: note ?? plan.note,
  );

  /// Skips [plan]'s payment due on [due]: a deleted entry marks the day as
  /// handled on every phone, and no money moves.
  Future<void> skipDuePayment(Recurring plan, DateTime due) async {
    final id = occurrenceId(plan.id, due);
    final now = DateTime.now();
    await into(entries).insert(
      EntriesCompanion.insert(
        id: id,
        type: plan.type,
        amount: plan.amount,
        currencyId: plan.currencyId,
        accountId: plan.accountId,
        categoryId: Value(plan.categoryId),
        toAccountId: Value(plan.toAccountId),
        toAmount: Value(plan.toAmount),
        recurringId: Value(plan.id),
        date: dayOf(due),
        note: Value(plan.note),
        createdBy: Value(currentUser()),
        createdAt: now,
        updatedAt: now,
        deleted: const Value(true),
        dirty: const Value(true),
      ),
      mode: InsertMode.insertOrIgnore,
    );
  }

  // ------------------------------------------------------------------- debts

  Stream<List<Debt>> watchDebts() =>
      (select(debts)
            ..where((d) => d.deleted.equals(false))
            ..orderBy([(d) => OrderingTerm.desc(d.date)]))
          .watch();

  /// Every entry that moved a debt's money, oldest first.
  Stream<List<Entry>> watchDebtEntries() =>
      (select(entries)
            ..where((e) => e.deleted.equals(false) & e.debtId.isNotNull())
            ..orderBy([
              (e) => OrderingTerm(expression: e.date),
              (e) => OrderingTerm(expression: e.createdAt),
            ]))
          .watch()
          .distinct(_sameEntries);

  /// The entry type that opens [direction]'s debt: lending takes money out,
  /// borrowing puts it in. A repayment is the other one.
  static EntryType openingType(DebtDirection direction) =>
      direction == DebtDirection.lent ? EntryType.debtOut : EntryType.debtIn;

  static EntryType repaymentType(DebtDirection direction) =>
      direction == DebtDirection.lent ? EntryType.debtIn : EntryType.debtOut;

  /// Adds a debt, or changes the one with [id]. With [accountId], the money
  /// moves through that account (lent money leaves it, borrowed money
  /// arrives in it) and the debt takes the account's currency; without one,
  /// it is only written down, for a debt from before the app.
  Future<String> saveDebt({
    String? id,
    required DebtDirection direction,
    required String personName,
    required int amount,
    String? currencyId,
    String? accountId,
    required DateTime date,
    DateTime? dueDate,
    String note = '',
  }) async {
    if (amount <= 0) throw ArgumentError('amount must be positive');
    if (personName.trim().isEmpty) throw ArgumentError('a debt needs a name');
    String currency;
    if (accountId != null) {
      final account = await (select(
        accounts,
      )..where((a) => a.id.equals(accountId))).getSingle();
      currency = account.currencyId;
    } else if (currencyId != null) {
      currency = currencyId;
    } else {
      throw ArgumentError('a debt needs an account or a currency');
    }
    final now = DateTime.now();
    final debtId = id ?? newId();
    final opening = openingType(direction);
    await transaction(() async {
      final values = DebtsCompanion(
        dirty: const Value(true),
        direction: Value(direction.name),
        personName: Value(personName.trim()),
        amount: Value(amount),
        currencyId: Value(currency),
        date: Value(dayOf(date)),
        dueDate: Value(dueDate == null ? null : dayOf(dueDate)),
        note: Value(note.trim()),
        updatedAt: Value(now),
      );
      if (id == null) {
        await into(debts).insert(
          values.copyWith(
            id: Value(debtId),
            createdBy: Value(currentUser()),
            createdAt: Value(now),
          ),
        );
      } else {
        await (update(debts)..where((d) => d.id.equals(id))).write(values);
      }
      // The entry that moved the money when the debt was made.
      final existing =
          await (select(entries)..where(
                (e) =>
                    e.debtId.equals(debtId) &
                    e.type.isIn([
                      EntryType.debtOut.name,
                      EntryType.debtIn.name,
                    ]) &
                    e.deleted.equals(false),
              ))
              .get();
      final openingEntry = existing
          .where((e) => e.type == opening.name)
          .fold<Entry?>(
            null,
            (a, e) => a == null || e.createdAt.isBefore(a.createdAt) ? e : a,
          );
      if (accountId == null) {
        if (openingEntry != null) {
          await (update(
            entries,
          )..where((e) => e.id.equals(openingEntry.id))).write(
            EntriesCompanion(
              dirty: const Value(true),
              deleted: const Value(true),
              updatedAt: Value(now),
            ),
          );
        }
        return;
      }
      final entryValues = EntriesCompanion(
        dirty: const Value(true),
        type: Value(opening.name),
        amount: Value(amount),
        currencyId: Value(currency),
        accountId: Value(accountId),
        categoryId: const Value(null),
        toAccountId: const Value(null),
        toAmount: const Value(null),
        debtId: Value(debtId),
        date: Value(dayOf(date)),
        updatedAt: Value(now),
      );
      if (openingEntry == null) {
        await into(entries).insert(
          entryValues.copyWith(
            id: Value(newId()),
            createdBy: Value(currentUser()),
            createdAt: Value(now),
          ),
        );
      } else {
        await (update(
          entries,
        )..where((e) => e.id.equals(openingEntry.id))).write(entryValues);
      }
    });
    return debtId;
  }

  /// Records [amount] of the debt [debtId] paid back through [accountId]:
  /// money comes in for a debt someone owes you, and goes out for one you
  /// owe. The account must be in the debt's currency.
  Future<String> addRepayment({
    required String debtId,
    required int amount,
    required String accountId,
    required DateTime date,
    String note = '',
  }) async {
    if (amount <= 0) throw ArgumentError('amount must be positive');
    final debt = await (select(
      debts,
    )..where((d) => d.id.equals(debtId))).getSingle();
    final account = await (select(
      accounts,
    )..where((a) => a.id.equals(accountId))).getSingle();
    if (account.currencyId != debt.currencyId) {
      throw ArgumentError('the account must be in the debt\'s currency');
    }
    final now = DateTime.now();
    final entryId = newId();
    await into(entries).insert(
      EntriesCompanion.insert(
        id: entryId,
        type: repaymentType(DebtDirection.values.byName(debt.direction)).name,
        amount: amount,
        currencyId: debt.currencyId,
        accountId: accountId,
        debtId: Value(debtId),
        date: dayOf(date),
        note: Value(note.trim()),
        createdBy: Value(currentUser()),
        createdAt: now,
        updatedAt: now,
      ),
    );
    return entryId;
  }

  /// Removes the debt and every movement of its money, so the accounts go
  /// back to what they were without it.
  Future<void> deleteDebt(String id) => transaction(() async {
    final now = DateTime.now();
    await (update(debts)..where((d) => d.id.equals(id))).write(
      DebtsCompanion(
        dirty: const Value(true),
        deleted: const Value(true),
        updatedAt: Value(now),
      ),
    );
    await (update(
      entries,
    )..where((e) => e.debtId.equals(id) & e.deleted.equals(false))).write(
      EntriesCompanion(
        dirty: const Value(true),
        deleted: const Value(true),
        updatedAt: Value(now),
      ),
    );
  });

  // ------------------------------------------------------------ shopping

  /// The shopping list: items still to buy first, in the order they were
  /// added, then ticked ones.
  Stream<List<ShoppingItem>> watchShoppingItems() =>
      (select(shoppingItems)
            ..where((x) => x.deleted.equals(false))
            ..orderBy([
              (x) => OrderingTerm(expression: x.checked),
              (x) => OrderingTerm(expression: x.createdAt),
            ]))
          .watch();

  /// The family's own products and favourites.
  Stream<List<ShoppingProduct>> watchShoppingProducts() => (select(
    shoppingProducts,
  )..where((x) => x.deleted.equals(false))).watch();

  Future<Map<String, ShoppingProduct>> _ownProducts() async => {
    for (final p in await (select(
      shoppingProducts,
    )..where((x) => x.deleted.equals(false))).get())
      p.id: p,
  };

  /// Adds [text] to the list, one item per line or comma ("sut 2 l, non
  /// 3"). Each piece is read into a product and a quantity; a product
  /// already waiting on the list gets the new quantity added instead of a
  /// second line. Returns the ids of the items added or changed.
  Future<List<String>> addShoppingItems(String text) => addShoppingLines([
    for (final piece in splitShoppingText(text)) ShopLine.parse(piece),
  ]);

  /// Adds [lines] to the list (typed text, a template, a past trip), as
  /// [addShoppingItems] does.
  Future<List<String>> addShoppingLines(List<ShopLine> lines) async {
    final ids = <String>[];
    await transaction(() async {
      final own = await _ownProducts();
      final waiting = [
        for (final i
            in await (select(shoppingItems)..where(
                  (x) => x.deleted.equals(false) & x.checked.equals(false),
                ))
                .get())
          shopViewOf(i, own),
      ];
      final now = DateTime.now();
      for (final (n, line) in lines.indexed) {
        if (line.name.trim().isEmpty) continue;
        // A microsecond apart, so items added together keep their order.
        final at = now.add(Duration(microseconds: n));
        final same = waiting
            .where((v) => v.productId == line.productId)
            .firstOrNull;
        if (same != null) {
          final q = _mergeQty(same, line);
          if (q != null) {
            await _writeItem(same, quantity: q.$1, unit: q.$2, at: at);
            ids.add(same.item.id);
          }
          continue;
        }
        if (isOwnProductId(line.productId) &&
            !own.containsKey(line.productId)) {
          final p = await _putOwnProduct(line, at);
          own[p.id] = p;
        }
        final id = newId();
        final item = ShoppingItemsCompanion.insert(
          id: id,
          name: cleanShoppingName(line.name),
          productId: Value(line.productId),
          quantity: Value(line.quantity),
          unit: Value(line.quantity == null ? null : line.unit),
          groupKey: Value(own[line.productId]?.groupKey ?? line.groupKey),
          createdBy: Value(currentUser()),
          createdAt: at,
          updatedAt: at,
        );
        await into(shoppingItems).insert(item);
        ids.add(id);
        final row = await (select(
          shoppingItems,
        )..where((x) => x.id.equals(id))).getSingle();
        waiting.add(shopViewOf(row, own));
      }
    });
    return ids;
  }

  /// The quantity after adding [line] to [item] already on the list, or
  /// null to leave it: quantities in the same unit are added together, and
  /// an item with none takes the new one.
  (double?, String?)? _mergeQty(ShopView item, ShopLine line) {
    final q = line.quantity;
    if (q == null) return null;
    if (item.quantity == null) return (q, line.unit);
    if (item.unit != line.unit) return null;
    return (item.quantity! + q, line.unit);
  }

  /// Saves [view]'s item with its product worked out, and the new
  /// quantity, name or group.
  Future<void> _writeItem(
    ShopView view, {
    required double? quantity,
    required String? unit,
    String? name,
    String? groupKey,
    DateTime? at,
  }) => (update(shoppingItems)..where((x) => x.id.equals(view.item.id))).write(
    ShoppingItemsCompanion(
      name: Value(name ?? view.name),
      productId: Value(view.productId),
      groupKey: Value(groupKey ?? view.group.key),
      quantity: Value(quantity),
      unit: Value(quantity == null ? null : unit),
      dirty: const Value(true),
      updatedAt: Value(at ?? DateTime.now()),
    ),
  );

  Future<ShoppingProduct> _putOwnProduct(ShopLine line, DateTime at) async {
    final p = ShoppingProduct(
      id: line.productId!,
      name: cleanShoppingName(line.name),
      groupKey: line.groupKey,
      unit: line.unit ?? unitPiece.key,
      favorite: false,
      createdAt: at,
      updatedAt: at,
      deleted: false,
      dirty: true,
    );
    await into(shoppingProducts).insertOnConflictUpdate(p);
    return p;
  }

  /// Picks a catalog or own product from the catalog screen: it goes on
  /// the list with its usual starting quantity, unless it is already
  /// waiting there. Returns the item's id.
  Future<String> addShoppingProduct(ShopLine line) async {
    final own = await _ownProducts();
    final waiting = await (select(
      shoppingItems,
    )..where((x) => x.deleted.equals(false) & x.checked.equals(false))).get();
    for (final i in waiting) {
      if (shopViewOf(i, own).productId == line.productId) return i.id;
    }
    return (await addShoppingLines([line])).first;
  }

  /// Sets an item's quantity (null for none).
  Future<void> setShoppingQuantity(
    String id,
    double? quantity,
    String? unit,
  ) async {
    final item = await (select(
      shoppingItems,
    )..where((x) => x.id.equals(id))).getSingleOrNull();
    if (item == null) return;
    await _writeItem(
      shopViewOf(item, await _ownProducts()),
      quantity: quantity,
      unit: unit,
    );
  }

  /// Changes an item from its edit sheet. A new name is looked up in the
  /// catalog again; a new group for a product of the family's own is kept
  /// for next time too. Blank names are ignored.
  Future<void> updateShoppingItem(
    String id, {
    required String name,
    required double? quantity,
    required String? unit,
    required String groupKey,
  }) async {
    final clean = cleanShoppingName(name);
    if (clean.isEmpty) return;
    await transaction(() async {
      final item = await (select(
        shoppingItems,
      )..where((x) => x.id.equals(id))).getSingleOrNull();
      if (item == null) return;
      final own = await _ownProducts();
      var view = shopViewOf(item, own);
      if (normalizeShopName(clean) != normalizeShopName(view.name)) {
        final p = findProduct(clean);
        view = ShopView(
          item: item,
          name: p?.name ?? clean,
          productId: p?.key ?? ownProductId(clean),
          group: groupByKey(p?.group ?? groupKey),
          quantity: quantity,
          unit: unit,
        );
      }
      final now = DateTime.now();
      if (isOwnProductId(view.productId)) {
        final old = own[view.productId];
        await into(shoppingProducts).insertOnConflictUpdate(
          ShoppingProduct(
            id: view.productId!,
            name: view.name,
            groupKey: groupKey,
            unit: unit ?? old?.unit ?? unitPiece.key,
            favorite: old?.favorite ?? false,
            createdAt: old?.createdAt ?? now,
            updatedAt: now,
            deleted: false,
            dirty: true,
          ),
        );
      }
      await _writeItem(
        view,
        name: view.name,
        quantity: quantity,
        unit: unit,
        groupKey: productByKey(view.productId)?.group ?? groupKey,
        at: now,
      );
    });
  }

  /// Makes a product a favourite, or stops it being one.
  Future<void> setShoppingFavorite(ShopLine product, bool favorite) async {
    final id = product.productId;
    if (id == null) return;
    final now = DateTime.now();
    final old = (await _ownProducts())[id];
    await into(shoppingProducts).insertOnConflictUpdate(
      ShoppingProduct(
        id: id,
        name: old?.name ?? product.name,
        groupKey: old?.groupKey ?? product.groupKey,
        unit: old?.unit ?? product.unit ?? unitPiece.key,
        favorite: favorite,
        createdAt: old?.createdAt ?? now,
        updatedAt: now,
        deleted: false,
        dirty: true,
      ),
    );
  }

  /// Ticks or unticks an item.
  Future<void> setShoppingChecked(String id, bool checked) =>
      (update(shoppingItems)..where((x) => x.id.equals(id))).write(
        ShoppingItemsCompanion(
          checked: Value(checked),
          checkedBy: Value(checked ? currentUser() : ''),
          dirty: const Value(true),
          updatedAt: Value(DateTime.now()),
        ),
      );

  /// Removes items from the list.
  Future<void> deleteShoppingItems(Iterable<String> ids) =>
      (update(shoppingItems)..where((x) => x.id.isIn(ids))).write(
        ShoppingItemsCompanion(
          deleted: const Value(true),
          dirty: const Value(true),
          updatedAt: Value(DateTime.now()),
        ),
      );

  /// Puts removed items back on the list (the undo after removing).
  Future<void> restoreShoppingItems(Iterable<String> ids) =>
      (update(shoppingItems)..where((x) => x.id.isIn(ids))).write(
        ShoppingItemsCompanion(
          deleted: const Value(false),
          dirty: const Value(true),
          updatedAt: Value(DateTime.now()),
        ),
      );

  /// Removes every ticked item from the list. Returns their ids.
  Future<List<String>> clearCheckedShopping() async {
    final ticked =
        await (select(shoppingItems)..where(
              (x) => x.deleted.equals(false) & x.checked.equals(true),
            ))
            .get();
    final ids = [for (final t in ticked) t.id];
    await deleteShoppingItems(ids);
    return ids;
  }

  /// Texts the family typed before, newest first and each once (case
  /// ignored), for suggestions while typing.
  Future<List<String>> shoppingHistory({int limit = 300}) async {
    final rows =
        await (select(shoppingItems)
              ..orderBy([
                (x) => OrderingTerm(
                  expression: x.createdAt,
                  mode: OrderingMode.desc,
                ),
              ])
              ..limit(limit * 3))
            .get();
    final own = await _ownProducts();
    final seen = <String>{};
    return [
      for (final r in rows)
        if (shopViewOf(r, own).name case final n when seen.add(n.toLowerCase()))
          n,
    ].take(limit).toList();
  }

  // --------------------------------------------------- templates and trips

  /// Each group's category, by group key.
  Stream<Map<String, String>> watchShoppingGroupCategories() =>
      (select(shoppingGroupCategories)..where((x) => x.deleted.equals(false)))
          .watch()
          .map((rows) => {for (final r in rows) r.id: r.categoryId});

  /// Sets the category a group's items are saved in.
  Future<void> setShoppingGroupCategory(String group, String categoryId) =>
      into(shoppingGroupCategories).insertOnConflictUpdate(
        ShoppingGroupCategory(
          id: group,
          categoryId: categoryId,
          updatedAt: DateTime.now(),
          deleted: false,
          dirty: true,
        ),
      );

  Stream<List<ShoppingTemplate>> watchShoppingTemplates() =>
      (select(shoppingTemplates)
            ..where((x) => x.deleted.equals(false))
            ..orderBy([(x) => OrderingTerm(expression: x.name)]))
          .watch();

  /// Saves [lines] as a template called [name]. Returns its id.
  Future<String> saveShoppingTemplate(
    String name,
    List<ShopLine> lines,
  ) async {
    final id = newId();
    final now = DateTime.now();
    var n = cleanShoppingName(name);
    if (n.length > 100) n = n.substring(0, 100);
    await into(shoppingTemplates).insert(
      ShoppingTemplatesCompanion.insert(
        id: id,
        name: n,
        itemsJson: encodeShopLines(lines),
        createdBy: Value(currentUser()),
        createdAt: now,
        updatedAt: now,
      ),
    );
    return id;
  }

  Future<void> setShoppingTemplateDeleted(String id, bool deleted) =>
      (update(shoppingTemplates)..where((x) => x.id.equals(id))).write(
        ShoppingTemplatesCompanion(
          deleted: Value(deleted),
          dirty: const Value(true),
          updatedAt: Value(DateTime.now()),
        ),
      );

  /// Past trips, newest first.
  Stream<List<ShoppingTrip>> watchShoppingTrips({int limit = 100}) =>
      (select(shoppingTrips)
            ..where((x) => x.deleted.equals(false))
            ..orderBy([
              (x) => OrderingTerm(
                expression: x.finishedAt,
                mode: OrderingMode.desc,
              ),
            ])
            ..limit(limit))
          .watch();

  /// Keeps a finished trip's items in the history. Returns its id.
  Future<String> recordShoppingTrip(
    List<ShopLine> lines, {
    String? entryId,
    List<String> entryIds = const [],
    String? store,
    int? total,
    DateTime? at,
  }) async {
    final id = newId();
    final now = DateTime.now();
    await into(shoppingTrips).insert(
      ShoppingTripsCompanion.insert(
        id: id,
        finishedAt: at ?? now,
        entryId: Value(entryId ?? entryIds.firstOrNull),
        entryIds: Value(entryIds.isEmpty ? null : entryIds.join(',')),
        store: Value(store),
        total: Value(total),
        itemsJson: encodeShopLines(lines),
        createdBy: Value(currentUser()),
        createdAt: now,
        updatedAt: now,
      ),
    );
    return id;
  }

  // -------------------------------------------------------------------- sync

  /// Records the server does not have yet: setup first, then entries, at
  /// most [limit].
  Future<List<LocalChange>> dirtyRecords({int limit = 200}) async {
    final out = <LocalChange>[];
    int left() => limit - out.length;
    if (left() > 0) {
      for (final r
          in await (select(currencies)
                ..where((x) => x.dirty.equals(true))
                ..limit(left()))
              .get()) {
        out.add(LocalChange.of(kindCurrency, r.id, r.toJson(), r.updatedAt));
      }
    }
    if (left() > 0) {
      for (final r
          in await (select(rates)
                ..where((x) => x.dirty.equals(true))
                ..limit(left()))
              .get()) {
        out.add(LocalChange.of(kindRate, r.id, r.toJson(), r.updatedAt));
      }
    }
    if (left() > 0) {
      for (final r
          in await (select(accounts)
                ..where((x) => x.dirty.equals(true))
                ..limit(left()))
              .get()) {
        out.add(LocalChange.of(kindAccount, r.id, r.toJson(), r.updatedAt));
      }
    }
    if (left() > 0) {
      for (final r
          in await (select(categories)
                ..where((x) => x.dirty.equals(true))
                ..limit(left()))
              .get()) {
        out.add(LocalChange.of(kindCategory, r.id, r.toJson(), r.updatedAt));
      }
    }
    if (left() > 0) {
      for (final r
          in await (select(budgets)
                ..where((x) => x.dirty.equals(true))
                ..limit(left()))
              .get()) {
        out.add(LocalChange.of(kindBudget, r.id, r.toJson(), r.updatedAt));
      }
    }
    if (left() > 0) {
      for (final r
          in await (select(goals)
                ..where((x) => x.dirty.equals(true))
                ..limit(left()))
              .get()) {
        out.add(LocalChange.of(kindGoal, r.id, r.toJson(), r.updatedAt));
      }
    }
    if (left() > 0) {
      for (final r
          in await (select(debts)
                ..where((x) => x.dirty.equals(true))
                ..limit(left()))
              .get()) {
        out.add(LocalChange.of(kindDebt, r.id, r.toJson(), r.updatedAt));
      }
    }
    if (left() > 0) {
      for (final r
          in await (select(recurrings)
                ..where((x) => x.dirty.equals(true))
                ..limit(left()))
              .get()) {
        out.add(LocalChange.of(kindRecurring, r.id, r.toJson(), r.updatedAt));
      }
    }
    if (left() > 0) {
      for (final r
          in await (select(shoppingItems)
                ..where((x) => x.dirty.equals(true))
                ..limit(left()))
              .get()) {
        out.add(LocalChange.of(kindShopping, r.id, r.toJson(), r.updatedAt));
      }
    }
    if (left() > 0) {
      for (final r
          in await (select(shoppingProducts)
                ..where((x) => x.dirty.equals(true))
                ..limit(left()))
              .get()) {
        out.add(
          LocalChange.of(kindShopProduct, r.id, r.toJson(), r.updatedAt),
        );
      }
    }
    if (left() > 0) {
      for (final r
          in await (select(shoppingTemplates)
                ..where((x) => x.dirty.equals(true))
                ..limit(left()))
              .get()) {
        out.add(
          LocalChange.of(kindShopTemplate, r.id, r.toJson(), r.updatedAt),
        );
      }
    }
    if (left() > 0) {
      for (final r
          in await (select(shoppingTrips)
                ..where((x) => x.dirty.equals(true))
                ..limit(left()))
              .get()) {
        out.add(LocalChange.of(kindShopTrip, r.id, r.toJson(), r.updatedAt));
      }
    }
    if (left() > 0) {
      for (final r
          in await (select(shoppingGroupCategories)
                ..where((x) => x.dirty.equals(true))
                ..limit(left()))
              .get()) {
        out.add(LocalChange.of(kindShopGroup, r.id, r.toJson(), r.updatedAt));
      }
    }
    if (left() > 0) {
      for (final r
          in await (select(entries)
                ..where((x) => x.dirty.equals(true))
                ..orderBy([(x) => OrderingTerm(expression: x.createdAt)])
                ..limit(left()))
              .get()) {
        out.add(LocalChange.of(kindEntry, r.id, r.toJson(), r.updatedAt));
      }
    }
    return out;
  }

  /// Marks [sent] as on the server, unless the record changed again since
  /// it was read.
  Future<void> markSent(Iterable<LocalChange> sent) => transaction(() async {
    for (final c in sent) {
      final at = c.updatedAt;
      switch (c.kind) {
        case kindCurrency:
          await (update(currencies)
                ..where((x) => x.id.equals(c.id) & x.updatedAt.equals(at)))
              .write(const CurrenciesCompanion(dirty: Value(false)));
        case kindRate:
          await (update(rates)
                ..where((x) => x.id.equals(c.id) & x.updatedAt.equals(at)))
              .write(const RatesCompanion(dirty: Value(false)));
        case kindAccount:
          await (update(accounts)
                ..where((x) => x.id.equals(c.id) & x.updatedAt.equals(at)))
              .write(const AccountsCompanion(dirty: Value(false)));
        case kindCategory:
          await (update(categories)
                ..where((x) => x.id.equals(c.id) & x.updatedAt.equals(at)))
              .write(const CategoriesCompanion(dirty: Value(false)));
        case kindBudget:
          await (update(budgets)
                ..where((x) => x.id.equals(c.id) & x.updatedAt.equals(at)))
              .write(const BudgetsCompanion(dirty: Value(false)));
        case kindGoal:
          await (update(goals)
                ..where((x) => x.id.equals(c.id) & x.updatedAt.equals(at)))
              .write(const GoalsCompanion(dirty: Value(false)));
        case kindDebt:
          await (update(debts)
                ..where((x) => x.id.equals(c.id) & x.updatedAt.equals(at)))
              .write(const DebtsCompanion(dirty: Value(false)));
        case kindRecurring:
          await (update(recurrings)
                ..where((x) => x.id.equals(c.id) & x.updatedAt.equals(at)))
              .write(const RecurringsCompanion(dirty: Value(false)));
        case kindShopping:
          await (update(shoppingItems)
                ..where((x) => x.id.equals(c.id) & x.updatedAt.equals(at)))
              .write(const ShoppingItemsCompanion(dirty: Value(false)));
        case kindShopProduct:
          await (update(shoppingProducts)
                ..where((x) => x.id.equals(c.id) & x.updatedAt.equals(at)))
              .write(const ShoppingProductsCompanion(dirty: Value(false)));
        case kindShopTemplate:
          await (update(shoppingTemplates)
                ..where((x) => x.id.equals(c.id) & x.updatedAt.equals(at)))
              .write(const ShoppingTemplatesCompanion(dirty: Value(false)));
        case kindShopTrip:
          await (update(shoppingTrips)
                ..where((x) => x.id.equals(c.id) & x.updatedAt.equals(at)))
              .write(const ShoppingTripsCompanion(dirty: Value(false)));
        case kindShopGroup:
          await (update(
            shoppingGroupCategories,
          )..where((x) => x.id.equals(c.id) & x.updatedAt.equals(at))).write(
            const ShoppingGroupCategoriesCompanion(dirty: Value(false)),
          );
        case kindEntry:
          await (update(entries)
                ..where((x) => x.id.equals(c.id) & x.updatedAt.equals(at)))
              .write(const EntriesCompanion(dirty: Value(false)));
      }
    }
  });

  /// Saves records fetched from the server. A record changed on this phone
  /// later than the server's copy is kept, and is sent on the next sync.
  Future<void> applyRemote(List<RemoteRecord> records) => transaction(() async {
    for (final r in records) {
      final json = {
        ...r.data,
        'deleted': r.deleted,
        'dirty': false,
        'updatedAt': r.updatedAt.millisecondsSinceEpoch,
      };
      bool keepLocal(bool? dirty, DateTime? localAt) =>
          dirty == true && localAt != null && localAt.isAfter(r.updatedAt);
      try {
        switch (r.kind) {
          case kindCurrency:
            final local = await (select(
              currencies,
            )..where((x) => x.id.equals(r.id))).getSingleOrNull();
            if (keepLocal(local?.dirty, local?.updatedAt)) continue;
            await into(
              currencies,
            ).insertOnConflictUpdate(Currency.fromJson(json));
          case kindRate:
            final local = await (select(
              rates,
            )..where((x) => x.id.equals(r.id))).getSingleOrNull();
            if (keepLocal(local?.dirty, local?.updatedAt)) continue;
            await into(rates).insertOnConflictUpdate(Rate.fromJson(json));
          case kindAccount:
            final local = await (select(
              accounts,
            )..where((x) => x.id.equals(r.id))).getSingleOrNull();
            if (keepLocal(local?.dirty, local?.updatedAt)) continue;
            await into(accounts).insertOnConflictUpdate(Account.fromJson(json));
          case kindCategory:
            final local = await (select(
              categories,
            )..where((x) => x.id.equals(r.id))).getSingleOrNull();
            if (keepLocal(local?.dirty, local?.updatedAt)) continue;
            await into(
              categories,
            ).insertOnConflictUpdate(Category.fromJson(json));
          case kindBudget:
            final local = await (select(
              budgets,
            )..where((x) => x.id.equals(r.id))).getSingleOrNull();
            if (keepLocal(local?.dirty, local?.updatedAt)) continue;
            await into(budgets).insertOnConflictUpdate(Budget.fromJson(json));
          case kindGoal:
            final local = await (select(
              goals,
            )..where((x) => x.id.equals(r.id))).getSingleOrNull();
            if (keepLocal(local?.dirty, local?.updatedAt)) continue;
            await into(goals).insertOnConflictUpdate(Goal.fromJson(json));
          case kindDebt:
            final local = await (select(
              debts,
            )..where((x) => x.id.equals(r.id))).getSingleOrNull();
            if (keepLocal(local?.dirty, local?.updatedAt)) continue;
            json['createdBy'] = r.createdBy ?? json['createdBy'] ?? '';
            await into(debts).insertOnConflictUpdate(Debt.fromJson(json));
          case kindRecurring:
            final local = await (select(
              recurrings,
            )..where((x) => x.id.equals(r.id))).getSingleOrNull();
            if (keepLocal(local?.dirty, local?.updatedAt)) continue;
            json['createdBy'] = r.createdBy ?? json['createdBy'] ?? '';
            await into(
              recurrings,
            ).insertOnConflictUpdate(Recurring.fromJson(json));
          case kindShopping:
            final local = await (select(
              shoppingItems,
            )..where((x) => x.id.equals(r.id))).getSingleOrNull();
            if (keepLocal(local?.dirty, local?.updatedAt)) continue;
            json['createdBy'] = r.createdBy ?? json['createdBy'] ?? '';
            await into(
              shoppingItems,
            ).insertOnConflictUpdate(ShoppingItem.fromJson(json));
          case kindShopProduct:
            final local = await (select(
              shoppingProducts,
            )..where((x) => x.id.equals(r.id))).getSingleOrNull();
            if (keepLocal(local?.dirty, local?.updatedAt)) continue;
            await into(
              shoppingProducts,
            ).insertOnConflictUpdate(ShoppingProduct.fromJson(json));
          case kindShopTemplate:
            final local = await (select(
              shoppingTemplates,
            )..where((x) => x.id.equals(r.id))).getSingleOrNull();
            if (keepLocal(local?.dirty, local?.updatedAt)) continue;
            json['createdBy'] = r.createdBy ?? json['createdBy'] ?? '';
            await into(
              shoppingTemplates,
            ).insertOnConflictUpdate(ShoppingTemplate.fromJson(json));
          case kindShopTrip:
            final local = await (select(
              shoppingTrips,
            )..where((x) => x.id.equals(r.id))).getSingleOrNull();
            if (keepLocal(local?.dirty, local?.updatedAt)) continue;
            json['createdBy'] = r.createdBy ?? json['createdBy'] ?? '';
            await into(
              shoppingTrips,
            ).insertOnConflictUpdate(ShoppingTrip.fromJson(json));
          case kindShopGroup:
            final local = await (select(
              shoppingGroupCategories,
            )..where((x) => x.id.equals(r.id))).getSingleOrNull();
            if (keepLocal(local?.dirty, local?.updatedAt)) continue;
            await into(
              shoppingGroupCategories,
            ).insertOnConflictUpdate(ShoppingGroupCategory.fromJson(json));
          case kindEntry:
            final local = await (select(
              entries,
            )..where((x) => x.id.equals(r.id))).getSingleOrNull();
            if (keepLocal(local?.dirty, local?.updatedAt)) continue;
            json['createdBy'] = r.createdBy ?? json['createdBy'] ?? '';
            await into(entries).insertOnConflictUpdate(Entry.fromJson(json));
        }
      } on Object {
        // A record this version of the app cannot read is left out.
        continue;
      }
    }
  });

  /// Drops every record the server already has, so it can be fetched again
  /// (when what this person may see has changed). Unsent changes stay.
  Future<void> dropSynced() => transaction(() async {
    await (delete(entries)..where((x) => x.dirty.equals(false))).go();
    await (delete(debts)..where((x) => x.dirty.equals(false))).go();
    await (delete(recurrings)..where((x) => x.dirty.equals(false))).go();
    await (delete(shoppingItems)..where((x) => x.dirty.equals(false))).go();
    await (delete(
      shoppingProducts,
    )..where((x) => x.dirty.equals(false))).go();
    await (delete(
      shoppingTemplates,
    )..where((x) => x.dirty.equals(false))).go();
    await (delete(shoppingTrips)..where((x) => x.dirty.equals(false))).go();
    await (delete(
      shoppingGroupCategories,
    )..where((x) => x.dirty.equals(false))).go();
    await (delete(goals)..where((x) => x.dirty.equals(false))).go();
    await (delete(budgets)..where((x) => x.dirty.equals(false))).go();
    await (delete(accounts)..where((x) => x.dirty.equals(false))).go();
    await (delete(categories)..where((x) => x.dirty.equals(false))).go();
    await (delete(rates)..where((x) => x.dirty.equals(false))).go();
    await (delete(currencies)..where((x) => x.dirty.equals(false))).go();
  });

  /// Empties the phone before it joins a family, whose records then come
  /// from the server.
  Future<void> wipeAll() => transaction(() async {
    await delete(entries).go();
    await delete(debts).go();
    await delete(recurrings).go();
    await delete(shoppingItems).go();
    await delete(shoppingProducts).go();
    await delete(shoppingTemplates).go();
    await delete(shoppingTrips).go();
    await delete(shoppingGroupCategories).go();
    await delete(goals).go();
    await delete(budgets).go();
    await delete(accounts).go();
    await delete(categories).go();
    await delete(rates).go();
    await delete(currencies).go();
    await delete(settings).go();
  });

  /// Entries recorded on this phone (not deleted).
  Future<int> entryCount() async {
    final count = entries.id.count();
    final row =
        await (selectOnly(entries)
              ..addColumns([count])
              ..where(entries.deleted.equals(false)))
            .getSingle();
    return row.read(count) ?? 0;
  }
}
