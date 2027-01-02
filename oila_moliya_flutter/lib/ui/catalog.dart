import 'dart:async';

// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../data/database.dart';
import '../data/debt_math.dart';
import '../data/rates.dart';
import '../data/recurring_math.dart';
import '../data/shopping_catalog.dart';

/// The phone's currencies, accounts (with balances) and categories, kept up
/// to date from the local database and shared with every screen.
class Catalog {
  Catalog({
    required this.db,
    required this.currencies,
    required this.accounts,
    required this.categories,
    required this.mainCurrencyId,
    this.rateList = const [],
    this.debtList = const [],
    this.debtEntries = const [],
    this.recurringList = const [],
    this.handledDueIds = const {},
    this.shopping = const [],
    this.shoppingProducts = const [],
    this.shoppingTrips = const [],
    this.shoppingGroupCategories = const {},
  });

  final AppDatabase db;
  final List<Currency> currencies;
  final List<AccountBalance> accounts;
  final List<Category> categories;
  final String? mainCurrencyId;

  /// The family's monthly rates, as saved.
  final List<Rate> rateList;

  /// The debts this person may see, and the entries that moved their money.
  final List<Debt> debtList;
  final List<Entry> debtEntries;

  /// Every debt with what is left of it, open ones first.
  late final List<DebtStatus> debts = debtStatuses(debtList, debtEntries);

  late final Map<String, DebtStatus> _debtById = {
    for (final d in debts) d.debt.id: d,
  };

  DebtStatus? debt(String? id) => id == null ? null : _debtById[id];

  /// The repeating payments this person may see, and the ids of the entries
  /// made from them (added or skipped due days).
  final List<Recurring> recurringList;
  final Set<String> handledDueIds;

  /// Every repeating payment with its due days, the due ones first. Worked
  /// out for today when the catalog is made.
  late final List<RecurringStatus> recurrings = recurringStatuses(
    recurringList,
    handledDueIds,
    DateTime.now(),
  );

  /// The family's shopping list: items to buy first, then ticked ones.
  final List<ShoppingItem> shopping;

  /// Items still to buy.
  late final List<ShoppingItem> shoppingLeft = [
    for (final s in shopping)
      if (!s.checked) s,
  ];

  /// The family's own products and favourites.
  final List<ShoppingProduct> shoppingProducts;

  late final Map<String, ShoppingProduct> shoppingProductById = {
    for (final p in shoppingProducts) p.id: p,
  };

  /// Recent finished trips, newest first: where prices are learned.
  final List<ShoppingTrip> shoppingTrips;

  /// Each shopping group's category id, as the family set them.
  final Map<String, String> shoppingGroupCategories;

  /// The last price paid for each product, by product id.
  late final Map<String, PricePoint> shoppingPrices = latestPrices([
    for (final t in shoppingTrips)
      TripPrices(t.finishedAt, t.store, decodeShopLines(t.itemsJson)),
  ]);

  /// Products bought regularly that are due again and not waiting on the
  /// list, worked out when the catalog is made.
  late final List<DueProduct> shoppingDue = [
    for (final d in dueProducts([
      for (final t in shoppingTrips)
        TripPrices(t.finishedAt, t.store, decodeShopLines(t.itemsJson)),
    ], DateTime.now()))
      if (!shopViews.any(
        (v) => !v.item.checked && v.productId == d.line.productId,
      ))
        d,
  ];

  /// The list's items with their products worked out.
  late final List<ShopView> shopViews = [
    for (final s in shopping) shopViewOf(s, shoppingProductById),
  ];

  RecurringStatus? recurring(String? id) {
    for (final r in recurrings) {
      if (r.plan.id == id) return r;
    }
    return null;
  }

  /// The rates, ready to turn other currencies into the main one.
  late final RateBook rates = RateBook(
    rates: rateList,
    currencies: currencies,
    mainCurrencyId: mainCurrency?.id,
  );

  late final Map<String, Currency> _currencyById = {
    for (final c in currencies) c.id: c,
  };
  late final Map<String, AccountBalance> _accountById = {
    for (final a in accounts) a.account.id: a,
  };
  late final Map<String, Category> _categoryById = {
    for (final c in categories) c.id: c,
  };

  Currency? currency(String id) => _currencyById[id];
  AccountBalance? account(String id) => _accountById[id];
  Category? category(String? id) => id == null ? null : _categoryById[id];

  Currency? get mainCurrency =>
      (mainCurrencyId == null ? null : _currencyById[mainCurrencyId]) ??
      (currencies.isEmpty ? null : currencies.first);

  List<AccountBalance> get activeAccounts =>
      accounts.where((a) => !a.account.archived).toList();

  /// The main category [c] sits under, or null when [c] is a main category
  /// (or its main category is gone).
  Category? parentOf(Category c) => category(_parents[c.id]);

  late final Map<String, String> _parents = subcategoryParents(categories);

  /// The main category that [id]'s money counts under: its parent for a
  /// subcategory, else [id] itself.
  String? mainCategoryId(String? id) {
    final c = category(id);
    if (c == null) return id;
    return parentOf(c)?.id ?? id;
  }

  late final Map<String, List<Category>> _childrenById = () {
    final out = <String, List<Category>>{};
    for (final c in categories) {
      final p = parentOf(c);
      if (p != null) out.putIfAbsent(p.id, () => []).add(c);
    }
    return out;
  }();

  /// [id]'s subcategories, hidden ones included.
  List<Category> subcategoriesOf(String id) => _childrenById[id] ?? const [];

  /// [c]'s name, with its main category's in front for a subcategory.
  String categoryLabel(Category c) {
    final p = parentOf(c);
    return p == null ? c.name : '${p.name} · ${c.name}';
  }

  /// Every category that can be picked for a new entry: main ones and
  /// subcategories that are not hidden, under a main one that is not hidden.
  List<Category> categoriesFor(EntryType kind) => categories
      .where(
        (c) =>
            c.kind == kind.name && !c.hidden && !(parentOf(c)?.hidden ?? false),
      )
      .toList(growable: false);

  /// The main categories of [kind] that are not hidden.
  List<Category> mainCategoriesFor(EntryType kind) => categories
      .where((c) => c.kind == kind.name && !c.hidden && parentOf(c) == null)
      .toList(growable: false);

  static Catalog of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_CatalogInherited>()!.catalog;
}

class _CatalogInherited extends InheritedWidget {
  const _CatalogInherited({required this.catalog, required super.child});
  final Catalog catalog;

  @override
  bool updateShouldNotify(_CatalogInherited old) => old.catalog != catalog;
}

/// Listens to the database and rebuilds the screens below it when the
/// catalog changes.
class CatalogScope extends StatefulWidget {
  const CatalogScope({super.key, required this.db, required this.child});
  final AppDatabase db;
  final Widget child;

  @override
  State<CatalogScope> createState() => _CatalogScopeState();
}

class _CatalogScopeState extends State<CatalogScope> {
  List<Currency>? _currencies;
  List<AccountBalance>? _accounts;
  List<Category>? _categories;
  List<Rate>? _rates;
  List<Debt>? _debts;
  List<Entry>? _debtEntries;
  List<Recurring>? _recurrings;
  Set<String>? _handled;
  List<ShoppingItem>? _shopping;
  List<ShoppingProduct>? _shopProducts;
  List<ShoppingTrip>? _shopTrips;
  Map<String, String>? _shopGroups;
  String? _main;
  bool _mainLoaded = false;
  Catalog? _catalog;
  final _subs = <StreamSubscription<Object?>>[];

  @override
  void initState() {
    super.initState();
    final db = widget.db;
    _subs
      ..add(db.watchCurrencies().listen((v) => _set(() => _currencies = v)))
      ..add(db.watchAccountBalances().listen((v) => _set(() => _accounts = v)))
      ..add(db.watchCategories().listen((v) => _set(() => _categories = v)))
      ..add(db.watchRates().listen((v) => _set(() => _rates = v)))
      ..add(db.watchDebts().listen((v) => _set(() => _debts = v)))
      ..add(db.watchDebtEntries().listen((v) => _set(() => _debtEntries = v)))
      ..add(db.watchRecurrings().listen((v) => _set(() => _recurrings = v)))
      ..add(db.watchRecurringEntryIds().listen((v) => _set(() => _handled = v)))
      ..add(db.watchShoppingItems().listen((v) => _set(() => _shopping = v)))
      ..add(
        db.watchShoppingProducts().listen(
          (v) => _set(() => _shopProducts = v),
        ),
      )
      ..add(
        db
            .watchShoppingTrips(limit: 200)
            .listen((v) => _set(() => _shopTrips = v)),
      )
      ..add(
        db.watchShoppingGroupCategories().listen(
          (v) => _set(() => _shopGroups = v),
        ),
      )
      ..add(
        db
            .watchSetting(settingMainCurrency)
            .listen(
              (v) => _set(() {
                _main = v;
                _mainLoaded = true;
              }),
            ),
      );
  }

  void _set(VoidCallback change) {
    if (!mounted) return;
    setState(() {
      change();
      if (_currencies != null &&
          _accounts != null &&
          _categories != null &&
          _rates != null &&
          _debts != null &&
          _debtEntries != null &&
          _recurrings != null &&
          _handled != null &&
          _shopping != null &&
          _shopProducts != null &&
          _shopTrips != null &&
          _shopGroups != null &&
          _mainLoaded) {
        _catalog = Catalog(
          db: widget.db,
          currencies: _currencies!,
          accounts: _accounts!,
          categories: _categories!,
          mainCurrencyId: _main,
          rateList: _rates!,
          debtList: _debts!,
          debtEntries: _debtEntries!,
          recurringList: _recurrings!,
          handledDueIds: _handled!,
          shopping: _shopping!,
          shoppingProducts: _shopProducts!,
          shoppingTrips: _shopTrips!,
          shoppingGroupCategories: _shopGroups!,
        );
      }
    });
  }

  @override
  void dispose() {
    for (final s in _subs) {
      s.cancel();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final catalog = _catalog;
    if (catalog == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    return _CatalogInherited(catalog: catalog, child: widget.child);
  }
}
