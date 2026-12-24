import 'database.dart';

/// Which rate a month uses for one currency.
class RateUse {
  const RateUse(this.rate, this.month);

  /// As typed: "12800" or "142.5".
  final String rate;

  /// The month the rate was typed for. When it is not the month asked
  /// about, that month had no rate of its own.
  final String month;
}

/// The family's monthly rates, used to turn other currencies into the main
/// one. A month with no rate uses the last rate typed before it; a month
/// before the first rate uses the first one, so no money is left out once
/// any rate is typed.
class RateBook {
  RateBook({
    required Iterable<Rate> rates,
    required Iterable<Currency> currencies,
    required this.mainCurrencyId,
  }) : _decimals = {for (final c in currencies) c.id: c.decimals} {
    for (final r in rates) {
      if (r.deleted || r.baseCurrencyId != mainCurrencyId) continue;
      if (_parse(r.rate) == null) continue;
      _byCurrency.putIfAbsent(r.currencyId, () => []).add(r);
    }
    for (final list in _byCurrency.values) {
      list.sort((a, b) => a.month.compareTo(b.month));
    }
  }

  final String? mainCurrencyId;
  final Map<String, int> _decimals;
  final _byCurrency = <String, List<Rate>>{};

  /// The rate [currencyId] uses in [month] ("2026-12"), or null when no rate
  /// was ever typed for it. Null for the main currency itself.
  RateUse? rateFor(String currencyId, String month) {
    final list = _byCurrency[currencyId];
    if (list == null || list.isEmpty) return null;
    Rate? best;
    for (final r in list) {
      if (r.month.compareTo(month) > 0) break;
      best = r;
    }
    best ??= list.first;
    return RateUse(best.rate, best.month);
  }

  /// The rate typed for exactly [month], if any.
  Rate? typedFor(String currencyId, String month) {
    for (final r in _byCurrency[currencyId] ?? const <Rate>[]) {
      if (r.month == month) return r;
    }
    return null;
  }

  /// [minor] (in [currencyId]'s smallest unit) in the main currency's
  /// smallest unit, at [month]'s rate. Null when there is no rate.
  int? toMain(int minor, String currencyId, String month) {
    if (currencyId == mainCurrencyId) return minor;
    final main = mainCurrencyId;
    if (main == null) return null;
    final use = rateFor(currencyId, month);
    final from = _decimals[currencyId];
    final to = _decimals[main];
    if (use == null || from == null || to == null) return null;
    final (num, scale) = _parse(use.rate)!;
    final top = BigInt.from(minor) * num * BigInt.from(10).pow(to);
    final bottom = scale * BigInt.from(10).pow(from);
    return _roundDiv(top, bottom).toInt();
  }

  /// [minor] in [currencyId] turned into [targetId] at [month]'s rates, by
  /// way of the main currency. Null when a rate is missing.
  int? convert(int minor, String currencyId, String targetId, String month) {
    if (currencyId == targetId) return minor;
    final inMain = toMain(minor, currencyId, month);
    if (inMain == null) return null;
    if (targetId == mainCurrencyId) return inMain;
    final use = rateFor(targetId, month);
    final mainDec = _decimals[mainCurrencyId];
    final toDec = _decimals[targetId];
    if (use == null || mainDec == null || toDec == null) return null;
    final (num, scale) = _parse(use.rate)!;
    final top = BigInt.from(inMain) * scale * BigInt.from(10).pow(toDec);
    final bottom = num * BigInt.from(10).pow(mainDec);
    return _roundDiv(top, bottom).toInt();
  }

  /// "12850.5" -> (128505, 10). Null when it is not a positive number.
  static (BigInt, BigInt)? _parse(String text) {
    final m = RegExp(r'^(\d+)(?:\.(\d+))?$').firstMatch(text.trim());
    if (m == null) return null;
    final frac = m.group(2) ?? '';
    final value = BigInt.parse('${m.group(1)}$frac');
    if (value == BigInt.zero) return null;
    return (value, BigInt.from(10).pow(frac.length));
  }

  /// a / b rounded to the nearest whole number, halves away from zero.
  static BigInt _roundDiv(BigInt a, BigInt b) {
    final negative = a.isNegative != b.isNegative;
    final q = (a.abs() * BigInt.two + b.abs()) ~/ (b.abs() * BigInt.two);
    return negative ? -q : q;
  }
}

/// What someone typed as a rate ("12 800", "142,5") written the way it is
/// saved ("12800", "142.5"). Null when it is not a positive number.
String? cleanRate(String text) {
  final t = text
      .replaceAll(RegExp(r'[\s\u00A0]'), '')
      .replaceAll(',', '.')
      .trim();
  final m = RegExp(r'^(\d+)(?:\.(\d{1,6}))?$').firstMatch(t);
  if (m == null) return null;
  final whole = m.group(1)!.replaceFirst(RegExp(r'^0+(?=\d)'), '');
  final frac = (m.group(2) ?? '').replaceFirst(RegExp(r'0+$'), '');
  final out = frac.isEmpty ? whole : '$whole.$frac';
  if (num.parse(out) <= 0) return null;
  return out;
}

/// A saved rate shown the Uzbek way: "12 800", "142,5".
String showRate(String rate) {
  final parts = rate.split('.');
  final digits = parts.first;
  final buf = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) buf.write('\u00A0');
    buf.write(digits[i]);
  }
  return parts.length > 1 ? '$buf,${parts[1]}' : buf.toString();
}
