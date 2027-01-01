// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../cheque/cheque.dart';
import '../cheque/cheque_screen.dart';
import '../data/database.dart';
import '../money.dart';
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
    ),
  );
  if (saved != null && context.mounted) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(saved)));
  }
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
  });

  final Entry? entry;
  final EntryType initialType;

  /// For a new transfer: the receiving account, such as a goal's.
  final String? initialToAccountId;
  final String? lastAccountId;
  final Map<EntryType, String?> lastCategoryIds;

  /// A scanned cheque to fill the new entry from.
  final ChequeOutcome? cheque;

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

  bool get _editing => widget.entry != null;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    final catalog = Catalog.of(context);
    final e = widget.entry;
    if (e != null) {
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
      final accounts = addableAccounts(context, catalog);
      final last = widget.lastAccountId;
      final to = widget.initialToAccountId;
      final from = accounts.where((a) => a.account.id != to).toList();
      _accountId = from.any((a) => a.account.id == last)
          ? last
          : (from.isEmpty ? null : from.first.account.id);
      if (to != null && _type == EntryType.transfer) _toAccountId = to;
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
    final before = await catalog.db.chequeSavedBefore(outcome.qr.key);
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
        if (store != null && _note.isEmpty) _note = store;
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
    if (picked != null) setState(() => _date = dayOf(picked));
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
      await catalog.db.saveEntry(
        id: widget.entry?.id,
        type: _type,
        amount: amount!,
        accountId: _accountId!,
        categoryId: _type == EntryType.transfer ? null : _categoryIds[_type],
        toAccountId: _type == EntryType.transfer ? _toAccountId : null,
        toAmount: toAmount,
        date: _date,
        note: _note,
      );
      final chequeKey = _chequeKey;
      if (chequeKey != null) await catalog.db.markChequeSaved(chequeKey);
      if (mounted) {
        Navigator.pop(context, _editing ? 'Oʻzgartirildi' : 'Saqlandi');
      }
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _problem = 'Saqlab boʻlmadi. Qaytadan urining.';
      });
    }
  }

  Future<void> _delete() async {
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

  String _dateLabel() {
    final today = dayOf(DateTime.now());
    if (_date == today) return 'Bugun';
    if (_date == today.subtract(const Duration(days: 1))) return 'Kecha';
    return DateFormat(
      _date.year == today.year ? 'd-MMMM' : 'd-MMMM y',
      'uz',
    ).format(_date);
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

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  _editing ? 'Amalni oʻzgartirish' : 'Yangi amal',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              if (!_editing)
                IconButton(
                  key: const Key('entry-scan-cheque'),
                  tooltip: 'Chekni skanerlash',
                  icon: const Icon(Icons.qr_code_scanner_rounded),
                  onPressed: _scanCheque,
                ),
              if (_editing)
                IconButton(
                  tooltip: 'Oʻchirish',
                  icon: const Icon(Icons.delete_outline_rounded),
                  onPressed: _delete,
                ),
            ],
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
            onSelectionChanged: (s) => setState(() {
              _type = s.first;
              _field = _Field.amount;
              if (_type == EntryType.transfer && _toAccountId == null) {
                final other = addableAccounts(
                  context,
                  catalog,
                ).where((a) => a.account.id != _accountId).toList();
                if (other.isNotEmpty) _toAccountId = other.first.account.id;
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
                avatar: const Icon(Icons.account_balance_wallet_outlined),
                label: Text(
                  _type == EntryType.transfer
                      ? 'Qayerdan: ${catalog.account(_accountId ?? '')?.account.name ?? '—'}'
                      : catalog.account(_accountId ?? '')?.account.name ??
                            'Hisob',
                ),
                onPressed: () => _pickAccount(to: false),
              ),
              if (_type == EntryType.transfer)
                ActionChip(
                  key: const Key('entry-to-account'),
                  avatar: const Icon(Icons.arrow_forward_rounded),
                  label: Text(
                    'Qayerga: ${catalog.account(_toAccountId ?? '')?.account.name ?? '—'}',
                  ),
                  onPressed: () => _pickAccount(to: true),
                ),
              ActionChip(
                avatar: const Icon(Icons.calendar_today_rounded),
                label: Text(_dateLabel()),
                onPressed: _pickDate,
              ),
              ActionChip(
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
            child: const Text('Saqlash'),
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
        ConstrainedBox(
          constraints: BoxConstraints(maxHeight: subs.isEmpty ? 132 : 92),
          child: SingleChildScrollView(
            child: Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final c in mains)
                  ChoiceChip(
                    avatar: Icon(categoryIcon(c.icon), color: Color(c.color)),
                    label: Text(c.name),
                    selected: c.id == mainId,
                    showCheckmark: false,
                    onSelected: (_) => onSelected(c.id),
                  ),
              ],
            ),
          ),
        ),
        if (main != null && subs.isNotEmpty) ...[
          const SizedBox(height: 6),
          SizedBox(
            height: 40,
            child: ListView(
              key: const Key('entry-subcategories'),
              scrollDirection: Axis.horizontal,
              children: [
                Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: ChoiceChip(
                    label: const Text('Umumiy'),
                    selected: selectedId == main.id,
                    showCheckmark: false,
                    visualDensity: VisualDensity.compact,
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
