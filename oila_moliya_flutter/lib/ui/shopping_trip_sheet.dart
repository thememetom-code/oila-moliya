import 'dart:async';

import 'package:flutter/foundation.dart' show kIsWeb;
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../cheque/cheque.dart';
import '../cheque/cheque_screen.dart';
import '../data/database.dart';
import '../data/shopping_catalog.dart';
import '../money.dart';
import '../sync/sync_service.dart';
import 'catalog.dart';
import 'entry_sheet.dart' show addableAccounts;
import 'shopping_screen.dart';

/// The category a group's items are saved in: the one the family picked
/// for it, or the food category.
String? groupCategoryId(Catalog catalog, String group) {
  final picked = catalog.shoppingGroupCategories[group];
  if (picked != null &&
      catalog.categories.any((c) => c.id == picked && !c.deleted)) {
    return picked;
  }
  return foodCategoryId(catalog);
}

/// One expense of a split trip.
class TripPart {
  const TripPart(this.categoryId, this.amount, this.lines);

  final String? categoryId;
  final int amount;
  final List<ShopLine> lines;
}

/// Splits a trip's [total] into one part per category. Priced lines count
/// in their own category; what the total has beyond them goes to the
/// unpriced lines' category (or the food category when they are in several,
/// or to the biggest part when every line is priced). A discount (a total
/// below the prices) comes off the biggest part.
List<TripPart> splitTrip({
  required List<ShopLine> lines,
  required int total,
  required String? Function(String group) categoryOf,
  required String? foodCategory,
}) {
  final sums = <String?, int>{};
  final linesOf = <String?, List<ShopLine>>{};
  final unpricedCats = <String?>{};
  var priced = 0;
  for (final l in lines) {
    final cat = categoryOf(l.groupKey);
    linesOf.putIfAbsent(cat, () => []).add(l);
    final p = l.price;
    if (p != null && p > 0) {
      sums[cat] = (sums[cat] ?? 0) + p;
      priced += p;
    } else {
      unpricedCats.add(cat);
      sums.putIfAbsent(cat, () => 0);
    }
  }
  var rest = total - priced;
  if (rest != 0) {
    String? target;
    if (rest > 0 && unpricedCats.length == 1) {
      target = unpricedCats.single;
    } else if (rest > 0 && unpricedCats.isNotEmpty) {
      target = foodCategory;
    } else {
      target = sums.entries.reduce((a, b) => b.value > a.value ? b : a).key;
    }
    sums[target] = (sums[target] ?? 0) + rest;
    rest = 0;
  }
  return [
    for (final e in sums.entries)
      if (e.value > 0) TripPart(e.key, e.value, linesOf[e.key] ?? const []),
  ];
}

/// Xarid tugadi: the price of each ticked item (typed, or read from the
/// cheque), the total and the account. Saving makes one expense per
/// category, keeps the trip with its prices, and takes the items off the
/// list. Pops a message for the list, or null.
Future<String?> showTripSheet(BuildContext context, List<ShopView> ticked) =>
    showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => TripSheet(ticked: ticked),
    );

class TripSheet extends StatefulWidget {
  const TripSheet({super.key, required this.ticked});

  final List<ShopView> ticked;

  @override
  State<TripSheet> createState() => _TripSheetState();
}

class _TripSheetState extends State<TripSheet> {
  late final _prices = {
    for (final v in widget.ticked) v.item.id: TextEditingController(),
  };
  final _total = TextEditingController();

  /// True once the total was typed or came from a cheque, so it no longer
  /// follows the prices.
  bool _totalSet = false;
  List<ShopLine> _unplanned = const [];
  String? _store;
  String? _chequeKey;
  DateTime? _chequeTime;
  String? _accountId;
  String? _note;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    for (final c in _prices.values) {
      c.addListener(_pricesChanged);
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_accountId == null) {
      final accounts = _accounts(Catalog.of(context));
      _accountId = accounts.firstOrNull?.account.id;
      unawaited(_lastAccount());
    }
  }

  Future<void> _lastAccount() async {
    final catalog = Catalog.of(context);
    final last = await catalog.db.getSetting(settingLastAccount);
    if (!mounted) return;
    if (_accounts(catalog).any((a) => a.account.id == last)) {
      setState(() => _accountId = last);
    }
  }

  @override
  void dispose() {
    for (final c in _prices.values) {
      c.dispose();
    }
    _total.dispose();
    super.dispose();
  }

  /// Soʻm accounts the person may add to.
  List<AccountBalance> _accounts(Catalog catalog) => [
    for (final a in addableAccounts(context, catalog))
      if (catalog.currency(a.account.currencyId)?.code == 'UZS') a,
  ];

  static int? _read(String text) {
    final digits = text.replaceAll(RegExp(r'\D'), '');
    return digits.isEmpty ? null : int.tryParse(digits);
  }

  int get _pricedSum => [
    for (final c in _prices.values) _read(c.text) ?? 0,
    for (final l in _unplanned) l.price ?? 0,
  ].fold(0, (a, b) => a + b);

  void _pricesChanged() {
    if (_totalSet) {
      setState(() {});
      return;
    }
    final sum = _pricedSum;
    _total.text = sum == 0 ? '' : '$sum';
    setState(() {});
  }

  List<ShopLine> _lines() => [
    for (final v in widget.ticked)
      v.line.withPrice(_read(_prices[v.item.id]!.text)),
    ..._unplanned,
  ];

  Future<void> _scan() async {
    final catalog = Catalog.of(context);
    final sync = FamilyScope.syncOf(context);
    final outcome = await scanCheque(context);
    if (outcome == null || !mounted) return;
    final details = outcome.details;
    if (outcome.later || details == null) {
      setState(
        () => _note =
            'Chek sahifasi ochilmadi. Narxlar va jamini oʻzingiz yozing.',
      );
      return;
    }
    final before =
        await catalog.db.chequeSavedBefore(outcome.qr.key) ||
        (await sync?.chequeSeen(outcome.qr.key) ?? false);
    if (!mounted) return;
    final byProduct = <String, int>{};
    final unplanned = <ShopLine>[];
    final ticked = {
      for (final v in widget.ticked)
        if (v.productId != null) v.productId!: v,
    };
    for (final item in details.items) {
      final product = matchChequeProduct(item.name, item.mxik);
      final key = product?.key;
      if (key != null && ticked.containsKey(key)) {
        byProduct[key] = (byProduct[key] ?? 0) + item.price;
        continue;
      }
      final unit =
          product?.unit ??
          (item.quantity == item.quantity.roundToDouble() ? 'dona' : 'kg');
      unplanned.add(
        ShopLine(
          name: product?.name ?? cleanShoppingName(item.name),
          groupKey: product?.group ?? groupOther.key,
          productId: product?.key,
          quantity: chequeQty(item.name, item.quantity, unit),
          unit: unit,
          price: item.price,
          unplanned: true,
        ),
      );
    }
    setState(() {
      for (final e in byProduct.entries) {
        _prices[ticked[e.key]!.item.id]!.text = '${e.value}';
      }
      _unplanned = unplanned;
      _store = details.store;
      _chequeKey = outcome.qr.key;
      _chequeTime = details.dateTime ?? outcome.qr.dateTime;
      _totalSet = true;
      _total.text = '${details.total}';
      final notes = [
        if (before) 'Bu chek avval kiritilgan.',
        if (details.items.isEmpty)
          'Chekda narsalar roʻyxati topilmadi: faqat jami olindi.'
        else
          'Chekdan ${details.items.length} ta narsa oʻqildi.',
      ];
      _note = notes.join(' ');
    });
  }

  Future<void> _save() async {
    final catalog = Catalog.of(context);
    final db = catalog.db;
    final sync = FamilyScope.syncOf(context);
    final total = _read(_total.text) ?? 0;
    final account = _accountId;
    if (total <= 0 || account == null) return;
    setState(() => _saving = true);
    final lines = _lines();
    final parts = splitTrip(
      lines: lines,
      total: total,
      categoryOf: (g) => groupCategoryId(catalog, g),
      foodCategory: foodCategoryId(catalog),
    );
    final day = dayOf(_chequeTime ?? DateTime.now());
    final ids = <String>[];
    for (final p in parts) {
      var note = p.lines.map((l) => l.label).join(', ');
      if (_store != null) note = '$_store: $note';
      if (note.length > tripNoteMax) {
        note = '${note.substring(0, tripNoteMax)}…';
      }
      ids.add(
        await db.saveEntry(
          type: EntryType.expense,
          amount: p.amount,
          accountId: account,
          categoryId: p.categoryId,
          date: day,
          note: note,
        ),
      );
    }
    await db.setSetting(settingLastAccount, account);
    await db.recordShoppingTrip(
      lines,
      entryIds: ids,
      store: _store,
      total: total,
      at: _chequeTime,
    );
    await db.deleteShoppingItems([for (final v in widget.ticked) v.item.id]);
    final key = _chequeKey;
    if (key != null) {
      await db.markChequeSaved(key);
      if (sync != null) unawaited(sync.markCheque(key));
    }
    if (!mounted) return;
    Navigator.pop(
      context,
      parts.length == 1
          ? 'Xarajat saqlandi, ${widget.ticked.length} ta narsa roʻyxatdan '
                'olib tashlandi'
          : '${parts.length} ta xarajat saqlandi, ${widget.ticked.length} ta '
                'narsa roʻyxatdan olib tashlandi',
    );
  }

  @override
  Widget build(BuildContext context) {
    final catalog = Catalog.of(context);
    final scheme = Theme.of(context).colorScheme;
    final accounts = _accounts(catalog);
    final total = _read(_total.text) ?? 0;
    final lines = _lines();
    final parts = total <= 0
        ? const <TripPart>[]
        : splitTrip(
            lines: lines,
            total: total,
            categoryOf: (g) => groupCategoryId(catalog, g),
            foodCategory: foodCategoryId(catalog),
          );
    String catName(String? id) =>
        catalog.categories.where((c) => c.id == id).firstOrNull?.name ??
        'Toifasiz';

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.9,
        maxChildSize: 0.95,
        minChildSize: 0.5,
        builder: (context, scroll) => ListView(
          controller: scroll,
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
          children: [
            Text(
              'Xarid tugadi · ${widget.ticked.length} ta',
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 4),
            Text(
              'Chekni skanerlang yoki narxlarni yozing. Narxsiz qoldirsangiz '
              'ham boʻladi: unda jamini yozing.',
              style: TextStyle(color: scheme.onSurfaceVariant),
            ),
            if (!kIsWeb) ...[
              const SizedBox(height: 12),
              OutlinedButton.icon(
                key: const Key('trip-scan'),
                icon: const Icon(Icons.qr_code_scanner_rounded),
                label: const Text('Chekni skanerlash'),
                onPressed: _scan,
              ),
            ],
            if (_note != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  _note!,
                  key: const Key('trip-note'),
                  style: TextStyle(color: scheme.primary),
                ),
              ),
            const SizedBox(height: 12),
            for (final v in widget.ticked)
              _PriceRow(
                view: v,
                controller: _prices[v.item.id]!,
                hint: catalog.shoppingPrices[v.productId]?.costOf(
                  v.quantity,
                  v.unit,
                ),
              ),
            if (_unplanned.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                'Roʻyxatda yoʻq edi · ${_unplanned.length}',
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  color: scheme.onSurfaceVariant,
                ),
              ),
              for (final l in _unplanned)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: ShopEmoji(
                    emoji: l.emoji,
                    color: groupByKey(l.groupKey).color,
                  ),
                  title: Text(l.name),
                  subtitle: Text(qtyLabel(l.quantity, l.unit)),
                  trailing: Text(formatMinor(l.price ?? 0, 0)),
                ),
            ],
            const Divider(height: 24),
            TextField(
              key: const Key('trip-total'),
              controller: _total,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: const InputDecoration(
                labelText: 'Jami, soʻm',
                prefixIcon: Icon(Icons.payments_outlined),
              ),
              onChanged: (_) => setState(() => _totalSet = true),
            ),
            const SizedBox(height: 12),
            if (accounts.isEmpty)
              Text(
                'Soʻmdagi hisobingiz yoʻq, shuning uchun xarajatni saqlab '
                'boʻlmaydi.',
                style: TextStyle(color: scheme.error),
              )
            else
              DropdownButtonFormField<String>(
                key: const Key('trip-account'),
                initialValue: _accountId,
                decoration: const InputDecoration(labelText: 'Hisob'),
                items: [
                  for (final a in accounts)
                    DropdownMenuItem(
                      value: a.account.id,
                      child: Text(a.account.name),
                    ),
                ],
                onChanged: (v) => setState(() => _accountId = v),
              ),
            if (parts.length > 1) ...[
              const SizedBox(height: 16),
              Text(
                '${parts.length} ta xarajat boʻladi',
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              for (final p in parts)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Row(
                    children: [
                      Expanded(child: Text(catName(p.categoryId))),
                      Text(
                        '${formatMinor(p.amount, 0)} soʻm',
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                ),
            ],
            const SizedBox(height: 20),
            FilledButton(
              key: const Key('trip-save'),
              onPressed: _saving || total <= 0 || _accountId == null
                  ? null
                  : _save,
              child: Text(
                total <= 0
                    ? 'Saqlash'
                    : 'Saqlash · ${formatMinor(total, 0)} soʻm',
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PriceRow extends StatelessWidget {
  const _PriceRow({
    required this.view,
    required this.controller,
    required this.hint,
  });

  final ShopView view;
  final TextEditingController controller;
  final int? hint;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(
      children: [
        ShopEmoji(emoji: view.emoji, color: view.group.color, size: 36),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                view.name,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              if (view.qty.isNotEmpty)
                Text(
                  view.qty,
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
            ],
          ),
        ),
        SizedBox(
          width: 130,
          child: TextField(
            key: Key('trip-price-${view.name}'),
            controller: controller,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            textAlign: TextAlign.end,
            decoration: InputDecoration(
              isDense: true,
              hintText: hint == null ? 'Narxi' : '≈ ${formatMinor(hint!, 0)}',
              suffixText: 'soʻm',
            ),
          ),
        ),
      ],
    ),
  );
}
