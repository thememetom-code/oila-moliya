// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../data/database.dart';
import '../data/debt_math.dart';
import '../money.dart';
import '../notify/debt_reminders.dart';
import '../sync/sync_service.dart';
import 'catalog.dart';
import 'empty_state.dart';
import 'entry_sheet.dart';
import 'entry_tile.dart';
import 'icons.dart';

const _orange = Color(0xFFF29D38);

void _say(BuildContext context, String text) => ScaffoldMessenger.of(context)
  ..hideCurrentSnackBar()
  ..showSnackBar(SnackBar(content: Text(text)));

String _day(DateTime d) => DateFormat('d-MMMM y', 'uz').format(d);

/// Amounts per currency joined with "+", such as "500 000 soʻm + 20 $".
String moneyByCurrency(Catalog catalog, Map<String, int> totals) {
  final main = catalog.mainCurrency;
  final ids = totals.keys.toList()
    ..sort((a, b) => a == main?.id ? -1 : (b == main?.id ? 1 : 0));
  return [
    for (final id in ids)
      if (catalog.currency(id) != null)
        formatMoney(totals[id]!, catalog.currency(id)!),
  ].join(' + ');
}

/// The words for a debt's due date: "bugun", "3 kun qoldi", "2 kun oʻtdi".
String? dueText(DebtStatus d, DateTime today) {
  final days = d.daysLeft(today);
  if (days == null) return null;
  if (days == 0) return 'Bugun qaytarish kerak';
  if (days < 0) return 'Muddati ${-days} kun oʻtdi';
  if (days == 1) return 'Ertaga qaytarish kerak';
  return '${_day(d.debt.dueDate!)} gacha · $days kun qoldi';
}

/// What a debt entry did, for lists of entries: "Qarz berildi: Akmal".
String debtEntryTitle(Entry e, DebtStatus? d) {
  final out = e.type == EntryType.debtOut.name;
  if (d == null) return out ? 'Qarz (chiqim)' : 'Qarz (kirim)';
  final name = d.debt.personName;
  return switch ((d.direction, out)) {
    (DebtDirection.lent, true) => 'Qarz berildi: $name',
    (DebtDirection.lent, false) => 'Qarz qaytdi: $name',
    (DebtDirection.borrowed, false) => 'Qarz olindi: $name',
    (DebtDirection.borrowed, true) => 'Qarz qaytarildi: $name',
  };
}

void openDebtsScreen(BuildContext context) => Navigator.of(
  context,
).push(MaterialPageRoute<void>(builder: (_) => const DebtsScreen()));

void openDebt(BuildContext context, String debtId) => Navigator.of(
  context,
).push(MaterialPageRoute<void>(builder: (_) => DebtScreen(debtId: debtId)));

/// Qarzlar: money lent to people and borrowed from them, with what is left.
class DebtsScreen extends StatelessWidget {
  const DebtsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final catalog = Catalog.of(context);
    final scheme = Theme.of(context).colorScheme;
    final open = catalog.debts.where((d) => !d.closed).toList();
    final closed = catalog.debts.where((d) => d.closed).toList();
    final lent = debtTotals(open, DebtDirection.lent);
    final borrowed = debtTotals(open, DebtDirection.borrowed);

    return Scaffold(
      appBar: AppBar(title: const Text('Qarzlar')),
      floatingActionButton: FloatingActionButton.extended(
        key: const Key('debt-add'),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Qarz qoʻshish'),
        onPressed: () => showDebtSheet(context),
      ),
      body: catalog.debts.isEmpty
          ? const EmptyState(
              icon: Icons.handshake_rounded,
              title: 'Hali qarz yoʻq',
              message:
                  'Kimgadir qarz bersangiz yoki qarz olsangiz, shu yerga '
                  'yozing. Qaytarish kunini qoʻysangiz, oʻsha kuni '
                  'eslatamiz.',
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
              children: [
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        Expanded(
                          child: _Total(
                            key: const Key('debts-lent-total'),
                            label: 'Sizga qarzdorlar',
                            value: lent.isEmpty
                                ? '0'
                                : moneyByCurrency(catalog, lent),
                            color: scheme.primary,
                          ),
                        ),
                        Expanded(
                          child: _Total(
                            key: const Key('debts-borrowed-total'),
                            label: 'Sizning qarzingiz',
                            value: borrowed.isEmpty
                                ? '0'
                                : moneyByCurrency(catalog, borrowed),
                            color: _orange,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                if (open.isEmpty)
                  ListTile(
                    leading: Icon(
                      Icons.check_circle_outline_rounded,
                      color: scheme.primary,
                    ),
                    title: const Text('Ochiq qarz yoʻq'),
                  ),
                if (open.isNotEmpty)
                  Card(
                    clipBehavior: Clip.antiAlias,
                    child: Column(
                      children: [for (final d in open) DebtTile(status: d)],
                    ),
                  ),
                if (closed.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Card(
                    clipBehavior: Clip.antiAlias,
                    child: ExpansionTile(
                      title: Text('Yopilgan qarzlar (${closed.length})'),
                      children: [for (final d in closed) DebtTile(status: d)],
                    ),
                  ),
                ],
              ],
            ),
    );
  }
}

class _Total extends StatelessWidget {
  const _Total({
    super.key,
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: TextStyle(color: scheme.onSurfaceVariant)),
        const SizedBox(height: 4),
        Text(
          value,
          style: TextStyle(
            fontWeight: FontWeight.w800,
            fontSize: 17,
            color: color,
          ),
        ),
      ],
    );
  }
}

/// One debt in a list: who, what is left and when it is due.
class DebtTile extends StatelessWidget {
  const DebtTile({super.key, required this.status});

  final DebtStatus status;

  @override
  Widget build(BuildContext context) {
    final catalog = Catalog.of(context);
    final access = FamilyScope.of(context);
    final scheme = Theme.of(context).colorScheme;
    final d = status.debt;
    final currency = catalog.currency(d.currencyId);
    final today = DateTime.now();
    final lent = status.direction == DebtDirection.lent;
    final due = dueText(status, today);
    final dueColor = status.isDue(today)
        ? scheme.error
        : status.isSoon(today)
        ? _orange
        : scheme.onSurfaceVariant;
    final who = access.isShared && d.createdBy != access.myUserId
        ? access.nameOf(d.createdBy)
        : null;
    final subtitle = [
      ?who,
      if (status.closed)
        'Toʻliq qaytarilgan'
      else
        lent
            ? 'Siz berdingiz · ${_day(d.date)}'
            : 'Siz oldingiz · ${_day(d.date)}',
    ].join(' · ');
    return ListTile(
      key: ValueKey('debt-${d.id}'),
      leading: IconBadge(
        icon: lent ? Icons.north_east_rounded : Icons.south_west_rounded,
        color: status.closed
            ? scheme.outline
            : lent
            ? scheme.primary
            : _orange,
      ),
      title: Text(
        d.personName,
        style: const TextStyle(fontWeight: FontWeight.w600),
      ),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(subtitle, maxLines: 1, overflow: TextOverflow.ellipsis),
          if (due != null)
            Text(
              due,
              style: TextStyle(color: dueColor, fontWeight: FontWeight.w600),
            ),
        ],
      ),
      trailing: currency == null
          ? null
          : Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  formatMoney(status.closed ? d.amount : status.left, currency),
                  key: ValueKey('debt-left-${d.id}'),
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                    color: status.closed ? scheme.outline : scheme.onSurface,
                  ),
                ),
                if (!status.closed && status.repaid > 0)
                  Text(
                    'jami ${formatMoney(d.amount, currency)}',
                    style: TextStyle(
                      fontSize: 12,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
              ],
            ),
      onTap: () => openDebt(context, d.id),
    );
  }
}

/// One debt: what is left, every movement of its money, and the buttons to
/// record a repayment, change it or delete it.
class DebtScreen extends StatelessWidget {
  const DebtScreen({super.key, required this.debtId});

  final String debtId;

  Future<void> _delete(BuildContext context, DebtStatus status) async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Qarzni oʻchirasizmi?'),
        content: Text(
          status.movements.isEmpty
              ? 'Qarz yozuvi oʻchadi.'
              : 'Qarz va unga bogʻliq ${status.movements.length} ta amal '
                    'oʻchadi, hisoblardagi qoldiq shunga qarab qaytadi.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Yoʻq'),
          ),
          TextButton(
            key: const Key('debt-delete-yes'),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Oʻchirish'),
          ),
        ],
      ),
    );
    if (yes != true || !context.mounted) return;
    final db = Catalog.of(context).db;
    Navigator.of(context).pop();
    await db.deleteDebt(status.debt.id);
  }

  @override
  Widget build(BuildContext context) {
    final catalog = Catalog.of(context);
    final access = FamilyScope.of(context);
    final scheme = Theme.of(context).colorScheme;
    final status = catalog.debt(debtId);
    if (status == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Qarz')),
        body: const EmptyState(
          icon: Icons.handshake_rounded,
          title: 'Qarz topilmadi',
          message: 'U oʻchirilgan boʻlishi mumkin.',
        ),
      );
    }
    final d = status.debt;
    final currency = catalog.currency(d.currencyId);
    final lent = status.direction == DebtDirection.lent;
    final canChange = access.canChangeDebt(d);
    final today = DateTime.now();
    final due = dueText(status, today);
    final share = d.amount <= 0
        ? 0.0
        : (status.repaid / d.amount).clamp(0.0, 1.0).toDouble();
    final who = access.isShared && d.createdBy != access.myUserId
        ? access.nameOf(d.createdBy)
        : null;

    return Scaffold(
      appBar: AppBar(
        title: Text(d.personName),
        actions: [
          if (canChange) ...[
            IconButton(
              key: const Key('debt-edit'),
              tooltip: 'Oʻzgartirish',
              icon: const Icon(Icons.edit_outlined),
              onPressed: () => showDebtSheet(context, status: status),
            ),
            IconButton(
              key: const Key('debt-delete'),
              tooltip: 'Oʻchirish',
              icon: const Icon(Icons.delete_outline_rounded),
              onPressed: () => _delete(context, status),
            ),
          ],
        ],
      ),
      floatingActionButton: canChange && !status.closed
          ? FloatingActionButton.extended(
              key: const Key('debt-repay'),
              icon: Icon(
                lent ? Icons.south_west_rounded : Icons.north_east_rounded,
              ),
              label: Text(lent ? 'Qaytdi' : 'Qaytardim'),
              onPressed: () => showRepaymentSheet(context, status),
            )
          : null,
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    status.closed
                        ? 'Toʻliq qaytarilgan'
                        : lent
                        ? 'Sizga qaytarishi kerak'
                        : 'Siz qaytarishingiz kerak',
                    style: TextStyle(color: scheme.onSurfaceVariant),
                  ),
                  const SizedBox(height: 4),
                  if (currency != null)
                    Text(
                      formatMoney(
                        status.closed ? d.amount : status.left,
                        currency,
                      ),
                      key: const Key('debt-left'),
                      style: TextStyle(
                        fontSize: 30,
                        fontWeight: FontWeight.w800,
                        color: status.closed
                            ? scheme.outline
                            : lent
                            ? scheme.primary
                            : _orange,
                      ),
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
                  if (currency != null)
                    Text(
                      '${lent ? 'Berilgan' : 'Olingan'}: '
                      '${formatMoney(d.amount, currency)} · Qaytgan: '
                      '${formatMoney(status.repaid, currency)}',
                      style: TextStyle(color: scheme.onSurfaceVariant),
                    ),
                  if (due != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      due,
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: status.isDue(today)
                            ? scheme.error
                            : status.isSoon(today)
                            ? _orange
                            : scheme.onSurface,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.event_rounded),
                  title: Text(lent ? 'Berilgan kun' : 'Olingan kun'),
                  trailing: Text(_day(d.date)),
                ),
                ListTile(
                  leading: const Icon(Icons.event_available_rounded),
                  title: const Text('Qaytarish kuni'),
                  trailing: Text(
                    d.dueDate == null ? 'Belgilanmagan' : _day(d.dueDate!),
                  ),
                ),
                if (who != null)
                  ListTile(
                    leading: const Icon(Icons.person_outline_rounded),
                    title: const Text('Yozgan'),
                    trailing: Text(who),
                  ),
                if (d.note.isNotEmpty)
                  ListTile(
                    leading: const Icon(Icons.notes_rounded),
                    title: Text(d.note),
                  ),
                if (!status.movedMoney)
                  ListTile(
                    leading: const Icon(Icons.info_outline_rounded),
                    title: const Text('Hisobdan pul oʻtmagan'),
                    subtitle: const Text(
                      'Faqat yozib qoʻyilgan, hisoblar qoldigʻi oʻzgarmagan.',
                    ),
                  ),
              ],
            ),
          ),
          if (status.movements.isNotEmpty) ...[
            const SizedBox(height: 16),
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 0, 0, 8),
              child: Text(
                'Pul harakati',
                style: Theme.of(
                  context,
                ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
              ),
            ),
            Card(
              clipBehavior: Clip.antiAlias,
              child: Column(
                children: [
                  for (final e in status.movements.reversed)
                    EntryTile(entry: e, showDate: true, inDebtScreen: true),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Opens the sheet for a new debt, or for changing [status]'s debt.
Future<void> showDebtSheet(BuildContext context, {DebtStatus? status}) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => DebtSheet(status: status),
    );

/// The choice "write it down only, no account".
const _noAccount = '';

class DebtSheet extends StatefulWidget {
  const DebtSheet({super.key, this.status});

  final DebtStatus? status;

  @override
  State<DebtSheet> createState() => _DebtSheetState();
}

class _DebtSheetState extends State<DebtSheet> {
  DebtDirection _direction = DebtDirection.lent;
  final _name = TextEditingController();
  final _nameFocus = FocusNode();
  final _amount = TextEditingController();
  final _note = TextEditingController();
  late DateTime _date = dayOf(DateTime.now());
  DateTime? _due;
  String? _accountId;
  String? _currencyId;
  bool _started = false;
  bool _saving = false;
  String? _problem;

  bool get _editing => widget.status != null;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    final catalog = Catalog.of(context);
    final s = widget.status;
    if (s != null) {
      final d = s.debt;
      _direction = s.direction;
      _name.text = d.personName;
      _amount.text = formatMinor(
        d.amount,
        catalog.currency(d.currencyId)?.decimals ?? 0,
      );
      _note.text = d.note;
      _date = d.date;
      _due = d.dueDate;
      _currencyId = d.currencyId;
      final opening = s.movements.where(
        (e) => e.type == AppDatabase.openingType(s.direction).name,
      );
      _accountId = opening.isEmpty ? _noAccount : opening.first.accountId;
    } else {
      final accounts = addableAccounts(context, catalog);
      _accountId = accounts.isEmpty ? _noAccount : accounts.first.account.id;
      _currencyId = catalog.mainCurrency?.id;
      catalog.db.getSetting(settingLastAccount).then((last) {
        if (!mounted || last == null) return;
        if (accounts.any((a) => a.account.id == last)) {
          setState(() => _accountId = last);
        }
      });
    }
  }

  @override
  void dispose() {
    _name.dispose();
    _nameFocus.dispose();
    _amount.dispose();
    _note.dispose();
    super.dispose();
  }

  Currency? _currency(Catalog catalog) {
    if (_accountId != null && _accountId != _noAccount) {
      final a = catalog.account(_accountId!);
      if (a != null) return catalog.currency(a.account.currencyId);
    }
    return _currencyId == null ? null : catalog.currency(_currencyId!);
  }

  Future<void> _pickDate({required bool due}) async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: due
          ? (_due ?? DateTime(now.year, now.month + 1, now.day))
          : _date,
      firstDate: due ? _date : DateTime(now.year - 10),
      lastDate: DateTime(now.year + 30),
      locale: const Locale('uz'),
    );
    if (picked == null) return;
    setState(() {
      if (due) {
        _due = picked;
      } else {
        _date = picked;
        if (_due != null && _due!.isBefore(_date)) _due = null;
      }
    });
  }

  Future<void> _save() async {
    final catalog = Catalog.of(context);
    final name = _name.text.trim();
    final currency = _currency(catalog);
    final amount = currency == null
        ? null
        : parseMinor(_amount.text, currency.decimals);
    if (name.isEmpty) {
      setState(
        () => _problem = 'Kimga berdingiz yoki kimdan oldingiz? Ismini yozing',
      );
      return;
    }
    if (amount == null || amount <= 0) {
      setState(() => _problem = 'Summani kiriting');
      return;
    }
    if (currency == null) {
      setState(() => _problem = 'Hisob yoki valyutani tanlang');
      return;
    }
    setState(() => _saving = true);
    final accountId = _accountId == _noAccount ? null : _accountId;
    await catalog.db.saveDebt(
      id: widget.status?.debt.id,
      direction: _direction,
      personName: name,
      amount: amount,
      currencyId: currency.id,
      accountId: accountId,
      date: _date,
      dueDate: _due,
      note: _note.text,
    );
    if (accountId != null) {
      await catalog.db.setSetting(settingLastAccount, accountId);
    }
    if (_due != null) await DebtReminders.instance.askPermission();
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final catalog = Catalog.of(context);
    final scheme = Theme.of(context).colorScheme;
    final currency = _currency(catalog);
    final lent = _direction == DebtDirection.lent;
    final accounts = addableAccounts(context, catalog);
    final names = {
      for (final d in catalog.debts) d.debt.personName,
    }.toList()..sort();
    final insets = MediaQuery.of(context).viewInsets.bottom;
    final hasOldAccount =
        _accountId != null &&
        _accountId != _noAccount &&
        !accounts.any((a) => a.account.id == _accountId);

    return Padding(
      padding: EdgeInsets.only(bottom: insets),
      child: ListView(
        shrinkWrap: true,
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        children: [
          Text(
            _editing ? 'Qarzni oʻzgartirish' : 'Yangi qarz',
            style: Theme.of(
              context,
            ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 12),
          SegmentedButton<DebtDirection>(
            segments: const [
              ButtonSegment(
                value: DebtDirection.lent,
                label: Text('Qarz berdim'),
                icon: Icon(Icons.north_east_rounded),
              ),
              ButtonSegment(
                value: DebtDirection.borrowed,
                label: Text('Qarz oldim'),
                icon: Icon(Icons.south_west_rounded),
              ),
            ],
            selected: {_direction},
            onSelectionChanged: (s) => setState(() => _direction = s.first),
          ),
          const SizedBox(height: 16),
          Autocomplete<String>(
            textEditingController: _name,
            focusNode: _nameFocus,
            optionsBuilder: (v) {
              final q = v.text.trim().toLowerCase();
              if (q.isEmpty) return const [];
              return names.where(
                (n) => n.toLowerCase().contains(q) && n.toLowerCase() != q,
              );
            },
            fieldViewBuilder: (context, controller, focus, onSubmit) {
              return TextField(
                key: const Key('debt-name'),
                controller: controller,
                focusNode: focus,
                textCapitalization: TextCapitalization.words,
                decoration: InputDecoration(
                  labelText: lent ? 'Kimga berdingiz' : 'Kimdan oldingiz',
                  hintText: 'Masalan: Akmal aka',
                  border: const OutlineInputBorder(),
                ),
              );
            },
          ),
          const SizedBox(height: 16),
          TextField(
            key: const Key('debt-amount'),
            controller: _amount,
            keyboardType: TextInputType.numberWithOptions(
              decimal: (currency?.decimals ?? 0) > 0,
            ),
            decoration: InputDecoration(
              labelText: 'Summa',
              suffixText: currency?.symbol,
              border: const OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            lent ? 'Pul qaysi hisobdan chiqdi' : 'Pul qaysi hisobga tushdi',
            style: Theme.of(
              context,
            ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
          ),
          RadioGroup<String>(
            groupValue: _accountId,
            onChanged: (v) => setState(() => _accountId = v),
            child: Column(
              children: [
                for (final a in accounts)
                  RadioListTile<String>(
                    key: ValueKey('debt-account-${a.account.id}'),
                    contentPadding: EdgeInsets.zero,
                    value: a.account.id,
                    title: Text(a.account.name),
                    subtitle: Text(
                      'Hozir ${formatMoney(a.balance, catalog.currency(a.account.currencyId)!)}',
                    ),
                  ),
                if (hasOldAccount)
                  RadioListTile<String>(
                    contentPadding: EdgeInsets.zero,
                    value: _accountId!,
                    title: Text(
                      catalog.account(_accountId!)?.account.name ??
                          'Boshqa hisob',
                    ),
                  ),
                const RadioListTile<String>(
                  key: Key('debt-account-none'),
                  contentPadding: EdgeInsets.zero,
                  value: _noAccount,
                  title: Text('Faqat yozib qoʻyish'),
                  subtitle: Text(
                    'Eski qarz uchun: hisoblar qoldigʻi oʻzgarmaydi',
                  ),
                ),
              ],
            ),
          ),
          if (_accountId == _noAccount && catalog.currencies.length > 1)
            Wrap(
              spacing: 8,
              children: [
                for (final c in catalog.currencies)
                  ChoiceChip(
                    label: Text(c.symbol),
                    selected: c.id == _currencyId,
                    onSelected: (_) => setState(() => _currencyId = c.id),
                  ),
              ],
            ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.event_rounded),
            title: Text(lent ? 'Berilgan kun' : 'Olingan kun'),
            trailing: Text(_day(_date)),
            onTap: () => _pickDate(due: false),
          ),
          ListTile(
            key: const Key('debt-due'),
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.event_available_rounded),
            title: Text(
              _due == null
                  ? 'Qaytarish kuni (ixtiyoriy)'
                  : 'Qaytarish kuni: ${_day(_due!)}',
            ),
            subtitle: _due == null
                ? null
                : const Text('Oʻsha kuni ertalab telefon eslatadi'),
            trailing: _due == null
                ? const Icon(Icons.chevron_right_rounded)
                : IconButton(
                    tooltip: 'Kunni olib tashlash',
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () => setState(() => _due = null),
                  ),
            onTap: () => _pickDate(due: true),
          ),
          TextField(
            key: const Key('debt-note'),
            controller: _note,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
              labelText: 'Izoh (ixtiyoriy)',
              border: OutlineInputBorder(),
            ),
          ),
          if (_problem != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                _problem!,
                key: const Key('debt-problem'),
                style: TextStyle(color: scheme.error),
              ),
            ),
          const SizedBox(height: 16),
          FilledButton(
            key: const Key('debt-save'),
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

/// Opens the sheet that records part or all of [status]'s debt paid back.
Future<void> showRepaymentSheet(
  BuildContext context,
  DebtStatus status,
) async {
  final catalog = Catalog.of(context);
  final accounts = addableAccounts(
    context,
    catalog,
  ).where((a) => a.account.currencyId == status.debt.currencyId).toList();
  if (accounts.isEmpty) {
    _say(
      context,
      'Bu valyutada siz pul kiritadigan hisob yoʻq. Avval hisob qoʻshing.',
    );
    return;
  }
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (_) => _RepaymentSheet(status: status, accounts: accounts),
  );
}

class _RepaymentSheet extends StatefulWidget {
  const _RepaymentSheet({required this.status, required this.accounts});

  final DebtStatus status;
  final List<AccountBalance> accounts;

  @override
  State<_RepaymentSheet> createState() => _RepaymentSheetState();
}

class _RepaymentSheetState extends State<_RepaymentSheet> {
  final _amount = TextEditingController();
  final _note = TextEditingController();
  late String _accountId = widget.accounts.first.account.id;
  late DateTime _date = dayOf(DateTime.now());
  bool _started = false;
  bool _saving = false;
  String? _problem;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    final catalog = Catalog.of(context);
    final c = catalog.currency(widget.status.debt.currencyId);
    _amount.text = formatMinor(widget.status.left, c?.decimals ?? 0);
    // The account the money first went through, when it can be used.
    final opening = widget.status.movements
        .where(
          (e) =>
              e.type == AppDatabase.openingType(widget.status.direction).name,
        )
        .map((e) => e.accountId);
    for (final id in opening) {
      if (widget.accounts.any((a) => a.account.id == id)) _accountId = id;
    }
  }

  @override
  void dispose() {
    _amount.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final catalog = Catalog.of(context);
    final currency = catalog.currency(widget.status.debt.currencyId);
    final amount = currency == null
        ? null
        : parseMinor(_amount.text, currency.decimals);
    if (amount == null || amount <= 0) {
      setState(() => _problem = 'Summani kiriting');
      return;
    }
    if (amount > widget.status.left) {
      setState(
        () => _problem =
            'Qolgan qarz ${formatMoney(widget.status.left, currency!)}, '
            'undan koʻp kiritib boʻlmaydi',
      );
      return;
    }
    setState(() => _saving = true);
    await catalog.db.addRepayment(
      debtId: widget.status.debt.id,
      amount: amount,
      accountId: _accountId,
      date: _date,
      note: _note.text,
    );
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final catalog = Catalog.of(context);
    final scheme = Theme.of(context).colorScheme;
    final currency = catalog.currency(widget.status.debt.currencyId);
    final lent = widget.status.direction == DebtDirection.lent;
    final insets = MediaQuery.of(context).viewInsets.bottom;
    return Padding(
      padding: EdgeInsets.only(bottom: insets),
      child: ListView(
        shrinkWrap: true,
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        children: [
          Text(
            lent
                ? '${widget.status.debt.personName} qaytardi'
                : '${widget.status.debt.personName}ga qaytardim',
            style: Theme.of(
              context,
            ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
          ),
          if (currency != null)
            Text(
              'Qolgan qarz: ${formatMoney(widget.status.left, currency)}',
              style: TextStyle(color: scheme.onSurfaceVariant),
            ),
          const SizedBox(height: 16),
          TextField(
            key: const Key('repay-amount'),
            controller: _amount,
            keyboardType: TextInputType.numberWithOptions(
              decimal: (currency?.decimals ?? 0) > 0,
            ),
            decoration: InputDecoration(
              labelText: 'Qancha',
              helperText: 'Bir qismini ham kiritish mumkin',
              suffixText: currency?.symbol,
              border: const OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            lent ? 'Pul qaysi hisobga tushdi' : 'Pul qaysi hisobdan chiqdi',
            style: Theme.of(
              context,
            ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
          ),
          RadioGroup<String>(
            groupValue: _accountId,
            onChanged: (v) => setState(() => _accountId = v ?? _accountId),
            child: Column(
              children: [
                for (final a in widget.accounts)
                  RadioListTile<String>(
                    key: ValueKey('repay-account-${a.account.id}'),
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
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.event_rounded),
            title: const Text('Kun'),
            trailing: Text(_day(_date)),
            onTap: () async {
              final now = DateTime.now();
              final picked = await showDatePicker(
                context: context,
                initialDate: _date,
                firstDate: DateTime(now.year - 10),
                lastDate: DateTime(now.year + 1),
                locale: const Locale('uz'),
              );
              if (picked != null) setState(() => _date = picked);
            },
          ),
          TextField(
            controller: _note,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
              labelText: 'Izoh (ixtiyoriy)',
              border: OutlineInputBorder(),
            ),
          ),
          if (_problem != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                _problem!,
                key: const Key('repay-problem'),
                style: TextStyle(color: scheme.error),
              ),
            ),
          const SizedBox(height: 16),
          FilledButton(
            key: const Key('repay-save'),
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

/// On Home: the person's own debts whose day to pay back has come.
class DebtDueBanner extends StatelessWidget {
  const DebtDueBanner({super.key});

  @override
  Widget build(BuildContext context) {
    final catalog = Catalog.of(context);
    final access = FamilyScope.of(context);
    final scheme = Theme.of(context).colorScheme;
    final today = DateTime.now();
    final due = catalog.debts
        .where(
          (d) =>
              d.isDue(today) &&
              (d.debt.createdBy.isEmpty ||
                  !access.inFamily ||
                  d.debt.createdBy == access.myUserId),
        )
        .toList();
    if (due.isEmpty) return const SizedBox.shrink();
    String line(DebtStatus d) {
      final c = catalog.currency(d.debt.currencyId);
      final money = c == null ? '' : formatMoney(d.left, c);
      final when = d.daysLeft(today) == 0
          ? 'bugun'
          : '${-d.daysLeft(today)!} kun oʻtdi';
      return d.direction == DebtDirection.lent
          ? '${d.debt.personName} sizga $money qaytarishi kerak · $when'
          : '${d.debt.personName}ga $money qaytarishingiz kerak · $when';
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Card(
        key: const Key('debt-due-banner'),
        color: scheme.errorContainer,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => due.length == 1
              ? openDebt(context, due.first.debt.id)
              : openDebtsScreen(context),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.notifications_active_rounded,
                  color: scheme.onErrorContainer,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Qarz qaytarish kuni keldi',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: scheme.onErrorContainer,
                        ),
                      ),
                      for (final d in due.take(3))
                        Text(
                          line(d),
                          style: TextStyle(color: scheme.onErrorContainer),
                        ),
                      if (due.length > 3)
                        Text(
                          'Yana ${due.length - 3} ta',
                          style: TextStyle(color: scheme.onErrorContainer),
                        ),
                    ],
                  ),
                ),
                Icon(
                  Icons.chevron_right_rounded,
                  color: scheme.onErrorContainer,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
