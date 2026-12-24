import 'database.dart';
import 'rates.dart';

/// Income or spending added up for one month, category, currency and
/// member: from the entries on the phone, or from the server's totals.
class ReportRow {
  const ReportRow({
    required this.month,
    required this.type,
    required this.categoryId,
    required this.currencyId,
    required this.createdBy,
    required this.amount,
  });

  /// "2026-12".
  final String month;
  final EntryType type;
  final String? categoryId;
  final String currencyId;
  final String createdBy;
  final int amount;
}

/// One month of the Hisobot tab, in the main currency.
class MonthReport {
  MonthReport(this.month);

  /// "2026-12".
  final String month;
  int income = 0;
  int expense = 0;

  /// Spending and income per category id (null when an entry has none).
  final expenseByCategory = <String?, int>{};
  final incomeByCategory = <String?, int>{};

  /// Spending and income per member (auth user id; '' when unknown).
  final expenseByMember = <String, int>{};
  final incomeByMember = <String, int>{};

  /// Money in currencies that have no rate at all, so it is not in the
  /// totals: currency id -> amount in its own smallest unit.
  final unconverted = <String, int>{};

  /// The rate used for each other currency that had money this month.
  final ratesUsed = <String, RateUse>{};

  int get net => income - expense;
  bool get isEmpty => income == 0 && expense == 0 && unconverted.isEmpty;
}

/// Adds [rows] up into one report per month of [months], turning other
/// currencies into the main one at each month's rate.
Map<String, MonthReport> buildReports({
  required Iterable<ReportRow> rows,
  required List<String> months,
  required RateBook rates,
}) {
  final out = {for (final m in months) m: MonthReport(m)};
  for (final r in rows) {
    final report = out[r.month];
    if (report == null || r.amount == 0) continue;
    if (r.type != EntryType.expense && r.type != EntryType.income) continue;
    final inMain = rates.toMain(r.amount, r.currencyId, r.month);
    if (inMain == null) {
      report.unconverted[r.currencyId] =
          (report.unconverted[r.currencyId] ?? 0) + r.amount;
      continue;
    }
    if (r.currencyId != rates.mainCurrencyId) {
      report.ratesUsed[r.currencyId] = rates.rateFor(r.currencyId, r.month)!;
    }
    void add<K>(Map<K, int> m, K k) => m[k] = (m[k] ?? 0) + inMain;
    if (r.type == EntryType.expense) {
      report.expense += inMain;
      add(report.expenseByCategory, r.categoryId);
      add(report.expenseByMember, r.createdBy);
    } else {
      report.income += inMain;
      add(report.incomeByCategory, r.categoryId);
      add(report.incomeByMember, r.createdBy);
    }
  }
  return out;
}

/// The [count] months ending with [last], oldest first, as "2026-12".
List<DateTime> monthsEnding(DateTime last, int count) => [
  for (var i = count - 1; i >= 0; i--) DateTime(last.year, last.month - i),
];

/// Rows for the phone's own entries from [months] (month starts), added up.
/// With [onlyBy], only the entries that person made; with [onlyUnsent], only
/// those the server does not have yet.
List<ReportRow> rowsFromEntries(
  Iterable<Entry> entries,
  List<DateTime> months, {
  String? onlyBy,
  bool onlyUnsent = false,
}) {
  if (months.isEmpty) return const [];
  final first = months.first;
  final end = DateTime(months.last.year, months.last.month + 1);
  final sums = <String, ReportRow>{};
  for (final e in entries) {
    if (e.deleted) continue;
    if (e.type != EntryType.expense.name && e.type != EntryType.income.name) {
      continue;
    }
    if (e.date.isBefore(first) || !e.date.isBefore(end)) continue;
    if (onlyBy != null && e.createdBy != onlyBy) continue;
    if (onlyUnsent && !e.dirty) continue;
    final month = monthKey(e.date);
    final key = [month, e.type, e.categoryId, e.currencyId, e.createdBy];
    final k = key.join('|');
    final had = sums[k];
    sums[k] = ReportRow(
      month: month,
      type: EntryType.values.byName(e.type),
      categoryId: e.categoryId,
      currencyId: e.currencyId,
      createdBy: e.createdBy,
      amount: (had?.amount ?? 0) + e.amount,
    );
  }
  return sums.values.toList();
}
