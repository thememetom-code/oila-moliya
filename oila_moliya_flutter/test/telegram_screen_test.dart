// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oila_moliya/ui/telegram_screen.dart';
import 'package:oila_moliya_client/oila_moliya_client.dart';

void main() {
  TelegramState state({
    bool linked = false,
    String? code,
    bool ready = true,
  }) => TelegramState(
    botReady: ready,
    botUsername: ready ? 'oila_test_bot' : null,
    linked: linked,
    telegramName: linked ? '@tom' : null,
    linkedAt: linked ? DateTime.utc(2027, 1, 2) : null,
    code: code,
    codeExpiresAt: code == null
        ? null
        : DateTime.now().toUtc().add(const Duration(minutes: 10)),
  );

  Future<void> open(WidgetTester tester, TelegramCalls calls) async {
    await tester.pumpWidget(
      MaterialApp(home: TelegramScreen(calls: calls)),
    );
    await tester.pump();
    await tester.pump();
  }

  testWidgets('shows a code to link, and the linked state after', (
    tester,
  ) async {
    var linked = false;
    await open(tester, (
      status: () async => state(linked: linked),
      newLinkCode: () async => state(code: '482913'),
      unlink: () async => state(),
    ));
    expect(find.text('Ulash'), findsOneWidget);

    await tester.tap(find.byKey(const Key('telegram-link')));
    await tester.pump();
    await tester.pump();
    expect(find.text('482 913'), findsOneWidget);
    expect(find.byKey(const Key('telegram-open')), findsOneWidget);

    // The bot takes the code; the screen sees it within 4 seconds.
    linked = true;
    await tester.pump(const Duration(seconds: 4));
    await tester.pump();
    expect(find.text('Ulangan: @tom'), findsOneWidget);
  });

  testWidgets('unlinks after asking', (tester) async {
    var unlinked = false;
    await open(tester, (
      status: () async => state(linked: true),
      newLinkCode: () async => state(code: '111111'),
      unlink: () async {
        unlinked = true;
        return state();
      },
    ));
    expect(find.text('Ulangan: @tom'), findsOneWidget);
    await tester.ensureVisible(find.byKey(const Key('telegram-unlink')));
    await tester.tap(find.byKey(const Key('telegram-unlink')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('telegram-unlink-yes')));
    await tester.pumpAndSettle();
    expect(unlinked, isTrue);
    expect(find.text('Ulash'), findsOneWidget);
  });

  testWidgets('says so when the bot is not running yet', (tester) async {
    await open(tester, (
      status: () async => state(ready: false),
      newLinkCode: () async => state(code: '111111'),
      unlink: () async => state(),
    ));
    expect(find.text('Bot hali ishga tushmagan'), findsOneWidget);
  });
}
