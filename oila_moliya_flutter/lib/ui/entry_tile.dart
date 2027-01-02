// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../data/database.dart';
import '../data/debt_math.dart';
import '../money.dart';
import '../sync/sync_service.dart';
import 'catalog.dart';
import 'debts_screen.dart';
import 'entry_sheet.dart';
import 'icons.dart';

/// Tiles swiped away, by key, until the list no longer holds them.
final _swipedAway = <String>{};

/// One entry in a list: tap to change it, swipe to delete it.
class EntryTile extends StatelessWidget {
  const EntryTile({
    super.key,
    required this.entry,
    this.showDate = false,
    this.inDebtScreen = false,
  });

  final Entry entry;
  final bool showDate;

  /// On a debt's own screen, a repayment can be swiped away there; elsewhere
  /// a debt's money is changed only from its screen.
  final bool inDebtScreen;

  @override
  Widget build(BuildContext context) {
    final catalog = Catalog.of(context);
    final scheme = Theme.of(context).colorScheme;
    final type = EntryType.values.byName(entry.type);
    final currency = catalog.currency(entry.currencyId);
    final account = catalog.account(entry.accountId)?.account;
    final category = catalog.category(entry.categoryId);

    final String title;
    final Widget badge;
    final String amountText;
    final Color amountColor;
    String subtitle;
    DebtStatus? debt;
    switch (type) {
      case EntryType.debtOut:
      case EntryType.debtIn:
        debt = catalog.debt(entry.debtId);
        final out = type == EntryType.debtOut;
        title = debtEntryTitle(entry, debt);
        badge = IconBadge(
          icon: Icons.handshake_rounded,
          color: out ? const Color(0xFFF29D38) : scheme.primary,
        );
        subtitle = account?.name ?? '—';
        amountText = currency == null
            ? ''
            : formatMoney(
                out ? -entry.amount : entry.amount,
                currency,
                withSign: true,
              );
        amountColor = out ? scheme.onSurface : scheme.primary;
      case EntryType.transfer:
        final to = catalog.account(entry.toAccountId ?? '')?.account;
        title = 'Oʻtkazma';
        badge = IconBadge(
          icon: Icons.swap_horiz_rounded,
          color: scheme.tertiary,
        );
        subtitle = '${account?.name ?? '—'} → ${to?.name ?? '—'}';
        amountText = currency == null
            ? ''
            : formatMoney(entry.amount, currency);
        amountColor = scheme.onSurfaceVariant;
      case EntryType.income:
      case EntryType.expense:
        title = category == null ? 'Toifasiz' : catalog.categoryLabel(category);
        badge = IconBadge(
          icon: categoryIcon(category?.icon ?? 'other'),
          color: Color(category?.color ?? 0xFF6B7A89),
        );
        subtitle = account?.name ?? '—';
        final sign = type == EntryType.income ? entry.amount : -entry.amount;
        amountText = currency == null
            ? ''
            : formatMoney(sign, currency, withSign: true);
        amountColor = type == EntryType.income
            ? scheme.primary
            : scheme.onSurface;
    }
    if (entry.note.isNotEmpty) subtitle = '$subtitle · ${entry.note}';
    if (entry.recurringId != null) subtitle = 'Takroriy · $subtitle';
    if (entry.source == 'telegram') subtitle = 'Telegram orqali · $subtitle';
    // In a family, each entry shows who made it.
    final access = FamilyScope.of(context);
    final who = access.isShared ? access.nameOf(entry.createdBy) : null;
    if (who != null) subtitle = '$who · $subtitle';
    final isDebt = type.isDebt;
    // Only a repayment, on its debt's screen, is swiped away on its own.
    final isRepayment =
        debt != null &&
        entry.type == AppDatabase.repaymentType(debt.direction).name;
    final canChange =
        (!isDebt || (inDebtScreen && isRepayment)) &&
        access.canChange(entry, (id) => catalog.account(id)?.account);
    if (showDate) {
      subtitle = '${DateFormat('d-MMM', 'uz').format(entry.date)} · $subtitle';
    }

    // An entry brought back with undo gets a fresh tile, since the old one
    // was swiped away.
    final tileKey = 'entry-${entry.id}-${restoreCount(entry.id)}';
    // A swiped-away tile leaves the list at once, even when the list is
    // built again before the delete has reached it.
    if (_swipedAway.contains(tileKey)) return const SizedBox.shrink();
    return Dismissible(
      key: ValueKey(tileKey),
      direction: canChange
          ? DismissDirection.endToStart
          : DismissDirection.none,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 24),
        color: scheme.errorContainer,
        child: Icon(
          Icons.delete_outline_rounded,
          color: scheme.onErrorContainer,
        ),
      ),
      onDismissed: (_) {
        _swipedAway.add(tileKey);
        deleteEntryWithUndo(context, entry);
      },
      child: ListTile(
        leading: badge,
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: Text(subtitle, maxLines: 1, overflow: TextOverflow.ellipsis),
        trailing: Text(
          amountText,
          style: TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: 15,
            color: amountColor,
          ),
        ),
        onTap: isDebt
            ? (inDebtScreen || entry.debtId == null
                  ? null
                  : () => catalog.debt(entry.debtId) == null
                        ? ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                'Bu qarzni uni yozgan kishi va adminlar '
                                'koʻradi.',
                              ),
                            ),
                          )
                        : openDebt(context, entry.debtId!))
            : () => showEntrySheet(context, entry: entry),
      ),
    );
  }
}
