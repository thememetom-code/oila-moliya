// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import 'package:serverpod_auth_idp_flutter/serverpod_auth_idp_flutter.dart';

import '../client.dart';
import '../config.dart';
import 'add_sheet.dart';
import 'budget_tab.dart';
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_titles[_index]),
        actions: [
          if (googleServerClientId.isNotEmpty)
            IconButton(
              tooltip: 'Chiqish',
              icon: const Icon(Icons.logout_rounded),
              onPressed: () => client.auth.signOutDevice(),
            ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: IndexedStack(
          index: _index,
          children: const [
            HomeTab(),
            TransactionsTab(),
            BudgetTab(),
            ReportsTab(),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.large(
        tooltip: 'Qoʻshish',
        onPressed: () => showAddSheet(context),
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
