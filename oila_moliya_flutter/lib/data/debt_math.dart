import 'database.dart';

/// Days before the due date when a debt starts to show as coming up.
const debtSoonDays = 3;

/// Where one debt stands: how much was paid back and what is left.
class DebtStatus {
  DebtStatus(this.debt, this.movements);

  final Debt debt;

  /// The entries that moved its money, oldest first.
  final List<Entry> movements;

  DebtDirection get direction => DebtDirection.values.byName(debt.direction);

  /// Paid back so far (money that came back for a lent debt, or went out
  /// for a borrowed one).
  late final int repaid = movements
      .where((e) => e.type == AppDatabase.repaymentType(direction).name)
      .fold(0, (sum, e) => sum + e.amount);

  int get left => debt.amount - repaid;
  bool get closed => left <= 0;

  /// Whether the money went through an account when the debt was made.
  bool get movedMoney =>
      movements.any((e) => e.type == AppDatabase.openingType(direction).name);

  /// Days from [today] to the due date (negative once it has passed); null
  /// with no due date or once paid back.
  int? daysLeft(DateTime today) {
    final due = debt.dueDate;
    if (due == null || closed) return null;
    return (dayOf(due).difference(dayOf(today)).inHours / 24).round();
  }

  bool isDue(DateTime today) => (daysLeft(today) ?? 1) <= 0;

  bool isSoon(DateTime today) {
    final d = daysLeft(today);
    return d != null && d > 0 && d <= debtSoonDays;
  }
}

/// Every debt with its movements; open debts first, by due date (overdue
/// first, those with no date after), then paid-back ones, newest first.
List<DebtStatus> debtStatuses(List<Debt> debts, List<Entry> debtEntries) {
  final byDebt = <String, List<Entry>>{};
  for (final e in debtEntries) {
    final id = e.debtId;
    if (id == null) continue;
    byDebt.putIfAbsent(id, () => []).add(e);
  }
  final list = [
    for (final d in debts) DebtStatus(d, byDebt[d.id] ?? const []),
  ];
  list.sort((a, b) {
    if (a.closed != b.closed) return a.closed ? 1 : -1;
    if (!a.closed) {
      final ad = a.debt.dueDate;
      final bd = b.debt.dueDate;
      if (ad != null && bd != null) {
        final c = ad.compareTo(bd);
        if (c != 0) return c;
      } else if (ad != null || bd != null) {
        return ad != null ? -1 : 1;
      }
    }
    return b.debt.date.compareTo(a.debt.date);
  });
  return list;
}

/// What is still owed, per currency id, for open debts in [direction].
Map<String, int> debtTotals(
  Iterable<DebtStatus> debts,
  DebtDirection direction,
) {
  final out = <String, int>{};
  for (final d in debts) {
    if (d.closed || d.direction != direction) continue;
    out[d.debt.currencyId] = (out[d.debt.currencyId] ?? 0) + d.left;
  }
  return out;
}
