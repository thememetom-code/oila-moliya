/// A copy of splitTrip from the app's
/// oila_moliya_flutter/lib/ui/shopping_trip_sheet.dart; keep the two alike.
library;

import 'shopping_catalog.dart';

/// One expense of a split trip.
class TripPart {
  const TripPart(this.categoryId, this.amount, this.lines);

  final String? categoryId;
  final int amount;
  final List<ShopLine> lines;
}

/// Splits a trip's [total] into one part per category. Priced lines count
/// in their own category; what the total has beyond them goes to the
/// unpriced lines' category (or the food category when they are in several,
/// or to the biggest part when every line is priced). A discount (a total
/// below the prices) comes off the biggest part.
List<TripPart> splitTrip({
  required List<ShopLine> lines,
  required int total,
  required String? Function(String group) categoryOf,
  required String? foodCategory,
}) {
  final sums = <String?, int>{};
  final linesOf = <String?, List<ShopLine>>{};
  final unpricedCats = <String?>{};
  var priced = 0;
  for (final l in lines) {
    final cat = categoryOf(l.groupKey);
    linesOf.putIfAbsent(cat, () => []).add(l);
    final p = l.price;
    if (p != null && p > 0) {
      sums[cat] = (sums[cat] ?? 0) + p;
      priced += p;
    } else {
      unpricedCats.add(cat);
      sums.putIfAbsent(cat, () => 0);
    }
  }
  var rest = total - priced;
  if (rest != 0) {
    String? target;
    if (rest > 0 && unpricedCats.length == 1) {
      target = unpricedCats.single;
    } else if (rest > 0 && unpricedCats.isNotEmpty) {
      target = foodCategory;
    } else {
      target = sums.entries.reduce((a, b) => b.value > a.value ? b : a).key;
    }
    sums[target] = (sums[target] ?? 0) + rest;
    rest = 0;
  }
  return [
    for (final e in sums.entries)
      if (e.value > 0) TripPart(e.key, e.value, linesOf[e.key] ?? const []),
  ];
}
