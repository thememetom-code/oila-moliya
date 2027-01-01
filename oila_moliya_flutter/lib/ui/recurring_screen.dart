// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../data/database.dart';
import '../data/recurring_math.dart';
import '../money.dart';
import '../sync/sync_service.dart';
import 'catalog.dart';
import 'empty_state.dart';
import 'entry_sheet.dart';
import 'icons.dart';

String _day(DateTime d) => DateFormat(
  d.year == DateTime.now().year ? 'd-MMMM' : 'd-MMMM y',
  'uz',
).format(d);

/// The name a repeating payment goes by: its note, else its category, else
/// the accounts of a transfer.
String recurringName(Catalog catalog, Recurring plan) {
  if (plan.note.isNotEmpty) return plan.note;
  final category = catalog.category(plan.categoryId);
  if (category != null) return catalog.categoryLabel(category);
  final from = catalog.account(plan.accountId)?.account.name ?? '—';
  final to = catalog.account(plan.toAccountId ?? '')?.account.name ?? '—';
  return '$from → $to';
}

/// "bugun", "ertaga", "3 kun oʻtdi" or the day.
String dueWords(DateTime due, DateTime today) {
  final days = (dayOf(due).difference(dayOf(today)).inHours / 24).round();
  if (days == 0) return 'bugun';
  if (days == 1) return 'ertaga';
  if (days < 0) return '${-days} kun oʻtdi';
  return _day(due);
}

/// The menu's line under "Takroriy toʻlovlar".
String recurringMenuLine(Catalog catalog) {
  final all = catalog.recurrings;
  if (all.isEmpty) return 'Repetitor, ijara, internet: kuni kelganda eslatamiz';
  final due = all.where((r) => r.isDue).length;
  return '${all.length} ta takroriy toʻlov'
      '${due == 0 ? '' : ' · $due tasi kutmoqda'}';
}

void openRecurringScreen(BuildContext context) => Navigator.of(
  context,
).push(MaterialPageRoute<void>(builder: (_) => const RecurringScreen()));

/// Takroriy toʻlovlar: payments that repeat every week, month or year, with
/// the ones whose day has come on top, ready to add with one tap.
class RecurringScreen extends StatelessWidget {
  const RecurringScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final catalog = Catalog.of(context);
    final plans = catalog.recurrings;
    return Scaffold(
      appBar: AppBar(title: const Text('Takroriy toʻlovlar')),
      floatingActionButton: FloatingActionButton.extended(
        key: const Key('recurring-add'),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Qoʻshish'),
        onPressed: () => showRecurringSheet(context),
      ),
      body: plans.isEmpty
          ? const EmptyState(
              icon: Icons.event_repeat_rounded,
              title: 'Hali takroriy toʻlov yoʻq',
              message:
                  'Repetitor, ijara, internet kabi har oy (yoki har hafta, '
                  'har yil) takrorlanadigan toʻlovlarni bir marta kiriting. '
                  'Kuni kelganda eslatamiz, bir bosishda qoʻshasiz.',
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
              children: [
                Card(
                  clipBehavior: Clip.antiAlias,
                  child: Column(
                    children: [
                      for (final p in plans) RecurringTile(status: p),
                    ],
                  ),
                ),
              ],
            ),
    );
  }
}

/// One repeating payment: what, how often, when next, and a button to add
/// it once its day has come.
class RecurringTile extends StatelessWidget {
  const RecurringTile({super.key, required this.status});

  final RecurringStatus status;

  @override
  Widget build(BuildContext context) {
    final catalog = Catalog.of(context);
    final access = FamilyScope.of(context);
    final scheme = Theme.of(context).colorScheme;
    final plan = status.plan;
    final category = catalog.category(plan.categoryId);
    final currency = catalog.currency(plan.currencyId);
    final today = DateTime.now();
    final type = status.type;
    final color = type == EntryType.transfer
        ? scheme.tertiary
        : category == null
        ? scheme.primary
        : Color(category.color);
    final icon = type == EntryType.transfer
        ? Icons.swap_horiz_rounded
        : categoryIcon(category?.icon ?? 'other');
    final money = currency == null
        ? ''
        : formatMoney(
            type == EntryType.expense ? -plan.amount : plan.amount,
            currency,
            withSign: type != EntryType.transfer,
          );
    final String when;
    if (status.isDue) {
      final first = status.due.first;
      when = status.due.length == 1
          ? 'Toʻlov kuni: ${dueWords(first, today)}'
          : '${status.due.length} ta toʻlov kutmoqda · '
                '${dueWords(first, today)}';
    } else {
      when = 'Keyingisi: ${dueWords(status.next, today)}';
    }
    final by = access.isShared ? access.nameOf(plan.createdBy) : null;
    final canAdd = access.canAddDue(
      plan,
      (id) => catalog.account(id)?.account,
    );

    return ListTile(
      key: Key('recurring-${plan.id}'),
      leading: IconBadge(icon: icon, color: color),
      title: Text(recurringName(catalog, plan)),
      subtitle: Text(
        [
          frequencyLabel(status.frequency),
          when,
          ?by,
        ].join(' · '),
        style: status.isDue
            ? TextStyle(color: scheme.error, fontWeight: FontWeight.w600)
            : null,
      ),
      trailing: status.isDue && canAdd
          ? FilledButton(
              key: Key('recurring-pay-${plan.id}'),
              onPressed: () =>
                  showDuePaymentSheet(context, status, status.due.first),
              child: const Text('Qoʻshish'),
            )
          : Text(
              money,
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: type == EntryType.income ? scheme.primary : null,
              ),
            ),
      onTap: () => showRecurringSheet(context, plan: plan),
    );
  }
}

/// On Home: the person's own repeating payments whose day has come.
class RecurringDueBanner extends StatelessWidget {
  const RecurringDueBanner({super.key});

  @override
  Widget build(BuildContext context) {
    final catalog = Catalog.of(context);
    final access = FamilyScope.of(context);
    final scheme = Theme.of(context).colorScheme;
    final today = DateTime.now();
    final due = catalog.recurrings
        .where((r) => r.isDue && access.remindsMe(r.plan))
        .toList();
    if (due.isEmpty) return const SizedBox.shrink();
    String line(RecurringStatus r) {
      final c = catalog.currency(r.plan.currencyId);
      final money = c == null ? '' : formatMoney(r.plan.amount, c);
      return '${recurringName(catalog, r.plan)} · $money · '
          '${dueWords(r.due.first, today)}';
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Card(
        key: const Key('recurring-due-banner'),
        color: scheme.tertiaryContainer,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => due.length == 1 && due.first.due.length == 1
              ? showDuePaymentSheet(context, due.first, due.first.due.first)
              : openRecurringScreen(context),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.event_repeat_rounded,
                  color: scheme.onTertiaryContainer,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Toʻlov kuni keldi',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: scheme.onTertiaryContainer,
                        ),
                      ),
                      for (final r in due.take(3))
                        Text(
                          line(r),
                          style: TextStyle(color: scheme.onTertiaryContainer),
                        ),
                      if (due.length > 3)
                        Text(
                          'Yana ${due.length - 3} ta',
                          style: TextStyle(color: scheme.onTertiaryContainer),
                        ),
                      const SizedBox(height: 4),
                      Text(
                        'Toʻlagan boʻlsangiz, bosing va qoʻshing.',
                        style: TextStyle(
                          color: scheme.onTertiaryContainer,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(
                  Icons.chevron_right_rounded,
                  color: scheme.onTertiaryContainer,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
