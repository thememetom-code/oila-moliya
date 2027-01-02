import 'package:oila_moliya_server/src/generated/protocol.dart';
import 'package:oila_moliya_server/src/telegram/telegram_api.dart';
import 'package:oila_moliya_server/src/telegram/telegram_bot.dart';
import 'package:oila_moliya_server/src/telegram/telegram_server.dart';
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
    return true;
  }

  List<String> textsTo(int chatId) => [
    for (final (m, p) in calls)
      if (m == 'sendMessage' && p['chat_id'] == chatId) p['text'] as String,
  ];
}

void main() {
  withServerpod('Given the Telegram bot and a family of two', (
    sessionBuilder,
    endpoints,
  ) {
    final ownerId = const Uuid().v4obj();
    final childId = const Uuid().v4obj();
    const tgOwner = 7001, tgChild = 7002, tgStranger = 7003;

    TestSessionBuilder as(UuidValue id) => sessionBuilder.copyWith(
      authentication: AuthenticationOverride.authenticationInfo(
        id.toString(),
        {},
      ),
    );

    late FakeApi api;
    late TelegramBot bot;
    var now = DateTime.utc(2027, 1, 2, 9);
    var updateId = 1;

    Map<String, dynamic> msg(
      int tgUser,
      String text, {
      String type = 'private',
    }) => {
      'update_id': updateId++,
      'message': {
        'message_id': updateId,
        'from': {'id': tgUser, 'is_bot': false, 'first_name': 'Tom'},
        'chat': {'id': type == 'private' ? tgUser : -100, 'type': type},
        'text': text,
      },
    };

    Future<void> send(int tgUser, String text) =>
        bot.handleUpdate(sessionBuilder.build(), msg(tgUser, text));

    setUp(() async {
      api = FakeApi();
      now = DateTime.utc(2027, 1, 2, 9);
      bot = TelegramBot(api, clock: () => now)..username = 'oila_test_bot';
      TelegramBot.instance = bot;
      final owner = await endpoints.family.create(
        as(ownerId),
        'Karimovlar',
        'Tom',
        'uzs',
      );
      await endpoints.family.join(as(childId), owner.inviteCode!, 'Muslima');
    });

    tearDown(() => TelegramBot.instance = null);

    test('a code from the app links the Telegram account once', () async {
      final state = await endpoints.telegram.newLinkCode(as(ownerId));
      expect(state.code, matches(RegExp(r'^\d{6}$')));
      expect(state.botUsername, 'oila_test_bot');

      await send(tgOwner, '/start ${state.code}');
      expect(api.textsTo(tgOwner).last, contains('Ulandi'));
      expect(api.textsTo(tgOwner).last, contains('Tom'));
      final after = await endpoints.telegram.status(as(ownerId));
      expect(after.linked, isTrue);
      expect(after.telegramName, 'Tom');

      // The same code does not work a second time.
      await send(tgStranger, '/start ${state.code}');
      expect(api.textsTo(tgStranger).last, contains('notoʻgʻri'));
    });

    test('a bare 6-digit message is taken as the code', () async {
      final state = await endpoints.telegram.newLinkCode(as(childId));
      await send(tgChild, state.code!);
      expect(api.textsTo(tgChild).last, contains('Muslima'));
    });

    test('an expired code is refused', () async {
      final state = await endpoints.telegram.newLinkCode(as(ownerId));
      now = now.add(const Duration(minutes: 11));
      await send(tgOwner, '/start ${state.code}');
      expect(api.textsTo(tgOwner).last, contains('muddati oʻtgan'));
      expect((await endpoints.telegram.status(as(ownerId))).linked, isFalse);
    });

    test('five wrong codes lock linking for an hour', () async {
      for (var i = 0; i < 5; i++) {
        await send(tgStranger, '/start 00000$i');
      }
      final good = await endpoints.telegram.newLinkCode(as(ownerId));
      await send(tgStranger, '/start ${good.code}');
      expect(api.textsTo(tgStranger).last, contains('Bir soatdan keyin'));
      now = now.add(const Duration(hours: 1, minutes: 1));
      final fresh = await endpoints.telegram.newLinkCode(as(ownerId));
      await send(tgStranger, '/start ${fresh.code}');
      expect(api.textsTo(tgStranger).last, contains('Ulandi'));
    });

    test('someone not linked gets only the how-to-link text', () async {
      await send(tgStranger, '💰 Balans');
      expect(api.textsTo(tgStranger).single, contains('Ulash uchun'));
    });

    test('a linked person gets the menu, and /chiqish unlinks', () async {
      final state = await endpoints.telegram.newLinkCode(as(ownerId));
      await send(tgOwner, '/start ${state.code}');
      await send(tgOwner, TelegramBot.btnBalance);
      expect(api.textsTo(tgOwner).last, contains('hisob yoʻq'));
      await send(tgOwner, '/chiqish');
      expect((await endpoints.telegram.status(as(ownerId))).linked, isFalse);
      await send(tgOwner, TelegramBot.btnBalance);
      expect(api.textsTo(tgOwner).last, contains('Ulash uchun'));
    });

    test('unlinking in the app stops the bot and tells the chat', () async {
      final state = await endpoints.telegram.newLinkCode(as(ownerId));
      await send(tgOwner, '/start ${state.code}');
      await endpoints.telegram.unlink(as(ownerId));
      expect(api.textsTo(tgOwner).last, contains('uzildi'));
      expect((await endpoints.telegram.status(as(ownerId))).linked, isFalse);
    });

    test('a member taken out of the family loses the link', () async {
      final state = await endpoints.telegram.newLinkCode(as(childId));
      await send(tgChild, '/start ${state.code}');
      final fam = await endpoints.family.mine(as(ownerId));
      final child = fam!.members.firstWhere((m) => m.userId == childId);
      await endpoints.family.removeMember(as(ownerId), child.id!);
      await send(tgChild, TelegramBot.btnBalance);
      expect(api.textsTo(tgChild).last, contains('Ulash uchun'));
    });

    test('one Telegram account cannot act as two members', () async {
      final a = await endpoints.telegram.newLinkCode(as(ownerId));
      await send(tgOwner, '/start ${a.code}');
      final b = await endpoints.telegram.newLinkCode(as(childId));
      await send(tgOwner, '/start ${b.code}');
      expect(api.textsTo(tgOwner).last, contains('boshqa aʼzosiga'));
      expect((await endpoints.telegram.status(as(childId))).linked, isFalse);
    });

    test('the bot leaves groups', () async {
      await bot.handleUpdate(
        sessionBuilder.build(),
        msg(tgOwner, '/start', type: 'group'),
      );
      expect(api.calls.single.$1, 'leaveChat');
    });

    test('the same update sent twice is handled once', () async {
      final u = msg(tgStranger, 'salom');
      await bot.handleUpdate(sessionBuilder.build(), u);
      await bot.handleUpdate(sessionBuilder.build(), u);
      expect(api.textsTo(tgStranger), hasLength(1));
    });

    test('someone outside any family cannot get a code', () async {
      final stranger = const Uuid().v4obj();
      expect(
        () => endpoints.telegram.newLinkCode(as(stranger)),
        throwsA(isA<FamilyException>()),
      );
    });
  });

  group('The webhook', () {
    final bot = TelegramBot(FakeApi());
    const secret = 'abcdefghijklmnopqrstuvwxyz123456';

    Future<int?> answer(String path, {String? token, String body = '{}'}) =>
        answerWebhook(
          bot: bot,
          secret: secret,
          newSession: () => throw StateError('no session in this test'),
          path: path,
          isPost: true,
          token: token,
          readBody: () async => body,
        );

    test('refuses a request without the right secret header', () async {
      expect(await answer(telegramWebhookPath), 403);
      expect(await answer(telegramWebhookPath, token: 'x' * 32), 403);
    });

    test('leaves every other address to the endpoints', () async {
      expect(await answer('/status/check'), isNull);
    });

    test('accepts a request with the secret', () async {
      expect(await answer(telegramWebhookPath, token: secret, body: '[]'), 200);
      expect(await answer(telegramWebhookPath, token: secret, body: '{x'), 400);
    });

    test('refuses everything when the server has no secret', () async {
      final r = await answerWebhook(
        bot: bot,
        secret: null,
        newSession: () => throw StateError('no session'),
        path: telegramWebhookPath,
        isPost: true,
        token: '',
        readBody: () async => '{}',
      );
      expect(r, 403);
    });
  });
}
