import 'dart:async';

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../data/budget_math.dart';
import '../data/database.dart';
import '../money.dart';
import '../sync/sync_service.dart';
import '../theme.dart';
import 'catalog.dart';
import 'goal_sheet.dart';
import 'icons.dart';

/// Byudjet: each category's monthly limit with how much is spent and left,
/// and the family's savings goals under them.
class BudgetTab extends StatefulWidget {
  const BudgetTab({super.key});

  @override
  State<BudgetTab> createState() => _BudgetTabState();
}

class _BudgetTabState extends State<BudgetTab> {
  late DateTime _month = _firstOf(DateTime.now());
  AppDatabase? _db;
  SyncService? _sync;
  late Stream<List<Budget>> _budgets;
  late Stream<List<Goal>> _goals;
  StreamSubscription<List<Entry>>? _entries;
  SpentByCategory _spent = const {};
  bool _familyTotalsMissing = false;
  DateTime? _fetchedAt;
  String? _fetchedMonth;
  SpentByCategory? _family;
  int _loadRun = 0;

  static DateTime _firstOf(DateTime d) => DateTime(d.year, d.month);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final db = Catalog.of(context).db;
    final sync = FamilyScope.syncOf(context);
    if (db != _db) {
      _db = db;
      _budgets = db.watchBudgets();
      _goals = db.watchGoals();
      _watchMonth();
    }
    if (sync != _sync) {
      _sync?.removeListener(_onSync);
      _sync = sync;
      _sync?.addListener(_onSync);
      _load();
    }
  }

  @override
  void dispose() {
    _entries?.cancel();
    _sync?.removeListener(_onSync);
    super.dispose();
  }

  void _watchMonth() {
    _entries?.cancel();
    _entries = _db!
        .watchEntries(from: _month, to: DateTime(_month.year, _month.month + 1))
        .listen((_) => _load());
  }

  void _onSync() {
    // Fetch the family's totals again after each finished sync.
    final s = _sync;
    if (s != null &&
        s.lastSync != _fetchedAt &&
        s.status != SyncStatus.syncing) {
      _load();
    }
  }

  /// Works out the spending behind the bars. Someone who sees every account
  /// has every entry on the phone; anyone else gets the whole family's
  /// totals from the server, plus what their phone has not sent yet.
  Future<void> _load() async {
    final db = _db;
    if (db == null) return;
    final run = ++_loadRun;
    final from = _month;
    final to = DateTime(from.year, from.month + 1);
    final sync = _sync;
    SpentByCategory spent;
    var missing = false;
    if (sync == null || sync.access.seesEverything) {
      spent = await db.spentOnPhone(from, to);
    } else {
      final month = monthKey(from);
      if (_family == null ||
          _fetchedMonth != month ||
          _fetchedAt != sync.lastSync) {
        _fetchedAt = sync.lastSync;
        _fetchedMonth = month;
        _family = await sync.familySpent(from);
      }
      final family = _family;
      if (family == null) {
        missing = true;
        spent = await db.spentOnPhone(from, to);
      } else {
        spent = mergeSpent(
          family,
          await db.spentOnPhone(from, to, onlyUnsent: true),
        );
      }
    }
    if (!mounted || run != _loadRun) return;
    setState(() {
      _spent = spent;
      _familyTotalsMissing = missing;
    });
  }

  void _moveMonth(int by) {
    setState(() {
      _month = DateTime(_month.year, _month.month + by);
      _spent = const {};
    });
    _watchMonth();
  }

  @override
  Widget build(BuildContext context) {
    final catalog = Catalog.of(context);
    final access = FamilyScope.of(context);
    final scheme = Theme.of(context).colorScheme;
    final month = monthKey(_month);
    final title = toBeginningOfSentenceCase(
      DateFormat('LLLL y', 'uz').format(_month),
    );
    final thisMonth = _firstOf(DateTime.now());

    return StreamBuilder<List<Budget>>(
      stream: _budgets,
      builder: (context, budgetSnap) {
        final lines = budgetLines(
          categories: catalog.categories,
          budgets: budgetSnap.data ?? const [],
          spent: _spent,
          month: month,
          mainCurrencyId: catalog.mainCurrency?.id,
          rates: catalog.rates,
        );
        final limited = lines.where((l) => l.limit != null).toList();
        final open = lines
            .where(
              (l) =>
                  l.limit == null &&
                  (l.spent > 0 ||
                      l.otherCurrencies.isNotEmpty ||
                      l.converted.isNotEmpty ||
                      (access.canManageBudgets && !l.category.hidden)),
            )
            .toList();
        final main = catalog.mainCurrency;
        var limitTotal = 0;
        var spentTotal = 0;
        for (final l in limited) {
          if (l.limit!.currencyId != main?.id) continue;
          limitTotal += l.limit!.amount;
          spentTotal += l.spent;
        }

        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 120),
          children: [
            Row(
              children: [
                IconButton(
                  key: const Key('budget-prev'),
                  tooltip: 'Oldingi oy',
                  icon: const Icon(Icons.chevron_left_rounded),
                  onPressed: () => _moveMonth(-1),
                ),
                Expanded(
                  child: Text(
                    title,
                    key: const Key('budget-month'),
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                IconButton(
                  key: const Key('budget-next'),
                  tooltip: 'Keyingi oy',
                  icon: const Icon(Icons.chevron_right_rounded),
                  onPressed: _month.isAfter(thisMonth)
                      ? null
                      : () => _moveMonth(1),
                ),
              ],
            ),
            const SizedBox(height: 4),
            if (main != null && limited.isNotEmpty)
              _SummaryCard(limit: limitTotal, spent: spentTotal, currency: main)
            else
              Card(
                child: ListTile(
                  leading: Icon(Icons.pie_chart_rounded, color: scheme.primary),
                  title: const Text('Bu oyga chegara qoʻyilmagan'),
                  subtitle: Text(
                    access.canManageBudgets
                        ? 'Pastdagi toifani bosib, oylik chegara qoʻying. '
                              'U keyingi oylarga ham oʻtadi.'
                        : 'Chegaralarni oila egasi yoki ruxsati borlar '
                              'qoʻyadi.',
                  ),
                ),
              ),
            if (_familyTotalsMissing)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  'Butun oila xarajati internet boʻlganda yangilanadi. '
                  'Hozir faqat shu telefondagilar hisoblangan.',
                  style: TextStyle(color: scheme.onSurfaceVariant),
                ),
              ),
            if (limited.isNotEmpty) ...[
              const SizedBox(height: 16),
              const _Header('Chegaralar'),
              Card(
                clipBehavior: Clip.antiAlias,
                child: Column(
                  children: [
                    for (final l in limited)
                      _LimitTile(
                        line: l,
                        onTap: access.canManageBudgets
                            ? () => _editLimit(context, l, month)
                            : null,
                      ),
                  ],
                ),
              ),
            ],
            if (open.isNotEmpty) ...[
              const SizedBox(height: 16),
              const _Header('Chegarasiz toifalar'),
              Card(
                clipBehavior: Clip.antiAlias,
                child: Column(
                  children: [
                    for (final l in open)
                      _OpenTile(
                        line: l,
                        onTap: access.canManageBudgets
                            ? () => _editLimit(context, l, month)
                            : null,
                      ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 16),
            _Header(
              'Jamgʻarma maqsadlari',
              action: access.canManageBudgets ? 'Yangi maqsad' : null,
              actionKey: const Key('goal-add'),
              onAction: () => showGoalSheet(context),
            ),
            StreamBuilder<List<Goal>>(
              stream: _goals,
              builder: (context, snap) {
                final goals = (snap.data ?? const <Goal>[])
                    .where((g) => catalog.account(g.accountId) != null)
                    .toList();
                if (goals.isEmpty) {
                  return Card(
                    child: ListTile(
                      leading: Icon(
                        Icons.savings_rounded,
                        color: scheme.primary,
                      ),
                      title: const Text('Hali maqsad yoʻq'),
                      subtitle: Text(
                        access.canManageBudgets
                            ? 'Masalan: mashina, toʻy yoki taʼtil uchun pul '
                                  'yigʻish'
                            : 'Maqsadlarni oila egasi yoki ruxsati borlar '
                                  'qoʻshadi.',
                      ),
                    ),
                  );
                }
                return Column(
                  children: [
                    for (final g in goals)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: GoalCard(goal: g),
                      ),
                  ],
                );
              },
            ),
          ],
        );
      },
    );
  }

  Future<void> _editLimit(
    BuildContext context,
    CategoryBudgetLine line,
    String month,
  ) async {
    final catalog = Catalog.of(context);
    final currency = line.limit == null
        ? catalog.mainCurrency
        : catalog.currency(line.limit!.currencyId);
    if (currency == null) return;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => _LimitSheet(
        db: catalog.db,
        line: line,
        month: month,
        monthStart: _month,
        currency: currency,
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header(this.title, {this.action, this.actionKey, this.onAction});

  final String title;
  final String? action;
  final Key? actionKey;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 0, 0, 6),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
            ),
          ),
          if (action != null)
            TextButton.icon(
              key: actionKey,
              onPressed: onAction,
              icon: const Icon(Icons.add_rounded, size: 18),
              label: Text(action!),
            ),
        ],
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({
    required this.limit,
    required this.spent,
    required this.currency,
  });

  final int limit;
  final int spent;
  final Currency currency;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final left = limit - spent;
    final over = left < 0;
    final share = limit == 0 ? 0.0 : (spent / limit).clamp(0.0, 1.0);
    return Card(
      color: scheme.primary,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              over ? 'Chegaradan oshdi' : 'Qoldi',
              style: TextStyle(color: scheme.onPrimary.withValues(alpha: 0.85)),
            ),
            const SizedBox(height: 4),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                formatMoney(left.abs(), currency),
                key: const Key('budget-left-total'),
                style: TextStyle(
                  color: scheme.onPrimary,
                  fontSize: 30,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: share.toDouble(),
                minHeight: 8,
                color: over ? const Color(0xFFFFB4AB) : scheme.onPrimary,
                backgroundColor: scheme.onPrimary.withValues(alpha: 0.25),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              '${formatMoney(spent, currency)} sarflandi, '
              'chegara ${formatMoney(limit, currency)}',
              style: TextStyle(color: scheme.onPrimary.withValues(alpha: 0.9)),
            ),
          ],
        ),
      ),
    );
  }
}

/// Bar colour: green, amber from 80 %, red when over.
Color barColor(BuildContext context, CategoryBudgetLine l) {
  if (l.over) return overspendRed;
  if (l.share >= 0.8) return const Color(0xFFF29D38);
  return Theme.of(context).colorScheme.primary;
}

String _others(Catalog catalog, Map<String, int> others) => [
  for (final e in others.entries)
    if (catalog.currency(e.key) != null)
      formatMoney(e.value, catalog.currency(e.key)!),
].join(', ');

class _LimitTile extends StatelessWidget {
  const _LimitTile({required this.line, this.onTap});

  final CategoryBudgetLine line;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final catalog = Catalog.of(context);
    final scheme = Theme.of(context).colorScheme;
    final currency = catalog.currency(line.limit!.currencyId);
    if (currency == null) return const SizedBox.shrink();
    final color = barColor(context, line);
    final c = line.category;
    return InkWell(
      key: ValueKey('budget-${c.id}'),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                IconBadge(
                  icon: categoryIcon(c.icon),
                  color: Color(c.color),
                  size: 36,
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 2,
                  child: Text(
                    c.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
                const SizedBox(width: 8),
                Flexible(
                  flex: 3,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerRight,
                    child: Text(
                      '${formatMinor(line.spent, currency.decimals)} / '
                      '${formatMoney(line.limit!.amount, currency)}',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: line.over ? overspendRed : scheme.onSurface,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: line.share,
                minHeight: 8,
                color: color,
                backgroundColor: scheme.surfaceContainerHighest,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              line.over
                  ? '${formatMoney(-line.left, currency)} oshib ketdi'
                  : '${formatMoney(line.left, currency)} qoldi',
              key: ValueKey('budget-left-${c.id}'),
              style: TextStyle(
                color: line.over ? overspendRed : scheme.onSurfaceVariant,
                fontWeight: line.over ? FontWeight.w600 : FontWeight.w400,
              ),
            ),
            if (line.converted.isNotEmpty)
              Text(
                'Shu jumladan ${_others(catalog, line.converted)} '
                '(oy kursi boʻyicha)',
                key: ValueKey('budget-converted-${c.id}'),
                style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 13),
              ),
            if (line.otherCurrencies.isNotEmpty)
              Text(
                '+ ${_others(catalog, line.otherCurrencies)} boshqa valyutada '
                '(kurs kiritilmagan, chegaraga kirmaydi)',
                style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 13),
              ),
          ],
        ),
      ),
    );
  }
}

class _OpenTile extends StatelessWidget {
  const _OpenTile({required this.line, this.onTap});

  final CategoryBudgetLine line;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final catalog = Catalog.of(context);
    final scheme = Theme.of(context).colorScheme;
    final main = catalog.mainCurrency;
    final c = line.category;
    final parts = [
      if (main != null && line.spent > 0) formatMoney(line.spent, main),
      if (line.otherCurrencies.isNotEmpty)
        _others(catalog, line.otherCurrencies),
    ];
    return ListTile(
      key: ValueKey('budget-open-${c.id}'),
      leading: IconBadge(icon: categoryIcon(c.icon), color: Color(c.color)),
      title: Text(c.name, style: const TextStyle(fontWeight: FontWeight.w600)),
      subtitle: Text(
        parts.isEmpty ? 'Bu oy xarajat yoʻq' : '${parts.join(', ')} sarflandi',
      ),
      trailing: onTap == null
          ? null
          : Text(
              'Chegara qoʻyish',
              style: TextStyle(
                color: scheme.primary,
                fontWeight: FontWeight.w600,
              ),
            ),
      onTap: onTap,
    );
  }
}

/// Sets, changes or takes off one category's limit from a month on.
class _LimitSheet extends StatefulWidget {
  const _LimitSheet({
    required this.db,
    required this.line,
    required this.month,
    required this.monthStart,
    required this.currency,
  });

  final AppDatabase db;
  final CategoryBudgetLine line;
  final String month;
  final DateTime monthStart;
  final Currency currency;

  @override
  State<_LimitSheet> createState() => _LimitSheetState();
}

class _LimitSheetState extends State<_LimitSheet> {
  late final _amount = TextEditingController(
    text: widget.line.limit == null
        ? ''
        : formatMinor(widget.line.limit!.amount, widget.currency.decimals),
  );
  String? _problem;

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  Future<void> _save(int amount) async {
    await widget.db.saveBudget(
      categoryId: widget.line.category.id,
      month: widget.month,
      amount: amount,
      currencyId: widget.currency.id,
    );
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final monthName = DateFormat('LLLL y', 'uz').format(widget.monthStart);
    final insets = MediaQuery.of(context).viewInsets.bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(16, 0, 16, 16 + insets),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            '${widget.line.category.name}: oylik chegara',
            style: Theme.of(
              context,
            ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 16),
          TextField(
            key: const Key('limit-amount'),
            controller: _amount,
            autofocus: true,
            keyboardType: TextInputType.numberWithOptions(
              decimal: widget.currency.decimals > 0,
            ),
            decoration: InputDecoration(
              labelText: 'Chegara',
              suffixText: widget.currency.symbol,
              helperText: '$monthName dan boshlab har oy',
              errorText: _problem,
              border: const OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 16),
          FilledButton(
            key: const Key('limit-save'),
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(52),
            ),
            onPressed: () {
              final v = parseMinor(_amount.text, widget.currency.decimals);
              if (v == null || v <= 0) {
                setState(() => _problem = 'Chegarani kiriting');
                return;
              }
              _save(v);
            },
            child: const Text('Saqlash'),
          ),
          if (widget.line.limit != null) ...[
            const SizedBox(height: 8),
            TextButton(
              key: const Key('limit-remove'),
              onPressed: () => _save(0),
              child: Text('$monthName dan chegarani olib tashlash'),
            ),
          ],
        ],
      ),
    );
  }
}
