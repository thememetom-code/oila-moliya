// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../data/database.dart';
import '../data/seed.dart';
import '../sync/sync_service.dart';
import 'catalog.dart';
import 'icons.dart';

/// Toifalar: expense and income categories; rename, add, hide.
class CategoriesScreen extends StatelessWidget {
  const CategoriesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Builder(
        builder: (context) => Scaffold(
          appBar: AppBar(
            title: const Text('Toifalar'),
            bottom: const TabBar(
              tabs: [
                Tab(text: 'Xarajat'),
                Tab(text: 'Daromad'),
              ],
            ),
          ),
          floatingActionButton: !FamilyScope.of(context).canManageSetup
              ? null
              : FloatingActionButton.extended(
                  icon: const Icon(Icons.add_rounded),
                  label: const Text('Toifa qoʻshish'),
                  onPressed: () {
                    final kind = DefaultTabController.of(context).index == 0
                        ? EntryType.expense
                        : EntryType.income;
                    showCategoryEditor(context, kind: kind);
                  },
                ),
          body: const TabBarView(
            children: [
              _CategoryList(kind: EntryType.expense),
              _CategoryList(kind: EntryType.income),
            ],
          ),
        ),
      ),
    );
  }
}

class _CategoryList extends StatelessWidget {
  const _CategoryList({required this.kind});
  final EntryType kind;

  @override
  Widget build(BuildContext context) {
    final catalog = Catalog.of(context);
    final scheme = Theme.of(context).colorScheme;
    final canManage = FamilyScope.of(context).canManageSetup;
    final mains = catalog.categories
        .where((c) => c.kind == kind.name && catalog.parentOf(c) == null)
        .toList();

    Widget tile(Category c, {required bool sub}) {
      final hidden =
          c.hidden || (sub && (catalog.parentOf(c)?.hidden ?? false));
      return ListTile(
        key: ValueKey('category-${c.name}'),
        contentPadding: EdgeInsets.only(left: sub ? 56 : 16, right: 8),
        leading: IconBadge(
          icon: sub
              ? Icons.subdirectory_arrow_right_rounded
              : categoryIcon(c.icon),
          color: hidden ? scheme.outline : Color(c.color),
          size: sub ? 32 : 40,
        ),
        title: Text(
          c.name,
          style: TextStyle(color: hidden ? scheme.outline : null),
        ),
        subtitle: c.hidden ? const Text('Yashirilgan') : null,
        trailing: sub || !canManage
            ? null
            : IconButton(
                key: ValueKey('add-subcategory-${c.name}'),
                tooltip: 'Ichki toifa qoʻshish',
                icon: const Icon(Icons.add_rounded),
                onPressed: () =>
                    showCategoryEditor(context, kind: kind, parent: c),
              ),
        onTap: !canManage
            ? null
            : () => showCategoryEditor(context, kind: kind, category: c),
      );
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 120),
      children: [
        if (canManage)
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
            child: Text(
              'Toifa yonidagi + orqali uning ichki toifasini qoʻshing, '
              'masalan Repetitor ichida Matematika.',
              style: TextStyle(color: scheme.onSurfaceVariant),
            ),
          ),
        Card(
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              for (final c in mains) ...[
                tile(c, sub: false),
                for (final sub in catalog.subcategoriesOf(c.id))
                  tile(sub, sub: true),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

/// Adds a category, or changes [category].
/// With [parent], the new category is made as a subcategory of it.
Future<void> showCategoryEditor(
  BuildContext context, {
  required EntryType kind,
  Category? category,
  Category? parent,
}) {
  final catalog = Catalog.of(context);
  final db = catalog.db;
  final name = TextEditingController(text: category?.name ?? '');
  var icon = category?.icon ?? parent?.icon ?? 'other';
  var color = category?.color ?? parent?.color ?? categoryColors.first;
  var hidden = category?.hidden ?? false;
  var parentId = category == null ? parent?.id : catalog.parentOf(category)?.id;
  // A category with subcategories of its own stays a main category.
  final hasSubs =
      category != null && catalog.subcategoriesOf(category.id).isNotEmpty;
  final parentChoices = catalog.categories
      .where(
        (c) =>
            c.kind == kind.name &&
            c.id != category?.id &&
            catalog.parentOf(c) == null,
      )
      .toList();
  String? problem;
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (context) => StatefulBuilder(
      builder: (context, setState) => Padding(
        padding: EdgeInsets.fromLTRB(
          16,
          0,
          16,
          16 + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                category != null
                    ? 'Toifani oʻzgartirish'
                    : parentId != null
                    ? 'Yangi ichki toifa'
                    : 'Yangi toifa',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: name,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: 'Nomi',
                  border: OutlineInputBorder(),
                ),
              ),
              if (!hasSubs && parentChoices.isNotEmpty) ...[
                const SizedBox(height: 12),
                DropdownButtonFormField<String?>(
                  key: const Key('category-parent'),
                  initialValue: parentId,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Qaysi toifa ichida',
                    border: OutlineInputBorder(),
                  ),
                  items: [
                    const DropdownMenuItem<String?>(
                      value: null,
                      child: Text('Hech qaysi (asosiy toifa)'),
                    ),
                    for (final c in parentChoices)
                      DropdownMenuItem<String?>(
                        value: c.id,
                        child: Text(c.name),
                      ),
                  ],
                  onChanged: (v) => setState(() => parentId = v),
                ),
              ],
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final c in categoryColors)
                    InkWell(
                      customBorder: const CircleBorder(),
                      onTap: () => setState(() => color = c),
                      child: CircleAvatar(
                        radius: 16,
                        backgroundColor: Color(c),
                        child: c == color
                            ? const Icon(
                                Icons.check_rounded,
                                color: Colors.white,
                                size: 18,
                              )
                            : null,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final entry in categoryIcons.entries)
                    InkWell(
                      customBorder: const CircleBorder(),
                      onTap: () => setState(() => icon = entry.key),
                      child: Container(
                        padding: const EdgeInsets.all(2),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: entry.key == icon
                                ? Color(color)
                                : Colors.transparent,
                            width: 2,
                          ),
                        ),
                        child: IconBadge(
                          icon: entry.value,
                          color: Color(color),
                          size: 36,
                        ),
                      ),
                    ),
                ],
              ),
              if (category != null)
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Yashirish'),
                  subtitle: const Text(
                    'Yangi amallarda koʻrinmaydi, eski amallar qoladi',
                  ),
                  value: hidden,
                  onChanged: (v) => setState(() => hidden = v),
                ),
              if (problem != null)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    problem!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ),
              const SizedBox(height: 12),
              Row(
                children: [
                  if (category != null)
                    TextButton(
                      onPressed: () async {
                        if (hasSubs) {
                          setState(
                            () => problem =
                                'Bu toifaning ichki toifalari bor. Avval '
                                'ularni oʻchiring yoki boshqa joyga koʻchiring.',
                          );
                          return;
                        }
                        if (await db.categoryInUse(category.id)) {
                          setState(
                            () => problem =
                                'Bu toifada amallar bor. Uni yashirish mumkin.',
                          );
                          return;
                        }
                        await db.deleteCategory(category.id);
                        if (context.mounted) Navigator.pop(context);
                      },
                      child: const Text('Oʻchirish'),
                    ),
                  const Spacer(),
                  FilledButton(
                    onPressed: () async {
                      if (name.text.trim().isEmpty) {
                        setState(() => problem = 'Toifa nomini yozing');
                        return;
                      }
                      await db.saveCategory(
                        id: category?.id,
                        name: name.text.trim(),
                        kind: kind,
                        icon: icon,
                        color: color,
                        hidden: hidden,
                        parentId: hasSubs ? null : parentId,
                      );
                      if (context.mounted) Navigator.pop(context);
                    },
                    child: const Text('Saqlash'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
