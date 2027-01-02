import 'dart:convert';
import 'dart:math';

import 'package:serverpod/serverpod.dart';

import '../family/permissions.dart';
import '../generated/protocol.dart';
import 'quick_entry.dart';
import 'telegram_api.dart';
import 'telegram_book.dart';
import 'telegram_charts.dart';

/// Uzbekistan's clock: UTC+5 all year.
const _tashkent = Duration(hours: 5);

const monthNames = [
  'yanvar',
  'fevral',
  'mart',
  'aprel',
  'may',
  'iyun',
  'iyul',
  'avgust',
  'sentabr',
  'oktabr',
  'noyabr',
  'dekabr',
];

String _cap(String s) => s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);

/// A stretch of days, in the local midnights entries are saved with.
class Period {
  Period(this.key, this.from, this.to, this.title, this.month);

  /// today, yesterday, week, month, prev, or m-YYYY-MM for a named month.
  final String key;

  /// Milliseconds since 1970, from (inclusive) to (exclusive).
  final int from;
  final int to;
  final String title;

  /// The month ("2027-01") whose rates turn other currencies into soʻm.
  final String month;
}

/// One entry, read from the synced records.
class _E {
  _E(this.id, this.d, this.createdBy);
  final String id;
  final Map<String, dynamic> d;
  final String createdBy;
  String get type => d['type'] as String;
  int get amount => (d['amount'] as num).toInt();
  String get currencyId => d['currencyId'] as String;
  String? get categoryId => d['categoryId'] as String?;
  String get accountId => d['accountId'] as String;
  int get date => (d['date'] as num).toInt();
}

/// Stage 3 of the bot: balances, today's and the month's spending, budgets,
/// debts, chart pictures and typed questions. What each member sees follows
/// the app: the family's totals for those allowed the full report, only
/// their own entries for the others; entries are listed only from accounts
/// they may see.
class ReportFlow {
  ReportFlow(this.api, this.now);

  final TelegramApi api;
  final DateTime Function() now;

  static const btnBalance = '💰 Balans';
  static const btnToday = '📅 Bugun';
  static const btnMonth = '🗓 Shu oy';
  static const btnBudget = '🎯 Byudjet';
  static const btnDebts = '🤝 Qarzlar';
  static const btnReport = '📊 Hisobot';

  DateTime get _local => now().toUtc().add(_tashkent);

  int _ms(DateTime localMidnight) =>
      localMidnight.subtract(_tashkent).millisecondsSinceEpoch;

  String _monthKey(int y, int m) => '$y-${m.toString().padLeft(2, '0')}';

  /// The period [key] stands for, now.
  Period period(String key) {
    final t = _local;
    final today = DateTime.utc(t.year, t.month, t.day);
    final thisMonth = _monthKey(t.year, t.month);
    String dayTitle(DateTime d) => '${d.day}-${monthNames[d.month - 1]}';
    switch (key) {
      case 'today':
        return Period(
          key,
          _ms(today),
          _ms(today.add(const Duration(days: 1))),
          'Bugun, ${dayTitle(today)}',
          thisMonth,
        );
      case 'yesterday':
        final y = today.subtract(const Duration(days: 1));
        return Period(
          key,
          _ms(y),
          _ms(today),
          'Kecha, ${dayTitle(y)}',
          _monthKey(y.year, y.month),
        );
      case 'week':
        final start = today.subtract(Duration(days: today.weekday - 1));
        return Period(
          key,
          _ms(start),
          _ms(today.add(const Duration(days: 1))),
          'Shu hafta (${dayTitle(start)} – ${dayTitle(today)})',
          thisMonth,
        );
      case 'prev':
        final first = DateTime.utc(t.year, t.month - 1);
        return monthPeriod(first.year, first.month, key: key);
      default:
        final m = RegExp(r'^m-(\d{4})-(\d{2})$').firstMatch(key);
        if (m != null) {
          return monthPeriod(int.parse(m[1]!), int.parse(m[2]!));
        }
        return monthPeriod(t.year, t.month, key: 'month');
    }
  }

  Period monthPeriod(int y, int m, {String? key}) {
    final first = DateTime.utc(y, m);
    final next = DateTime.utc(y, m + 1);
    return Period(
      key ?? 'm-${_monthKey(y, m)}',
      _ms(first),
      _ms(next),
      '${_cap(monthNames[m - 1])} $y',
      _monthKey(y, m),
    );
  }

  // ------------------------------------------------------------ routing

  /// Handles the menu buttons and typed questions. Returns false when the
  /// text is not a question for the reports.
  Future<bool> onText(
    Session s,
    TelegramLink link,
    int chatId,
    String text,
  ) async {
    switch (text) {
      case btnBalance || '/balans':
        await _balance(s, link, chatId);
        return true;
      case btnToday || '/bugun':
        await _period(s, link, chatId, period('today'));
        return true;
      case btnMonth || '/oy':
        await _period(s, link, chatId, period('month'));
        return true;
      case btnBudget || '/byudjet':
        await _budget(s, link, chatId);
        return true;
      case btnDebts || '/qarzlar':
        await _debts(s, link, chatId);
        return true;
      case btnReport || '/hisobot':
        await _charts(s, link, chatId, period('month'));
        return true;
    }
    if (text.startsWith('/')) return false;
    return _question(s, link, chatId, text);
  }

  /// A typed question: "bugun", "kecha", "shu oy taksi", "bozor dekabr".
  Future<bool> _question(
    Session s,
    TelegramLink link,
    int chatId,
    String text,
  ) async {
    if (parseQuickEntry(text) != null) return false;
    final words = text
        .split(RegExp(r'\s+'))
        .map(normalizeWord)
        .where((w) => w.isNotEmpty)
        .toList();
    if (words.isEmpty || words.length > 5) return false;
    Period? p;
    final rest = <String>[];
    for (var i = 0; i < words.length; i++) {
      final w = words[i];
      final next = i + 1 < words.length ? words[i + 1] : '';
      if (w == 'bugun' || w == 'bugungi') {
        p = period('today');
      } else if (w == 'kecha' || w == 'kechagi') {
        p = period('yesterday');
      } else if ((w == 'shu' || w == 'bu') &&
          (next == 'hafta' || next == 'haftada')) {
        p = period('week');
        i++;
      } else if (w == 'hafta' || w == 'haftalik') {
        p = period('week');
      } else if ((w == 'shu' || w == 'bu') && next.startsWith('oy')) {
        p = period('month');
        i++;
      } else if (w == "o'tgan" && next.startsWith('oy')) {
        p = period('prev');
        i++;
      } else if (w == 'oy' || w == 'oylik') {
        p = period('month');
      } else if (monthNames.any(
        (m) => w.startsWith(m) && w.length <= m.length + 3,
      )) {
        final m = monthNames.indexWhere((m) => w.startsWith(m)) + 1;
        final t = _local;
        // A month later than this one means last year's.
        final year = m > t.month ? t.year - 1 : t.year;
        p = monthPeriod(year, m);
      } else if (w == 'balans' || w == 'qoldiq') {
        await _balance(s, link, chatId);
        return true;
      } else if (w == 'byudjet') {
        await _budget(s, link, chatId);
        return true;
      } else if (w == 'qarz' || w == 'qarzlar') {
        await _debts(s, link, chatId);
        return true;
      } else if (w != 'qancha' && w != 'nima' && w != 'uchun' && w != 'ga') {
        rest.add(w);
      }
    }
    final book = await Book.load(s, link.userId);
    final cat = rest.isEmpty
        ? null
        : book.matchCategory('expense', rest, const {}) ??
              book.matchCategory('income', rest, const {});
    if (p == null && cat == null) return false;
    if (rest.isNotEmpty && cat == null) return false;
    p ??= period('month');
    if (cat == null) {
      await _period(s, link, chatId, p, book: book);
    } else {
      await _category(s, link, chatId, book, p, cat.$1.id);
    }
    return true;
  }

  /// Handles a press on a report button (a pending row of kind report).
  Future<void> onCallback(
    Session s,
    TelegramLink link,
    int chatId,
    int messageId,
    TelegramPending row,
    String choice,
  ) async {
    final pd = jsonDecode(row.data) as Map<String, dynamic>;
    final p = period(pd['p'] as String? ?? 'month');
    switch (choice) {
      case 't':
        await _period(s, link, chatId, period('today'), edit: messageId);
      case 'w':
        await _period(s, link, chatId, period('week'), edit: messageId);
      case 'm':
        await _period(s, link, chatId, period('month'), edit: messageId);
      case 'l':
        await _period(s, link, chatId, period('prev'), edit: messageId);
      case 'g':
        await _charts(s, link, chatId, p);
      case 'b':
        await _period(s, link, chatId, p, edit: messageId);
      default:
        final m = RegExp(r'^c(\d+)$').firstMatch(choice);
        final opts = (pd['opts'] as List? ?? const []).cast<String>();
        if (m == null) return;
        final i = int.parse(m[1]!);
        if (i >= opts.length) return;
        final book = await Book.load(s, link.userId);
        await _category(s, link, chatId, book, p, opts[i], edit: messageId);
    }
  }

  // ------------------------------------------------------------ balance

  Future<void> _balance(Session s, TelegramLink link, int chatId) async {
    final book = await Book.load(s, link.userId);
    if (book.accounts.isEmpty) {
      await _send(chatId, 'Sizga koʻrinadigan hisob yoʻq.');
      return;
    }
    final moved = await _accountMovements(s, link.familyId);
    final totals = <String, int>{};
    final lines = <String>[];
    for (final a in book.accounts) {
      final balance = a.openingBalance + (moved[a.id] ?? 0);
      totals[a.currencyId] = (totals[a.currencyId] ?? 0) + balance;
      final icon = switch (a.type) {
        'card' => '💳',
        'savings' => '🏦',
        _ => '👛',
      };
      lines.add('$icon ${a.name}: ${book.money(balance, a.currencyId)}');
    }
    final main = book.ctx.family.mainCurrencyId;
    final order = totals.keys.toList()
      ..sort((a, b) => a == main ? -1 : (b == main ? 1 : a.compareTo(b)));
    final total = [
      for (final c in order) book.money(totals[c]!, c),
    ].join(' · ');
    final debts = await _debtTotals(s, link, book);
    final out = StringBuffer(
      '💰 Balans\n\n${lines.join('\n')}\n\nJami: $total',
    );
    if (debts.$1.isNotEmpty) out.write('\n➡️ Sizga qarzdorlar: ${debts.$1}');
    if (debts.$2.isNotEmpty) out.write('\n⬅️ Siz qarzdorsiz: ${debts.$2}');
    await _send(chatId, out.toString());
  }

  /// What entries moved in and out of each account, by account id.
  Future<Map<String, int>> _accountMovements(Session s, int familyId) async {
    final out = <String, int>{};
    final rows = await s.db.unsafeQuery(
      '''
SELECT d->>'accountId', SUM(CASE WHEN d->>'type' IN ('income', 'debtIn')
         THEN (d->>'amount')::bigint ELSE -(d->>'amount')::bigint END)::bigint
FROM (SELECT data::jsonb AS d FROM sync_record
      WHERE "familyId" = @family AND kind = @kind AND deleted = false) e
GROUP BY 1
''',
      parameters: QueryParameters.named({
        'family': familyId,
        'kind': kindEntry,
      }),
    );
    for (final r in rows) {
      final id = r[0] as String?;
      if (id != null) out[id] = (out[id] ?? 0) + (r[1] as num).toInt();
    }
    final transfers = await s.db.unsafeQuery(
      '''
SELECT d->>'toAccountId', SUM((d->>'toAmount')::bigint)::bigint
FROM (SELECT data::jsonb AS d FROM sync_record
      WHERE "familyId" = @family AND kind = @kind AND deleted = false) e
WHERE d->>'type' = 'transfer' AND d->>'toAccountId' IS NOT NULL
GROUP BY 1
''',
      parameters: QueryParameters.named({
        'family': familyId,
        'kind': kindEntry,
      }),
    );
    for (final r in transfers) {
      final id = r[0] as String?;
      if (id != null) out[id] = (out[id] ?? 0) + (r[1] as num).toInt();
    }
    return out;
  }

  // ------------------------------------------------------------- debts

  /// Open debts the member sees: their own, or everyone's for the owner and
  /// those who see every account.
  /// The open debts [link]'s member may see, with what is left of each.
  /// Each map also holds `_id` and `_createdBy`.
  Future<List<(Map<String, dynamic>, int)>> openDebts(
    Session s,
    TelegramLink link,
    Book book,
  ) => _openDebts(s, link, book);

  Future<List<(Map<String, dynamic>, int)>> _openDebts(
    Session s,
    TelegramLink link,
    Book book,
  ) async {
    final all = seesAllDebts(book.ctx.me);
    final rows = await SyncRecord.db.find(
      s,
      where: (r) =>
          r.familyId.equals(link.familyId) &
          r.kind.equals(kindDebt) &
          r.deleted.equals(false),
    );
    final debts = [
      for (final r in rows)
        if (all || r.createdBy == link.userId.toString())
          (
            r.recordId,
            {
              ...jsonDecode(r.data) as Map<String, dynamic>,
              '_id': r.recordId,
              '_createdBy': r.createdBy,
            },
          ),
    ];
    if (debts.isEmpty) return [];
    final repaid = <String, int>{};
    final moves = await s.db.unsafeQuery(
      '''
SELECT d->>'debtId', d->>'type', SUM((d->>'amount')::bigint)::bigint
FROM (SELECT data::jsonb AS d FROM sync_record
      WHERE "familyId" = @family AND kind = @kind AND deleted = false) e
WHERE d->>'debtId' IS NOT NULL
GROUP BY 1, 2
''',
      parameters: QueryParameters.named({
        'family': link.familyId,
        'kind': kindEntry,
      }),
    );
    final byDebt = <String, Map<String, int>>{};
    for (final r in moves) {
      byDebt.putIfAbsent(r[0] as String, () => {})[r[1] as String] =
          (r[2] as num).toInt();
    }
    final out = <(Map<String, dynamic>, int)>[];
    for (final (id, d) in debts) {
      final back = d['direction'] == 'lent' ? 'debtIn' : 'debtOut';
      repaid[id] = byDebt[id]?[back] ?? 0;
      final left = (d['amount'] as num).toInt() - repaid[id]!;
      if (left > 0) out.add((d, left));
    }
    return out;
  }

  Future<(String, String)> _debtTotals(
    Session s,
    TelegramLink link,
    Book book,
  ) async {
    final open = await _openDebts(s, link, book);
    final lent = <String, int>{}, borrowed = <String, int>{};
    for (final (d, left) in open) {
      final m = d['direction'] == 'lent' ? lent : borrowed;
      final c = d['currencyId'] as String;
      m[c] = (m[c] ?? 0) + left;
    }
    String text(Map<String, int> m) =>
        [for (final e in m.entries) book.money(e.value, e.key)].join(' · ');
    return (text(lent), text(borrowed));
  }

  Future<void> _debts(Session s, TelegramLink link, int chatId) async {
    final book = await Book.load(s, link.userId);
    final open = await _openDebts(s, link, book);
    if (open.isEmpty) {
      await _send(chatId, '🤝 Ochiq qarzlar yoʻq.');
      return;
    }
    final today = _local;
    final todayDay = DateTime.utc(today.year, today.month, today.day);
    open.sort((a, b) {
      final da = a.$1['dueDate'] as int?, db = b.$1['dueDate'] as int?;
      if (da == null) return db == null ? 0 : 1;
      if (db == null) return -1;
      return da.compareTo(db);
    });
    final lines = <String>[];
    for (final (d, left) in open) {
      final who = d['personName'] as String;
      final money = book.money(left, d['currencyId'] as String);
      var line = d['direction'] == 'lent'
          ? '➡️ $who sizga qarzdor: $money'
          : '⬅️ Siz $who ga qarzdorsiz: $money';
      final due = d['dueDate'] as int?;
      if (due != null) {
        final local = DateTime.fromMillisecondsSinceEpoch(
          due,
          isUtc: true,
        ).add(_tashkent);
        final dueDay = DateTime.utc(local.year, local.month, local.day);
        final days = dueDay.difference(todayDay).inDays;
        final date =
            '${local.day.toString().padLeft(2, '0')}.'
            '${local.month.toString().padLeft(2, '0')}';
        line += days < 0
            ? '\n   ⚠️ muddati oʻtgan ($date)'
            : days == 0
            ? '\n   ⏰ bugun qaytarish kuni'
            : '\n   qaytarish: $date ($days kun qoldi)';
      }
      lines.add(line);
    }
    await _send(chatId, '🤝 Ochiq qarzlar\n\n${lines.join('\n\n')}');
  }

  // --------------------------------------------------- spending totals

  /// Expense and income entries of the family in [p].
  Future<List<_E>> _entries(Session s, int familyId, Period p) async {
    final rows = await s.db.unsafeQuery(
      '''
SELECT "recordId", data, "createdBy" FROM sync_record
WHERE "familyId" = @family AND kind = @kind AND deleted = false
  AND (data::jsonb->>'date')::bigint >= @from
  AND (data::jsonb->>'date')::bigint < @to
  AND data::jsonb->>'type' IN ('expense', 'income')
''',
      parameters: QueryParameters.named({
        'family': familyId,
        'kind': kindEntry,
        'from': p.from,
        'to': p.to,
      }),
    );
    return [
      for (final r in rows)
        _E(
          r[0] as String,
          jsonDecode(r[1] as String) as Map<String, dynamic>,
          (r[2] as String?) ?? '',
        ),
    ];
  }

  /// The entries whose totals [book]'s member sees: the family's with the
  /// full report, otherwise their own.
  List<_E> _counted(Book book, List<_E> all) => book.ctx.canSeeFullReport
      ? all
      : [
          for (final e in all)
            if (e.createdBy == book.ctx.me.userId.toString()) e,
        ];

  /// Rates that turn other currencies into the main one.
  Future<_Rates> _rates(Session s, Book book) async {
    final rows = await SyncRecord.db.find(
      s,
      where: (r) =>
          r.familyId.equals(book.ctx.family.id!) &
          r.kind.equals(kindRate) &
          r.deleted.equals(false),
    );
    return _Rates(
      book.ctx.family.mainCurrencyId,
      {for (final c in book.currencies.values) c.id: c.decimals},
      [for (final r in rows) jsonDecode(r.data) as Map<String, dynamic>],
    );
  }

  /// Sums [list] in the main currency at [month]'s rate; money with no rate
  /// stays in its own currency.
  (int, Map<String, int>) _sum(
    Iterable<_E> list,
    _Rates rates,
    String month,
  ) {
    var main = 0;
    final other = <String, int>{};
    for (final e in list) {
      final v = rates.toMain(e.amount, e.currencyId, month);
      if (v != null) {
        main += v;
      } else {
        other[e.currencyId] = (other[e.currencyId] ?? 0) + e.amount;
      }
    }
    return (main, other);
  }

  String _moneyWithOthers(Book book, (int, Map<String, int>) sum) {
    final main = book.ctx.family.mainCurrencyId;
    final parts = [
      if (main != null) book.money(sum.$1, main),
      for (final e in sum.$2.entries) book.money(e.value, e.key),
    ];
    return parts.isEmpty ? '0' : parts.join(' + ');
  }

  String _bar(double share, {int width = 10}) {
    final n = (share.clamp(0.0, 1.0) * width).round();
    return '▓' * n + '░' * (width - n);
  }

  /// Public for the alerts: a period's totals with their buttons.
  Future<void> showPeriod(
    Session s,
    TelegramLink link,
    int chatId,
    Period p, {
    String? header,
  }) => _period(s, link, chatId, p, header: header);

  Future<void> _period(
    Session s,
    TelegramLink link,
    int chatId,
    Period p, {
    Book? book,
    int? edit,
    String? header,
  }) async {
    book ??= await Book.load(s, link.userId);
    final rates = await _rates(s, book);
    final list = _counted(book, await _entries(s, link.familyId, p));
    final spent = _sum(list.where((e) => e.type == 'expense'), rates, p.month);
    final earned = _sum(list.where((e) => e.type == 'income'), rates, p.month);
    final main = book.ctx.family.mainCurrencyId;

    // Spending by main category, in the main currency.
    final byCat = <String, int>{};
    for (final e in list.where((e) => e.type == 'expense')) {
      final v = rates.toMain(e.amount, e.currencyId, p.month);
      if (v == null) continue;
      final c = book.category(e.categoryId);
      final key = c?.parentId ?? c?.id ?? '';
      byCat[key] = (byCat[key] ?? 0) + v;
    }
    final top = byCat.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final lines = <String>[
      ?header,
      '📅 ${p.title}',
      if (!book.ctx.canSeeFullReport) '(faqat oʻz yozuvlaringiz)',
      '',
      '💸 Xarajat: ${_moneyWithOthers(book, spent)}',
      '💰 Kirim: ${_moneyWithOthers(book, earned)}',
    ];
    if (main != null && spent.$2.isEmpty && earned.$2.isEmpty) {
      final diff = earned.$1 - spent.$1;
      lines.add('⚖️ Farq: ${diff >= 0 ? '+' : ''}${book.money(diff, main)}');
    }
    if (top.isNotEmpty && spent.$1 > 0 && main != null) {
      lines.add('');
      for (final e in top.take(6)) {
        final share = e.value / spent.$1;
        final name = e.key.isEmpty
            ? 'Toifasiz'
            : book.category(e.key)?.name ?? 'Boshqa';
        lines.add('${_bar(share)} ${(share * 100).round()}% $name');
        lines.add('      ${book.money(e.value, main)}');
      }
    }
    if (list.isEmpty) lines.add('\nBu davrda yozuv yoʻq.');
    final cats = [
      for (final e in top.take(6))
        if (e.key.isNotEmpty) e.key,
    ];
    final row = await _pending(s, link, {'p': p.key, 'opts': cats});
    String cb(String c) => 'p:${row.id}:$c';
    Map<String, String> btn(String t, String c) => {
      'text': t,
      'callback_data': cb(c),
    };
    final catButtons = [
      for (final (i, id) in cats.take(4).indexed)
        btn(book.category(id)?.name ?? '?', 'c$i'),
    ];
    final keyboard = {
      'inline_keyboard': [
        [
          btn(p.key == 'today' ? '• Bugun' : 'Bugun', 't'),
          btn(p.key == 'week' ? '• Hafta' : 'Hafta', 'w'),
          btn(p.key == 'month' ? '• Shu oy' : 'Shu oy', 'm'),
          btn(p.key == 'prev' ? '• Oʻtgan oy' : 'Oʻtgan oy', 'l'),
        ],
        if (catButtons.isNotEmpty)
          catButtons.sublist(0, min(2, catButtons.length)),
        if (catButtons.length > 2) catButtons.sublist(2),
        [btn('📊 Diagramma', 'g')],
      ],
    };
    await _show(chatId, lines.join('\n'), keyboard, edit);
  }

  /// One category's total and its entries in [p].
  Future<void> _category(
    Session s,
    TelegramLink link,
    int chatId,
    Book book,
    Period p,
    String categoryId, {
    int? edit,
  }) async {
    final rates = await _rates(s, book);
    final ids = {
      categoryId,
      for (final c in book.subcategories(categoryId)) c.id,
    };
    final all = await _entries(s, link.familyId, p);
    final list =
        _counted(book, all).where((e) => ids.contains(e.categoryId)).toList()
          ..sort((a, b) => b.date.compareTo(a.date));
    final sum = _sum(list, rates, p.month);
    final name = book.categoryLabel(categoryId);
    final lines = <String>[
      '📂 $name · ${p.title}',
      '',
      'Jami: ${_moneyWithOthers(book, sum)} (${list.length} ta yozuv)',
    ];
    // Entries are listed only from accounts the member may see.
    final visible = [
      for (final e in list)
        if (book.account(e.accountId) != null) e,
    ];
    if (visible.isNotEmpty) lines.add('');
    for (final e in visible.take(15)) {
      final d = DateTime.fromMillisecondsSinceEpoch(
        e.date,
        isUtc: true,
      ).add(_tashkent);
      final note = (e.d['note'] as String? ?? '').trim();
      final sub = e.categoryId != categoryId
          ? ' · ${book.category(e.categoryId)?.name ?? ''}'
          : '';
      lines.add(
        '${d.day.toString().padLeft(2, '0')}.${d.month.toString().padLeft(2, '0')} '
        '${book.money(e.amount, e.currencyId)}$sub${note.isEmpty ? '' : ' · $note'}',
      );
    }
    if (visible.length > 15) lines.add('… yana ${visible.length - 15} ta');
    final row = await _pending(s, link, {'p': p.key});
    final keyboard = {
      'inline_keyboard': [
        [
          {'text': '⬅️ Orqaga', 'callback_data': 'p:${row.id}:b'},
        ],
      ],
    };
    await _show(chatId, lines.join('\n'), keyboard, edit);
  }

  // ------------------------------------------------------------- budget

  /// Public for the alerts: the Byudjet message.
  Future<void> showBudget(Session s, TelegramLink link, int chatId) =>
      _budget(s, link, chatId);

  /// This month's limits with the whole family's spending against each,
  /// in the app's order.
  Future<List<BudgetRow>> budgetRows(
    Session s,
    int familyId,
    Book book,
    Period p,
  ) async {
    final rates = await _rates(s, book);
    final rows = await SyncRecord.db.find(
      s,
      where: (r) =>
          r.familyId.equals(familyId) &
          r.kind.equals(kindBudget) &
          r.deleted.equals(false),
    );
    // The limit that holds this month: the latest set on or before it.
    final limits = <String, Map<String, dynamic>>{};
    for (final r in rows) {
      final d = jsonDecode(r.data) as Map<String, dynamic>;
      final month = d['month'] as String;
      if (month.compareTo(p.month) > 0) continue;
      final c = d['categoryId'] as String;
      final old = limits[c];
      if (old == null || month.compareTo(old['month'] as String) > 0) {
        limits[c] = d;
      }
    }
    limits.removeWhere((_, d) => (d['amount'] as num) <= 0);
    if (limits.isEmpty) return [];
    // The bars count the whole family's spending, as in the app.
    final spentBy = <String, int>{};
    for (final e in await _entries(s, familyId, p)) {
      if (e.type != 'expense') continue;
      final v = rates.toMain(e.amount, e.currencyId, p.month);
      if (v == null) continue;
      final c = book.category(e.categoryId);
      final key = c?.parentId ?? c?.id;
      if (key != null) spentBy[key] = (spentBy[key] ?? 0) + v;
    }
    final out = [
      for (final e in limits.entries)
        BudgetRow(
          e.key,
          book.category(e.key)?.name ?? 'Toifa',
          (e.value['amount'] as num).toInt(),
          spentBy[e.key] ?? 0,
          e.value['currencyId'] as String,
        ),
    ];
    out.sort(
      (a, b) => (book.category(a.categoryId)?.sortOrder ?? 0).compareTo(
        book.category(b.categoryId)?.sortOrder ?? 0,
      ),
    );
    return out;
  }

  Future<void> _budget(Session s, TelegramLink link, int chatId) async {
    final book = await Book.load(s, link.userId);
    final p = period('month');
    final rows = await budgetRows(s, link.familyId, book, p);
    if (rows.isEmpty) {
      await _send(
        chatId,
        '🎯 Byudjet hali belgilanmagan. Ilovaning Byudjet boʻlimida '
        'toifalarga oylik chegara qoʻyish mumkin.',
      );
      return;
    }
    final lines = <String>['🎯 Byudjet · ${p.title}', ''];
    for (final r in rows) {
      final limit = r.limit;
      final cur = r.currencyId;
      final spent = r.spent;
      final share = spent / limit;
      final name = r.name;
      final flag = share >= 1 ? '🔴' : (share >= 0.8 ? '🟠' : '🟢');
      lines.add('$flag $name');
      lines.add('${_bar(share)} ${(share * 100).round()}%');
      lines.add(
        share > 1
            ? '${book.money(spent, cur)} / ${book.money(limit, cur)} · '
                  'oshdi ${book.money(spent - limit, cur)}'
            : '${book.money(spent, cur)} / ${book.money(limit, cur)} · '
                  'qoldi ${book.money(limit - spent, cur)}',
      );
      lines.add('');
    }
    await _send(chatId, lines.join('\n').trimRight());
  }

  // ------------------------------------------------------------- charts

  Future<void> _charts(
    Session s,
    TelegramLink link,
    int chatId,
    Period p,
  ) async {
    final book = await Book.load(s, link.userId);
    final main = book.ctx.family.mainCurrencyId;
    if (main == null) {
      await _send(chatId, 'Asosiy valyuta belgilanmagan.');
      return;
    }
    final rates = await _rates(s, book);
    final list = _counted(book, await _entries(s, link.familyId, p));
    final byCat = <String, int>{};
    for (final e in list.where((e) => e.type == 'expense')) {
      final v = rates.toMain(e.amount, e.currencyId, p.month);
      if (v == null) continue;
      final c = book.category(e.categoryId);
      final key = c?.parentId ?? c?.id ?? '';
      byCat[key] = (byCat[key] ?? 0) + v;
    }
    final sorted = byCat.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    // Seven biggest, the rest together.
    final slices = <(String, String, int)>[];
    for (final e in sorted.take(7)) {
      slices.add((
        e.key.isEmpty ? 'Toifasiz' : book.category(e.key)?.name ?? 'Boshqa',
        book.money(e.value, main),
        e.value,
      ));
    }
    final rest = sorted.skip(7).fold<int>(0, (a, e) => a + e.value);
    if (rest > 0) slices.add(('Boshqalar', book.money(rest, main), rest));
    final total = byCat.values.fold<int>(0, (a, b) => a + b);
    final who = book.ctx.canSeeFullReport ? 'Oila' : 'Oʻzingiz';
    final ring = ringChart(
      title: '${p.title}: xarajatlar',
      subtitle: '$who · ${book.currencies[main]?.code ?? ''}',
      centre: _short(total, book.decimalsOf(main)),
      slices: slices,
    );
    await api.sendPhoto(
      chatId,
      ring,
      caption: '📊 ${p.title}: xarajat ${book.money(total, main)}',
    );

    // The last six months, income against spending.
    final t = _local;
    final months = <(String, int, int)>[];
    for (var i = 5; i >= 0; i--) {
      final first = DateTime.utc(t.year, t.month - i);
      final mp = monthPeriod(first.year, first.month);
      final ml = _counted(book, await _entries(s, link.familyId, mp));
      final inc = _sum(ml.where((e) => e.type == 'income'), rates, mp.month).$1;
      final exp = _sum(
        ml.where((e) => e.type == 'expense'),
        rates,
        mp.month,
      ).$1;
      months.add((_cap(monthNames[first.month - 1]).substring(0, 3), inc, exp));
    }
    final bars = monthBars(
      title: 'Oxirgi 6 oy',
      subtitle: '$who · ${book.currencies[main]?.code ?? ''}',
      months: months,
      short: (v) => _short(v, book.decimalsOf(main)),
    );
    await api.sendPhoto(
      chatId,
      bars,
      caption: '📈 Oxirgi 6 oy: kirim va xarajat',
    );
  }

  /// "1,2 mln", "850 ming", for chart labels.
  String _short(int minor, int decimals) {
    final v = minor / pow(10, decimals);
    if (v.abs() >= 1e9) return '${(v / 1e9).toStringAsFixed(1)} mlrd';
    if (v.abs() >= 1e6) return '${(v / 1e6).toStringAsFixed(1)} mln';
    if (v.abs() >= 1e3) return '${(v / 1e3).round()} ming';
    return v.round().toString();
  }

  // ------------------------------------------------------------ helpers

  Future<TelegramPending> _pending(
    Session s,
    TelegramLink link,
    Map<String, dynamic> data,
  ) => TelegramPending.db.insertRow(
    s,
    TelegramPending(
      telegramUserId: link.telegramUserId,
      kind: 'report',
      data: jsonEncode(data),
      createdAt: now().toUtc(),
    ),
  );

  Future<void> _show(int chatId, String text, Object markup, int? edit) async {
    if (edit != null) {
      final r = await api.call('editMessageText', {
        'chat_id': chatId,
        'message_id': edit,
        'text': text,
        'reply_markup': markup,
      });
      if (r != null) return;
    }
    await api.call('sendMessage', {
      'chat_id': chatId,
      'text': text,
      'reply_markup': markup,
    });
  }

  Future<void> _send(int chatId, String text) =>
      api.call('sendMessage', {'chat_id': chatId, 'text': text});
}

/// The family's monthly rates, as the app uses them: a month with no rate
/// uses the last one typed before it, and a month before the first rate
/// uses the first.
class _Rates {
  _Rates(this.main, this.decimals, List<Map<String, dynamic>> rates) {
    for (final r in rates) {
      if (r['baseCurrencyId'] != main) continue;
      if (_parse(r['rate'] as String? ?? '') == null) continue;
      _by.putIfAbsent(r['currencyId'] as String, () => []).add(r);
    }
    for (final l in _by.values) {
      l.sort((a, b) => (a['month'] as String).compareTo(b['month'] as String));
    }
  }

  final String? main;
  final Map<String, int> decimals;
  final _by = <String, List<Map<String, dynamic>>>{};

  int? toMain(int minor, String currencyId, String month) {
    if (currencyId == main) return minor;
    final list = _by[currencyId];
    final m = main;
    if (list == null || list.isEmpty || m == null) return null;
    Map<String, dynamic>? best;
    for (final r in list) {
      if ((r['month'] as String).compareTo(month) > 0) break;
      best = r;
    }
    best ??= list.first;
    final from = decimals[currencyId], to = decimals[m];
    if (from == null || to == null) return null;
    final (n, scale) = _parse(best['rate'] as String)!;
    final top = BigInt.from(minor) * n * BigInt.from(10).pow(to);
    final bottom = scale * BigInt.from(10).pow(from);
    return ((top + bottom ~/ BigInt.two) ~/ bottom).toInt();
  }

  static (BigInt, BigInt)? _parse(String text) {
    final m = RegExp(r'^(\d+)(?:\.(\d+))?$').firstMatch(text.trim());
    if (m == null) return null;
    final frac = m[2] ?? '';
    final n = BigInt.parse('${m[1]}$frac');
    if (n == BigInt.zero) return null;
    return (n, BigInt.from(10).pow(frac.length));
  }
}

/// One category's monthly limit and what the family spent against it.
class BudgetRow {
  BudgetRow(
    this.categoryId,
    this.name,
    this.limit,
    this.spent,
    this.currencyId,
  );
  final String categoryId;
  final String name;
  final int limit;
  final int spent;
  final String currencyId;
  double get share => limit <= 0 ? 0 : spent / limit;
}
