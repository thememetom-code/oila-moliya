// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:oila_moliya/data/database.dart';
import 'package:oila_moliya/main.dart';
import 'package:oila_moliya/ui/shell.dart';

/// Runs on a virtual Android phone (the ui-check job): opens the app with
/// its real phone database, adds, changes and deletes an entry, and takes
/// screenshots. Google sign-in is skipped, because it needs a real account.
void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('add, change and delete an entry on a phone', (tester) async {
    Intl.defaultLocale = 'uz';
    await initializeDateFormatting('uz');
    final db = AppDatabase.onPhone(currentUser: () => 'ui-check');
    await tester.pumpWidget(OilaMoliyaApp(db: db, home: const AppShell()));
    await tester.pumpAndSettle();
    await binding.convertFlutterSurfaceToImage();
    await tester.pumpAndSettle();
    await binding.takeScreenshot('1-asosiy');

    await tester.tap(find.byKey(const Key('add-entry')));
    await tester.pumpAndSettle();
    for (final k in ['4', '5', '000']) {
      await tester.tap(find.byKey(Key('key-$k')));
      await tester.pump();
    }
    await tester.tap(find.text('Bozor'));
    await tester.pumpAndSettle();
    await binding.takeScreenshot('2-yangi-amal');
    await tester.tap(find.byKey(const Key('entry-save')));
    await tester.pumpAndSettle();
    expect(
      tester.widget<Text>(find.byKey(const Key('home-total'))).data,
      '−45\u00A0000\u00A0soʻm',
    );
    await binding.takeScreenshot('3-saqlandi');

    // Change it to an income of 1 000 000.
    await tester.tap(find.text('Bozor').hitTestable());
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(SegmentedButton<EntryType>),
        matching: find.text('Daromad'),
      ),
    );
    await tester.pumpAndSettle();
    for (var i = 0; i < 5; i++) {
      await tester.tap(find.byKey(const Key('key-⌫')));
    }
    for (final k in ['1', '000', '000']) {
      await tester.tap(find.byKey(Key('key-$k')));
    }
    await tester.tap(find.byKey(const Key('entry-save')));
    await tester.pumpAndSettle();
    expect(
      tester.widget<Text>(find.byKey(const Key('home-total'))).data,
      '1\u00A0000\u00A0000\u00A0soʻm',
    );

    await tester.tap(find.text('Amallar').last);
    await tester.pumpAndSettle();
    await binding.takeScreenshot('4-amallar');

    // Swipe to delete, then undo.
    await tester.drag(
      find.text('Ish haqi').hitTestable(),
      const Offset(-500, 0),
    );
    await tester.pumpAndSettle();
    expect(find.text('Amal oʻchirildi'), findsOneWidget);
    await binding.takeScreenshot('5-ochirildi');
    await tester.tap(find.text('Qaytarish'));
    await tester.pumpAndSettle();
    expect(find.text('Ish haqi').hitTestable(), findsOneWidget);

    await db.close();
  });
}
