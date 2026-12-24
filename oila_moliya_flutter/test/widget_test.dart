// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:oila_moliya/data/database.dart';
import 'package:oila_moliya/main.dart';
import 'package:oila_moliya/ui/shell.dart';

import 'database_test.dart' show openTestDb;

/// Like pumpAndSettle, but gives up after [rounds] frames (a blinking
/// cursor never settles), and lets the database finish its work.
Future<void> settle(WidgetTester tester, {int rounds = 20}) async {
  for (var i = 0; i < rounds; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 20)),
    );
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  setUpAll(() async {
    Intl.defaultLocale = 'uz';
    await initializeDateFormatting('uz');
  });

  Future<AppDatabase> pumpApp(WidgetTester tester) async {
    final db = openTestDb();
    addTearDown(db.close);
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 2.75;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(OilaMoliyaApp(db: db, home: const AppShell()));
    await tester.pumpAndSettle();
    return db;
  }

  testWidgets('adding an expense shows it on Home and in Amallar', (
    tester,
  ) async {
    await pumpApp(tester);
    expect(find.text('Jami pul'), findsOneWidget);
    expect(find.text('0\u00A0soʻm'), findsWidgets);

    await tester.tap(find.byKey(const Key('add-entry')));
    await tester.pumpAndSettle();
    expect(find.text('Yangi amal'), findsOneWidget);

    // Saving with no amount explains what is missing.
    await tester.tap(find.byKey(const Key('entry-save')));
    await tester.pumpAndSettle();
    expect(find.text('Summani kiriting'), findsOneWidget);

    for (final k in ['4', '5', '000']) {
      await tester.tap(find.byKey(Key('key-$k')));
    }
    await tester.pump();
    expect(find.text('45\u00A0000 soʻm'), findsOneWidget);
    await tester.tap(find.text('Bozor'));
    await tester.tap(find.byKey(const Key('entry-save')));
    await tester.pumpAndSettle();

    expect(find.text('Yangi amal'), findsNothing);
    expect(find.text('Saqlandi'), findsOneWidget);
    expect(
      tester.widget<Text>(find.byKey(const Key('home-total'))).data,
      '−45\u00A0000\u00A0soʻm',
    );
    expect(find.text('Bozor'), findsOneWidget);

    await tester.tap(find.text('Amallar').last);
    await tester.pumpAndSettle();
    expect(find.text('Bugun'), findsOneWidget);
    expect(find.text('Bozor'), findsWidgets);
  });

  testWidgets('an entry can be changed and deleted with undo', (tester) async {
    final db = await pumpApp(tester);
    await tester.runAsync(() async {
      final cash = (await db.watchAccountBalances().first).single.account;
      final food = (await db.watchCategories().first).first;
      await db.saveEntry(
        type: EntryType.expense,
        amount: 12000,
        accountId: cash.id,
        categoryId: food.id,
        date: DateTime.now(),
      );
    });
    await tester.pumpAndSettle();
    expect(find.text('−12\u00A0000\u00A0soʻm'), findsWidgets);
    // A minus balance gets a hint to enter the starting money.
    expect(find.text('“Naqd pul” minusda koʻrinyapti'), findsOneWidget);

    // Change 12 000 to 15 000.
    await tester.ensureVisible(find.text('Oziq-ovqat'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Oziq-ovqat'));
    await tester.pumpAndSettle();
    expect(find.text('Amalni oʻzgartirish'), findsOneWidget);
    for (var i = 0; i < 5; i++) {
      await tester.tap(find.byKey(const Key('key-⌫')));
    }
    for (final k in ['1', '5', '000']) {
      await tester.tap(find.byKey(Key('key-$k')));
    }
    await tester.tap(find.byKey(const Key('entry-save')));
    await tester.pumpAndSettle();
    expect(find.text('−15\u00A0000\u00A0soʻm'), findsWidgets);

    // Delete from the sheet, then undo.
    await tester.ensureVisible(find.text('Oziq-ovqat'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Oziq-ovqat'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Oʻchirish'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Oʻchirish'));
    await tester.pumpAndSettle();
    expect(find.text('Amal oʻchirildi'), findsOneWidget);
    expect(find.text('Hali amallar yoʻq'), findsOneWidget);
    await tester.tap(find.text('Qaytarish'));
    await tester.pumpAndSettle();
    expect(find.text('Oziq-ovqat'), findsOneWidget);

    // Swipe it away in Amallar, then bring it back.
    await tester.tap(find.text('Amallar').last);
    await tester.pumpAndSettle();
    await tester.drag(
      find.text('Oziq-ovqat').hitTestable(),
      const Offset(-600, 0),
    );
    await tester.pumpAndSettle();
    expect(find.text('Oziq-ovqat').hitTestable(), findsNothing);
    await tester.tap(find.text('Qaytarish'));
    await tester.pumpAndSettle();
    expect(find.text('Oziq-ovqat').hitTestable(), findsOneWidget);
  });

  testWidgets('a new card account can be added from Home', (tester) async {
    await pumpApp(tester);
    await tester.tap(find.text('Boshqarish'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hisob qoʻshish'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('account-name')), 'Humo');
    await tester.enterText(
      find.byKey(const Key('account-opening')),
      '1 500 000',
    );
    await tester.tap(find.byKey(const Key('account-save')));
    await tester.pumpAndSettle();
    expect(find.text('Humo'), findsOneWidget);
    expect(find.text('1\u00A0500\u00A0000\u00A0soʻm'), findsOneWidget);
  });

  testWidgets('a monthly limit shows what is spent and left, and a goal '
      'fills from a transfer', (tester) async {
    final db = await pumpApp(tester);
    // One transaction, so the Byudjet tab (built behind Home) does not read
    // between the writes, which would wait on the test's paused clock.
    await tester.runAsync(
      () => db.transaction(() async {
        final cash = (await db.watchAccountBalances().first).single.account;
        final food = (await db.watchCategories().first).firstWhere(
          (c) => c.name == 'Oziq-ovqat',
        );
        await db.saveEntry(
          type: EntryType.income,
          amount: 3000000,
          accountId: cash.id,
          categoryId: (await db.watchCategories().first)
              .firstWhere((c) => c.kind == 'income')
              .id,
          date: DateTime.now(),
        );
        for (final v in [450000, 380000]) {
          await db.saveEntry(
            type: EntryType.expense,
            amount: v,
            accountId: cash.id,
            categoryId: food.id,
            date: DateTime.now(),
          );
        }
      }),
    );
    await tester.tap(find.text('Byudjet').last);
    await settle(tester);
    expect(find.text('Bu oyga chegara qoʻyilmagan'), findsOneWidget);

    await tester.tap(find.text('Oziq-ovqat'));
    await settle(tester);
    await tester.enterText(find.byKey(const Key('limit-amount')), '1 000 000');
    await tester.tap(find.byKey(const Key('limit-save')));
    await settle(tester);
    expect(find.text('170\u00A0000\u00A0soʻm qoldi'), findsOneWidget);
    expect(
      find.text('830\u00A0000 / 1\u00A0000\u00A0000\u00A0soʻm'),
      findsOneWidget,
    );
    expect(
      tester.widget<Text>(find.byKey(const Key('budget-left-total'))).data,
      '170\u00A0000\u00A0soʻm',
    );

    // A savings goal in a new account of its own.
    await tester.scrollUntilVisible(
      find.byKey(const Key('goal-add')),
      300,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.tap(find.byKey(const Key('goal-add')));
    await settle(tester);
    await tester.enterText(find.byKey(const Key('goal-name')), 'Mashina');
    await tester.enterText(find.byKey(const Key('goal-target')), '10 000 000');
    await tester.tap(find.byKey(const Key('goal-save')));
    await settle(tester);
    expect(find.text('Mashina'), findsOneWidget);
    expect(
      find.text('0\u00A0soʻm / 10\u00A0000\u00A0000\u00A0soʻm'),
      findsOneWidget,
    );

    await tester.runAsync(() async {
      final accounts = await db.watchAccountBalances().first;
      final cash = accounts.firstWhere((a) => a.account.name == 'Naqd pul');
      final car = accounts.firstWhere((a) => a.account.name == 'Mashina');
      expect(car.account.type, 'savings');
      await db.saveEntry(
        type: EntryType.transfer,
        amount: 1000000,
        accountId: cash.account.id,
        toAccountId: car.account.id,
        date: DateTime.now(),
      );
    });
    await settle(tester);
    expect(
      find.text(
        '1\u00A0000\u00A0000\u00A0soʻm / 10\u00A0000\u00A0000\u00A0soʻm',
      ),
      findsOneWidget,
    );
    expect(find.text('10%'), findsOneWidget);
  });
}
