// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:oila_moliya/data/database.dart';
import 'package:oila_moliya/main.dart';
import 'package:oila_moliya/ui/shell.dart';

import 'sync_db_test.dart' show openDb;
import 'widget_test.dart' show settle;

/// Sends [from]'s unsent records to [to], as the server does, with the
/// server keeping who added each shopping item.
Future<void> passShopping(AppDatabase from, AppDatabase to, String user) async {
  final changes = await from.dirtyRecords(limit: 1000);
  await to.applyRemote([
    for (final c in changes)
      RemoteRecord(
        kind: c.kind,
        id: c.id,
        data: c.data,
        deleted: c.deleted,
        updatedAt: c.updatedAt,
        createdBy: c.kind == kindShopping ? user : null,
      ),
  ]);
  await from.markSent(changes);
}

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  setUpAll(() async {
    Intl.defaultLocale = 'uz';
    await initializeDateFormatting('uz');
  });

  group('typed text', () {
    test('splits at commas and new lines, keeps decimals, tidies', () {
      expect(splitShoppingText('sut 2 l, non 3,\nguruch 1,5 kg'), [
        'Sut 2 l',
        'Non 3',
        'Guruch 1,5 kg',
      ]);
      expect(splitShoppingText('  ,  \n '), isEmpty);
      expect(cleanShoppingName('  tuxum   10  ta '), 'Tuxum 10 ta');
      expect(cleanShoppingName('x' * 250).length, shoppingNameMax);
    });
  });

  group('on one phone', () {
    late AppDatabase db;
    setUp(() => db = openDb('tom'));
    tearDown(() => db.close());

    test('items are added in order, ticked ones go below, and clearing '
        'the ticked ones can be undone', () async {
      await db.addShoppingItems('sut 2 l, non 3');
      await db.addShoppingItems('Guruch 5 kg');
      var list = await db.watchShoppingItems().first;
      expect(list.map((s) => s.name), ['Sut 2 l', 'Non 3', 'Guruch 5 kg']);
      expect(list.first.createdBy, 'tom');

      await db.setShoppingChecked(list.first.id, true);
      list = await db.watchShoppingItems().first;
      expect(list.map((s) => s.name), ['Non 3', 'Guruch 5 kg', 'Sut 2 l']);
      expect(list.last.checked, isTrue);
      expect(list.last.checkedBy, 'tom');

      final cleared = await db.clearCheckedShopping();
      expect(cleared, hasLength(1));
      expect(await db.watchShoppingItems().first, hasLength(2));
      await db.restoreShoppingItems(cleared);
      expect(await db.watchShoppingItems().first, hasLength(3));

      await db.renameShoppingItem(list.first.id, 'non 4');
      await db.renameShoppingItem(list.first.id, '   ');
      list = await db.watchShoppingItems().first;
      expect(list.first.name, 'Non 4');
    });

    test('past items are offered once each, newest first', () async {
      await db.addShoppingItems('Sut 2 l');
      await db.addShoppingItems('Non 3');
      await db.addShoppingItems('sut 2 l');
      final list = await db.watchShoppingItems().first;
      await db.deleteShoppingItems([for (final s in list) s.id]);
      expect(await db.watchShoppingItems().first, isEmpty);
      expect(await db.shoppingHistory(), ['Sut 2 l', 'Non 3']);
    });
  });

  test('the list is shared between two phones: what one adds and ticks, '
      'the other sees, with who added it', () async {
    final tom = openDb('tom');
    final muslima = openDb('muslima');
    addTearDown(tom.close);
    addTearDown(muslima.close);

    await muslima.addShoppingItems('Sut 2 l, Non 3');
    await passShopping(muslima, tom, 'muslima');
    var list = await tom.watchShoppingItems().first;
    expect(list.map((s) => s.name), ['Sut 2 l', 'Non 3']);
    expect(list.map((s) => s.createdBy).toSet(), {'muslima'});
    expect(await muslima.dirtyRecords(), isEmpty);

    await tom.setShoppingChecked(list.first.id, true);
    await passShopping(tom, muslima, 'muslima');
    list = await muslima.watchShoppingItems().first;
    expect(list.last.name, 'Sut 2 l');
    expect(list.last.checked, isTrue);
    expect(list.last.checkedBy, 'tom');
  });

  testWidgets('the list opens from the menu, adds and ticks items, and '
      'shows on Home', (tester) async {
    final db = openDb('');
    addTearDown(db.close);
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 2.75;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(OilaMoliyaApp(db: db, home: const AppShell()));
    await settle(tester);
    expect(find.byKey(const Key('shopping-home-card')), findsNothing);

    await tester.tap(find.byKey(const Key('menu')));
    await settle(tester);
    expect(find.text('Oila uchun umumiy roʻyxat'), findsOneWidget);
    await tester.tap(find.text('Bozorlik roʻyxati'));
    await settle(tester);
    expect(find.text('Roʻyxat boʻsh'), findsOneWidget);

    await tester.enterText(
      find.byKey(const Key('shopping-field')),
      'sut 2 l, non 3',
    );
    await settle(tester, rounds: 5);
    await tester.tap(find.byKey(const Key('shopping-add')));
    await settle(tester);
    expect(find.text('Sut 2 l'), findsOneWidget);
    expect(find.text('Non 3'), findsOneWidget);

    await tester.tap(find.text('Sut 2 l'));
    await settle(tester);
    expect(find.text('Olingan · 1'), findsOneWidget);
    expect(find.byKey(const Key('shopping-clear-ticked')), findsOneWidget);

    await tester.tap(find.byType(BackButton));
    await settle(tester);
    expect(find.byKey(const Key('shopping-home-card')), findsOneWidget);
    expect(find.text('Bozorlik roʻyxati · 1 ta'), findsOneWidget);
  });

  testWidgets('Xarid tugadi opens the Add sheet with the ticked items as '
      'the note in Oziq-ovqat, and saving takes them off the list', (
    tester,
  ) async {
    final db = openDb('');
    addTearDown(db.close);
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 2.75;
    addTearDown(tester.view.reset);
    await tester.runAsync(() => db.addShoppingItems('Sut 2 l, Non 3, Guruch'));
    await tester.pumpWidget(OilaMoliyaApp(db: db, home: const AppShell()));
    await settle(tester);
    await tester.tap(find.byKey(const Key('shopping-home-card')));
    await settle(tester);
    await tester.tap(find.text('Sut 2 l'));
    await settle(tester);
    await tester.tap(find.text('Non 3'));
    await settle(tester);
    expect(find.text('Xarid tugadi · 2 ta'), findsOneWidget);
    await tester.tap(find.byKey(const Key('shopping-finish')));
    await settle(tester);
    expect(find.text('Yangi amal'), findsOneWidget);
    for (final k in ['8', '5', '000']) {
      await tester.tap(find.byKey(Key('key-$k')));
    }
    await tester.pump();
    await tester.ensureVisible(find.byKey(const Key('entry-save')));
    await tester.tap(find.byKey(const Key('entry-save')));
    await settle(tester);

    final entries = await tester.runAsync(() => db.watchEntries().first);
    final e = entries!.single;
    expect(e.amount, 85000);
    expect(e.note, 'Sut 2 l, Non 3');
    final categories = await tester.runAsync(
      () => db.watchCategories().first,
    );
    expect(
      categories!.firstWhere((c) => c.id == e.categoryId).name,
      'Oziq-ovqat',
    );
    final left = await tester.runAsync(() => db.watchShoppingItems().first);
    expect(left!.map((s) => s.name), ['Guruch']);
    expect(find.textContaining('2 ta narsa roʻyxatdan'), findsOneWidget);
  });
}
