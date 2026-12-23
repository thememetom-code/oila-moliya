import 'data/database.dart';

/// Uzbek number style: groups of three split by a space, comma for decimals,
/// symbol after the number: "1 250 000 soʻm", "12,50 $".
String formatMinor(int minor, int decimals, {bool withSign = false}) {
  final negative = minor < 0;
  var abs = minor.abs();
  var factor = 1;
  for (var i = 0; i < decimals; i++) {
    factor *= 10;
  }
  final whole = abs ~/ factor;
  final frac = abs % factor;
  final digits = whole.toString();
  final buf = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) buf.write('\u00A0');
    buf.write(digits[i]);
  }
  var text = buf.toString();
  if (decimals > 0) {
    text = '$text,${frac.toString().padLeft(decimals, '0')}';
  }
  if (negative) return '−$text';
  if (withSign && minor > 0) return '+$text';
  return text;
}

String formatMoney(int minor, Currency currency, {bool withSign = false}) =>
    '${formatMinor(minor, currency.decimals, withSign: withSign)}\u00A0${currency.symbol}';

/// Reads what someone typed ("1 250 000", "12,5", "12.50") into the smallest
/// unit; a leading minus makes it negative. Returns null when it is not a number or has too many decimals.
int? parseMinor(String text, int decimals) {
  var cleaned = text
      .replaceAll(RegExp(r'[\s\u00A0]'), '')
      .replaceAll(',', '.')
      .replaceAll('−', '-');
  if (cleaned.isEmpty) return 0;
  if (cleaned.startsWith('-')) {
    final v = parseMinor(cleaned.substring(1), decimals);
    return v == null ? null : -v;
  }
  final match = RegExp(r'^(\d+)(?:\.(\d*))?$').firstMatch(cleaned);
  if (match == null) return null;
  final frac = match.group(2) ?? '';
  if (frac.length > decimals) return null;
  final whole = int.parse(match.group(1)!);
  var factor = 1;
  for (var i = 0; i < decimals; i++) {
    factor *= 10;
  }
  final fracValue = frac.isEmpty ? 0 : int.parse(frac.padRight(decimals, '0'));
  return whole * factor + fracValue;
}
