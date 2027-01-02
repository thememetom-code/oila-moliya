import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:oila_moliya_server/src/telegram/mini_app.dart';
import 'package:test/test.dart';

const token = '123456:test-token-for-mini-app-checks-only-xx';

/// Signs [fields] the way Telegram signs a Mini App's initData.
String signed(Map<String, String> fields, {String key = token}) {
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

void main() {
  final now = DateTime.utc(2027, 1, 2, 16);
  final authDate = '${now.millisecondsSinceEpoch ~/ 1000 - 60}';
  final user = jsonEncode({'id': 7001, 'first_name': 'Tom'});

  group('checkInitData', () {
    test('accepts details Telegram signed', () {
      final opener = checkInitData(
        signed({'auth_date': authDate, 'user': user, 'query_id': 'AAA'}),
        token,
        now: now,
      );
      expect(opener?.telegramUserId, 7001);
    });

    test('refuses a changed field', () {
      final good = signed({'auth_date': authDate, 'user': user});
      final changed = good.replaceFirst('7001', '7002');
      expect(checkInitData(changed, token, now: now), isNull);
    });

    test('refuses details signed with another bot key', () {
      final other = signed({
        'auth_date': authDate,
        'user': user,
      }, key: '999:other');
      expect(checkInitData(other, token, now: now), isNull);
    });

    test('refuses old details', () {
      final old = '${now.millisecondsSinceEpoch ~/ 1000 - 25 * 3600}';
      expect(
        checkInitData(
          signed({'auth_date': old, 'user': user}),
          token,
          now: now,
        ),
        isNull,
      );
    });

    test('refuses empty, unsigned or userless details', () {
      expect(checkInitData('', token, now: now), isNull);
      expect(checkInitData('auth_date=1&user=x', token, now: now), isNull);
      expect(
        checkInitData(signed({'auth_date': authDate}), token, now: now),
        isNull,
      );
    });
  });

  group('Mini App files', () {
    late Directory folder;

    setUp(() async {
      folder = await Directory.systemTemp.createTemp('miniapp');
      final build = await Directory('${folder.path}/v1').create();
      await File('${build.path}/index.html').writeAsString('<html></html>');
      await File('${build.path}/main.dart.js').writeAsString('x');
      await File('${build.path}/main.dart.js.map').writeAsString('{}');
      await File('${folder.path}/secret.txt').writeAsString('no');
      await Link('${folder.path}/current').create('v1');
    });

    tearDown(() => folder.delete(recursive: true));

    test('finds files inside the current build only', () async {
      expect(miniAppReady(folder.path), isTrue);
      final index = await findMiniAppFile(folder.path, '/ilova/');
      expect(index?.file.path, endsWith('/index.html'));
      expect((await findMiniAppFile(folder.path, '/ilova'))?.redirect, isTrue);
      expect(
        (await findMiniAppFile(folder.path, '/ilova/main.dart.js'))?.file.path,
        endsWith('main.dart.js'),
      );
      expect(
        await findMiniAppFile(folder.path, '/ilova/../secret.txt'),
        isNull,
      );
      expect(await findMiniAppFile(folder.path, '/ilova/%2e%2e/x'), isNull);
      expect(await findMiniAppFile(folder.path, '/ilova/.hidden'), isNull);
      expect(
        await findMiniAppFile(folder.path, '/ilova/main.dart.js.map'),
        isNull,
      );
      expect(await findMiniAppFile(folder.path, '/ilova/nope.js'), isNull);
    });

    test('nothing is served before a build is there', () async {
      final empty = await Directory.systemTemp.createTemp('miniapp-empty');
      expect(miniAppReady(empty.path), isFalse);
      expect(await findMiniAppFile(empty.path, '/ilova/'), isNull);
      await empty.delete();
    });

    test('wasm and scripts get their own content types', () {
      expect(mimeTypeFor('a.wasm').$1.toHeaderValue(), 'application/wasm');
      expect(mimeTypeFor('main.dart.js').$1.toHeaderValue(), 'text/javascript');
    });
  });
}
