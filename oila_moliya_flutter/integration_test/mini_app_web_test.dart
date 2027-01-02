import 'dart:js_interop';
import 'dart:js_interop_unsafe';

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:oila_moliya/client.dart';
import 'package:oila_moliya/data/database.dart';
import 'package:oila_moliya/main.dart';
import 'package:oila_moliya/telegram/telegram_web_app.dart';
import 'package:oila_moliya/theme.dart';
import 'package:oila_moliya/ui/mini_app_gate.dart';
import 'package:oila_moliya/ui/shell.dart';

/// Runs the Telegram Mini App's web build in Chrome (the build-miniapp job):
/// the browser database opens, and the sign-in screen reads Telegram's
/// details.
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
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  // The screens talk to the server through the one client, as in the app.
  setUpAll(initializeClient);

  testWidgets('the database opens in the browser', (tester) async {
    final db = AppDatabase.onPhone();
    // A new database is filled with the starting accounts and categories.
    final accounts = await tester.runAsync(() => db.select(db.accounts).get());
    expect(accounts, isNotEmpty);
    await tester.runAsync(db.close);
  });

  testWidgets('every tab and menu screen opens, and an entry is saved', (
    tester,
  ) async {
    Intl.defaultLocale = 'uz';
    await initializeDateFormatting('uz');
    final db = AppDatabase.onPhone();
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 2.75;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(OilaMoliyaApp(db: db, home: const AppShell()));
    await pumpUntil(tester, find.text('Jami pul'));

    // Add an expense: it lands in the browser database and on Home.
    await tester.tap(find.byKey(const Key('add-entry')));
    await pumpUntil(tester, find.text('Yangi amal'));
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    for (final k in ['1', '2', '000']) {
      await tester.ensureVisible(find.byKey(Key('key-$k')));
      await tester.tap(find.byKey(Key('key-$k')));
      await tester.pump();
    }
    await tester.ensureVisible(find.text('Bozor').first);
    await tester.tap(find.text('Bozor').first);
    await tester.pump();
    await tester.ensureVisible(find.byKey(const Key('entry-save')));
    await tester.tap(find.byKey(const Key('entry-save')));
    // The sheet closes once the entry is in the database.
    for (var i = 0; i < 150; i++) {
      await tester.pump(const Duration(milliseconds: 100));
      if (find.text('Yangi amal').evaluate().isEmpty) break;
    }
    final problem = find.byKey(const Key('entry-problem')).evaluate();
    expect(
      find.text('Yangi amal'),
      findsNothing,
      reason: problem.isEmpty
          ? 'the sheet stayed open'
          : 'sheet says: ${(problem.first.widget as Text).data}',
    );
    await pumpUntil(
      tester,
      find.byWidgetPredicate(
        (w) =>
            w is Text &&
            w.key == const Key('home-total') &&
            (w.data ?? '').contains('12'),
      ),
    );

    // Cheque scanning outside Telegram's phone app says why it can't scan.
    await tester.tap(find.byKey(const Key('add-entry')));
    await pumpUntil(tester, find.byKey(const Key('entry-scan-cheque')));
    await tester.tap(find.byKey(const Key('entry-scan-cheque')));
    await pumpUntil(tester, find.textContaining('QR skaner yoʻq'));
    await tester.tap(find.text('Orqaga'));
    await pumpUntil(tester, find.text('Yangi amal'));
    Navigator.of(tester.element(find.text('Yangi amal'))).pop();
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }

    // The four tabs.
    for (final tab in ['Amallar', 'Byudjet', 'Hisobot', 'Asosiy']) {
      await tester.tap(find.text(tab).last);
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(tester.takeException(), isNull, reason: tab);
    }

    // Every menu screen that works without a family on the server.
    for (final item in [
      'Hisoblar',
      'Qarzlar',
      'Bozorlik roʻyxati',
      'Takroriy toʻlovlar',
      'Valyutalar',
      'Toifalar',
      'Ilova haqida',
    ]) {
      await tester.tap(find.byKey(const Key('menu')));
      await pumpUntil(tester, find.text(item));
      await tester.ensureVisible(find.text(item).last);
      await tester.tap(find.text(item).last);
      for (var i = 0; i < 15; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(tester.takeException(), isNull, reason: item);
      if (item == 'Bozorlik roʻyxati') {
        // Voice adding stays in the phone app.
        expect(find.byKey(const Key('shopping-voice')), findsNothing);
      }
      // The screen's own back arrow.
      await tester.tap(find.byType(BackButton).last);
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
    }
    await tester.runAsync(db.close);
  });

  testWidgets('outside Telegram it says to open it from the bot', (
    tester,
  ) async {
    expect(TelegramWebApp.inTelegram, isFalse);
    await tester.pumpWidget(app(Brightness.light));
    await pumpUntil(tester, find.text('Telegram orqali oching'));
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
    expect(find.text('app'), findsNothing);
  });
}
