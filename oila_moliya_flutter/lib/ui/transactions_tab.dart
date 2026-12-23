// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../data/database.dart';
import '../money.dart';
import 'catalog.dart';
import 'empty_state.dart';
import 'entry_tile.dart';

/// Amallar: one month's entries, newest first, grouped by day.
class TransactionsTab extends StatefulWidget {
  const TransactionsTab({super.key});

  @override
  State<TransactionsTab> createState() => _TransactionsTabState();
}

class _TransactionsTabState extends State<TransactionsTab> {
  late DateTime _month;
  Stream<List<Entry>>? _stream;
  AppDatabase? _db;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _month = DateTime(now.year, now.month);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final db = Catalog.of(context).db;
    if (db != _db) {
      _db = db;
      _listen();
    }
  }

  void _listen() {
    _stream = _db!.watchEntries(
      from: _month,
      to: DateTime(_month.year, _month.month + 1),
    );
  }

  void _shift(int months) => setState(() {
    _month = DateTime(_month.year, _month.month + months);
    _listen();
  });

  @override
  Widget build(BuildContext context) {
    final catalog = Catalog.of(context);
    final scheme = Theme.of(context).colorScheme;
    final now = DateTime.now();
    final isThisMonth = _month.year == now.year && _month.month == now.month;
    final monthLabel = toBeginningOfSentenceCase(
      DateFormat(
        _month.year == now.year ? 'LLLL' : 'LLLL y',
        'uz',
      ).format(_month),
    );

    return StreamBuilder<List<Entry>>(
      stream: _stream,
      builder: (context, snapshot) {
        final list = snapshot.data ?? const <Entry>[];
        // Income and spending per currency (transfers are not counted).
        final income = <String, int>{};
        final spent = <String, int>{};
        for (final e in list) {
          if (e.type == EntryType.income.name) {
            income[e.currencyId] = (income[e.currencyId] ?? 0) + e.amount;
          } else if (e.type == EntryType.expense.name) {
            spent[e.currencyId] = (spent[e.currencyId] ?? 0) + e.amount;
          }
        }
        String totals(Map<String, int> m) {
          if (m.isEmpty) {
            final main = catalog.mainCurrency;
            return main == null ? '0' : formatMoney(0, main);
          }
          return m.entries
              .map((x) {
                final c = catalog.currency(x.key);
                return c == null ? '' : formatMoney(x.value, c);
              })
              .join('\n');
        }

        final children = <Widget>[
          Row(
            children: [
              IconButton(
                tooltip: 'Oldingi oy',
                icon: const Icon(Icons.chevron_left_rounded),
                onPressed: () => _shift(-1),
              ),
              Expanded(
                child: Text(
                  monthLabel,
                  key: const Key('month-label'),
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Keyingi oy',
                icon: const Icon(Icons.chevron_right_rounded),
                onPressed: isThisMonth ? null : () => _shift(1),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: _Total(
                        label: 'Daromad',
                        value: totals(income),
                        color: scheme.primary,
                      ),
                    ),
                    Expanded(
                      child: _Total(
                        label: 'Xarajat',
                        value: totals(spent),
                        color: scheme.onSurface,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ];

        if (snapshot.hasData && list.isEmpty) {
          children.add(
            const SizedBox(
              height: 360,
              child: EmptyState(
                icon: Icons.receipt_long_rounded,
                title: 'Bu oyda amallar yoʻq',
                message:
                    'Xarajat yoki daromad qoʻshish uchun pastdagi + tugmasini bosing.',
              ),
            ),
          );
        }

        DateTime? day;
        var dayTiles = <Widget>[];
        void flush() {
          if (day == null || dayTiles.isEmpty) return;
          children.add(_DayCard(day: day, children: dayTiles));
          dayTiles = <Widget>[];
        }

        for (final e in list) {
          if (e.date != day) {
            flush();
            day = e.date;
          }
          dayTiles.add(EntryTile(entry: e));
        }
        flush();

        return ListView(
          padding: const EdgeInsets.only(bottom: 120),
          children: children,
        );
      },
    );
  }
}

class _Total extends StatelessWidget {
  const _Total({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w800,
            color: color,
          ),
        ),
      ],
    );
  }
}

class _DayCard extends StatelessWidget {
  const _DayCard({required this.day, required this.children});

  final DateTime day;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final today = dayOf(DateTime.now());
    final label = day == today
        ? 'Bugun'
        : day == today.subtract(const Duration(days: 1))
        ? 'Kecha'
        : DateFormat('d-MMMM, EEEE', 'uz').format(day);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 8, 4, 6),
            child: Text(
              label,
              style: TextStyle(
                fontWeight: FontWeight.w600,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          Card(
            clipBehavior: Clip.antiAlias,
            child: Column(children: children),
          ),
        ],
      ),
    );
  }
}
