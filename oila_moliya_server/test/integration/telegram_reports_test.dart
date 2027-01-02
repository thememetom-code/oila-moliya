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
  withServerpod('Given a family with money in it, asking the bot', (
    sessionBuilder,
    endpoints,
  ) {
    final ownerId = const Uuid().v4obj();
    final childId = const Uuid().v4obj();
    const tgOwner = 9001, tgChild = 9002;
    final t0 = DateTime.utc(2027, 1, 15, 7); // 12:00 in Tashkent
    final today = DateTime.utc(2027, 1, 14, 19).millisecondsSinceEpoch;
    final lastMonth = DateTime.utc(2026, 12, 9, 19).millisecondsSinceEpoch;

    TestSessionBuilder as(UuidValue id) => sessionBuilder.copyWith(
      authentication: AuthenticationOverride.authenticationInfo(
        id.toString(),
        {},
      ),
    );

    late FakeApi api;
    late TelegramBot bot;
    var updateId = 500;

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

    SyncChange rec(String kind, Map<String, dynamic> data) => SyncChange(
      kind: kind,
      recordId: data['id'] as String,
      data: jsonEncode(data),
      deleted: false,
      updatedAt: t0,
    );

    Map<String, dynamic> entry(
      String id,
      String type,
      int amount,
      String account, {
      String? cat,
      String cur = 'uzs',
      String? to,
      String? debtId,
      int? date,
    }) => {
      'id': id,
      'type': type,
      'amount': amount,
      'currencyId': cur,
      'accountId': account,
      'categoryId': cat,
      'toAccountId': to,
      'toAmount': to == null ? null : amount,
      'debtId': debtId,
      'date': date ?? today,
      'note': '',
    };

    Future<void> link(UuidValue user, int tg) async {
      final code = await endpoints.telegram.newLinkCode(as(user));
      await say(tg, '/start ${code.code}');
    }

    setUp(() async {
      api = FakeApi();
      bot = TelegramBot(api, clock: () => t0)..username = 'oila_test_bot';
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
        rec('currency', {
          'id': 'usd',
          'code': 'USD',
          'name': 'dollar',
          'symbol': r'$',
          'decimals': 2,
        }),
        rec('rate', {
          'id': 'usd:2027-01',
          'currencyId': 'usd',
          'month': '2027-01',
          'rate': '12800',
          'baseCurrencyId': 'uzs',
        }),
        for (final (id, name, type, cur, open) in [
          ('cash', 'Naqd pul', 'cash', 'uzs', 1000000),
          ('card', 'Humo karta', 'card', 'uzs', 0),
          ('dollar', 'Dollar', 'cash', 'usd', 10000),
        ])
          rec('account', {
            'id': id,
            'name': name,
            'type': type,
            'currencyId': cur,
            'openingBalance': open,
            'ownerUserId': null,
          }),
        for (final (id, name, kind, icon, parent) in [
          ('c-food', 'Oziq-ovqat', 'expense', 'food', null),
          ('c-market', 'Bozor', 'expense', 'market', null),
          ('c-trans', 'Transport', 'expense', 'transport', null),
          ('c-taxi', 'Taksi', 'expense', 'transport', 'c-trans'),
          ('c-salary', 'Ish haqi', 'income', 'salary', null),
        ])
          rec('category', {
            'id': id,
            'name': name,
            'kind': kind,
            'icon': icon,
            'color': 0,
            'parentId': parent,
          }),
        rec('budget', {
          'id': 'b1',
          'categoryId': 'c-market',
          'month': '2026-12',
          'amount': 100000,
          'currencyId': 'uzs',
        }),
        rec('debt', {
          'id': 'd1',
          'direction': 'lent',
          'personName': 'Ali',
          'amount': 200000,
          'currencyId': 'uzs',
          'date': lastMonth,
          'dueDate': DateTime.utc(2027, 1, 19, 19).millisecondsSinceEpoch,
        }),
        rec('entry', entry('e1', 'expense', 120000, 'cash', cat: 'c-market')),
        rec('entry', entry('e2', 'expense', 30000, 'cash', cat: 'c-taxi')),
        rec('entry', entry('e3', 'income', 3000000, 'card', cat: 'c-salary')),
        rec('entry', entry('e4', 'transfer', 100000, 'card', to: 'cash')),
        rec(
          'entry',
          entry('e5', 'expense', 1000, 'dollar', cat: 'c-food', cur: 'usd'),
        ),
        rec(
          'entry',
          entry('e6', 'debtOut', 200000, 'cash', debtId: 'd1', date: lastMonth),
        ),
        rec('entry', entry('e7', 'debtIn', 50000, 'cash', debtId: 'd1')),
        rec(
          'entry',
          entry(
            'e8',
            'expense',
            40000,
            'cash',
            cat: 'c-market',
            date: lastMonth,
          ),
        ),
      ]);
      await link(ownerId, tgOwner);
    });

    tearDown(() => TelegramBot.instance = null);

    test('Balans shows each account and the totals, debts apart', () async {
      await say(tgOwner, '💰 Balans');
      final t = api.lastText;
      // cash: 1 000 000 - 120 000 - 30 000 + 100 000 - 200 000 + 50 000 - 40 000
      expect(t, contains('Naqd pul: 760\u00A0000\u00A0soʻm'));
      expect(t, contains('Humo karta: 2\u00A0900\u00A0000\u00A0soʻm'));
      expect(t, contains('Dollar: 90,00\u00A0\$'));
      expect(
        t,
        contains('Jami: 3\u00A0660\u00A0000\u00A0soʻm · 90,00\u00A0\$'),
      );
      expect(t, contains('Sizga qarzdorlar: 150\u00A0000\u00A0soʻm'));
    });

    test('Bugun adds up today, dollars at the month\'s rate', () async {
      await say(tgOwner, '📅 Bugun');
      final t = api.lastText;
      // 120 000 + 30 000 + 10 dollars at 12 800
      expect(t, contains('Xarajat: 278\u00A0000\u00A0soʻm'));
      expect(t, contains('Kirim: 3\u00A0000\u00A0000\u00A0soʻm'));
      expect(t, contains('Oziq-ovqat'));
      await press(tgOwner, 'Oʻtgan oy');
      expect(api.lastText, contains('Dekabr 2026'));
      expect(api.lastText, contains('Xarajat: 40\u00A0000\u00A0soʻm'));
    });

    test('a typed question about one category', () async {
      await say(tgOwner, 'shu oy transport');
      expect(api.lastText, contains('Transport · Yanvar 2027'));
      expect(api.lastText, contains('Jami: 30\u00A0000\u00A0soʻm'));
      await say(tgOwner, 'bozor dekabr');
      expect(api.lastText, contains('Jami: 40\u00A0000\u00A0soʻm'));
    });

    test('Byudjet carries last month\'s limit and shows it is over', () async {
      await say(tgOwner, '🎯 Byudjet');
      expect(api.lastText, contains('Bozor'));
      expect(api.lastText, contains('oshdi 20\u00A0000\u00A0soʻm'));
    });

    test('Qarzlar lists what is left and the due day', () async {
      await say(tgOwner, '🤝 Qarzlar');
      expect(
        api.lastText,
        contains('Ali sizga qarzdor: 150\u00A0000\u00A0soʻm'),
      );
      expect(api.lastText, contains('5 kun qoldi'));
    });

    test('Hisobot sends two chart pictures', () async {
      await say(tgOwner, '📊 Hisobot');
      final photos = [
        for (final c in api.calls)
          if (c.$1 == 'sendPhoto') c,
      ];
      expect(photos, hasLength(2));
      expect(photos.first.$2['bytes'] as int, greaterThan(1000));
    });

    test('a child sees only what they made themselves', () async {
      await link(childId, tgChild);
      await say(tgChild, '📅 Bugun');
      expect(api.lastText, contains('faqat oʻz yozuvlaringiz'));
      expect(api.lastText, contains('Bu davrda yozuv yoʻq'));
      await say(tgChild, '💰 Balans');
      expect(api.lastText, contains('koʻrinadigan hisob yoʻq'));
      await say(tgChild, '🤝 Qarzlar');
      expect(api.lastText, contains('Ochiq qarzlar yoʻq'));
    });
  });
}
