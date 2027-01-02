// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../data/database.dart';
import '../sync/sync_service.dart';
import 'catalog.dart';
import 'empty_state.dart';
import 'entry_sheet.dart';
import 'icons.dart';

/// The longest note a finished trip's expense starts with.
const tripNoteMax = 300;

/// The family's food category (the starting Oziq-ovqat, found by its icon
/// even when renamed), or null.
String? foodCategoryId(Catalog catalog) {
  final mains = catalog.mainCategoriesFor(EntryType.expense);
  return (mains.where((c) => c.icon == 'food').firstOrNull ??
          mains
              .where((c) => c.name.toLowerCase().startsWith('oziq'))
              .firstOrNull)
      ?.id;
}

/// The colour of the shopping list in the menu and on Home.
const shoppingColor = Color(0xFFE08A1E);

/// The menu's line under "Bozorlik roʻyxati".
String shoppingMenuLine(Catalog catalog) {
  final left = catalog.shoppingLeft.length;
  if (catalog.shopping.isEmpty) return 'Oila uchun umumiy roʻyxat';
  if (left == 0) return 'Hammasi olingan';
  return '$left ta narsa olish kerak';
}

void openShoppingScreen(BuildContext context) => Navigator.of(
  context,
).push(MaterialPageRoute<void>(builder: (_) => const ShoppingScreen()));

/// Bozorlik roʻyxati: the family's one shared shopping list. Anyone adds
/// items, whoever is shopping ticks them off, and the list is the same on
/// every phone.
class ShoppingScreen extends StatefulWidget {
  const ShoppingScreen({super.key});

  @override
  State<ShoppingScreen> createState() => _ShoppingScreenState();
}

class _ShoppingScreenState extends State<ShoppingScreen> {
  final _text = TextEditingController();
  final _focus = FocusNode();
  List<String> _history = const [];

  @override
  void initState() {
    super.initState();
    _text.addListener(() => setState(() {}));
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadHistory());
  }

  @override
  void dispose() {
    _text.dispose();
    _focus.dispose();
    super.dispose();
  }

  Future<void> _loadHistory() async {
    if (!mounted) return;
    final h = await Catalog.of(context).db.shoppingHistory();
    if (mounted) setState(() => _history = h);
  }

  Future<void> _add([String? text]) async {
    final value = text ?? _text.text;
    if (splitShoppingText(value).isEmpty) return;
    await Catalog.of(context).db.addShoppingItems(value);
    _text.clear();
    await _loadHistory();
  }

  /// Past items that match what is typed (or the latest ones when nothing
  /// is typed), leaving out those already waiting on the list.
  List<String> _suggestions(Catalog catalog) {
    final onList = {
      for (final s in catalog.shoppingLeft) s.name.toLowerCase(),
    };
    final typed = _text.text.trim().toLowerCase();
    if (typed.contains(',') || typed.contains('\n')) return const [];
    final out = <String>[];
    for (final h in _history) {
      final l = h.toLowerCase();
      if (onList.contains(l) || l == typed) continue;
      if (typed.isEmpty || l.startsWith(typed) || l.contains(' $typed')) {
        out.add(h);
      }
      if (out.length == 8) break;
    }
    return out;
  }

  Future<void> _remove(List<String> ids, String message) async {
    final db = Catalog.of(context).db;
    final messenger = ScaffoldMessenger.of(context);
    await db.deleteShoppingItems(ids);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          action: SnackBarAction(
            label: 'Qaytarish',
            onPressed: () => db.restoreShoppingItems(ids),
          ),
        ),
      );
  }

  Future<void> _clearTicked() async {
    final db = Catalog.of(context).db;
    final messenger = ScaffoldMessenger.of(context);
    final ids = await db.clearCheckedShopping();
    if (ids.isEmpty) return;
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('${ids.length} ta olingan narsa olib tashlandi'),
          action: SnackBarAction(
            label: 'Qaytarish',
            onPressed: () => db.restoreShoppingItems(ids),
          ),
        ),
      );
  }

  /// Xarid tugadi: the ticked items become one expense. The Add sheet
  /// opens with their names as the note and the food category; the total is
  /// typed or read from the cheque. Once it is saved, they leave the list.
  Future<void> _finishTrip(List<ShoppingItem> ticked) async {
    final catalog = Catalog.of(context);
    final db = catalog.db;
    final messenger = ScaffoldMessenger.of(context);
    final ids = [for (final t in ticked) t.id];
    var note = ticked.map((t) => t.name).join(', ');
    if (note.length > tripNoteMax) note = '${note.substring(0, tripNoteMax)}…';
    var saved = false;
    await showEntrySheet(
      context,
      categoryId: foodCategoryId(catalog),
      note: note,
      onSaved: () async {
        saved = true;
        await db.deleteShoppingItems(ids);
      },
    );
    if (!saved) return;
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            'Xarajat saqlandi, ${ids.length} ta narsa roʻyxatdan olib '
            'tashlandi',
          ),
        ),
      );
  }

  Future<void> _edit(ShoppingItem item) async {
    final db = Catalog.of(context).db;
    final controller = TextEditingController(text: item.name);
    final text = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Oʻzgartirish'),
        content: TextField(
          key: const Key('shopping-edit-field'),
          controller: controller,
          autofocus: true,
          maxLength: shoppingNameMax,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(hintText: 'Masalan: Sut 2 l'),
          onSubmitted: (v) => Navigator.pop(context, v),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Bekor qilish'),
          ),
          FilledButton(
            key: const Key('shopping-edit-save'),
            onPressed: () => Navigator.pop(context, controller.text),
            child: const Text('Saqlash'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (text != null) await db.renameShoppingItem(item.id, text);
  }

  @override
  Widget build(BuildContext context) {
    final catalog = Catalog.of(context);
    final scheme = Theme.of(context).colorScheme;
    final left = catalog.shoppingLeft;
    final ticked = [
      for (final s in catalog.shopping)
        if (s.checked) s,
    ];
    final suggestions = _suggestions(catalog);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Bozorlik roʻyxati'),
        actions: [
          if (ticked.isNotEmpty)
            IconButton(
              key: const Key('shopping-clear-ticked'),
              tooltip: 'Olinganlarni olib tashlash',
              icon: const Icon(Icons.playlist_remove_rounded),
              onPressed: _clearTicked,
            ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: catalog.shopping.isEmpty
                ? const EmptyState(
                    icon: Icons.shopping_basket_rounded,
                    title: 'Roʻyxat boʻsh',
                    message:
                        'Nima olish kerakligini pastda yozing: sut, non, '
                        'guruch. Roʻyxat oiladagi hamma telefonda koʻrinadi, '
                        'bozordagi odam olganini belgilab boradi.',
                  )
                : ListView(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                    children: [
                      if (left.isNotEmpty)
                        Card(
                          clipBehavior: Clip.antiAlias,
                          child: Column(
                            children: [
                              for (final s in left)
                                _ShoppingTile(
                                  item: s,
                                  onRemove: () => _remove([
                                    s.id,
                                  ], '"${s.name}" olib tashlandi'),
                                  onEdit: () => _edit(s),
                                ),
                            ],
                          ),
                        ),
                      if (left.isEmpty)
                        Padding(
                          padding: const EdgeInsets.all(16),
                          child: Row(
                            children: [
                              Icon(
                                Icons.check_circle_rounded,
                                color: scheme.primary,
                              ),
                              const SizedBox(width: 8),
                              const Expanded(
                                child: Text(
                                  'Hammasi olingan',
                                  style: TextStyle(fontWeight: FontWeight.w600),
                                ),
                              ),
                            ],
                          ),
                        ),
                      if (ticked.isNotEmpty) ...[
                        Padding(
                          padding: const EdgeInsets.fromLTRB(4, 16, 4, 8),
                          child: Text(
                            'Olingan · ${ticked.length}',
                            style: TextStyle(
                              color: scheme.onSurfaceVariant,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: FilledButton.icon(
                            key: const Key('shopping-finish'),
                            icon: const Icon(Icons.flag_rounded),
                            label: Text('Xarid tugadi · ${ticked.length} ta'),
                            onPressed: () => _finishTrip(ticked),
                          ),
                        ),
                        Card(
                          clipBehavior: Clip.antiAlias,
                          child: Column(
                            children: [
                              for (final s in ticked)
                                _ShoppingTile(
                                  item: s,
                                  onRemove: () => _remove([
                                    s.id,
                                  ], '"${s.name}" olib tashlandi'),
                                  onEdit: () => _edit(s),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
          ),
          Material(
            color: scheme.surfaceContainer,
            child: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (suggestions.isNotEmpty)
                      SizedBox(
                        height: 40,
                        child: ListView(
                          key: const Key('shopping-suggestions'),
                          scrollDirection: Axis.horizontal,
                          children: [
                            for (final h in suggestions)
                              Padding(
                                padding: const EdgeInsets.only(right: 8),
                                child: ActionChip(
                                  avatar: const Icon(
                                    Icons.add_rounded,
                                    size: 18,
                                  ),
                                  label: Text(h),
                                  onPressed: () => _add(h),
                                ),
                              ),
                          ],
                        ),
                      ),
                    if (suggestions.isNotEmpty) const SizedBox(height: 6),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            key: const Key('shopping-field'),
                            controller: _text,
                            focusNode: _focus,
                            maxLength: shoppingNameMax,
                            textCapitalization: TextCapitalization.sentences,
                            textInputAction: TextInputAction.done,
                            decoration: const InputDecoration(
                              hintText: 'Nima olish kerak? Masalan: Sut 2 l',
                              counterText: '',
                              isDense: true,
                            ),
                            onSubmitted: (_) async {
                              await _add();
                              _focus.requestFocus();
                            },
                          ),
                        ),
                        const SizedBox(width: 8),
                        IconButton.filled(
                          key: const Key('shopping-add'),
                          tooltip: 'Qoʻshish',
                          icon: const Icon(Icons.add_rounded),
                          onPressed: _text.text.trim().isEmpty
                              ? null
                              : () => _add(),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// One item: tap to tick or untick, hold to change, swipe to remove.
class _ShoppingTile extends StatelessWidget {
  const _ShoppingTile({
    required this.item,
    required this.onRemove,
    required this.onEdit,
  });

  final ShoppingItem item;
  final VoidCallback onRemove;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final db = Catalog.of(context).db;
    final access = FamilyScope.of(context);
    final scheme = Theme.of(context).colorScheme;
    final who = access.isShared ? access.nameOf(item.createdBy) : null;
    final tickedBy = item.checked && access.isShared
        ? access.nameOf(item.checkedBy)
        : null;
    final subtitle = [
      if (who != null) '$who qoʻshdi',
      if (tickedBy != null) '$tickedBy oldi',
    ].join(' · ');
    return Dismissible(
      key: ValueKey('shopping-${item.id}'),
      direction: DismissDirection.endToStart,
      background: Container(
        color: scheme.errorContainer,
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Icon(
          Icons.delete_outline_rounded,
          color: scheme.onErrorContainer,
        ),
      ),
      onDismissed: (_) => onRemove(),
      child: ListTile(
        key: Key('shopping-item-${item.name}'),
        leading: Icon(
          item.checked
              ? Icons.check_circle_rounded
              : Icons.radio_button_unchecked_rounded,
          color: item.checked ? scheme.primary : scheme.outline,
        ),
        title: Text(
          item.name,
          style: item.checked
              ? TextStyle(
                  color: scheme.onSurfaceVariant,
                  decoration: TextDecoration.lineThrough,
                )
              : const TextStyle(fontWeight: FontWeight.w600),
        ),
        subtitle: subtitle.isEmpty ? null : Text(subtitle),
        onTap: () => db.setShoppingChecked(item.id, !item.checked),
        onLongPress: onEdit,
      ),
    );
  }
}

/// On Home while something is left to buy: how many, the first few, and a
/// tap to open the list.
class ShoppingHomeCard extends StatelessWidget {
  const ShoppingHomeCard({super.key});

  @override
  Widget build(BuildContext context) {
    final left = Catalog.of(context).shoppingLeft;
    if (left.isEmpty) return const SizedBox.shrink();
    final scheme = Theme.of(context).colorScheme;
    final names = left.take(3).map((s) => s.name).join(', ');
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Card(
        key: const Key('shopping-home-card'),
        clipBehavior: Clip.antiAlias,
        child: ListTile(
          leading: const IconBadge(
            icon: Icons.shopping_basket_rounded,
            color: shoppingColor,
          ),
          title: Text(
            'Bozorlik roʻyxati · ${left.length} ta',
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
          subtitle: Text(
            left.length > 3 ? '$names va yana ${left.length - 3} ta' : names,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(color: scheme.onSurfaceVariant),
          ),
          trailing: const Icon(Icons.chevron_right_rounded),
          onTap: () => openShoppingScreen(context),
        ),
      ),
    );
  }
}
