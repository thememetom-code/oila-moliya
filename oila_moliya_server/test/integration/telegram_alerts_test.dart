import 'dart:convert';

import 'package:oila_moliya_server/src/generated/protocol.dart';
import 'package:oila_moliya_server/src/telegram/telegram_api.dart';
import 'package:oila_moliya_server/src/telegram/telegram_bot.dart';
import 'package:serverpod/serverpod.dart';
import 'package:test/test.dart';

import 'test_tools/serverpod_test_tools.dart';

/// Records what the bot would send to Telegram.
class FakeApi implements TelegramApi {
  @override
  Future<List<int>?> download(String fileId, {int maxBytes = 10 << 20}) async =>
      null;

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
  withServerpod('Given a linked family, the bot\'s alerts', (
    sessionBuilder,
    endpoints,
  ) {
    final ownerId = const Uuid().v4obj();
    final childId = const Uuid().v4obj();
    const tgOwner = 9101, tgChild = 9102;
    // Friday 15 January 2027; Tashkent is UTC+5.
    late DateTime clock;
    DateTime tashkent(int day, int hour, [int minute = 0]) =>
        DateTime.utc(2027, 1, day, hour, minute).subtract(
          const Duration(hours: 5),
        );
    int localMidnight(int y, int m, int d) => DateTime.utc(
      y,
      m,
      d,
    ).subtract(const Duration(hours: 5)).millisecondsSinceEpoch;

    TestSessionBuilder as(UuidValue id) => sessionBuilder.copyWith(
      authentication: AuthenticationOverride.authenticationInfo(
        id.toString(),
        {},
      ),
    );

    late FakeApi api;
    late TelegramBot bot;
    var updateId = 800;

    Future<void> say(int tg, String text) => bot.handleUpdate(
      sessionBuilder.build(),
      {
        'update_id': updateId++,
        'message': {
          'message_id': updateId,
          'from': {'id': tg, 'is_bot': false, 'first_name': 'Tom'},
          'chat': {'id': tg, 'type': 'private'},
          'text': text,
        },
      },
    );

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

    /// Makes the latest message containing [text] the one whose buttons
    /// [press] uses.
    void again(String text) {
      final i = api.calls.lastIndexWhere(
        (c) => (c.$2['text'] as String? ?? '').contains(text),
      );
      api.calls.add(api.calls[i]);
    }

    Future<void> tick() => bot.alerts.tick(sessionBuilder.build());

    /// Texts sent (not edited) to [chat] since [from].
    List<String> sentTo(int chat, [int from = 0]) => [
      for (final c in api.calls.skip(from))
        if (c.$1 == 'sendMessage' && c.$2['chat_id'] == chat)
          c.$2['text'] as String,
    ];

    SyncChange rec(String kind, Map<String, dynamic> data) => SyncChange(
      kind: kind,
      recordId: data['id'] as String,
      data: jsonEncode(data),
      deleted: false,
      updatedAt: DateTime.utc(2027, 1, 1),
    );

    Map<String, dynamic> entry(
      String id,
      String type,
      int amount,
      String account, {
      String? cat,
      String? debtId,
      int? date,
    }) => {
      'id': id,
      'type': type,
      'amount': amount,
      'currencyId': 'uzs',
      'accountId': account,
      'categoryId': cat,
      'toAccountId': null,
      'toAmount': null,
      'debtId': debtId,
      'date': date ?? localMidnight(2027, 1, 12),
      'note': '',
    };

    Future<SyncRecord?> record(String id) => SyncRecord.db.findFirstRow(
      sessionBuilder.build(),
      where: (r) => r.recordId.equals(id),
    );

    Future<void> link(UuidValue user, int tg) async {
      final code = await endpoints.telegram.newLinkCode(as(user));
      await say(tg, '/start ${code.code}');
    }

    setUp(() async {
      clock = tashkent(15, 7);
      api = FakeApi();
      bot = TelegramBot(api, clock: () => clock)..username = 'oila_test_bot';
      TelegramBot.instance = bot;
      final fam = await endpoints.family.create(
        as(ownerId),
        'Karimovlar',
        'Tom',
        'uzs',
      );
      await endpoints.family.join(as(childId), fam.inviteCode!, 'Muslima');
      await endpoints.sync.push(as(ownerId), [
        rec('currency', {
          'id': 'uzs',
          'code': 'UZS',
          'name': 'soʻm',
          'symbol': 'soʻm',
          'decimals': 0,
        }),
        for (final (id, name) in [('cash', 'Naqd pul'), ('card', 'Humo karta')])
          rec('account', {
            'id': id,
            'name': name,
            'type': id,
            'currencyId': 'uzs',
            'openingBalance': 1000000,
            'ownerUserId': null,
          }),
        for (final (id, name, icon) in [
          ('c-market', 'Bozor', 'market'),
          ('c-util', 'Kommunal', 'utilities'),
        ])
          rec('category', {
            'id': id,
            'name': name,
            'kind': 'expense',
            'icon': icon,
            'color': 0,
            'parentId': null,
          }),
        rec('budget', {
          'id': 'b1',
          'categoryId': 'c-market',
          'month': '2027-01',
          'amount': 100000,
          'currencyId': 'uzs',
        }),
        rec('recurring', {
          'id': 'r1',
          'type': 'expense',
          'frequency': 'monthly',
          'amount': 300000,
          'currencyId': 'uzs',
          'accountId': 'card',
          'categoryId': 'c-util',
          'toAccountId': null,
          'toAmount': null,
          'startDate': localMidnight(2026, 12, 15),
          'note': '',
        }),
        rec('debt', {
          'id': 'd1',
          'direction': 'lent',
          'personName': 'Ali',
          'amount': 200000,
          'currencyId': 'uzs',
          'date': localMidnight(2027, 1, 2),
          'dueDate': localMidnight(2027, 1, 16),
        }),
        rec('entry', entry('e1', 'expense', 85000, 'cash', cat: 'c-market')),
      ]);
      await link(ownerId, tgOwner);
    });

    tearDown(() => TelegramBot.instance = null);

    test('nothing before 8:00, the budget at 8:30, payments at 9:00, '
        'each once', () async {
      var from = api.calls.length;
      await tick();
      expect(sentTo(tgOwner, from), isEmpty);

      clock = tashkent(15, 8, 30);
      await tick();
      final budget = sentTo(tgOwner, from);
      expect(budget, hasLength(1));
      expect(budget.single, contains('Byudjet 85% ga yetdi: Bozor'));
      expect(budget.single, contains('qoldi 15\u00A0000\u00A0soʻm'));

      from = api.calls.length;
      clock = tashkent(15, 9, 5);
      await tick();
      final morning = sentTo(tgOwner, from);
      expect(morning, hasLength(2));
      expect(morning[0], contains('Bugun toʻlov kuni'));
      expect(morning[0], contains('Kommunal'));
      expect(morning[0], contains('300\u00A0000\u00A0soʻm · Humo karta'));
      expect(morning[1], contains('Ertaga qarz qaytariladigan kun'));
      expect(morning[1], contains('Ali sizga qarzdor: 200\u00A0000\u00A0soʻm'));

      from = api.calls.length;
      clock = tashkent(15, 12);
      await tick();
      expect(sentTo(tgOwner, from), isEmpty);
    });

    test('Qoʻshish adds the day\'s payment with the app\'s id', () async {
      clock = tashkent(15, 9, 5);
      await tick();
      // The debt reminder came last; find the payment's button by name.
      final i = api.calls.lastIndexWhere(
        (c) => (c.$2['text'] as String? ?? '').contains('toʻlov kuni'),
      );
      api.calls.add(api.calls[i]);
      await press(tgOwner, '✅ Qoʻshish');
      final r = await record('r1@2027-01-15');
      expect(r, isNotNull);
      expect(r!.deleted, isFalse);
      final d = jsonDecode(r.data) as Map<String, dynamic>;
      expect(d['amount'], 300000);
      expect(d['recurringId'], 'r1');
      expect(d['date'], localMidnight(2027, 1, 15));
      expect(api.lastText, contains('Takroriy toʻlov qoʻshildi'));
      // Pressed again (or on a phone already): nothing twice.
      again('toʻlov kuni');
      await press(tgOwner, '✅ Qoʻshish');
      expect(api.lastText, contains('allaqachon'));
    });

    test('a new amount, or a skip, as on the phone', () async {
      clock = tashkent(15, 9, 5);
      await tick();
      final i = api.calls.lastIndexWhere(
        (c) => (c.$2['text'] as String? ?? '').contains('toʻlov kuni'),
      );
      final alert = api.calls[i];
      api.calls.add(alert);
      await press(tgOwner, '✏️ Summani oʻzgartirish');
      expect(api.lastText, contains('summani yozing'));
      await say(tgOwner, '450 000');
      final d = jsonDecode((await record('r1@2027-01-15'))!.data) as Map;
      expect(d['amount'], 450000);

      // Next month's payment is skipped.
      clock = DateTime.utc(2027, 2, 15, 5);
      await tick();
      final j = api.calls.lastIndexWhere(
        (c) => (c.$2['text'] as String? ?? '').contains('toʻlov kuni'),
      );
      api.calls.add(api.calls[j]);
      await press(tgOwner, '⏭ Oʻtkazib yuborish');
      final skipped = await record('r1@2027-02-15');
      expect(skipped!.deleted, isTrue);
      expect(api.lastText, contains('Oʻtkazib yuborildi'));
    });

    test(
      'a debt: Keyinroq comes back next morning, Qaytarildi closes it',
      () async {
        clock = tashkent(15, 9, 5);
        await tick();
        again('qarz qaytariladigan');
        await press(tgOwner, '⏰ Keyinroq');
        expect(api.lastText, contains('Ertaga soat 9:00'));

        // Saturday, the due day: the day's own reminder and the put-off one
        // come as one message.
        var from = api.calls.length;
        clock = tashkent(16, 9, 1);
        await tick();
        final sat = sentTo(tgOwner, from);
        expect(sat.where((t) => t.contains('Ali')), hasLength(1));
        expect(sat.any((t) => t.contains('Bugun qarz qaytariladigan')), isTrue);

        again('Bugun qarz qaytariladigan');

        await press(tgOwner, '✅ Qaytarildi');
        expect(api.lastText, contains('qaysi hisobga tushdi'));
        await press(tgOwner, 'Naqd pul');
        expect(api.lastText, contains('Qaytarildi deb yozildi'));
        await say(tgOwner, '🤝 Qarzlar');
        expect(api.lastText, contains('Ochiq qarzlar yoʻq'));

        from = api.calls.length;
        clock = tashkent(17, 9, 1);
        await tick();
        expect(sentTo(tgOwner, from).where((t) => t.contains('Ali')), isEmpty);
      },
    );

    test('budget alerts go to the owner and Admins only, 100% once', () async {
      await link(childId, tgChild);
      clock = tashkent(15, 8, 30);
      await tick();
      await endpoints.sync.push(as(ownerId), [
        rec('entry', entry('e2', 'expense', 30000, 'cash', cat: 'c-market')),
      ]);
      final from = api.calls.length;
      clock = tashkent(15, 10);
      await tick();
      await tick();
      final owner = sentTo(tgOwner, from);
      expect(
        owner.where((t) => t.contains('Byudjet oshdi: Bozor')),
        hasLength(1),
      );
      expect(owner.last, contains('oshdi 15\u00A0000\u00A0soʻm'));
      expect(sentTo(tgChild).where((t) => t.contains('Byudjet')), isEmpty);
    });

    test('quiet after 22:00; the Sunday summary at 20:00', () async {
      var from = api.calls.length;
      clock = tashkent(15, 22, 30);
      await tick();
      expect(sentTo(tgOwner, from), isEmpty);

      clock = tashkent(16, 8, 0);
      await tick();
      from = api.calls.length;
      clock = tashkent(17, 19, 55);
      await tick();
      expect(
        sentTo(tgOwner, from).where((t) => t.contains('Haftalik')),
        isEmpty,
      );
      clock = tashkent(17, 20, 0);
      await tick();
      await tick();
      final summary = sentTo(tgOwner, from).where(
        (t) => t.contains('Haftalik xulosa'),
      );
      expect(summary, hasLength(1));
      expect(summary.single, contains('Shu hafta'));
      expect(summary.single, contains('Xarajat: 85\u00A0000\u00A0soʻm'));
    });

    test('last month\'s food report comes at 9:00 on the 1st, to the owner '
        'and Admins only, once', () async {
      await link(childId, tgChild);
      int at(int y, int m, int d) =>
          DateTime.utc(y, m, d, 7).millisecondsSinceEpoch;
      Map<String, dynamic> trip(String id, int when, List<Object> lines) => {
        'id': id,
        'finishedAt': when,
        'itemsJson': jsonEncode(lines),
        'createdAt': when,
      };
      await endpoints.sync.push(as(childId), [
        rec(
          'shopping_trip',
          trip('t-dec', at(2026, 12, 20), [
            {
              'name': 'Mol goʻshti',
              'productId': 'mol_goshti',
              'group': 'gosht',
              'quantity': 1,
              'unit': 'kg',
              'price': 100000,
            },
          ]),
        ),
        rec(
          'shopping_trip',
          trip('t-jan', at(2027, 1, 20), [
            {
              'name': 'Mol goʻshti',
              'productId': 'mol_goshti',
              'group': 'gosht',
              'quantity': 2,
              'unit': 'kg',
              'price': 216000,
            },
            {
              'name': 'Sut',
              'productId': 'sut',
              'group': 'sut',
              'quantity': 2,
              'unit': 'l',
              'price': 24000,
            },
            {'name': 'Shokolad', 'price': 15000, 'unplanned': true},
          ]),
        ),
      ]);
      final from = api.calls.length;
      clock = DateTime.utc(2027, 2, 1, 3, 30); // 8:30 in Tashkent
      await tick();
      expect(
        api.calls.skip(from).where((c) => c.$1 == 'sendPhoto'),
        isEmpty,
      );
      clock = DateTime.utc(2027, 2, 1, 4, 5); // 9:05
      await tick();
      await tick();
      final photos = [
        for (final c in api.calls.skip(from))
          if (c.$1 == 'sendPhoto' &&
              (c.$2['caption'] as String).contains('Oziq-ovqat'))
            c.$2,
      ];
      expect(photos, hasLength(1));
      expect(photos.single['chat_id'], tgOwner);
      expect(
        photos.single['caption'],
        '🛒 Oziq-ovqat hisoboti, Yanvar 2027: 255\u00A0000 soʻm',
      );
      final text = sentTo(
        tgOwner,
        from,
      ).where((t) => t.startsWith('Eng koʻp')).single;
      expect(text, contains('1. 🥩 Mol goʻshti · 216\u00A0000 soʻm'));
      expect(text, contains('🥩 Mol goʻshti +8%'));
      expect(text, contains('Roʻyxatda yoʻq edi: 15\u00A0000 soʻm'));
      expect(sentTo(tgChild, from).where((t) => t.startsWith('Eng')), isEmpty);
    });

    test('the app knows who gets reminders in Telegram', () async {
      final owner = await endpoints.family.mine(as(ownerId));
      final child = await endpoints.family.mine(as(childId));
      expect(owner!.telegramLinked, isTrue);
      expect(child!.telegramLinked, isFalse);
    });
  });
}
