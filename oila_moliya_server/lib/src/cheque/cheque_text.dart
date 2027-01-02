import 'dart:convert';

/// What the tax QR code on an Uzbek store cheque holds: a link to the
/// cheque's page on ofd.soliq.uz, such as
/// `https://ofd.soliq.uz/check?t=LG4...&r=96020&c=20261113174500&s=7053...`.
/// t is the cash register, r the cheque number, c the date and time
/// (YYYYMMDDHHMMSS) and s the fiscal sign. The total and the store are not in
/// the code: they are only on the page.
class ChequeQr {
  const ChequeQr({
    required this.url,
    required this.terminal,
    required this.receipt,
    this.dateTime,
  });

  final String url;
  final String terminal;
  final String receipt;

  /// Tashkent clock time, kept in a UTC DateTime.
  final DateTime? dateTime;

  /// One cheque, whichever form of the link it came in.
  String get key => '$terminal/$receipt';

  static ChequeQr? parse(String? raw) {
    if (raw == null) return null;
    final uri = Uri.tryParse(raw.trim());
    if (uri == null || uri.scheme != 'https') return null;
    if (uri.host != 'soliq.uz' && !uri.host.endsWith('.soliq.uz')) {
      return null;
    }
    final t = uri.queryParameters['t']?.trim() ?? '';
    final r = uri.queryParameters['r']?.trim() ?? '';
    if (t.isEmpty || r.isEmpty) return null;
    return ChequeQr(
      url: uri.toString(),
      terminal: t,
      receipt: r,
      dateTime: _parseStamp(uri.queryParameters['c']),
    );
  }

  static DateTime? _parseStamp(String? c) {
    final m = RegExp(
      r'^(\d{4})(\d{2})(\d{2})(\d{2})(\d{2})(\d{2})$',
    ).firstMatch(c?.trim() ?? '');
    if (m == null) return null;
    final p = [for (var i = 1; i <= 6; i++) int.parse(m.group(i)!)];
    if (p[1] < 1 || p[1] > 12 || p[2] < 1 || p[2] > 31) return null;
    return DateTime.utc(p[0], p[1], p[2], p[3], p[4], p[5]);
  }

  Map<String, Object?> toJson() => {'url': url};

  static ChequeQr? fromJson(Object? json) =>
      json is Map ? parse(json['url'] as String?) : null;
}

/// What is read from the cheque's page. The same reading as the app's
/// (oila_moliya_flutter/lib/cheque/cheque.dart); keep the two alike.
class ChequeDetails {
  const ChequeDetails({
    required this.total,
    this.store,
    this.dateTime,
    this.refund = false,
  });

  /// Whole soʻm.
  final int total;
  final String? store;

  /// Tashkent clock time, kept in a UTC DateTime.
  final DateTime? dateTime;

  /// A cheque for money given back ("Qaytarish").
  final bool refund;
}

final _amount = RegExp(r'(\d{1,3}(?:[ ,\u00A0]\d{3})+|\d+)(?:\.(\d{1,2}))?');

/// Reads an amount such as "197,711.00" or "18 990" into whole soʻm.
int? _readAmount(String text) {
  final m = _amount.firstMatch(text);
  if (m == null) return null;
  final whole = int.parse(m.group(1)!.replaceAll(RegExp(r'[ ,\u00A0]'), ''));
  final frac = m.group(2);
  if (frac == null) return whole;
  final tiyin = int.parse(frac.padRight(2, '0'));
  return whole + (tiyin >= 50 ? 1 : 0);
}

/// Reads the text of a cheque page (as the page shows it) for the total, the
/// store and the date. Returns null until the page shows a total.
ChequeDetails? parseChequeText(String text) {
  final lines = const LineSplitter()
      .convert(text)
      .map((l) => l.replaceAll('\u00A0', ' ').trim())
      .where((l) => l.isNotEmpty)
      .toList();
  // "Jami to'lov", with whichever apostrophe the page uses.
  final totalLabel = RegExp(r"jami\s+to\W?lov", caseSensitive: false);
  int? total;
  for (var i = 0; i < lines.length && total == null; i++) {
    final label = totalLabel.firstMatch(lines[i]);
    if (label == null) continue;
    total = _readAmount(lines[i].substring(label.end));
    for (var j = i + 1; total == null && j < lines.length && j <= i + 2; j++) {
      total = _readAmount(lines[j]);
    }
  }
  if (total == null || total <= 0) return null;

  String? store;
  var refund = false;
  for (var i = 0; i < lines.length; i++) {
    final lower = lines[i].toLowerCase();
    if (lower.contains('cheki') &&
        (lower.contains('savdo') || lower.contains('qaytarish'))) {
      refund = lower.contains('qaytarish');
      if (i + 1 < lines.length) store = shortStoreName(lines[i + 1]);
      break;
    }
  }

  DateTime? dateTime;
  final when = RegExp(
    r'(\d{2})\.(\d{2})\.(\d{4})\s+(\d{2}):(\d{2})(?::(\d{2}))?',
  ).firstMatch(lines.join('\n'));
  if (when != null) {
    int g(int i) => int.parse(when.group(i) ?? '0');
    if (g(2) >= 1 && g(2) <= 12 && g(1) >= 1 && g(1) <= 31) {
      dateTime = DateTime.utc(g(3), g(2), g(1), g(4), g(5), g(6));
    }
  }

  return ChequeDetails(
    total: total,
    store: store,
    dateTime: dateTime,
    refund: refund,
  );
}

/// The store's name without its legal form: `"ANGLESEY FOOD" MAS`ULIYATI
/// CHEKLANGAN JAMIYAT XORIJIY KORXONA` becomes `ANGLESEY FOOD`.
String? shortStoreName(String line) {
  final quoted = RegExp(r'["“”«»„]([^"“”«»„]{2,})["“”«»„]').firstMatch(line);
  var name = quoted?.group(1) ?? line;
  if (quoted == null) {
    name = name.replaceAll(
      RegExp(
        r"\b(mas\W?uliyati\s+cheklangan\s+jamiyati?|xorijiy\s+korxona|"
        r"qo\W?shma\s+korxona|aksiyadorlik\s+jamiyati|xususiy\s+korxona|"
        r"oilaviy\s+korxona|mchj|xk|ak|yatt|ooo|чп)\b",
        caseSensitive: false,
      ),
      ' ',
    );
  }
  name = name.replaceAll(RegExp(r'\s+'), ' ').trim();
  if (name.isEmpty) return null;
  return name.length > 60 ? name.substring(0, 60).trim() : name;
}

/// The first tax-site cheque link in [text], if any.
ChequeQr? chequeLinkIn(String text) {
  for (final m in RegExp(r'https://[^\s<>"]+').allMatches(text)) {
    final qr = ChequeQr.parse(m[0]);
    if (qr != null) return qr;
  }
  return null;
}

/// The text a browser would show for [html], roughly: scripts and styles
/// dropped, block ends and table cells turned into line breaks and spaces,
/// the common entities decoded.
String htmlToText(String html) {
  var s = html
      .replaceAll(
        RegExp(
          r'<(script|style|noscript)\b[^>]*>.*?</\1\s*>',
          caseSensitive: false,
          dotAll: true,
        ),
        ' ',
      )
      .replaceAll(RegExp(r'<!--.*?-->', dotAll: true), ' ')
      .replaceAll(
        RegExp(
          r'<\s*(br|/p|/div|/tr|/li|/h\d|/table|/section)\b[^>]*>',
          caseSensitive: false,
        ),
        '\n',
      )
      .replaceAll(RegExp(r'<\s*/t[dh]\s*>', caseSensitive: false), ' ')
      .replaceAll(RegExp(r'<[^>]+>'), ' ');
  const entities = {
    '&nbsp;': ' ',
    '&amp;': '&',
    '&quot;': '"',
    '&#39;': "'",
    '&apos;': "'",
    '&lt;': '<',
    '&gt;': '>',
    '&laquo;': '«',
    '&raquo;': '»',
  };
  entities.forEach((k, v) => s = s.replaceAll(k, v));
  s = s.replaceAllMapped(RegExp(r'&#(x?)([0-9a-fA-F]+);'), (m) {
    final code = int.tryParse(m[2]!, radix: m[1]!.isEmpty ? 10 : 16);
    return code == null || code > 0x10FFFF ? ' ' : String.fromCharCode(code);
  });
  return s
      .split('\n')
      .map((l) => l.replaceAll(RegExp(r'[ \t\r\u00A0]+'), ' ').trim())
      .where((l) => l.isNotEmpty)
      .join('\n');
}
