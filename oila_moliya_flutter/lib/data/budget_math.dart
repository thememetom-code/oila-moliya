import 'database.dart';
import 'rates.dart';

/// The limit that holds for [categoryId] in [month] ("2026-12"): the one set
/// for that month, or else the latest one set before it. Null when there is
/// none, or when it was taken off (a limit of 0).
Budget? limitFor(Iterable<Budget> budgets, String categoryId, String month) {
  Budget? best;
  for (final b in budgets) {
    if (b.deleted || b.categoryId != categoryId) continue;
    if (b.month.compareTo(month) > 0) continue;
    if (best == null || b.month.compareTo(best.month) > 0) best = b;
  }
  if (best == null || best.amount <= 0) return null;
  return best;
}

/// One category's line on the Byudjet tab.
class CategoryBudgetLine {
  CategoryBudgetLine({
    required this.category,
    required this.limit,
    required this.spent,
    required this.otherCurrencies,
    this.converted = const {},
  });

  final Category category;

  /// Null when the category has no limit this month.
  final Budget? limit;

  /// Spent in the limit's currency (the main currency when there is no
  /// limit), other currencies turned into it at the month's rate included.
  final int spent;

  /// Spent in other currencies that have no rate yet, by currency id. Not in
  /// the bar.
  final Map<String, int> otherCurrencies;

  /// Spent in other currencies that are in the bar, by currency id, in
  /// their own smallest unit.
  final Map<String, int> converted;

  int get left => (limit?.amount ?? 0) - spent;
  bool get over => limit != null && spent > limit!.amount;

  /// How full the bar is, 0 to 1.
  double get share =>
      limit == null ? 0 : (spent / limit!.amount).clamp(0.0, 1.0).toDouble();
}

/// [spent] with each subcategory's money moved onto its main category.
SpentByCategory rollUpSubcategories(
  SpentByCategory spent,
  Iterable<Category> categories,
) {
  final parents = subcategoryParents(categories);
  if (parents.isEmpty) return spent;
  final out = <String, Map<String, int>>{};
  for (final e in spent.entries) {
    final id = parents[e.key] ?? e.key;
    for (final v in e.value.entries) {
      addSpent(out, id, v.key, v.value);
    }
  }
  return out;
}

/// The Byudjet tab's lines for one month: every expense category with a
/// limit, then those without one that have spending, from [spent]
/// (category id -> currency id -> amount). Limits are set on main
/// categories, and a main category's line counts its subcategories too.
List<CategoryBudgetLine> budgetLines({
  required List<Category> categories,
  required Iterable<Budget> budgets,
  required SpentByCategory spent,
  required String month,
  required String? mainCurrencyId,
  RateBook? rates,
}) {
  final parents = subcategoryParents(categories);
  spent = rollUpSubcategories(spent, categories);
  final lines = <CategoryBudgetLine>[];
  for (final c in categories) {
    if (c.kind != EntryType.expense.name) continue;
    if (parents.containsKey(c.id)) continue;
    final limit = limitFor(budgets, c.id, month);
    final currency = limit?.currencyId ?? mainCurrencyId;
    final byCurrency = Map<String, int>.of(spent[c.id] ?? const {});
    var inCurrency = byCurrency.remove(currency) ?? 0;
    byCurrency.removeWhere((_, v) => v == 0);
    final converted = <String, int>{};
    if (rates != null && currency != null) {
      for (final id in byCurrency.keys.toList()) {
        final v = rates.convert(byCurrency[id]!, id, currency, month);
        if (v == null) continue;
        inCurrency += v;
        converted[id] = byCurrency.remove(id)!;
      }
    }
    if (c.hidden &&
        limit == null &&
        inCurrency == 0 &&
        byCurrency.isEmpty &&
        converted.isEmpty) {
      continue;
    }
    lines.add(
      CategoryBudgetLine(
        category: c,
        limit: limit,
        spent: inCurrency,
        otherCurrencies: byCurrency,
        converted: converted,
      ),
    );
  }
  return lines;
}

/// Adds [b] into [a].
SpentByCategory mergeSpent(SpentByCategory a, SpentByCategory b) {
  final out = <String, Map<String, int>>{
    for (final e in a.entries) e.key: Map.of(e.value),
  };
  for (final e in b.entries) {
    for (final v in e.value.entries) {
      addSpent(out, e.key, v.key, v.value);
    }
  }
  return out;
}
