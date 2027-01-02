import 'dart:async';

import 'package:flutter/foundation.dart' show kIsWeb;
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../cheque/cheque.dart';
import '../cheque/cheque_screen.dart';
import '../data/database.dart';
import '../data/recurring_math.dart';
import '../money.dart';
import '../notify/debt_reminders.dart';
import '../sync/sync_service.dart';
import 'catalog.dart';
import 'debts_screen.dart';
import 'icons.dart';

/// Accounts in use that the signed-in member may add entries to.
List<AccountBalance> addableAccounts(BuildContext context, Catalog catalog) {
  final access = FamilyScope.of(context);
  return catalog.activeAccounts
      .where((a) => access.canAddTo(a.account))
      .toList();
}

void _say(BuildContext context, String text) => ScaffoldMessenger.of(context)
  ..hideCurrentSnackBar()
  ..showSnackBar(SnackBar(content: Text(text)));

/// Opens the Add sheet for a new entry, or for changing [entry].
Future<void> showEntrySheet(
  BuildContext context, {
  Entry? entry,
  EntryType type = EntryType.expense,
  String? toAccountId,
  ChequeOutcome? cheque,
  String? categoryId,
  String note = '',
  Future<void> Function(String entryId)? onSaved,
}) async {
  final catalog = Catalog.of(context);
  final access = FamilyScope.of(context);
  if (entry != null && entry.debtId != null) {
    // A debt's money is changed from the debt's own screen.
    if (catalog.debt(entry.debtId) != null) openDebt(context, entry.debtId!);
    return;
  }
  if (entry != null &&
      !access.canChange(entry, (id) => catalog.account(id)?.account)) {
    _say(
      context,
      'Bu amalni faqat uni kiritgan kishi yoki ruxsati borlar oʻzgartiradi.',
    );
    return;
  }
  if (entry == null && addableAccounts(context, catalog).isEmpty) {
    _say(
      context,
      access.inFamily
          ? 'Sizga hali amal qoʻshish uchun hisob ochilmagan. Oila egasidan '
                'soʻrang.'
          : 'Avval hisob qoʻshing.',
    );
    return;
  }
  final lastAccount = await catalog.db.getSetting(settingLastAccount);
  final lastCategories = {
    for (final t in [EntryType.expense, EntryType.income])
      t: await catalog.db.getSetting(settingLastCategory(t)),
  };
  if (!context.mounted) return;
  final saved = await showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (_) => EntrySheet(
      entry: entry,
      initialType: type,
      initialToAccountId: toAccountId,
      lastAccountId: lastAccount,
      lastCategoryIds: lastCategories,
      cheque: cheque,
      initialCategoryId: categoryId,
      initialNote: note,
      onSaved: onSaved,
    ),
  );
  if (saved != null && context.mounted) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(saved)));
  }
}

Future<void> _showSheet(BuildContext context, EntrySheet sheet) async {
  final saved = await showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (_) => sheet,
  );
  if (saved != null && context.mounted) _say(context, saved);
}

/// Opens the sheet that sets up a new repeating payment, or changes [plan].
Future<void> showRecurringSheet(BuildContext context, {Recurring? plan}) async {
  final catalog = Catalog.of(context);
  final access = FamilyScope.of(context);
  if (plan != null &&
      !access.canChangeRecurring(plan, (id) => catalog.account(id)?.account)) {
    _say(
      context,
      'Bu takroriy toʻlovni faqat uni qoʻshgan kishi yoki ruxsati borlar '
      'oʻzgartiradi.',
    );
    return;
  }
  if (plan == null && addableAccounts(context, catalog).isEmpty) {
    _say(
      context,
      access.inFamily
          ? 'Sizga hali amal qoʻshish uchun hisob ochilmagan. Oila egasidan '
                'soʻrang.'
          : 'Avval hisob qoʻshing.',
    );
    return;
  }
  final lastAccount = await catalog.db.getSetting(settingLastAccount);
  if (!context.mounted) return;
  await _showSheet(
    context,
    EntrySheet(plan: plan, planMode: true, lastAccountId: lastAccount),
  );
}

/// Opens the sheet that adds [status]'s payment due on [due], filled from
/// the repeating payment, with a way to skip it.
Future<void> showDuePaymentSheet(
  BuildContext context,
  RecurringStatus status,
  DateTime due,
) async {
  final catalog = Catalog.of(context);
  final access = FamilyScope.of(context);
  if (!access.canAddDue(status.plan, (id) => catalog.account(id)?.account)) {
    _say(context, 'Bu toʻlovni qoʻshishga ruxsatingiz yoʻq.');
    return;
  }
  await _showSheet(context, EntrySheet(plan: status.plan, dueDay: due));
}

final _restored = <String, int>{};

/// How many times the entry was brought back with undo since the app opened.
int restoreCount(String entryId) => _restored[entryId] ?? 0;

/// Deletes [entry] and offers to undo it.
Future<void> deleteEntryWithUndo(BuildContext context, Entry entry) async {
  final db = Catalog.of(context).db;
  final messenger = ScaffoldMessenger.of(context);
  await db.deleteEntry(entry.id);
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: const Text('Amal oʻchirildi'),
        action: SnackBarAction(
          label: 'Qaytarish',
          onPressed: () {
            _restored[entry.id] = restoreCount(entry.id) + 1;
            db.deleteEntry(entry.id, deleted: false);
          },
        ),
      ),
    );
}

enum _Field { amount, toAmount }

class EntrySheet extends StatefulWidget {
  const EntrySheet({
    super.key,
    this.entry,
    this.initialType = EntryType.expense,
    this.initialToAccountId,
    this.lastAccountId,
    this.lastCategoryIds = const {},
    this.cheque,
    this.plan,
    this.planMode = false,
    this.dueDay,
    this.initialCategoryId,
    this.initialNote = '',
    this.onSaved,
  });

  /// For a new entry: the category and note it starts with (a finished
  /// shopping trip's items).
  final String? initialCategoryId;
  final String initialNote;

  /// Called once a new entry is saved (not a repeating payment or a
  /// cheque put off for later).
  /// Called with the new entry's id once it is saved.
  final Future<void> Function(String entryId)? onSaved;

  final Entry? entry;
  final EntryType initialType;

  /// For a new transfer: the receiving account, such as a goal's.
  final String? initialToAccountId;
  final String? lastAccountId;
  final Map<EntryType, String?> lastCategoryIds;

  /// A scanned cheque to fill the new entry from.
  final ChequeOutcome? cheque;

  /// A repeating payment: the one being changed ([planMode]), or the one
  /// whose payment due on [dueDay] is being added.
  final Recurring? plan;

  /// Sets up or changes a repeating payment instead of an entry.
  final bool planMode;

  /// Adds [plan]'s payment due on this day.
  final DateTime? dueDay;

  @override
  State<EntrySheet> createState() => _EntrySheetState();
}

class _EntrySheetState extends State<EntrySheet> {
  late EntryType _type;
  String _amount = '';
  String _toAmount = '';
  _Field _field = _Field.amount;
  String? _accountId;
  String? _toAccountId;
  final Map<EntryType, String?> _categoryIds = {};
  late DateTime _date;
  String _note = '';
  bool _saving = false;
  bool _started = false;
  String? _problem;

  /// The cheque this entry was filled from, and what to tell about it.
  String? _chequeKey;
  String? _chequeNote;

  /// How often the new entry (or the repeating payment) repeats; null for a
  /// one-off entry.
  Frequency? _frequency;

  /// Whether the day was changed from a plan's own start.
  bool _dateChanged = false;

  bool get _editing => widget.entry != null || _editingPlan;
  bool get _planMode => widget.planMode;
  bool get _editingPlan => widget.planMode && widget.plan != null;
  bool get _addingDue => widget.dueDay != null && widget.plan != null;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    final catalog = Catalog.of(context);
    final e = widget.entry;
    final plan = widget.plan;
    if (plan != null) {
      _type = EntryType.values.byName(plan.type);
      _frequency = Frequency.values.byName(plan.frequency);
      final from = catalog.currency(plan.currencyId);
      _amount = _rawFromMinor(plan.amount, from?.decimals ?? 0);
      _accountId = plan.accountId;
      _toAccountId = plan.toAccountId;
      if (plan.toAmount != null && plan.toAccountId != null) {
        final to = catalog.account(plan.toAccountId!);
        final dec = to == null
            ? 0
            : catalog.currency(to.account.currencyId)?.decimals ?? 0;
        _toAmount = _rawFromMinor(plan.toAmount!, dec);
      }
      if (plan.categoryId != null) _categoryIds[_type] = plan.categoryId;
      _note = plan.note;
      _date = _addingDue
          ? widget.dueDay!
          : catalog.recurring(plan.id)?.upcoming ?? dayOf(plan.startDate);
    } else if (e != null) {
      _type = EntryType.values.byName(e.type);
      final from = catalog.currency(e.currencyId);
      _amount = _rawFromMinor(e.amount, from?.decimals ?? 0);
      _accountId = e.accountId;
      _toAccountId = e.toAccountId;
      if (e.toAmount != null && e.toAccountId != null) {
        final to = catalog.account(e.toAccountId!);
        final dec = to == null
            ? 0
            : catalog.currency(to.account.currencyId)?.decimals ?? 0;
        _toAmount = _rawFromMinor(e.toAmount!, dec);
      }
      if (e.categoryId != null) _categoryIds[_type] = e.categoryId;
      _date = e.date;
      _note = e.note;
    } else {
      _type = widget.initialType;
      _date = dayOf(DateTime.now());
      _note = widget.initialNote;
      if (widget.initialCategoryId != null) {
        _categoryIds[_type] = widget.initialCategoryId;
      }
      final accounts = addableAccounts(context, catalog);
      final last = widget.lastAccountId;
      final to = widget.initialToAccountId;
      final from = accounts.where((a) => a.account.id != to).toList();
      _accountId = from.any((a) => a.account.id == last)
          ? last
          : (from.isEmpty ? null : from.first.account.id);
      if (to != null && _type == EntryType.transfer) _toAccountId = to;
      if (_planMode) _frequency = Frequency.monthly;
    }
    for (final t in [EntryType.expense, EntryType.income]) {
      final options = catalog.categoriesFor(t);
      final wanted = _categoryIds[t] ?? widget.lastCategoryIds[t];
      final mains = catalog.mainCategoriesFor(t);
      _categoryIds[t] = options.any((c) => c.id == wanted)
          ? wanted
          : (mains.isEmpty ? null : mains.first.id);
    }
    final cheque = widget.cheque;
    if (cheque != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _applyCheque(cheque);
      });
    }
  }

  Future<void> _scanCheque() async {
    final outcome = await scanCheque(context);
    if (outcome == null || !mounted) return;
    if (outcome.later) {
      await Catalog.of(context).db.addPendingCheque(outcome.qr);
      if (mounted) {
        Navigator.pop(
          context,
          'Chek saqlandi. Internet boʻlganda Asosiy oynadan toʻldirasiz.',
        );
      }
      return;
    }
    await _applyCheque(outcome);
  }

  /// Fills the entry from a cheque: the total in soʻm, the day and the
  /// store's name as the note. The category stays for the person to pick.
  Future<void> _applyCheque(ChequeOutcome outcome) async {
    final catalog = Catalog.of(context);
    final details = outcome.details;
    final sync = FamilyScope.syncOf(context);
    final before =
        await catalog.db.chequeSavedBefore(outcome.qr.key) ||
        (await sync?.chequeSeen(outcome.qr.key) ?? false);
    if (!mounted) return;
    setState(() {
      _problem = null;
      _chequeKey = outcome.qr.key;
      _type = details?.refund == true ? EntryType.income : EntryType.expense;
      _field = _Field.amount;
      final when = details?.dateTime ?? outcome.qr.dateTime;
      if (when != null) _date = dayOf(when);
      final notes = <String>[];
      if (before) notes.add('Bu chek avval kiritilgan.');
      if (details?.refund == true) {
        notes.add('Bu qaytarish cheki: daromad sifatida toʻldirildi.');
      }
      if (details == null) {
        notes.add('Summani oʻzingiz yozing.');
      } else {
        final uzs = _somAccountId(catalog);
        if (uzs == null) {
          notes.add('Chek soʻmda, soʻmdagi hisobingiz yoʻq.');
        } else {
          _accountId = uzs;
          _amount = '${details.total}';
        }
        final store = details.store;
        if (store != null && _note.isEmpty) {
          _note = store;
        } else if (store != null &&
            widget.initialNote.isNotEmpty &&
            _note == widget.initialNote) {
          // A shopping trip's items, after the store.
          _note = '$store: $_note';
        }
      }
      _chequeNote = notes.isEmpty ? null : notes.join(' ');
    });
  }

  /// The chosen account if it is in soʻm, or else the first soʻm account.
  String? _somAccountId(Catalog catalog) {
    if (_currencyOfAccount(catalog, _accountId)?.code == 'UZS') {
      return _accountId;
    }
    for (final a in addableAccounts(context, catalog)) {
      if (catalog.currency(a.account.currencyId)?.code == 'UZS') {
        return a.account.id;
      }
    }
    return null;
  }

  static String _rawFromMinor(int minor, int decimals) {
    if (decimals == 0) return '$minor';
    var factor = 1;
    for (var i = 0; i < decimals; i++) {
      factor *= 10;
    }
    final frac = (minor % factor).toString().padLeft(decimals, '0');
    final trimmed = frac.replaceFirst(RegExp(r'0+$'), '');
    return trimmed.isEmpty
        ? '${minor ~/ factor}'
        : '${minor ~/ factor},$trimmed';
  }

  Currency? _currencyOfAccount(Catalog c, String? accountId) {
    if (accountId == null) return null;
    final a = c.account(accountId);
    return a == null ? null : c.currency(a.account.currencyId);
  }

  bool _needsToAmount(Catalog c) {
    if (_type != EntryType.transfer || _toAccountId == null) return false;
    final from = _currencyOfAccount(c, _accountId);
    final to = _currencyOfAccount(c, _toAccountId);
    return from != null && to != null && from.id != to.id;
  }

  void _press(String key, int decimals) {
    setState(() {
      _problem = null;
      var raw = _field == _Field.amount ? _amount : _toAmount;
      if (key == '⌫') {
        if (raw.isNotEmpty) raw = raw.substring(0, raw.length - 1);
      } else if (key == ',') {
        if (decimals > 0 && !raw.contains(',')) {
          raw = raw.isEmpty ? '0,' : '$raw,';
        }
      } else {
        final next = raw == '0' ? key : raw + key;
        final parts = next.split(',');
        final okWhole = parts[0].length <= 12;
        final okFrac = parts.length < 2 || parts[1].length <= decimals;
        if (okWhole && okFrac) raw = next;
      }
      if (_field == _Field.amount) {
        _amount = raw;
      } else {
        _toAmount = raw;
      }
    });
  }

  Future<void> _pickAccount({required bool to}) async {
    final catalog = Catalog.of(context);
    final picked = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
              child: Text(
                to ? 'Qaysi hisobga' : 'Qaysi hisobdan',
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
            for (final a in addableAccounts(context, catalog))
              ListTile(
                leading: IconBadge(
                  icon: accountIcon(a.account.type),
                  color: Theme.of(context).colorScheme.primary,
                ),
                title: Text(a.account.name),
                subtitle: Text(
                  formatMoney(
                    a.balance,
                    catalog.currency(a.account.currencyId)!,
                  ),
                ),
                selected: a.account.id == (to ? _toAccountId : _accountId),
                onTap: () => Navigator.pop(context, a.account.id),
              ),
          ],
        ),
      ),
    );
    if (picked == null) return;
    setState(() {
      if (to) {
        _toAccountId = picked;
      } else {
        _accountId = picked;
      }
      // Switching accounts can change the currency and its decimals.
      _amount = _fitDecimals(_amount, _currencyOfAccount(catalog, _accountId));
      _toAmount = _fitDecimals(
        _toAmount,
        _currencyOfAccount(catalog, _toAccountId),
      );
      if (!_needsToAmount(catalog)) _field = _Field.amount;
    });
  }

  String _fitDecimals(String raw, Currency? c) {
    final decimals = c?.decimals ?? 0;
    final parts = raw.split(',');
    if (parts.length < 2) return raw;
    if (decimals == 0) return parts[0];
    final frac = parts[1].length > decimals
        ? parts[1].substring(0, decimals)
        : parts[1];
    return '${parts[0]},$frac';
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(now.year - 10),
      lastDate: DateTime(now.year + 1, 12, 31),
    );
    if (picked != null) {
      setState(() {
        _date = dayOf(picked);
        _dateChanged = true;
      });
    }
  }

  Future<void> _pickFrequency() async {
    final picked = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
              child: Text(
                'Qanchalik tez-tez',
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
            if (!_planMode)
              ListTile(
                key: const Key('repeat-none'),
                leading: const Icon(Icons.block_rounded),
                title: const Text('Takrorlanmaydi'),
                selected: _frequency == null,
                onTap: () => Navigator.pop(context, ''),
              ),
            for (final f in Frequency.values)
              ListTile(
                key: Key('repeat-${f.name}'),
                leading: const Icon(Icons.event_repeat_rounded),
                title: Text(frequencyLabel(f)),
                selected: _frequency == f,
                onTap: () => Navigator.pop(context, f.name),
              ),
          ],
        ),
      ),
    );
    if (picked == null) return;
    setState(
      () =>
          _frequency = picked.isEmpty ? null : Frequency.values.byName(picked),
    );
  }

  Future<void> _editNote() async {
    final controller = TextEditingController(text: _note);
    final result = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Izoh'),
        content: TextField(
          controller: controller,
          autofocus: true,
          maxLength: 200,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(hintText: 'Masalan: tushlik'),
          onSubmitted: (v) => Navigator.pop(context, v),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Bekor qilish'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, controller.text),
            child: const Text('Tayyor'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (result != null) setState(() => _note = result.trim());
  }

  Future<void> _save() async {
    final catalog = Catalog.of(context);
    final sync = FamilyScope.syncOf(context);
    final from = _currencyOfAccount(catalog, _accountId);
    String? problem;
    final amount = from == null ? null : parseMinor(_amount, from.decimals);
    int? toAmount;
    if (_accountId == null || from == null) {
      problem = 'Avval hisob qoʻshing';
    } else if (amount == null || amount <= 0) {
      problem = 'Summani kiriting';
    } else if (_type == EntryType.transfer) {
      if (_toAccountId == null) {
        problem = 'Qaysi hisobga oʻtkazilishini tanlang';
      } else if (_toAccountId == _accountId) {
        problem = 'Ikki xil hisobni tanlang';
      } else if (_needsToAmount(catalog)) {
        final to = _currencyOfAccount(catalog, _toAccountId)!;
        toAmount = parseMinor(_toAmount, to.decimals);
        if (toAmount == null || toAmount <= 0) {
          problem = 'Tushgan summani kiriting';
        }
      }
    } else if (_categoryIds[_type] == null) {
      problem = 'Toifani tanlang';
    }
    if (problem != null) {
      setState(() => _problem = problem);
      return;
    }
    setState(() {
      _problem = null;
      _saving = true;
    });
    try {
      final categoryId = _type == EntryType.transfer
          ? null
          : _categoryIds[_type];
      final toAccountId = _type == EntryType.transfer ? _toAccountId : null;
      String message;
      var askForReminders = false;
      if (_planMode) {
        final plan = widget.plan;
        await catalog.db.saveRecurring(
          id: plan?.id,
          type: _type,
          frequency: _frequency ?? Frequency.monthly,
          amount: amount!,
          accountId: _accountId!,
          categoryId: categoryId,
          toAccountId: toAccountId,
          toAmount: toAmount,
          // A change keeps the due days as they were unless the day was
          // changed by hand.
          startDate: plan != null && !_dateChanged ? plan.startDate : _date,
          note: _note,
        );
        // Asked once the sheet has closed.
        askForReminders = true;
        message = plan == null
            ? 'Takroriy toʻlov qoʻshildi'
            : 'Takroriy toʻlov oʻzgartirildi';
      } else if (_addingDue) {
        await catalog.db.addDuePayment(
          widget.plan!,
          widget.dueDay!,
          amount: amount,
          toAmount: toAmount,
          date: _date,
          note: _note,
          categoryId: categoryId,
        );
        message = 'Toʻlov qoʻshildi';
      } else {
        String? entryId = widget.entry?.id;
        String? recurringId;
        final frequency = _frequency;
        if (!_editing && frequency != null) {
          // This entry is the first payment of a new repeating payment.
          recurringId = await catalog.db.saveRecurring(
            type: _type,
            frequency: frequency,
            amount: amount!,
            accountId: _accountId!,
            categoryId: categoryId,
            toAccountId: toAccountId,
            toAmount: toAmount,
            startDate: _date,
            note: _note,
          );
          entryId = occurrenceId(recurringId, _date);
          // Asked once the sheet has closed.
          askForReminders = true;
        }
        final savedId = await catalog.db.saveEntry(
          id: entryId,
          recurringId: recurringId,
          type: _type,
          amount: amount!,
          accountId: _accountId!,
          categoryId: categoryId,
          toAccountId: toAccountId,
          toAmount: toAmount,
          date: _date,
          note: _note,
        );
        final chequeKey = _chequeKey;
        if (chequeKey != null) {
          await catalog.db.markChequeSaved(chequeKey);
          if (sync != null) unawaited(sync.markCheque(chequeKey));
        }
        if (!_editing) await widget.onSaved?.call(savedId);
        message = _editing
            ? 'Oʻzgartirildi'
            : recurringId != null
            ? 'Saqlandi. Keyingi safar eslatamiz.'
            : 'Saqlandi';
      }
      if (askForReminders) unawaited(DebtReminders.instance.askPermission());
      if (mounted) Navigator.pop(context, message);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _problem = 'Saqlab boʻlmadi. Qaytadan urining.';
      });
    }
  }

  Future<void> _delete() async {
    if (_editingPlan) return _stopPlan();
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Amal oʻchirilsinmi?'),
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
    Navigator.pop(context);
    if (mounted) await deleteEntryWithUndo(context, widget.entry!);
  }

  Future<void> _stopPlan() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Takroriy toʻlov toʻxtatilsinmi?'),
        content: const Text('Avval qoʻshilgan amallar oʻz joyida qoladi.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Yoʻq'),
          ),
          FilledButton(
            key: const Key('recurring-stop-yes'),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Toʻxtatish'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    await Catalog.of(context).db.deleteRecurring(widget.plan!.id);
    if (mounted) Navigator.pop(context, 'Takroriy toʻlov toʻxtatildi');
  }

  Future<void> _skipDue() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Bu safar oʻtkazib yuborilsinmi?'),
        content: const Text(
          'Pul harakatlanmaydi. Keyingi toʻlov odatdagidek eslatiladi.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Yoʻq'),
          ),
          FilledButton(
            key: const Key('due-skip-yes'),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Oʻtkazib yuborish'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    await Catalog.of(
      context,
    ).db.skipDuePayment(widget.plan!, widget.dueDay!);
    if (mounted) Navigator.pop(context, 'Bu safar oʻtkazib yuborildi');
  }

  String _dateLabel() {
    if (_planMode) return 'Keyingi toʻlov: ${_longDay(_date)}';
    final today = dayOf(DateTime.now());
    if (_date == today) return 'Bugun';
    if (_date == today.subtract(const Duration(days: 1))) return 'Kecha';
    return _longDay(_date);
  }

  static String _longDay(DateTime d) => DateFormat(
    d.year == DateTime.now().year ? 'd-MMMM' : 'd-MMMM y',
    'uz',
  ).format(d);

  String get _title {
    if (_addingDue) return 'Toʻlovni qoʻshish';
    if (_editingPlan) return 'Takroriy toʻlov';
    if (_planMode) return 'Yangi takroriy toʻlov';
    return _editing ? 'Amalni oʻzgartirish' : 'Yangi amal';
  }

  @override
  Widget build(BuildContext context) {
    final catalog = Catalog.of(context);
    final scheme = Theme.of(context).colorScheme;
    final from = _currencyOfAccount(catalog, _accountId);
    final to = _currencyOfAccount(catalog, _toAccountId);
    final needsTo = _needsToAmount(catalog);
    final activeCurrency = _field == _Field.toAmount ? to : from;
    final accent = switch (_type) {
      EntryType.expense => scheme.onSurface,
      EntryType.income => scheme.primary,
      EntryType.transfer => scheme.tertiary,
      EntryType.debtOut || EntryType.debtIn => scheme.secondary,
    };

    // Scrolls on small screens, where the chips can take a second row.
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  _title,
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              // The Mini App scans with Telegram's own scanner (stage 2).
              if (!kIsWeb && !_editing && !_planMode && !_addingDue)
                IconButton(
                  key: const Key('entry-scan-cheque'),
                  tooltip: 'Chekni skanerlash',
                  icon: const Icon(Icons.qr_code_scanner_rounded),
                  onPressed: _scanCheque,
                ),
              if (_editing)
                IconButton(
                  key: const Key('entry-delete'),
                  tooltip: _editingPlan ? 'Toʻxtatish' : 'Oʻchirish',
                  icon: const Icon(Icons.delete_outline_rounded),
                  onPressed: _delete,
                ),
            ],
          ),
          if (_addingDue)
            Text(
              '${frequencyLabel(_frequency!)} · ${_longDay(widget.dueDay!)} '
              'uchun',
              key: const Key('due-subtitle'),
              style: TextStyle(color: scheme.onSurfaceVariant),
            ),
          const SizedBox(height: 8),
          SegmentedButton<EntryType>(
            segments: const [
              ButtonSegment(value: EntryType.expense, label: Text('Xarajat')),
              ButtonSegment(value: EntryType.income, label: Text('Daromad')),
              ButtonSegment(value: EntryType.transfer, label: Text('Oʻtkazma')),
            ],
            selected: {_type},
            showSelectedIcon: false,
            onSelectionChanged: _addingDue
                ? null
                : (s) => setState(() {
                    _type = s.first;
                    _field = _Field.amount;
                    if (_type == EntryType.transfer && _toAccountId == null) {
                      final other = addableAccounts(
                        context,
                        catalog,
                      ).where((a) => a.account.id != _accountId).toList();
                      if (other.isNotEmpty) {
                        _toAccountId = other.first.account.id;
                      }
                    }
                  }),
          ),
          const SizedBox(height: 12),
          _AmountDisplay(
            label: needsTo ? 'Chiqqan summa' : null,
            raw: _amount,
            currency: from,
            color: accent,
            active: _field == _Field.amount,
            onTap: () => setState(() => _field = _Field.amount),
          ),
          if (needsTo)
            _AmountDisplay(
              label: 'Tushgan summa',
              raw: _toAmount,
              currency: to,
              color: accent,
              active: _field == _Field.toAmount,
              onTap: () => setState(() => _field = _Field.toAmount),
            ),
          if (_chequeNote != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Text(
                _chequeNote!,
                key: const Key('entry-cheque-note'),
                textAlign: TextAlign.center,
                style: TextStyle(color: scheme.tertiary),
              ),
            ),
          const SizedBox(height: 8),
          if (_type != EntryType.transfer)
            _CategoryPicker(
              catalog: catalog,
              kind: _type,
              selectedId: _categoryIds[_type],
              onSelected: (id) => setState(() => _categoryIds[_type] = id),
            ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              ActionChip(
                key: const Key('entry-account'),
                materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                avatar: const Icon(Icons.account_balance_wallet_outlined),
                label: Text(
                  _type == EntryType.transfer
                      ? 'Qayerdan: ${catalog.account(_accountId ?? '')?.account.name ?? '—'}'
                      : catalog.account(_accountId ?? '')?.account.name ??
                            'Hisob',
                ),
                onPressed: _addingDue ? null : () => _pickAccount(to: false),
              ),
              if (_type == EntryType.transfer)
                ActionChip(
                  key: const Key('entry-to-account'),
                  materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  avatar: const Icon(Icons.arrow_forward_rounded),
                  label: Text(
                    'Qayerga: ${catalog.account(_toAccountId ?? '')?.account.name ?? '—'}',
                  ),
                  onPressed: _addingDue ? null : () => _pickAccount(to: true),
                ),
              ActionChip(
                key: const Key('entry-date'),
                materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                avatar: const Icon(Icons.calendar_today_rounded),
                label: Text(_dateLabel()),
                onPressed: _pickDate,
              ),
              if (_planMode || (!_editing && !_addingDue))
                ActionChip(
                  key: const Key('entry-repeat'),
                  materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  avatar: Icon(
                    Icons.event_repeat_rounded,
                    color: _frequency == null ? null : scheme.primary,
                  ),
                  label: Text(
                    _frequency == null
                        ? 'Takrorlanmaydi'
                        : frequencyLabel(_frequency!),
                  ),
                  onPressed: _pickFrequency,
                ),
              ActionChip(
                materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                avatar: const Icon(Icons.notes_rounded),
                label: Text(
                  _note.isEmpty ? 'Izoh' : _note,
                  overflow: TextOverflow.ellipsis,
                ),
                onPressed: _editNote,
              ),
            ],
          ),
          const SizedBox(height: 8),
          _Keypad(
            decimals: activeCurrency?.decimals ?? 0,
            onKey: (k) => _press(k, activeCurrency?.decimals ?? 0),
          ),
          if (_problem != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                _problem!,
                key: const Key('entry-problem'),
                textAlign: TextAlign.center,
                style: TextStyle(color: scheme.error),
              ),
            ),
          const SizedBox(height: 8),
          FilledButton(
            key: const Key('entry-save'),
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(52),
              textStyle: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w700,
              ),
            ),
            onPressed: _saving ? null : _save,
            child: Text(_addingDue ? 'Qoʻshish' : 'Saqlash'),
          ),
          if (_addingDue)
            TextButton(
              key: const Key('due-skip'),
              onPressed: _saving ? null : _skipDue,
              child: const Text('Bu safar oʻtkazib yuborish'),
            ),
        ],
      ),
    );
  }
}

class _AmountDisplay extends StatelessWidget {
  const _AmountDisplay({
    required this.raw,
    required this.currency,
    required this.color,
    required this.active,
    required this.onTap,
    this.label,
  });

  final String raw;
  final Currency? currency;
  final Color color;
  final bool active;
  final VoidCallback onTap;
  final String? label;

  /// Groups the whole part as it is typed, keeping a trailing comma.
  static String _grouped(String raw) {
    if (raw.isEmpty) return '0';
    final parts = raw.split(',');
    final digits = parts[0].isEmpty ? '0' : parts[0];
    final buf = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      if (i > 0 && (digits.length - i) % 3 == 0) buf.write('\u00A0');
      buf.write(digits[i]);
    }
    return parts.length > 1 ? '$buf,${parts[1]}' : buf.toString();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          border: label != null && active
              ? Border.all(color: scheme.primary, width: 1.5)
              : null,
        ),
        child: Column(
          children: [
            if (label != null)
              Text(label!, style: TextStyle(color: scheme.onSurfaceVariant)),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                '${_grouped(raw)} ${currency?.symbol ?? ''}',
                key: label == 'Tushgan summa'
                    ? const Key('entry-to-amount')
                    : const Key('entry-amount'),
                style: TextStyle(
                  fontSize: 40,
                  fontWeight: FontWeight.w800,
                  color: raw.isEmpty ? scheme.outline : color,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Main categories as chips; once one with subcategories is picked, its
/// subcategories show under it, and the main one alone stays a choice.
class _CategoryPicker extends StatelessWidget {
  const _CategoryPicker({
    required this.catalog,
    required this.kind,
    required this.selectedId,
    required this.onSelected,
  });

  final Catalog catalog;
  final EntryType kind;
  final String? selectedId;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    final mains = catalog.mainCategoriesFor(kind);
    if (mains.isEmpty) {
      return const Padding(
        padding: EdgeInsets.all(8),
        child: Text('Toifalar yoʻq. Menyudan “Toifalar” orqali qoʻshing.'),
      );
    }
    final mainId = catalog.mainCategoryId(selectedId);
    final main = catalog.category(mainId);
    final subs = mainId == null
        ? const <Category>[]
        : catalog.subcategoriesOf(mainId).where((c) => !c.hidden).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Every category is shown in full. Compact chips keep the grid short;
        // on small screens the whole sheet scrolls instead of the grid.
        Wrap(
          key: const Key('entry-categories'),
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final c in mains)
              ChoiceChip(
                avatar: Icon(categoryIcon(c.icon), color: Color(c.color)),
                label: Text(c.name),
                selected: c.id == mainId,
                showCheckmark: false,
                visualDensity: VisualDensity.compact,
                materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                onSelected: (_) => onSelected(c.id),
              ),
          ],
        ),
        if (main != null && subs.isNotEmpty) ...[
          const SizedBox(height: 6),
          // Sized by its chips, so a large text size never cuts them off.
          SingleChildScrollView(
            key: const Key('entry-subcategories'),
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: ChoiceChip(
                    label: const Text('Umumiy'),
                    selected: selectedId == main.id,
                    showCheckmark: false,
                    visualDensity: VisualDensity.compact,
                    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    onSelected: (_) => onSelected(main.id),
                  ),
                ),
                for (final c in subs)
                  Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: ChoiceChip(
                      avatar: Icon(
                        Icons.subdirectory_arrow_right_rounded,
                        color: Color(c.color),
                        size: 18,
                      ),
                      label: Text(c.name),
                      selected: c.id == selectedId,
                      showCheckmark: false,
                      visualDensity: VisualDensity.compact,
                      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      onSelected: (_) => onSelected(c.id),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _Keypad extends StatelessWidget {
  const _Keypad({required this.decimals, required this.onKey});

  final int decimals;
  final ValueChanged<String> onKey;

  @override
  Widget build(BuildContext context) {
    final keys = [
      '1',
      '2',
      '3',
      '4',
      '5',
      '6',
      '7',
      '8',
      '9',
      decimals > 0 ? ',' : '000',
      '0',
      '⌫',
    ];
    return GridView.count(
      crossAxisCount: 3,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      childAspectRatio: 2.6,
      mainAxisSpacing: 6,
      crossAxisSpacing: 6,
      children: [
        for (final k in keys)
          FilledButton.tonal(
            key: Key('key-$k'),
            style: FilledButton.styleFrom(
              padding: EdgeInsets.zero,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              textStyle: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w600,
              ),
            ),
            onPressed: () {
              if (k == '000') {
                for (var i = 0; i < 3; i++) {
                  onKey('0');
                }
              } else {
                onKey(k);
              }
            },
            child: k == '⌫' ? const Icon(Icons.backspace_outlined) : Text(k),
          ),
      ],
    );
  }
}
