import 'dart:async';

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../data/database.dart';
import '../data/report_math.dart';
import '../data/rates.dart';
import '../money.dart';
import '../sync/sync_service.dart';
import '../theme.dart';
import 'catalog.dart';
import 'food_report.dart';
import 'icons.dart';
import 'rate_dialog.dart';

/// How many months the trend shows.
const trendMonths = 6;

/// Hisobot: one month's income and spending in the main currency, by
/// category and by member, and the last six months side by side. Other
/// currencies count at each month's rate. Someone without the full family
/// report sees only the entries they made themselves.
class ReportsTab extends StatefulWidget {
  const ReportsTab({super.key});

  @override
  State<ReportsTab> createState() => _ReportsTabState();
}

class _ReportsTabState extends State<ReportsTab> {
  late DateTime _month = DateTime(DateTime.now().year, DateTime.now().month);
  AppDatabase? _db;
  SyncService? _sync;
  StreamSubscription<List<Entry>>? _entries;
  List<Entry> _phone = const [];
  List<ReportRow>? _family;
  String? _familyKey;
  DateTime? _fetchedAt;
  bool _familyMissing = false;
  int _loadRun = 0;

  List<DateTime> get _months => monthsEnding(_month, trendMonths);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final db = Catalog.of(context).db;
    final sync = FamilyScope.syncOf(context);
    if (db != _db) {
      _db = db;
      _watch();
    }
    if (sync != _sync) {
      _sync?.removeListener(_onSync);
      _sync = sync;
      _sync?.addListener(_onSync);
      _loadFamily();
    }
  }

  @override
  void dispose() {
    _entries?.cancel();
    _sync?.removeListener(_onSync);
    super.dispose();
  }

  void _watch() {
    _entries?.cancel();
    final months = _months;
    _entries = _db!
        .watchEntries(
          from: months.first,
          to: DateTime(months.last.year, months.last.month + 1),
        )
        .listen((v) {
          if (!mounted) return;
          setState(() => _phone = v);
        });
  }

  void _onSync() {
    final s = _sync;
    if (s != null &&
        s.lastSync != _fetchedAt &&
        s.status != SyncStatus.syncing) {
      _loadFamily();
    }
  }

  /// The whole family's totals, for someone allowed the full report who
  /// cannot open every account (so the phone does not have every entry).
  Future<void> _loadFamily() async {
    final sync = _sync;
    if (sync == null ||
        sync.access.seesEverything ||
        !sync.access.canSeeFullReport) {
      // The phone has everything this person may see; the next build
      // counts it.
      _family = null;
      _familyMissing = false;
      return;
    }
    final run = ++_loadRun;
    final months = _months;
    final key = '${monthKey(months.first)}_${monthKey(months.last)}';
    _fetchedAt = sync.lastSync;
    final rows = await sync.familyReport(months);
    if (!mounted || run != _loadRun) return;
    setState(() {
      _family = rows;
      _familyKey = key;
      _familyMissing = rows == null;
    });
  }

  void _moveMonth(int by) {
    setState(() {
      _month = DateTime(_month.year, _month.month + by);
      _phone = const [];
      _family = null;
    });
    _watch();
    _loadFamily();
  }

  void _pick(DateTime month) {
    if (month == _month) return;
    _moveMonth((month.year - _month.year) * 12 + month.month - _month.month);
  }

  @override
  Widget build(BuildContext context) {
    final catalog = Catalog.of(context);
    final access = FamilyScope.of(context);
    final scheme = Theme.of(context).colorScheme;
    final main = catalog.mainCurrency;
    final months = _months;
    final keys = [for (final m in months) monthKey(m)];
    final thisMonth = DateTime(DateTime.now().year, DateTime.now().month);
    final full = access.canSeeFullReport;

    // Where the numbers come from.
    List<ReportRow> rows;
    if (!full) {
      rows = rowsFromEntries(_phone, months, onlyBy: access.myUserId);
    } else if (access.seesEverything || _sync == null) {
      rows = rowsFromEntries(_phone, months);
    } else if (_family != null && _familyKey == '${keys.first}_${keys.last}') {
      rows = [
        ..._family!,
        ...rowsFromEntries(_phone, months, onlyUnsent: true),
      ];
    } else {
      rows = rowsFromEntries(_phone, months);
    }
    final reports = buildReports(
      rows: rows,
      months: keys,
      rates: catalog.rates,
    );
    final report = reports[keys.last]!;

    final title = monthTitle(_month);
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 120),
      children: [
        Row(
          children: [
            IconButton(
              key: const Key('report-prev'),
              tooltip: 'Oldingi oy',
              icon: const Icon(Icons.chevron_left_rounded),
              onPressed: () => _moveMonth(-1),
            ),
            Expanded(
              child: Text(
                title,
                key: const Key('report-month'),
                textAlign: TextAlign.center,
                style: Theme.of(
                  context,
                ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
              ),
            ),
            IconButton(
              key: const Key('report-next'),
              tooltip: 'Keyingi oy',
              icon: const Icon(Icons.chevron_right_rounded),
              onPressed: _month.isBefore(thisMonth)
                  ? () => _moveMonth(1)
                  : null,
            ),
          ],
        ),
        const SizedBox(height: 4),
        if (main != null) _Summary(report: report, currency: main),
        if (full) FoodReportCard(month: _month),
        if (!full)
          _Note(
            icon: Icons.person_outline_rounded,
            text: 'Bu hisobotda faqat siz kiritgan amallar bor.',
          ),
        if (full && _familyMissing)
          _Note(
            icon: Icons.cloud_off_rounded,
            text:
                'Butun oila hisoboti internet boʻlganda yangilanadi. Hozir '
                'faqat shu telefondagi amallar hisoblangan.',
          ),
        for (final r in report.ratesUsed.entries)
          if (catalog.currency(r.key) != null && main != null)
            _Note(
              key: ValueKey('report-rate-${r.key}'),
              icon: Icons.currency_exchange_rounded,
              text: _rateNote(
                catalog.currency(r.key)!,
                main,
                r.value,
                keys.last,
              ),
              action: access.canManageSetup && r.value.month != keys.last
                  ? 'Kiritish'
                  : null,
              onAction: () => showRateDialog(
                context,
                catalog.currency(r.key)!,
                month: _month,
              ),
            ),
        for (final u in report.unconverted.entries)
          if (catalog.currency(u.key) != null)
            _Note(
              key: ValueKey('report-unconverted-${u.key}'),
              icon: Icons.info_outline_rounded,
              color: const Color(0xFFF29D38),
              text:
                  '${formatMoney(u.value, catalog.currency(u.key)!)} hisobga '
                  'kirmadi: ${catalog.currency(u.key)!.name} kursi hali '
                  'kiritilmagan.',
              action: access.canManageSetup ? 'Kurs kiritish' : null,
              onAction: () => showRateDialog(
                context,
                catalog.currency(u.key)!,
                month: _month,
              ),
            ),
        if (main != null && report.expense > 0) ...[
          const SizedBox(height: 16),
          const _Header('Xarajatlar toifalar boʻyicha'),
          _CategoryCard(
            amounts: report.expenseByCategory,
            total: report.expense,
            currency: main,
            prefix: 'report-exp',
          ),
        ],
        if (main != null && report.income > 0) ...[
          const SizedBox(height: 16),
          const _Header('Daromad toifalar boʻyicha'),
          _CategoryCard(
            amounts: report.incomeByCategory,
            total: report.income,
            currency: main,
            prefix: 'report-inc',
          ),
        ],
        if (main != null && full && access.isShared && !report.isEmpty) ...[
          const SizedBox(height: 16),
          const _Header('Oila aʼzolari boʻyicha'),
          _MemberCard(report: report, currency: main),
        ],
        if (main != null && report.isEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 16),
            child: Card(
              child: ListTile(
                leading: Icon(Icons.bar_chart_rounded, color: scheme.primary),
                title: const Text('Bu oyda amal yoʻq'),
                subtitle: const Text(
                  'Xarajat yoki daromad kiritilganda hisobot shu yerda chiqadi.',
                ),
              ),
            ),
          ),
        if (main != null) ...[
          const SizedBox(height: 16),
          const _Header('Oxirgi 6 oy'),
          _TrendCard(
            months: months,
            reports: [for (final k in keys) reports[k]!],
            currency: main,
            selected: _month,
            onPick: _pick,
          ),
        ],
      ],
    );
  }

  static String _rateNote(
    Currency c,
    Currency main,
    RateUse use,
    String month,
  ) {
    final rate = '1 ${c.symbol} = ${showRate(use.rate)}\u00A0${main.symbol}';
    if (use.month == month) return '${c.name} shu oy kursi boʻyicha: $rate';
    final from = monthTitle(DateTime.parse('${use.month}-01')).toLowerCase();
    return '${c.name} $from kursi boʻyicha: $rate (bu oyga kurs kiritilmagan)';
  }
}

class _Header extends StatelessWidget {
  const _Header(this.title);
  final String title;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(4, 0, 0, 6),
    child: Text(
      title,
      style: Theme.of(
        context,
      ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
    ),
  );
}

class _Note extends StatelessWidget {
  const _Note({
    super.key,
    required this.icon,
    required this.text,
    this.color,
    this.action,
    this.onAction,
  });

  final IconData icon;
  final String text;
  final Color? color;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Row(
        children: [
          Icon(icon, size: 18, color: color ?? scheme.onSurfaceVariant),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 13),
            ),
          ),
          if (action != null)
            TextButton(onPressed: onAction, child: Text(action!)),
        ],
      ),
    );
  }
}

class _Summary extends StatelessWidget {
  const _Summary({required this.report, required this.currency});

  final MonthReport report;
  final Currency currency;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final net = report.net;
    final onPrimary = scheme.onPrimary;
    return Card(
      color: scheme.primary,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              net < 0 ? 'Xarajat daromaddan koʻp' : 'Oy qoldigʻi',
              style: TextStyle(color: onPrimary.withValues(alpha: 0.85)),
            ),
            const SizedBox(height: 4),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                formatMoney(net, currency, withSign: true),
                key: const Key('report-net'),
                style: TextStyle(
                  color: onPrimary,
                  fontSize: 30,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _Figure(
                    label: 'Daromad',
                    value: formatMoney(report.income, currency),
                    valueKey: const Key('report-income'),
                    color: onPrimary,
                  ),
                ),
                Expanded(
                  child: _Figure(
                    label: 'Xarajat',
                    value: formatMoney(report.expense, currency),
                    valueKey: const Key('report-expense'),
                    color: onPrimary,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Figure extends StatelessWidget {
  const _Figure({
    required this.label,
    required this.value,
    required this.valueKey,
    required this.color,
  });

  final String label;
  final String value;
  final Key valueKey;
  final Color color;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(label, style: TextStyle(color: color.withValues(alpha: 0.85))),
      FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerLeft,
        child: Text(
          value,
          key: valueKey,
          style: TextStyle(
            color: color,
            fontSize: 17,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    ],
  );
}

/// Each main category's share of the month, largest first. A main category
/// with money on its subcategories opens, on a tap, to show the split.
class _CategoryCard extends StatefulWidget {
  const _CategoryCard({
    required this.amounts,
    required this.total,
    required this.currency,
    required this.prefix,
  });

  final Map<String?, int> amounts;
  final int total;
  final Currency currency;
  final String prefix;

  @override
  State<_CategoryCard> createState() => _CategoryCardState();
}

class _CategoryCardState extends State<_CategoryCard> {
  final _open = <String?>{};

  @override
  Widget build(BuildContext context) {
    final catalog = Catalog.of(context);
    final mains = <String?, int>{};
    final parts = <String?, Map<String?, int>>{};
    for (final e in widget.amounts.entries) {
      if (e.value == 0) continue;
      final main = catalog.mainCategoryId(e.key);
      mains[main] = (mains[main] ?? 0) + e.value;
      final split = parts.putIfAbsent(main, () => {});
      split[e.key] = (split[e.key] ?? 0) + e.value;
    }
    final sorted = mains.entries.where((e) => e.value != 0).toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Column(
          children: [
            for (final e in sorted) ...[
              _row(
                context,
                key: ValueKey('${widget.prefix}-${e.key ?? 'none'}'),
                category: catalog.category(e.key),
                amount: e.value,
                share: widget.total == 0 ? 0.0 : e.value / widget.total,
                // Only a split with a subcategory in it opens.
                canOpen: parts[e.key]!.keys.any((k) => k != e.key),
                open: _open.contains(e.key),
                onTap: () => setState(
                  () => _open.contains(e.key)
                      ? _open.remove(e.key)
                      : _open.add(e.key),
                ),
              ),
              if (_open.contains(e.key))
                for (final p
                    in (parts[e.key]!.entries
                        .where((p) => p.value != 0)
                        .toList()
                      ..sort((a, b) => b.value.compareTo(a.value))))
                  _row(
                    context,
                    key: ValueKey('${widget.prefix}-sub-${p.key ?? 'none'}'),
                    category: catalog.category(p.key),
                    label: p.key == e.key ? 'Umumiy' : null,
                    amount: p.value,
                    share: e.value == 0 ? 0.0 : p.value / e.value,
                    sub: true,
                  ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _row(
    BuildContext context, {
    required Key key,
    required Category? category,
    required int amount,
    required double share,
    String? label,
    bool sub = false,
    bool canOpen = false,
    bool open = false,
    VoidCallback? onTap,
  }) {
    final scheme = Theme.of(context).colorScheme;
    final c = category;
    final color = c == null ? scheme.outline : Color(c.color);
    final row = Padding(
      padding: EdgeInsets.fromLTRB(sub ? 64 : 16, sub ? 4 : 8, 16, sub ? 4 : 8),
      child: Row(
        children: [
          if (!sub) ...[
            IconBadge(
              icon: categoryIcon(c?.icon ?? 'other'),
              color: color,
              size: 36,
            ),
            const SizedBox(width: 12),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        label ?? c?.name ?? 'Boshqa',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontWeight: sub ? FontWeight.w500 : FontWeight.w600,
                          color: sub ? scheme.onSurfaceVariant : null,
                        ),
                      ),
                    ),
                    Text(
                      formatMoney(amount, widget.currency),
                      style: TextStyle(
                        fontWeight: sub ? FontWeight.w600 : FontWeight.w700,
                      ),
                    ),
                    if (canOpen)
                      Icon(
                        open
                            ? Icons.expand_less_rounded
                            : Icons.expand_more_rounded,
                        size: 20,
                        color: scheme.onSurfaceVariant,
                      ),
                  ],
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Expanded(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: LinearProgressIndicator(
                          value: share.clamp(0.0, 1.0),
                          minHeight: sub ? 4 : 6,
                          color: color,
                          backgroundColor: scheme.surfaceContainerHighest,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    SizedBox(
                      width: 40,
                      child: Text(
                        '${(share * 100).round()}%',
                        textAlign: TextAlign.right,
                        style: TextStyle(
                          color: scheme.onSurfaceVariant,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
    if (!canOpen) return KeyedSubtree(key: key, child: row);
    return InkWell(key: key, onTap: onTap, child: row);
  }
}

/// What each member brought in and spent this month.
class _MemberCard extends StatelessWidget {
  const _MemberCard({required this.report, required this.currency});

  final MonthReport report;
  final Currency currency;

  @override
  Widget build(BuildContext context) {
    final access = FamilyScope.of(context);
    final scheme = Theme.of(context).colorScheme;
    final who =
        {...report.expenseByMember.keys, ...report.incomeByMember.keys}.toList()
          ..sort(
            (a, b) => (report.expenseByMember[b] ?? 0).compareTo(
              report.expenseByMember[a] ?? 0,
            ),
          );
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          for (final id in who)
            ListTile(
              key: ValueKey('report-member-$id'),
              leading: CircleAvatar(
                backgroundColor: scheme.primaryContainer,
                child: Icon(
                  Icons.person_rounded,
                  color: scheme.onPrimaryContainer,
                ),
              ),
              title: Text(access.nameOf(id) ?? 'Nomaʼlum'),
              subtitle: Text(
                'Daromad: ${formatMoney(report.incomeByMember[id] ?? 0, currency)}',
              ),
              trailing: Text(
                formatMoney(report.expenseByMember[id] ?? 0, currency),
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: scheme.onSurface,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Income and spending of the last six months as pairs of bars; tapping a
/// month opens it.
class _TrendCard extends StatelessWidget {
  const _TrendCard({
    required this.months,
    required this.reports,
    required this.currency,
    required this.selected,
    required this.onPick,
  });

  final List<DateTime> months;
  final List<MonthReport> reports;
  final Currency currency;
  final DateTime selected;
  final ValueChanged<DateTime> onPick;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final incomeColor = scheme.primary;
    const expenseColor = Color(0xFFF29D38);
    var top = 0;
    for (final r in reports) {
      if (r.income > top) top = r.income;
      if (r.expense > top) top = r.expense;
    }
    const barArea = 120.0;
    double h(int v) => top == 0 ? 0 : (v / top * barArea).clamp(0, barArea);
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 16, 12, 12),
        child: Column(
          children: [
            SizedBox(
              height: barArea + 24,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  for (var i = 0; i < months.length; i++)
                    Expanded(
                      child: InkWell(
                        key: ValueKey('report-trend-${monthKey(months[i])}'),
                        borderRadius: BorderRadius.circular(8),
                        onTap: () => onPick(months[i]),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                _Bar(
                                  height: h(reports[i].income),
                                  color: incomeColor,
                                ),
                                const SizedBox(width: 3),
                                _Bar(
                                  height: h(reports[i].expense),
                                  color: expenseColor,
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Text(
                              DateFormat('MMM', 'uz').format(months[i]),
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: months[i] == selected
                                    ? FontWeight.w800
                                    : FontWeight.w400,
                                color: months[i] == selected
                                    ? scheme.onSurface
                                    : scheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _Legend(color: incomeColor, label: 'Daromad'),
                const SizedBox(width: 16),
                const _Legend(color: expenseColor, label: 'Xarajat'),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              '6 oyda: daromad '
              '${formatMoney(reports.fold(0, (a, r) => a + r.income), currency)}, '
              'xarajat '
              '${formatMoney(reports.fold(0, (a, r) => a + r.expense), currency)}',
              key: const Key('report-trend-total'),
              textAlign: TextAlign.center,
              style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 13),
            ),
            if (reports.any((r) => r.expense > r.income && r.income > 0))
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  'Xarajat daromaddan oshgan oylar bor.',
                  style: TextStyle(color: overspendRed, fontSize: 13),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _Bar extends StatelessWidget {
  const _Bar({required this.height, required this.color});
  final double height;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    width: 12,
    height: height < 2 && height > 0 ? 2 : height,
    decoration: BoxDecoration(
      color: color,
      borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
    ),
  );
}

class _Legend extends StatelessWidget {
  const _Legend({required this.color, required this.label});
  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        width: 10,
        height: 10,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(3),
        ),
      ),
      const SizedBox(width: 6),
      Text(label, style: const TextStyle(fontSize: 12)),
    ],
  );
}
