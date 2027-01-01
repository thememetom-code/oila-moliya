import 'database.dart';

/// The id of the entry made for [planId]'s payment due on [due]: the same
/// on every phone, so a due payment is added once however many phones add
/// it, and a handled day is known everywhere.
String occurrenceId(String planId, DateTime due) {
  String two(int n) => n.toString().padLeft(2, '0');
  return '$planId@${due.year}-${two(due.month)}-${two(due.day)}';
}

int _daysInMonth(int year, int month) => DateTime(year, month + 1, 0).day;

/// The [n]th due day (0 = [start]) of a payment repeating [frequency].
/// Monthly and yearly payments keep [start]'s day of the month, or the
/// month's last day when it is shorter.
DateTime occurrenceDate(DateTime start, Frequency frequency, int n) {
  switch (frequency) {
    case Frequency.weekly:
      return DateTime(start.year, start.month, start.day + 7 * n);
    case Frequency.monthly:
      final first = DateTime(start.year, start.month + n);
      final day = start.day.clamp(1, _daysInMonth(first.year, first.month));
      return DateTime(first.year, first.month, day);
    case Frequency.yearly:
      final year = start.year + n;
      final day = start.day.clamp(1, _daysInMonth(year, start.month));
      return DateTime(year, start.month, day);
  }
}

/// How many due days are looked at, at most (about ten years of weeks).
const _maxOccurrences = 520;

/// A repeating payment with the due days not handled yet and the next one.
class RecurringStatus {
  const RecurringStatus({
    required this.plan,
    required this.due,
    required this.next,
  });

  final Recurring plan;

  /// Due days up to today not added or skipped yet, oldest first.
  final List<DateTime> due;

  /// The first due day after today.
  final DateTime next;

  Frequency get frequency => Frequency.values.byName(plan.frequency);
  EntryType get type => EntryType.values.byName(plan.type);
  bool get isDue => due.isNotEmpty;

  /// The day the next payment to handle falls on: the oldest one due, else
  /// the next one ahead.
  DateTime get upcoming => due.isEmpty ? next : due.first;
}

/// [plan]'s due days up to [today] that [handled] (ids of entries made from
/// repeating payments, deleted ones too) does not hold yet.
RecurringStatus recurringStatus(
  Recurring plan,
  Set<String> handled,
  DateTime today,
) {
  final day = dayOf(today);
  final frequency = Frequency.values.byName(plan.frequency);
  final start = dayOf(plan.startDate);
  final due = <DateTime>[];
  var next = start;
  for (var n = 0; n < _maxOccurrences; n++) {
    final d = occurrenceDate(start, frequency, n);
    if (d.isAfter(day)) {
      next = d;
      break;
    }
    if (!handled.contains(occurrenceId(plan.id, d))) due.add(d);
    next = occurrenceDate(start, frequency, n + 1);
  }
  return RecurringStatus(plan: plan, due: due, next: next);
}

/// Every plan's status, the ones due first, then by the next day.
List<RecurringStatus> recurringStatuses(
  List<Recurring> plans,
  Set<String> handled,
  DateTime today,
) {
  final out = [for (final p in plans) recurringStatus(p, handled, today)];
  out.sort((a, b) {
    if (a.isDue != b.isDue) return a.isDue ? -1 : 1;
    return a.upcoming.compareTo(b.upcoming);
  });
  return out;
}

/// "Har oy, 5-kuni" and the like.
String frequencyLabel(Frequency f) => switch (f) {
  Frequency.weekly => 'Har hafta',
  Frequency.monthly => 'Har oy',
  Frequency.yearly => 'Har yil',
};
