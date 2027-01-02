import 'dart:js_interop';
import 'dart:js_interop_unsafe';

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:oila_moliya/client.dart';
import 'package:oila_moliya/data/database.dart';
import 'package:oila_moliya/telegram/telegram_web_app.dart';
import 'package:oila_moliya/theme.dart';
import 'package:oila_moliya/ui/mini_app_gate.dart';

/// Runs the Telegram Mini App's web build in Chrome (the build-miniapp job):
/// the browser database opens, and the sign-in screen reads Telegram's
/// details. Screenshots go to build/screenshots.
Future<void> pumpUntil(WidgetTester tester, Finder finder) async {
  for (var i = 0; i < 150; i++) {
    await tester.pump(const Duration(milliseconds: 100));
    if (finder.evaluate().isNotEmpty) return;
  }
  throw TestFailure('Did not appear in 15 seconds: $finder');
}

Widget app(Brightness look) => MaterialApp(
  debugShowCheckedModeBanner: false,
  theme: buildTheme(look),
  home: const MiniAppGate(child: Text('app')),
);

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('the database opens in the browser', (tester) async {
    final db = AppDatabase.onPhone();
    // A new database is filled with the starting accounts and categories.
    final accounts = await tester.runAsync(() => db.select(db.accounts).get());
    expect(accounts, isNotEmpty);
    await tester.runAsync(db.close);
  });

  testWidgets('outside Telegram it says to open it from the bot', (
    tester,
  ) async {
    await initializeClient();
    expect(TelegramWebApp.inTelegram, isFalse);
    await tester.pumpWidget(app(Brightness.light));
    await pumpUntil(tester, find.text('Telegram orqali oching'));
    await binding.convertFlutterSurfaceToImage();
    await tester.pump();
    await binding.takeScreenshot('outside-telegram');
  });

  testWidgets('inside Telegram it reads who opened it and the dark look', (
    tester,
  ) async {
    // What Telegram puts on the page, with made-up details the server
    // cannot check, so the sign-in ends on its "Kirib boʻlmadi" screen.
    final webApp = JSObject()
      ..setProperty('initData'.toJS, 'user=%7B%22id%22%3A1%7D&hash=0'.toJS)
      ..setProperty('colorScheme'.toJS, 'dark'.toJS)
      ..setProperty('ready'.toJS, (() {}).toJS)
      ..setProperty('expand'.toJS, (() {}).toJS)
      ..setProperty('onEvent'.toJS, ((JSAny? a, JSAny? b) {}).toJS);
    globalContext.setProperty(
      'Telegram'.toJS,
      JSObject()..setProperty('WebApp'.toJS, webApp),
    );
    expect(TelegramWebApp.inTelegram, isTrue);
    expect(TelegramWebApp.isDark, isTrue);
    TelegramWebApp.start();
    await tester.pumpWidget(app(Brightness.dark));
    await pumpUntil(tester, find.byKey(const Key('mini-app-failed')));
    await tester.pump();
    await binding.takeScreenshot('from-telegram-dark');
  });
}
