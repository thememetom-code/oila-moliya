// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../data/budget_math.dart';
import '../data/database.dart';
import '../data/shopping_catalog.dart';
import '../money.dart';
import 'catalog.dart';
import 'rate_dialog.dart' show monthTitle;
import 'shopping_screen.dart';
import 'shopping_trip_sheet.dart';

/// The food report for [month] from the family's trips.
FoodReport foodReportFor(Catalog catalog, DateTime month) => foodReport(
  [
    for (final t in catalog.shoppingTrips)
      TripPrices(t.finishedAt, t.store, decodeShopLines(t.itemsJson)),
  ],
  month.year,
  month.month,
);

String _som(int v) => '${formatMinor(v, 0)} soʻm';

/// On the Hisobot tab: what the month's shopping trips came to, and its
/// biggest groups. A tap opens the whole report.
class FoodReportCard extends StatelessWidget {
  const FoodReportCard({super.key, required this.month});

  final DateTime month;

  @override
  Widget build(BuildContext context) {
    final report = foodReportFor(Catalog.of(context), month);
    if (report.isEmpty) return const SizedBox.shrink();
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Card(
        key: const Key('food-report-card'),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => FoodReportScreen(month: month),
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Text('🛒', style: TextStyle(fontSize: 20)),
                    const SizedBox(width: 8),
                    const Expanded(
                      child: Text(
                        'Oziq-ovqat hisoboti',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                    Icon(
                      Icons.chevron_right_rounded,
                      color: scheme.onSurfaceVariant,
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  '${_som(report.priced)} · ${report.trips} ta xarid',
                  style:
                      Theme.of(
                        context,
                      ).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                ),
                const SizedBox(height: 10),
                _GroupBars(report: report, limit: 3),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _GroupBars extends StatelessWidget {
  const _GroupBars({required this.report, this.limit = 20});

  final FoodReport report;
  final int limit;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final biggest = report.byGroup.isEmpty ? 1 : report.byGroup.first.$2;
    return Column(
      children: [
        for (final (g, v) in report.byGroup.take(limit))
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(
              children: [
                SizedBox(width: 28, child: Text(g.emoji)),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(child: Text(g.name)),
                          Text(
                            _som(v),
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: LinearProgressIndicator(
                          value: v / biggest,
                          minHeight: 6,
                          color: Color(g.color),
                          backgroundColor: scheme.surfaceContainerHighest,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

/// The whole month's food report: groups, the ten products that cost most,
/// price changes against the month before, unplanned buys, and how much of
/// the month's food spending the priced trips cover.
class FoodReportScreen extends StatefulWidget {
  const FoodReportScreen({super.key, required this.month});

  final DateTime month;

  @override
  State<FoodReportScreen> createState() => _FoodReportScreenState();
}

class _FoodReportScreenState extends State<FoodReportScreen> {
  /// The month's spending in the categories the groups are saved in.
  int? _spent;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    final catalog = Catalog.of(context);
    final from = DateTime(widget.month.year, widget.month.month);
    final to = DateTime(widget.month.year, widget.month.month + 1);
    final spent = rollUpSubcategories(
      await catalog.db.spentOnPhone(from, to),
      catalog.categories,
    );
    final parents = subcategoryParents(catalog.categories);
    final cats = {
      for (final g in shopGroups)
        if (groupCategoryId(catalog, g.key) case final c?) parents[c] ?? c,
    };
    final som = catalog.currencies
        .where((c) => c.code == 'UZS')
        .firstOrNull
        ?.id;
    var total = 0;
    for (final c in cats) {
      total += spent[c]?[som] ?? 0;
    }
    if (mounted) setState(() => _spent = total);
  }

  @override
  Widget build(BuildContext context) {
    final catalog = Catalog.of(context);
    final report = foodReportFor(catalog, widget.month);
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final spent = _spent;
    Widget heading(String t) => Padding(
      padding: const EdgeInsets.fromLTRB(4, 20, 4, 8),
      child: Text(t, style: const TextStyle(fontWeight: FontWeight.w700)),
    );
    return Scaffold(
      appBar: AppBar(
        title: Text('Oziq-ovqat · ${monthTitle(widget.month)}'),
      ),
      body: report.isEmpty
          ? const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'Bu oy narxli xarid yoʻq. Xarid tugaganda narxlarni yozsangiz '
                  'yoki chekni skanerlasangiz, hisobot shu yerda chiqadi.',
                  textAlign: TextAlign.center,
                ),
              ),
            )
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _som(report.priced),
                          key: const Key('food-report-total'),
                          style: text.headlineSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          '${report.trips} ta xarid, narxi maʼlum narsalar',
                          style: TextStyle(color: scheme.onSurfaceVariant),
                        ),
                        if (spent != null && spent > 0) ...[
                          const SizedBox(height: 8),
                          Text(
                            'Oyning oziq-ovqat xarajatining '
                            '${(report.priced * 100 / spent).clamp(0, 100).round()}% i',
                            key: const Key('food-report-coverage'),
                          ),
                        ],
                        if (report.unplanned > 0) ...[
                          const SizedBox(height: 4),
                          Text(
                            'Roʻyxatda yoʻq edi: ${_som(report.unplanned)}',
                            style: TextStyle(color: scheme.tertiary),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                heading('Guruhlar boʻyicha'),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: _GroupBars(report: report),
                  ),
                ),
                heading('Eng koʻp pul ketganlar'),
                Card(
                  child: Column(
                    children: [
                      for (final (i, (l, v)) in report.top.indexed)
                        ListTile(
                          dense: true,
                          leading: ShopEmoji(
                            emoji: l.emoji,
                            color: groupByKey(l.groupKey).color,
                            size: 32,
                          ),
                          title: Text('${i + 1}. ${l.name}'),
                          trailing: Text(
                            _som(v),
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                        ),
                    ],
                  ),
                ),
                if (report.changes.isNotEmpty) ...[
                  heading('Narxlar oʻtgan oyga nisbatan'),
                  Card(
                    child: Column(
                      children: [
                        for (final (l, pct) in report.changes)
                          ListTile(
                            dense: true,
                            leading: Text(
                              l.emoji,
                              style: const TextStyle(fontSize: 20),
                            ),
                            title: Text(l.name),
                            trailing: Text(
                              '${pct > 0 ? '+' : ''}$pct%',
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                color: pct > 0
                                    ? scheme.error
                                    : const Color(0xFF12A150),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
    );
  }
}
