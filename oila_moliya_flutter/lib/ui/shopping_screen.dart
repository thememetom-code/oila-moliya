import 'package:flutter/foundation.dart' show kIsWeb;
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../data/database.dart';
import '../data/shopping_catalog.dart';
import '../sync/sync_service.dart';
import '../data/budget_math.dart';
import '../money.dart';
import 'catalog.dart';
import 'empty_state.dart';
import 'icons.dart';
import 'shopping_extras.dart';
import 'shopping_picker.dart';
import 'shopping_trip_sheet.dart';
import 'shopping_voice.dart';

/// The setting that hides a Vaqti keldi suggestion until a day.
String shopSnoozeKey(String productId) => 'shop_snooze_$productId';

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

/// Bozorlik roʻyxati: the family's one shared shopping list, grouped by
/// kind of product, with quantities and a progress bar. Products come from
/// the catalog or are typed; anyone adds, whoever is shopping ticks them
/// off, and the list is the same on every phone.
class ShoppingScreen extends StatefulWidget {
  const ShoppingScreen({super.key});

  @override
  State<ShoppingScreen> createState() => _ShoppingScreenState();
}

class _ShoppingScreenState extends State<ShoppingScreen> {
  final _text = TextEditingController();
  final _focus = FocusNode();
  List<String> _history = const [];

  /// The group shown alone, or null for all.
  String? _filter;

  @override
  void initState() {
    super.initState();
    _text.addListener(() => setState(() {}));
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadHistory();
      _loadBudget();
      _loadSnoozed(Catalog.of(context).shoppingDue);
    });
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

  /// Suggestions hidden until a day, by product id.
  Map<String, DateTime> _snoozed = const {};

  Future<void> _loadSnoozed(List<DueProduct> due) async {
    final db = Catalog.of(context).db;
    final out = <String, DateTime>{};
    for (final d in due) {
      final id = d.line.productId!;
      final until = DateTime.tryParse(
        await db.getSetting(shopSnoozeKey(id)) ?? '',
      );
      if (until != null) out[id] = until;
    }
    if (mounted) setState(() => _snoozed = out);
  }

  Future<void> _snooze(DueProduct d) async {
    final until = DateTime.now().add(Duration(days: d.everyDays));
    await Catalog.of(
      context,
    ).db.setSetting(shopSnoozeKey(d.line.productId!), until.toIso8601String());
    setState(() => _snoozed = {..._snoozed, d.line.productId!: until});
  }

  /// Adds what was said: "ikki kilo sabzi, uchta non".
  Future<void> _voice() async {
    final db = Catalog.of(context).db;
    final messenger = ScaffoldMessenger.of(context);
    final said = await listenForShopping(context);
    if (said == null || said.trim().isEmpty) return;
    final lines = [for (final p in splitSpokenText(said)) ShopLine.parse(p)];
    final added = await db.addShoppingLines(lines);
    await _loadHistory();
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            added.isEmpty
                ? 'Bu narsalar roʻyxatda bor'
                : '${lines.map((l) => l.label).join(', ')} qoʻshildi',
          ),
        ),
      );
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
      for (final v in catalog.shopViews)
        if (!v.item.checked) v.name.toLowerCase(),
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

  /// Xarid tugadi: the ticked items' prices and the total, then one
  /// expense per category; the trip goes into the history and its items
  /// leave the list.
  Future<void> _finishTrip(List<ShopView> ticked) async {
    final messenger = ScaffoldMessenger.of(context);
    final message = await showTripSheet(context, ticked);
    if (message == null) return;
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
    await _loadBudget();
  }

  /// What is left this month of each main category's limit, by id (only
  /// categories with a limit).
  Map<String, int> _budgetLeft = const {};

  Future<void> _loadBudget() async {
    if (!mounted) return;
    final catalog = Catalog.of(context);
    final now = DateTime.now();
    final from = DateTime(now.year, now.month);
    final to = DateTime(now.year, now.month + 1);
    final spent = await catalog.db.spentOnPhone(from, to);
    final budgets = await catalog.db.watchBudgets().first;
    final lines = budgetLines(
      categories: catalog.categories,
      budgets: budgets,
      spent: spent,
      month: monthKey(from),
      mainCurrencyId: catalog.mainCurrency?.id,
      rates: catalog.rates,
    );
    if (!mounted) return;
    setState(
      () => _budgetLeft = {
        for (final l in lines)
          if (l.limit != null) l.category.id: l.left,
      },
    );
  }

  /// A line when the list's estimate passes what is left of a category's
  /// limit this month, or null.
  String? _budgetWarning(Catalog catalog, List<ShopView> left) {
    final parents = subcategoryParents(catalog.categories);
    final byCategory = <String, int>{};
    for (final v in left) {
      final cost = catalog.shoppingPrices[v.productId]?.costOf(
        v.quantity,
        v.unit,
      );
      final cat = groupCategoryId(catalog, v.group.key);
      if (cost == null || cat == null) continue;
      final main = parents[cat] ?? cat;
      byCategory[main] = (byCategory[main] ?? 0) + cost;
    }
    for (final e in byCategory.entries) {
      final budgetLeft = _budgetLeft[e.key];
      if (budgetLeft == null || e.value <= budgetLeft) continue;
      final name = catalog.categories
          .where((c) => c.id == e.key)
          .firstOrNull
          ?.name;
      if (name == null) continue;
      return budgetLeft <= 0
          ? '$name byudjeti bu oy tugagan'
          : '$name byudjetida ${formatMinor(budgetLeft, 0)} soʻm qoldi, '
                'roʻyxat ≈ ${formatMinor(e.value, 0)} soʻm';
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final catalog = Catalog.of(context);
    final scheme = Theme.of(context).colorScheme;
    final views = catalog.shopViews;
    final ticked = [
      for (final v in views)
        if (v.item.checked) v,
    ];
    final groups = [
      for (final g in shopGroups)
        if (views.any((v) => v.group.key == g.key)) g,
    ];
    final filter = groups.any((g) => g.key == _filter) ? _filter : null;
    final shown = [
      for (final g in groups)
        if (filter == null || g.key == filter) g,
    ];
    final suggestions = _suggestions(catalog);
    final now = DateTime.now();
    final due = [
      for (final d in catalog.shoppingDue)
        if (!(_snoozed[d.line.productId]?.isAfter(now) ?? false)) d,
    ];
    final left = [
      for (final v in views)
        if (!v.item.checked) v,
    ];
    var estimate = 0;
    var unknown = 0;
    for (final v in left) {
      final cost = catalog.shoppingPrices[v.productId]?.costOf(
        v.quantity,
        v.unit,
      );
      if (cost == null) {
        unknown++;
      } else {
        estimate += cost;
      }
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Bozorlik roʻyxati'),
        actions: [
          IconButton(
            key: const Key('shopping-templates'),
            tooltip: 'Shablonlar',
            icon: const Icon(Icons.bookmarks_outlined),
            onPressed: () => showShoppingTemplates(context),
          ),
          IconButton(
            key: const Key('shopping-history'),
            tooltip: 'Xaridlar tarixi',
            icon: const Icon(Icons.history_rounded),
            onPressed: () => openShoppingHistory(context),
          ),
          PopupMenuButton<String>(
            key: const Key('shopping-more'),
            onSelected: (v) => switch (v) {
              'groups' => openShoppingGroups(context),
              _ => _clearTicked(),
            },
            itemBuilder: (_) => [
              const PopupMenuItem(
                key: Key('shopping-groups'),
                value: 'groups',
                child: Text('Guruh va toifa'),
              ),
              if (ticked.isNotEmpty)
                const PopupMenuItem(
                  key: Key('shopping-clear-ticked'),
                  value: 'clear',
                  child: Text('Olinganlarni olib tashlash'),
                ),
            ],
          ),
        ],
      ),
      body: Column(
        children: [
          if (due.isNotEmpty)
            _DueRow(
              due: due,
              onAdd: (d) async {
                await catalog.db.addShoppingLines([d.line]);
                await _loadHistory();
              },
              onSnooze: _snooze,
            ),
          Expanded(
            child: views.isEmpty
                ? const EmptyState(
                    icon: Icons.shopping_basket_rounded,
                    title: 'Roʻyxat boʻsh',
                    message:
                        'Katalogdan tanlang yoki pastda yozing: sabzi 2 kg, '
                        'non 3. Roʻyxat oiladagi hamma telefonda koʻrinadi, '
                        'bozordagi odam olganini belgilab boradi.',
                  )
                : ListView(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                    children: [
                      _ProgressCard(
                        done: ticked.length,
                        total: views.length,
                        estimate: estimate,
                        unknown: unknown,
                        warning: _budgetWarning(catalog, left),
                        onFinish: ticked.isEmpty
                            ? null
                            : () => _finishTrip(ticked),
                      ),
                      if (groups.length > 1)
                        _GroupFilter(
                          groups: groups,
                          views: views,
                          selected: filter,
                          onSelected: (g) => setState(() => _filter = g),
                        ),
                      for (final g in shown)
                        _GroupSection(
                          group: g,
                          views: [
                            for (final v in views)
                              if (v.group.key == g.key && !v.item.checked) v,
                            for (final v in views)
                              if (v.group.key == g.key && v.item.checked) v,
                          ],
                          onRemove: (v) => _remove([
                            v.item.id,
                          ], '"${v.name}" olib tashlandi'),
                        ),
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
                                  avatar: Text(
                                    ShopLine.parse(h).emoji,
                                    style: const TextStyle(fontSize: 15),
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
                        IconButton.filledTonal(
                          key: const Key('shopping-catalog'),
                          tooltip: 'Katalog',
                          icon: const Icon(Icons.grid_view_rounded),
                          onPressed: () async {
                            await showShoppingPicker(context);
                            await _loadHistory();
                          },
                        ),
                        // Voice adding stays in the phone app only.
                        if (!kIsWeb) ...[
                          const SizedBox(width: 4),
                          IconButton(
                            key: const Key('shopping-voice'),
                            tooltip: 'Ovoz bilan',
                            icon: const Icon(Icons.mic_rounded),
                            onPressed: _voice,
                          ),
                        ],
                        const SizedBox(width: 4),
                        Expanded(
                          child: TextField(
                            key: const Key('shopping-field'),
                            controller: _text,
                            focusNode: _focus,
                            maxLength: shoppingNameMax,
                            textCapitalization: TextCapitalization.sentences,
                            textInputAction: TextInputAction.done,
                            decoration: const InputDecoration(
                              hintText: 'Masalan: sabzi 2 kg, non 3',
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

/// Vaqti keldi: products the family buys regularly that are due again.
/// A tap adds one with its usual quantity; the cross hides it until it is
/// due the next time.
class _DueRow extends StatelessWidget {
  const _DueRow({
    required this.due,
    required this.onAdd,
    required this.onSnooze,
  });

  final List<DueProduct> due;
  final ValueChanged<DueProduct> onAdd;
  final ValueChanged<DueProduct> onSnooze;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      key: const Key('shopping-due'),
      color: scheme.secondaryContainer.withValues(alpha: 0.4),
      padding: const EdgeInsets.fromLTRB(16, 10, 0, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Vaqti keldi',
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 6),
          SizedBox(
            height: 40,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                for (final d in due)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: InputChip(
                      key: Key('due-${d.line.productId}'),
                      avatar: Text(d.line.emoji),
                      label: Text(
                        d.everyDays == 1
                            ? '${d.line.name} · har kuni'
                            : '${d.line.name} · har ${d.everyDays} kunda',
                      ),
                      onPressed: () => onAdd(d),
                      deleteButtonTooltipMessage: 'Keyinroq',
                      onDeleted: () => onSnooze(d),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// How much of the list is ticked, and Xarid tugadi once something is.
class _ProgressCard extends StatelessWidget {
  const _ProgressCard({
    required this.done,
    required this.total,
    required this.estimate,
    required this.unknown,
    required this.warning,
    required this.onFinish,
  });

  final int done;
  final int total;

  /// What the items still to buy should cost, from their last prices, and
  /// how many have no price yet.
  final int estimate;
  final int unknown;
  final String? warning;
  final VoidCallback? onFinish;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return Card(
      key: const Key('shopping-progress'),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Text(
                  '$done/$total',
                  style: text.titleLarge?.copyWith(fontWeight: FontWeight.w800),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    done == total ? 'Hammasi olingan' : 'olindi',
                    style: TextStyle(color: scheme.onSurfaceVariant),
                  ),
                ),
                if (estimate > 0)
                  Text(
                    '≈ ${formatMinor(estimate, 0)} soʻm',
                    key: const Key('shopping-estimate'),
                    style: text.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
              ],
            ),
            if (estimate > 0 && unknown > 0)
              Align(
                alignment: Alignment.centerRight,
                child: Text(
                  '$unknown ta narsaning narxi hali nomaʼlum',
                  style: TextStyle(
                    fontSize: 12,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ),
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: total == 0 ? 0 : done / total,
                minHeight: 8,
                backgroundColor: scheme.surfaceContainerHighest,
              ),
            ),
            if (warning != null)
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Row(
                  children: [
                    Icon(
                      Icons.warning_amber_rounded,
                      size: 18,
                      color: scheme.error,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        warning!,
                        key: const Key('shopping-budget-warning'),
                        style: TextStyle(color: scheme.error),
                      ),
                    ),
                  ],
                ),
              ),
            if (onFinish != null) ...[
              const SizedBox(height: 12),
              FilledButton.icon(
                key: const Key('shopping-finish'),
                icon: const Icon(Icons.flag_rounded),
                label: Text('Xarid tugadi · $done ta'),
                onPressed: onFinish,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// A row of chips that shows one group at a time.
class _GroupFilter extends StatelessWidget {
  const _GroupFilter({
    required this.groups,
    required this.views,
    required this.selected,
    required this.onSelected,
  });

  final List<ShopGroup> groups;
  final List<ShopView> views;
  final String? selected;
  final ValueChanged<String?> onSelected;

  @override
  Widget build(BuildContext context) {
    int left(String? g) => views
        .where((v) => !v.item.checked && (g == null || v.group.key == g))
        .length;
    return SizedBox(
      height: 48,
      child: ListView(
        key: const Key('shopping-filter'),
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(vertical: 4),
        children: [
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ChoiceChip(
              label: Text('Hammasi · ${left(null)}'),
              selected: selected == null,
              onSelected: (_) => onSelected(null),
            ),
          ),
          for (final g in groups)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                key: Key('shopping-filter-${g.key}'),
                avatar: Text(g.emoji),
                label: Text('${g.name} · ${left(g.key)}'),
                selected: selected == g.key,
                onSelected: (_) => onSelected(selected == g.key ? null : g.key),
              ),
            ),
        ],
      ),
    );
  }
}

class _GroupSection extends StatelessWidget {
  const _GroupSection({
    required this.group,
    required this.views,
    required this.onRemove,
  });

  final ShopGroup group;
  final List<ShopView> views;
  final ValueChanged<ShopView> onRemove;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final left = views.where((v) => !v.item.checked).length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 14, 4, 6),
          child: Row(
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: Color(group.color),
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  group.name,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
              Text(
                left == 0 ? 'olingan' : '$left/${views.length}',
                style: TextStyle(color: scheme.onSurfaceVariant),
              ),
            ],
          ),
        ),
        Card(
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              for (final v in views)
                ShoppingTile(view: v, onRemove: () => onRemove(v)),
            ],
          ),
        ),
      ],
    );
  }
}

/// An emoji in a soft circle of its group's colour.
class ShopEmoji extends StatelessWidget {
  const ShopEmoji({
    super.key,
    required this.emoji,
    required this.color,
    this.size = 40,
  });

  final String emoji;
  final int color;
  final double size;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: Color(color).withValues(alpha: dark ? 0.25 : 0.12),
        shape: BoxShape.circle,
      ),
      child: Text(emoji, style: TextStyle(fontSize: size * 0.5)),
    );
  }
}

/// − 2 kg +: changes an item's quantity.
class QtyStepper extends StatelessWidget {
  const QtyStepper({
    super.key,
    required this.quantity,
    required this.unit,
    required this.onChanged,
    this.keyPrefix = '',
  });

  final double? quantity;
  final String? unit;
  final void Function(double? quantity, String? unit) onChanged;
  final String keyPrefix;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final label = qtyLabel(quantity, unit);
    // With no amount yet there is only a plus, which starts one.
    if (quantity == null) {
      return Container(
        decoration: BoxDecoration(
          color: scheme.surfaceContainerHighest,
          shape: BoxShape.circle,
        ),
        child: _StepButton(
          key: Key('${keyPrefix}plus'),
          icon: Icons.add_rounded,
          onTap: () => onChanged(
            stepQty(quantity, unit, up: true),
            unit ?? unitPiece.key,
          ),
        ),
      );
    }
    return Container(
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _StepButton(
            key: Key('${keyPrefix}minus'),
            icon: Icons.remove_rounded,
            onTap: () => onChanged(stepQty(quantity, unit, up: false), unit),
          ),
          ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 40),
            child: Text(
              label,
              textAlign: TextAlign.center,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
          _StepButton(
            key: Key('${keyPrefix}plus'),
            icon: Icons.add_rounded,
            onTap: () => onChanged(
              stepQty(quantity, unit, up: true),
              unit ?? unitPiece.key,
            ),
          ),
        ],
      ),
    );
  }
}

class _StepButton extends StatelessWidget {
  const _StepButton({super.key, required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => InkResponse(
    onTap: onTap,
    radius: 18,
    child: Padding(
      padding: const EdgeInsets.all(6),
      child: Icon(
        icon,
        size: 18,
        color: onTap == null
            ? Theme.of(context).disabledColor
            : Theme.of(context).colorScheme.primary,
      ),
    ),
  );
}

/// One item: tap to tick or untick, hold to change, swipe to remove, and
/// − and + for the quantity while it is still to buy.
class ShoppingTile extends StatelessWidget {
  const ShoppingTile({super.key, required this.view, required this.onRemove});

  final ShopView view;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final db = Catalog.of(context).db;
    final access = FamilyScope.of(context);
    final scheme = Theme.of(context).colorScheme;
    final item = view.item;
    final who = access.isShared ? access.nameOf(item.createdBy) : null;
    final tickedBy = item.checked && access.isShared
        ? access.nameOf(item.checkedBy)
        : null;
    final catalog = Catalog.of(context);
    final price = catalog.shoppingPrices[view.productId];
    final cost = price?.costOf(view.quantity, view.unit);
    final old = price?.isOld(DateTime.now()) ?? false;
    final subtitle = [
      if (cost != null)
        '≈ ${formatMinor(cost, 0)} soʻm${price!.store == null ? '' : ' · ${price.store}'}',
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
        key: Key('shopping-item-${view.name}'),
        contentPadding: const EdgeInsets.only(left: 12, right: 8),
        leading: item.checked
            ? Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: scheme.primary,
                  shape: BoxShape.circle,
                ),
                child: Icon(Icons.check_rounded, color: scheme.onPrimary),
              )
            : ShopEmoji(emoji: view.emoji, color: view.group.color),
        title: Text(
          view.name,
          style: item.checked
              ? TextStyle(
                  color: scheme.onSurfaceVariant,
                  decoration: TextDecoration.lineThrough,
                )
              : const TextStyle(fontWeight: FontWeight.w600),
        ),
        subtitle: subtitle.isEmpty
            ? null
            : Text(
                subtitle,
                style: old ? TextStyle(color: scheme.outline) : null,
              ),
        trailing: item.checked
            ? (view.qty.isEmpty
                  ? null
                  : Text(
                      view.qty,
                      style: TextStyle(color: scheme.onSurfaceVariant),
                    ))
            : QtyStepper(
                keyPrefix: 'qty-${view.name}-',
                quantity: view.quantity,
                unit: view.unit,
                onChanged: (q, u) => db.setShoppingQuantity(item.id, q, u),
              ),
        onTap: () => db.setShoppingChecked(item.id, !item.checked),
        onLongPress: () => showShoppingItemEditor(context, view),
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
    final catalog = Catalog.of(context);
    final left = [
      for (final v in catalog.shopViews)
        if (!v.item.checked) v,
    ];
    if (left.isEmpty) return const SizedBox.shrink();
    final scheme = Theme.of(context).colorScheme;
    final names = left.take(3).map((v) => '${v.emoji} ${v.label}').join(', ');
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
