import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:oila_moliya_server/src/cheque/cheque_endpoint.dart';
import 'package:oila_moliya_server/src/cheque/cheque_page.dart';
import 'package:oila_moliya_server/src/cheque/cheque_text.dart';
import 'package:oila_moliya_server/src/generated/protocol.dart';
import 'package:oila_moliya_server/src/telegram/mini_app.dart';
import 'package:oila_moliya_server/src/telegram/telegram_bot.dart';
import 'package:serverpod/serverpod.dart';
import 'package:serverpod_auth_idp_server/core.dart';
import 'package:test/test.dart';

import 'telegram_bot_test.dart' show FakeApi;
import 'test_tools/serverpod_test_tools.dart';

const token = '123456:test-token-for-mini-app-sign-in-only-xx';

String initDataFor(int tgUser, {String key = token}) {
  final fields = {
    'auth_date': '${DateTime.now().millisecondsSinceEpoch ~/ 1000}',
    'user': jsonEncode({'id': tgUser, 'first_name': 'Tom'}),
  };
  final check = (fields.keys.toList()..sort())
      .map((k) => '$k=${fields[k]}')
      .join('\n');
  final secret = Hmac(
    sha256,
    utf8.encode('WebAppData'),
  ).convert(utf8.encode(key)).bytes;
  final hash = Hmac(sha256, secret).convert(utf8.encode(check)).toString();
  return Uri(queryParameters: {...fields, 'hash': hash}).query;
}

/// Stands in for the tax site.
class FakePages implements ChequePages {
  final asked = <String>[];

  @override
  Future<String?> read(ChequeQr qr) async {
    asked.add(qr.url);
    return 'Chek\nJami to\'lov: 45 000,00\n';
  }
}

const chequeLink =
    'https://ofd.soliq.uz/epi?t=EZ000000000102&r=1234&c=20270102101500&s=998877';

void main() {
  withServerpod('Given the Mini App and a linked family', (
    sessionBuilder,
    endpoints,
  ) {
    final ownerId = const Uuid().v4obj();
    const tgOwner = 7101, tgStranger = 7103, tgOnly = 7104;

    TestSessionBuilder as(UuidValue id) => sessionBuilder.copyWith(
      authentication: AuthenticationOverride.authenticationInfo(
        id.toString(),
        {},
      ),
    );

    late FakeApi api;
    late TelegramBot bot;
    var updateId = 1;

    Future<void> send(int tgUser, String text) => bot.handleUpdate(
      sessionBuilder.build(),
      {
        'update_id': updateId++,
        'message': {
          'message_id': updateId,
          'from': {'id': tgUser, 'is_bot': false, 'first_name': 'Tom'},
          'chat': {'id': tgUser, 'type': 'private'},
          'text': text,
        },
      },
    );

    setUpAll(() {
      try {
        AuthServices.instance;
      } on StateError {
        // Test keys only; the real server reads its own from passwords.
        AuthServices.set(
          tokenManagerBuilders: [
            JwtConfig(
              refreshTokenHashPepper: 'test-pepper-for-mini-app-tests-0123',
              algorithm: JwtAlgorithm.hmacSha512(
                SecretKey('test-key-for-mini-app-tests-0123456789abcdef'),
              ),
            ),
          ],
        );
      }
    });

    setUp(() async {
      api = FakeApi();
      bot = TelegramBot(api)..username = 'oila_test_bot';
      TelegramBot.instance = bot;
      MiniApp.botToken = token;
      // Signs in through the Mini App's own calls, not as a test user.
      await endpoints.family.create(as(ownerId), 'Karimovlar', 'Tom', 'uzs');
      final code = await endpoints.telegram.newLinkCode(as(ownerId));
      await send(tgOwner, '/start ${code.code}');
    });

    tearDown(() {
      TelegramBot.instance = null;
      MiniApp.botToken = null;
    });

    test('a linked member is signed in as themself', () async {
      await AuthUser.db.insertRow(
        sessionBuilder.build(),
        AuthUser(id: ownerId, scopeNames: const {}),
      );
      final success = await endpoints.miniApp.signIn(
        sessionBuilder,
        initDataFor(tgOwner),
      );
      expect(success.authUserId, ownerId);
      expect(success.token, isNotEmpty);
      expect(
        await endpoints.miniApp.sameUser(as(ownerId), initDataFor(tgOwner)),
        isTrue,
      );
    });

    test('an unlinked Telegram account is refused', () async {
      await expectLater(
        endpoints.miniApp.signIn(sessionBuilder, initDataFor(tgStranger)),
        throwsA(
          isA<FamilyException>().having(
            (e) => e.reason,
            'reason',
            'not_linked',
          ),
        ),
      );
      expect(
        await endpoints.miniApp.sameUser(as(ownerId), initDataFor(tgStranger)),
        isFalse,
      );
    });

    test('details not signed with the bot key are refused', () async {
      await expectLater(
        endpoints.miniApp.signIn(
          sessionBuilder,
          initDataFor(tgOwner, key: '1:someone-else'),
        ),
        throwsA(
          isA<FamilyException>().having(
            (e) => e.reason,
            'reason',
            'bad_telegram',
          ),
        ),
      );
    });

    test('a Telegram-only member gets a sign-in of their own', () async {
      final added = await endpoints.telegram.addTelegramMember(
        as(ownerId),
        'Buvi',
      );
      await send(tgOnly, '/start ${added.code}');
      final member = await FamilyMember.db.findFirstRow(
        sessionBuilder.build(),
        where: (m) => m.telegramOnly.equals(true),
      );
      final success = await endpoints.miniApp.signIn(
        sessionBuilder,
        initDataFor(tgOnly),
      );
      expect(success.authUserId, member!.userId);
      // Twice works too: the sign-in made the first time is reused.
      final again = await endpoints.miniApp.signIn(
        sessionBuilder,
        initDataFor(tgOnly),
      );
      expect(again.authUserId, member.userId);
    });

    test('a Child and a Telegram-only member see only what the app shows '
        'them', () async {
      final t0 = DateTime.utc(2027, 1, 2, 10);
      SyncChange rec(String kind, Map<String, dynamic> data) => SyncChange(
        kind: kind,
        recordId: data['id'] as String,
        data: jsonEncode(data),
        deleted: false,
        updatedAt: t0,
      );
      final pushed = await endpoints.sync.push(as(ownerId), [
        rec('currency', {
          'id': 'uzs',
          'code': 'UZS',
          'name': 'soʻm',
          'symbol': 'soʻm',
          'decimals': 0,
        }),
        rec('account', {
          'id': 'acc-shared',
          'name': 'Naqd',
          'type': 'cash',
          'currencyId': 'uzs',
          'openingBalance': 0,
          'ownerUserId': null,
        }),
        rec('entry', {
          'id': 'e-1',
          'type': 'expense',
          'amount': 5000,
          'currencyId': 'uzs',
          'accountId': 'acc-shared',
          'categoryId': null,
          'toAccountId': null,
          'toAmount': null,
          'note': '',
        }),
      ]);
      expect(pushed.rejected, isEmpty);

      // A Child who joined with the family code and linked Telegram.
      final childId = const Uuid().v4obj();
      final family = await endpoints.family.mine(as(ownerId));
      await endpoints.family.join(as(childId), family!.inviteCode!, 'Muslima');
      await AuthUser.db.insertRow(
        sessionBuilder.build(),
        AuthUser(id: childId, scopeNames: const {}),
      );
      final code = await endpoints.telegram.newLinkCode(as(childId));
      await send(7105, '/start ${code.code}');
      final child = await endpoints.miniApp.signIn(
        sessionBuilder,
        initDataFor(7105),
      );
      expect(child.authUserId, childId);

      // A Telegram-only member, who starts as a Child too.
      final added = await endpoints.telegram.addTelegramMember(
        as(ownerId),
        'Buvi',
      );
      await send(tgOnly, '/start ${added.code}');
      final only = await endpoints.miniApp.signIn(
        sessionBuilder,
        initDataFor(tgOnly),
      );

      for (final id in [child.authUserId, only.authUserId]) {
        final state = await endpoints.sync.pull(as(id), 0, 0);
        expect(state.state.me.preset, 'child');
        final r = await endpoints.sync.pull(
          as(id),
          0,
          state.state.me.permissionsVersion,
        );
        final ids = r.records.map((c) => c.recordId).toSet();
        expect(ids, contains('uzs'));
        expect(ids, isNot(contains('acc-shared')));
        expect(ids, isNot(contains('e-1')));
      }
      // The owner still sees everything.
      final ownerState = await endpoints.sync.pull(as(ownerId), 0, 0);
      final all = await endpoints.sync.pull(
        as(ownerId),
        0,
        ownerState.state.me.permissionsVersion,
      );
      expect(
        all.records.map((c) => c.recordId),
        containsAll(['acc-shared', 'e-1']),
      );
    });

    test('the Mini App has the server read a cheque page', () async {
      final pages = FakePages();
      final before = chequePages;
      chequePages = pages;
      addTearDown(() => chequePages = before);
      final text = await endpoints.cheque.pageText(as(ownerId), chequeLink);
      expect(text, contains('Jami'));
      expect(pages.asked.single, startsWith('https://ofd.soliq.uz/'));
      // Anything but a tax cheque's code is not opened.
      expect(
        await endpoints.cheque.pageText(as(ownerId), 'https://example.com/x'),
        isNull,
      );
      expect(pages.asked, hasLength(1));
    });

    test('the menu button follows whether the Mini App is there', () async {
      var ready = false;
      final menu = MenuButton(
        api,
        'https://pul.example/ilova/',
        ready: () => ready,
      );
      await menu.refresh();
      await menu.refresh();
      ready = true;
      await menu.refresh();
      final calls = [
        for (final (m, p) in api.calls)
          if (m == 'setChatMenuButton') p['menu_button'] as Map,
      ];
      expect(calls.map((c) => c['type']), ['commands', 'web_app']);
      expect(calls.last['text'], 'Ilova');
    });
  });
}
