// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:drift/drift.dart' show DatabaseConnection, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:oila_moliya/cheque/cheque.dart';
import 'package:oila_moliya/cheque/cheque_screen.dart';
import 'package:oila_moliya/data/database.dart';
import 'package:oila_moliya/data/shopping_catalog.dart';
import 'package:oila_moliya/main.dart';
import 'package:oila_moliya/ui/shell.dart';
import 'package:oila_moliya/ui/shopping_trip_sheet.dart';
import 'package:oila_moliya/ui/shopping_voice.dart';

import 'sync_db_test.dart' show openDb;
import 'cheque_test.dart' show samplePage;
import 'widget_test.dart' show settle;

/// A cheque page's text as the phone reads it, with each item's fields.
const fullPage = '''
Savdo cheki/Sotuv
"ANGLESEY FOOD" MAS`ULIYATI CHEKLANGAN JAMIYAT XORIJIY KORXONA
Toshkent viloyati, Ohangaron 202099756
LG420211641614
Chek raqami: 96020
13.11.2026 17:45:00
Nomi\tSoni\tNarxi
Kartoshka sariq tortilgan
365 kun 3kg\t1\t18,990.00
QQS qiymati\t2034.64
QQS foizi\t12 %
Chegirma/Boshqa\t0/0
Shtrix kodi\t4780094935452
MXIK kodi\t00701001001000000
MXIK nomi\tKartoshka
O'lchov birligi\tқоп=3 килограмм
Markirovka kodi
Komitent STIR/JSHSHIR\t0
Mol Go'shti shilingan suyak, kg (Qoz)\t0.906\t45,291.00
QQS qiymati\t4852.61
QQS foizi\t12 %
MXIK nomi\tQoramol suyagi
Komitent STIR/JSHSHIR\t0
Shokolad Alpen Gold 90g\t2\t30,000.00
QQS qiymati\t3214.29
MXIK nomi\tShokolad
Komitent STIR/JSHSHIR\t0
Bank kartalari\t94,281.00
Jami to'lov\t94,281.00
''';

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

  group('prices', () {
    test('a cheque page\'s items are read with their class names', () {
      final sample = parseChequeText(samplePage)!;
      expect(sample.items.map((i) => '${i.name}|${i.quantity}|${i.price}'), [
        'Kartoshka 3kg|1.0|18990',
        'Tuxum 30 dona|1.0|49800',
      ]);
      final full = parseChequeText(fullPage)!;
      expect(full.total, 94281);
      expect(
        full.items.map((i) => '${i.name}|${i.quantity}|${i.price}|${i.mxik}'),
        [
          'Kartoshka sariq tortilgan 365 kun 3kg|1.0|18990|Kartoshka',
          "Mol Go'shti shilingan suyak, kg (Qoz)|0.906|45291|Qoramol suyagi",
          'Shokolad Alpen Gold 90g|2.0|30000|Shokolad',
        ],
      );
    });

    test('a cheque line finds its product, and a pack counts in its unit', () {
      expect(
        matchChequeProduct(
          'Kartoshka sariq tortilgan 365 kun 3kg',
          'Kartoshka',
        )?.key,
        'kartoshka',
      );
      expect(
        matchChequeProduct(
          "Mol Go'shti shilingan suyak, kg (Qoz)",
          'Qoramol suyagi',
        )?.key,
        'mol_goshti',
      );
      expect(matchChequeProduct('Batareya AA', null)?.key, 'batareya');
      expect(matchChequeProduct('XYZ 123', 'Boshqa narsa'), isNull);
      expect(chequeQty('Kartoshka 3kg', 1, 'kg'), 3);
      expect(chequeQty('Pomidor', 0.906, 'kg'), 0.906);
    });

    test('the last price is kept per unit and gives a cost for any '
        'quantity', () {
      final prices = latestPrices([
        TripPrices(DateTime(2026, 12, 1), 'Bozor', [
          const ShopLine(
            name: 'Sariq sabzi',
            groupKey: 'sabzavot',
            productId: 'sabzi',
            quantity: 2,
            unit: 'kg',
            price: 12000,
          ),
        ]),
        TripPrices(DateTime(2026, 11, 1), null, [
          const ShopLine(
            name: 'Sariq sabzi',
            groupKey: 'sabzavot',
            productId: 'sabzi',
            quantity: 1,
            unit: 'kg',
            price: 4000,
          ),
          const ShopLine(
            name: 'Non',
            groupKey: 'non',
            productId: 'non',
            price: 9000,
          ),
        ]),
      ]);
      expect(prices['sabzi']!.store, 'Bozor');
      expect(prices['sabzi']!.costOf(3, 'kg'), 18000);
      expect(prices['sabzi']!.costOf(500, 'g'), 3000);
      expect(prices['sabzi']!.costOf(2, 'dona'), isNull);
      expect(prices['non']!.costOf(null, null), 9000);
      expect(prices['non']!.isOld(DateTime(2027, 1, 2)), isTrue);
    });

    test('a trip splits into one part per category', () {
      ShopLine l(String g, int? price) =>
          ShopLine(name: g, groupKey: g, price: price);
      String? cat(String g) => switch (g) {
        'uy' => 'home',
        _ => 'food',
      };
      String show(List<TripPart> parts) =>
          [for (final p in parts) '${p.categoryId}=${p.amount}'].join(' ');

      expect(
        show(
          splitTrip(
            lines: [l('sabzavot', 10000), l('sut', 5000), l('uy', 20000)],
            total: 35000,
            categoryOf: cat,
            foodCategory: 'food',
          ),
        ),
        'food=15000 home=20000',
      );
      // What the prices leave goes to the unpriced items' category.
      expect(
        show(
          splitTrip(
            lines: [l('sabzavot', 10000), l('uy', null)],
            total: 40000,
            categoryOf: cat,
            foodCategory: 'food',
          ),
        ),
        'food=10000 home=30000',
      );
      // A discount comes off the biggest part.
      expect(
        show(
          splitTrip(
            lines: [l('sabzavot', 10000), l('uy', 20000)],
            total: 29000,
            categoryOf: cat,
            foodCategory: 'food',
          ),
        ),
        'food=10000 home=19000',
      );
      // Nothing priced: one expense.
      expect(
        show(
          splitTrip(
            lines: [l('sabzavot', null), l('sut', null)],
            total: 50000,
            categoryOf: cat,
            foodCategory: 'food',
          ),
        ),
        'food=50000',
      );
    });
  });

  group('smart help', () {
    test('what was said splits into items with their quantities', () {
      String read(String said) => [
        for (final p in splitSpokenText(said)) ShopLine.parse(p).label,
      ].join(' | ');
      expect(
        read('ikki kilo sabzi uchta non bir litr sut'),
        'Sariq sabzi 2 kg | Non 3 dona | Sut 1 l',
      );
      expect(
        read('sabzi ikki kilo non uch sut'),
        'Sariq sabzi 2 kg | Non 3 dona | Sut',
      );
      expect(read('non sut tuxum'), 'Non | Sut | Tuxum');
      expect(read('kartoshka va piyoz'), 'Kartoshka | Piyoz');
      expect(read('qora sovun'), 'Qora sovun');
      expect(
        read("yarim kilo go'sht besh dona tuxum"),
        'Mol goʻshti 0,5 kg | Tuxum 5 dona',
      );
    });

    test('a product bought on three trips is suggested once its usual '
        'gap has passed', () {
      TripPrices trip(int day, List<String> names) => TripPrices(
        DateTime(2027, 1, day),
        null,
        [for (final n in names) ShopLine.parse(n)],
      );
      final trips = [
        trip(1, ['non 2', 'guruch 5 kg']),
        trip(3, ['non 2']),
        trip(5, ['non 3']),
        trip(6, ['guruch 5 kg']),
      ];
      // Non every 2 days, last on the 5th; guruch only twice.
      expect(dueProducts(trips, DateTime(2027, 1, 6)), isEmpty);
      final due = dueProducts(trips, DateTime(2027, 1, 7, 12));
      expect(due.map((d) => '${d.line.label} ${d.everyDays}'), [
        'Non 3 dona 2',
      ]);
    });
  });

  test('the food report adds up a month by group and product, and compares '
      'prices with the month before', () {
    const meat = ShopLine(
      name: 'Mol goʻshti',
      groupKey: 'gosht',
      productId: 'mol_goshti',
    );
    ShopLine priced(ShopLine l, double q, String unit, int price) => ShopLine(
      name: l.name,
      groupKey: l.groupKey,
      productId: l.productId,
      quantity: q,
      unit: unit,
      price: price,
    );
    final report = foodReport(
      [
        TripPrices(DateTime(2026, 12, 20), null, [
          priced(meat, 1, 'kg', 100000),
        ]),
        TripPrices(DateTime(2027, 1, 5), 'Bozor', [
          priced(meat, 1, 'kg', 110000),
          ShopLine.parse('sut 2 l').withPrice(24000),
        ]),
        TripPrices(DateTime(2027, 1, 20), null, [
          priced(meat, 1, 'kg', 106000),
          const ShopLine(
            name: 'Shokolad',
            groupKey: 'shirin',
            productId: 'shokolad',
            price: 15000,
            unplanned: true,
          ),
          const ShopLine(name: 'Guruch', groupKey: 'baqqol'),
        ]),
      ],
      2027,
      1,
    );
    expect(report.trips, 2);
    expect(report.priced, 255000);
    expect(report.unplanned, 15000);
    expect(
      [for (final (g, v) in report.byGroup) '${g.key}=$v'],
      [
        'gosht=216000',
        'sut=24000',
        'shirin=15000',
      ],
    );
    expect(report.top.first.$1.name, 'Mol goʻshti');
    expect(
      [for (final (l, p) in report.changes) '${l.name} $p'],
      [
        'Mol goʻshti 8',
      ],
    );
    expect(foodReport(const [], 2027, 1).isEmpty, isTrue);
  });

  test('voice finds Uzbek among the phone\'s languages and names each '
      'problem', () {
    for (final typed in ['Non2 ta', 'non2', 'Non, 2 ta']) {
      final l = ShopLine.parse(typed);
      expect(
        (l.name, l.quantity, l.productId),
        ('Non', 2.0, 'non'),
        reason: typed,
      );
    }
    expect(ShopLine.parse('sut 1,5 l').quantity, 1.5);
    expect(uzbekLocale(['en_US', 'ru_RU', 'uz_UZ']), 'uz_UZ');
    expect(uzbekLocale(['en-US', 'uz-Latn-UZ']), 'uz-Latn-UZ');
    expect(uzbekLocale(['en_US', 'ru_RU']), isNull);
    expect(voiceProblem('error_language_unavailable'), contains('Oʻzbek'));
    expect(voiceProblem('error_network'), startsWith('Internet'));
    expect(voiceProblem('error_permission'), contains('ruxsat'));
    expect(voiceProblem('error_odd'), contains('error_odd'));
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

  testWidgets('Xarid tugadi takes a price per item, splits the trip by '
      'the groups\' categories, and the trip can be bought again', (
    tester,
  ) async {
    final db = openDb('');
    addTearDown(db.close);
    await tester.runAsync(
      () => db.addShoppingItems('Sut 2 l, Sovun 3, Guruch'),
    );
    await openApp(tester, db);
    await tester.tap(find.byKey(const Key('shopping-home-card')));
    await settle(tester);

    // Uy-roʻzgʻor goes to Boshqa.
    await tester.tap(find.byKey(const Key('shopping-more')));
    await settle(tester);
    await tester.tap(find.byKey(const Key('shopping-groups')));
    await settle(tester);
    await tester.tap(find.byKey(const Key('group-uy')));
    await settle(tester);
    await tester.tap(find.byKey(const Key('group-category-Boshqa')));
    await settle(tester);
    await tester.tap(find.byType(BackButton));
    await settle(tester);

    await tester.tap(find.byKey(const Key('shopping-item-Sut')));
    await settle(tester);
    await tester.tap(find.byKey(const Key('shopping-item-Sovun')));
    await settle(tester);
    await tester.tap(find.byKey(const Key('shopping-finish')));
    await settle(tester);
    await tester.enterText(
      find.byKey(const Key('trip-price-Sut')),
      '24000',
    );
    await tester.enterText(
      find.byKey(const Key('trip-price-Sovun')),
      '15000',
    );
    await settle(tester, rounds: 5);
    expect(find.text('2 ta xarajat boʻladi'), findsOneWidget);
    await tester.ensureVisible(find.byKey(const Key('trip-save')));
    await tester.tap(find.byKey(const Key('trip-save')));
    await settle(tester);

    final entries = (await tester.runAsync(() => db.watchEntries().first))!;
    final categories = (await tester.runAsync(
      () => db.watchCategories().first,
    ))!;
    String cat(String? id) => categories.firstWhere((c) => c.id == id).name;
    expect(
      {for (final e in entries) cat(e.categoryId): (e.amount, e.note)},
      {
        'Oziq-ovqat': (24000, 'Sut 2 l'),
        'Boshqa': (15000, 'Sovun 3 dona'),
      },
    );
    expect(find.textContaining('2 ta xarajat saqlandi'), findsOneWidget);
    final left = await tester.runAsync(() => views(db));
    expect(left!.map((v) => v.name), ['Guruch']);
    final trip = (await tester.runAsync(
      () => db.watchShoppingTrips().first,
    ))!.single;
    expect(trip.total, 39000);
    expect(trip.entryIds!.split(','), hasLength(2));

    // The price is learned: 2 l of milk for 24 000 is 12 000 a litre.
    await tester.runAsync(() => db.addShoppingItems('sut 3 l'));
    await settle(tester);
    expect(
      tester.widget<Text>(find.byKey(const Key('shopping-estimate'))).data,
      '≈ 36\u00A0000 soʻm',
    );
    expect(find.text('1 ta narsaning narxi hali nomaʼlum'), findsOneWidget);

    await tester.tap(find.byKey(const Key('shopping-history')));
    await settle(tester);
    expect(find.text('39\u00A0000 soʻm'), findsOneWidget);
    await tester.tap(find.byKey(Key('trip-${trip.id}')));
    await settle(tester);
    await tester.tap(find.byKey(const Key('trip-again')));
    await settle(tester);
    final again = await tester.runAsync(() => views(db));
    expect(again!.map((v) => v.label), ['Guruch', 'Sut 5 l', 'Sovun 3 dona']);
  });

  testWidgets('a scanned cheque fills each item\'s price, keeps what was not '
      'on the list, and its total', (tester) async {
    addTearDown(() {
      ChequeTestHooks.fakeScan = null;
      ChequeTestHooks.fakePageText = null;
    });
    final db = openDb('');
    addTearDown(db.close);
    await tester.runAsync(
      () => db.addShoppingItems('kartoshka 3 kg, mol goʻshti 1 kg'),
    );
    await openApp(tester, db);
    await tester.tap(find.byKey(const Key('shopping-home-card')));
    await settle(tester);
    await tester.tap(find.byKey(const Key('shopping-item-Kartoshka')));
    await settle(tester);
    await tester.tap(find.byKey(const Key('shopping-item-Mol goʻshti')));
    await settle(tester);
    await tester.tap(find.byKey(const Key('shopping-finish')));
    await settle(tester);

    ChequeTestHooks.fakeScan = () =>
        'https://ofd.soliq.uz/check?t=LG420211641614&r=96020&c=20261113174500&s=1';
    ChequeTestHooks.fakePageText = (_) async => fullPage;
    await tester.tap(find.byKey(const Key('trip-scan')));
    await settle(tester, rounds: 30);
    expect(find.text('Chekdan 3 ta narsa oʻqildi.'), findsOneWidget);
    expect(find.text('Roʻyxatda yoʻq edi · 1'), findsOneWidget);
    await tester.ensureVisible(find.byKey(const Key('trip-save')));
    await tester.tap(find.byKey(const Key('trip-save')));
    await settle(tester);

    final e = (await tester.runAsync(() => db.watchEntries().first))!.single;
    expect(e.amount, 94281);
    expect(e.date, DateTime(2026, 11, 13));
    expect(e.note, startsWith('ANGLESEY FOOD: Kartoshka 3 kg'));
    final trip = (await tester.runAsync(
      () => db.watchShoppingTrips().first,
    ))!.single;
    expect(trip.store, 'ANGLESEY FOOD');
    final lines = decodeShopLines(trip.itemsJson);
    expect(lines.map((l) => '${l.name}|${l.price}|${l.unplanned}'), [
      'Kartoshka|18990|false',
      'Mol goʻshti|45291|false',
      'Shokolad|30000|true',
    ]);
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

  testWidgets('items are added by voice, and Vaqti keldi offers what is '
      'bought regularly', (tester) async {
    addTearDown(() => ShoppingVoice.fake = null);
    final db = openDb('');
    addTearDown(db.close);
    await tester.runAsync(() async {
      final now = DateTime.now();
      for (final days in [7, 5, 3]) {
        await db
            .into(db.shoppingTrips)
            .insert(
              ShoppingTripsCompanion.insert(
                id: 'trip-$days',
                finishedAt: now.subtract(Duration(days: days)),
                itemsJson: encodeShopLines([ShopLine.parse('non 2')]),
                createdAt: now,
                updatedAt: now,
              ),
            );
      }
    });
    await openApp(tester, db);
    await tester.tap(find.byKey(const Key('menu')));
    await settle(tester);
    await tester.tap(find.text('Bozorlik roʻyxati'));
    await settle(tester);

    expect(find.text('Vaqti keldi'), findsOneWidget);
    expect(find.text('Non · har 2 kunda'), findsOneWidget);
    await tester.tap(find.byKey(const Key('due-non')));
    await settle(tester);
    expect(find.text('Vaqti keldi'), findsNothing);
    var list = await tester.runAsync(() => views(db));
    expect(list!.map((v) => v.label), ['Non 2 dona']);

    ShoppingVoice.fake = () async => 'ikki kilo sabzi uchta tuxum';
    await tester.tap(find.byKey(const Key('shopping-voice')));
    await settle(tester);
    list = await tester.runAsync(() => views(db));
    expect(list!.map((v) => v.label), [
      'Non 2 dona',
      'Sariq sabzi 2 kg',
      'Tuxum 3 dona',
    ]);
    expect(
      find.text('Sariq sabzi 2 kg, Tuxum 3 dona qoʻshildi'),
      findsOneWidget,
    );

    // Taken off the list, it is suggested again; the cross hides it.
    await tester.runAsync(
      () => db.deleteShoppingItems([list!.first.item.id]),
    );
    await settle(tester);
    expect(find.byKey(const Key('due-non')), findsOneWidget);
    final chip = tester.widget<InputChip>(find.byKey(const Key('due-non')));
    chip.onDeleted!();
    await settle(tester);
    expect(find.byKey(const Key('due-non')), findsNothing);
  });

  testWidgets('Hisobot shows the month\'s food report, and it opens whole', (
    tester,
  ) async {
    final db = openDb('');
    addTearDown(db.close);
    await tester.runAsync(() async {
      final now = DateTime.now();
      await db.recordShoppingTrip(
        [
          ShopLine.parse('sut 2 l').withPrice(24000),
          ShopLine.parse('non 3').withPrice(9000),
        ],
        total: 33000,
        at: DateTime(now.year, now.month, 1, 12),
      );
    });
    await openApp(tester, db);
    await tester.tap(find.text('Hisobot'));
    await settle(tester);
    expect(find.byKey(const Key('food-report-card')), findsOneWidget);
    await tester.ensureVisible(find.byKey(const Key('food-report-card')));
    await tester.tap(find.byKey(const Key('food-report-card')));
    await settle(tester);
    expect(
      tester.widget<Text>(find.byKey(const Key('food-report-total'))).data,
      '33\u00A0000 soʻm',
    );
    expect(find.text('Sut va tuxum'), findsOneWidget);
    expect(find.text('1. Sut'), findsOneWidget);
  });
}
