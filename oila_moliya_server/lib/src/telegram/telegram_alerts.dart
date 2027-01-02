import 'dart:convert';
import 'dart:math';

import 'package:serverpod/serverpod.dart';

import '../family/permissions.dart';
import '../generated/protocol.dart';
import 'quick_entry.dart';
import 'telegram_api.dart';
import 'telegram_book.dart';
import 'telegram_entries.dart';
import 'telegram_reports.dart';

const _tashkent = Duration(hours: 5);

/// Reminders and alerts sent by the bot (stage 4): repeating payments and
/// debts due, budget limits reached and the Sunday summary. Only linked
/// members get them, and nothing is sent between [quietFrom] and
/// [quietTo] Tashkent time. Each alert is remembered in telegram_alert, so
/// it goes out once.
class AlertFlow {
  AlertFlow(this.api, this.now, this.entries, this.reports);

  final TelegramApi api;
  final DateTime Function() now;
  final EntryFlow entries;
  final ReportFlow reports;

  static const quietFrom = 22;
  static const quietTo = 8;

  /// The hour repeating payments and debts are reminded of.
  static const morningHour = 9;

  /// Sunday's summary hour.
  static const summaryHour = 20;

  /// The hour on the 1st when last month's food report is sent.
  static const foodReportHour = 9;

  /// Sends the food report of a month (set by the shopping list).
  Future<void> Function(Session s, TelegramLink link, int year, int month)?
  foodReport;

  /// How long a typed amount is waited for.
  static const waitTime = Duration(minutes: 30);

  DateTime get _local => now().toUtc().add(_tashkent);

  static String dayKey(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';

  /// The Tashkent day a stored date (ms of local midnight) falls on.
  static DateTime localDay(int ms) {
    final l = DateTime.fromMillisecondsSinceEpoch(
      ms,
      isUtc: true,
    ).add(_tashkent);
    return DateTime.utc(l.year, l.month, l.day);
  }

  /// A Tashkent day as the ms the phones store for it.
  static int dayMs(DateTime day) => DateTime.utc(
    day.year,
    day.month,
    day.day,
  ).subtract(_tashkent).millisecondsSinceEpoch;

  // ------------------------------------------------------------ the tick

  /// Looks for alerts due now and sends them. The server calls this every
  /// few minutes.
  Future<void> tick(Session s) async {
    final t = _local;
    if (t.hour >= quietFrom || t.hour < quietTo) return;
    final today = DateTime.utc(t.year, t.month, t.day);
    final links = await TelegramLink.db.find(s);
    for (final link in links) {
      try {
        await _forLink(s, link, t, today);
      } on Object catch (e) {
        s.log(
          'Telegram alerts for one member failed: $e',
          level: LogLevel.warning,
        );
      }
    }
    // Old rows are kept two months, long enough for every key to be past.
    final old = now().toUtc().subtract(const Duration(days: 62));
    await TelegramAlert.db.deleteWhere(
      s,
      where: (a) => a.createdAt < old,
    );
  }

  Future<void> _forLink(
    Session s,
    TelegramLink link,
    DateTime t,
    DateTime today,
  ) async {
    final member = await FamilyMember.db.findFirstRow(
      s,
      where: (m) => m.userId.equals(link.userId),
    );
    if (member == null || member.familyId != link.familyId) return;
    final sent = {
      for (final a in await TelegramAlert.db.find(
        s,
        where: (a) => a.userId.equals(link.userId),
      ))
        a.key: a,
    };
    Book? book;
    Future<Book> bookOf() async => book ??= await Book.load(s, link.userId);

    if (t.hour >= morningHour) {
      await _recurring(s, link, today, sent, bookOf);
      await _debts(s, link, today, sent, bookOf);
    }
    if (isOwner(member) || member.preset == 'admin') {
      await _budgets(s, link, sent, bookOf);
    }
    if (t.day == 1 &&
        t.hour >= foodReportHour &&
        foodReport != null &&
        (isOwner(member) || member.preset == 'admin')) {
      final last = DateTime.utc(t.year, t.month - 1);
      final key = 'food:${last.year}-${last.month.toString().padLeft(2, '0')}';
      if (!sent.containsKey(key) && await _mark(s, link, key)) {
        await foodReport!(s, link, last.year, last.month);
      }
    }
    if (t.weekday == DateTime.sunday && t.hour >= summaryHour) {
      final key = 'week:${dayKey(today)}';
      if (!sent.containsKey(key) && await _mark(s, link, key)) {
        await reports.showPeriod(
          s,
          link,
          link.chatId,
          reports.period('week'),
          header: '📬 Haftalik xulosa\n',
        );
      }
    }
  }

  /// Records [key] as sent. False when it already was (another tick got
  /// there first).
  Future<bool> _mark(Session s, TelegramLink link, String key) async {
    try {
      await TelegramAlert.db.insertRow(
        s,
        TelegramAlert(
          userId: link.userId,
          key: key,
          sentAt: now().toUtc(),
          createdAt: now().toUtc(),
        ),
      );
      return true;
    } on DatabaseException {
      return false;
    }
  }

  // ---------------------------------------------------- repeating payments

  /// The [n]th due day of a plan starting on [start], as the app counts it.
  static DateTime occurrence(DateTime start, String frequency, int n) {
    int daysIn(int y, int m) => DateTime.utc(y, m + 1, 0).day;
    switch (frequency) {
      case 'weekly':
        return DateTime.utc(start.year, start.month, start.day + 7 * n);
      case 'yearly':
        final y = start.year + n;
        return DateTime.utc(
          y,
          start.month,
          min(start.day, daysIn(y, start.month)),
        );
      default:
        final first = DateTime.utc(start.year, start.month + n);
        return DateTime.utc(
          first.year,
          first.month,
          min(start.day, daysIn(first.year, first.month)),
        );
    }
  }

  /// True when [plan] falls due on [day].
  static bool dueOn(Map<String, dynamic> plan, DateTime day) {
    final start = localDay((plan['startDate'] as num).toInt());
    final freq = plan['frequency'] as String? ?? 'monthly';
    for (var n = 0; n < 1200; n++) {
      final d = occurrence(start, freq, n);
      if (d == day) return true;
      if (d.isAfter(day)) return false;
    }
    return false;
  }

  static String occurrenceId(String planId, DateTime day) =>
      '$planId@${dayKey(day)}';

  Future<void> _recurring(
    Session s,
    TelegramLink link,
    DateTime today,
    Map<String, TelegramAlert> sent,
    Future<Book> Function() bookOf,
  ) async {
    final plans = await SyncRecord.db.find(
      s,
      where: (r) =>
          r.familyId.equals(link.familyId) &
          r.kind.equals(kindRecurring) &
          r.deleted.equals(false) &
          r.createdBy.equals(link.userId.toString()),
    );
    for (final r in plans) {
      final plan = jsonDecode(r.data) as Map<String, dynamic>;
      if (!dueOn(plan, today)) continue;
      final occ = occurrenceId(r.recordId, today);
      final key = 'rec:$occ';
      if (sent.containsKey(key)) continue;
      if (await _handled(s, link.familyId, occ)) continue;
      if (!await _mark(s, link, key)) continue;
      final book = await bookOf();
      final row = await _pending(s, link, {
        't': 'rec',
        'plan': r.recordId,
        'day': dayKey(today),
      });
      await _sendWith(
        link.chatId,
        '🔁 Bugun toʻlov kuni\n\n${_planLine(book, plan)}',
        [
          [
            _btn('✅ Qoʻshish', row, 'add'),
            _btn('✏️ Summani oʻzgartirish', row, 'amt'),
          ],
          [_btn('⏭ Oʻtkazib yuborish', row, 'skip')],
        ],
      );
    }
  }

  /// The day's payment is already added or skipped (on a phone or here).
  Future<bool> _handled(Session s, int familyId, String occ) async =>
      await SyncRecord.db.findFirstRow(
        s,
        where: (r) =>
            r.familyId.equals(familyId) &
            r.kind.equals(kindEntry) &
            r.recordId.equals(occ),
      ) !=
      null;

  String _planName(Book book, Map<String, dynamic> plan) {
    final note = (plan['note'] as String? ?? '').trim();
    if (note.isNotEmpty) return note;
    final cat = plan['categoryId'] as String?;
    if (cat != null && book.category(cat) != null) {
      return book.categoryLabel(cat);
    }
    final from = book.account(plan['accountId'] as String?)?.name ?? '—';
    final to = book.account(plan['toAccountId'] as String?)?.name ?? '—';
    return '$from → $to';
  }

  String _planLine(Book book, Map<String, dynamic> plan, {int? amount}) {
    final money = book.money(
      amount ?? (plan['amount'] as num).toInt(),
      plan['currencyId'] as String,
    );
    final account = book.account(plan['accountId'] as String?)?.name;
    final kind = switch (plan['type']) {
      'income' => '💰 Kirim',
      'transfer' => '🔁 Oʻtkazma',
      _ => '💸 Xarajat',
    };
    return '$kind: ${_planName(book, plan)}\n$money'
        '${account == null ? '' : ' · $account'}';
  }

  Future<Map<String, dynamic>?> _plan(
    Session s,
    TelegramLink link,
    String id,
  ) async {
    final r = await SyncRecord.db.findFirstRow(
      s,
      where: (r) =>
          r.familyId.equals(link.familyId) &
          r.kind.equals(kindRecurring) &
          r.recordId.equals(id),
    );
    if (r == null || r.deleted) return null;
    return jsonDecode(r.data) as Map<String, dynamic>;
  }

  /// The entry for [plan]'s payment on [day], as the app makes it.
  Map<String, dynamic> _occurrenceEntry(
    TelegramLink link,
    String planId,
    Map<String, dynamic> plan,
    DateTime day, {
    int? amount,
  }) {
    final a = amount ?? (plan['amount'] as num).toInt();
    final toAmount = (plan['toAmount'] as num?)?.toInt();
    return {
      'id': occurrenceId(planId, day),
      'type': plan['type'],
      'amount': a,
      'currencyId': plan['currencyId'],
      'accountId': plan['accountId'],
      'categoryId': plan['categoryId'],
      'toAccountId': plan['toAccountId'],
      // A transfer in one currency moves the same amount on both sides.
      'toAmount': toAmount == null
          ? null
          : (toAmount == (plan['amount'] as num).toInt() ? a : toAmount),
      'debtId': null,
      'recurringId': planId,
      'date': dayMs(day),
      'note': plan['note'] ?? '',
      'createdBy': link.userId.toString(),
      'createdAt': now().toUtc().millisecondsSinceEpoch,
      'source': 'telegram',
    };
  }

  Future<void> _onRecurring(
    Session s,
    TelegramLink link,
    int chatId,
    int messageId,
    TelegramPending row,
    Map<String, dynamic> pd,
    String choice,
  ) async {
    final planId = pd['plan'] as String;
    final day = DateTime.parse('${pd['day']}T00:00:00Z');
    final book = await Book.load(s, link.userId);
    final plan = await _plan(s, link, planId);
    if (plan == null) {
      await _edit(chatId, messageId, 'Bu takroriy toʻlov oʻchirilgan.');
      return;
    }
    final occ = occurrenceId(planId, day);
    if (await _handled(s, link.familyId, occ)) {
      await _edit(
        chatId,
        messageId,
        '✔️ Bu kungi toʻlov allaqachon belgilangan.\n\n'
        '${_planLine(book, plan)}',
      );
      return;
    }
    switch (choice) {
      case 'add':
        final entry = _occurrenceEntry(link, planId, plan, day);
        if (!await entries.push(s, link, entry)) {
          await _edit(
            chatId,
            messageId,
            'Bu hisobga yozishga ruxsatingiz yoʻq.',
          );
          return;
        }
        await entries.showCard(
          s,
          link,
          chatId,
          book,
          entry,
          editMessage: messageId,
          header: '✅ Takroriy toʻlov qoʻshildi',
        );
      case 'skip':
        final entry = _occurrenceEntry(link, planId, plan, day);
        if (!await entries.push(s, link, entry, deleted: true)) {
          await _edit(
            chatId,
            messageId,
            'Bu hisobga yozishga ruxsatingiz yoʻq.',
          );
          return;
        }
        await _edit(
          chatId,
          messageId,
          '⏭ Oʻtkazib yuborildi\n\n${_planLine(book, plan)}',
        );
      case 'amt':
        await _clearWaiting(s, link.telegramUserId);
        await TelegramPending.db.insertRow(
          s,
          TelegramPending(
            telegramUserId: link.telegramUserId,
            kind: 'ramount',
            data: jsonEncode({...pd, 'msg': messageId}),
            createdAt: now().toUtc(),
          ),
        );
        final c = book.currencies[plan['currencyId']];
        await _send(
          chatId,
          'Bu safargi summani yozing${c == null ? '' : ' (${c.code})'}. '
          'Masalan: ${formatMinor((plan['amount'] as num).toInt(), c?.decimals ?? 0)}',
        );
    }
  }

  // -------------------------------------------------------------- debts

  Future<void> _debts(
    Session s,
    TelegramLink link,
    DateTime today,
    Map<String, TelegramAlert> sent,
    Future<Book> Function() bookOf,
  ) async {
    final tomorrow = today.add(const Duration(days: 1));
    final me = link.userId.toString();
    final open = await reports.openDebts(s, link, await bookOf());
    for (final (d, left) in open) {
      if (d['_createdBy'] != me) continue;
      final id = d['_id'] as String;
      final dueMs = (d['dueDate'] as num?)?.toInt();
      String? key;
      var header = '';
      if (dueMs != null) {
        final due = localDay(dueMs);
        if (due == today) {
          key = 'debt:$id:${dayKey(due)}:day';
          header = '🤝 Bugun qarz qaytariladigan kun';
        } else if (due == tomorrow) {
          key = 'debt:$id:${dayKey(due)}:before';
          header = '🤝 Ertaga qarz qaytariladigan kun';
        }
      }
      if (key != null && sent.containsKey(key)) key = null;
      // Put off with Keyinroq: due again today. One message covers both.
      final later = sent['later:debt:$id'];
      final laterDue =
          later != null &&
          later.sentAt == null &&
          later.dueDay != null &&
          later.dueDay!.compareTo(dayKey(today)) <= 0;
      if (key == null && !laterDue) continue;
      if (key != null && !await _mark(s, link, key)) continue;
      if (laterDue) {
        later.sentAt = now().toUtc();
        await TelegramAlert.db.updateRow(s, later);
        if (key == null) header = '🤝 Qarz eslatmasi';
      }
      final book = await bookOf();
      final row = await _pending(s, link, {'t': 'debt', 'd': id});
      await _sendWith(link.chatId, '$header\n\n${_debtLine(book, d, left)}', [
        [_btn('✅ Qaytarildi', row, 'paid'), _btn('⏰ Keyinroq', row, 'later')],
      ]);
    }
  }

  String _debtLine(Book book, Map<String, dynamic> d, int left) {
    final who = d['personName'] as String? ?? '';
    final money = book.money(left, d['currencyId'] as String);
    return d['direction'] == 'lent'
        ? '$who sizga qarzdor: $money'
        : 'Siz $who ga qarzdorsiz: $money';
  }

  Future<void> _onDebt(
    Session s,
    TelegramLink link,
    int chatId,
    int messageId,
    TelegramPending row,
    Map<String, dynamic> pd,
    String choice,
  ) async {
    final id = pd['d'] as String;
    final book = await Book.load(s, link.userId);
    final open = await reports.openDebts(s, link, book);
    final found = open.where((e) => e.$1['_id'] == id).firstOrNull;
    if (found == null) {
      await _edit(chatId, messageId, '✔️ Bu qarz yopilgan yoki oʻchirilgan.');
      return;
    }
    final (d, left) = found;
    final line = _debtLine(book, d, left);
    if (choice == 'later') {
      final day = dayKey(
        DateTime.utc(_local.year, _local.month, _local.day + 1),
      );
      final key = 'later:debt:$id';
      final old = await TelegramAlert.db.findFirstRow(
        s,
        where: (a) => a.userId.equals(link.userId) & a.key.equals(key),
      );
      if (old == null) {
        await TelegramAlert.db.insertRow(
          s,
          TelegramAlert(
            userId: link.userId,
            key: key,
            dueDay: day,
            createdAt: now().toUtc(),
          ),
        );
      } else {
        await TelegramAlert.db.updateRow(
          s,
          old.copyWith(dueDay: day, sentAt: null, createdAt: now().toUtc()),
        );
      }
      await _edit(
        chatId,
        messageId,
        '$line\n\n⏰ Ertaga soat $morningHour:00 da yana eslataman.',
      );
      return;
    }
    final currency = d['currencyId'] as String;
    final accounts = [
      for (final a in book.addable)
        if (a.currencyId == currency) a,
    ];
    if (choice == 'paid') {
      if (accounts.isEmpty) {
        await _edit(
          chatId,
          messageId,
          '$line\n\nBu valyutada yozish mumkin boʻlgan hisobingiz yoʻq. '
          'Qaytarishni ilovada yozing.',
        );
        return;
      }
      final pick = await _pending(s, link, {
        't': 'debt',
        'd': id,
        'opts': [for (final a in accounts.take(6)) a.id],
      });
      await _edit(
        chatId,
        messageId,
        '$line\n\nPul qaysi hisobga '
        '${d['direction'] == 'lent' ? 'tushdi' : 'dan chiqdi'}? '
        'Butun qoldiq qaytarilgan deb yoziladi.',
        [
          for (final (i, a) in accounts.take(6).indexed)
            [_btn(a.name, pick, 'a$i')],
          [_btn('↩️ Bekor qilish', pick, 'back')],
        ],
      );
      return;
    }
    if (choice == 'back') {
      final again = await _pending(s, link, {'t': 'debt', 'd': id});
      await _edit(chatId, messageId, line, [
        [
          _btn('✅ Qaytarildi', again, 'paid'),
          _btn('⏰ Keyinroq', again, 'later'),
        ],
      ]);
      return;
    }
    final m = RegExp(r'^a(\d)$').firstMatch(choice);
    final opts = (pd['opts'] as List?)?.cast<String>() ?? const [];
    if (m == null || int.parse(m[1]!) >= opts.length) return;
    final account = book.account(opts[int.parse(m[1]!)]);
    if (account == null) return;
    final entry = <String, dynamic>{
      'id': EntryFlow.newId(),
      'type': d['direction'] == 'lent' ? 'debtIn' : 'debtOut',
      'amount': left,
      'currencyId': currency,
      'accountId': account.id,
      'categoryId': null,
      'toAccountId': null,
      'toAmount': null,
      'debtId': id,
      'recurringId': null,
      'date': dayMs(DateTime.utc(_local.year, _local.month, _local.day)),
      'note': '',
      'createdBy': link.userId.toString(),
      'createdAt': now().toUtc().millisecondsSinceEpoch,
      'source': 'telegram',
    };
    if (!await entries.push(s, link, entry)) {
      await _edit(chatId, messageId, 'Bu hisobga yozishga ruxsatingiz yoʻq.');
      return;
    }
    await _edit(
      chatId,
      messageId,
      '✅ Qaytarildi deb yozildi\n\n$line\nHisob: ${account.name}',
    );
  }

  // ------------------------------------------------------------- budgets

  Future<void> _budgets(
    Session s,
    TelegramLink link,
    Map<String, TelegramAlert> sent,
    Future<Book> Function() bookOf,
  ) async {
    final book = await bookOf();
    final p = reports.period('month');
    for (final b in await reports.budgetRows(s, link.familyId, book, p)) {
      final share = b.share;
      if (share < 0.8) continue;
      final k80 = 'budget:${b.categoryId}:${p.month}:80';
      final k100 = 'budget:${b.categoryId}:${p.month}:100';
      String text;
      if (share >= 1) {
        if (sent.containsKey(k100)) continue;
        if (!await _mark(s, link, k100)) continue;
        // Reaching the limit says the 80% too.
        if (!sent.containsKey(k80)) await _mark(s, link, k80);
        text =
            '🔴 Byudjet oshdi: ${b.name}\n\n'
            '${book.money(b.spent, b.currencyId)} / '
            '${book.money(b.limit, b.currencyId)} · '
            '${b.spent > b.limit ? 'oshdi ${book.money(b.spent - b.limit, b.currencyId)}' : 'chegaraga yetdi'}';
      } else {
        if (sent.containsKey(k80)) continue;
        if (!await _mark(s, link, k80)) continue;
        text =
            '🟠 Byudjet ${(share * 100).floor()}% ga yetdi: ${b.name}\n\n'
            '${book.money(b.spent, b.currencyId)} / '
            '${book.money(b.limit, b.currencyId)} · '
            'qoldi ${book.money(b.limit - b.spent, b.currencyId)}';
      }
      final row = await _pending(s, link, {'t': 'budget'});
      await _sendWith(link.chatId, text, [
        [_btn('🎯 Koʻrish', row, 'see')],
      ]);
    }
  }

  // ------------------------------------------------------------ routing

  /// Handles a button under an alert (pending rows of kind alert).
  Future<void> onCallback(
    Session s,
    TelegramLink link,
    int chatId,
    int messageId,
    TelegramPending row,
    String choice,
  ) async {
    final pd = jsonDecode(row.data) as Map<String, dynamic>;
    switch (pd['t']) {
      case 'rec':
        await _onRecurring(s, link, chatId, messageId, row, pd, choice);
      case 'debt':
        await _onDebt(s, link, chatId, messageId, row, pd, choice);
      case 'budget':
        await api.call('editMessageReplyMarkup', {
          'chat_id': chatId,
          'message_id': messageId,
          'reply_markup': {'inline_keyboard': <Object>[]},
        });
        await reports.showBudget(s, link, chatId);
    }
  }

  /// Takes the amount typed after Summani oʻzgartirish. Returns false when
  /// nothing waits for it. A command or menu button stops the wait.
  Future<bool> onText(
    Session s,
    TelegramLink link,
    int chatId,
    String text, {
    required bool isMenuButton,
  }) async {
    final row = await TelegramPending.db.findFirstRow(
      s,
      where: (p) =>
          p.telegramUserId.equals(link.telegramUserId) &
          p.kind.equals('ramount'),
      orderByList: (p) => [p.id.desc()],
    );
    if (row == null) return false;
    if (text.startsWith('/') ||
        isMenuButton ||
        now().toUtc().difference(row.createdAt) > waitTime) {
      await _clearWaiting(s, link.telegramUserId);
      return false;
    }
    final q = parseQuickEntry(text);
    if (q == null || q.amount <= 0) {
      await _send(chatId, 'Summani raqam bilan yozing. Masalan: 450000');
      return true;
    }
    await _clearWaiting(s, link.telegramUserId);
    final pd = jsonDecode(row.data) as Map<String, dynamic>;
    final planId = pd['plan'] as String;
    final day = DateTime.parse('${pd['day']}T00:00:00Z');
    final book = await Book.load(s, link.userId);
    final plan = await _plan(s, link, planId);
    if (plan == null) {
      await _send(chatId, 'Bu takroriy toʻlov oʻchirilgan.');
      return true;
    }
    final msg = pd['msg'] as int?;
    if (await _handled(s, link.familyId, occurrenceId(planId, day))) {
      await _send(chatId, '✔️ Bu kungi toʻlov allaqachon belgilangan.');
      return true;
    }
    final decimals = book.decimalsOf(plan['currencyId'] as String);
    final amount = (q.amount * pow(10, decimals)).round();
    final entry = _occurrenceEntry(link, planId, plan, day, amount: amount);
    if (!await entries.push(s, link, entry)) {
      await _send(chatId, 'Bu hisobga yozishga ruxsatingiz yoʻq.');
      return true;
    }
    if (msg != null) {
      await _edit(
        chatId,
        msg,
        '✏️ Summa oʻzgartirilib qoʻshildi\n\n'
        '${_planLine(book, plan, amount: amount)}',
      );
    }
    await entries.showCard(
      s,
      link,
      chatId,
      book,
      entry,
      header: '✅ Takroriy toʻlov qoʻshildi',
    );
    return true;
  }

  Future<void> _clearWaiting(Session s, int tgUserId) =>
      TelegramPending.db.deleteWhere(
        s,
        where: (p) =>
            p.telegramUserId.equals(tgUserId) & p.kind.equals('ramount'),
      );

  // ------------------------------------------------------------- helpers

  Future<TelegramPending> _pending(
    Session s,
    TelegramLink link,
    Map<String, dynamic> data,
  ) => TelegramPending.db.insertRow(
    s,
    TelegramPending(
      telegramUserId: link.telegramUserId,
      kind: 'alert',
      data: jsonEncode(data),
      createdAt: now().toUtc(),
    ),
  );

  Map<String, String> _btn(String text, TelegramPending row, String choice) => {
    'text': text,
    'callback_data': 'p:${row.id}:$choice',
  };

  Future<void> _send(int chatId, String text) =>
      api.call('sendMessage', {'chat_id': chatId, 'text': text});

  Future<void> _sendWith(
    int chatId,
    String text,
    List<List<Map<String, String>>> rows,
  ) => api.call('sendMessage', {
    'chat_id': chatId,
    'text': text,
    'reply_markup': {'inline_keyboard': rows},
  });

  Future<void> _edit(
    int chatId,
    int messageId,
    String text, [
    List<List<Map<String, String>>> rows = const [],
  ]) => api.call('editMessageText', {
    'chat_id': chatId,
    'message_id': messageId,
    'text': text,
    'reply_markup': {'inline_keyboard': rows},
  });
}
