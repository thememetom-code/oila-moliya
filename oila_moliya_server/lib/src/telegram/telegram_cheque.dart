import 'dart:convert';
import 'dart:isolate';

import 'package:serverpod/serverpod.dart';

import '../cheque/cheque_endpoint.dart';
import '../cheque/cheque_page.dart';
import '../cheque/cheque_text.dart';
import '../cheque/qr_decode.dart';
import '../family/permissions.dart';
import '../generated/protocol.dart';
import 'telegram_api.dart';
import 'telegram_book.dart';
import 'telegram_entries.dart';

const _tashkent = Duration(hours: 5);

/// Store cheques sent to the bot (stage 5): a photo of the cheque's QR code
/// or the tax-site link itself. The bot reads the total and the store from
/// the cheque's page, as the app does, and asks only for what is missing
/// (the category, and the account the first time). When the page does not
/// open, it asks for the amount.
class ChequeFlow {
  ChequeFlow(this.api, this.now, this.entries, {ChequePages? pages})
    : pages = pages ?? HttpChequePages();

  final TelegramApi api;
  final DateTime Function() now;
  final EntryFlow entries;
  final ChequePages pages;

  /// Handles a message with a photo, or with a cheque link in its text.
  /// Returns false when the message is neither.
  Future<bool> onMessage(
    Session s,
    TelegramLink link,
    int chatId,
    Map<String, dynamic> message, {
    Map<String, dynamic>? trip,
  }) async {
    final text = '${message['text'] ?? message['caption'] ?? ''}';
    var qr = chequeLinkIn(text);
    final fileId = _imageFileId(message);
    if (qr == null && fileId == null) return false;
    final book = await Book.load(s, link.userId);
    if (!await entries.mayAdd(book, chatId)) return true;
    if (qr == null) {
      await api.call('sendChatAction', {
        'chat_id': chatId,
        'action': 'typing',
      });
      final bytes = await api.download(fileId!);
      if (bytes == null) {
        await _send(chatId, 'Rasmni olib boʻlmadi. Qayta yuboring.');
        return true;
      }
      final raw = await Isolate.run(() => decodeQr(bytes));
      if (raw == null) {
        await _send(
          chatId,
          '🧾 Rasmda QR kod topilmadi. Chekdagi QR kodni yaqinroqdan, tekis '
          'va yorugʻda rasmga oling, yoki chekning havolasini yuboring.',
        );
        return true;
      }
      qr = ChequeQr.parse(raw);
      if (qr == null) {
        await _send(
          chatId,
          '🧾 Bu QR kod soliq cheki emas: unda ofd.soliq.uz havolasi yoʻq.',
        );
        return true;
      }
    }
    await _fromQr(s, link, chatId, book, qr, trip: trip);
    return true;
  }

  String? _imageFileId(Map<String, dynamic> message) {
    final photo = message['photo'];
    if (photo is List && photo.isNotEmpty && photo.last is Map) {
      final id = (photo.last as Map)['file_id'];
      if (id is String) return id;
    }
    final doc = message['document'];
    if (doc is Map &&
        (doc['mime_type'] as String? ?? '').startsWith('image/') &&
        doc['file_id'] is String) {
      return doc['file_id'] as String;
    }
    return null;
  }

  Future<void> _fromQr(
    Session s,
    TelegramLink link,
    int chatId,
    Book book,
    ChequeQr qr, {
    Map<String, dynamic>? trip,
  }) async {
    final seen = await chequeSeen(s, link.familyId, qr.key);
    final pageText = await pages.read(qr);
    final details = pageText == null ? null : parseChequeText(pageText);
    final when = details?.dateTime ?? qr.dateTime;
    final t = now().toUtc().add(_tashkent);
    final today = DateTime.utc(t.year, t.month, t.day);
    var daysAgo = 0;
    if (when != null) {
      final day = DateTime.utc(when.year, when.month, when.day);
      daysAgo = today.difference(day).inDays.clamp(0, 3650);
    }
    final store = details?.store;
    final draft = <String, dynamic>{
      'type': details?.refund == true ? 'income' : 'expense',
      'amount': ?details?.total,
      'daysAgo': daysAgo,
      'cur': 'UZS',
      'note': ?store,
      'cheque': qr.key,
    };
    if (trip != null) {
      // A finished shopping trip: its items go in the note after the store,
      // and an expense starts in the trip's category.
      final items = trip['note'] as String? ?? '';
      draft['note'] = [?store, if (items.isNotEmpty) items].join(': ');
      if (draft['type'] == 'expense' && trip['categoryId'] != null) {
        draft['categoryId'] = trip['categoryId'];
      }
      draft['shopIds'] = trip['shopIds'];
      // The cheque's lines, so the trip keeps what each thing cost.
      draft['chequeLines'] = [
        for (final i in details?.items.take(shopLinesMax) ?? <ChequeItem>[])
          {
            'name': i.name,
            'quantity': i.quantity,
            'price': i.price,
            'mxik': ?i.mxik,
          },
      ];
      if (store != null) draft['store'] = store;
    }
    final som = book.currencies.values
        .where((c) => c.code == 'UZS')
        .firstOrNull;
    final date = when == null
        ? ''
        : '${when.day.toString().padLeft(2, '0')}.'
              '${when.month.toString().padLeft(2, '0')}.${when.year}';
    final lines = <String>[
      '🧾 Chek${store == null ? '' : ': $store'}',
      if (details != null)
        [
          som == null
              ? '${formatMinor(details.total, 0)} soʻm'
              : book.money(details.total, som.id),
          if (date.isNotEmpty) date,
        ].join(' · ')
      else if (date.isNotEmpty)
        date,
      if (details?.refund == true)
        'Bu qaytarish cheki, kirim sifatida yoziladi.',
      if (details == null)
        'Chek sahifasini ochib boʻlmadi, summani oʻzingiz yozasiz.',
    ];
    if (seen) {
      final row = await TelegramPending.db.insertRow(
        s,
        TelegramPending(
          telegramUserId: link.telegramUserId,
          kind: 'cheque',
          data: jsonEncode({'draft': draft}),
          createdAt: now().toUtc(),
        ),
      );
      await api.call('sendMessage', {
        'chat_id': chatId,
        'text':
            '${lines.join('\n')}\n\n⚠️ Bu chek avval kiritilgan. '
            'Yana qoʻshilsinmi?',
        'reply_markup': {
          'inline_keyboard': [
            [
              {'text': '➕ Baribir qoʻshish', 'callback_data': 'p:${row.id}:go'},
              {'text': '✖️ Kerak emas', 'callback_data': 'p:${row.id}:no'},
            ],
          ],
        },
      });
      return;
    }
    await _send(chatId, lines.join('\n'));
    await entries.continueDraft(s, link, chatId, book, draft);
  }

  /// A button under the "already entered" warning.
  Future<void> onCallback(
    Session s,
    TelegramLink link,
    int chatId,
    int messageId,
    TelegramPending row,
    String choice,
  ) async {
    final pd = jsonDecode(row.data) as Map<String, dynamic>;
    await TelegramPending.db.deleteRow(s, row);
    await api.call('editMessageReplyMarkup', {
      'chat_id': chatId,
      'message_id': messageId,
      'reply_markup': {'inline_keyboard': <Object>[]},
    });
    if (choice != 'go') {
      await _send(chatId, 'Yaxshi, bu chek qoʻshilmadi.');
      return;
    }
    final book = await Book.load(s, link.userId);
    if (!await entries.mayAdd(book, chatId)) return;
    await entries.continueDraft(
      s,
      link,
      chatId,
      book,
      (pd['draft'] as Map).cast<String, dynamic>(),
    );
  }

  Future<void> _send(int chatId, String text) =>
      api.call('sendMessage', {'chat_id': chatId, 'text': text});
}
