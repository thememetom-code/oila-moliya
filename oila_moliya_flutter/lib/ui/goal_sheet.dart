// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../data/database.dart';
import '../money.dart';
import '../sync/sync_service.dart';
import 'catalog.dart';
import 'entry_sheet.dart';
import 'icons.dart';

/// Whole months from now until [date], at least 1.
int monthsUntil(DateTime date, DateTime now) {
  final months = (date.year - now.year) * 12 + date.month - now.month;
  return months < 1 ? 1 : months;
}

/// One savings goal: how much is in its account against the target.
class GoalCard extends StatelessWidget {
  const GoalCard({super.key, required this.goal});

  final Goal goal;

  @override
  Widget build(BuildContext context) {
    final catalog = Catalog.of(context);
    final access = FamilyScope.of(context);
    final scheme = Theme.of(context).colorScheme;
    final account = catalog.account(goal.accountId);
    final currency = catalog.currency(goal.currencyId);
    if (account == null || currency == null) return const SizedBox.shrink();
    final saved = account.balance;
    final left = goal.target - saved;
    final done = left <= 0;
    final share = (saved / goal.target).clamp(0.0, 1.0).toDouble();
    final percent = (share * 100).floor();
    final date = goal.targetDate;
    final now = DateTime.now();
    String? perMonth;
    if (date != null && !done && !date.isBefore(dayOf(now))) {
      final m = monthsUntil(date, now);
      perMonth =
          'Oyiga taxminan ${formatMoney((left / m).ceil(), currency)} kerak';
    }
    final subtitle = [
      // A goal's own account has the goal's name, so it is not repeated.
      if (account.account.name != goal.name) account.account.name,
      if (date != null) '${DateFormat('d-MMMM y', 'uz').format(date)} gacha',
    ];
    return Card(
      key: ValueKey('goal-${goal.id}'),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: access.canManageBudgets
            ? () => showGoalSheet(context, goal: goal)
            : null,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  IconBadge(
                    icon: done ? Icons.emoji_events_rounded : Icons.savings,
                    color: scheme.primary,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          goal.name,
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 16,
                          ),
                        ),
                        if (subtitle.isNotEmpty)
                          Text(
                            subtitle.join(' · '),
                            style: TextStyle(color: scheme.onSurfaceVariant),
                          ),
                      ],
                    ),
                  ),
                  Text(
                    '$percent%',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 18,
                      color: scheme.primary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: LinearProgressIndicator(
                  value: share,
                  minHeight: 10,
                  color: scheme.primary,
                  backgroundColor: scheme.surfaceContainerHighest,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                '${formatMoney(saved, currency)} / '
                '${formatMoney(goal.target, currency)}',
                key: ValueKey('goal-saved-${goal.id}'),
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              Text(
                done
                    ? 'Maqsadga yetildi'
                    : '${formatMoney(left, currency)} qoldi',
                style: TextStyle(color: scheme.onSurfaceVariant),
              ),
              if (perMonth != null)
                Text(
                  perMonth,
                  style: TextStyle(color: scheme.onSurfaceVariant),
                ),
              if (access.canAddTo(account.account))
                Align(
                  alignment: Alignment.centerRight,
                  child: FilledButton.tonalIcon(
                    key: ValueKey('goal-add-money-${goal.id}'),
                    onPressed: () => showEntrySheet(
                      context,
                      type: EntryType.transfer,
                      toAccountId: goal.accountId,
                    ),
                    icon: const Icon(Icons.add_rounded),
                    label: const Text('Pul qoʻshish'),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Opens the sheet for a new goal, or for changing [goal].
Future<void> showGoalSheet(BuildContext context, {Goal? goal}) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => GoalSheet(goal: goal),
    );

/// The account choice "a new savings account for this goal".
const _newAccount = '';

class GoalSheet extends StatefulWidget {
  const GoalSheet({super.key, this.goal});

  final Goal? goal;

  @override
  State<GoalSheet> createState() => _GoalSheetState();
}

class _GoalSheetState extends State<GoalSheet> {
  late final _name = TextEditingController(text: widget.goal?.name ?? '');
  final _target = TextEditingController();
  late DateTime? _date = widget.goal?.targetDate;
  String? _accountId;
  bool _started = false;
  String? _problem;
  bool _saving = false;
  List<Goal> _otherGoals = const [];

  bool get _editing => widget.goal != null;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    final catalog = Catalog.of(context);
    final access = FamilyScope.of(context);
    final g = widget.goal;
    if (g != null) {
      _accountId = g.accountId;
      final c = catalog.currency(g.currencyId);
      _target.text = formatMinor(g.target, c?.decimals ?? 0);
    } else {
      _accountId = access.canManageSetup ? _newAccount : null;
    }
    catalog.db.watchGoals().first.then((goals) {
      if (!mounted) return;
      setState(() {
        _otherGoals = goals.where((x) => x.id != g?.id).toList();
        if (_accountId == null) {
          final choices = _choices(catalog);
          if (choices.isNotEmpty) _accountId = choices.first.account.id;
        }
      });
    });
  }

  @override
  void dispose() {
    _name.dispose();
    _target.dispose();
    super.dispose();
  }

  /// Accounts the goal can use: those in use and visible, that no other
  /// goal uses already.
  List<AccountBalance> _choices(Catalog catalog) {
    final taken = {for (final g in _otherGoals) g.accountId};
    return catalog.activeAccounts
        .where((a) => !taken.contains(a.account.id))
        .toList();
  }

  Currency? _currency(Catalog catalog) {
    if (_accountId == null || _accountId == _newAccount) {
      return catalog.mainCurrency;
    }
    final a = catalog.account(_accountId!);
    return a == null ? null : catalog.currency(a.account.currencyId);
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _date ?? DateTime(now.year + 1, now.month, now.day),
      firstDate: dayOf(now),
      lastDate: DateTime(now.year + 30),
      locale: const Locale('uz'),
    );
    if (picked != null) setState(() => _date = picked);
  }

  Future<void> _save() async {
    final catalog = Catalog.of(context);
    final name = _name.text.trim();
    final currency = _currency(catalog);
    final target = currency == null
        ? null
        : parseMinor(_target.text, currency.decimals);
    if (name.isEmpty) {
      setState(() => _problem = 'Maqsad nomini yozing');
      return;
    }
    if (target == null || target <= 0) {
      setState(() => _problem = 'Qancha yigʻmoqchisiz? Summani kiriting');
      return;
    }
    if (_accountId == null || currency == null) {
      setState(() => _problem = 'Pul qaysi hisobda turishini tanlang');
      return;
    }
    setState(() => _saving = true);
    var accountId = _accountId!;
    if (accountId == _newAccount) {
      accountId = await catalog.db.saveAccount(
        name: name,
        type: AccountType.savings,
        currencyId: currency.id,
        openingBalance: 0,
      );
    }
    await catalog.db.saveGoal(
      id: widget.goal?.id,
      name: name,
      target: target,
      accountId: accountId,
      targetDate: _date,
    );
    if (mounted) Navigator.of(context).pop();
  }

  Future<void> _delete() async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Maqsadni oʻchirasizmi?'),
        content: const Text(
          'Hisob va undagi pul joyida qoladi, faqat maqsad oʻchadi.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Yoʻq'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Oʻchirish'),
          ),
        ],
      ),
    );
    if (yes != true || !mounted) return;
    await Catalog.of(context).db.deleteGoal(widget.goal!.id);
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final catalog = Catalog.of(context);
    final access = FamilyScope.of(context);
    final scheme = Theme.of(context).colorScheme;
    final currency = _currency(catalog);
    final choices = _choices(catalog);
    final insets = MediaQuery.of(context).viewInsets.bottom;
    return Padding(
      padding: EdgeInsets.only(bottom: insets),
      child: ListView(
        shrinkWrap: true,
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  _editing ? 'Maqsadni oʻzgartirish' : 'Yangi maqsad',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              if (_editing)
                IconButton(
                  tooltip: 'Oʻchirish',
                  icon: const Icon(Icons.delete_outline_rounded),
                  onPressed: _delete,
                ),
            ],
          ),
          const SizedBox(height: 16),
          TextField(
            key: const Key('goal-name'),
            controller: _name,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
              labelText: 'Nomi',
              hintText: 'Masalan: Mashina',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 16),
          TextField(
            key: const Key('goal-target'),
            controller: _target,
            keyboardType: TextInputType.numberWithOptions(
              decimal: (currency?.decimals ?? 0) > 0,
            ),
            decoration: InputDecoration(
              labelText: 'Qancha yigʻish kerak',
              suffixText: currency?.symbol,
              border: const OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 8),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.event_rounded),
            title: Text(
              _date == null
                  ? 'Muddat (ixtiyoriy)'
                  : '${DateFormat('d-MMMM y', 'uz').format(_date!)} gacha',
            ),
            trailing: _date == null
                ? const Icon(Icons.chevron_right_rounded)
                : IconButton(
                    tooltip: 'Muddatni olib tashlash',
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () => setState(() => _date = null),
                  ),
            onTap: _pickDate,
          ),
          const SizedBox(height: 8),
          Text(
            'Pul qaysi hisobda turadi',
            style: Theme.of(
              context,
            ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
          ),
          Text(
            'Yigʻilgan pul shu hisobning qoldigʻi boʻladi. Pulni oʻtkazma '
            'bilan qoʻshasiz.',
            style: TextStyle(color: scheme.onSurfaceVariant),
          ),
          RadioGroup<String>(
            groupValue: _accountId,
            onChanged: (v) => setState(() => _accountId = v),
            child: Column(
              children: [
                if (access.canManageSetup && !_editing)
                  const RadioListTile<String>(
                    key: Key('goal-account-new'),
                    contentPadding: EdgeInsets.zero,
                    value: _newAccount,
                    title: Text('Yangi jamgʻarma hisobi'),
                    subtitle: Text('Maqsad nomi bilan, 0 dan boshlanadi'),
                  ),
                for (final a in choices)
                  RadioListTile<String>(
                    key: ValueKey('goal-account-${a.account.id}'),
                    contentPadding: EdgeInsets.zero,
                    value: a.account.id,
                    title: Text(a.account.name),
                    subtitle: Text(
                      'Hozir ${formatMoney(a.balance, catalog.currency(a.account.currencyId)!)}',
                    ),
                  ),
              ],
            ),
          ),
          if (_problem != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(_problem!, style: TextStyle(color: scheme.error)),
            ),
          const SizedBox(height: 16),
          FilledButton(
            key: const Key('goal-save'),
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(52),
            ),
            onPressed: _saving ? null : _save,
            child: const Text('Saqlash'),
          ),
        ],
      ),
    );
  }
}
