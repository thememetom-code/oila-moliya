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
  withServerpod('Given a linked family member adding entries in Telegram', (
    sessionBuilder,
    endpoints,
  ) {
    final ownerId = const Uuid().v4obj();
    final childId = const Uuid().v4obj();
    const tgOwner = 8001, tgChild = 8002, tgIphone = 8003;
    final t0 = DateTime.utc(2027, 1, 2, 4); // 09:00 in Tashkent
    // Entries keep the day: midnight in Tashkent.
    final today = DateTime.utc(2027, 1, 1, 19).millisecondsSinceEpoch;
    final yesterday = DateTime.utc(2026, 12, 31, 19).millisecondsSinceEpoch;

    TestSessionBuilder as(UuidValue id) => sessionBuilder.copyWith(
      authentication: AuthenticationOverride.authenticationInfo(
        id.toString(),
        {},
      ),
    );

    late FakeApi api;
    late TelegramBot bot;
    var updateId = 100;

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

    Future<List<Map<String, dynamic>>> entries({bool deleted = false}) async {
      final rows = await SyncRecord.db.find(
        sessionBuilder.build(),
        where: (r) => r.kind.equals('entry') & r.deleted.equals(deleted),
        orderBy: (r) => r.seq,
      );
      return [for (final r in rows) jsonDecode(r.data) as Map<String, dynamic>];
    }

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
        for (final (id, name, type, cur) in [
          ('cash', 'Naqd pul', 'cash', 'uzs'),
          ('card', 'Humo karta', 'card', 'uzs'),
          ('dollar', 'Dollar', 'cash', 'usd'),
        ])
          rec('account', {
            'id': id,
            'name': name,
            'type': type,
            'currencyId': cur,
            'openingBalance': 0,
            'ownerUserId': null,
          }),
        for (final (id, name, kind, icon, parent) in [
          ('c-food', 'Oziq-ovqat', 'expense', 'food', null),
          ('c-market', 'Bozor', 'expense', 'market', null),
          ('c-trans', 'Transport', 'expense', 'transport', null),
          ('c-school', 'Maktab', 'expense', 'school', null),
          ('c-rep', 'Repetitor', 'expense', 'school', 'c-school'),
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
      ]);
      await link(ownerId, tgOwner);
    });

    tearDown(() => TelegramBot.instance = null);

    test(
      'the first quick entry asks the account once, then remembers it',
      () async {
        await say(tgOwner, '50000 bozor');
        expect(api.lastText, contains('Qaysi hisobga'));
        await press(tgOwner, 'Humo karta');
        expect(api.lastText, contains('Saqlandi'));
        expect(api.lastText, contains('50\u00A0000\u00A0soʻm'));
        var all = await entries();
        expect(all.single['accountId'], 'card');
        expect(all.single['categoryId'], 'c-market');
        expect(all.single['source'], 'telegram');

        await say(tgOwner, '25k taksi kecha');
        all = await entries();
        expect(all.last['accountId'], 'card');
        expect(all.last['categoryId'], 'c-trans');
        expect(all.last['amount'], 25000);
        expect(all.last['date'], yesterday);
        expect(all.first['date'], today);
        expect(api.lastText, contains('Kecha'));
      },
    );

    test('income, subcategories and naming the account in the text', () async {
      await say(tgOwner, '+3 mln maosh naqd');
      await say(tgOwner, 'repetitor 300000 karta');
      final all = await entries();
      expect(all[0]['type'], 'income');
      expect(all[0]['categoryId'], 'c-salary');
      expect(all[0]['accountId'], 'cash');
      expect(all[0]['amount'], 3000000);
      expect(all[1]['categoryId'], 'c-rep');
      expect(all[1]['accountId'], 'card');
      expect(api.lastText, contains('Maktab › Repetitor'));
    });

    test('an unknown word asks the category once and learns it', () async {
      await say(tgOwner, r'$20 kiyim');
      expect(api.lastText, contains('«kiyim» qaysi toifa?'));
      await press(tgOwner, 'Oziq-ovqat');
      var all = await entries();
      expect(all.single['accountId'], 'dollar');
      expect(all.single['amount'], 2000);
      expect(all.single['categoryId'], 'c-food');
      await say(tgOwner, r'$5 kiyim');
      all = await entries();
      expect(all.last['categoryId'], 'c-food');
      expect(all.last['amount'], 500);
    });

    test('the buttons under an entry change it or take it back', () async {
      await say(tgOwner, '40000 bozor naqd');
      await press(tgOwner, '📂 Toifa');
      await press(tgOwner, 'Oziq-ovqat');
      expect((await entries()).single['categoryId'], 'c-food');
      expect(api.lastText, contains('Oʻzgartirildi'));

      await press(tgOwner, '📅 Sana');
      await press(tgOwner, 'Kecha');
      expect((await entries()).single['date'], yesterday);

      await press(tgOwner, '📝 Izoh');
      await say(tgOwner, 'shanba bozori');
      expect((await entries()).single['note'], 'shanba bozori');

      await press(tgOwner, '↩️ Bekor qilish');
      expect(await entries(), isEmpty);
      expect((await entries(deleted: true)), hasLength(1));
      expect(api.lastText, contains('Bekor qilindi'));
    });

    test('a transfer between two accounts', () async {
      await say(tgOwner, 'naqd > karta 100000');
      final t = (await entries()).single;
      expect(t['type'], 'transfer');
      expect(t['accountId'], 'cash');
      expect(t['toAccountId'], 'card');
      expect(t['toAmount'], 100000);
    });

    test('step by step with the Qoʻshish button', () async {
      await say(tgOwner, TelegramBot.btnAdd);
      await press(tgOwner, '💸 Xarajat');
      await press(tgOwner, 'Naqd pul');
      await press(tgOwner, 'Maktab');
      await press(tgOwner, 'Umumiy');
      expect(api.lastText, contains('Summani yozing'));
      await say(tgOwner, '70000 daftar');
      final e = (await entries()).single;
      expect(e['categoryId'], 'c-school');
      expect(e['amount'], 70000);
      expect(e['note'], 'daftar');
    });

    test('/oxirgi lists my entries and opens one', () async {
      await say(tgOwner, '10000 bozor naqd');
      await say(tgOwner, '20000 taksi naqd');
      await say(tgOwner, '/oxirgi');
      expect(api.lastText, contains('1. 20\u00A0000\u00A0soʻm · Transport'));
      await press(tgOwner, '2');
      expect(api.lastText, contains('Bozor'));
    });

    test('a child with no shared accounts cannot add', () async {
      await link(childId, tgChild);
      await say(tgChild, '5000 non');
      expect(api.lastText, contains('ruxsati yoʻq'));
      expect(await entries(), isEmpty);
    });

    test(
      'an Admin adds a Telegram-only member, who links with the code',
      () async {
        final s = await endpoints.telegram.addTelegramMember(
          as(ownerId),
          'Soliha',
        );
        expect(s.code, matches(RegExp(r'^\d{6}$')));
        final fam = await endpoints.family.mine(as(ownerId));
        final soliha = fam!.members.firstWhere(
          (m) => m.displayName == 'Soliha',
        );
        expect(soliha.telegramOnly, isTrue);
        expect(soliha.preset, 'child');
        await say(tgIphone, '/start ${s.code}');
        expect(api.lastText, contains('Soliha'));
        final again = await endpoints.telegram.memberLinkCode(
          as(ownerId),
          soliha.id!,
        );
        expect(again.linked, isTrue);
        // A child cannot add Telegram members.
        expect(
          () => endpoints.telegram.addTelegramMember(as(childId), 'X'),
          throwsA(isA<FamilyException>()),
        );
      },
    );
  });
}
