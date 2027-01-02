import 'dart:async';
import 'dart:collection';
import 'dart:math';

import 'package:serverpod/serverpod.dart';

import '../cheque/cheque_page.dart';
import '../generated/protocol.dart';
import 'telegram_alerts.dart';
import 'telegram_api.dart';
import 'telegram_cheque.dart';
import 'telegram_entries.dart';
import 'telegram_reports.dart';
import 'telegram_shopping.dart';

/// The Telegram bot: links a family member's Telegram account with a code
/// from the app, and answers them in a private chat. Stage 1 of the bot
/// plan: linking, the menu, help and unlinking.
class TelegramBot {
  TelegramBot(
    this.api, {
    DateTime Function()? clock,
    ChequePages? chequePages,
  }) : _clock = clock ?? DateTime.now {
    entries = EntryFlow(api, () => _clock());
    reports = ReportFlow(api, () => _clock());
    alerts = AlertFlow(api, () => _clock(), entries, reports);
    cheques = ChequeFlow(api, () => _clock(), entries, pages: chequePages);
    shopping = ShoppingFlow(api, () => _clock(), entries);
    entries.onTripSaved = shopping.tripSaved;
    alerts.foodReport = shopping.sendFoodReport;
  }

  /// The family's shopping list (shopping list stage 2).
  late final ShoppingFlow shopping;

  /// Store cheques sent as a QR photo or a link (stage 5).
  late final ChequeFlow cheques;

  /// Reminders and alerts (stage 4).
  late final AlertFlow alerts;

  /// Balances, reports, budgets and debts (stage 3).
  late final ReportFlow reports;

  /// Adding and changing entries (stage 2).
  late final EntryFlow entries;

  /// The bot the server runs, or null when it has no token.
  static TelegramBot? instance;

  final TelegramApi api;
  final DateTime Function() _clock;

  /// The bot's @username without the @, learned from Telegram at start.
  String? username;

  /// How long a link code works.
  static const codeLife = Duration(minutes: 10);

  /// Wrong codes allowed in [lockTime] before linking is locked for a chat.
  static const maxWrongCodes = 5;
  static const lockTime = Duration(hours: 1);

  /// Messages one person may send in a minute before the bot stops answering.
  static const maxPerMinute = 30;

  // Menu buttons. Each later stage gives one of them its work.
  static const btnAdd = '➕ Qoʻshish';
  static const btnBalance = '💰 Balans';
  static const btnToday = '📅 Bugun';
  static const btnMonth = '🗓 Shu oy';
  static const btnBudget = '🎯 Byudjet';
  static const btnDebts = '🤝 Qarzlar';
  static const btnReport = '📊 Hisobot';
  static const btnHelp = '❓ Yordam';

  static const menuKeyboard = {
    'keyboard': [
      [
        {'text': btnAdd},
        {'text': btnBalance},
      ],
      [
        {'text': btnToday},
        {'text': btnMonth},
      ],
      [
        {'text': btnBudget},
        {'text': btnDebts},
      ],
      [
        {'text': btnReport},
        {'text': ShoppingFlow.btnShopping},
      ],
      [
        {'text': btnHelp},
      ],
    ],
    'resize_keyboard': true,
    'is_persistent': true,
    'input_field_placeholder': 'Masalan: 50000 bozor',
  };

  static const _menuButtons = {
    btnBalance,
    btnToday,
    btnMonth,
    btnBudget,
    btnDebts,
    btnReport,
    ShoppingFlow.btnShopping,
  };

  /// Commands shown in Telegram's menu.
  static const commands = [
    {'command': 'start', 'description': 'Boshlash va menyu'},
    {'command': 'yangi', 'description': 'Yozuv qoʻshish, qadamma-qadam'},
    {'command': 'oxirgi', 'description': 'Oxirgi yozuvlarim'},
    {'command': 'hisob', 'description': 'Tez yozuvlar hisobini tanlash'},
    {'command': 'balans', 'description': 'Hisoblardagi pul'},
    {'command': 'bugun', 'description': 'Bugungi xarajat va kirim'},
    {'command': 'oy', 'description': 'Shu oy hisobi'},
    {'command': 'byudjet', 'description': 'Byudjet chegaralari'},
    {'command': 'qarzlar', 'description': 'Ochiq qarzlar'},
    {'command': 'hisobot', 'description': 'Diagrammalar'},
    {'command': 'bozorlik', 'description': 'Bozorlik roʻyxati'},
    {'command': 'yordam', 'description': 'Bot nimalar qila oladi'},
    {'command': 'chiqish', 'description': 'Telegramni ilovadan uzish'},
  ];

  final _recentUpdates = Queue<int>();
  final _recentUpdateSet = <int>{};
  final _messageTimes = <int, Queue<DateTime>>{};
  final _wrongCodes = <int, Queue<DateTime>>{};

  /// Handles one update from Telegram. Never throws: a failure is logged,
  /// and Telegram is still told the update arrived, so it does not resend it
  /// again and again.
  Future<void> handleUpdate(
    Session session,
    Map<String, dynamic> update,
  ) async {
    try {
      final id = update['update_id'];
      if (id is int && !_firstTime(id)) return;
      final member = update['my_chat_member'];
      if (member is Map<String, dynamic>) {
        await _leaveIfGroup(member['chat']);
        return;
      }
      final callback = update['callback_query'];
      if (callback is Map<String, dynamic>) {
        await _onCallback(session, callback);
        return;
      }
      final message = update['message'];
      if (message is Map<String, dynamic>) {
        await _onMessage(session, message);
      }
    } catch (e, st) {
      session.log(
        'Telegram update failed: ${e.runtimeType}',
        level: LogLevel.error,
        stackTrace: st,
      );
    }
  }

  bool _firstTime(int updateId) {
    if (!_recentUpdateSet.add(updateId)) return false;
    _recentUpdates.add(updateId);
    while (_recentUpdates.length > 1000) {
      _recentUpdateSet.remove(_recentUpdates.removeFirst());
    }
    return true;
  }

  Future<void> _leaveIfGroup(Object? chat) async {
    if (chat is Map && chat['type'] != 'private' && chat['id'] is int) {
      await api.call('leaveChat', {'chat_id': chat['id']});
    }
  }

  Future<void> _onMessage(Session session, Map<String, dynamic> message) async {
    final chat = message['chat'];
    final from = message['from'];
    if (chat is! Map || from is! Map) return;
    if (chat['type'] != 'private') {
      await _leaveIfGroup(chat);
      return;
    }
    final chatId = chat['id'];
    final tgUserId = from['id'];
    if (chatId is! int || tgUserId is! int || from['is_bot'] == true) return;
    if (!_withinRate(tgUserId)) return;

    final text = (message['text'] as String? ?? '').trim();
    final link = await _linkOf(session, tgUserId);

    if (text.startsWith('/start')) {
      final code = text.substring(6).trim();
      if (code.isNotEmpty) {
        await _tryCode(session, chatId, from, code, link);
      } else if (link != null) {
        await _send(chatId, await _welcomeBack(session, link), menu: true);
      } else {
        await _send(chatId, _introText);
      }
      return;
    }
    if (link == null) {
      // A bare 6-digit message is taken as a code.
      if (RegExp(r'^\d{6}$').hasMatch(text.replaceAll(' ', ''))) {
        await _tryCode(session, chatId, from, text.replaceAll(' ', ''), null);
      } else {
        await _send(chatId, _introText);
      }
      return;
    }
    if (text == '/chiqish' || text.startsWith('/chiqish@')) {
      await TelegramLink.db.deleteRow(session, link);
      await _send(
        chatId,
        'Telegram ilovadan uzildi. Qayta ulash uchun ilovada '
        'Menyu › Telegram › Ulash ni bosing.',
        removeKeyboard: true,
      );
      return;
    }
    if (text == '/yordam' || text == btnHelp || text.startsWith('/yordam@')) {
      await _send(chatId, _helpText, menu: true);
      return;
    }
    final isMenuButton =
        _menuButtons.contains(text) || text == btnHelp || text == btnAdd;
    if (await shopping.onText(
      session,
      link,
      chatId,
      text,
      isMenuButton: isMenuButton,
    )) {
      return;
    }
    if (await cheques.onMessage(
      session,
      link,
      chatId,
      message,
      trip: await shopping.tripDraft(session, link),
    )) {
      return;
    }
    if (await alerts.onText(
      session,
      link,
      chatId,
      text,
      isMenuButton: isMenuButton,
    )) {
      return;
    }
    if (await entries.onText(
      session,
      link,
      chatId,
      text,
      isMenuButton: isMenuButton,
    )) {
      return;
    }
    if (await reports.onText(session, link, chatId, text)) return;
    await _send(
      chatId,
      'Tushunmadim. Yozuv uchun summa va soʻz yozing, masalan: '
      '50000 bozor. Batafsil: /yordam',
      menu: true,
    );
  }

  Future<void> _onCallback(Session session, Map<String, dynamic> cb) async {
    final from = cb['from'];
    final tgUserId = from is Map ? from['id'] : null;
    if (tgUserId is! int || !_withinRate(tgUserId)) {
      await api.call('answerCallbackQuery', {'callback_query_id': cb['id']});
      return;
    }
    final link = await _linkOf(session, tgUserId);
    if (link == null) {
      await api.call('answerCallbackQuery', {
        'callback_query_id': cb['id'],
        'text': 'Avval Telegramni ilovadan ulang.',
      });
      return;
    }
    final m = RegExp(r'^p:(\d+):([a-z0-9]+)$').firstMatch(
      cb['data'] as String? ?? '',
    );
    final message = cb['message'];
    final chat = message is Map ? message['chat'] : null;
    final chatId = chat is Map ? chat['id'] : null;
    final messageId = message is Map ? message['message_id'] : null;
    if (m != null && chatId is int && messageId is int) {
      final row = await TelegramPending.db.findById(session, int.parse(m[1]!));
      if (row != null &&
          row.kind == 'cheque' &&
          row.telegramUserId == link.telegramUserId) {
        await api.call('answerCallbackQuery', {'callback_query_id': cb['id']});
        await cheques.onCallback(session, link, chatId, messageId, row, m[2]!);
        return;
      }
      if (row != null &&
          row.kind == 'alert' &&
          row.telegramUserId == link.telegramUserId) {
        await api.call('answerCallbackQuery', {'callback_query_id': cb['id']});
        await alerts.onCallback(session, link, chatId, messageId, row, m[2]!);
        return;
      }
      if (row != null &&
          row.kind == ShoppingFlow.listKind &&
          row.telegramUserId == link.telegramUserId) {
        await api.call('answerCallbackQuery', {'callback_query_id': cb['id']});
        await shopping.onCallback(session, link, chatId, messageId, row, m[2]!);
        return;
      }
      if (row != null &&
          row.kind == 'report' &&
          row.telegramUserId == link.telegramUserId) {
        await api.call('answerCallbackQuery', {'callback_query_id': cb['id']});
        await reports.onCallback(session, link, chatId, messageId, row, m[2]!);
        return;
      }
    }
    await entries.onCallback(session, link, cb);
  }

  /// The person's link, or null. A link whose person has left the family
  /// is removed here, so the bot stops answering for them.
  Future<TelegramLink?> _linkOf(Session session, int tgUserId) async {
    final link = await TelegramLink.db.findFirstRow(
      session,
      where: (l) => l.telegramUserId.equals(tgUserId),
    );
    if (link == null) return null;
    final member = await FamilyMember.db.findFirstRow(
      session,
      where: (m) => m.userId.equals(link.userId),
    );
    if (member == null || member.familyId != link.familyId) {
      await TelegramLink.db.deleteRow(session, link);
      await _send(
        link.chatId,
        'Siz endi bu oilada emassiz, shuning uchun Telegram uzildi.',
        removeKeyboard: true,
      );
      return null;
    }
    return link;
  }

  Future<void> _tryCode(
    Session session,
    int chatId,
    Map from,
    String rawCode,
    TelegramLink? current,
  ) async {
    final tgUserId = from['id'] as int;
    if (_locked(tgUserId)) {
      await _send(
        chatId,
        'Juda koʻp notoʻgʻri kod yozildi. Bir soatdan keyin qayta urinib '
        'koʻring.',
      );
      return;
    }
    final code = rawCode.replaceAll(RegExp(r'\D'), '');
    final now = _clock().toUtc();
    final row = code.length != 6
        ? null
        : await TelegramLinkCode.db.findFirstRow(
            session,
            where: (c) => c.code.equals(code),
          );
    if (row == null || row.expiresAt.isBefore(now)) {
      if (row != null) await TelegramLinkCode.db.deleteRow(session, row);
      _noteWrongCode(tgUserId);
      await _send(
        chatId,
        'Kod notoʻgʻri yoki muddati oʻtgan. Ilovada Menyu › Telegram › Ulash '
        'ni bosib, yangi kod oling.',
      );
      return;
    }
    final member = await FamilyMember.db.findFirstRow(
      session,
      where: (m) => m.userId.equals(row.userId),
    );
    if (member == null) {
      await TelegramLinkCode.db.deleteRow(session, row);
      await _send(chatId, 'Bu kod egasi hozir hech qaysi oilada emas.');
      return;
    }
    if (current != null && current.userId != row.userId) {
      await _send(
        chatId,
        'Bu Telegram hisob oilaning boshqa aʼzosiga ulangan. Avval /chiqish '
        'bilan uzing, keyin kodni qayta yuboring.',
      );
      return;
    }
    final family = await Family.db.findById(session, member.familyId);
    final name = _telegramName(from);
    await session.db.transaction((tx) async {
      await TelegramLinkCode.db.deleteRow(session, row, transaction: tx);
      final old = await TelegramLink.db.findFirstRow(
        session,
        where: (l) => l.userId.equals(row.userId),
        transaction: tx,
      );
      if (old != null && old.telegramUserId != tgUserId) {
        // The person moves to a new Telegram account: the old one stops.
        await TelegramLink.db.deleteRow(session, old, transaction: tx);
        unawaited(
          _send(
            old.chatId,
            'Oila moliyasi boshqa Telegram hisobga koʻchirildi.',
            removeKeyboard: true,
          ),
        );
      }
      final keep = old != null && old.telegramUserId == tgUserId ? old : null;
      final link = TelegramLink(
        id: keep?.id,
        telegramUserId: tgUserId,
        chatId: chatId,
        userId: row.userId,
        familyId: member.familyId,
        telegramName: name,
        defaultAccountId: keep?.defaultAccountId,
        linkedAt: now,
      );
      if (keep == null) {
        await TelegramLink.db.insertRow(session, link, transaction: tx);
      } else {
        await TelegramLink.db.updateRow(session, link, transaction: tx);
      }
    });
    await _send(
      chatId,
      '✅ Ulandi! Siz «${family?.name ?? 'Oila'}» oilasida '
      '${member.displayName} sifatida tanildingiz.\n\n'
      'Bot ilovadagi ruxsatlaringiz bilan ishlaydi. Yozuv qoʻshish uchun '
      'summa va soʻz yozing, masalan: 50000 bozor. Batafsil: /yordam',
      menu: true,
    );
  }

  Future<String> _welcomeBack(Session session, TelegramLink link) async {
    final member = await FamilyMember.db.findFirstRow(
      session,
      where: (m) => m.userId.equals(link.userId),
    );
    return 'Assalomu alaykum, ${member?.displayName ?? ''}! Bot ulangan. '
        'Pastdagi menyudan foydalaning.';
  }

  static const _introText =
      'Assalomu alaykum! Bu «Oila moliyasi» ilovasining boti.\n\n'
      'Ulash uchun ilovada Menyu › Telegram › Ulash ni bosing. Keyin '
      '«Telegramda ochish» tugmasini bosing yoki chiqqan 6 xonali kodni '
      'shu yerga yozing.';

  static const _helpText =
      'Yozuv qoʻshish: summa va bir-ikki soʻz yozing, darhol saqlanadi.\n'
      '• 50000 bozor\n'
      '• 25k taksi kecha\n'
      '• +3 mln maosh (kirim)\n'
      '• \$20 kiyim (dollar hisobidan)\n'
      '• naqd > karta 500000 (oʻtkazma)\n\n'
      'Chek: chekdagi QR kodni rasmga olib yuboring (yoki havolasini), '
      'summa va doʻkon oʻzi yoziladi.\n\n'
      'Savol bering: «bugun», «kecha», «shu hafta», «shu oy taksi», '
      '«bozor dekabr», «balans».\n\n'
      'Bozorlik roʻyxati: 🛒 Bozorlik ni bosing, keyin nima olish kerakligini '
      'yozing (sut 2 l, non 3). Tugatganda Tayyor ni bosing. Bozorga '
      'borganda Bozordaman ni bosing: roʻyxatga qoʻshilgan narsalar haqida '
      'xabar keladi.\n\n'
      'Pastdagi menyu: balans, bugungi va oylik hisob, byudjet, qarzlar va '
      'diagrammalar.\n\n'
      '/yangi — qadamma-qadam qoʻshish\n'
      '/oxirgi — oxirgi yozuvlaringiz\n'
      '/hisob — tez yozuvlar qaysi hisobga yozilishi\n'
      '/chiqish — Telegramni ilovadan uzish';

  String _telegramName(Map from) {
    final user = from['username'];
    if (user is String && user.isNotEmpty) return '@$user';
    final first = (from['first_name'] as String? ?? '').trim();
    final last = (from['last_name'] as String? ?? '').trim();
    final full = '$first $last'.trim();
    return full.isEmpty ? 'Telegram' : full;
  }

  bool _withinRate(int tgUserId) {
    final now = _clock();
    final q = _messageTimes.putIfAbsent(tgUserId, Queue.new);
    while (q.isNotEmpty &&
        now.difference(q.first) > const Duration(minutes: 1)) {
      q.removeFirst();
    }
    if (q.length >= maxPerMinute) return false;
    q.add(now);
    return true;
  }

  void _noteWrongCode(int tgUserId) {
    _wrongCodes.putIfAbsent(tgUserId, Queue.new).add(_clock());
  }

  bool _locked(int tgUserId) {
    final q = _wrongCodes[tgUserId];
    if (q == null) return false;
    final now = _clock();
    while (q.isNotEmpty && now.difference(q.first) > lockTime) {
      q.removeFirst();
    }
    return q.length >= maxWrongCodes;
  }

  Future<void> _send(
    int chatId,
    String text, {
    bool menu = false,
    bool removeKeyboard = false,
  }) async {
    await api.call('sendMessage', {
      'chat_id': chatId,
      'text': text,
      if (menu) 'reply_markup': menuKeyboard,
      if (removeKeyboard) 'reply_markup': {'remove_keyboard': true},
    });
  }

  // --- Link codes, made for the app -------------------------------------

  static final _random = Random.secure();

  /// Makes a new one-use code for [userId], replacing any earlier one.
  Future<TelegramLinkCode> newCode(Session session, UuidValue userId) async {
    final now = _clock().toUtc();
    await TelegramLinkCode.db.deleteWhere(
      session,
      where: (c) => c.userId.equals(userId) | (c.expiresAt < now),
    );
    for (var i = 0; i < 20; i++) {
      final code = (_random.nextInt(900000) + 100000).toString();
      final taken = await TelegramLinkCode.db.findFirstRow(
        session,
        where: (c) => c.code.equals(code),
      );
      if (taken != null) continue;
      return TelegramLinkCode.db.insertRow(
        session,
        TelegramLinkCode(
          code: code,
          userId: userId,
          expiresAt: now.add(codeLife),
        ),
      );
    }
    throw StateError('no free code');
  }

  /// Tells the person's Telegram chat that the app unlinked it.
  Future<void> sayUnlinked(int chatId) => _send(
    chatId,
    'Telegram ilovadan uzildi. Qayta ulash uchun ilovada Menyu › Telegram › '
    'Ulash ni bosing.',
    removeKeyboard: true,
  );
}
