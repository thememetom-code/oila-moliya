// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../data/database.dart';
import '../data/shopping_catalog.dart';
import '../sync/sync_service.dart';
import '../money.dart';
import 'catalog.dart';
import 'empty_state.dart';
import 'shopping_screen.dart';
import 'shopping_trip_sheet.dart';

void _say(
  BuildContext context,
  String text, {
  String? actionLabel,
  VoidCallback? action,
}) => ScaffoldMessenger.of(context)
  ..hideCurrentSnackBar()
  ..showSnackBar(
    SnackBar(
      content: Text(text),
      action: action == null
          ? null
          : SnackBarAction(label: actionLabel!, onPressed: action),
    ),
  );

// ---------------------------------------------------------------- one item

/// Changes one item: its name, quantity and unit, and the group of a
/// product of the family's own.
Future<void> showShoppingItemEditor(BuildContext context, ShopView view) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => _ItemEditor(view: view),
    );

class _ItemEditor extends StatefulWidget {
  const _ItemEditor({required this.view});

  final ShopView view;

  @override
  State<_ItemEditor> createState() => _ItemEditorState();
}

class _ItemEditorState extends State<_ItemEditor> {
  late final _name = TextEditingController(text: widget.view.name);
  late double? _qty = widget.view.quantity;
  late String _unit =
      widget.view.unit ??
      productByKey(widget.view.productId)?.unit ??
      unitPiece.key;
  late String _group = widget.view.group.key;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  bool get _fromCatalog =>
      findProduct(_name.text) != null ||
      productByKey(widget.view.productId) != null &&
          normalizeShopName(_name.text) == normalizeShopName(widget.view.name);

  Future<void> _save() async {
    final db = Catalog.of(context).db;
    await db.updateShoppingItem(
      widget.view.item.id,
      name: _name.text,
      quantity: _qty,
      unit: _qty == null ? null : _unit,
      groupKey: _group,
    );
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        0,
        20,
        20 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Oʻzgartirish',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 16),
            TextField(
              key: const Key('shopping-edit-field'),
              controller: _name,
              maxLength: shoppingNameMax,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(labelText: 'Nomi'),
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Miqdori',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
                QtyStepper(
                  keyPrefix: 'edit-',
                  quantity: _qty,
                  unit: _unit,
                  onChanged: (q, _) => setState(() => _qty = q),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                for (final u in shopUnits)
                  ChoiceChip(
                    key: Key('edit-unit-${u.key}'),
                    label: Text(u.label),
                    selected: u.key == _unit,
                    onSelected: (_) => setState(() {
                      if (u.key != _unit && _qty != null) _qty = u.start;
                      _unit = u.key;
                    }),
                  ),
              ],
            ),
            if (!_fromCatalog) ...[
              const SizedBox(height: 16),
              const Text(
                'Guruhi',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: [
                  for (final g in shopGroups)
                    ChoiceChip(
                      key: Key('edit-group-${g.key}'),
                      avatar: Text(g.emoji),
                      label: Text(g.name),
                      selected: g.key == _group,
                      onSelected: (_) => setState(() => _group = g.key),
                    ),
                ],
              ),
            ],
            const SizedBox(height: 20),
            Row(
              children: [
                TextButton.icon(
                  key: const Key('shopping-edit-delete'),
                  style: TextButton.styleFrom(foregroundColor: scheme.error),
                  icon: const Icon(Icons.delete_outline_rounded),
                  label: const Text('Olib tashlash'),
                  onPressed: () async {
                    final db = Catalog.of(context).db;
                    final id = widget.view.item.id;
                    final name = widget.view.name;
                    final messenger = ScaffoldMessenger.of(context);
                    Navigator.pop(context);
                    await db.deleteShoppingItems([id]);
                    messenger
                      ..hideCurrentSnackBar()
                      ..showSnackBar(
                        SnackBar(
                          content: Text('"$name" olib tashlandi'),
                          action: SnackBarAction(
                            label: 'Qaytarish',
                            onPressed: () => db.restoreShoppingItems([id]),
                          ),
                        ),
                      );
                  },
                ),
                const Spacer(),
                FilledButton(
                  key: const Key('shopping-edit-save'),
                  onPressed: _name.text.trim().isEmpty ? null : _save,
                  child: const Text('Saqlash'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------- templates

/// Saved lists, such as "Haftalik bozor": a tap puts their items on the
/// list; the current list can be saved as a new one.
Future<void> showShoppingTemplates(BuildContext context) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => const _Templates(),
    );

class _Templates extends StatelessWidget {
  const _Templates();

  Future<void> _saveCurrent(BuildContext context) async {
    final catalog = Catalog.of(context);
    final lines = [for (final v in catalog.shopViews) v.line];
    final name = await showDialog<String>(
      context: context,
      builder: (_) => const _TemplateNameDialog(),
    );
    if (name == null || name.trim().isEmpty) return;
    await catalog.db.saveShoppingTemplate(name, lines);
    if (context.mounted) {
      _say(context, '"${cleanShoppingName(name)}" shabloni saqlandi');
    }
  }

  @override
  Widget build(BuildContext context) {
    final catalog = Catalog.of(context);
    final db = catalog.db;
    return StreamBuilder<List<ShoppingTemplate>>(
      stream: db.watchShoppingTemplates(),
      builder: (context, snap) {
        final templates = snap.data ?? const <ShoppingTemplate>[];
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Shablonlar',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 4),
                Text(
                  'Tez-tez olinadigan roʻyxatni saqlab qoʻying, keyin bir '
                  'bosishda roʻyxatga qoʻshasiz.',
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 12),
                if (templates.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 16),
                    child: Text('Hali shablon yoʻq.'),
                  ),
                Flexible(
                  child: ListView(
                    shrinkWrap: true,
                    children: [
                      for (final t in templates) _TemplateTile(template: t),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  key: const Key('template-save-current'),
                  icon: const Icon(Icons.bookmark_add_outlined),
                  label: const Text('Joriy roʻyxatni shablon qilish'),
                  onPressed: catalog.shopping.isEmpty
                      ? null
                      : () => _saveCurrent(context),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// Asks a new template's name. Owns its text field's controller, so it
/// lives as long as the dialog does, closing animation included.
class _TemplateNameDialog extends StatefulWidget {
  const _TemplateNameDialog();

  @override
  State<_TemplateNameDialog> createState() => _TemplateNameDialogState();
}

class _TemplateNameDialogState extends State<_TemplateNameDialog> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Shablon nomi'),
    content: TextField(
      key: const Key('template-name'),
      controller: _controller,
      autofocus: true,
      maxLength: 100,
      textCapitalization: TextCapitalization.sentences,
      decoration: const InputDecoration(hintText: 'Masalan: Haftalik bozor'),
      onSubmitted: (v) => Navigator.pop(context, v),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Bekor qilish'),
      ),
      FilledButton(
        key: const Key('template-name-save'),
        onPressed: () => Navigator.pop(context, _controller.text),
        child: const Text('Saqlash'),
      ),
    ],
  );
}

class _TemplateTile extends StatelessWidget {
  const _TemplateTile({required this.template});

  final ShoppingTemplate template;

  @override
  Widget build(BuildContext context) {
    final db = Catalog.of(context).db;
    final lines = decodeShopLines(template.itemsJson);
    return Card(
      child: ListTile(
        key: Key('template-${template.name}'),
        leading: const Icon(Icons.bookmark_rounded),
        title: Text(
          template.name,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        subtitle: Text(
          '${lines.length} ta: ${lines.take(4).map((l) => l.emoji).join(' ')}',
        ),
        trailing: IconButton(
          tooltip: 'Oʻchirish',
          icon: const Icon(Icons.delete_outline_rounded),
          onPressed: () async {
            await db.setShoppingTemplateDeleted(template.id, true);
            if (!context.mounted) return;
            _say(
              context,
              '"${template.name}" oʻchirildi',
              actionLabel: 'Qaytarish',
              action: () => db.setShoppingTemplateDeleted(template.id, false),
            );
          },
        ),
        onTap: () async {
          final added = await db.addShoppingLines(lines);
          if (!context.mounted) return;
          Navigator.pop(context);
          _say(
            context,
            added.isEmpty
                ? 'Bu narsalar roʻyxatda bor'
                : '${added.length} ta narsa roʻyxatga qoʻshildi',
          );
        },
      ),
    );
  }
}

// ----------------------------------------------------------------- history

void openShoppingHistory(BuildContext context) => Navigator.of(
  context,
).push(MaterialPageRoute<void>(builder: (_) => const ShoppingHistoryScreen()));

/// Past trips, newest first: when, who, what was bought. "Yana olish" puts
/// a trip's items back on the list.
class ShoppingHistoryScreen extends StatelessWidget {
  const ShoppingHistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final db = Catalog.of(context).db;
    return Scaffold(
      appBar: AppBar(title: const Text('Xaridlar tarixi')),
      body: StreamBuilder<List<ShoppingTrip>>(
        stream: db.watchShoppingTrips(),
        builder: (context, snap) {
          final trips = snap.data;
          if (trips == null) {
            return const Center(child: CircularProgressIndicator());
          }
          if (trips.isEmpty) {
            return const EmptyState(
              icon: Icons.history_rounded,
              title: 'Hali xarid yoʻq',
              message:
                  'Bozordan qaytib "Xarid tugadi" ni bossangiz, olingan '
                  'narsalar shu yerda saqlanadi.',
            );
          }
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [for (final t in trips) _TripCard(trip: t)],
          );
        },
      ),
    );
  }
}

String _tripDate(DateTime d) => DateFormat('d-MMMM, HH:mm', 'uz').format(d);

class _TripCard extends StatelessWidget {
  const _TripCard({required this.trip});

  final ShoppingTrip trip;

  @override
  Widget build(BuildContext context) {
    final access = FamilyScope.of(context);
    final scheme = Theme.of(context).colorScheme;
    final lines = decodeShopLines(trip.itemsJson);
    final who = access.isShared ? access.nameOf(trip.createdBy) : null;
    return Card(
      key: Key('trip-${trip.id}'),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => _showTrip(context, trip, lines),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      _tripDate(trip.finishedAt),
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                  Text(
                    trip.total == null
                        ? '${lines.length} ta'
                        : '${formatMinor(trip.total!, 0)} soʻm',
                    style: TextStyle(
                      color: trip.total == null
                          ? scheme.onSurfaceVariant
                          : null,
                      fontWeight: trip.total == null ? null : FontWeight.w700,
                    ),
                  ),
                ],
              ),
              if (who != null || trip.store != null)
                Text(
                  [?trip.store, ?who, '${lines.length} ta'].join(' · '),
                  style: TextStyle(color: scheme.onSurfaceVariant),
                ),
              const SizedBox(height: 6),
              Text(
                lines.map((l) => '${l.emoji} ${l.name}').join(', '),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

Future<void> _showTrip(
  BuildContext context,
  ShoppingTrip trip,
  List<ShopLine> lines,
) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  showDragHandle: true,
  builder: (context) {
    final db = Catalog.of(context).db;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              _tripDate(trip.finishedAt),
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            Flexible(
              child: ListView(
                shrinkWrap: true,
                children: [
                  for (final l in lines)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: ShopEmoji(
                        emoji: l.emoji,
                        color: groupByKey(l.groupKey).color,
                      ),
                      title: Text(l.name),
                      subtitle: Text(
                        [
                          qtyLabel(l.quantity, l.unit),
                          if (l.unplanned) 'roʻyxatda yoʻq edi',
                        ].where((t) => t.isNotEmpty).join(' · '),
                      ),
                      trailing: l.price == null
                          ? null
                          : Text('${formatMinor(l.price!, 0)} soʻm'),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            FilledButton.icon(
              key: const Key('trip-again'),
              icon: const Icon(Icons.replay_rounded),
              label: const Text('Yana olish'),
              onPressed: () async {
                final added = await db.addShoppingLines(lines);
                if (!context.mounted) return;
                Navigator.pop(context);
                _say(
                  context,
                  added.isEmpty
                      ? 'Bu narsalar roʻyxatda bor'
                      : '${added.length} ta narsa roʻyxatga qoʻshildi',
                );
              },
            ),
          ],
        ),
      ),
    );
  },
);

// ------------------------------------------------------ groups and categories

void openShoppingGroups(BuildContext context) => Navigator.of(
  context,
).push(MaterialPageRoute<void>(builder: (_) => const ShoppingGroupsScreen()));

/// Guruh va toifa: the expense category each group's items are saved in
/// when a trip is finished. Groups in the same category share one expense.
class ShoppingGroupsScreen extends StatelessWidget {
  const ShoppingGroupsScreen({super.key});

  Future<void> _pick(BuildContext context, ShopGroup group) async {
    final catalog = Catalog.of(context);
    final parents = subcategoryParents(catalog.categories);
    final mains = catalog.mainCategoriesFor(EntryType.expense);
    final current = groupCategoryId(catalog, group.key);
    final picked = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (context) => ListView(
        shrinkWrap: true,
        padding: const EdgeInsets.only(bottom: 16),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
            child: Text(
              '${group.emoji} ${group.name}',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            ),
          ),
          for (final m in mains) ...[
            ListTile(
              key: Key('group-category-${m.name}'),
              title: Text(m.name),
              trailing: m.id == current
                  ? const Icon(Icons.check_rounded)
                  : null,
              onTap: () => Navigator.pop(context, m.id),
            ),
            for (final c in catalog.categories)
              if (!c.deleted && !c.hidden && parents[c.id] == m.id)
                ListTile(
                  key: Key('group-category-${c.name}'),
                  contentPadding: const EdgeInsets.only(left: 40, right: 16),
                  title: Text(c.name),
                  trailing: c.id == current
                      ? const Icon(Icons.check_rounded)
                      : null,
                  onTap: () => Navigator.pop(context, c.id),
                ),
          ],
        ],
      ),
    );
    if (picked != null) {
      await catalog.db.setShoppingGroupCategory(group.key, picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    final catalog = Catalog.of(context);
    final scheme = Theme.of(context).colorScheme;
    String name(String? id) =>
        catalog.categories.where((c) => c.id == id).firstOrNull?.name ??
        'Toifasiz';
    return Scaffold(
      appBar: AppBar(title: const Text('Guruh va toifa')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Xarid tugaganda har bir guruhdagi narsalar shu toifaga '
            'yoziladi. Bir toifadagi guruhlar bitta xarajat boʻladi.',
            style: TextStyle(color: scheme.onSurfaceVariant),
          ),
          const SizedBox(height: 12),
          Card(
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                for (final g in shopGroups)
                  ListTile(
                    key: Key('group-${g.key}'),
                    leading: ShopEmoji(emoji: g.emoji, color: g.color),
                    title: Text(g.name),
                    subtitle: Text(name(groupCategoryId(catalog, g.key))),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => _pick(context, g),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
