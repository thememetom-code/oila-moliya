import 'dart:convert';
import 'dart:math';

import 'package:serverpod/serverpod.dart';

import '../family/permissions.dart';
import '../cheque/cheque_endpoint.dart';
import '../generated/protocol.dart';
import '../sync/sync_endpoint.dart';
import 'quick_entry.dart';
import 'telegram_api.dart';
import 'telegram_book.dart';

/// Uzbekistan's clock: UTC+5 all year.
const _tashkent = Duration(hours: 5);

/// Stage 2 of the bot: adding entries. A quick line like "50000 bozor" is
/// saved at once, with buttons to change it or take it back; the Qoʻshish
/// button walks through it step by step. Every entry is saved through the
/// same checks as the phones' own, as the linked member.
class EntryFlow {
  EntryFlow(this.api, this.now);

  final TelegramApi api;
  final DateTime Function() now;

  static const btnAdd = '➕ Qoʻshish';

  /// How long the bot waits for typed text (an amount or a note).
  static const waitTime = Duration(minutes: 30);

  /// Called after an entry made from a finished shopping trip is saved, with
  /// the ids of the list items it was for and the entry's id (set by the
  /// shopping list).
  Future<void> Function(
    Session s,
    TelegramLink link,
    int chatId,
    List<String> itemIds,
    String entryId,
    Map<String, dynamic> draft,
  )?
  onTripSaved;

  // ------------------------------------------------------------- messages

  /// Handles text from a linked member. Returns false when the text is not
  /// about entries, so the bot answers it another way.
  Future<bool> onText(
    Session s,
    TelegramLink link,
    int chatId,
    String text, {
    required bool isMenuButton,
  }) async {
    if (!text.startsWith('/') && !isMenuButton) {
      final waiting = await _waiting(s, link.telegramUserId);
      if (waiting != null) {
        await _onWaitedText(s, link, chatId, waiting, text);
        return true;
      }
    }
    if (text == btnAdd || text == '/yangi') {
      await _clearWaiting(s, link.telegramUserId);
      final book = await Book.load(s, link.userId);
      if (!await _mayAdd(book, chatId)) return true;
      await _ask(
        s,
        link,
        chatId,
        'Nima yozamiz?',
        'gtype',
        [
          ('expense', '💸 Xarajat'),
          ('income', '💰 Kirim'),
          ('transfer', '🔁 Oʻtkazma'),
        ],
        draft: {},
      );
      return true;
    }
    if (text == '/oxirgi') {
      await _lastEntries(s, link, chatId);
      return true;
    }
    if (text == '/hisob') {
      final book = await Book.load(s, link.userId);
      if (!await _mayAdd(book, chatId)) return true;
      final current = book.account(link.defaultAccountId);
      await _ask(
        s,
        link,
        chatId,
        current == null
            ? 'Tez yozuvlar qaysi hisobga yozilsin?'
            : 'Hozir tez yozuvlar «${current.name}» hisobiga yoziladi. '
                  'Boshqasini tanlang:',
        'default',
        [for (final a in book.addable) (a.id, _accountLabel(book, a))],
      );
      return true;
    }
    final q = isMenuButton ? null : parseQuickEntry(text);
    if (q == null) return false;
    await _clearWaiting(s, link.telegramUserId);
    final book = await Book.load(s, link.userId);
    if (!await _mayAdd(book, chatId)) return true;
    await _fromQuick(s, link, chatId, book, q);
    return true;
  }

  Future<bool> _mayAdd(Book book, int chatId) async {
    if (!book.canAdd || book.addable.isEmpty) {
      await _send(
        chatId,
        'Sizda yozuv qoʻshish ruxsati yoʻq. Oila egasi yoki admin ilovada '
        'ruxsat berishi mumkin.',
      );
      return false;
    }
    return true;
  }

  Future<void> _fromQuick(
    Session s,
    TelegramLink link,
    int chatId,
    Book book,
    QuickEntry q,
  ) async {
    final draft = <String, dynamic>{
      'type': q.type,
      'amount': q.amount,
      'daysAgo': q.daysAgo,
      'cur': ?q.currencyHint,
    };
    var words = [...q.words];
    if (q.type == 'transfer') {
      final from = book.matchAccount(q.fromWords, book.addable);
      final to = book.matchAccount(q.toWords, book.addable);
      if (from != null) draft['accountId'] = from.$1.id;
      if (to != null && to.$1.id != from?.$1.id) {
        draft['toAccountId'] = to.$1.id;
      }
    } else {
      final acc = book.matchAccount(words, book.addable);
      if (acc != null) {
        draft['accountId'] = acc.$1.id;
        words = [
          for (final w in words)
            if (!acc.$2.contains(w)) w,
        ];
      }
      final learned = await _learned(s, book);
      final cat = book.matchCategory(q.type, words, learned);
      if (cat != null) {
        draft['categoryId'] = cat.$1.id;
      } else {
        final w = words.where((w) => w.length >= 3).firstOrNull;
        if (w != null) draft['word'] = w;
      }
      // The words that did not choose anything become the note.
      final used = {?cat?.$2};
      final note = [
        for (final w in words)
          if (!used.contains(w)) w,
      ].join(' ');
      if (note.isNotEmpty && cat == null && words.length == 1) {
        // A single unknown word is the category's name, not a note.
      } else if (note.isNotEmpty) {
        draft['note'] = note;
      }
    }
    await _continue(s, link, chatId, book, draft);
  }

  /// Fills what the draft still lacks, one question at a time, and saves it
  /// when nothing is missing.
  Future<void> _continue(
    Session s,
    TelegramLink link,
    int chatId,
    Book book,
    Map<String, dynamic> draft, {
    int? editMessage,
  }) async {
    final type = draft['type'] as String;
    if (draft['accountId'] == null) {
      final hint = draft['cur'] as String?;
      var choices = book.addable;
      if (hint != null) {
        choices = [
          for (final a in choices)
            if (book.currencies[a.currencyId]?.code == hint) a,
        ];
        if (choices.isEmpty) {
          await _send(
            chatId,
            'Sizda $hint hisobi yoʻq. Yozuvni soʻmda yozing yoki ilovada '
            '$hint hisob oching.',
          );
          return;
        }
      }
      final preferred = book.account(link.defaultAccountId);
      if (preferred != null && choices.any((a) => a.id == preferred.id)) {
        draft['accountId'] = preferred.id;
      } else if (choices.length == 1) {
        draft['accountId'] = choices.single.id;
        if (link.defaultAccountId == null && hint == null) {
          await _setDefault(s, link, choices.single.id);
        }
      } else {
        final remember = link.defaultAccountId == null && hint == null;
        await _ask(
          s,
          link,
          chatId,
          type == 'transfer'
              ? 'Qaysi hisobdan oʻtkazamiz?'
              : remember
              ? 'Qaysi hisobga yozamiz? Tanlovingiz eslab qolinadi, keyin '
                    '/hisob bilan oʻzgartirish mumkin.'
              : 'Qaysi hisobga yozamiz?',
          'account',
          [for (final a in choices) (a.id, _accountLabel(book, a))],
          draft: {...draft, 'remember': remember},
          editMessage: editMessage,
        );
        return;
      }
    }
    if (type == 'transfer' && draft['toAccountId'] == null) {
      final from = book.account(draft['accountId'] as String)!;
      final choices = [
        for (final a in book.addable)
          if (a.id != from.id && a.currencyId == from.currencyId) a,
      ];
      if (choices.isEmpty) {
        await _send(
          chatId,
          'Oʻtkazma uchun shu valyutadagi ikkinchi hisob kerak. Har xil '
          'valyutadagi oʻtkazmani ilovada yozing.',
        );
        return;
      }
      await _ask(
        s,
        link,
        chatId,
        '«${from.name}» dan qaysi hisobga?',
        'to',
        [for (final a in choices) (a.id, _accountLabel(book, a))],
        draft: draft,
        editMessage: editMessage,
      );
      return;
    }
    if (type != 'transfer' && draft['categoryId'] == null) {
      final mains = book.mainCategories(type);
      if (mains.isEmpty) {
        draft['categoryId'] = '';
      } else {
        final word = draft['word'] as String?;
        await _ask(
          s,
          link,
          chatId,
          word == null
              ? 'Qaysi toifa?'
              : '«$word» qaysi toifa? Keyingi safar oʻzim tanlayman.',
          'category',
          [for (final c in mains) (c.id, c.name)],
          draft: draft,
          editMessage: editMessage,
        );
        return;
      }
    }
    if (draft['amount'] == null) {
      await _clearWaiting(s, link.telegramUserId);
      await _newPending(s, link.telegramUserId, 'amount', {'draft': draft});
      await _send(chatId, 'Summani yozing. Masalan: 50000 yoki 50000 non');
      return;
    }
    await _save(s, link, chatId, book, draft, editMessage: editMessage);
  }

  Future<void> _save(
    Session s,
    TelegramLink link,
    int chatId,
    Book book,
    Map<String, dynamic> draft, {
    int? editMessage,
  }) async {
    final account = book.account(draft['accountId'] as String)!;
    final decimals = book.decimalsOf(account.currencyId);
    final amount = ((draft['amount'] as num) * pow(10, decimals)).round();
    if (amount <= 0) {
      await _send(chatId, 'Summa juda kichik.');
      return;
    }
    final t = now().toUtc();
    final date = _day(draft['daysAgo'] as int? ?? 0);
    final type = draft['type'] as String;
    final categoryId = draft['categoryId'] as String?;
    final data = <String, dynamic>{
      'id': newId(),
      'type': type,
      'amount': amount,
      'currencyId': account.currencyId,
      'accountId': account.id,
      'categoryId': type == 'transfer' || (categoryId?.isEmpty ?? true)
          ? null
          : categoryId,
      'toAccountId': type == 'transfer' ? draft['toAccountId'] : null,
      'toAmount': type == 'transfer' ? amount : null,
      'debtId': null,
      'recurringId': null,
      'date': date.millisecondsSinceEpoch,
      'note': (draft['note'] as String? ?? '').trim(),
      'createdBy': link.userId.toString(),
      'createdAt': t.millisecondsSinceEpoch,
      'source': 'telegram',
    };
    if (!await _push(s, link, data)) {
      await _send(chatId, 'Bu hisobga yozishga ruxsatingiz yoʻq.');
      return;
    }
    final cheque = draft['cheque'] as String?;
    if (cheque != null) {
      await markChequeSeen(s, link.familyId, cheque, link.userId);
    }
    final word = draft['word'] as String?;
    if (word != null && data['categoryId'] != null) {
      await _learn(s, book, word, data['categoryId'] as String);
    }
    await _showCard(s, link, chatId, book, data, editMessage: editMessage);
    final trip = draft['shopIds'];
    if (trip is List && trip.isNotEmpty) {
      await onTripSaved?.call(
        s,
        link,
        chatId,
        [for (final i in trip) '$i'],
        data['id'] as String,
        draft,
      );
    }
  }

  /// Shows an entry with its buttons: change category, account, date, note,
  /// or take it back.
  Future<void> _showCard(
    Session s,
    TelegramLink link,
    int chatId,
    Book book,
    Map<String, dynamic> data, {
    int? editMessage,
    String header = '✅ Saqlandi',
  }) async {
    final row = await _newPending(s, link.telegramUserId, 'entry', {
      'e': data['id'],
    });
    String cb(String action) => 'p:${row.id}:$action';
    final transfer = data['type'] == 'transfer';
    final keyboard = {
      'inline_keyboard': [
        [
          if (!transfer) {'text': '📂 Toifa', 'callback_data': cb('c')},
          {'text': '👛 Hisob', 'callback_data': cb('a')},
        ],
        [
          {'text': '📅 Sana', 'callback_data': cb('d')},
          {'text': '📝 Izoh', 'callback_data': cb('n')},
        ],
        [
          {'text': '↩️ Bekor qilish', 'callback_data': cb('u')},
        ],
      ],
    };
    final text = '$header\n\n${entryText(book, data)}';
    if (editMessage != null &&
        await _edit(chatId, editMessage, text, keyboard)) {
      return;
    }
    await _send(chatId, text, markup: keyboard);
  }

  /// The lines of an entry, as the card shows them.
  String entryText(Book book, Map<String, dynamic> d) {
    final money = book.money(d['amount'] as int, d['currencyId'] as String);
    final account = book.account(d['accountId'] as String?)?.name ?? 'Hisob';
    final lines = <String>[];
    switch (d['type']) {
      case 'income':
        lines.add('💰 Kirim: $money');
        lines.add('📂 ${book.categoryLabel(d['categoryId'] as String?)}');
        lines.add('👛 $account');
      case 'transfer':
        final to = book.account(d['toAccountId'] as String?)?.name ?? 'Hisob';
        lines.add('🔁 Oʻtkazma: $money');
        lines.add('👛 $account → $to');
      default:
        lines.add('💸 Xarajat: $money');
        lines.add('📂 ${book.categoryLabel(d['categoryId'] as String?)}');
        lines.add('👛 $account');
    }
    lines.add('📅 ${_dateText(d['date'] as int)}');
    final note = (d['note'] as String? ?? '').trim();
    if (note.isNotEmpty) lines.add('📝 $note');
    return lines.join('\n');
  }

  /// Midnight in Tashkent, [daysAgo] days before today: entries keep the
  /// day the money moved, as the app saves them.
  DateTime _day(int daysAgo) {
    final today = now().toUtc().add(_tashkent);
    return DateTime.utc(
      today.year,
      today.month,
      today.day,
    ).subtract(Duration(days: daysAgo)).subtract(_tashkent);
  }

  String _dateText(int ms) {
    final local = DateTime.fromMillisecondsSinceEpoch(
      ms,
      isUtc: true,
    ).add(_tashkent);
    final today = now().toUtc().add(_tashkent);
    final days = DateTime.utc(
      today.year,
      today.month,
      today.day,
    ).difference(DateTime.utc(local.year, local.month, local.day)).inDays;
    if (days == 0) return 'Bugun';
    if (days == 1) return 'Kecha';
    return '${local.day.toString().padLeft(2, '0')}.'
        '${local.month.toString().padLeft(2, '0')}.${local.year}';
  }

  String _accountLabel(Book book, BotAccount a) {
    final c = book.currencies[a.currencyId];
    return c == null || c.code == 'UZS' ? a.name : '${a.name} (${c.code})';
  }

  // ------------------------------------------------------------ buttons

  /// Handles a press of a button under one of the bot's messages.
  Future<void> onCallback(
    Session s,
    TelegramLink link,
    Map<String, dynamic> cb,
  ) async {
    final id = cb['id'];
    final data = cb['data'];
    final message = cb['message'];
    final chatId = message is Map && message['chat'] is Map
        ? (message['chat'] as Map)['id']
        : null;
    final messageId = message is Map ? message['message_id'] : null;
    final m = data is String
        ? RegExp(r'^p:(\d+):([a-z0-9]+)$').firstMatch(data)
        : null;
    if (m == null || chatId is! int || messageId is! int) {
      await _answer(id);
      return;
    }
    final row = await TelegramPending.db.findById(s, int.parse(m[1]!));
    if (row == null || row.telegramUserId != link.telegramUserId) {
      await _answer(id, 'Bu tugma eskirgan.');
      return;
    }
    final choice = m[2]!;
    final pd = jsonDecode(row.data) as Map<String, dynamic>;
    final book = await Book.load(s, link.userId);
    if (row.kind == 'entry') {
      await _answer(id);
      await _cardAction(
        s,
        link,
        chatId,
        messageId,
        book,
        pd['e'] as String,
        choice,
      );
      return;
    }
    if (row.kind != 'pick') {
      await _answer(id);
      return;
    }
    await _answer(id);
    final step = pd['step'] as String;
    final entryId = pd['e'] as String?;
    if (choice == 'x') {
      // Back, or cancel a draft.
      if (entryId != null) {
        final entry = await _entry(s, link, entryId);
        if (entry != null) {
          await _showCard(s, link, chatId, book, entry, editMessage: messageId);
        }
      } else {
        await _edit(chatId, messageId, 'Bekor qilindi.', null);
      }
      return;
    }
    final opts = (pd['opts'] as List).cast<String>();
    final i = int.tryParse(choice);
    if (i == null || i < 0 || i >= opts.length) return;
    final picked = opts[i];
    final draft = Map<String, dynamic>.from(pd['draft'] as Map? ?? {});
    switch (step) {
      case 'gtype':
        await _continue(
          s,
          link,
          chatId,
          book,
          {'type': picked, 'daysAgo': 0},
          editMessage: messageId,
        );
      case 'account':
        draft['accountId'] = picked;
        if (draft['remember'] == true) await _setDefault(s, link, picked);
        await _continue(s, link, chatId, book, draft, editMessage: messageId);
      case 'to':
        draft['toAccountId'] = picked;
        await _continue(s, link, chatId, book, draft, editMessage: messageId);
      case 'category' || 'recat':
        final subs = book.subcategories(picked);
        if (subs.isNotEmpty) {
          await _ask(
            s,
            link,
            chatId,
            '${book.category(picked)?.name ?? ''}: qaysi biri?',
            step == 'category' ? 'sub' : 'resub',
            [(picked, 'Umumiy'), for (final c in subs) (c.id, c.name)],
            draft: draft,
            entryId: entryId,
            editMessage: messageId,
          );
          return;
        }
        continue chosen;
      chosen:
      case 'sub' || 'resub':
        if (step == 'category' || step == 'sub') {
          draft['categoryId'] = picked;
          await _continue(s, link, chatId, book, draft, editMessage: messageId);
        } else {
          await _change(s, link, chatId, messageId, book, entryId!, (e) {
            e['categoryId'] = picked;
          });
          final word = pd['word'] as String?;
          if (word != null) await _learn(s, book, word, picked);
        }
      case 'reacc':
        await _change(s, link, chatId, messageId, book, entryId!, (e) {
          e['accountId'] = picked;
        });
      case 'date':
        final days = int.parse(picked);
        await _change(s, link, chatId, messageId, book, entryId!, (e) {
          e['date'] = _day(days).millisecondsSinceEpoch;
        });
      case 'default':
        await _setDefault(s, link, picked);
        await _edit(
          chatId,
          messageId,
          'Tez yozuvlar endi «${book.account(picked)?.name ?? ''}» hisobiga '
          'yoziladi.',
          null,
        );
      case 'open':
        final entry = await _entry(s, link, picked);
        if (entry == null) {
          await _send(chatId, 'Bu yozuv topilmadi yoki oʻchirilgan.');
        } else {
          await _showCard(s, link, chatId, book, entry, header: '🧾 Yozuv');
        }
    }
  }

  Future<void> _cardAction(
    Session s,
    TelegramLink link,
    int chatId,
    int messageId,
    Book book,
    String entryId,
    String action,
  ) async {
    final entry = await _entry(s, link, entryId);
    if (entry == null) {
      await _edit(chatId, messageId, 'Bu yozuv oʻchirilgan.', null);
      return;
    }
    switch (action) {
      case 'c':
        final kind = entry['type'] as String;
        await _ask(
          s,
          link,
          chatId,
          'Yangi toifani tanlang:',
          'recat',
          [for (final c in book.mainCategories(kind)) (c.id, c.name)],
          entryId: entryId,
          editMessage: messageId,
        );
      case 'a':
        final choices = [
          for (final a in book.addable)
            if (a.currencyId == entry['currencyId'] &&
                a.id != entry['accountId'] &&
                a.id != entry['toAccountId'])
              a,
        ];
        if (choices.isEmpty) {
          await _send(chatId, 'Shu valyutada boshqa hisob yoʻq.');
          return;
        }
        await _ask(
          s,
          link,
          chatId,
          'Qaysi hisobga oʻtkazamiz?',
          'reacc',
          [for (final a in choices) (a.id, _accountLabel(book, a))],
          entryId: entryId,
          editMessage: messageId,
        );
      case 'd':
        final today = now().toUtc().add(_tashkent);
        String label(int d) {
          if (d == 0) return 'Bugun';
          if (d == 1) return 'Kecha';
          final day = today.subtract(Duration(days: d));
          return '${day.day.toString().padLeft(2, '0')}.'
              '${day.month.toString().padLeft(2, '0')}';
        }
        await _ask(
          s,
          link,
          chatId,
          'Qaysi kun?',
          'date',
          [for (var d = 0; d < 7; d++) ('$d', label(d))],
          entryId: entryId,
          editMessage: messageId,
        );
      case 'n':
        await _clearWaiting(s, link.telegramUserId);
        await _newPending(s, link.telegramUserId, 'note', {
          'e': entryId,
          'msg': messageId,
        });
        await _send(chatId, 'Izohni yozing:');
      case 'u':
        if (await _push(s, link, entry, deleted: true)) {
          await _edit(
            chatId,
            messageId,
            '↩️ Bekor qilindi\n\n${entryText(book, entry)}',
            null,
          );
        } else {
          await _send(chatId, 'Bu yozuvni oʻchirishga ruxsatingiz yoʻq.');
        }
    }
  }

  /// Changes a saved entry and shows its card again.
  Future<void> _change(
    Session s,
    TelegramLink link,
    int chatId,
    int messageId,
    Book book,
    String entryId,
    void Function(Map<String, dynamic>) update,
  ) async {
    final entry = await _entry(s, link, entryId);
    if (entry == null) {
      await _edit(chatId, messageId, 'Bu yozuv oʻchirilgan.', null);
      return;
    }
    update(entry);
    if (!await _push(s, link, entry)) {
      await _send(chatId, 'Bu yozuvni oʻzgartirishga ruxsatingiz yoʻq.');
      return;
    }
    await _showCard(
      s,
      link,
      chatId,
      book,
      entry,
      editMessage: messageId,
      header: '✏️ Oʻzgartirildi',
    );
  }

  Future<void> _onWaitedText(
    Session s,
    TelegramLink link,
    int chatId,
    TelegramPending row,
    String text,
  ) async {
    final pd = jsonDecode(row.data) as Map<String, dynamic>;
    if (row.kind == 'note') {
      await TelegramPending.db.deleteRow(s, row);
      final book = await Book.load(s, link.userId);
      final entry = await _entry(s, link, pd['e'] as String);
      if (entry == null) {
        await _send(chatId, 'Bu yozuv oʻchirilgan.');
        return;
      }
      entry['note'] = text.length > 200 ? text.substring(0, 200) : text;
      if (!await _push(s, link, entry)) {
        await _send(chatId, 'Bu yozuvni oʻzgartirishga ruxsatingiz yoʻq.');
        return;
      }
      await _showCard(
        s,
        link,
        chatId,
        book,
        entry,
        editMessage: pd['msg'] as int?,
        header: '✏️ Oʻzgartirildi',
      );
      return;
    }
    // Waiting for an amount.
    final q = parseQuickEntry(text);
    if (q == null) {
      await _send(chatId, 'Summani raqam bilan yozing. Masalan: 50000');
      return;
    }
    await TelegramPending.db.deleteRow(s, row);
    final draft = Map<String, dynamic>.from(pd['draft'] as Map);
    draft['amount'] = q.amount;
    if (q.words.isNotEmpty) draft['note'] = q.words.join(' ');
    if (q.daysAgo > 0) draft['daysAgo'] = q.daysAgo;
    final book = await Book.load(s, link.userId);
    await _continue(s, link, chatId, book, draft);
  }

  Future<void> _lastEntries(Session s, TelegramLink link, int chatId) async {
    final rows = await SyncRecord.db.find(
      s,
      where: (r) =>
          r.familyId.equals(link.familyId) &
          r.kind.equals(kindEntry) &
          r.createdBy.equals(link.userId.toString()) &
          r.deleted.equals(false),
      orderByList: (r) => [r.seq.desc()],
      limit: 10,
    );
    if (rows.isEmpty) {
      await _send(chatId, 'Siz hali yozuv qoʻshmagansiz.');
      return;
    }
    final book = await Book.load(s, link.userId);
    final lines = <String>[];
    final opts = <(String, String)>[];
    for (final (i, r) in rows.indexed) {
      final d = jsonDecode(r.data) as Map<String, dynamic>;
      final money = book.money(d['amount'] as int, d['currencyId'] as String);
      final what = d['type'] == 'transfer'
          ? 'Oʻtkazma'
          : book.categoryLabel(d['categoryId'] as String?);
      final sign = d['type'] == 'income' ? '+' : '';
      lines.add(
        '${i + 1}. $sign$money · $what · ${_dateText(d['date'] as int)}',
      );
      opts.add((r.recordId, '${i + 1}'));
    }
    await _ask(
      s,
      link,
      chatId,
      'Oxirgi yozuvlaringiz. Oʻzgartirish uchun raqamini bosing:\n\n'
          '${lines.join('\n')}',
      'open',
      opts,
      perRow: 5,
      withBack: false,
    );
  }

  // ------------------------------------------------------------- helpers

  /// Sends (or edits to) a question with one button per option.
  Future<void> _ask(
    Session s,
    TelegramLink link,
    int chatId,
    String text,
    String step,
    List<(String, String)> options, {
    Map<String, dynamic>? draft,
    String? entryId,
    int? editMessage,
    int perRow = 2,
    bool withBack = true,
  }) async {
    final word = draft?['word'];
    final row = await _newPending(s, link.telegramUserId, 'pick', {
      'step': step,
      'opts': [for (final o in options) o.$1],
      'draft': ?draft,
      'e': ?entryId,
      'word': ?word,
    });
    final buttons = [
      for (final (i, o) in options.indexed)
        {'text': o.$2, 'callback_data': 'p:${row.id}:$i'},
    ];
    final rows = <List<Map<String, String>>>[];
    for (var i = 0; i < buttons.length; i += perRow) {
      rows.add(buttons.sublist(i, min(i + perRow, buttons.length)));
    }
    if (withBack) {
      rows.add([
        {
          'text': entryId == null ? '✖️ Bekor' : '⬅️ Orqaga',
          'callback_data': 'p:${row.id}:x',
        },
      ]);
    }
    final markup = {'inline_keyboard': rows};
    if (editMessage != null && await _edit(chatId, editMessage, text, markup)) {
      return;
    }
    await _send(chatId, text, markup: markup);
  }

  Future<TelegramPending> _newPending(
    Session s,
    int tgUserId,
    String kind,
    Map<String, dynamic> data,
  ) async {
    final t = now().toUtc();
    await TelegramPending.db.deleteWhere(
      s,
      where: (p) => p.createdAt < t.subtract(const Duration(days: 2)),
    );
    return TelegramPending.db.insertRow(
      s,
      TelegramPending(
        telegramUserId: tgUserId,
        kind: kind,
        data: jsonEncode(data),
        createdAt: t,
      ),
    );
  }

  Future<TelegramPending?> _waiting(Session s, int tgUserId) async {
    final row = await TelegramPending.db.findFirstRow(
      s,
      where: (p) =>
          p.telegramUserId.equals(tgUserId) & p.kind.inSet({'note', 'amount'}),
      orderByList: (p) => [p.id.desc()],
    );
    if (row == null) return null;
    if (now().toUtc().difference(row.createdAt) > waitTime) {
      await TelegramPending.db.deleteRow(s, row);
      return null;
    }
    return row;
  }

  Future<void> _clearWaiting(Session s, int tgUserId) =>
      TelegramPending.db.deleteWhere(
        s,
        where: (p) =>
            p.telegramUserId.equals(tgUserId) &
            p.kind.inSet({'note', 'amount'}),
      );

  Future<void> _setDefault(
    Session s,
    TelegramLink link,
    String accountId,
  ) async {
    link.defaultAccountId = accountId;
    final fresh = await TelegramLink.db.findById(s, link.id!);
    if (fresh != null) {
      await TelegramLink.db.updateRow(
        s,
        fresh.copyWith(defaultAccountId: accountId),
      );
    }
  }

  Future<Map<String, String>> _learned(Session s, Book book) async {
    final rows = await TelegramWord.db.find(
      s,
      where: (w) => w.familyId.equals(book.ctx.family.id!),
    );
    return {for (final r in rows) r.word: r.categoryId};
  }

  Future<void> _learn(
    Session s,
    Book book,
    String word,
    String categoryId,
  ) async {
    final familyId = book.ctx.family.id!;
    final old = await TelegramWord.db.findFirstRow(
      s,
      where: (w) => w.familyId.equals(familyId) & w.word.equals(word),
    );
    if (old == null) {
      await TelegramWord.db.insertRow(
        s,
        TelegramWord(familyId: familyId, word: word, categoryId: categoryId),
      );
    } else if (old.categoryId != categoryId) {
      await TelegramWord.db.updateRow(s, old.copyWith(categoryId: categoryId));
    }
  }

  /// A saved entry's fields, or null when it is gone.
  Future<Map<String, dynamic>?> _entry(
    Session s,
    TelegramLink link,
    String entryId,
  ) async {
    final r = await SyncRecord.db.findFirstRow(
      s,
      where: (r) =>
          r.familyId.equals(link.familyId) &
          r.kind.equals(kindEntry) &
          r.recordId.equals(entryId),
    );
    if (r == null || r.deleted) return null;
    return jsonDecode(r.data) as Map<String, dynamic>;
  }

  /// Fills what [draft] still lacks and saves it (used by the cheques).
  Future<void> continueDraft(
    Session s,
    TelegramLink link,
    int chatId,
    Book book,
    Map<String, dynamic> draft,
  ) => _continue(s, link, chatId, book, draft);

  /// Says so and returns false when the member may not add entries.
  Future<bool> mayAdd(Book book, int chatId) => _mayAdd(book, chatId);

  /// Saves [data] as the linked member (used by the alerts too).
  Future<bool> push(
    Session s,
    TelegramLink link,
    Map<String, dynamic> data, {
    bool deleted = false,
  }) => _push(s, link, data, deleted: deleted);

  /// Shows a saved entry with its buttons (used by the alerts too).
  Future<void> showCard(
    Session s,
    TelegramLink link,
    int chatId,
    Book book,
    Map<String, dynamic> data, {
    int? editMessage,
    String header = '✅ Saqlandi',
  }) => _showCard(
    s,
    link,
    chatId,
    book,
    data,
    editMessage: editMessage,
    header: header,
  );

  /// Saves the entry as the linked member, with the phones' own checks.
  Future<bool> _push(
    Session s,
    TelegramLink link,
    Map<String, dynamic> data, {
    bool deleted = false,
  }) async {
    final id = data['id'] as String;
    try {
      final result = await SyncEndpoint.pushAs(s, link.userId, [
        SyncChange(
          kind: kindEntry,
          recordId: id,
          data: jsonEncode(data),
          deleted: deleted,
          updatedAt: now().toUtc(),
        ),
      ]);
      return result.accepted.contains(id);
    } on FamilyException {
      return false;
    }
  }

  Future<void> _send(int chatId, String text, {Object? markup}) =>
      api.call('sendMessage', {
        'chat_id': chatId,
        'text': text,
        'reply_markup': ?markup,
      });

  Future<bool> _edit(
    int chatId,
    int messageId,
    String text,
    Object? markup,
  ) async {
    final r = await api.call('editMessageText', {
      'chat_id': chatId,
      'message_id': messageId,
      'text': text,
      'reply_markup': markup ?? {'inline_keyboard': <Object>[]},
    });
    return r != null;
  }

  Future<void> _answer(Object? id, [String? text]) => api.call(
    'answerCallbackQuery',
    {'callback_query_id': id, 'text': ?text},
  );

  static final _random = Random.secure();

  /// A random id in the form the phones make (UUID v4).
  static String newId() {
    final b = List<int>.generate(16, (_) => _random.nextInt(256));
    b[6] = (b[6] & 0x0f) | 0x40;
    b[8] = (b[8] & 0x3f) | 0x80;
    final h = b.map((x) => x.toRadixString(16).padLeft(2, '0')).join();
    return '${h.substring(0, 8)}-${h.substring(8, 12)}-${h.substring(12, 16)}-'
        '${h.substring(16, 20)}-${h.substring(20)}';
  }
}
