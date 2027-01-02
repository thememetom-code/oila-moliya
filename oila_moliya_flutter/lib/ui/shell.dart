// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import 'package:serverpod_auth_idp_flutter/serverpod_auth_idp_flutter.dart';

import '../client.dart';
import '../config.dart';
import '../notify/debt_reminders.dart';
import '../notify/recurring_reminders.dart';
import '../sync/sync_service.dart';
import 'about_screen.dart';
import 'accounts_screen.dart';
import 'budget_tab.dart';
import 'catalog.dart';
import 'categories_screen.dart';
import 'currencies_screen.dart';
import 'debts_screen.dart';
import 'entry_sheet.dart';
import 'home_tab.dart';
import 'icons.dart';
import 'members_screen.dart';
import 'recurring_screen.dart';
import 'shopping_screen.dart';
import 'reports_tab.dart';
import 'telegram_screen.dart';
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
    final sync = FamilyScope.syncOf(context);
    final family = sync?.state;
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
                          family?.name ?? 'Oila moliyasi',
                          style: Theme.of(context).textTheme.titleLarge
                              ?.copyWith(fontWeight: FontWeight.w800),
                        ),
                        Text(
                          sync == null || family == null
                              ? 'Maʼlumotlar shu telefonda saqlanadi'
                              : syncStatusText(sync),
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
                    if (family != null)
                      item(
                        Icons.groups_rounded,
                        const Color(0xFF8E5BD6),
                        'Oila aʼzolari',
                        '${family.members.length} kishi · ruxsatlar va taklif kodi',
                        const MembersScreen(),
                      ),
                    item(
                      Icons.account_balance_wallet_rounded,
                      const Color(0xFF12A150),
                      'Hisoblar',
                      '${catalog.activeAccounts.length} ta hisob · naqd, karta, jamgʻarma',
                      const AccountsScreen(),
                    ),
                    item(
                      Icons.handshake_rounded,
                      const Color(0xFFE0663A),
                      'Qarzlar',
                      catalog.debts.where((d) => !d.closed).isEmpty
                          ? 'Bergan va olgan qarzlar'
                          : '${catalog.debts.where((d) => !d.closed).length} ta ochiq qarz · berilgan va olingan',
                      const DebtsScreen(),
                    ),
                    item(
                      Icons.shopping_basket_rounded,
                      shoppingColor,
                      'Bozorlik roʻyxati',
                      shoppingMenuLine(catalog),
                      const ShoppingScreen(),
                    ),
                    item(
                      Icons.event_repeat_rounded,
                      const Color(0xFF2E9E9A),
                      'Takroriy toʻlovlar',
                      recurringMenuLine(catalog),
                      const RecurringScreen(),
                    ),
                    if (family != null)
                      item(
                        Icons.send_rounded,
                        telegramBlue,
                        'Telegram',
                        telegramMenuLine(),
                        const TelegramScreen(),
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
                          _signOut();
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

  /// Sends what is waiting and empties the phone, so the next person who
  /// signs in on it sees only their own family.
  Future<void> _signOut() async {
    final sync = FamilyScope.syncOf(context);
    final messenger = ScaffoldMessenger.of(context);
    if (sync != null && !await sync.prepareSignOut()) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text(
            'Baʼzi amallar hali serverga yuborilmadi. Internetga ulanib, '
            'keyin chiqing.',
          ),
        ),
      );
      return;
    }
    await client.auth.signOutDevice();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final sync = FamilyScope.syncOf(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(_titles[_index]),
        actions: [
          if (sync?.state != null)
            IconButton(
              key: const Key('sync'),
              tooltip: syncStatusText(sync!),
              icon: Icon(switch (sync.status) {
                SyncStatus.syncing => Icons.sync_rounded,
                SyncStatus.offline => Icons.cloud_off_rounded,
                SyncStatus.idle => Icons.cloud_done_outlined,
              }),
              onPressed: () {
                sync.sync();
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(syncStatusText(sync))),
                );
              },
            ),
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
        child: DebtReminderScope(
          child: RecurringReminderScope(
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
        ),
      ),
      floatingActionButton: FloatingActionButton(
        tooltip: 'Qoʻshish',
        key: const Key('add-entry'),
        elevation: 2,
        // Round so it sits in the bottom bar's notch. Only this button is
        // round: the labelled buttons on other screens keep their pill shape.
        shape: const CircleBorder(),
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

/// One line on where the phone's data stands with the server.
String syncStatusText(SyncService sync) {
  final last = sync.lastSync;
  final at = last == null
      ? ''
      : ' · ${last.hour.toString().padLeft(2, '0')}:'
            '${last.minute.toString().padLeft(2, '0')}';
  return switch (sync.status) {
    SyncStatus.syncing => 'Sinxronlanmoqda…',
    SyncStatus.offline => 'Internet yoʻq: amallar telefonda kutib turadi$at',
    SyncStatus.idle => last == null ? 'Sinxronlanmoqda…' : 'Sinxronlandi$at',
  };
}
