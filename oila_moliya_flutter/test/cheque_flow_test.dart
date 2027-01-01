// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:oila_moliya/cheque/cheque.dart';
import 'package:oila_moliya/cheque/cheque_screen.dart';
import 'package:oila_moliya/main.dart';
import 'package:oila_moliya/ui/shell.dart';

import 'cheque_test.dart' show samplePage;
import 'database_test.dart' show openTestDb;
import 'widget_test.dart' show settle;

void main() {
  setUpAll(() async {
    Intl.defaultLocale = 'uz';
    await initializeDateFormatting('uz');
  });
  tearDown(() {
    ChequeTestHooks.fakeScan = null;
    ChequeTestHooks.fakePageText = null;
  });

  const link = 'https://ofd.soliq.uz/check?t=LG000000000001&r=';

  testWidgets('a scanned cheque fills the entry, or waits on Home', (
    tester,
  ) async {
    final db = openTestDb();
    addTearDown(db.close);
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 2.75;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(OilaMoliyaApp(db: db, home: const AppShell()));
    await settle(tester);

    ChequeTestHooks.fakeScan = () => '${link}1234&c=20261113174500&s=1';
    ChequeTestHooks.fakePageText = (_) async => samplePage;
    await tester.tap(find.byKey(const Key('add-entry')));
    await settle(tester);
    await tester.tap(find.byKey(const Key('entry-scan-cheque')));
    await settle(tester);
    expect(find.text('68\u00A0790 soʻm'), findsOneWidget);
    expect(find.text('NAMUNA FOOD'), findsOneWidget);
    expect(find.text('13-noyabr 2026'), findsOneWidget);
    await tester.tap(find.text('Bozor'));
    await tester.ensureVisible(find.byKey(const Key('entry-save')));
    await tester.tap(find.byKey(const Key('entry-save')));
    await settle(tester);
    expect(find.text('Saqlandi'), findsOneWidget);
    expect(await db.chequeSavedBefore('LG000000000001/1234'), isTrue);

    // The same cheque again is flagged.
    await tester.tap(find.byKey(const Key('add-entry')));
    await settle(tester);
    await tester.tap(find.byKey(const Key('entry-scan-cheque')));
    await settle(tester);
    expect(find.text('Bu chek avval kiritilgan.'), findsOneWidget);
    Navigator.of(tester.element(find.text('Yangi amal'))).pop();
    await settle(tester);

    // No internet: kept for later, shown on Home.
    ChequeTestHooks.fakeScan = () => '${link}77&c=20261114100000&s=2';
    ChequeTestHooks.fakePageText = (_) async => null;
    await tester.tap(find.byKey(const Key('add-entry')));
    await settle(tester);
    await tester.tap(find.byKey(const Key('entry-scan-cheque')));
    await settle(tester);
    await tester.tap(find.byKey(const Key('cheque-later')));
    await settle(tester);
    expect(find.text('1 ta chek toʻldirilmagan'), findsOneWidget);

    ChequeTestHooks.fakePageText = (_) async =>
        samplePage.replaceAll('68,790.00', '12,500.00');
    await tester.tap(find.byKey(const Key('pending-cheques-banner')));
    await settle(tester);
    await tester.tap(
      find.byKey(const ValueKey('pending-cheque-LG000000000001/77')),
    );
    await settle(tester);
    expect(find.text('12\u00A0500 soʻm'), findsOneWidget);
    await tester.ensureVisible(find.byKey(const Key('entry-save')));
    await tester.tap(find.byKey(const Key('entry-save')));
    await settle(tester);
    expect(find.text('Hamma cheklar toʻldirilgan.'), findsOneWidget);
    expect(await db.pendingCheques(), isEmpty);

    // A code that is not a tax cheque.
    await tester.tap(find.byType(BackButton));
    await settle(tester);
    ChequeTestHooks.fakeScan = () => '4780094935452';
    await tester.tap(find.byKey(const Key('add-entry')));
    await settle(tester);
    await tester.tap(find.byKey(const Key('entry-scan-cheque')));
    await settle(tester);
    expect(
      find.textContaining('Bu soliq cheki QR kodi emas'),
      findsOneWidget,
    );
  });
}
