// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../data/database.dart';
import '../money.dart';
import '../sync/sync_service.dart';
import 'catalog.dart';
import 'empty_state.dart';
import 'icons.dart';

/// Hisoblar: every account with its balance; add, rename, archive.
class AccountsScreen extends StatelessWidget {
  const AccountsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final catalog = Catalog.of(context);
    final scheme = Theme.of(context).colorScheme;
    final access = FamilyScope.of(context);
    final canManage = access.canManageSetup;
    final active = catalog.accounts.where((a) => !a.account.archived).toList();
    final archived = catalog.accounts.where((a) => a.account.archived).toList();

    Widget tile(AccountBalance a) => ListTile(
      leading: IconBadge(
        icon: accountIcon(a.account.type),
        color: a.account.archived ? scheme.outline : scheme.primary,
      ),
      title: Text(a.account.name),
      subtitle: Text(
        [
          accountTypeName(AccountType.values.byName(a.account.type)),
          if (access.inFamily)
            (a.account.ownerUserId ?? '').isEmpty
                ? 'umumiy'
                : (access.nameOf(a.account.ownerUserId!) ?? 'shaxsiy'),
        ].join(' · '),
      ),
      trailing: Text(
        formatMoney(a.balance, catalog.currency(a.account.currencyId)!),
        style: const TextStyle(fontWeight: FontWeight.w700),
      ),
      onTap: canManage
          ? () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => AccountEditScreen(account: a.account),
              ),
            )
          : null,
    );

    return Scaffold(
      appBar: AppBar(title: const Text('Hisoblar')),
      floatingActionButton: canManage
          ? FloatingActionButton.extended(
              icon: const Icon(Icons.add_rounded),
              label: const Text('Hisob qoʻshish'),
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const AccountEditScreen(),
                ),
              ),
            )
          : null,
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 120),
        children: [
          if (active.isEmpty)
            SizedBox(
              height: 360,
              child: EmptyState(
                icon: Icons.account_balance_wallet_outlined,
                title: 'Hali hisob yoʻq',
                message: canManage
                    ? 'Naqd pul, karta yoki jamgʻarma hisobini pastdagi '
                          'tugma bilan qoʻshing.'
                    : 'Sizga hali hisob ochilmagan. Oila egasidan hisob '
                          'ochib berishini soʻrang.',
              ),
            )
          else
            Card(
              clipBehavior: Clip.antiAlias,
              child: Column(children: [for (final a in active) tile(a)]),
            ),
          if (archived.isNotEmpty) ...[
            const Padding(
              padding: EdgeInsets.fromLTRB(4, 20, 4, 6),
              child: Text('Arxivdagi hisoblar'),
            ),
            Card(
              clipBehavior: Clip.antiAlias,
              child: Column(children: [for (final a in archived) tile(a)]),
            ),
          ],
        ],
      ),
    );
  }
}

/// Adds a new account, or changes [account].
class AccountEditScreen extends StatefulWidget {
  const AccountEditScreen({super.key, this.account});

  final Account? account;

  @override
  State<AccountEditScreen> createState() => _AccountEditScreenState();
}

class _AccountEditScreenState extends State<AccountEditScreen> {
  final _name = TextEditingController();
  final _opening = TextEditingController();
  AccountType _type = AccountType.card;
  String? _currencyId;
  bool _archived = false;

  /// The member the account belongs to (auth user id); empty when shared.
  String _owner = '';
  bool _hasEntries = false;
  bool _started = false;
  String? _problem;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    final catalog = Catalog.of(context);
    final a = widget.account;
    if (a != null) {
      _name.text = a.name;
      _type = AccountType.values.byName(a.type);
      _currencyId = a.currencyId;
      _archived = a.archived;
      _owner = a.ownerUserId ?? '';
      final c = catalog.currency(a.currencyId);
      if (a.openingBalance != 0 && c != null) {
        _opening.text = formatMinor(
          a.openingBalance,
          c.decimals,
        ).replaceAll('\u00A0', ' ');
      }
      catalog.db.accountHasEntries(a.id).then((v) {
        if (mounted) setState(() => _hasEntries = v);
      });
    } else {
      _currencyId = catalog.mainCurrency?.id;
    }
  }

  @override
  void dispose() {
    _name.dispose();
    _opening.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final catalog = Catalog.of(context);
    final currency = catalog.currency(_currencyId ?? '');
    final name = _name.text.trim();
    final opening = currency == null
        ? null
        : parseMinor(_opening.text.replaceFirst('−', '-'), currency.decimals);
    if (name.isEmpty) {
      setState(() => _problem = 'Hisob nomini yozing');
      return;
    }
    if (currency == null) {
      setState(() => _problem = 'Valyutani tanlang');
      return;
    }
    if (opening == null) {
      setState(() => _problem = 'Boshlangʻich qoldiqni raqamda yozing');
      return;
    }
    await catalog.db.saveAccount(
      id: widget.account?.id,
      name: name,
      type: _type,
      currencyId: currency.id,
      openingBalance: opening,
      archived: _archived,
      ownerUserId: _owner.isEmpty ? null : _owner,
    );
    if (mounted) Navigator.pop(context);
  }

  Future<void> _delete() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hisob oʻchirilsinmi?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Yoʻq'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Oʻchirish'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    await Catalog.of(context).db.deleteAccount(widget.account!.id);
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final catalog = Catalog.of(context);
    final editing = widget.account != null;
    return Scaffold(
      appBar: AppBar(
        title: Text(editing ? 'Hisobni oʻzgartirish' : 'Yangi hisob'),
        actions: [
          if (editing && !_hasEntries)
            IconButton(
              tooltip: 'Oʻchirish',
              icon: const Icon(Icons.delete_outline_rounded),
              onPressed: _delete,
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            controller: _name,
            key: const Key('account-name'),
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
              labelText: 'Nomi',
              hintText: 'Masalan: Humo karta',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 16),
          SegmentedButton<AccountType>(
            segments: [
              for (final t in AccountType.values)
                ButtonSegment(value: t, label: Text(accountTypeName(t))),
            ],
            selected: {_type},
            showSelectedIcon: false,
            onSelectionChanged: (s) => setState(() => _type = s.first),
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<String>(
            isExpanded: true,
            initialValue: _currencyId,
            decoration: InputDecoration(
              labelText: 'Valyuta',
              border: const OutlineInputBorder(),
              helperText: _hasEntries
                  ? 'Amallari bor hisobning valyutasi oʻzgarmaydi'
                  : null,
            ),
            items: [
              for (final c in catalog.currencies)
                DropdownMenuItem(
                  value: c.id,
                  child: Text(
                    "${c.name} (${c.symbol})",
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
            ],
            onChanged: _hasEntries
                ? null
                : (v) => setState(() => _currencyId = v),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _opening,
            key: const Key('account-opening'),
            keyboardType: const TextInputType.numberWithOptions(
              decimal: true,
              signed: true,
            ),
            decoration: const InputDecoration(
              labelText: 'Boshlangʻich qoldiq',
              helperText: 'Ilovaga qoʻshilgan paytdagi pul',
              border: OutlineInputBorder(),
            ),
          ),
          if (FamilyScope.of(context).state case final family?) ...[
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              key: const Key('account-owner'),
              isExpanded: true,
              initialValue: _owner,
              decoration: const InputDecoration(
                labelText: 'Kimniki',
                helperText:
                    'Umumiy hisobni oila koʻradi, shaxsiysini faqat egasi '
                    'va ruxsat berilganlar',
                helperMaxLines: 2,
                border: OutlineInputBorder(),
              ),
              items: [
                const DropdownMenuItem(value: '', child: Text('Umumiy')),
                for (final m in family.members)
                  DropdownMenuItem(
                    value: m.userId.toString(),
                    child: Text('${m.displayName} (shaxsiy)'),
                  ),
              ],
              onChanged: (v) => setState(() => _owner = v ?? ''),
            ),
          ],
          if (editing) ...[
            const SizedBox(height: 8),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Arxivga olish'),
              subtitle: const Text(
                'Hisob roʻyxatlarda koʻrinmaydi, amallari saqlanadi',
              ),
              value: _archived,
              onChanged: (v) => setState(() => _archived = v),
            ),
          ],
          if (_problem != null)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Text(
                _problem!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ),
          const SizedBox(height: 24),
          FilledButton(
            key: const Key('account-save'),
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(52),
            ),
            onPressed: _save,
            child: const Text('Saqlash'),
          ),
        ],
      ),
    );
  }
}
