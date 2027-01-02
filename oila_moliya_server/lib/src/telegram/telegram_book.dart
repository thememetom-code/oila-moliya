import 'dart:convert';

import 'package:serverpod/serverpod.dart';

import '../family/family_service.dart';
import '../family/permissions.dart';
import '../generated/protocol.dart';
import 'quick_entry.dart';

class BotAccount {
  BotAccount(
    this.id,
    this.name,
    this.type,
    this.currencyId,
    this.level, {
    this.openingBalance = 0,
  });
  final String id;
  final String name;
  final String type;
  final String currencyId;
  final Level level;
  final int openingBalance;
}

class BotCategory {
  BotCategory(
    this.id,
    this.name,
    this.kind,
    this.icon,
    this.parentId,
    this.sortOrder,
  );
  final String id;
  final String name;
  final String kind;
  final String icon;
  final String? parentId;
  final int sortOrder;
}

class BotCurrency {
  BotCurrency(this.id, this.code, this.symbol, this.decimals);
  final String id;
  final String code;
  final String symbol;
  final int decimals;
}

/// What the linked member sees of the family's money book: the accounts
/// they may see, the categories and the currencies, read from the records
/// the phones sync.
class Book {
  Book(this.ctx, this.accounts, this.categories, this.currencies);

  final MemberContext ctx;
  final List<BotAccount> accounts;
  final List<BotCategory> categories;
  final Map<String, BotCurrency> currencies;

  bool get canAdd => isOwner(ctx.me) || ctx.me.canAddEntries;

  /// Accounts the member may add entries to.
  List<BotAccount> get addable => [
    for (final a in accounts)
      if (a.level == Level.add) a,
  ];

  BotAccount? account(String? id) =>
      id == null ? null : accounts.where((a) => a.id == id).firstOrNull;

  BotCategory? category(String? id) =>
      id == null ? null : categories.where((c) => c.id == id).firstOrNull;

  /// Main categories of [kind] (expense or income), in the app's order.
  List<BotCategory> mainCategories(String kind) =>
      categories.where((c) => c.kind == kind && c.parentId == null).toList()
        ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));

  List<BotCategory> subcategories(String parentId) =>
      categories.where((c) => c.parentId == parentId).toList()
        ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));

  /// "Oziq-ovqat › Bozor" for a subcategory.
  String categoryLabel(String? id) {
    final c = category(id);
    if (c == null) return 'Toifasiz';
    final parent = category(c.parentId);
    return parent == null ? c.name : '${parent.name} › ${c.name}';
  }

  static Future<Book> load(Session session, UuidValue userId) async {
    final ctx = await loadContextFor(session, userId);
    final rows = await SyncRecord.db.find(
      session,
      where: (r) =>
          r.familyId.equals(ctx.family.id!) &
          r.deleted.equals(false) &
          r.kind.inSet({kindAccount, kindCategory, kindCurrency}),
    );
    final accounts = <BotAccount>[];
    final categories = <BotCategory>[];
    final currencies = <String, BotCurrency>{};
    for (final r in rows) {
      final d = jsonDecode(r.data) as Map<String, dynamic>;
      switch (r.kind) {
        case kindAccount:
          if (d['archived'] == true) continue;
          final level = accountLevel(
            ctx.me,
            accountId: r.recordId,
            accountOwner: r.ownerUserId,
            overrides: ctx.overrides,
          );
          if (level == Level.none) continue;
          accounts.add(
            BotAccount(
              r.recordId,
              d['name'] as String,
              d['type'] as String? ?? 'cash',
              d['currencyId'] as String,
              level,
              openingBalance: (d['openingBalance'] as num?)?.toInt() ?? 0,
            ),
          );
        case kindCategory:
          if (d['hidden'] == true) continue;
          categories.add(
            BotCategory(
              r.recordId,
              d['name'] as String,
              d['kind'] as String,
              d['icon'] as String? ?? '',
              d['parentId'] as String?,
              d['sortOrder'] as int? ?? 0,
            ),
          );
        case kindCurrency:
          currencies[r.recordId] = BotCurrency(
            r.recordId,
            d['code'] as String,
            d['symbol'] as String,
            d['decimals'] as int? ?? 0,
          );
      }
    }
    // A subcategory whose main category is hidden or gone is left out too.
    final ids = {for (final c in categories) c.id};
    categories.removeWhere(
      (c) => c.parentId != null && !ids.contains(c.parentId),
    );
    accounts.sort((a, b) => a.name.compareTo(b.name));
    return Book(ctx, accounts, categories, currencies);
  }

  /// "50 000 soʻm", "12,50 $".
  String money(int minor, String currencyId) {
    final c = currencies[currencyId];
    return '${formatMinor(minor, c?.decimals ?? 0)}\u00A0${c?.symbol ?? ''}'
        .trim();
  }

  int decimalsOf(String currencyId) => currencies[currencyId]?.decimals ?? 0;

  /// The account whose name, or kind (naqd, karta), one of [words] names.
  /// Returns the account and the words it used.
  (BotAccount, Set<String>)? matchAccount(
    List<String> words,
    List<BotAccount> among,
  ) {
    for (final w in words) {
      if (w.length < 3) continue;
      final byName = among
          .where(
            (a) =>
                normalizeWord(a.name).contains(w) ||
                a.name
                    .split(RegExp(r'\s+'))
                    .map(normalizeWord)
                    .any((n) => n.length >= 3 && w.startsWith(n)),
          )
          .toList();
      if (byName.length == 1) return (byName.single, {w});
      final type = switch (w) {
        'naqd' || 'naqt' || 'cash' || 'naqdga' => 'cash',
        'karta' || 'card' || 'kartaga' || 'plastik' => 'card',
        "jamg'arma" || 'jamgarma' => 'savings',
        _ => null,
      };
      if (type != null) {
        final byType = among.where((a) => a.type == type).toList();
        if (byType.length == 1) return (byType.single, {w});
      }
    }
    return null;
  }

  /// The category of [kind] that [words] point to: a word the family taught
  /// the bot first, then category names, then the starting categories' usual
  /// words. Returns the category and the word that chose it.
  (BotCategory, String)? matchCategory(
    String kind,
    List<String> words,
    Map<String, String> learned,
  ) {
    final ofKind = categories.where((c) => c.kind == kind).toList();
    for (final w in words) {
      final id = learned[w];
      final c = ofKind.where((c) => c.id == id).firstOrNull;
      if (c != null) return (c, w);
    }
    for (final w in words) {
      if (w.length < 3) continue;
      // A subcategory first, as it says more.
      final named =
          ofKind.where((c) {
            final n = normalizeWord(c.name);
            return n == w ||
                c.name
                    .split(RegExp(r'[\s-]+'))
                    .map(normalizeWord)
                    .any(
                      (p) =>
                          p.length >= 3 &&
                          (p == w || p.startsWith(w) || w.startsWith(p)),
                    );
          }).toList()..sort(
            (a, b) =>
                (a.parentId == null ? 1 : 0) - (b.parentId == null ? 1 : 0),
          );
      if (named.isNotEmpty) return (named.first, w);
    }
    for (final w in words) {
      for (final entry in builtinWords.entries) {
        if (!entry.value.contains(w)) continue;
        final c = ofKind
            .where((c) => c.icon == entry.key && c.parentId == null)
            .firstOrNull;
        if (c != null) return (c, w);
      }
    }
    return null;
  }
}

/// Uzbek number style: "1 250 000", "12,50".
String formatMinor(int minor, int decimals) {
  final negative = minor < 0;
  final abs = minor.abs();
  var factor = 1;
  for (var i = 0; i < decimals; i++) {
    factor *= 10;
  }
  final digits = (abs ~/ factor).toString();
  final buf = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) buf.write('\u00A0');
    buf.write(digits[i]);
  }
  var text = buf.toString();
  if (decimals > 0) {
    text = '$text,${(abs % factor).toString().padLeft(decimals, '0')}';
  }
  return negative ? '−$text' : text;
}
