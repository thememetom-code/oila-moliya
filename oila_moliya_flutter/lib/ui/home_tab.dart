import 'package:flutter/foundation.dart' show kIsWeb;
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../cheque/pending_cheques.dart';
import '../data/database.dart';
import '../data/debt_math.dart';
import '../money.dart';
import '../sync/sync_service.dart';
import '../theme.dart';
import '../update/app_update.dart';
import '../update/update_banner.dart';
import 'accounts_screen.dart';
import 'catalog.dart';
import 'debts_screen.dart';
import 'entry_tile.dart';
import 'icons.dart';
import 'recurring_screen.dart';
import 'shopping_screen.dart';

/// Asosiy: total money, each account, this month and the last 5 entries.
class HomeTab extends StatefulWidget {
  const HomeTab({super.key, this.onShowAll, this.updates});

  /// Opens the Amallar tab.
  final VoidCallback? onShowAll;

  /// Checks the server for a newer install file; the app's own by default.
  final UpdateChecker? updates;

  @override
  State<HomeTab> createState() => _HomeTabState();
}

class _HomeTabState extends State<HomeTab> {
  AppDatabase? _db;
  late Stream<List<Entry>> _recent;
  late Stream<List<Entry>> _month;
  late final UpdateChecker _updates = widget.updates ?? UpdateChecker.instance;
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _updates.check();
    // Looks again when the app comes back to the front after a while.
    _lifecycle = AppLifecycleListener(onResume: _updates.check);
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final db = Catalog.of(context).db;
    if (db != _db) {
      _db = db;
      final now = DateTime.now();
      _recent = db.watchEntries(limit: 5);
      _month = db.watchEntries(
        from: DateTime(now.year, now.month),
        to: DateTime(now.year, now.month + 1),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final catalog = Catalog.of(context);
    final scheme = Theme.of(context).colorScheme;
    final main = catalog.mainCurrency;
    final today = DateFormat('d-MMMM, EEEE', 'uz').format(DateTime.now());

    // Total per currency over the accounts in use; the main currency first.
    final totals = <String, int>{};
    for (final a in catalog.activeAccounts) {
      final c = a.account.currencyId;
      totals[c] = (totals[c] ?? 0) + a.balance;
    }
    final mainTotal = main == null ? 0 : totals.remove(main.id) ?? 0;

    // Debts stay out of the total: what people owe and what is owed is
    // shown under it.
    final owedToYou = debtTotals(catalog.debts, DebtDirection.lent);
    final youOwe = debtTotals(catalog.debts, DebtDirection.borrowed);
    Widget debtLine(String label, Map<String, int> amounts, Key key) => InkWell(
      key: key,
      onTap: () => openDebtsScreen(context),
      child: Padding(
        padding: const EdgeInsets.only(top: 4),
        child: Row(
          children: [
            Expanded(
              child: Text(
                '$label: ${moneyByCurrency(catalog, amounts)}',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.92),
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            Icon(
              Icons.chevron_right_rounded,
              size: 18,
              color: Colors.white.withValues(alpha: 0.85),
            ),
          ],
        ),
      ),
    );

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 120),
      children: [
        // The Mini App is always the newest build; only the phone updates.
        if (!kIsWeb) UpdateBanner(checker: _updates),
        const DebtDueBanner(),
        const RecurringDueBanner(),
        const PendingChequesBanner(),
        const ShoppingHomeCard(),
        Text(today, style: TextStyle(color: scheme.onSurfaceVariant)),
        const SizedBox(height: 12),
        Card(
          color: brandGreen,
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Jami pul',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.85),
                  ),
                ),
                const SizedBox(height: 6),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    main == null ? '0' : formatMoney(mainTotal, main),
                    key: const Key('home-total'),
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 34,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                for (final t in totals.entries)
                  if (catalog.currency(t.key) != null)
                    Text(
                      '+ ${formatMoney(t.value, catalog.currency(t.key)!)}',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 17,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                if (owedToYou.isNotEmpty || youOwe.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Divider(
                    height: 1,
                    color: Colors.white.withValues(alpha: 0.3),
                  ),
                  const SizedBox(height: 4),
                ],
                if (owedToYou.isNotEmpty)
                  debtLine(
                    'Sizga qarzdorlar',
                    owedToYou,
                    const Key('home-owed-to-you'),
                  ),
                if (youOwe.isNotEmpty)
                  debtLine(
                    'Sizning qarzingiz',
                    youOwe,
                    const Key('home-you-owe'),
                  ),
              ],
            ),
          ),
        ),
        for (final a in catalog.activeAccounts.where((a) => a.balance < 0))
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Card(
              color: const Color(0xFFF29D38).withValues(alpha: 0.18),
              child: ListTile(
                key: ValueKey('negative-${a.account.id}'),
                leading: const Icon(
                  Icons.info_outline_rounded,
                  color: Color(0xFFF29D38),
                ),
                title: Text(
                  '“${a.account.name}” minusda koʻrinyapti',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                subtitle: Text(
                  'Hisobda oldindan bor pulni “Boshlangʻich qoldiq”ga kiriting',
                  style: TextStyle(color: scheme.onSurfaceVariant),
                ),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => AccountEditScreen(account: a.account),
                  ),
                ),
              ),
            ),
          ),
        const SizedBox(height: 16),
        StreamBuilder<List<Entry>>(
          stream: _month,
          builder: (context, snapshot) {
            var income = 0;
            var spent = 0;
            // Other currencies count at this month's rate (once one is
            // typed), the same way as on the Hisobot tab.
            for (final e in snapshot.data ?? const <Entry>[]) {
              final v = catalog.rates.toMain(
                e.amount,
                e.currencyId,
                monthKey(e.date),
              );
              if (v == null) continue;
              if (e.type == EntryType.income.name) income += v;
              if (e.type == EntryType.expense.name) spent += v;
            }
            return Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Shu oy',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: _Figure(
                            icon: Icons.south_west_rounded,
                            label: 'Daromad',
                            value: main == null
                                ? '0'
                                : formatMoney(income, main),
                            color: scheme.primary,
                          ),
                        ),
                        Expanded(
                          child: _Figure(
                            icon: Icons.north_east_rounded,
                            label: 'Xarajat',
                            value: main == null
                                ? '0'
                                : formatMoney(spent, main),
                            color: scheme.onSurface,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        ),
        const SizedBox(height: 16),
        _SectionHeader(
          title: 'Hisoblar',
          action: 'Boshqarish',
          onAction: () => Navigator.of(context).push(
            MaterialPageRoute<void>(builder: (_) => const AccountsScreen()),
          ),
        ),
        Card(
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              for (final a in catalog.activeAccounts)
                ListTile(
                  leading: IconBadge(
                    icon: accountIcon(a.account.type),
                    color: scheme.primary,
                  ),
                  title: Text(
                    a.account.name,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  trailing: Text(
                    formatMoney(
                      a.balance,
                      catalog.currency(a.account.currencyId)!,
                    ),
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
                      color: a.balance < 0 ? scheme.error : scheme.onSurface,
                    ),
                  ),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => AccountEditScreen(account: a.account),
                    ),
                  ),
                ),
              if (catalog.activeAccounts.isEmpty)
                ListTile(
                  key: const Key('home-no-accounts'),
                  leading: Icon(
                    Icons.account_balance_wallet_outlined,
                    color: scheme.primary,
                  ),
                  title: const Text('Hali hisob yoʻq'),
                  subtitle: Text(
                    FamilyScope.of(context).canManageSetup
                        ? 'Naqd pul yoki karta hisobini qoʻshing, '
                              'keyin amallarni kiritasiz.'
                        : 'Sizga hali hisob ochilmagan. Oila egasidan '
                              'hisob ochib berishini soʻrang.',
                  ),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const AccountsScreen(),
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        _SectionHeader(
          title: 'Soʻnggi amallar',
          action: 'Hammasi',
          onAction: widget.onShowAll,
        ),
        StreamBuilder<List<Entry>>(
          stream: _recent,
          builder: (context, snapshot) {
            final list = snapshot.data ?? const <Entry>[];
            return Card(
              clipBehavior: Clip.antiAlias,
              child: list.isEmpty
                  ? ListTile(
                      leading: Icon(
                        Icons.add_circle_outline_rounded,
                        color: scheme.primary,
                      ),
                      title: const Text('Hali amallar yoʻq'),
                      subtitle: const Text(
                        'Birinchi xarajatni + tugmasi bilan qoʻshing',
                      ),
                    )
                  : Column(
                      children: [
                        for (final e in list)
                          EntryTile(entry: e, showDate: true),
                      ],
                    ),
            );
          },
        ),
      ],
    );
  }
}

class _Figure extends StatelessWidget {
  const _Figure({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Row(
      children: [
        Icon(icon, size: 18, color: color),
        const SizedBox(width: 6),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: TextStyle(color: scheme.onSurfaceVariant)),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  value,
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 16,
                    color: color,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title, this.action, this.onAction});

  final String title;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 0, 0, 4),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          if (action != null)
            TextButton(onPressed: onAction, child: Text(action!)),
        ],
      ),
    );
  }
}
