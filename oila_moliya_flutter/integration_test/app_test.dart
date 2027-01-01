// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:oila_moliya/cheque/cheque_screen.dart';
import 'package:oila_moliya/data/database.dart';
import 'package:oila_moliya/main.dart';
import 'package:oila_moliya/notify/debt_reminders.dart';
import 'package:oila_moliya/ui/home_tab.dart';
import 'package:oila_moliya/ui/shell.dart';

/// Runs on a virtual Android phone (the ui-check job): opens the app with
/// its real phone database, adds, changes and deletes an entry, and takes
/// screenshots. Google sign-in is skipped, because it needs a real account.
/// On a phone the database works in the background, so wait until the
/// screen shows what was saved.
Future<void> pumpUntil(WidgetTester tester, Finder finder) async {
  for (var i = 0; i < 100; i++) {
    await tester.pump(const Duration(milliseconds: 100));
    if (finder.evaluate().isNotEmpty) return;
  }
  final problem = find.byKey(const Key('entry-problem')).evaluate();
  final shown = problem.isEmpty
      ? ''
      : ' (sheet says: ${(problem.first.widget as Text).data})';
  throw TestFailure('Did not appear in 10 seconds: $finder$shown');
}

Finder total(String text) => find.byWidgetPredicate(
  (w) => w is Text && w.key == const Key('home-total') && w.data == text,
);

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('add, change and delete an entry on a phone', (tester) async {
    Intl.defaultLocale = 'uz';
    await initializeDateFormatting('uz');
    // The system's question about notifications would cover the app.
    DebtReminders.askForPermission = false;
    final db = AppDatabase.onPhone(currentUser: () => 'ui-check');
    await tester.pumpWidget(OilaMoliyaApp(db: db, home: const AppShell()));
    await pumpUntil(tester, find.text('Jami pul'));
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
    // Every category shows whole and a tap picks it (none cut off).
    for (final name in const ['Maktab', 'Sogʻliq', 'Kiyim', 'Boshqa']) {
      await tester.tap(find.text(name), warnIfMissed: false);
      await tester.pumpAndSettle();
      final chip = tester.widget<ChoiceChip>(
        find.ancestor(of: find.text(name), matching: find.byType(ChoiceChip)),
      );
      expect(chip.selected, isTrue, reason: name);
    }
    await tester.tap(find.text('Bozor'), warnIfMissed: false);
    await tester.pumpAndSettle();
    await binding.takeScreenshot('2-yangi-amal');
    await tester.ensureVisible(find.byKey(const Key('entry-save')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('entry-save')));
    await pumpUntil(tester, total('−45\u00A0000\u00A0soʻm'));
    await tester.pumpAndSettle();
    await binding.takeScreenshot('3-saqlandi');

    // Change it to an income of 1 000 000.
    final onHome = find.descendant(
      of: find.byType(HomeTab),
      matching: find.text('Bozor'),
    );
    await tester.ensureVisible(onHome);
    await tester.pumpAndSettle();
    await tester.tap(onHome);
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
    await tester.ensureVisible(find.byKey(const Key('entry-save')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('entry-save')));
    await pumpUntil(tester, total('1\u00A0000\u00A0000\u00A0soʻm'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Amallar').last);
    await pumpUntil(tester, find.text('Ish haqi').hitTestable());
    await tester.pumpAndSettle();
    await binding.takeScreenshot('4-amallar');

    // Swipe to delete, then undo.
    await tester.drag(
      find.text('Ish haqi').hitTestable(),
      const Offset(-500, 0),
    );
    // Tap undo straight away: the message closes by itself after a few
    // seconds, and a screenshot on the virtual phone can take that long.
    await pumpUntil(tester, find.text('Amal oʻchirildi'));
    await tester.pumpAndSettle();
    expect(find.text('Ish haqi').hitTestable(), findsNothing);
    await tester.tap(find.text('Qaytarish'));
    await tester.pump();
    expect(
      (await db.watchEntries().first).length,
      1,
      reason: 'undo should bring the entry back in the database',
    );
    await pumpUntil(tester, find.text('Ish haqi').hitTestable());
    await tester.pumpAndSettle();
    await binding.takeScreenshot('5-qaytarildi');

    // Byudjet: a monthly limit for Bozor.
    await tester.tap(find.text('Byudjet').last);
    await pumpUntil(tester, find.text('Bu oyga chegara qoʻyilmagan'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Bozor').hitTestable());
    await pumpUntil(tester, find.byKey(const Key('limit-amount')));
    await tester.enterText(find.byKey(const Key('limit-amount')), '500 000');
    await tester.tap(find.byKey(const Key('limit-save')));
    await pumpUntil(tester, find.text('500\u00A0000\u00A0soʻm qoldi'));
    await tester.pumpAndSettle();
    await binding.takeScreenshot('6-byudjet');

    // Hisobot: the month's income of 1 000 000 and the six-month trend.
    await tester.tap(find.text('Hisobot').last);
    await pumpUntil(tester, find.byKey(const Key('report-income')));
    await tester.pumpAndSettle();
    expect(
      tester.widget<Text>(find.byKey(const Key('report-income'))).data,
      '1\u00A0000\u00A0000\u00A0soʻm',
    );
    expect(find.text('Oxirgi 6 oy'), findsOneWidget);
    await binding.takeScreenshot('7-hisobot');

    // Qarzlar: lend 300 000 from cash, get 100 000 back.
    await tester.tap(find.text('Asosiy').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('menu')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Qarzlar'));
    await pumpUntil(tester, find.byKey(const Key('debt-add')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('debt-add')));
    await pumpUntil(tester, find.byKey(const Key('debt-name')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('debt-name')), 'Akmal');
    await tester.enterText(find.byKey(const Key('debt-amount')), '300 000');
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('debt-save')));
    await tester.pumpAndSettle();
    await binding.takeScreenshot('A-yangi-qarz');
    await tester.tap(find.byKey(const Key('debt-save')));
    await pumpUntil(tester, find.text('Akmal'));
    await tester.pumpAndSettle();
    await binding.takeScreenshot('B-qarzlar');
    await tester.tap(find.text('Akmal'));
    await pumpUntil(tester, find.byKey(const Key('debt-repay')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('debt-repay')));
    await pumpUntil(tester, find.byKey(const Key('repay-amount')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('repay-amount')), '100 000');
    await tester.tap(find.byKey(const Key('repay-save')));
    await pumpUntil(
      tester,
      find.byWidgetPredicate(
        (w) =>
            w is Text &&
            w.key == const Key('debt-left') &&
            w.data == '200\u00A0000\u00A0soʻm',
      ),
    );
    await tester.pumpAndSettle();
    await binding.takeScreenshot('C-qarz');
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(BackButton));
    await pumpUntil(tester, find.byKey(const Key('home-owed-to-you')));
    await tester.pumpAndSettle();
    await binding.takeScreenshot('D-asosiy-qarz');

    // Subcategories: Repetitor under Maktab, then an expense on it.
    await tester.tap(find.byKey(const Key('menu')));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Toifalar'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Toifalar'));
    await pumpUntil(
      tester,
      find.byKey(const ValueKey('add-subcategory-Maktab')),
    );
    await tester.pumpAndSettle();
    await tester.ensureVisible(
      find.byKey(const ValueKey('add-subcategory-Maktab')),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('add-subcategory-Maktab')));
    await pumpUntil(tester, find.text('Yangi ichki toifa'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'Repetitor');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Saqlash'));
    await pumpUntil(tester, find.byKey(const ValueKey('category-Repetitor')));
    await tester.pumpAndSettle();
    await binding.takeScreenshot('E-ichki-toifa');
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('add-entry')));
    await tester.pumpAndSettle();
    for (final k in ['2', '0', '0', '000']) {
      await tester.tap(find.byKey(Key('key-$k')));
      await tester.pump();
    }
    await tester.ensureVisible(find.text('Maktab'));
    await tester.tap(find.text('Maktab'));
    await pumpUntil(tester, find.byKey(const Key('entry-subcategories')));
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byKey(const Key('entry-subcategories')),
        matching: find.text('Repetitor'),
      ),
    );
    await tester.pumpAndSettle();
    await binding.takeScreenshot('F-ichki-toifa-amal');
    await tester.ensureVisible(find.byKey(const Key('entry-save')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('entry-save')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Amallar').last);
    await pumpUntil(tester, find.text('Maktab · Repetitor'));
    await tester.pumpAndSettle();
    await binding.takeScreenshot('G-amallar-ichki-toifa');
    await tester.tap(find.text('Asosiy').last);
    await tester.pumpAndSettle();

    // A cheque's QR code fills the entry from the cheque's page. The camera
    // and the tax site are stood in for: the page text is made up.
    String page(String total) =>
        'Savdo cheki/Sotuv\n"NAMUNA FOOD" MAS`ULIYATI CHEKLANGAN JAMIYAT\n'
        'LG000000000001\nChek raqami: 1\n13.11.2026 17:45:00\n'
        'Nomi\tSoni\tNarxi\nKartoshka\t1\t$total\n'
        "Jami to'lov\t$total\n";
    const link = 'https://ofd.soliq.uz/check?t=LG000000000001&r=';
    ChequeTestHooks.fakeScan = () => '${link}1&c=20261113174500&s=1';
    ChequeTestHooks.fakePageText = (_) async => page('68,790.00');
    await tester.tap(find.byKey(const Key('add-entry')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('entry-scan-cheque')));
    await pumpUntil(
      tester,
      find.byWidgetPredicate(
        (w) =>
            w is Text &&
            w.key == const Key('entry-amount') &&
            w.data == '68\u00A0790 soʻm',
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('NAMUNA FOOD'), findsOneWidget);
    expect(find.text('13-noyabr 2026'), findsOneWidget);
    await tester.tap(find.text('Bozor'), warnIfMissed: false);
    await tester.pumpAndSettle();
    await binding.takeScreenshot('H-chekdan-amal');
    await tester.ensureVisible(find.byKey(const Key('entry-save')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('entry-save')));
    await tester.pumpAndSettle();

    // With no internet the cheque waits on Home, then fills in later.
    ChequeTestHooks.fakeScan = () => '${link}2&c=20261114100000&s=2';
    ChequeTestHooks.fakePageText = (_) async => null;
    await tester.tap(find.byKey(const Key('add-entry')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('entry-scan-cheque')));
    await pumpUntil(tester, find.byKey(const Key('cheque-later')));
    await tester.pumpAndSettle();
    await binding.takeScreenshot('I-chek-internetsiz');
    await tester.tap(find.byKey(const Key('cheque-later')));
    await pumpUntil(tester, find.byKey(const Key('pending-cheques-banner')));
    await tester.pumpAndSettle();
    await binding.takeScreenshot('J-chek-kutmoqda');
    ChequeTestHooks.fakePageText = (_) async => page('12,500.00');
    await tester.tap(find.byKey(const Key('pending-cheques-banner')));
    await pumpUntil(
      tester,
      find.byKey(const ValueKey('pending-cheque-LG000000000001/2')),
    );
    await tester.pumpAndSettle();
    await tester.tap(
      find.byKey(const ValueKey('pending-cheque-LG000000000001/2')),
    );
    await pumpUntil(
      tester,
      find.byWidgetPredicate(
        (w) =>
            w is Text &&
            w.key == const Key('entry-amount') &&
            w.data == '12\u00A0500 soʻm',
      ),
    );
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('entry-save')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('entry-save')));
    await pumpUntil(tester, find.text('Hamma cheklar toʻldirilgan.'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('pending-cheques-banner')), findsNothing);
    ChequeTestHooks.fakeScan = null;
    ChequeTestHooks.fakePageText = null;

    // A debt due tomorrow gets a phone reminder set on the phone itself.
    final cash = (await db.watchAccountBalances().first).first.account;
    final tomorrow = DateTime.now().add(const Duration(days: 1));
    final debtId = await db.saveDebt(
      direction: DebtDirection.borrowed,
      personName: 'Akam',
      amount: 50000,
      accountId: cash.id,
      date: DateTime.now(),
      dueDate: tomorrow,
    );
    List<PendingNotificationRequest> pending = [];
    for (var i = 0; i < 50; i++) {
      await tester.pump(const Duration(milliseconds: 200));
      pending = await FlutterLocalNotificationsPlugin()
          .pendingNotificationRequests();
      if (pending.any((p) => p.payload == 'debt:$debtId')) break;
    }
    expect(
      pending.any((p) => p.payload == 'debt:$debtId'),
      isTrue,
      reason: 'the reminder for the debt due tomorrow was not set',
    );

    // Repeating payments: an expense set to repeat every month, then one
    // whose day has come, added from the Home banner with one tap.
    await tester.tap(find.text('Asosiy').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('add-entry')));
    await tester.pumpAndSettle();
    for (final k in ['6', '0', '0', '000']) {
      await tester.tap(find.byKey(Key('key-$k')));
      await tester.pump();
    }
    await tester.ensureVisible(find.text('Maktab'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Maktab'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('entry-repeat')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('entry-repeat')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('repeat-monthly')));
    await tester.pumpAndSettle();
    await binding.takeScreenshot('K-takroriy-amal');
    await tester.ensureVisible(find.byKey(const Key('entry-save')));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('entry-save')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('entry-save')));
    var plans = <Recurring>[];
    for (var i = 0; i < 50 && plans.isEmpty; i++) {
      await tester.pump(const Duration(milliseconds: 200));
      plans = await db.watchRecurrings().first;
    }
    expect(plans.single.frequency, 'monthly');
    final internet = await db.saveRecurring(
      type: EntryType.expense,
      frequency: Frequency.monthly,
      amount: 120000,
      accountId: cash.id,
      categoryId: plans.single.categoryId,
      startDate: dayOf(DateTime.now().subtract(const Duration(days: 1))),
      note: 'Internet',
    );
    await pumpUntil(tester, find.byKey(const Key('recurring-due-banner')));
    await tester.pumpAndSettle();
    await binding.takeScreenshot('L-tolov-kuni');
    await tester.tap(find.byKey(const Key('recurring-due-banner')));
    await pumpUntil(tester, find.byKey(const Key('due-subtitle')));
    await tester.pumpAndSettle();
    await binding.takeScreenshot('M-tolovni-qoshish');
    await tester.ensureVisible(find.byKey(const Key('entry-save')));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('entry-save')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('entry-save')));
    for (var i = 0; i < 50; i++) {
      await tester.pump(const Duration(milliseconds: 200));
      if (find.byKey(const Key('recurring-due-banner')).evaluate().isEmpty) {
        break;
      }
    }
    expect(find.byKey(const Key('recurring-due-banner')), findsNothing);
    final added = (await db.watchEntries().first).where(
      (e) => e.recurringId == internet,
    );
    expect(added.single.amount, 120000);
    await tester.tap(find.byKey(const Key('menu')));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Takroriy toʻlovlar'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Takroriy toʻlovlar'));
    await pumpUntil(tester, find.byKey(const Key('recurring-add')));
    await tester.pumpAndSettle();
    await binding.takeScreenshot('N-takroriy-royxat');
    // Next month's reminder for the payment set up on this phone.
    var reminders = <PendingNotificationRequest>[];
    for (var i = 0; i < 50; i++) {
      reminders =
          (await FlutterLocalNotificationsPlugin()
                  .pendingNotificationRequests())
              .where(
                (p) => p.payload?.startsWith('recurring:$internet') ?? false,
              )
              .toList();
      if (reminders.isNotEmpty) break;
      await tester.pump(const Duration(milliseconds: 200));
    }
    expect(
      reminders,
      isNotEmpty,
      reason: 'the reminder for the repeating payment was not set',
    );
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();

    // Dark mode follows the phone's setting.
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    await tester.tap(find.text('Asosiy').last);
    await pumpUntil(tester, find.text('Jami pul'));
    await tester.pumpAndSettle();
    expect(
      Theme.of(tester.element(find.text('Jami pul'))).brightness,
      Brightness.dark,
    );
    await binding.takeScreenshot('8-tungi-asosiy');
    await tester.tap(find.text('Byudjet').last);
    await tester.pumpAndSettle();
    await binding.takeScreenshot('9-tungi-byudjet');
    tester.platformDispatcher.clearPlatformBrightnessTestValue();

    await db.close();
  });
}
