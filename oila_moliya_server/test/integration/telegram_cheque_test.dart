import 'dart:convert';
import 'dart:typed_data';

import 'package:image/image.dart' as img;
import 'package:oila_moliya_server/src/cheque/cheque_page.dart';
import 'package:oila_moliya_server/src/cheque/cheque_text.dart';
import 'package:oila_moliya_server/src/generated/protocol.dart';
import 'package:oila_moliya_server/src/telegram/telegram_api.dart';
import 'package:oila_moliya_server/src/telegram/telegram_bot.dart';
import 'package:serverpod/serverpod.dart';
import 'package:test/test.dart';
import 'package:zxing2/qrcode.dart';

import 'test_tools/serverpod_test_tools.dart';

/// A made-up cheque laid out as the tax site shows one.
const samplePage = """
Savdo cheki/Sotuv
"NAMUNA FOOD" MAS`ULIYATI CHEKLANGAN JAMIYAT XORIJIY KORXONA
Toshkent shahri, Namuna koʻchasi, 1-uy
LG000000000001
Chek raqami: 1234
13.11.2026 17:45:00
Kartoshka 3kg\t1\t18,990.00
Tuxum 30 dona\t1\t49,800.00
Jami to'lov\t68,790.00
""";

const sampleLink =
    'https://ofd.soliq.uz/check?t=LG000000000001&r=1234&c=20261113174500&s=1';

/// What the tax site "shows": [text] for every cheque, or nothing.
class FakePages implements ChequePages {
  String? text = samplePage;
  final opened = <String>[];

  @override
  Future<String?> read(ChequeQr qr) async {
    opened.add(qr.url);
    return text;
  }
}

/// A phone photo of a cheque: a grey page with the QR code on it.
List<int> chequePhoto(String link) {
  final code = Encoder.encode(link, ErrorCorrectionLevel.m);
  final matrix = code.matrix!;
  const scale = 7;
  final photo = img.Image(width: 900, height: 1200);
  img.fill(photo, color: img.ColorRgb8(236, 234, 228));
  img.fillRect(
    photo,
    x1: 100,
    y1: 80,
    x2: 800,
    y2: 1120,
    color: img.ColorRgb8(250, 250, 247),
  );
  const left = 240, top = 600;
  for (var y = 0; y < matrix.height; y++) {
    for (var x = 0; x < matrix.width; x++) {
      if (matrix.get(x, y) == 1) {
        img.fillRect(
          photo,
          x1: left + x * scale,
          y1: top + y * scale,
          x2: left + (x + 1) * scale - 1,
          y2: top + (y + 1) * scale - 1,
          color: img.ColorRgb8(30, 30, 35),
        );
      }
    }
  }
  return img.encodeJpg(photo, quality: 85);
}

/// Records what the bot would send to Telegram.
class FakeApi implements TelegramApi {
  /// Photos people "sent", by file id.
  final files = <String, List<int>>{};

  @override
  Future<List<int>?> download(String fileId, {int maxBytes = 10 << 20}) async =>
      files[fileId];

  final calls = <(String, Map<String, Object?>)>[];

  @override
  Future<Object?> sendPhoto(
    int chatId,
    List<int> png, {
    String? caption,
  }) async {
    calls.add((
      'sendPhoto',
      {'chat_id': chatId, 'caption': caption, 'bytes': png.length},
    ));
    return true;
  }

  @override
  Future<Object?> call(
    String method, [
    Map<String, Object?> params = const {},
  ]) async {
    calls.add((method, params));
    return method == 'sendMessage' ? {'message_id': calls.length} : true;
  }

  /// The text of the last message sent or edited.
  String get lastText =>
      calls.lastWhere((c) => c.$2['text'] != null).$2['text'] as String;

  /// The callback data of the button [label] on the last message that had
  /// buttons.
  String button(String label) {
    final withButtons = calls.lastWhere((c) {
      final m = c.$2['reply_markup'];
      return m is Map &&
          m['inline_keyboard'] is List &&
          (m['inline_keyboard'] as List).isNotEmpty;
    });
    final rows =
        (withButtons.$2['reply_markup'] as Map)['inline_keyboard'] as List;
    for (final row in rows) {
      for (final b in row as List) {
        if ((b as Map)['text'] == label) return b['callback_data'] as String;
      }
    }
    throw StateError('no button "$label" in ${jsonEncode(rows)}');
  }
}

void main() {
  test('a cheque page as HTML reads like the app reads it', () {
    const html = """
<html><head><style>.x{}</style><script>var a = 1;</script></head><body>
<div>Savdo cheki/Sotuv</div><div>&quot;NAMUNA FOOD&quot; MCHJ</div>
<div>13.11.2026 17:45:00</div>
<table><tr><td>Jami to&#39;lov</td><td>68,790.00</td></tr></table>
</body></html>
""";
    final d = parseChequeText(htmlToText(html))!;
    expect(d.total, 68790);
    expect(d.store, 'NAMUNA FOOD');
    expect(d.dateTime, DateTime.utc(2026, 11, 13, 17, 45));
    expect(
      chequeLinkIn('mana: $sampleLink rahmat')?.key,
      'LG000000000001/1234',
    );
    expect(chequeLinkIn('https://example.com/check?t=1&r=2'), isNull);
  });

  withServerpod('Given a linked member sending cheques to the bot', (
    sessionBuilder,
    endpoints,
  ) {
    final ownerId = const Uuid().v4obj();
    final childId = const Uuid().v4obj();
    final otherId = const Uuid().v4obj();
    const tgOwner = 9301;
    final t0 = DateTime.utc(2026, 11, 15, 7); // 12:00 in Tashkent

    TestSessionBuilder as(UuidValue id) => sessionBuilder.copyWith(
      authentication: AuthenticationOverride.authenticationInfo(
        id.toString(),
        {},
      ),
    );

    late FakeApi api;
    late FakePages pages;
    late TelegramBot bot;
    var updateId = 900;

    Future<void> send(int tg, Map<String, Object?> content) =>
        bot.handleUpdate(sessionBuilder.build(), {
          'update_id': updateId++,
          'message': {
            'message_id': updateId,
            'from': {'id': tg, 'is_bot': false, 'first_name': 'Tom'},
            'chat': {'id': tg, 'type': 'private'},
            ...content,
          },
        });

    Future<void> say(int tg, String text) => send(tg, {'text': text});

    Future<void> press(int tg, String label) => bot.handleUpdate(
      sessionBuilder.build(),
      {
        'update_id': updateId++,
        'callback_query': {
          'id': 'cb$updateId',
          'from': {'id': tg},
          'message': {
            'message_id': 42,
            'chat': {'id': tg, 'type': 'private'},
          },
          'data': api.button(label),
        },
      },
    );

    SyncChange rec(String kind, Map<String, dynamic> data) => SyncChange(
      kind: kind,
      recordId: data['id'] as String,
      data: jsonEncode(data),
      deleted: false,
      updatedAt: DateTime.utc(2026, 11, 1),
    );

    Future<List<Map<String, dynamic>>> entries() async => [
      for (final r in await SyncRecord.db.find(
        sessionBuilder.build(),
        where: (r) => r.kind.equals('entry') & r.deleted.equals(false),
      ))
        jsonDecode(r.data) as Map<String, dynamic>,
    ];

    setUp(() async {
      api = FakeApi();
      pages = FakePages();
      bot = TelegramBot(api, clock: () => t0, chequePages: pages)
        ..username = 'oila_test_bot';
      TelegramBot.instance = bot;
      final fam = await endpoints.family.create(
        as(ownerId),
        'Karimovlar',
        'Tom',
        'uzs',
      );
      await endpoints.family.join(as(childId), fam.inviteCode!, 'Muslima');
      await endpoints.family.create(as(otherId), 'Boshqa', 'Ali', 'uzs');
      await endpoints.sync.push(as(ownerId), [
        rec('currency', {
          'id': 'uzs',
          'code': 'UZS',
          'name': 'soʻm',
          'symbol': 'soʻm',
          'decimals': 0,
        }),
        rec('account', {
          'id': 'card',
          'name': 'Humo karta',
          'type': 'card',
          'currencyId': 'uzs',
          'openingBalance': 0,
          'ownerUserId': null,
        }),
        for (final (id, name) in [('c-food', 'Oziq-ovqat'), ('c-home', 'Uy')])
          rec('category', {
            'id': id,
            'name': name,
            'kind': 'expense',
            'icon': 'food',
            'color': 0,
            'parentId': null,
          }),
      ]);
      final code = await endpoints.telegram.newLinkCode(as(ownerId));
      await say(tgOwner, '/start ${code.code}');
    });

    tearDown(() => TelegramBot.instance = null);

    test('a photo of the QR code becomes an entry with the total, store and '
        'day', () async {
      api.files['photo-1'] = chequePhoto(sampleLink);
      await send(tgOwner, {
        'photo': [
          {'file_id': 'photo-1-small', 'width': 90, 'height': 120},
          {'file_id': 'photo-1', 'width': 900, 'height': 1200},
        ],
      });
      expect(pages.opened, [sampleLink]);
      final intro = api.calls
          .where((c) => c.$1 == 'sendMessage')
          .map((c) => c.$2['text'] as String)
          .firstWhere((t) => t.startsWith('🧾'));
      expect(intro, contains('Chek: NAMUNA FOOD'));
      expect(intro, contains('68\u00A0790\u00A0soʻm · 13.11.2026'));
      expect(api.lastText, contains('Qaysi toifa?'));
      await press(tgOwner, 'Oziq-ovqat');
      final saved = (await entries()).single;
      expect(saved['amount'], 68790);
      expect(saved['note'], 'NAMUNA FOOD');
      expect(saved['categoryId'], 'c-food');
      expect(saved['accountId'], 'card');
      // 13 November in Tashkent, as the phones keep a day.
      expect(
        saved['date'],
        DateTime.utc(2026, 11, 12, 19).millisecondsSinceEpoch,
      );
      // The family's other members see it as entered, in the app too.
      expect(
        await endpoints.cheque.seen(as(childId), 'LG000000000001/1234'),
        isTrue,
      );
      expect(
        await endpoints.cheque.seen(as(otherId), 'LG000000000001/1234'),
        isFalse,
      );
    });

    test('the same cheque again gets a warning first', () async {
      await endpoints.cheque.mark(as(childId), 'LG000000000001/1234');
      await say(tgOwner, sampleLink);
      expect(api.lastText, contains('Bu chek avval kiritilgan'));
      await press(tgOwner, '✖️ Kerak emas');
      expect(api.lastText, contains('qoʻshilmadi'));
      expect(await entries(), isEmpty);

      await say(tgOwner, 'chek: $sampleLink');
      await press(tgOwner, '➕ Baribir qoʻshish');
      await press(tgOwner, 'Uy');
      expect((await entries()).single['amount'], 68790);
    });

    test(
      'when the tax page does not open, the bot asks for the amount',
      () async {
        pages.text = null;
        await say(tgOwner, sampleLink);
        final intro = api.calls
            .where((c) => c.$1 == 'sendMessage')
            .map((c) => c.$2['text'] as String)
            .lastWhere((t) => t.startsWith('🧾'));
        expect(intro, contains('13.11.2026'));
        expect(intro, contains('summani oʻzingiz yozasiz'));
        await press(tgOwner, 'Oziq-ovqat');
        expect(api.lastText, contains('Summani yozing'));
        await say(tgOwner, '68790');
        final saved = (await entries()).single;
        expect(saved['amount'], 68790);
        expect(
          await endpoints.cheque.seen(as(ownerId), 'LG000000000001/1234'),
          isTrue,
        );
      },
    );

    test('a photo with no QR code, or another QR code', () async {
      final blank = img.Image(width: 400, height: 300);
      img.fill(blank, color: img.ColorRgb8(240, 240, 240));
      api.files['blank'] = img.encodePng(blank);
      await send(tgOwner, {
        'photo': [
          {'file_id': 'blank'},
        ],
      });
      expect(api.lastText, contains('QR kod topilmadi'));

      api.files['shop'] = chequePhoto('https://example.com/promo?id=7');
      await send(tgOwner, {
        'photo': [
          {'file_id': 'shop'},
        ],
      });
      expect(api.lastText, contains('soliq cheki emas'));
      expect(pages.opened, isEmpty);
      expect(Uint8List(0), isEmpty);
    });
  });
}
