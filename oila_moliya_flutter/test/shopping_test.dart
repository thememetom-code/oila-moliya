// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:drift/drift.dart' show DatabaseConnection, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:oila_moliya/data/database.dart';
import 'package:oila_moliya/data/shopping_catalog.dart';
import 'package:oila_moliya/main.dart';
import 'package:oila_moliya/ui/shell.dart';

import 'sync_db_test.dart' show openDb;
import 'widget_test.dart' show settle;

const _shopKinds = {
  kindShopping,
  kindShopProduct,
  kindShopTemplate,
  kindShopTrip,
};

/// Sends [from]'s unsent records to [to], as the server does, with the
/// server keeping who made each shopping record.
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
        createdBy: _shopKinds.contains(c.kind) ? user : null,
      ),
  ]);
  await from.markSent(changes);
}

Future<List<ShopView>> views(AppDatabase db) async {
  final own = {for (final p in await db.watchShoppingProducts().first) p.id: p};
  return [
    for (final i in await db.watchShoppingItems().first) shopViewOf(i, own),
  ];
}

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  setUpAll(() async {
    Intl.defaultLocale = 'uz';
    await initializeDateFormatting('uz');
  });

  group('the catalog', () {
    test('has about 150 products, each with its own key and a known unit '
        'and group, and every other name finds its product', () {
      expect(shopCatalog.length, greaterThanOrEqualTo(140));
      expect({
        for (final p in shopCatalog) p.key,
      }, hasLength(shopCatalog.length));
      for (final p in shopCatalog) {
        expect(unitByKey(p.unit), isNotNull, reason: p.key);
        expect(groupByKey(p.group), isNot(groupOther), reason: p.key);
        expect(findProduct(p.name), p, reason: p.name);
      }
      // Ten groups of products, and Boshqa for the rest.
      expect(shopGroups.where((g) => g != groupOther), hasLength(10));
    });

    test('typed lines become a product and a quantity', () {
      String read(String t) {
        final p = parseShoppingLine(t);
        return [
          p.name,
          p.product?.key ?? '',
          qtyLabel(p.quantity, p.unit),
        ].join('|');
      }

      expect(read('sabzi 2 kg'), 'Sariq sabzi|sabzi|2 kg');
      expect(read('3 ta non'), 'Non|non|3 dona');
      expect(read('Non 3'), 'Non|non|3 dona');
      expect(read('sut 1,5 l'), 'Sut|sut|1,5 l');
      expect(read('ikki kilo kartoshka'), 'Kartoshka|kartoshka|2 kg');
      expect(read("bir yarim kilo go'sht"), 'Mol goʻshti|mol_goshti|1,5 kg');
      expect(read('2kg pomidor'), 'Pomidor|pomidor|2 kg');
      expect(read('olmalar 2'), 'Olma|olma|2 kg');
      expect(read('Guruch'), 'Guruch|guruch|');
      expect(read('yangi narsa 4'), 'Yangi narsa||4 dona');
      expect(read('12'), '12||');
    });

    test('quantities step by their unit and read the Uzbek way', () {
      expect(formatQty(1.5), '1,5');
      expect(formatQty(0.25), '0,25');
      expect(formatQty(3), '3');
      expect(stepQty(null, 'kg', up: true), 1);
      expect(stepQty(1, 'kg', up: true), 1.5);
      expect(stepQty(500, 'g', up: false), 400);
      expect(stepQty(1, 'dona', up: false), isNull);
      expect(qtyLabel(2, 'bog'), '2 bogʻ');
    });

    test('splitting still keeps decimals', () {
      expect(splitShoppingText('sut 2 l, non 3,\nguruch 1,5 kg'), [
        'Sut 2 l',
        'Non 3',
        'Guruch 1,5 kg',
      ]);
      expect(splitShoppingText('  ,  \n '), isEmpty);
    });
  });

  group('on one phone', () {
    late AppDatabase db;
    setUp(() => db = openDb('tom'));
    tearDown(() => db.close());

    test('typed items are read into products, the same product is added '
        'together, and ticked ones go below', () async {
      await db.addShoppingItems('sut 1 l, non 3');
      await db.addShoppingItems('Sut 1 l, guruch');
      var list = await views(db);
      expect(list.map((v) => v.label), ['Sut 2 l', 'Non 3 dona', 'Guruch']);
      expect(list.first.emoji, '🥛');
      expect(list.first.group.key, 'sut');
      expect(list.first.item.createdBy, 'tom');

      await db.setShoppingChecked(list.first.item.id, true);
      list = await views(db);
      expect(list.map((v) => v.name), ['Non', 'Guruch', 'Sut']);
      expect(list.last.item.checkedBy, 'tom');

      // A ticked product is bought: adding it again makes a new line.
      await db.addShoppingItems('sut');
      expect((await views(db)).where((v) => v.name == 'Sut'), hasLength(2));
    });

    test('a product not in the catalog is kept as the family\'s own, in '
        'the group it is moved to', () async {
      await db.addShoppingItems('Qora sovun 2');
      var list = await views(db);
      expect(list.single.group, groupOther);
      expect(list.single.productId, 'o:qora sovun');
      await db.updateShoppingItem(
        list.single.item.id,
        name: 'Qora sovun',
        quantity: 2,
        unit: 'dona',
        groupKey: 'uy',
      );
      final own = await db.watchShoppingProducts().first;
      expect(own.single.groupKey, 'uy');
      await db.deleteShoppingItems([list.single.item.id]);
      await db.addShoppingItems('qora sovun');
      list = await views(db);
      expect(list.single.group.key, 'uy');
    });

    test('an item from before the catalog is read from its text, and gets '
        'its product once its quantity changes', () async {
      final now = DateTime.now();
      await db
          .into(db.shoppingItems)
          .insert(
            ShoppingItemsCompanion.insert(
              id: 'old',
              name: 'Sut 2 l',
              createdAt: now,
              updatedAt: now,
            ),
          );
      var v = (await views(db)).single;
      expect(v.label, 'Sut 2 l');
      expect(v.item.productId, isNull);
      await db.setShoppingQuantity('old', 2.5, 'l');
      v = (await views(db)).single;
      expect(v.item.productId, 'sut');
      expect(v.item.name, 'Sut');
      expect(v.label, 'Sut 2,5 l');
    });

    test('a catalog product picked twice stays one line; favourites, '
        'templates and trips are kept', () async {
      final sabzi = ShopLine.product(productByKey('sabzi')!);
      final id = await db.addShoppingProduct(sabzi);
      expect(await db.addShoppingProduct(sabzi), id);
      expect((await views(db)).single.label, 'Sariq sabzi 1 kg');

      await db.setShoppingFavorite(sabzi, true);
      var products = await db.watchShoppingProducts().first;
      expect(products.single.favorite, isTrue);
      await db.setShoppingFavorite(sabzi, false);
      products = await db.watchShoppingProducts().first;
      expect(products.single.favorite, isFalse);

      await db.addShoppingItems('non 2');
      await db.saveShoppingTemplate('haftalik bozor', [
        for (final v in await views(db)) v.line,
      ]);
      final template = (await db.watchShoppingTemplates().first).single;
      expect(template.name, 'Haftalik bozor');
      await db.deleteShoppingItems([id]);
      final added = await db.addShoppingLines(
        decodeShopLines(template.itemsJson),
      );
      // Non is already waiting, so only its quantity grows.
      expect(added, hasLength(2));
      expect((await views(db)).map((v) => v.label), [
        'Non 4 dona',
        'Sariq sabzi 1 kg',
      ]);

      await db.recordShoppingTrip([
        for (final v in await views(db)) v.line,
      ], entryId: 'e1');
      final trip = (await db.watchShoppingTrips().first).single;
      expect(trip.entryId, 'e1');
      expect(decodeShopLines(trip.itemsJson).map((l) => l.label), [
        'Non 4 dona',
        'Sariq sabzi 1 kg',
      ]);
    });

    test('a trip kept by the Telegram bot, with text only, is read from '
        'its text', () {
      final lines = decodeShopLines(
        '[{"name":"Sut 2 l"},{"name":"Qora sovun","productId":"o:qora sovun",'
        '"group":"uy","quantity":2,"unit":"dona"}]',
      );
      expect(lines.map((l) => '${l.emoji} ${l.label}'), [
        '🥛 Sut 2 l',
        '🧴 Qora sovun 2 dona',
      ]);
    });
  });

  test('the list, products, templates and trips are shared between two '
      'phones', () async {
    final tom = openDb('tom');
    final muslima = openDb('muslima');
    addTearDown(tom.close);
    addTearDown(muslima.close);

    await muslima.addShoppingItems('Sut 2 l, Qora sovun');
    await muslima.saveShoppingTemplate('Bayram', [
      ShopLine.product(productByKey('tort')!),
    ]);
    await muslima.recordShoppingTrip([ShopLine.parse('non 3')]);
    await passShopping(muslima, tom, 'muslima');
    final list = await views(tom);
    expect(list.map((v) => v.label), ['Sut 2 l', 'Qora sovun']);
    expect(list.map((v) => v.item.createdBy).toSet(), {'muslima'});
    expect((await tom.watchShoppingProducts().first).single.name, 'Qora sovun');
    expect(
      (await tom.watchShoppingTemplates().first).single.createdBy,
      'muslima',
    );
    expect((await tom.watchShoppingTrips().first).single.createdBy, 'muslima');
    expect(await muslima.dirtyRecords(), isEmpty);

    await tom.setShoppingQuantity(list.first.item.id, 3, 'l');
    await tom.setShoppingChecked(list.first.item.id, true);
    await passShopping(tom, muslima, 'muslima');
    final back = await views(muslima);
    expect(back.last.label, 'Sut 3 l');
    expect(back.last.item.checkedBy, 'tom');
  });

  test('a phone from before the Smart list keeps its list when it is '
      'updated', () async {
    final old = AppDatabase(
      DatabaseConnection(
        NativeDatabase.memory(
          setup: (raw) {
            raw.execute('''
CREATE TABLE shopping_items (id TEXT NOT NULL PRIMARY KEY, name TEXT NOT NULL,
  checked INTEGER NOT NULL DEFAULT 0, checked_by TEXT NOT NULL DEFAULT '',
  created_by TEXT NOT NULL DEFAULT '', created_at INTEGER NOT NULL,
  updated_at INTEGER NOT NULL, deleted INTEGER NOT NULL DEFAULT 0,
  dirty INTEGER NOT NULL DEFAULT 1);
CREATE TABLE settings ("key" TEXT NOT NULL PRIMARY KEY, value TEXT NOT NULL);
INSERT INTO shopping_items VALUES ('s1','Non 3',0,'','tom',1766000000,1766000000,0,0);
PRAGMA user_version = 9;
''');
          },
        ),
        closeStreamsSynchronously: true,
      ),
      currentUser: () => 'tom',
    );
    addTearDown(old.close);
    final v = (await views(old)).single;
    expect(v.label, 'Non 3 dona');
    expect(v.group.key, 'non');
    await old.saveShoppingTemplate('Nonushta', [v.line]);
    expect(await old.watchShoppingTemplates().first, hasLength(1));
  });

  Future<void> openApp(WidgetTester tester, AppDatabase db) async {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 2.75;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(OilaMoliyaApp(db: db, home: const AppShell()));
    await settle(tester);
  }

  testWidgets('the list opens from the menu, reads typed items into '
      'groups with quantities, ticks them, and shows on Home', (tester) async {
    final db = openDb('');
    addTearDown(db.close);
    await openApp(tester, db);
    expect(find.byKey(const Key('shopping-home-card')), findsNothing);

    await tester.tap(find.byKey(const Key('menu')));
    await settle(tester);
    expect(find.text('Oila uchun umumiy roʻyxat'), findsOneWidget);
    await tester.tap(find.text('Bozorlik roʻyxati'));
    await settle(tester);
    expect(find.text('Roʻyxat boʻsh'), findsOneWidget);

    await tester.enterText(
      find.byKey(const Key('shopping-field')),
      'sut 2 l, non 3, sabzi 1 kg',
    );
    await settle(tester, rounds: 5);
    await tester.tap(find.byKey(const Key('shopping-add')));
    await settle(tester);
    expect(find.text('Sut'), findsOneWidget);
    expect(find.text('2 l'), findsOneWidget);
    expect(find.text('3 dona'), findsOneWidget);
    expect(find.text('Sut va tuxum'), findsWidgets);
    expect(find.text('Sabzavot va koʻkat'), findsWidgets);
    expect(find.text('0/3'), findsOneWidget);

    await tester.tap(find.byKey(const Key('qty-Sut-plus')));
    await settle(tester);
    expect(find.text('2,5 l'), findsOneWidget);

    await tester.tap(find.text('Sut'));
    await settle(tester);
    expect(find.text('1/3'), findsOneWidget);
    expect(find.text('Xarid tugadi · 1 ta'), findsOneWidget);

    // One group at a time.
    await tester.ensureVisible(
      find.byKey(const Key('shopping-filter-sabzavot')),
    );
    await settle(tester, rounds: 3);
    await tester.tap(find.byKey(const Key('shopping-filter-sabzavot')));
    await settle(tester);
    expect(find.byKey(const Key('shopping-item-Sut')), findsNothing);
    expect(find.byKey(const Key('shopping-item-Sariq sabzi')), findsOneWidget);

    await tester.tap(find.byType(BackButton));
    await settle(tester);
    expect(find.byKey(const Key('shopping-home-card')), findsOneWidget);
    expect(find.text('Bozorlik roʻyxati · 2 ta'), findsOneWidget);
  });

  testWidgets('the catalog puts products on the list with − and +, finds '
      'them by search, and keeps favourites', (tester) async {
    final db = openDb('');
    addTearDown(db.close);
    await openApp(tester, db);
    await tester.tap(find.byKey(const Key('menu')));
    await settle(tester);
    await tester.tap(find.text('Bozorlik roʻyxati'));
    await settle(tester);

    await tester.tap(find.byKey(const Key('shopping-catalog')));
    await settle(tester);
    Finder inCell(String text) => find.descendant(
      of: find.byKey(const Key('product-sabzi')),
      matching: find.text(text),
    );
    await tester.tap(find.byKey(const Key('product-sabzi')));
    await settle(tester);
    expect(inCell('1 kg'), findsOneWidget);
    await tester.tap(find.byKey(const Key('product-sabzi-plus')));
    await settle(tester);
    expect(inCell('1,5 kg'), findsOneWidget);

    await tester.tap(find.byKey(const Key('favorite-sabzi')));
    await settle(tester);
    expect(find.text('Sevimlilar'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('catalog-search')), 'tuxu');
    await settle(tester, rounds: 5);
    await tester.tap(find.byKey(const Key('product-tuxum')));
    await settle(tester);

    await tester.enterText(
      find.byKey(const Key('catalog-search')),
      'qora sovun',
    );
    await settle(tester, rounds: 5);
    await tester.tap(find.byKey(const Key('catalog-add-typed')));
    await settle(tester);

    await tester.tap(find.byKey(const Key('catalog-done')));
    await settle(tester);
    final list = await tester.runAsync(() => views(db));
    expect(list!.map((v) => v.label), [
      'Sariq sabzi 1,5 kg',
      'Tuxum 1 dona',
      'Qora sovun',
    ]);
    expect(find.text('Sariq sabzi'), findsOneWidget);
  });

  testWidgets('Xarid tugadi saves one expense and the trip, and the trip '
      'can be bought again from the history', (tester) async {
    final db = openDb('');
    addTearDown(db.close);
    await tester.runAsync(() => db.addShoppingItems('Sut 2 l, Non 3, Guruch'));
    await openApp(tester, db);
    await tester.tap(find.byKey(const Key('shopping-home-card')));
    await settle(tester);
    await tester.tap(find.byKey(const Key('shopping-item-Sut')));
    await settle(tester);
    await tester.tap(find.byKey(const Key('shopping-item-Non')));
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

    final e = (await tester.runAsync(() => db.watchEntries().first))!.single;
    expect(e.amount, 85000);
    expect(e.note, 'Sut 2 l, Non 3 dona');
    final left = await tester.runAsync(() => views(db));
    expect(left!.map((v) => v.name), ['Guruch']);
    final trip = (await tester.runAsync(
      () => db.watchShoppingTrips().first,
    ))!.single;
    expect(trip.entryId, e.id);

    await tester.tap(find.byKey(const Key('shopping-history')));
    await settle(tester);
    expect(find.text('Xaridlar tarixi'), findsOneWidget);
    expect(find.text('2 ta'), findsOneWidget);
    await tester.tap(find.byKey(Key('trip-${trip.id}')));
    await settle(tester);
    await tester.tap(find.byKey(const Key('trip-again')));
    await settle(tester);
    final again = await tester.runAsync(() => views(db));
    expect(again!.map((v) => v.label), ['Guruch', 'Sut 2 l', 'Non 3 dona']);
  });

  testWidgets('the list is saved as a template and fills the list again', (
    tester,
  ) async {
    final db = openDb('');
    addTearDown(db.close);
    await tester.runAsync(() => db.addShoppingItems('Sut 2 l, Non 3'));
    await openApp(tester, db);
    await tester.tap(find.byKey(const Key('shopping-home-card')));
    await settle(tester);
    await tester.tap(find.byKey(const Key('shopping-templates')));
    await settle(tester);
    expect(find.text('Hali shablon yoʻq.'), findsOneWidget);
    await tester.tap(find.byKey(const Key('template-save-current')));
    await settle(tester);
    await tester.enterText(
      find.byKey(const Key('template-name')),
      'Haftalik bozor',
    );
    await tester.tap(find.byKey(const Key('template-name-save')));
    await settle(tester);
    expect(find.text('Haftalik bozor'), findsOneWidget);

    final items = await tester.runAsync(() => db.watchShoppingItems().first);
    await tester.runAsync(
      () => db.deleteShoppingItems([for (final i in items!) i.id]),
    );
    await settle(tester);
    await tester.tap(find.byKey(const Key('template-Haftalik bozor')));
    await settle(tester);
    expect(find.text('2 ta narsa roʻyxatga qoʻshildi'), findsOneWidget);
    final back = await tester.runAsync(() => views(db));
    expect(back!.map((v) => v.label), ['Sut 2 l', 'Non 3 dona']);
  });
}
