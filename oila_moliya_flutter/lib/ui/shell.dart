// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import 'package:serverpod_auth_idp_flutter/serverpod_auth_idp_flutter.dart';

import '../client.dart';
import '../config.dart';
import 'about_screen.dart';
import 'accounts_screen.dart';
import 'budget_tab.dart';
import 'categories_screen.dart';
import 'currencies_screen.dart';
import 'entry_sheet.dart';
import 'home_tab.dart';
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

  void _open(String item) {
    final Widget? screen = switch (item) {
      'accounts' => const AccountsScreen(),
      'currencies' => const CurrenciesScreen(),
      'categories' => const CategoriesScreen(),
      'about' => const AboutScreen(),
      _ => null,
    };
    if (screen != null) {
      Navigator.of(
        context,
      ).push(MaterialPageRoute<void>(builder: (_) => screen));
    } else if (item == 'signout') {
      client.auth.signOutDevice();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_titles[_index]),
        actions: [
          PopupMenuButton<String>(
            key: const Key('menu'),
            tooltip: 'Menyu',
            icon: const Icon(Icons.more_vert_rounded),
            onSelected: _open,
            itemBuilder: (context) => [
              const PopupMenuItem(value: 'accounts', child: Text('Hisoblar')),
              const PopupMenuItem(
                value: 'currencies',
                child: Text('Valyutalar'),
              ),
              const PopupMenuItem(
                value: 'categories',
                child: Text('Toifalar'),
              ),
              const PopupMenuItem(value: 'about', child: Text('Ilova haqida')),
              if (googleServerClientId.isNotEmpty)
                const PopupMenuItem(value: 'signout', child: Text('Chiqish')),
            ],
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
      floatingActionButton: FloatingActionButton.large(
        tooltip: 'Qoʻshish',
        key: const Key('add-entry'),
        onPressed: () => showEntrySheet(context),
        child: const Icon(Icons.add_rounded, size: 40),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home_rounded),
            label: 'Asosiy',
          ),
          NavigationDestination(
            icon: Icon(Icons.receipt_long_outlined),
            selectedIcon: Icon(Icons.receipt_long_rounded),
            label: 'Amallar',
          ),
          NavigationDestination(
            icon: Icon(Icons.pie_chart_outline_rounded),
            selectedIcon: Icon(Icons.pie_chart_rounded),
            label: 'Byudjet',
          ),
          NavigationDestination(
            icon: Icon(Icons.bar_chart_outlined),
            selectedIcon: Icon(Icons.bar_chart_rounded),
            label: 'Hisobot',
          ),
        ],
      ),
    );
  }
}
