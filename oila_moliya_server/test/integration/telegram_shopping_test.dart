import 'dart:convert';

import 'package:oila_moliya_server/src/generated/protocol.dart';
import 'package:oila_moliya_server/src/telegram/telegram_bot.dart';
import 'package:oila_moliya_server/src/telegram/telegram_shopping.dart';
import 'package:serverpod/serverpod.dart';
import 'package:test/test.dart';

import 'telegram_cheque_test.dart'
    show FakeApi, FakePages, chequePhoto, sampleLink;
import 'test_tools/serverpod_test_tools.dart';

void main() {
  test('typed text splits into items as in the app', () {
    expect(splitShoppingText('sut 2 l, non 3,\nguruch 1,5 kg'), [
      'Sut 2 l',
      'Non 3',
      'Guruch 1,5 kg',
    ]);
    expect(splitShoppingText(' , '), isEmpty);
  });

  withServerpod('Given a family using the shopping list in the bot', (
    sessionBuilder,
    endpoints,
  ) {
    final ownerId = const Uuid().v4obj();
    final childId = const Uuid().v4obj();
    const tgOwner = 9401;
    const tgChild = 9402;
    final t0 = DateTime.utc(2026, 11, 15, 7); // 12:00 in Tashkent
    var clock = t0;

    TestSessionBuilder as(UuidValue id) => sessionBuilder.copyWith(
      authentication: AuthenticationOverride.authenticationInfo(
        id.toString(),
        {},
      ),
    );

    late FakeApi api;
    late FakePages pages;
    late TelegramBot bot;
    var updateId = 2000;

    Future<void> say(int tg, String text) =>
        bot.handleUpdate(sessionBuilder.build(), {
          'update_id': updateId++,
          'message': {
            'message_id': updateId,
            'from': {'id': tg, 'is_bot': false, 'first_name': 'Tom'},
            'chat': {'id': tg, 'type': 'private'},
            'text': text,
          },
        });

    /// Presses [label] on the last message [tg] got with buttons.
    Future<void> press(int tg, String label) {
      final withButtons = api.calls.lastWhere((c) {
        final m = c.$2['reply_markup'];
        return c.$2['chat_id'] == tg &&
            m is Map &&
            m['inline_keyboard'] is List &&
            (m['inline_keyboard'] as List).isNotEmpty;
      });
      final rows =
          (withButtons.$2['reply_markup'] as Map)['inline_keyboard'] as List;
      String? data;
      for (final row in rows) {
        for (final b in row as List) {
          if ((b as Map)['text'] == label) data = b['callback_data'] as String;
        }
      }
      if (data == null) throw StateError('no button "$label"');
      return bot.handleUpdate(sessionBuilder.build(), {
        'update_id': updateId++,
        'callback_query': {
          'id': 'cb$updateId',
          'from': {'id': tg},
          'message': {
            'message_id': 77,
            'chat': {'id': tg, 'type': 'private'},
          },
          'data': data,
        },
      });
    }

    /// Texts sent (not edited) to [tg].
    List<String> sentTo(int tg) => [
      for (final c in api.calls)
        if (c.$1 == 'sendMessage' && c.$2['chat_id'] == tg)
          c.$2['text'] as String,
    ];

    Future<List<SyncRecord>> items({bool withDeleted = false}) async => [
      for (final r in await SyncRecord.db.find(
        sessionBuilder.build(),
        where: (r) => r.kind.equals('shopping_item'),
        orderBy: (r) => r.seq,
      ))
        if (withDeleted || !r.deleted) r,
    ];

    Map<String, dynamic> data(SyncRecord r) =>
        jsonDecode(r.data) as Map<String, dynamic>;

    SyncChange rec(String kind, Map<String, dynamic> d) => SyncChange(
      kind: kind,
      recordId: d['id'] as String,
      data: jsonEncode(d),
      deleted: false,
      updatedAt: DateTime.utc(2026, 11, 1),
    );

    setUp(() async {
      clock = t0;
      api = FakeApi();
      pages = FakePages();
      bot = TelegramBot(api, clock: () => clock, chequePages: pages)
        ..username = 'oila_test_bot';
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
        rec('account', {
          'id': 'card',
          'name': 'Humo karta',
          'type': 'card',
          'currencyId': 'uzs',
          'openingBalance': 0,
          'ownerUserId': null,
        }),
        rec('category', {
          'id': 'c-food',
          'name': 'Oziq-ovqat',
          'kind': 'expense',
          'icon': 'food',
          'color': 0,
          'parentId': null,
        }),
      ]);
      final code = await endpoints.telegram.newLinkCode(as(ownerId));
      await say(tgOwner, '/start ${code.code}');
      final childCode = await endpoints.telegram.newLinkCode(as(childId));
      await say(tgChild, '/start ${childCode.code}');
    });

    tearDown(() => TelegramBot.instance = null);

    test('Bozorlik turns on list mode: each message goes on the list until '
        'Tayyor, then messages are entries again', () async {
      await say(tgOwner, ShoppingFlow.btnShopping);
      expect(api.lastText, contains('Roʻyxat boʻsh'));
      expect(api.lastText, contains('Tayyor'));

      await say(tgOwner, 'sut 2 l, non 3');
      await say(tgOwner, 'guruch 5 kg');
      expect(api.lastText, contains('Roʻyxatga qoʻshildi: Guruch 5 kg'));
      var list = await items();
      // Read into products and quantities, as the app does.
      expect(
        list.map(
          (r) =>
              '${data(r)['name']}|${data(r)['productId']}|'
              '${data(r)['quantity']} ${data(r)['unit']}',
        ),
        ['Sut|sut|2.0 l', 'Non|non|3.0 dona', 'Guruch|guruch|5.0 kg'],
      );
      expect(list.map((r) => r.createdBy).toSet(), {ownerId.toString()});

      // The same product again grows its quantity; speech-like text splits.
      await say(tgOwner, 'bir litr sut ikkita tuxum');
      expect(
        api.lastText,
        contains('Roʻyxatga qoʻshildi: Sut 3 l, Tuxum 2 dona'),
      );
      list = await items();
      expect(
        {for (final r in list) data(r)['name']: data(r)['quantity']},
        {'Sut': 3, 'Non': 3, 'Guruch': 5, 'Tuxum': 2},
      );

      await press(tgOwner, '✔️ Tayyor');
      expect(api.lastText, contains('Roʻyxat yozildi'));
      await say(tgOwner, '50000 bozor');
      // A quick entry again: it asks for its account, and the list stays.
      expect(api.lastText, isNot(contains('Roʻyxatga qoʻshildi')));
      expect(await items(), hasLength(4));
    });

    test('items from the app show with who added them, a press ticks one, '
        'and the ticked ones can be cleared', () async {
      await endpoints.sync.push(as(childId), [
        rec('shopping_item', {
          'id': 's-sut',
          'name': 'Sut 2 l',
          'checked': false,
          'checkedBy': '',
          'createdAt': t0.millisecondsSinceEpoch,
        }),
      ]);
      await say(tgOwner, '/bozorlik');
      expect(api.lastText, contains('• Sut 2 l · Muslima'));

      await press(tgOwner, '⬜ Sut 2 l');
      var sut = (await items()).single;
      expect(data(sut)['checked'], isTrue);
      expect(data(sut)['checkedBy'], ownerId.toString());
      expect(sut.createdBy, childId.toString());
      final edit = api.calls.lastWhere((c) => c.$1 == 'editMessageText');
      expect(edit.$2['text'], contains('Olingan (1)'));

      await press(tgOwner, '✅ Sut 2 l');
      sut = (await items()).single;
      expect(data(sut)['checked'], isFalse);

      await press(tgOwner, '⬜ Sut 2 l');
      await press(tgOwner, '🧹 Olinganlarni olib tashlash');
      expect(await items(), isEmpty);
      expect((await items(withDeleted: true)).single.deleted, isTrue);
    });

    test('an item from the app shows its quantity', () async {
      await endpoints.sync.push(as(ownerId), [
        rec('shopping_item', {
          'id': 's-sabzi',
          'name': 'Sariq sabzi',
          'checked': false,
          'checkedBy': '',
          'productId': 'sabzi',
          'quantity': 1.5,
          'unit': 'kg',
          'groupKey': 'sabzavot',
          'createdAt': t0.millisecondsSinceEpoch,
        }),
      ]);
      await say(tgOwner, '/bozorlik');
      expect(api.lastText, contains('• Sariq sabzi 1,5 kg'));
      await press(tgOwner, '⬜ Sariq sabzi 1,5 kg');
      expect(data((await items()).single)['quantity'], 1.5);
    });

    Future<List<Map<String, dynamic>>> entries() async => [
      for (final r in await SyncRecord.db.find(
        sessionBuilder.build(),
        where: (r) => r.kind.equals('entry') & r.deleted.equals(false),
      ))
        jsonDecode(r.data) as Map<String, dynamic>,
    ];

    test('Xarid tugadi turns the ticked items into one food expense with '
        'the typed total, and takes them off the list', () async {
      await say(tgOwner, ShoppingFlow.btnShopping);
      await say(tgOwner, 'sut 2 l, non 3, guruch');
      await press(tgOwner, '📋 Roʻyxat');
      await press(tgOwner, '⬜ Sut 2 l');
      await press(tgOwner, '⬜ Non 3 dona');
      await press(tgOwner, '🏁 Xarid tugadi');
      expect(
        api.lastText,
        contains('Xarid tugadi: Sut 2 l, Non 3 dona (2 ta)'),
      );

      await say(tgOwner, '185000');
      final e = (await entries()).single;
      expect(e['amount'], 185000);
      expect(e['type'], 'expense');
      expect(e['categoryId'], 'c-food');
      expect(e['accountId'], 'card');
      expect(e['note'], 'Sut 2 l, Non 3 dona');
      expect(api.lastText, contains('2 ta narsa roʻyxatdan olib tashlandi'));
      final left = await items();
      expect(left.map((r) => data(r)['name']), ['Guruch']);
      // The trip goes into the history the app shows.
      final trip = (await SyncRecord.db.find(
        sessionBuilder.build(),
        where: (r) => r.kind.equals('shopping_trip'),
      )).single;
      expect(data(trip)['entryId'], e['id']);
      expect(trip.createdBy, ownerId.toString());
      expect(
        (jsonDecode(data(trip)['itemsJson'] as String) as List).map(
          (l) => l['name'],
        ),
        ['Sut', 'Non'],
      );

      // The wait is over: a number is a quick entry again, not a trip.
      await say(tgOwner, '20000 bozor');
      expect(api.lastText, contains('qaysi toifa'));
      expect(await entries(), hasLength(1));
    });

    test(
      'a cheque photo finishes a trip with the cheque total and store',
      () async {
        await say(tgOwner, ShoppingFlow.btnShopping);
        await say(tgOwner, 'kartoshka, tuxum');
        await press(tgOwner, '📋 Roʻyxat');
        await press(tgOwner, '⬜ Kartoshka');
        await press(tgOwner, '⬜ Tuxum');
        await press(tgOwner, '🏁 Xarid tugadi');
        api.files['photo-1'] = chequePhoto(sampleLink);
        await bot.handleUpdate(sessionBuilder.build(), {
          'update_id': updateId++,
          'message': {
            'message_id': updateId,
            'from': {'id': tgOwner, 'is_bot': false, 'first_name': 'Tom'},
            'chat': {'id': tgOwner, 'type': 'private'},
            'photo': [
              {'file_id': 'photo-1', 'width': 900, 'height': 1200},
            ],
          },
        });
        expect(pages.opened, [sampleLink]);
        final e = (await entries()).single;
        expect(e['amount'], 68790);
        expect(e['categoryId'], 'c-food');
        expect(e['note'], 'NAMUNA FOOD: Kartoshka, Tuxum');
        expect(await items(), isEmpty);
        // The trip keeps the cheque's lines with their prices, the store
        // and the total.
        final trip = data(
          (await SyncRecord.db.find(
            sessionBuilder.build(),
            where: (r) => r.kind.equals('shopping_trip'),
          )).single,
        );
        expect(trip['store'], 'NAMUNA FOOD');
        expect(trip['total'], 68790);
        final lines = jsonDecode(trip['itemsJson'] as String) as List;
        expect(
          [for (final l in lines) '${l['name']}|${l['price']}'],
          ['Kartoshka|18990', 'Tuxum|49800'],
        );
      },
    );

    test(
      'a trip waits for a number, and a menu button ends the wait',
      () async {
        await say(tgOwner, ShoppingFlow.btnShopping);
        await say(tgOwner, 'sut');
        await press(tgOwner, '📋 Roʻyxat');
        await press(tgOwner, '⬜ Sut');
        await press(tgOwner, '🏁 Xarid tugadi');
        await say(tgOwner, 'qimmat ekan');
        expect(api.lastText, contains('raqam bilan yozing'));
        await say(tgOwner, TelegramBot.btnBalance);
        await say(tgOwner, '30000 bozor');
        // A quick entry again, not the trip's total.
        expect(api.lastText, contains('qaysi toifa'));
        expect(await entries(), isEmpty);
        expect(await items(), hasLength(1));
      },
    );

    test('a cheque splits a trip into one expense per category, with what '
        'was not on the list kept', () async {
      await endpoints.sync.push(as(ownerId), [
        rec('category', {
          'id': 'c-home',
          'name': 'Uy',
          'kind': 'expense',
          'icon': 'other',
          'color': 0,
          'parentId': null,
        }),
        rec('shopping_group', {'id': 'uy', 'categoryId': 'c-home'}),
      ]);
      pages.text = '''
Savdo cheki/Sotuv
"NAMUNA FOOD" MAS`ULIYATI CHEKLANGAN JAMIYAT
13.11.2026 17:45:00
Kartoshka 3kg\t1\t18,990.00
QQS qiymati\t2034.64
MXIK nomi\tKartoshka
Sovun Dove\t2\t24,000.00
QQS qiymati\t2571.43
MXIK nomi\tSovun
Shokolad Alpen Gold\t1\t15,000.00
QQS qiymati\t1607.14
Jami to'lov\t57,990.00
''';
      await say(tgOwner, ShoppingFlow.btnShopping);
      await say(tgOwner, 'kartoshka, sovun 2');
      await press(tgOwner, '📋 Roʻyxat');
      await press(tgOwner, '⬜ Kartoshka');
      await press(tgOwner, '⬜ Sovun 2 dona');
      await press(tgOwner, '🏁 Xarid tugadi');
      api.files['photo-2'] = chequePhoto(sampleLink);
      await bot.handleUpdate(sessionBuilder.build(), {
        'update_id': updateId++,
        'message': {
          'message_id': updateId,
          'from': {'id': tgOwner, 'is_bot': false, 'first_name': 'Tom'},
          'chat': {'id': tgOwner, 'type': 'private'},
          'photo': [
            {'file_id': 'photo-2', 'width': 900, 'height': 1200},
          ],
        },
      });
      final saved = await entries();
      expect(
        {for (final e in saved) e['categoryId']: (e['amount'], e['note'])},
        {
          'c-food': (
            33990,
            'NAMUNA FOOD: Kartoshka, Shokolad 1 dona',
          ),
          'c-home': (24000, 'NAMUNA FOOD: Sovun 2 dona'),
        },
      );
      expect(
        [
          for (final c in api.calls)
            if (c.$1 == 'sendMessage') c.$2['text'],
        ],
        contains(startsWith('✂️ Xarid 2 ta xarajatga boʻlindi')),
      );
    });

    test('whoever presses Bozordaman hears of items others add, from the '
        'bot or the app, until Bozordan qaytdim', () async {
      await say(tgChild, ShoppingFlow.btnShopping);
      await press(tgChild, '🛍 Bozordaman');
      expect(sentTo(tgChild).last, contains('Siz bozordasiz'));

      await say(tgOwner, ShoppingFlow.btnShopping);
      await say(tgOwner, 'sut 2 l, non 3');
      expect(
        sentTo(tgChild).last,
        '🛒 Tom roʻyxatga qoʻshdi: Sut 2 l, Non 3 dona',
      );
      // The one who added them is not told.
      expect(
        sentTo(tgOwner).where((t) => t.contains('roʻyxatga qoʻshdi')),
        isEmpty,
      );

      await endpoints.sync.push(as(ownerId), [
        rec('shopping_item', {
          'id': 's-tuxum',
          'name': 'Tuxum 10 ta',
          'checked': false,
          'checkedBy': '',
          'createdAt': t0.millisecondsSinceEpoch,
        }),
      ]);
      expect(sentTo(tgChild).last, '🛒 Tom roʻyxatga qoʻshdi: Tuxum 10 ta');

      // What the shopper adds themselves tells nobody who is not shopping.
      final before = sentTo(tgOwner).length;
      await say(tgChild, 'guruch');
      expect(sentTo(tgOwner).length, before);

      // Late at night nothing is sent.
      clock = DateTime.utc(2026, 11, 15, 18); // 23:00 in Tashkent
      final count = sentTo(tgChild).length;
      await say(tgOwner, 'yogʻ');
      expect(sentTo(tgChild).length, count);
      clock = t0;

      await press(tgChild, '📋 Roʻyxat');
      expect(api.lastText, contains('Siz bozordasiz'));
      await press(tgChild, '🏠 Bozordan qaytdim');
      expect(sentTo(tgChild).last, contains('Bozordan qaytdingiz'));
      final after = sentTo(tgChild).length;
      await say(tgOwner, 'piyoz');
      expect(sentTo(tgChild).length, after);
    });
  });
}
