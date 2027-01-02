// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oila_moliya/telegram/telegram_web_app.dart';
import 'package:oila_moliya/ui/mini_app_gate.dart';

void main() {
  test('outside the web build there is no Telegram Mini App', () {
    expect(TelegramWebApp.inTelegram, isFalse);
    expect(TelegramWebApp.initData, isEmpty);
    expect(TelegramWebApp.isDark, isFalse);
    // Does nothing, and does not throw.
    TelegramWebApp.start();
    TelegramWebApp.onThemeChanged(() {});
  });

  testWidgets('opened outside Telegram, the Mini App says where to open it', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(home: MiniAppGate(child: Text('app'))),
    );
    expect(find.byKey(const Key('mini-app-outside')), findsOneWidget);
    expect(find.text('Telegram orqali oching'), findsOneWidget);
    expect(find.text('app'), findsNothing);
  });
}
