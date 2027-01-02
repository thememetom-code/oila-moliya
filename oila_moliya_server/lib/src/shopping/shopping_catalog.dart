/// A copy of the app's oila_moliya_flutter/lib/data/shopping_catalog.dart,
/// for the Telegram bot; keep the two alike.
///
/// The Smart list's product catalog: about 150 everyday products in
/// groups, each with its emoji and usual unit, and the helpers that read
/// typed text ("sabzi 2 kg") into a product and a quantity.
///
/// The catalog's names, groups and emoji are our own. Nothing here needs
/// the server: an item keeps its product key, quantity, unit and group, and
/// an older item that only has a name is read with [parseShoppingLine].
library;

import 'dart:convert';

/// A unit a quantity is counted in. [key] is what is saved.
class ShopUnit {
  const ShopUnit(this.key, this.label, this.step, this.start);

  final String key;
  final String label;

  /// How much + and − change the quantity.
  final double step;

  /// The quantity a product starts with when it is picked.
  final double start;
}

const unitKg = ShopUnit('kg', 'kg', 0.5, 1);
const unitG = ShopUnit('g', 'g', 100, 500);
const unitL = ShopUnit('l', 'l', 0.5, 1);
const unitPiece = ShopUnit('dona', 'dona', 1, 1);
const unitBunch = ShopUnit('bog', 'bogʻ', 1, 1);
const unitBox = ShopUnit('quti', 'quti', 1, 1);

const shopUnits = [unitKg, unitG, unitL, unitPiece, unitBunch, unitBox];

ShopUnit? unitByKey(String? key) =>
    shopUnits.where((u) => u.key == key).firstOrNull;

/// A group of products on the list.
class ShopGroup {
  const ShopGroup(this.key, this.name, this.emoji, this.color);

  final String key;
  final String name;
  final String emoji;

  /// ARGB, for the group's chip and dot.
  final int color;
}

const groupOther = ShopGroup('boshqa', 'Boshqa', '🛍️', 0xFF78909C);

const shopGroups = [
  ShopGroup('sabzavot', 'Sabzavot va koʻkat', '🥕', 0xFF43A047),
  ShopGroup('meva', 'Meva', '🍎', 0xFFE53935),
  ShopGroup('non', 'Non', '🍞', 0xFFB7791F),
  ShopGroup('gosht', 'Goʻsht va parranda', '🥩', 0xFFC62828),
  ShopGroup('sut', 'Sut va tuxum', '🥛', 0xFF1E88E5),
  ShopGroup('baqqol', 'Baqqollik', '🌾', 0xFF8D6E63),
  ShopGroup('ichimlik', 'Ichimliklar', '🧃', 0xFF00ACC1),
  ShopGroup('shirin', 'Shirinliklar', '🍫', 0xFFD81B60),
  ShopGroup('uy', 'Uy-roʻzgʻor', '🧴', 0xFF5E35B1),
  ShopGroup('bola', 'Bolalar uchun', '🧸', 0xFFFB8C00),
  groupOther,
];

ShopGroup groupByKey(String? key) =>
    shopGroups.where((g) => g.key == key).firstOrNull ?? groupOther;

/// One product in the catalog.
class ShopProduct {
  const ShopProduct(
    this.key,
    this.name,
    this.group,
    this.unit, {
    this.emoji,
    this.aliases = const [],
  });

  final String key;
  final String name;
  final String group;
  final String unit;

  /// Its own emoji, or null to show its group's.
  final String? emoji;

  /// Other names people type for it.
  final List<String> aliases;

  String get shownEmoji => emoji ?? groupByKey(group).emoji;
}

const _s = 'sabzavot';
const _m = 'meva';
const _n = 'non';
const _g = 'gosht';
const _t = 'sut';
const _b = 'baqqol';
const _i = 'ichimlik';
const _sh = 'shirin';
const _u = 'uy';
const _bo = 'bola';

const shopCatalog = <ShopProduct>[
  // Sabzavot va koʻkat
  ShopProduct('kartoshka', 'Kartoshka', _s, 'kg', emoji: '🥔'),
  ShopProduct('piyoz', 'Piyoz', _s, 'kg', emoji: '🧅'),
  ShopProduct(
    'sabzi',
    'Sariq sabzi',
    _s,
    'kg',
    emoji: '🥕',
    aliases: ['sabzi', 'sariq sabzi'],
  ),
  ShopProduct('qizil_sabzi', 'Qizil sabzi', _s, 'kg', emoji: '🥕'),
  ShopProduct('pomidor', 'Pomidor', _s, 'kg', emoji: '🍅'),
  ShopProduct('bodring', 'Bodring', _s, 'kg', emoji: '🥒'),
  ShopProduct('karam', 'Karam', _s, 'kg', emoji: '🥬'),
  ShopProduct(
    'bulgor',
    'Bulgʻor qalampiri',
    _s,
    'kg',
    emoji: '🫑',
    aliases: ['bolgar qalampir', 'bulgor qalampir', 'bolgarka'],
  ),
  ShopProduct(
    'achchiq',
    'Achchiq qalampir',
    _s,
    'dona',
    emoji: '🌶️',
    aliases: ['qalampir'],
  ),
  ShopProduct('sarimsoq', 'Sarimsoq', _s, 'dona', emoji: '🧄'),
  ShopProduct('baqlajon', 'Baqlajon', _s, 'kg', emoji: '🍆'),
  ShopProduct('qovoq', 'Qovoq', _s, 'kg', emoji: '🎃'),
  ShopProduct('lavlagi', 'Lavlagi', _s, 'kg'),
  ShopProduct('turp', 'Turp', _s, 'kg'),
  ShopProduct('sholgom', 'Sholgʻom', _s, 'kg'),
  ShopProduct('gulkaram', 'Gulkaram', _s, 'kg', emoji: '🥦'),
  ShopProduct('brokkoli', 'Brokkoli', _s, 'kg', emoji: '🥦'),
  ShopProduct(
    'makkajoxori',
    'Makkajoʻxori',
    _s,
    'dona',
    emoji: '🌽',
    aliases: ['kukuruza'],
  ),
  ShopProduct(
    'zamburug',
    'Zamburugʻ',
    _s,
    'kg',
    emoji: '🍄',
    aliases: ['qoʻziqorin', 'gribi'],
  ),
  ShopProduct(
    'shivit',
    'Shivit',
    _s,
    'bog',
    emoji: '🌿',
    aliases: ['ukrop', 'ukrob'],
  ),
  ShopProduct(
    'kashnich',
    'Kashnich',
    _s,
    'bog',
    emoji: '🌿',
    aliases: ['kinza'],
  ),
  ShopProduct('petrushka', 'Petrushka', _s, 'bog', emoji: '🌿'),
  ShopProduct('rayhon', 'Rayhon', _s, 'bog', emoji: '🌿'),
  ShopProduct('kok_piyoz', 'Koʻk piyoz', _s, 'bog', emoji: '🌿'),
  ShopProduct('ismaloq', 'Ismaloq', _s, 'bog', emoji: '🥬'),
  ShopProduct('yalpiz', 'Yalpiz', _s, 'bog', emoji: '🌿'),
  ShopProduct('salat', 'Salat bargi', _s, 'bog', emoji: '🥬'),
  // Meva
  ShopProduct('olma', 'Olma', _m, 'kg', emoji: '🍎'),
  ShopProduct('nok', 'Nok', _m, 'kg', emoji: '🍐'),
  ShopProduct('banan', 'Banan', _m, 'kg', emoji: '🍌'),
  ShopProduct('apelsin', 'Apelsin', _m, 'kg', emoji: '🍊'),
  ShopProduct('mandarin', 'Mandarin', _m, 'kg', emoji: '🍊'),
  ShopProduct('limon', 'Limon', _m, 'dona', emoji: '🍋'),
  ShopProduct('uzum', 'Uzum', _m, 'kg', emoji: '🍇'),
  ShopProduct('anor', 'Anor', _m, 'kg'),
  ShopProduct('shaftoli', 'Shaftoli', _m, 'kg', emoji: '🍑'),
  ShopProduct('orik', 'Oʻrik', _m, 'kg'),
  ShopProduct('gilos', 'Gilos', _m, 'kg', emoji: '🍒'),
  ShopProduct('qulupnay', 'Qulupnay', _m, 'kg', emoji: '🍓'),
  ShopProduct('tarvuz', 'Tarvuz', _m, 'dona', emoji: '🍉'),
  ShopProduct('qovun', 'Qovun', _m, 'dona', emoji: '🍈'),
  ShopProduct('xurmo', 'Xurmo', _m, 'kg'),
  ShopProduct('kivi', 'Kivi', _m, 'kg', emoji: '🥝'),
  ShopProduct('ananas', 'Ananas', _m, 'dona', emoji: '🍍'),
  ShopProduct('avokado', 'Avokado', _m, 'dona', emoji: '🥑'),
  // Non
  ShopProduct(
    'non',
    'Non',
    _n,
    'dona',
    emoji: '🫓',
    aliases: ['lepyoshka', 'tandir non'],
  ),
  ShopProduct(
    'patir',
    'Patir non',
    _n,
    'dona',
    emoji: '🫓',
    aliases: ['patir'],
  ),
  ShopProduct(
    'buxanka',
    'Buxanka',
    _n,
    'dona',
    emoji: '🍞',
    aliases: ['gʻisht non', 'qolip non'],
  ),
  ShopProduct('baton', 'Baton', _n, 'dona', emoji: '🥖'),
  ShopProduct('lavash', 'Lavash', _n, 'dona', emoji: '🫓'),
  ShopProduct('somsa', 'Somsa', _n, 'dona', emoji: '🥟'),
  ShopProduct('kruassan', 'Kruassan', _n, 'dona', emoji: '🥐'),
  ShopProduct('bulochka', 'Bulochka', _n, 'dona', emoji: '🥯'),
  // Goʻsht va parranda
  ShopProduct(
    'mol_goshti',
    'Mol goʻshti',
    _g,
    'kg',
    emoji: '🥩',
    aliases: ['goʻsht', 'mol goʻsht'],
  ),
  ShopProduct(
    'qoy_goshti',
    'Qoʻy goʻshti',
    _g,
    'kg',
    emoji: '🥩',
    aliases: ['qoʻy goʻsht'],
  ),
  ShopProduct('qiyma', 'Qiyma', _g, 'kg', emoji: '🥩', aliases: ['farsh']),
  ShopProduct(
    'tovuq',
    'Tovuq',
    _g,
    'kg',
    emoji: '🍗',
    aliases: ['tovuq goʻshti', 'kurica'],
  ),
  ShopProduct('tovuq_son', 'Tovuq soni', _g, 'kg', emoji: '🍗'),
  ShopProduct('tovuq_kokrak', 'Tovuq koʻkragi', _g, 'kg', emoji: '🍗'),
  ShopProduct('kurka', 'Kurka goʻshti', _g, 'kg', emoji: '🍗'),
  ShopProduct('kolbasa', 'Kolbasa', _g, 'kg', emoji: '🥓'),
  ShopProduct('sosiska', 'Sosiska', _g, 'kg', emoji: '🌭'),
  ShopProduct('qazi', 'Qazi', _g, 'kg'),
  ShopProduct('jigar', 'Jigar', _g, 'kg'),
  ShopProduct('suyak', 'Suyak', _g, 'kg', emoji: '🦴'),
  ShopProduct('baliq', 'Baliq', _g, 'kg', emoji: '🐟'),
  // Sut va tuxum
  ShopProduct('sut', 'Sut', _t, 'l', emoji: '🥛', aliases: ['moloko']),
  ShopProduct('qatiq', 'Qatiq', _t, 'l', emoji: '🥛'),
  ShopProduct('kefir', 'Kefir', _t, 'l', emoji: '🥛'),
  ShopProduct('ayron', 'Ayron', _t, 'l', emoji: '🥛'),
  ShopProduct(
    'qaymoq',
    'Qaymoq',
    _t,
    'dona',
    emoji: '🥛',
    aliases: ['smetana'],
  ),
  ShopProduct('tvorog', 'Tvorog', _t, 'kg', aliases: ['suzma']),
  ShopProduct('pishloq', 'Pishloq', _t, 'kg', emoji: '🧀', aliases: ['sir']),
  ShopProduct('brinza', 'Brinza', _t, 'kg', emoji: '🧀'),
  ShopProduct(
    'sariyog',
    'Sariyogʻ',
    _t,
    'dona',
    emoji: '🧈',
    aliases: ['saryogʻ', 'maslo'],
  ),
  ShopProduct('tuxum', 'Tuxum', _t, 'dona', emoji: '🥚'),
  ShopProduct('yogurt', 'Yogurt', _t, 'dona', aliases: ['yogurt']),
  ShopProduct('qurt', 'Qurt', _t, 'dona'),
  // Baqqollik
  ShopProduct('un', 'Un', _b, 'kg', emoji: '🌾'),
  ShopProduct('guruch', 'Guruch', _b, 'kg', emoji: '🍚'),
  ShopProduct('shakar', 'Shakar', _b, 'kg', aliases: ['qand']),
  ShopProduct('tuz', 'Tuz', _b, 'dona', emoji: '🧂'),
  ShopProduct(
    'yog',
    'Oʻsimlik yogʻi',
    _b,
    'l',
    emoji: '🫗',
    aliases: ['yogʻ', 'kungaboqar yogʻi'],
  ),
  ShopProduct('paxta_yogi', 'Paxta yogʻi', _b, 'l', emoji: '🫗'),
  ShopProduct(
    'makaron',
    'Makaron',
    _b,
    'dona',
    emoji: '🍝',
    aliases: ['vermishel'],
  ),
  ShopProduct('grechka', 'Grechka', _b, 'kg', aliases: ['marjumak']),
  ShopProduct('mosh', 'Mosh', _b, 'kg'),
  ShopProduct('noxat', 'Noʻxat', _b, 'kg', emoji: '🫛'),
  ShopProduct('loviya', 'Loviya', _b, 'kg', emoji: '🫘'),
  ShopProduct('yasmiq', 'Yasmiq', _b, 'kg'),
  ShopProduct(
    'suli',
    'Suli yormasi',
    _b,
    'dona',
    emoji: '🥣',
    aliases: [
      'gerkules',
      'ovsyanka',
    ],
  ),
  ShopProduct('manka', 'Manka', _b, 'kg'),
  ShopProduct('qora_murch', 'Qora murch', _b, 'dona', aliases: ['murch']),
  ShopProduct('zira', 'Zira', _b, 'dona'),
  ShopProduct('ziravor', 'Ziravorlar', _b, 'dona', aliases: ['ziravor']),
  ShopProduct('sirka', 'Sirka', _b, 'dona'),
  ShopProduct(
    'tomat',
    'Tomat pastasi',
    _b,
    'dona',
    emoji: '🥫',
    aliases: ['tomat'],
  ),
  ShopProduct('mayonez', 'Mayonez', _b, 'dona'),
  ShopProduct('ketchup', 'Ketchup', _b, 'dona'),
  ShopProduct('konserva', 'Konserva', _b, 'dona', emoji: '🥫'),
  ShopProduct('yongoq', 'Yongʻoq', _b, 'kg', emoji: '🥜'),
  ShopProduct('mayiz', 'Mayiz', _b, 'kg'),
  ShopProduct('asal', 'Asal', _b, 'dona', emoji: '🍯'),
  ShopProduct(
    'murabbo',
    'Murabbo',
    _b,
    'dona',
    emoji: '🍯',
    aliases: [
      'varenye',
    ],
  ),
  ShopProduct(
    'xamirturush',
    'Xamirturush',
    _b,
    'dona',
    aliases: ['drojji'],
  ),
  ShopProduct('soda', 'Soda', _b, 'dona'),
  // Ichimliklar
  ShopProduct(
    'suv',
    'Ichimlik suvi',
    _i,
    'l',
    emoji: '💧',
    aliases: ['suv'],
  ),
  ShopProduct('mineral', 'Mineral suv', _i, 'l', emoji: '💧'),
  ShopProduct('sharbat', 'Sharbat', _i, 'l', emoji: '🧃', aliases: ['sok']),
  ShopProduct(
    'gazli',
    'Gazli suv',
    _i,
    'l',
    emoji: '🥤',
    aliases: ['gazirovka', 'lemonad'],
  ),
  ShopProduct(
    'choy',
    'Choy',
    _i,
    'quti',
    emoji: '🍵',
    aliases: ['koʻk choy', 'qora choy'],
  ),
  ShopProduct('qahva', 'Qahva', _i, 'dona', emoji: '☕', aliases: ['kofe']),
  ShopProduct('kompot', 'Kompot', _i, 'l', emoji: '🧃'),
  ShopProduct('kakao', 'Kakao', _i, 'dona', emoji: '☕'),
  // Shirinliklar
  ShopProduct('shokolad', 'Shokolad', _sh, 'dona', emoji: '🍫'),
  ShopProduct('konfet', 'Konfet', _sh, 'kg', emoji: '🍬'),
  ShopProduct('pechenye', 'Pechenye', _sh, 'kg', emoji: '🍪'),
  ShopProduct('tort', 'Tort', _sh, 'dona', emoji: '🎂'),
  ShopProduct('muzqaymoq', 'Muzqaymoq', _sh, 'dona', emoji: '🍦'),
  ShopProduct('vafli', 'Vafli', _sh, 'dona', emoji: '🧇'),
  ShopProduct('holva', 'Holva', _sh, 'kg', aliases: ['halva']),
  ShopProduct('zefir', 'Zefir', _sh, 'kg'),
  ShopProduct('marmelad', 'Marmelad', _sh, 'kg', emoji: '🍬'),
  ShopProduct('navvot', 'Navvot', _sh, 'kg'),
  // Uy-roʻzgʻor
  ShopProduct(
    'kir_kukun',
    'Kir yuvish kukuni',
    _u,
    'dona',
    emoji: '🧺',
    aliases: ['kir kukuni', 'poroshok'],
  ),
  ShopProduct(
    'idish_vosita',
    'Idish yuvish vositasi',
    _u,
    'dona',
    emoji: '🧽',
    aliases: ['fairy'],
  ),
  ShopProduct('sovun', 'Sovun', _u, 'dona', emoji: '🧼'),
  ShopProduct('shampun', 'Shampun', _u, 'dona', emoji: '🧴'),
  ShopProduct('tish_pasta', 'Tish pastasi', _u, 'dona', emoji: '🪥'),
  ShopProduct('tish_chotka', 'Tish choʻtkasi', _u, 'dona', emoji: '🪥'),
  ShopProduct(
    'hojatxona_qogoz',
    'Hojatxona qogʻozi',
    _u,
    'dona',
    emoji: '🧻',
    aliases: ['tualet qogʻozi'],
  ),
  ShopProduct('qogoz_sochiq', 'Qogʻoz sochiq', _u, 'dona', emoji: '🧻'),
  ShopProduct('salfetka', 'Salfetka', _u, 'dona', emoji: '🧻'),
  ShopProduct(
    'axlat_paket',
    'Axlat paketi',
    _u,
    'quti',
    emoji: '🗑️',
    aliases: ['musor paket'],
  ),
  ShopProduct('gubka', 'Gubka', _u, 'dona', emoji: '🧽'),
  ShopProduct('oqartiruvchi', 'Oqartiruvchi', _u, 'dona', emoji: '🧴'),
  ShopProduct('pol_vosita', 'Pol yuvish vositasi', _u, 'dona', emoji: '🧴'),
  ShopProduct('lampochka', 'Lampochka', _u, 'dona', emoji: '💡'),
  ShopProduct('batareya', 'Batareya', _u, 'dona', emoji: '🔋'),
  ShopProduct('folga', 'Folga', _u, 'dona'),
  // Bolalar uchun
  ShopProduct(
    'taglik',
    'Taglik',
    _bo,
    'quti',
    emoji: '👶',
    aliases: ['tagliklar', 'pampers', 'podguznik'],
  ),
  ShopProduct('bola_ovqat', 'Bolalar ovqati', _bo, 'dona', emoji: '🍼'),
  ShopProduct(
    'bola_sut',
    'Bolalar suti',
    _bo,
    'quti',
    emoji: '🍼',
    aliases: ['bolalar aralashmasi', 'smes'],
  ),
  ShopProduct('nam_salfetka', 'Nam salfetka', _bo, 'dona', emoji: '🧻'),
  ShopProduct('bola_sovun', 'Bolalar sovuni', _bo, 'dona', emoji: '🧼'),
  ShopProduct('bola_shampun', 'Bolalar shampuni', _bo, 'dona', emoji: '🧴'),
  ShopProduct('oyinchoq', 'Oʻyinchoq', _bo, 'dona', emoji: '🧸'),
];

/// Lowercase, one kind of apostrophe, single spaces: how names are compared.
String normalizeShopName(String text) => text
    .toLowerCase()
    .replaceAll(RegExp('[ʻʼ’‘`´\']'), "'")
    .replaceAll(RegExp(r'\s+'), ' ')
    .trim();

final Map<String, ShopProduct> _byName = () {
  final out = <String, ShopProduct>{};
  for (final p in shopCatalog) {
    out[normalizeShopName(p.name)] = p;
  }
  for (final p in shopCatalog) {
    for (final a in p.aliases) {
      out.putIfAbsent(normalizeShopName(a), () => p);
    }
  }
  return out;
}();

final Map<String, ShopProduct> _byKey = {for (final p in shopCatalog) p.key: p};

ShopProduct? productByKey(String? key) => key == null ? null : _byKey[key];

/// The catalog product a typed name means, or null.
ShopProduct? findProduct(String name) {
  final n = normalizeShopName(name);
  if (n.isEmpty) return null;
  final hit = _byName[n];
  if (hit != null) return hit;
  // A plural ("olmalar").
  if (n.endsWith('lar') && n.length > 4) {
    return _byName[n.substring(0, n.length - 3)];
  }
  return null;
}

/// Products whose name or other names contain [query], best matches first.
List<ShopProduct> searchProducts(String query) {
  final q = normalizeShopName(query);
  if (q.isEmpty) return const [];
  final starts = <ShopProduct>[];
  final contains = <ShopProduct>[];
  for (final p in shopCatalog) {
    final names = [p.name, ...p.aliases].map(normalizeShopName);
    if (names.any((n) => n.startsWith(q) || n.contains(' $q'))) {
      starts.add(p);
    } else if (names.any((n) => n.contains(q))) {
      contains.add(p);
    }
  }
  return [...starts, ...contains];
}

const _numberWords = {
  'bir': 1.0,
  'ikki': 2.0,
  'uch': 3.0,
  "to'rt": 4.0,
  'besh': 5.0,
  'olti': 6.0,
  'yetti': 7.0,
  'sakkiz': 8.0,
  "to'qqiz": 9.0,
  "o'n": 10.0,
  'yarim': 0.5,
};

const _unitWords = {
  'kg': 'kg',
  'kilo': 'kg',
  'kilogramm': 'kg',
  'kilogram': 'kg',
  'g': 'g',
  'gr': 'g',
  'gramm': 'g',
  'l': 'l',
  'litr': 'l',
  'ta': 'dona',
  'dona': 'dona',
  'shtuk': 'dona',
  "bog'": 'bog',
  'bog': 'bog',
  "bog'lam": 'bog',
  'quti': 'quti',
  'pachka': 'quti',
};

/// One line of a list read from text: "sabzi 2 kg", "3 ta non", "Sut".
class ParsedShopLine {
  const ParsedShopLine({
    required this.name,
    this.product,
    this.quantity,
    this.unit,
  });

  /// The catalog name when the product is known, else the typed name.
  final String name;
  final ShopProduct? product;
  final double? quantity;
  final String? unit;

  String get groupKey => product?.group ?? groupOther.key;
}

double? _number(String token) {
  final n = double.tryParse(token.replaceAll(',', '.'));
  if (n != null) return n;
  return _numberWords[token] ?? _countWord(token);
}

/// "uchta", "bitta", "ikkita": a number said with its counting word.
double? _countWord(String token) {
  if (!token.endsWith('ta') || token.length < 4) return null;
  final stem = token.substring(0, token.length - 2);
  if (stem == 'bit') return 1;
  final n = _numberWords[stem] ?? double.tryParse(stem);
  if (n != null) return n;
  // "to'rtta", "yettita": a doubled t, or an i before ta.
  if (stem.endsWith('t')) {
    return _numberWords[stem.substring(0, stem.length - 1)];
  }
  if (stem.endsWith('i')) {
    return _numberWords[stem.substring(0, stem.length - 1)];
  }
  return null;
}

bool _isCountWord(String token) => _countWord(token) != null;

/// Splits what was said ("ikki kilo sabzi uchta non bir litr sut") into
/// items. An item is a quantity and a name in either order ("sabzi ikki
/// kilo" too); commas and "va" split as well, and names said one after
/// another ("non sut tuxum") split when each is a catalog product.
List<String> splitSpokenText(String text) {
  final out = <String>[];
  final parts = text.split(
    RegExp(
      r',(?!\d)|(?<!\d),|\.(?!\d)|(?<!\d)\.|\bva\b',
      caseSensitive: false,
    ),
  );
  for (final part in parts) {
    final items = <List<String>>[];
    var cur = <String>[];
    var qtyFirst = false;
    var hasName = false;
    var hasQty = false;
    void start(String t, {required bool qty}) {
      if (cur.isNotEmpty) items.add(cur);
      cur = [t];
      qtyFirst = qty;
      hasQty = qty;
      hasName = !qty;
    }

    for (final t in part.trim().split(RegExp(r'\s+'))) {
      if (t.isEmpty) continue;
      final n = normalizeShopName(t);
      final isQty = _number(n) != null;
      final isUnit = !isQty && _unitWords.containsKey(n);
      if (cur.isEmpty) {
        start(t, qty: isQty);
        continue;
      }
      if (isUnit) {
        cur.add(t);
      } else if (isQty) {
        if (qtyFirst ? hasName : hasQty) {
          start(t, qty: true);
        } else {
          cur.add(t);
          hasQty = true;
        }
      } else if (!qtyFirst && hasQty) {
        start(t, qty: false);
      } else {
        cur.add(t);
        hasName = true;
      }
    }
    if (cur.isNotEmpty) items.add(cur);
    for (final item in items) {
      final named = item.any((t) {
        final n = normalizeShopName(t);
        return _number(n) == null && !_unitWords.containsKey(n);
      });
      if (!named && out.isNotEmpty) {
        out[out.length - 1] = '${out.last} ${item.join(' ')}';
      } else if (!item.any((t) => _number(normalizeShopName(t)) != null)) {
        out.addAll(_splitNames(item));
      } else {
        out.add(item.join(' '));
      }
    }
  }
  return [
    for (final o in out)
      if (o.trim().isNotEmpty) o.trim(),
  ];
}

/// "non sut tuxum" as three products, when every word belongs to one;
/// otherwise one name.
List<String> _splitNames(List<String> words) {
  final out = <String>[];
  var i = 0;
  while (i < words.length) {
    var found = 0;
    for (var len = 3; len >= 1; len--) {
      if (i + len > words.length) continue;
      if (findProduct(words.sublist(i, i + len).join(' ')) != null) {
        found = len;
        break;
      }
    }
    if (found == 0) return [words.join(' ')];
    out.add(words.sublist(i, i + found).join(' '));
    i += found;
  }
  return out;
}

/// Reads one typed line into a name, a quantity and a unit. The quantity
/// may come before or after the name, in digits or words ("ikki kilo").
/// A number with no unit takes the product's usual unit.
ParsedShopLine parseShoppingLine(String text) {
  final raw = text.trim().replaceAll(RegExp(r'\s+'), ' ');
  // "Non2 ta" → "Non 2 ta", and "Non, 2 ta" → "Non 2 ta" ("1,5" stays).
  final split = raw
      .replaceAllMapped(
        RegExp(r'(\p{L})(\d)', unicode: true),
        (m) => '${m[1]} ${m[2]}',
      )
      .replaceAll(RegExp(r'[,;.]+(?=\s|$)'), '')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
  // "2kg" → "2 kg".
  final spaced = split.replaceAllMapped(
    RegExp(r'(\d)(kg|gr|g|l|ta|litr)(?=\s|$)', caseSensitive: false),
    (m) => '${m[1]} ${m[2]}',
  );
  final tokens = spaced.split(' ');
  final norm = [for (final t in tokens) normalizeShopName(t)];
  double? qty;
  String? unit;
  final used = <int>{};
  if (tokens.length > 1) {
    for (var i = 0; i < norm.length; i++) {
      final n = _number(norm[i]);
      if (n == null) continue;
      var value = n;
      var last = i;
      // "bir yarim" is 1.5.
      if (i + 1 < norm.length && norm[i + 1] == 'yarim' && n >= 1) {
        value += 0.5;
        last = i + 1;
      }
      var u = last + 1 < norm.length ? _unitWords[norm[last + 1]] : null;
      final counted = u == null && _isCountWord(norm[i]);
      // A number counts next to a unit or at either end: "Non 3", "3 ta
      // non", "sut 2 l".
      if (u == null && i != 0 && last != norm.length - 1) continue;
      qty = value;
      unit = u;
      if (counted) unit = unitPiece.key;
      for (var k = i; k <= last; k++) {
        used.add(k);
      }
      if (u != null) used.add(last + 1);
      break;
    }
    // "sabzi kilo" is one kilo.
    if (qty == null) {
      final k = norm.indexOf('kilo');
      if (k > 0) {
        qty = 1;
        unit = unitKg.key;
        used.add(k);
      }
    }
  }
  var name = [
    for (final (i, t) in tokens.indexed)
      if (!used.contains(i)) t,
  ].join(' ').trim();
  if (name.isEmpty) {
    name = raw;
    qty = null;
    unit = null;
  }
  final product = findProduct(name);
  if (qty != null && unit == null) unit = product?.unit ?? unitPiece.key;
  if (qty != null && (qty <= 0 || qty > 100000)) {
    qty = null;
    unit = null;
  }
  return ParsedShopLine(
    name: product?.name ?? _capital(name),
    product: product,
    quantity: qty,
    unit: unit,
  );
}

String _capital(String t) =>
    t.isEmpty ? t : t[0].toUpperCase() + t.substring(1);

/// "2", "1,5", "0,25": a quantity as Uzbek writes it.
String formatQty(double q) {
  if (q == q.roundToDouble()) return q.toInt().toString();
  var s = q.toStringAsFixed(2);
  s = s.replaceFirst(RegExp(r'0+$'), '');
  return s.replaceAll('.', ',');
}

/// "2 kg", "3 dona", or empty when there is no quantity.
String qtyLabel(double? quantity, String? unit) {
  if (quantity == null) return '';
  final u = unitByKey(unit)?.label ?? '';
  return u.isEmpty ? formatQty(quantity) : '${formatQty(quantity)} $u';
}

/// The next quantity after + or −. Going below one step removes the
/// quantity (null).
double? stepQty(double? quantity, String? unit, {required bool up}) {
  final u = unitByKey(unit) ?? unitPiece;
  final q = quantity ?? 0;
  if (up) return quantity == null ? u.start : q + u.step;
  final next = q - u.step;
  return next < u.step / 2 ? null : next;
}

/// One item as a template or a trip keeps it.
class ShopLine {
  const ShopLine({
    required this.name,
    required this.groupKey,
    this.productId,
    this.quantity,
    this.unit,
    this.price,
    this.unplanned = false,
    this.cheque = false,
  });

  /// A saved line. One with no product (from the Telegram bot, where the
  /// quantity is in the text) is read with [parseShoppingLine].
  factory ShopLine.fromJson(Map<String, dynamic> j) {
    final name = j['name'] as String? ?? '';
    final quantity = (j['quantity'] as num?)?.toDouble();
    final productId = j['productId'] as String?;
    final price = (j['price'] as num?)?.round();
    final unplanned = j['unplanned'] == true;
    final cheque = j['cheque'] == true;
    if (productId == null && cheque) {
      // A cheque's line kept by the Telegram bot: its product is found
      // from its words.
      final p = matchChequeProduct(name, j['mxik'] as String?);
      return ShopLine(
        name: name,
        groupKey: p?.group ?? groupOther.key,
        productId: p?.key,
        quantity: quantity,
        unit: j['unit'] as String? ?? p?.unit,
        price: price,
        unplanned: unplanned,
        cheque: true,
      );
    }
    if (productId == null) {
      final p = ShopLine.parse(name);
      return ShopLine(
        name: p.name,
        groupKey: p.groupKey,
        productId: p.productId,
        quantity: quantity ?? p.quantity,
        unit: quantity == null ? p.unit : j['unit'] as String? ?? p.unit,
        price: price,
        unplanned: unplanned,
      );
    }
    return ShopLine(
      name: name,
      groupKey:
          j['group'] as String? ??
          productByKey(productId)?.group ??
          groupOther.key,
      productId: productId,
      quantity: quantity,
      unit: j['unit'] as String?,
      price: price,
      unplanned: unplanned,
      cheque: cheque,
    );
  }

  /// A typed line read with [parseShoppingLine]. A product not in the
  /// catalog gets the family's own product id.
  factory ShopLine.parse(String text) {
    final p = parseShoppingLine(text);
    return ShopLine(
      name: p.name,
      groupKey: p.groupKey,
      productId: p.product?.key ?? ownProductId(p.name),
      quantity: p.quantity,
      unit: p.unit ?? p.product?.unit,
    );
  }

  /// A catalog product, picked with its usual starting quantity.
  factory ShopLine.product(ShopProduct p) => ShopLine(
    name: p.name,
    groupKey: p.group,
    productId: p.key,
    quantity: unitByKey(p.unit)?.start,
    unit: p.unit,
  );

  final String name;
  final String groupKey;
  final String? productId;
  final double? quantity;
  final String? unit;

  /// What was paid for the whole line, in soʻm.
  final int? price;

  /// Bought though it was not on the list (a line of the cheque).
  final bool unplanned;

  /// A cheque's own line, as the Telegram bot keeps it.
  final bool cheque;

  ShopLine withPrice(int? price) => ShopLine(
    name: name,
    groupKey: groupKey,
    productId: productId,
    quantity: quantity,
    unit: unit,
    price: price,
    unplanned: unplanned,
    cheque: cheque,
  );

  Map<String, dynamic> toJson() => {
    'name': name,
    'group': groupKey,
    'productId': ?productId,
    'quantity': ?quantity,
    'unit': ?unit,
    'price': ?price,
    if (unplanned) 'unplanned': true,
    if (cheque) 'cheque': true,
  };

  String get emoji =>
      productByKey(productId)?.shownEmoji ?? groupByKey(groupKey).emoji;

  /// "Sariq sabzi 2 kg".
  String get label {
    final q = qtyLabel(quantity, unit);
    return q.isEmpty ? name : '$name $q';
  }
}

/// The id of the family's own product named [name].
String ownProductId(String name) {
  final id = 'o:${normalizeShopName(name)}';
  return id.length > 200 ? id.substring(0, 200) : id;
}

bool isOwnProductId(String? id) => id != null && id.startsWith('o:');

String encodeShopLines(Iterable<ShopLine> lines) =>
    jsonEncode([for (final l in lines.take(300)) l.toJson()]);

List<ShopLine> decodeShopLines(String json) {
  try {
    final list = jsonDecode(json);
    if (list is! List) return const [];
    return [
      for (final j in list)
        if (j is Map<String, dynamic>) ShopLine.fromJson(j),
    ];
  } on FormatException {
    return const [];
  }
}

// ------------------------------------------------------------------ prices

/// [q] of [from] in [to], for kg and g, or l; null when they don't mix.
double? convertQty(double q, String? from, String? to) {
  if (from == to) return q;
  if (from == 'g' && to == 'kg') return q / 1000;
  if (from == 'kg' && to == 'g') return q * 1000;
  return null;
}

/// The catalog product a cheque's line is for: its MXIK class name first
/// ("Kartoshka"), else the longest product name found in its words ("Mol
/// Goʻshti shilingan suyak" is Mol goʻshti).
ShopProduct? matchChequeProduct(String name, [String? mxik]) {
  if (mxik != null) {
    final byClass = findProduct(mxik);
    if (byClass != null) return byClass;
  }
  final text =
      ' ${normalizeShopName(name).replaceAll(RegExp(r"[^a-z0-9' ]"), ' ')} '
          .replaceAll(RegExp(r'\s+'), ' ');
  ShopProduct? best;
  var bestLength = 0;
  for (final p in shopCatalog) {
    for (final n in [p.name, ...p.aliases]) {
      final k = normalizeShopName(n);
      if (k.length > bestLength && text.contains(' $k ')) {
        best = p;
        bestLength = k.length;
      }
    }
  }
  if (best == null && mxik != null) {
    return matchChequeProduct(mxik);
  }
  return best;
}

/// How much of [unit] a cheque line holds: 1 × "Kartoshka 3kg" is 3 kg,
/// 0.906 of a kg item is 0.906 kg.
double chequeQty(String name, double quantity, String? unit) {
  if (unit == 'kg' || unit == 'l' || unit == 'g') {
    final pack = RegExp(
      r'(\d+(?:[.,]\d+)?)\s*(kg|g|gr|l|litr)\b',
      caseSensitive: false,
    ).firstMatch(name);
    if (pack != null && quantity == quantity.roundToDouble()) {
      final size = double.parse(pack.group(1)!.replaceAll(',', '.'));
      var u = pack.group(2)!.toLowerCase();
      if (u == 'gr') u = 'g';
      if (u == 'litr') u = 'l';
      final inUnit = convertQty(size, u, unit);
      if (inUnit != null && inUnit > 0) return quantity * inUnit;
    }
  }
  return quantity;
}

/// The last price the family paid for one product.
class PricePoint {
  const PricePoint({
    required this.linePrice,
    required this.at,
    this.unitPrice,
    this.unit,
    this.store,
  });

  /// What the whole line cost.
  final int linePrice;

  /// Per [unit], when the line had a quantity.
  final double? unitPrice;
  final String? unit;
  final DateTime at;
  final String? store;

  /// Older than 60 days: shown greyed.
  bool isOld(DateTime now) => now.difference(at).inDays > 60;

  /// What [quantity] of [qtyUnit] should cost, or the last line's price
  /// when there is no quantity to go by.
  int? costOf(double? quantity, String? qtyUnit) {
    if (quantity == null) return linePrice;
    final up = unitPrice;
    if (up == null) return null;
    final q = convertQty(quantity, qtyUnit, unit);
    return q == null ? null : (up * q).round();
  }
}

/// A finished trip, as prices are learned from it.
class TripPrices {
  const TripPrices(this.at, this.store, this.lines);

  final DateTime at;
  final String? store;
  final List<ShopLine> lines;
}

/// The latest price of each product (by product id) from [trips], newest
/// first or in any order.
Map<String, PricePoint> latestPrices(Iterable<TripPrices> trips) {
  final out = <String, PricePoint>{};
  for (final t in trips) {
    for (final l in t.lines) {
      final id = l.productId;
      final price = l.price;
      if (id == null || price == null || price <= 0) continue;
      final old = out[id];
      if (old != null && !old.at.isBefore(t.at)) continue;
      final q = l.quantity;
      out[id] = PricePoint(
        linePrice: price,
        unitPrice: q == null || q <= 0 ? null : price / q,
        unit: q == null ? null : l.unit,
        at: t.at,
        store: t.store,
      );
    }
  }
  return out;
}

// ------------------------------------------------------------- suggestions

/// A product the family buys regularly that is due again.
class DueProduct {
  const DueProduct({
    required this.line,
    required this.everyDays,
    required this.lastBought,
  });

  /// The product with its usual quantity.
  final ShopLine line;
  final int everyDays;
  final DateTime lastBought;
}

/// Products bought on at least three trips, whose usual gap (the median of
/// the gaps) has passed since they were last bought. Newest-due first.
List<DueProduct> dueProducts(Iterable<TripPrices> trips, DateTime now) {
  final days = <String, List<DateTime>>{};
  final lastLine = <String, (DateTime, ShopLine)>{};
  for (final t in trips) {
    final seen = <String>{};
    for (final l in t.lines) {
      final id = l.productId;
      if (id == null || !seen.add(id)) continue;
      days.putIfAbsent(id, () => []).add(t.at);
      final old = lastLine[id];
      if (old == null || old.$1.isBefore(t.at)) lastLine[id] = (t.at, l);
    }
  }
  final out = <(double, DueProduct)>[];
  for (final e in days.entries) {
    final when = e.value..sort();
    if (when.length < 3) continue;
    final gaps = [
      for (var i = 1; i < when.length; i++)
        when[i].difference(when[i - 1]).inHours / 24,
    ]..sort();
    final median = gaps[gaps.length ~/ 2];
    if (median < 1) continue;
    final since = now.difference(when.last).inHours / 24;
    if (since < median) continue;
    final last = lastLine[e.key]!.$2;
    out.add((
      since / median,
      DueProduct(
        line: ShopLine(
          name: last.name,
          groupKey: last.groupKey,
          productId: last.productId,
          quantity: last.quantity,
          unit: last.unit,
        ),
        everyDays: median.round(),
        lastBought: when.last,
      ),
    ));
  }
  out.sort((a, b) => b.$1.compareTo(a.$1));
  return [for (final o in out) o.$2];
}

// ------------------------------------------------------------ food report

/// What one month's shopping trips show: spending by group, the products
/// that cost most, how their prices moved against the month before, and
/// what was bought though it was not on the list.
class FoodReport {
  const FoodReport({
    required this.year,
    required this.month,
    required this.trips,
    required this.priced,
    required this.unplanned,
    required this.byGroup,
    required this.top,
    required this.changes,
  });

  final int year;
  final int month;

  /// Trips finished in the month.
  final int trips;

  /// What the lines with prices came to, and of that, lines not on the list.
  final int priced;
  final int unplanned;

  /// Group key to spending, biggest first.
  final List<(ShopGroup, int)> byGroup;

  /// The ten products that cost most: the line (its name and emoji), and
  /// what was spent on it.
  final List<(ShopLine, int)> top;

  /// Products bought in both months: the line and the change of the price
  /// per unit, in percent, biggest change first (five at most).
  final List<(ShopLine, int)> changes;

  bool get isEmpty => priced == 0;
}

/// The food report for [month] of [year] from [trips] (any order).
FoodReport foodReport(Iterable<TripPrices> trips, int year, int month) {
  bool inMonth(DateTime d, int y, int m) => d.year == y && d.month == m;
  final prev = DateTime(year, month - 1);
  var count = 0;
  var priced = 0;
  var unplanned = 0;
  final groups = <String, int>{};
  final spent = <String, int>{};
  final lineOf = <String, ShopLine>{};
  // Product -> unit -> (price, quantity), for this month and the last.
  final now = <String, Map<String?, (int, double)>>{};
  final before = <String, Map<String?, (int, double)>>{};
  for (final t in trips) {
    final thisMonth = inMonth(t.at, year, month);
    final lastMonth = inMonth(t.at, prev.year, prev.month);
    if (!thisMonth && !lastMonth) continue;
    if (thisMonth) count++;
    for (final l in t.lines) {
      final p = l.price;
      if (p == null || p <= 0) continue;
      final key = l.productId ?? 'n:${normalizeShopName(l.name)}';
      final q = l.quantity;
      if (q != null && q > 0) {
        final into = thisMonth ? now : before;
        final byUnit = into.putIfAbsent(key, () => {});
        final old = byUnit[l.unit] ?? (0, 0.0);
        byUnit[l.unit] = (old.$1 + p, old.$2 + q);
      }
      if (!thisMonth) continue;
      priced += p;
      if (l.unplanned) unplanned += p;
      groups[l.groupKey] = (groups[l.groupKey] ?? 0) + p;
      spent[key] = (spent[key] ?? 0) + p;
      lineOf.putIfAbsent(key, () => l);
    }
  }
  final byGroup = [
    for (final e in groups.entries) (groupByKey(e.key), e.value),
  ]..sort((a, b) => b.$2.compareTo(a.$2));
  final top = [
    for (final e in spent.entries) (lineOf[e.key]!, e.value),
  ]..sort((a, b) => b.$2.compareTo(a.$2));
  final changes = <(ShopLine, int)>[];
  for (final e in now.entries) {
    final old = before[e.key];
    final line = lineOf[e.key];
    if (old == null || line == null) continue;
    for (final u in e.value.entries) {
      final o = old[u.key];
      if (o == null || o.$2 <= 0 || u.value.$2 <= 0) continue;
      final was = o.$1 / o.$2;
      final is_ = u.value.$1 / u.value.$2;
      if (was <= 0) continue;
      final pct = ((is_ - was) / was * 100).round();
      if (pct != 0) changes.add((line, pct));
      break;
    }
  }
  changes.sort((a, b) => b.$2.abs().compareTo(a.$2.abs()));
  return FoodReport(
    year: year,
    month: month,
    trips: count,
    priced: priced,
    unplanned: unplanned,
    byGroup: byGroup,
    top: top.take(10).toList(),
    changes: changes.take(5).toList(),
  );
}
