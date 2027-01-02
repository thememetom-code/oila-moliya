import 'dart:convert';

import '../data/database.dart';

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
    return DateTime(p[0], p[1], p[2], p[3], p[4], p[5]);
  }

  Map<String, Object?> toJson() => {'url': url};

  static ChequeQr? fromJson(Object? json) =>
      json is Map ? parse(json['url'] as String?) : null;
}

/// What the app reads from the cheque's page.
class ChequeDetails {
  const ChequeDetails({
    required this.total,
    this.store,
    this.dateTime,
    this.refund = false,
    this.items = const [],
  });

  /// Whole soʻm.
  final int total;
  final String? store;
  final DateTime? dateTime;

  /// A cheque for money given back ("Qaytarish").
  final bool refund;

  /// Each thing bought, when the page lists them.
  final List<ChequeItem> items;
}

/// One line of a cheque: "Mol Goʻshti shilingan suyak, kg (Qoz)", 0.906,
/// 45 291 soʻm, of the class "Qoramol suyagi".
class ChequeItem {
  const ChequeItem({
    required this.name,
    required this.quantity,
    required this.price,
    this.mxik,
  });

  final String name;
  final double quantity;

  /// What the line cost, whole soʻm.
  final int price;

  /// The product class name (MXIK nomi), when the page gives it.
  final String? mxik;
}

/// The field lines under each item on the cheque's page.
final _fieldLine = RegExp(
  r"^(qqs|shtrix|mxik|o\W?lchov|markirovka|komitent|chegirma)",
  caseSensitive: false,
);

/// Reads the items of a cheque page's text. Each item is its name, how
/// many, and its price, followed by lines such as "QQS qiymati" and "MXIK
/// nomi". The name may run over several lines.
List<ChequeItem> parseChequeItems(List<String> lines) {
  final out = <ChequeItem>[];
  final row = RegExp(
    r'^(.*?)\s+(\d+(?:[.,]\d+)?)\s+(\d{1,3}(?:[ ,]\d{3})*(?:\.\d{1,2})|\d+\.\d{1,2})$',
  );
  for (var i = 0; i < lines.length; i++) {
    if (!lines[i].toLowerCase().startsWith('qqs qiymati')) continue;
    // The item's own lines, just above its first field.
    if (i > 0 && _fieldLine.hasMatch(lines[i - 1])) continue;
    final own = <String>[];
    for (var j = i - 1; j >= 0 && own.length < 6; j--) {
      final l = lines[j];
      final lower = l.toLowerCase();
      if (_fieldLine.hasMatch(l) ||
          (lower.contains('nomi') && lower.contains('narxi')) ||
          lower == 'narxi' ||
          lower.startsWith('soddalashtirilgan')) {
        break;
      }
      own.insert(0, l);
    }
    final joined = own.join(' ').replaceAll(RegExp(r'\s+'), ' ').trim();
    final m = row.firstMatch(joined);
    if (m == null) continue;
    final qty = double.tryParse(m.group(2)!.replaceAll(',', '.'));
    final price = _readAmount(m.group(3)!);
    if (qty == null || qty <= 0 || price == null || price <= 0) continue;
    String? mxik;
    for (var j = i + 1; j < lines.length && j <= i + 10; j++) {
      final lower = lines[j].toLowerCase();
      if (lower.startsWith('qqs qiymati')) break;
      if (lower.startsWith('mxik nomi')) {
        final v = lines[j].substring('mxik nomi'.length).trim();
        if (v.isNotEmpty) mxik = v;
        break;
      }
    }
    out.add(
      ChequeItem(
        name: m.group(1)!.trim(),
        quantity: qty,
        price: price,
        mxik: mxik,
      ),
    );
  }
  if (out.isNotEmpty) return out;
  // A page without the fields under each item: every table row of name,
  // how many and price.
  for (final l in lines) {
    if (!l.contains('\t') || _fieldLine.hasMatch(l)) continue;
    final m = row.firstMatch(l.replaceAll(RegExp(r'\s+'), ' ').trim());
    if (m == null) continue;
    final qty = double.tryParse(m.group(2)!.replaceAll(',', '.'));
    final price = _readAmount(m.group(3)!);
    if (qty == null || qty <= 0 || price == null || price <= 0) continue;
    out.add(ChequeItem(name: m.group(1)!.trim(), quantity: qty, price: price));
  }
  return out;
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
      dateTime = DateTime(g(3), g(2), g(1), g(4), g(5), g(6));
    }
  }

  return ChequeDetails(
    total: total,
    store: store,
    dateTime: dateTime,
    refund: refund,
    items: parseChequeItems(lines),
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

// ------------------------------------------------------- kept on the phone

/// Cheques scanned with no internet, to be filled in later.
const settingPendingCheques = 'pending_cheques';

/// Cheques already saved as entries on this phone, to warn about a second scan.
const settingSavedCheques = 'saved_cheques';

extension ChequeStore on AppDatabase {
  Stream<List<ChequeQr>> watchPendingCheques() =>
      watchSetting(settingPendingCheques).map(_decodePending);

  Future<List<ChequeQr>> pendingCheques() async =>
      _decodePending(await getSetting(settingPendingCheques));

  Future<void> addPendingCheque(ChequeQr qr) async {
    final list = await pendingCheques();
    if (list.any((c) => c.key == qr.key)) return;
    await _writePending([...list, qr]);
  }

  Future<void> removePendingCheque(String key) async {
    final list = await pendingCheques();
    await _writePending(list.where((c) => c.key != key).toList());
  }

  Future<bool> chequeSavedBefore(String key) async =>
      _decodeKeys(await getSetting(settingSavedCheques)).contains(key);

  /// Marks a cheque as entered: it leaves the pending list.
  Future<void> markChequeSaved(String key) async {
    final keys = _decodeKeys(await getSetting(settingSavedCheques))
      ..remove(key)
      ..add(key);
    final kept = keys.length > 1000 ? keys.sublist(keys.length - 1000) : keys;
    await setSetting(settingSavedCheques, jsonEncode(kept));
    await removePendingCheque(key);
  }

  Future<void> _writePending(List<ChequeQr> list) => setSetting(
    settingPendingCheques,
    jsonEncode([for (final c in list) c.toJson()]),
  );
}

List<ChequeQr> _decodePending(String? raw) {
  if (raw == null || raw.isEmpty) return const [];
  try {
    final list = jsonDecode(raw);
    if (list is! List) return const [];
    return [for (final j in list) ?ChequeQr.fromJson(j)];
  } catch (_) {
    return const [];
  }
}

List<String> _decodeKeys(String? raw) {
  if (raw == null || raw.isEmpty) return [];
  try {
    final list = jsonDecode(raw);
    return list is List ? [for (final k in list) '$k'] : [];
  } catch (_) {
    return [];
  }
}
