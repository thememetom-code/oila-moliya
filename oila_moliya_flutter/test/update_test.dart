// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oila_moliya/theme.dart';
import 'package:oila_moliya/update/app_update.dart';
import 'package:oila_moliya/update/update_banner.dart';

void main() {
  group('version.json', () {
    test('reads version and build', () {
      final u = AvailableUpdate.parse('{"version":"0.6.0","build":12}')!;
      expect(u.version, '0.6.0');
      expect(u.build, 12);
    });

    test('anything else is ignored', () {
      expect(AvailableUpdate.parse('<html>'), isNull);
      expect(AvailableUpdate.parse('{"version":"0.6.0"}'), isNull);
      expect(AvailableUpdate.parse('[1,2]'), isNull);
    });

    test('only a higher build is newer, and never for a test build', () {
      const u = AvailableUpdate(version: '0.6.0', build: 12);
      expect(u.isNewerThan(11), isTrue);
      expect(u.isNewerThan(12), isFalse);
      expect(u.isNewerThan(13), isFalse);
      expect(u.isNewerThan(0), isFalse);
    });
  });

  group('UpdateChecker', () {
    test('offers a newer build and stays quiet without internet', () async {
      String? body = '{"version":"0.6.0","build":12}';
      final c = UpdateChecker(runningBuild: 9, fetch: () async => body);
      await c.check();
      expect(c.available.value?.version, '0.6.0');

      body = null; // no internet: what was found stays
      await c.check(force: true);
      expect(c.available.value?.build, 12);
    });

    test('a build without a number never asks the server', () async {
      var asked = false;
      final c = UpdateChecker(
        runningBuild: 0,
        fetch: () async {
          asked = true;
          return '{"version":"9.9.9","build":99}';
        },
      );
      await c.check(force: true);
      expect(asked, isFalse);
      expect(c.available.value, isNull);
    });

    test('Keyinroq hides it until a still newer build comes', () async {
      var body = '{"version":"0.6.0","build":12}';
      final c = UpdateChecker(runningBuild: 9, fetch: () async => body);
      await c.check();
      c.dismiss();
      expect(c.available.value, isNull);
      await c.check(force: true);
      expect(c.available.value, isNull);

      body = '{"version":"0.6.1","build":13}';
      await c.check(force: true);
      expect(c.available.value?.version, '0.6.1');
    });

    test('checks at most every few hours unless forced', () async {
      var calls = 0;
      final c = UpdateChecker(
        runningBuild: 9,
        fetch: () async {
          calls++;
          return '{"version":"0.5.0","build":9}';
        },
      );
      await c.check();
      await c.check();
      expect(calls, 1);
      await c.check(force: true);
      expect(calls, 2);
    });
  });

  for (final brightness in Brightness.values) {
    testWidgets('banner shows the version and hides on Keyinroq '
        '(${brightness.name})', (tester) async {
      final c = UpdateChecker(
        runningBuild: 9,
        fetch: () async => '{"version":"0.6.0","build":12}',
      );
      await c.check();
      await tester.pumpWidget(
        MaterialApp(
          theme: buildTheme(brightness),
          home: Scaffold(body: UpdateBanner(checker: c)),
        ),
      );
      expect(find.text('Yangi versiya bor: 0.6.0'), findsOneWidget);
      expect(find.byKey(const Key('update-download')), findsOneWidget);

      await tester.tap(find.byKey(const Key('update-later')));
      await tester.pump();
      expect(find.byKey(const Key('update-banner')), findsNothing);
    });
  }
}
