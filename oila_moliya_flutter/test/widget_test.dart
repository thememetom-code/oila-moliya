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

  testWidgets('the app follows the phone into dark mode, in Inter', (
    tester,
  ) async {
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
    await pumpApp(tester);
    final home = tester.element(find.text('Jami pul'));
    expect(Theme.of(home).brightness, Brightness.dark);
    expect(Theme.of(home).textTheme.bodyMedium?.fontFamily, 'Inter');
    expect(find.text('Shu oy'), findsOneWidget);
    // No update banner in a build without a build number.
    expect(find.byKey(const Key('update-banner')), findsNothing);
  });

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
    await tester.ensureVisible(find.byKey(const Key('entry-save')));
    await tester.tap(find.byKey(const Key('entry-save')));
    await tester.pumpAndSettle();
    expect(find.text('Summani kiriting'), findsOneWidget);

    for (final k in ['4', '5', '000']) {
      await tester.tap(find.byKey(Key('key-$k')));
    }
    await tester.pump();
    expect(find.text('45\u00A0000 soʻm'), findsOneWidget);
    await tester.tap(find.text('Bozor'));
    await tester.ensureVisible(find.byKey(const Key('entry-save')));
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
    await tester.ensureVisible(find.byKey(const Key('entry-save')));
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

  testWidgets('a dollar rate typed under Valyutalar counts dollars in the '
      'month\'s report', (tester) async {
    final db = await pumpApp(tester);
    await tester.runAsync(
      () => db.transaction(() async {
        final cash = (await db.watchAccountBalances().first).single.account;
        final cats = await db.watchCategories().first;
        final food = cats.firstWhere((c) => c.name == 'Oziq-ovqat');
        final market = cats.firstWhere((c) => c.name == 'Bozor');
        final salary = cats.firstWhere((c) => c.kind == 'income');
        await db.saveCurrency(
          code: 'USD',
          name: 'Dollar',
          symbol: r'$',
          decimals: 2,
        );
        final usd = (await db.watchCurrencies().first).firstWhere(
          (c) => c.code == 'USD',
        );
        final dollars = await db.saveAccount(
          name: 'Dollar',
          type: AccountType.cash,
          currencyId: usd.id,
          openingBalance: 0,
        );
        final now = DateTime.now();
        await db.saveEntry(
          type: EntryType.expense,
          amount: 45000,
          accountId: cash.id,
          categoryId: market.id,
          date: now,
        );
        await db.saveEntry(
          type: EntryType.expense,
          amount: 2500,
          accountId: dollars,
          categoryId: food.id,
          date: now,
        );
        await db.saveEntry(
          type: EntryType.income,
          amount: 1000000,
          accountId: cash.id,
          categoryId: salary.id,
          date: now,
        );
      }),
    );
    await tester.tap(find.text('Hisobot').last);
    await settle(tester);
    expect(
      tester.widget<Text>(find.byKey(const Key('report-expense'))).data,
      '45\u00A0000\u00A0soʻm',
    );
    expect(find.textContaining('kursi hali kiritilmagan'), findsOneWidget);

    await tester.tap(find.byKey(const Key('menu')));
    await settle(tester);
    await tester.ensureVisible(find.text('Valyutalar'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Valyutalar'));
    await settle(tester);
    await tester.tap(find.text('Dollar'));
    await settle(tester);
    await tester.tap(find.byKey(const Key('currency-action-rate')));
    await settle(tester);
    await tester.enterText(find.byKey(const Key('rate-field')), '12 800');
    await tester.tap(find.byKey(const Key('rate-save')));
    await settle(tester);
    expect(find.textContaining('12\u00A0800\u00A0soʻm'), findsOneWidget);
    // Back to the tabs.
    Navigator.of(tester.element(find.byKey(const Key('rate-hint')))).pop();
    await settle(tester);

    // \$25.00 at 12 800 = 320 000 soʻm, plus 45 000 soʻm.
    expect(
      tester.widget<Text>(find.byKey(const Key('report-expense'))).data,
      '365\u00A0000\u00A0soʻm',
    );
    expect(
      tester.widget<Text>(find.byKey(const Key('report-net'))).data,
      '+635\u00A0000\u00A0soʻm',
    );
    expect(find.textContaining('kursi hali kiritilmagan'), findsNothing);
    expect(find.textContaining('shu oy kursi boʻyicha'), findsOneWidget);
    // Food (320 000) comes before market (45 000).
    final food = tester.getTopLeft(find.text('Oziq-ovqat').last).dy;
    final market = tester.getTopLeft(find.text('Bozor').last).dy;
    expect(food, lessThan(market));
    expect(find.text('88%'), findsOneWidget);
  });

  testWidgets('a subcategory is added under Toifalar, picked for an expense '
      'and shown split under its main category in Hisobot', (tester) async {
    final db = await pumpApp(tester);
    final tutors = (await tester.runAsync(
      () => db.saveCategory(
        name: 'Repetitor',
        kind: EntryType.expense,
        icon: 'school',
        color: 0xFF8E5BD6,
      ),
    ))!;
    await settle(tester);

    await tester.tap(find.byKey(const Key('menu')));
    await settle(tester);
    await tester.ensureVisible(find.text('Toifalar'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Toifalar'));
    await settle(tester);
    await tester.ensureVisible(
      find.byKey(const ValueKey('add-subcategory-Repetitor')),
    );
    await tester.tap(find.byKey(const ValueKey('add-subcategory-Repetitor')));
    await settle(tester);
    expect(find.text('Yangi ichki toifa'), findsOneWidget);
    await tester.enterText(find.byType(TextField).first, 'Matematika');
    await tester.tap(find.text('Saqlash'));
    await settle(tester);
    expect(find.byKey(const ValueKey('category-Matematika')), findsOneWidget);
    final maths = (await tester.runAsync(
      () => db.watchCategories().first,
    ))!.firstWhere((c) => c.name == 'Matematika');
    expect(maths.parentId, tutors);
    // Back to the tabs.
    Navigator.of(
      tester.element(find.byKey(const ValueKey('category-Matematika'))),
    ).pop();
    await settle(tester);

    await tester.tap(find.byKey(const Key('add-entry')));
    await settle(tester);
    for (final k in ['3', '0', '0', '000']) {
      await tester.tap(find.byKey(Key('key-$k')));
    }
    // The subcategories show once their main category is picked.
    expect(find.byKey(const Key('entry-subcategories')), findsNothing);
    await tester.ensureVisible(find.text('Repetitor'));
    await tester.tap(find.text('Repetitor'));
    await settle(tester);
    expect(find.byKey(const Key('entry-subcategories')), findsOneWidget);
    await tester.tap(find.text('Matematika'));
    await settle(tester);
    await tester.ensureVisible(find.byKey(const Key('entry-save')));
    await tester.tap(find.byKey(const Key('entry-save')));
    await settle(tester);

    await tester.tap(find.text('Amallar').last);
    await settle(tester);
    expect(find.text('Repetitor · Matematika'), findsOneWidget);

    await tester.tap(find.text('Hisobot').last);
    await settle(tester);
    final mainRow = find.byKey(ValueKey('report-exp-$tutors'));
    expect(mainRow, findsOneWidget);
    final subRow = find.byKey(ValueKey('report-exp-sub-${maths.id}'));
    expect(subRow, findsNothing);
    await tester.ensureVisible(mainRow);
    await tester.tap(mainRow);
    await settle(tester);
    expect(subRow, findsOneWidget);
  });

  testWidgets('a debt is lent from the Qarzlar screen, shows under the Home '
      'total and is paid back in part', (tester) async {
    final db = await pumpApp(tester);
    await tester.tap(find.byKey(const Key('menu')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Qarzlar'));
    await tester.pumpAndSettle();
    expect(find.text('Hali qarz yoʻq'), findsOneWidget);

    await tester.tap(find.byKey(const Key('debt-add')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('debt-save')));
    await tester.pump();
    expect(find.byKey(const Key('debt-problem')), findsOneWidget);
    await tester.enterText(find.byKey(const Key('debt-name')), 'Akmal');
    await tester.enterText(find.byKey(const Key('debt-amount')), '500 000');
    await tester.ensureVisible(find.byKey(const Key('debt-save')));
    await tester.tap(find.byKey(const Key('debt-save')));
    await settle(tester);

    expect(find.text('Akmal'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const Key('debts-lent-total')),
        matching: find.text('500\u00A0000\u00A0soʻm'),
      ),
      findsOneWidget,
    );

    // Paid back in part from the debt's own screen.
    await tester.tap(find.text('Akmal'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('debt-repay')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('repay-amount')), '600 000');
    await tester.tap(find.byKey(const Key('repay-save')));
    await tester.pump();
    expect(find.byKey(const Key('repay-problem')), findsOneWidget);
    await tester.enterText(find.byKey(const Key('repay-amount')), '200 000');
    await tester.tap(find.byKey(const Key('repay-save')));
    await settle(tester);
    expect(
      tester.widget<Text>(find.byKey(const Key('debt-left'))).data,
      '300\u00A0000\u00A0soʻm',
    );

    // Home: the cash went out and back in part; the debt is under the total.
    // (The back button's tooltip is in Uzbek, so pageBack cannot find it.)
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(
      tester.widget<Text>(find.byKey(const Key('home-total'))).data,
      '−300\u00A0000\u00A0soʻm',
    );
    expect(
      find.text('Sizga qarzdorlar: 300\u00A0000\u00A0soʻm'),
      findsOneWidget,
    );
    // Not spending or income this month.
    expect(find.text('0\u00A0soʻm'), findsNWidgets(2));

    await tester.tap(find.text('Amallar').last);
    await tester.pumpAndSettle();
    expect(find.text('Qarz berildi: Akmal'), findsOneWidget);
    expect(find.text('Qarz qaytdi: Akmal'), findsOneWidget);
    expect(await tester.runAsync(db.entryCount), 2);
  });

  testWidgets('a debt whose day has come shows a banner on Home', (
    tester,
  ) async {
    final db = await pumpApp(tester);
    await tester.runAsync(() async {
      final cash = (await db.watchAccountBalances().first).single.account;
      await db.saveDebt(
        direction: DebtDirection.borrowed,
        personName: 'Akam',
        amount: 100000,
        accountId: cash.id,
        date: DateTime.now().subtract(const Duration(days: 30)),
        dueDate: DateTime.now().subtract(const Duration(days: 2)),
      );
    });
    await settle(tester);
    expect(find.byKey(const Key('debt-due-banner')), findsOneWidget);
    expect(find.text('Qarz qaytarish kuni keldi'), findsOneWidget);
    expect(
      find.text('Sizning qarzingiz: 100\u00A0000\u00A0soʻm'),
      findsOneWidget,
    );
    await tester.tap(find.byKey(const Key('debt-due-banner')));
    await tester.pumpAndSettle();
    expect(find.text('Muddati 2 kun oʻtdi'), findsOneWidget);
  });

  testWidgets('an expense set to repeat every month is added now and listed '
      'under Takroriy toʻlovlar with its next day', (tester) async {
    final db = await pumpApp(tester);
    await tester.tap(find.byKey(const Key('add-entry')));
    await settle(tester);
    for (final k in ['6', '0', '0', '000']) {
      await tester.tap(find.byKey(Key('key-$k')));
    }
    await tester.ensureVisible(find.text('Maktab'));
    await tester.tap(find.text('Maktab'));
    await settle(tester);
    expect(find.text('Takrorlanmaydi'), findsOneWidget);
    await tester.ensureVisible(find.byKey(const Key('entry-repeat')));
    await tester.tap(find.byKey(const Key('entry-repeat')));
    await settle(tester);
    await tester.tap(find.byKey(const Key('repeat-monthly')));
    await settle(tester);
    expect(find.text('Har oy'), findsOneWidget);
    await tester.ensureVisible(find.byKey(const Key('entry-save')));
    await tester.tap(find.byKey(const Key('entry-save')));
    await settle(tester);

    final plans = (await tester.runAsync(() => db.watchRecurrings().first))!;
    expect(plans, hasLength(1));
    expect(plans.single.frequency, 'monthly');
    expect(plans.single.amount, 600000);
    final entry = (await tester.runAsync(
      () => db.watchEntries().first,
    ))!.single;
    expect(entry.recurringId, plans.single.id);
    // This month's payment is the entry just added, so nothing waits.
    expect(find.byKey(const Key('recurring-due-banner')), findsNothing);

    await tester.tap(find.byKey(const Key('menu')));
    await settle(tester);
    await tester.ensureVisible(find.text('Takroriy toʻlovlar'));
    await tester.pumpAndSettle();
    expect(find.text('1 ta takroriy toʻlov'), findsOneWidget);
    await tester.tap(find.text('Takroriy toʻlovlar'));
    await settle(tester);
    expect(find.textContaining('Har oy · Keyingisi:'), findsOneWidget);
    expect(find.text('−600\u00A0000\u00A0soʻm'), findsOneWidget);
  });

  testWidgets('a repeating payment whose day has come shows a banner; one '
      'tap adds it with a changed amount, and a skip moves no money', (
    tester,
  ) async {
    final db = await pumpApp(tester);
    late String internet;
    // One save per runAsync: the screens' database queries wait for a frame
    // between them.
    final cash = (await tester.runAsync(
      () => db.watchAccountBalances().first,
    ))!.single.account;
    final utilities = (await tester.runAsync(
      () => db.watchCategories().first,
    ))!.firstWhere((c) => c.kind == 'expense');
    final start = dayOf(DateTime.now().subtract(const Duration(days: 2)));
    internet = (await tester.runAsync(
      () => db.saveRecurring(
        type: EntryType.expense,
        frequency: Frequency.monthly,
        amount: 120000,
        accountId: cash.id,
        categoryId: utilities.id,
        startDate: start,
        note: 'Internet',
      ),
    ))!;
    await settle(tester);
    await tester.runAsync(
      () => db.saveRecurring(
        type: EntryType.expense,
        frequency: Frequency.weekly,
        amount: 50000,
        accountId: cash.id,
        categoryId: utilities.id,
        startDate: start,
        note: 'Suzish',
      ),
    );
    await settle(tester);
    expect(find.byKey(const Key('recurring-due-banner')), findsOneWidget);
    expect(find.text('Toʻlov kuni keldi'), findsOneWidget);
    expect(
      find.text('Internet · 120\u00A0000\u00A0soʻm · 2 kun oʻtdi'),
      findsOneWidget,
    );

    // Two are due, so the banner opens the list.
    await tester.tap(find.byKey(const Key('recurring-due-banner')));
    await settle(tester);
    expect(find.text('Takroriy toʻlovlar'), findsOneWidget);
    await tester.tap(find.byKey(Key('recurring-pay-$internet')));
    await settle(tester);
    expect(find.text('Toʻlovni qoʻshish'), findsOneWidget);
    expect(find.byKey(const Key('due-subtitle')), findsOneWidget);
    // The tutor charged more this time.
    for (var i = 0; i < 6; i++) {
      await tester.tap(find.byKey(const Key('key-⌫')));
    }
    for (final k in ['1', '3', '0', '000']) {
      await tester.tap(find.byKey(Key('key-$k')));
    }
    await tester.ensureVisible(find.byKey(const Key('entry-save')));
    await tester.tap(find.byKey(const Key('entry-save')));
    await settle(tester);
    final entries = (await tester.runAsync(() => db.watchEntries().first))!;
    expect(entries.single.amount, 130000);
    expect(entries.single.recurringId, internet);

    // The weekly one is skipped.
    final swim = (await tester.runAsync(
      () => db.watchRecurrings().first,
    ))!.firstWhere((p) => p.note == 'Suzish');
    await tester.tap(find.byKey(Key('recurring-pay-${swim.id}')));
    await settle(tester);
    await tester.ensureVisible(find.byKey(const Key('due-skip')));
    await tester.tap(find.byKey(const Key('due-skip')));
    await settle(tester);
    await tester.tap(find.byKey(const Key('due-skip-yes')));
    await settle(tester);
    expect(
      (await tester.runAsync(() => db.watchEntries().first))!,
      hasLength(1),
    );
    expect(find.byKey(Key('recurring-pay-${swim.id}')), findsNothing);
    await tester.tap(find.byType(BackButton));
    await settle(tester);
    expect(find.byKey(const Key('recurring-due-banner')), findsNothing);
  });
  // Tom's phone: 1100 x 2442 pixels at 2.75 (about 400 x 888), large text.
  Future<AppDatabase> pumpLargeText(WidgetTester tester) async {
    final db = await pumpApp(tester);
    tester.view.physicalSize = const Size(1100, 2442);
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpAndSettle();
    return db;
  }

  /// Every expense category chip is whole inside the screen, above the keypad,
  /// and a tap lands on it.
  void expectAllCategoriesWhole(WidgetTester tester) {
    final screen = Offset.zero & tester.view.physicalSize / 2.75;
    final keypadTop = tester.getRect(find.byKey(const Key('key-1'))).top;
    for (final name in const [
      'Oziq-ovqat',
      'Bozor',
      'Transport',
      'Kommunal',
      'Maktab',
      'Sogʻliq',
      'Kiyim',
      'Toʻy va sovgʻalar',
      'Boshqa',
    ]) {
      final chip = find.ancestor(
        of: find.text(name),
        matching: find.byType(ChoiceChip),
      );
      final rect = tester.getRect(chip);
      expect(
        screen.contains(rect.topLeft) && screen.contains(rect.bottomRight),
        isTrue,
        reason: '$name is cut off: $rect',
      );
      expect(rect.bottom, lessThan(keypadTop), reason: '$name under keypad');
      expect(chip.hitTestable(), findsOneWidget, reason: '$name not tappable');
    }
  }

  testWidgets('with large text every category shows whole in the Add sheet '
      'and the repeating payment sheet', (tester) async {
    await pumpLargeText(tester);
    await tester.tap(find.byKey(const Key('add-entry')));
    await settle(tester);
    expect(find.text('Yangi amal'), findsOneWidget);
    expectAllCategoriesWhole(tester);
    // Kiyim has its own icon, not the "other" one.
    final kiyim = tester.widget<ChoiceChip>(
      find.ancestor(of: find.text('Kiyim'), matching: find.byType(ChoiceChip)),
    );
    expect((kiyim.avatar! as Icon).icon, Icons.dry_cleaning_rounded);
    await tester.tap(find.text('Kiyim'));
    await settle(tester);
    expectAllCategoriesWhole(tester);
    Navigator.of(tester.element(find.text('Yangi amal'))).pop();
    await settle(tester);

    await tester.tap(find.byKey(const Key('menu')));
    await settle(tester);
    await tester.ensureVisible(find.text('Takroriy toʻlovlar'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Takroriy toʻlovlar'));
    await settle(tester);
    await tester.tap(find.text('Qoʻshish'));
    await settle(tester);
    expect(find.text('Yangi takroriy toʻlov'), findsOneWidget);
    expectAllCategoriesWhole(tester);
  });

  testWidgets('the Hisob qoʻshish button is a pill with its label inside, and '
      'the Home add button stays round', (tester) async {
    await pumpLargeText(tester);
    final add = tester.getRect(find.byKey(const Key('add-entry')));
    expect(add.width, moreOrLessEquals(add.height));
    await tester.tap(find.text('Boshqarish'));
    await tester.pumpAndSettle();
    final button = tester.getRect(find.byType(FloatingActionButton));
    final label = tester.getRect(find.text('Hisob qoʻshish'));
    expect(button.width, greaterThan(button.height * 2));
    expect(
      button.contains(label.topLeft) && button.contains(label.bottomRight),
      isTrue,
      reason: 'label $label outside button $button',
    );
  });
}
