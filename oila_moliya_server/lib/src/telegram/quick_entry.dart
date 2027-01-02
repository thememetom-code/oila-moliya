/// Reads a quick entry typed in the bot, such as "50000 bozor",
/// "+3 mln maosh", "$20 kiyim kecha" or "naqd > karta 500000".
library;

/// What a typed line means, before accounts and categories are matched.
class QuickEntry {
  QuickEntry({
    required this.amount,
    required this.type,
    required this.words,
    this.currencyHint,
    this.daysAgo = 0,
    this.fromWords = const [],
    this.toWords = const [],
  });

  /// The amount as typed, in whole units of its currency (cents come as a
  /// fraction: 12.5 dollars is 12.5).
  final double amount;

  /// expense, income or transfer.
  final String type;

  /// The remaining words, lower case, for the category and the note.
  final List<String> words;

  /// A currency the line names: a code like USD, or null for the account's.
  final String? currencyHint;

  /// 0 for today, 1 for yesterday.
  final int daysAgo;

  /// For a transfer: the words before and after the arrow.
  final List<String> fromWords;
  final List<String> toWords;
}

/// Letters that mean the same in Uzbek Latin typing: oʻ, o', o‘, o` all
/// become o'.
String normalizeWord(String s) => s
    .toLowerCase()
    .replaceAll(RegExp('[ʻʼ‘’`´]'), "'")
    .replaceAll(RegExp(r"[^a-z0-9'а-яёўқғҳ-]"), '');

const _thousands = {'k', 'ming', 'минг', 'тыс', 'т'};
const _millions = {'mln', 'million', 'млн', 'm', 'million.'};
const _currencyWords = {
  r'$': 'USD',
  'usd': 'USD',
  'dollar': 'USD',
  'доллар': 'USD',
  '€': 'EUR',
  'eur': 'EUR',
  'yevro': 'EUR',
  '₽': 'RUB',
  'rub': 'RUB',
  'rubl': 'RUB',
};
const _somWords = {"so'm", 'som', 'sum', 'сум', 'сўм', "so'mga"};

/// Reads [text], or returns null when it holds no amount.
QuickEntry? parseQuickEntry(String text) {
  var t = text.trim();
  if (t.isEmpty || t.startsWith('/')) return null;
  var type = 'expense';
  if (t.startsWith('+')) {
    type = 'income';
    t = t.substring(1).trim();
  } else if (t.startsWith('-')) {
    t = t.substring(1).trim();
  }

  // A transfer: "naqd > karta 500000" or "naqd → karta 500000".
  final arrow = RegExp(r'\s*(->|=>|→|>)\s*');
  List<String> fromWords = const [];
  List<String> toWords = const [];
  if (arrow.hasMatch(t)) {
    type = 'transfer';
    t = t.replaceAll(arrow, ' > ');
  }

  // Split amounts like "50k" and "$20" from their letters.
  t = t
      .replaceAllMapped(RegExp(r'([\$€₽])(\d)'), (m) => '${m[1]} ${m[2]}')
      .replaceAllMapped(RegExp(r'(\d)([\$€₽])'), (m) => '${m[1]} ${m[2]}')
      .replaceAllMapped(
        RegExp(r'(\d)(k|ming|mln|m)\b', caseSensitive: false),
        (m) => '${m[1]} ${m[2]}',
      );
  // Join digits split by spaces: "50 000" -> "50000", "1 200 000".
  t = t.replaceAllMapped(
    RegExp(r'\b(\d{1,3})((?:\s\d{3})+)\b'),
    (m) => '${m[1]}${m[2]!.replaceAll(' ', '')}',
  );

  final raw = t.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
  double? amount;
  String? currency;
  var daysAgo = 0;
  final words = <String>[];
  var side = 0; // for transfers: 0 before the arrow, 1 after
  final before = <String>[];
  final after = <String>[];
  for (var i = 0; i < raw.length; i++) {
    final w = raw[i];
    if (RegExp(r'^(->|=>|→|>)$').hasMatch(w)) {
      side = 1;
      continue;
    }
    if (amount == null) {
      final n = _number(w);
      if (n != null) {
        var value = n;
        if (i + 1 < raw.length) {
          final next = raw[i + 1].toLowerCase();
          if (_thousands.contains(next)) {
            value *= 1000;
            i++;
          } else if (_millions.contains(next)) {
            value *= 1000000;
            i++;
          }
        }
        amount = value;
        continue;
      }
    }
    final lw = w.toLowerCase();
    if (_currencyWords.containsKey(lw)) {
      currency = _currencyWords[lw];
      continue;
    }
    final nw = normalizeWord(w);
    if (_somWords.contains(nw)) continue;
    if (nw == 'bugun') continue;
    if (nw == 'kecha' || nw == 'вчера') {
      daysAgo = 1;
      continue;
    }
    if (nw.isEmpty) continue;
    if (type == 'transfer') {
      (side == 0 ? before : after).add(nw);
    } else {
      words.add(nw);
    }
  }
  if (amount == null || amount <= 0 || amount > 1e12) return null;
  if (type == 'transfer') {
    fromWords = before;
    toWords = after;
    if (fromWords.isEmpty || toWords.isEmpty) return null;
  }
  return QuickEntry(
    amount: amount,
    type: type,
    words: words,
    currencyHint: currency,
    daysAgo: daysAgo,
    fromWords: fromWords,
    toWords: toWords,
  );
}

/// "1,2" and "1.5" are decimals; "50.000" and "1,200,000" are thousands.
double? _number(String w) {
  if (!RegExp(r'^\d[\d.,]*$').hasMatch(w)) return null;
  if (RegExp(r'^\d{1,3}([.,]\d{3})+$').hasMatch(w)) {
    return double.tryParse(w.replaceAll(RegExp('[.,]'), ''));
  }
  return double.tryParse(w.replaceAll(',', '.'));
}

/// Words that point to the starting categories, by the category's icon key
/// (the app's starting categories keep these keys even when renamed).
const builtinWords = <String, List<String>>{
  'food': [
    'oziq',
    'ovqat',
    'non',
    'sut',
    "go'sht",
    'gosht',
    'meva',
    'sabzavot',
    'magazin',
    'dokon',
    "do'kon",
    'supermarket',
    'korzinka',
    'makro',
    'havas',
    'tushlik',
    'nonushta',
    'kafe',
    'restoran',
    'choyxona',
  ],
  'market': ['bozor', 'market'],
  'transport': [
    'taksi',
    'taxi',
    'yandex',
    'benzin',
    'metan',
    'propan',
    'gaz-quyish',
    'metro',
    'avtobus',
    'avto',
    'mashina',
    'yol',
    "yo'l",
    'parkovka',
    'moyka',
  ],
  'utilities': [
    'kommunal',
    'svet',
    'elektr',
    'gaz',
    'suv',
    'internet',
    'telefon',
    'aloqa',
    'ijara',
    'kvartira',
    'issiqlik',
  ],
  'school': [
    'maktab',
    'kitob',
    'daftar',
    'repetitor',
    'kurs',
    "o'quv",
    'universitet',
    'kontrakt',
    "bog'cha",
    'bogcha',
  ],
  'health': [
    'dori',
    'apteka',
    'dorixona',
    'shifokor',
    'doktor',
    'klinika',
    'kasalxona',
    'tish',
    'analiz',
  ],
  'clothes': ['kiyim', 'poyabzal', 'oyoq', 'kurtka', "ko'ylak", 'shim'],
  'gift': ["to'y", 'toy', "sovg'a", 'sovga', "tug'ilgan", 'bayram'],
  'salary': ['maosh', 'oylik', 'ish', 'avans', 'bonus'],
  'business': ['biznes', 'savdo', 'foyda', 'daromad'],
};
