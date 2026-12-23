// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import 'package:serverpod_auth_idp_flutter/serverpod_auth_idp_flutter.dart';

import '../client.dart';
import '../config.dart';
import 'about_screen.dart';
import 'accounts_screen.dart';
import 'budget_tab.dart';
import 'catalog.dart';
import 'categories_screen.dart';
import 'currencies_screen.dart';
import 'entry_sheet.dart';
import 'home_tab.dart';
import 'icons.dart';
import 'reports_tab.dart';
import 'transactions_tab.dart';

/// Four tabs along the bottom and one round Add button on every tab.
class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _index = 0;

  static const _titles = ['Asosiy', 'Amallar', 'Byudjet', 'Hisobot'];

  void _open(Widget screen) => Navigator.of(
    context,
  ).push(MaterialPageRoute<void>(builder: (_) => screen));

  Future<void> _showMenu() async {
    final catalog = Catalog.of(context);
    final scheme = Theme.of(context).colorScheme;
    final main = catalog.mainCurrency;
    final picked = await showModalBottomSheet<Widget>(
      context: context,
      showDragHandle: true,
      useSafeArea: true,
      builder: (context) {
        Widget item(
          IconData icon,
          Color color,
          String title,
          String subtitle,
          Widget screen,
        ) => ListTile(
          leading: IconBadge(icon: icon, color: color),
          title: Text(
            title,
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
          subtitle: Text(subtitle),
          trailing: const Icon(Icons.chevron_right_rounded),
          onTap: () => Navigator.pop(context, screen),
        );
        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    radius: 26,
                    backgroundColor: scheme.primary,
                    child: Icon(
                      Icons.account_balance_wallet_rounded,
                      color: scheme.onPrimary,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Oila moliyasi',
                          style: Theme.of(context).textTheme.titleLarge
                              ?.copyWith(fontWeight: FontWeight.w800),
                        ),
                        Text(
                          'Maʼlumotlar shu telefonda saqlanadi',
                          style: TextStyle(color: scheme.onSurfaceVariant),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Card(
                clipBehavior: Clip.antiAlias,
                child: Column(
                  children: [
                    item(
                      Icons.account_balance_wallet_rounded,
                      const Color(0xFF12A150),
                      'Hisoblar',
                      '${catalog.activeAccounts.length} ta hisob · naqd, karta, jamgʻarma',
                      const AccountsScreen(),
                    ),
                    item(
                      Icons.currency_exchange_rounded,
                      const Color(0xFF2E7DD7),
                      'Valyutalar',
                      '${catalog.currencies.length} ta valyuta'
                          '${main == null ? '' : ' · asosiy: ${main.symbol}'}',
                      const CurrenciesScreen(),
                    ),
                    item(
                      Icons.category_rounded,
                      const Color(0xFFF29D38),
                      'Toifalar',
                      '${catalog.categories.where((c) => !c.hidden).length} ta toifa · xarajat va daromad',
                      const CategoriesScreen(),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Card(
                clipBehavior: Clip.antiAlias,
                child: Column(
                  children: [
                    item(
                      Icons.info_outline_rounded,
                      const Color(0xFF6B7A89),
                      'Ilova haqida',
                      'Server holati va maʼlumotlar qayerda',
                      const AboutScreen(),
                    ),
                    if (googleServerClientId.isNotEmpty)
                      ListTile(
                        leading: IconBadge(
                          icon: Icons.logout_rounded,
                          color: scheme.error,
                        ),
                        title: Text(
                          'Chiqish',
                          style: TextStyle(
                            color: scheme.error,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        onTap: () {
                          Navigator.pop(context);
                          client.auth.signOutDevice();
                        },
                      ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
    if (picked != null && mounted) _open(picked);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: Text(_titles[_index]),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: IconButton.filledTonal(
              key: const Key('menu'),
              tooltip: 'Menyu',
              icon: const Icon(Icons.menu_rounded),
              onPressed: _showMenu,
            ),
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: IndexedStack(
          index: _index,
          children: [
            HomeTab(onShowAll: () => setState(() => _index = 1)),
            const TransactionsTab(),
            const BudgetTab(),
            const ReportsTab(),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        tooltip: 'Qoʻshish',
        key: const Key('add-entry'),
        elevation: 2,
        onPressed: () => showEntrySheet(context),
        child: const Icon(Icons.add_rounded, size: 32),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      // Two tabs on each side of the round + button, which sits in a notch,
      // so it never covers a tab.
      bottomNavigationBar: BottomAppBar(
        shape: const CircularNotchedRectangle(),
        notchMargin: 8,
        height: 72,
        padding: EdgeInsets.zero,
        color: scheme.surfaceContainer,
        child: Row(
          children: [
            for (var i = 0; i < _tabs.length; i++) ...[
              if (i == 2) const SizedBox(width: 80),
              Expanded(
                child: _TabButton(
                  tab: _tabs[i],
                  selected: _index == i,
                  onTap: () => setState(() => _index = i),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

typedef _Tab = ({IconData icon, IconData selectedIcon, String label});

const _tabs = <_Tab>[
  (
    icon: Icons.home_outlined,
    selectedIcon: Icons.home_rounded,
    label: 'Asosiy',
  ),
  (
    icon: Icons.receipt_long_outlined,
    selectedIcon: Icons.receipt_long_rounded,
    label: 'Amallar',
  ),
  (
    icon: Icons.pie_chart_outline_rounded,
    selectedIcon: Icons.pie_chart_rounded,
    label: 'Byudjet',
  ),
  (
    icon: Icons.bar_chart_outlined,
    selectedIcon: Icons.bar_chart_rounded,
    label: 'Hisobot',
  ),
];

class _TabButton extends StatelessWidget {
  const _TabButton({
    required this.tab,
    required this.selected,
    required this.onTap,
  });

  final _Tab tab;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final color = selected
        ? scheme.onSecondaryContainer
        : scheme.onSurfaceVariant;
    return Semantics(
      selected: selected,
      button: true,
      child: InkResponse(
        onTap: onTap,
        radius: 36,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              decoration: BoxDecoration(
                color: selected
                    ? scheme.secondaryContainer
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Icon(selected ? tab.selectedIcon : tab.icon, color: color),
            ),
            const SizedBox(height: 4),
            Text(
              tab.label,
              maxLines: 1,
              style: TextStyle(
                fontSize: 12,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                color: selected ? scheme.onSurface : scheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
