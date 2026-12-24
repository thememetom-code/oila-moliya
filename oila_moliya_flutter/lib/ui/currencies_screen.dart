// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../data/database.dart';
import '../data/rates.dart';
import '../data/seed.dart';
import '../sync/sync_service.dart';
import 'catalog.dart';
import 'rate_dialog.dart';

/// Valyutalar: the family's currencies and the main one.
class CurrenciesScreen extends StatelessWidget {
  const CurrenciesScreen({super.key});

  Future<void> _add(BuildContext context) async {
    final catalog = Catalog.of(context);
    final have = {for (final c in catalog.currencies) c.code};
    final choice = await showModalBottomSheet<Object>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            for (final c in commonCurrencies)
              if (!have.contains(c.code))
                ListTile(
                  leading: CircleAvatar(child: Text(c.symbol)),
                  title: Text(c.name),
                  subtitle: Text(c.code),
                  onTap: () => Navigator.pop(context, c),
                ),
            ListTile(
              leading: const CircleAvatar(child: Icon(Icons.add_rounded)),
              title: const Text('Boshqa valyuta'),
              onTap: () => Navigator.pop(context, 'other'),
            ),
          ],
        ),
      ),
    );
    if (choice == null || !context.mounted) return;
    if (choice is ({String code, String name, String symbol, int decimals})) {
      await catalog.db.saveCurrency(
        code: choice.code,
        name: choice.name,
        symbol: choice.symbol,
        decimals: choice.decimals,
      );
    } else {
      await showCurrencyDialog(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final catalog = Catalog.of(context);
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Valyutalar')),
      floatingActionButton: !FamilyScope.of(context).canManageSetup
          ? null
          : FloatingActionButton.extended(
              icon: const Icon(Icons.add_rounded),
              label: const Text('Valyuta qoʻshish'),
              onPressed: () => _add(context),
            ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 120),
        children: [
          Card(
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                for (final c in catalog.currencies)
                  ListTile(
                    leading: CircleAvatar(
                      backgroundColor: scheme.primaryContainer,
                      child: Text(
                        c.symbol,
                        style: TextStyle(
                          color: scheme.onPrimaryContainer,
                          fontSize: c.symbol.length > 2 ? 11 : 16,
                        ),
                      ),
                    ),
                    title: Text(c.name),
                    subtitle: Text(
                      c.id == catalog.mainCurrency?.id
                          ? '${c.code} · asosiy valyuta'
                          : '${c.code} · ${_rateLine(catalog, c)}',
                      key: ValueKey('currency-rate-${c.code}'),
                    ),
                    trailing: c.id == catalog.mainCurrency?.id
                        ? Icon(Icons.star_rounded, color: scheme.primary)
                        : null,
                    onTap: FamilyScope.of(context).canManageSetup
                        ? () => _actions(context, c)
                        : null,
                  ),
              ],
            ),
          ),
          const Padding(
            key: Key('rate-hint'),
            padding: EdgeInsets.all(12),
            child: Text(
              'Hisobot va byudjet asosiy valyutada koʻrsatiladi. Boshqa '
              'valyutalar har oy uchun kiritilgan kurs boʻyicha hisoblanadi; '
              'kurs kiritilmagan oy oxirgi kiritilgan kursni oladi.',
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _actions(BuildContext context, Currency c) async {
    final catalog = Catalog.of(context);
    final isMain = c.id == catalog.mainCurrency?.id;
    final action = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (!isMain)
              ListTile(
                key: const Key('currency-action-rate'),
                leading: const Icon(Icons.currency_exchange_rounded),
                title: const Text('Oylik kursni kiritish'),
                onTap: () => Navigator.pop(context, 'rate'),
              ),
            if (!isMain)
              ListTile(
                leading: const Icon(Icons.star_outline_rounded),
                title: const Text('Asosiy valyuta qilish'),
                onTap: () => Navigator.pop(context, 'main'),
              ),
            ListTile(
              leading: const Icon(Icons.edit_outlined),
              title: const Text('Oʻzgartirish'),
              onTap: () => Navigator.pop(context, 'edit'),
            ),
            if (!isMain)
              ListTile(
                leading: const Icon(Icons.delete_outline_rounded),
                title: const Text('Oʻchirish'),
                onTap: () => Navigator.pop(context, 'delete'),
              ),
          ],
        ),
      ),
    );
    if (!context.mounted) return;
    switch (action) {
      case 'rate':
        await showRateDialog(context, c);
      case 'main':
        final sync = FamilyScope.syncOf(context);
        final family = sync?.state;
        if (sync != null && family != null) {
          // The main currency is the family's, kept on the server.
          final messenger = ScaffoldMessenger.of(context);
          try {
            await sync.change((f) => f.updateFamily(family.name, c.id));
          } on Object {
            messenger.showSnackBar(
              const SnackBar(
                content: Text(
                  'Asosiy valyutani oʻzgartirish uchun internet kerak',
                ),
              ),
            );
          }
        } else {
          await catalog.db.setSetting(settingMainCurrency, c.id);
        }
      case 'edit':
        await showCurrencyDialog(context, currency: c);
      case 'delete':
        if (await catalog.db.currencyInUse(c.id)) {
          if (!context.mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'Bu valyutada hisob yoki amal bor, uni oʻchirib boʻlmaydi',
              ),
            ),
          );
        } else {
          await catalog.db.deleteCurrency(c.id);
        }
    }
  }
}

/// "Dekabr kursi: 12 800 soʻm" for this month.
String _rateLine(Catalog catalog, Currency c) {
  final main = catalog.mainCurrency;
  final now = DateTime.now();
  final use = catalog.rates.rateFor(c.id, monthKey(now));
  if (main == null || use == null) return 'kurs kiritilmagan';
  final month = monthTitle(DateTime(now.year, now.month)).split(' ').first;
  final own = use.month == monthKey(now);
  return '${own ? '$month kursi' : 'oxirgi kurs'}: '
      '${showRate(use.rate)}\u00A0${main.symbol}';
}

/// Adds a currency the list does not offer, or changes [currency].
Future<void> showCurrencyDialog(BuildContext context, {Currency? currency}) {
  final db = Catalog.of(context).db;
  final code = TextEditingController(text: currency?.code ?? '');
  final name = TextEditingController(text: currency?.name ?? '');
  final symbol = TextEditingController(text: currency?.symbol ?? '');
  var decimals = currency?.decimals ?? 2;
  return showDialog<void>(
    context: context,
    builder: (context) => StatefulBuilder(
      builder: (context, setState) => AlertDialog(
        title: Text(currency == null ? 'Yangi valyuta' : 'Valyuta'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: name,
                decoration: const InputDecoration(labelText: 'Nomi'),
              ),
              TextField(
                controller: code,
                textCapitalization: TextCapitalization.characters,
                maxLength: 5,
                decoration: const InputDecoration(
                  labelText: 'Kodi',
                  hintText: 'Masalan: GBP',
                ),
              ),
              TextField(
                controller: symbol,
                maxLength: 6,
                decoration: const InputDecoration(labelText: 'Belgisi'),
              ),
              DropdownButtonFormField<int>(
                isExpanded: true,
                initialValue: decimals,
                decoration: const InputDecoration(
                  labelText: 'Kasr xonalari',
                ),
                items: const [
                  DropdownMenuItem(value: 0, child: Text('0 (soʻm kabi)')),
                  DropdownMenuItem(value: 2, child: Text('2 (dollar kabi)')),
                ],
                onChanged: currency == null
                    ? (v) => setState(() => decimals = v ?? 2)
                    : null,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Bekor qilish'),
          ),
          FilledButton(
            onPressed: () async {
              if (name.text.trim().isEmpty || symbol.text.trim().isEmpty) {
                return;
              }
              await db.saveCurrency(
                id: currency?.id,
                code: code.text.trim().toUpperCase(),
                name: name.text.trim(),
                symbol: symbol.text.trim(),
                decimals: decimals,
              );
              if (context.mounted) Navigator.pop(context);
            },
            child: const Text('Saqlash'),
          ),
        ],
      ),
    ),
  );
}
