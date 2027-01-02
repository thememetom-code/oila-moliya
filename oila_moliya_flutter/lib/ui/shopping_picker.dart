// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../data/shopping_catalog.dart';
import 'catalog.dart';
import 'shopping_screen.dart';

/// Opens the product catalog: search, favourites, products by group. A tap
/// puts a product on the list; − and + change how much.
Future<void> showShoppingPicker(BuildContext context) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => const ShoppingPicker(),
    );

class ShoppingPicker extends StatefulWidget {
  const ShoppingPicker({super.key});

  @override
  State<ShoppingPicker> createState() => _ShoppingPickerState();
}

class _ShoppingPickerState extends State<ShoppingPicker> {
  final _search = TextEditingController();
  String _group = shopGroups.first.key;

  @override
  void initState() {
    super.initState();
    _search.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  /// Every product the family can pick: the catalog's and their own.
  List<ShopLine> _all(Catalog catalog) => [
    for (final p in shopCatalog) ShopLine.product(p),
    for (final p in catalog.shoppingProducts)
      if (isOwnProductId(p.id))
        ShopLine(
          name: p.name,
          groupKey: p.groupKey,
          productId: p.id,
          quantity: unitByKey(p.unit)?.start,
          unit: p.unit,
        ),
  ];

  @override
  Widget build(BuildContext context) {
    final catalog = Catalog.of(context);
    final all = _all(catalog);
    final favorites = [
      for (final l in all)
        if (catalog.shoppingProductById[l.productId]?.favorite ?? false) l,
    ];
    final query = _search.text.trim();
    final List<ShopLine> shown;
    if (query.isNotEmpty) {
      final q = normalizeShopName(query);
      final fromCatalog = {for (final p in searchProducts(query)) p.key};
      shown = [
        for (final p in searchProducts(query)) ShopLine.product(p),
        for (final l in all)
          if (isOwnProductId(l.productId) &&
              !fromCatalog.contains(l.productId) &&
              normalizeShopName(l.name).contains(q))
            l,
      ];
    } else {
      shown = [
        for (final l in all)
          if (l.groupKey == _group) l,
      ];
    }
    final typedIsNew =
        query.isNotEmpty &&
        findProduct(parseShoppingLine(query).name) == null &&
        !all.any(
          (l) =>
              normalizeShopName(l.name) ==
              normalizeShopName(parseShoppingLine(query).name),
        );
    final groupsWithProducts = [
      for (final g in shopGroups)
        if (all.any((l) => l.groupKey == g.key)) g,
    ];

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.92,
      maxChildSize: 0.95,
      minChildSize: 0.5,
      builder: (context, scroll) => Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Row(
              children: [
                const Expanded(
                  child: Text(
                    'Katalog',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
                  ),
                ),
                FilledButton(
                  key: const Key('catalog-done'),
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Tayyor'),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: TextField(
              key: const Key('catalog-search'),
              controller: _search,
              decoration: InputDecoration(
                hintText: 'Qidirish: sabzi, non, sut…',
                prefixIcon: const Icon(Icons.search_rounded),
                isDense: true,
                suffixIcon: query.isEmpty
                    ? null
                    : IconButton(
                        tooltip: 'Tozalash',
                        icon: const Icon(Icons.close_rounded),
                        onPressed: _search.clear,
                      ),
              ),
            ),
          ),
          if (query.isEmpty)
            SizedBox(
              height: 52,
              child: ListView(
                key: const Key('catalog-groups'),
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                children: [
                  for (final g in groupsWithProducts)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        key: Key('catalog-group-${g.key}'),
                        avatar: Text(g.emoji),
                        label: Text(g.name),
                        selected: g.key == _group,
                        onSelected: (_) => setState(() => _group = g.key),
                      ),
                    ),
                ],
              ),
            ),
          Expanded(
            child: CustomScrollView(
              controller: scroll,
              slivers: [
                if (query.isEmpty && favorites.isNotEmpty) ...[
                  const _Heading('Sevimlilar'),
                  _Grid(lines: favorites),
                  const _Heading('Katalog'),
                ],
                if (typedIsNew)
                  SliverToBoxAdapter(
                    child: ListTile(
                      key: const Key('catalog-add-typed'),
                      leading: const Icon(Icons.add_circle_outline_rounded),
                      title: Text(
                        '"${parseShoppingLine(query).name}" ni qoʻshish',
                      ),
                      subtitle: const Text(
                        'Oilangizning oʻz mahsuloti sifatida saqlanadi',
                      ),
                      onTap: () async {
                        await catalog.db.addShoppingItems(query);
                        _search.clear();
                      },
                    ),
                  ),
                if (shown.isEmpty && !typedIsNew)
                  const SliverToBoxAdapter(
                    child: Padding(
                      padding: EdgeInsets.all(24),
                      child: Center(child: Text('Hech narsa topilmadi')),
                    ),
                  ),
                _Grid(lines: shown),
                const SliverToBoxAdapter(child: SizedBox(height: 24)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Heading extends StatelessWidget {
  const _Heading(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => SliverToBoxAdapter(
    child: Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: Text(
        text,
        style: TextStyle(
          fontWeight: FontWeight.w700,
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        ),
      ),
    ),
  );
}

class _Grid extends StatelessWidget {
  const _Grid({required this.lines});

  final List<ShopLine> lines;

  @override
  Widget build(BuildContext context) => SliverPadding(
    padding: const EdgeInsets.symmetric(horizontal: 12),
    sliver: SliverGrid(
      gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: 124,
        mainAxisExtent: 150,
        crossAxisSpacing: 8,
        mainAxisSpacing: 8,
      ),
      delegate: SliverChildBuilderDelegate(
        (context, i) => _ProductCell(line: lines[i]),
        childCount: lines.length,
      ),
    ),
  );
}

/// One product: tap to put it on the list (or add one more step), the
/// heart for favourites, and − and + once it is on the list.
class _ProductCell extends StatelessWidget {
  const _ProductCell({required this.line});

  final ShopLine line;

  @override
  Widget build(BuildContext context) {
    final catalog = Catalog.of(context);
    final db = catalog.db;
    final scheme = Theme.of(context).colorScheme;
    final onList = catalog.shopViews
        .where((v) => !v.item.checked && v.productId == line.productId)
        .firstOrNull;
    final favorite =
        catalog.shoppingProductById[line.productId]?.favorite ?? false;
    final group = groupByKey(line.groupKey);
    return Material(
      key: Key('product-${line.productId}'),
      color: onList != null
          ? Color(group.color).withValues(alpha: 0.12)
          : scheme.surfaceContainerLow,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: onList != null
              ? Color(group.color).withValues(alpha: 0.6)
              : scheme.outlineVariant,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onList == null
            ? () => db.addShoppingProduct(line)
            : () => db.setShoppingQuantity(
                onList.item.id,
                stepQty(onList.quantity, onList.unit ?? line.unit, up: true),
                onList.unit ?? line.unit,
              ),
        child: Stack(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(6, 12, 6, 6),
              child: Column(
                children: [
                  Text(line.emoji, style: const TextStyle(fontSize: 34)),
                  const SizedBox(height: 6),
                  Text(
                    line.name,
                    maxLines: 2,
                    textAlign: TextAlign.center,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const Spacer(),
                  if (onList != null)
                    FittedBox(
                      child: QtyStepper(
                        keyPrefix: 'product-${line.productId}-',
                        quantity: onList.quantity,
                        unit: onList.unit ?? line.unit,
                        onChanged: (q, u) {
                          if (q == null) {
                            db.deleteShoppingItems([onList.item.id]);
                          } else {
                            db.setShoppingQuantity(onList.item.id, q, u);
                          }
                        },
                      ),
                    )
                  else
                    Text(
                      unitByKey(line.unit)?.label ?? '',
                      style: TextStyle(
                        fontSize: 12,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                ],
              ),
            ),
            Positioned(
              top: 0,
              right: 0,
              child: IconButton(
                key: Key('favorite-${line.productId}'),
                visualDensity: VisualDensity.compact,
                iconSize: 18,
                tooltip: favorite ? 'Sevimlilardan olish' : 'Sevimlilarga',
                icon: Icon(
                  favorite
                      ? Icons.favorite_rounded
                      : Icons.favorite_border_rounded,
                  color: favorite ? const Color(0xFFE53935) : scheme.outline,
                ),
                onPressed: () => db.setShoppingFavorite(line, !favorite),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
