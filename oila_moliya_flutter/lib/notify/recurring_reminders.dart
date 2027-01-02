// ignore: deprecated_member_use
import 'package:flutter/widgets.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

import '../data/database.dart';
import '../data/recurring_math.dart';
import '../money.dart';
import '../sync/sync_service.dart';
import '../ui/catalog.dart';
import '../ui/recurring_screen.dart';
import 'debt_reminders.dart';

/// How many coming due days of each repeating payment get a reminder, so
/// they keep coming for a while even if the app is not opened.
const _daysAhead = 3;

/// Phone notifications at 9:00 on the day a repeating payment is due. Only
/// the person who set the payment up gets them. Set on the phone itself and
/// set again whenever the payments change.
class RecurringReminders {
  RecurringReminders._();

  static final instance = RecurringReminders._();

  static const _payloadPrefix = 'recurring:';

  final _plugin = FlutterLocalNotificationsPlugin();
  bool _ready = false;

  Future<void> _init() async {
    if (_ready) return;
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('ic_launcher_foreground'),
      ),
    );
    _ready = true;
  }

  static const _details = NotificationDetails(
    android: AndroidNotificationDetails(
      'recurring_due',
      'Takroriy toʻlovlar',
      channelDescription: 'Takroriy toʻlov kuni kelganda eslatadi',
      importance: Importance.high,
      priority: Priority.high,
    ),
  );

  /// The reminders to set: each coming due day of the payments in [plans]
  /// for which [remindsMe] holds, as (id, time, title, body).
  static List<ReminderPlan> plan(
    List<RecurringStatus> plans,
    bool Function(RecurringStatus) remindsMe,
    String Function(RecurringStatus) line,
    DateTime now,
  ) {
    final out = <ReminderPlan>[];
    for (final r in plans) {
      if (!remindsMe(r)) continue;
      final start = dayOf(r.plan.startDate);
      var added = 0;
      for (var n = 0; n < 600 && added < _daysAhead; n++) {
        final d = occurrenceDate(start, r.frequency, n);
        final at = DateTime(d.year, d.month, d.day, debtReminderHour);
        if (!at.isAfter(now)) continue;
        final id = occurrenceId(r.plan.id, d);
        // Today's payment, when already added or skipped.
        if (!d.isAfter(dayOf(now)) && !r.due.contains(d)) continue;
        out.add(
          ReminderPlan(
            notificationId: DebtReminders.notificationId(id),
            at: at,
            title: 'Bugun toʻlov kuni',
            body: line(r),
            payload: '$_payloadPrefix$id',
          ),
        );
        added++;
      }
    }
    return out;
  }

  Future<void> reschedule(List<ReminderPlan> reminders) async {
    if (!DebtReminders.enabled) return;
    try {
      await _init();
      for (final p in await _plugin.pendingNotificationRequests()) {
        if (p.payload?.startsWith(_payloadPrefix) ?? false) {
          await _plugin.cancel(id: p.id);
        }
      }
      for (final r in reminders) {
        await _plugin.zonedSchedule(
          id: r.notificationId,
          scheduledDate: tz.TZDateTime.from(r.at, tz.UTC),
          notificationDetails: _details,
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          title: r.title,
          body: r.body,
          payload: r.payload,
        );
      }
    } on Object {
      // A phone that refuses alarms still has the banner on Home.
    }
  }
}

/// One reminder to set.
class ReminderPlan {
  const ReminderPlan({
    required this.notificationId,
    required this.at,
    required this.title,
    required this.body,
    required this.payload,
  });

  final int notificationId;
  final DateTime at;
  final String title;
  final String body;
  final String payload;
}

/// Sets the repeating-payment reminders again whenever the payments change.
class RecurringReminderScope extends StatefulWidget {
  const RecurringReminderScope({super.key, required this.child});

  final Widget child;

  @override
  State<RecurringReminderScope> createState() => _RecurringReminderScopeState();
}

class _RecurringReminderScopeState extends State<RecurringReminderScope> {
  String? _last;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final catalog = Catalog.of(context);
    final access = FamilyScope.of(context);
    String line(RecurringStatus r) {
      final c = catalog.currency(r.plan.currencyId);
      final money = c == null ? '' : formatMoney(r.plan.amount, c);
      return '${recurringName(catalog, r.plan)}: $money';
    }

    final reminders = RecurringReminders.plan(
      catalog.recurrings,
      (r) => !access.remindersInTelegram && access.remindsMe(r.plan),
      line,
      DateTime.now(),
    );
    final key = [
      for (final r in reminders)
        '${r.payload}:${r.at.millisecondsSinceEpoch}:${r.body}',
    ].join('|');
    if (key == _last) return;
    _last = key;
    RecurringReminders.instance.reschedule(reminders);
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
