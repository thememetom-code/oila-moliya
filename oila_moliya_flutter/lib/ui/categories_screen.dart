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
    final list = catalog.categories.where((c) => c.kind == kind.name).toList();
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 120),
      children: [
        Card(
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              for (final c in list)
                ListTile(
                  leading: IconBadge(
                    icon: categoryIcon(c.icon),
                    color: c.hidden ? scheme.outline : Color(c.color),
                  ),
                  title: Text(
                    c.name,
                    style: TextStyle(color: c.hidden ? scheme.outline : null),
                  ),
                  subtitle: c.hidden ? const Text('Yashirilgan') : null,
                  onTap: !FamilyScope.of(context).canManageSetup
                      ? null
                      : () => showCategoryEditor(
                          context,
                          kind: kind,
                          category: c,
                        ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Adds a category, or changes [category].
Future<void> showCategoryEditor(
  BuildContext context, {
  required EntryType kind,
  Category? category,
}) {
  final db = Catalog.of(context).db;
  final name = TextEditingController(text: category?.name ?? '');
  var icon = category?.icon ?? 'other';
  var color = category?.color ?? categoryColors.first;
  var hidden = category?.hidden ?? false;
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
                category == null ? 'Yangi toifa' : 'Toifani oʻzgartirish',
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
