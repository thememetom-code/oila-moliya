import 'package:flutter/foundation.dart';
// ignore: deprecated_member_use
import 'package:flutter/widgets.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

import '../data/database.dart';
import '../data/debt_math.dart';
import '../money.dart';
import '../sync/sync_service.dart';
import '../ui/catalog.dart';

/// The hour of the due day when the phone shows a debt reminder.
const debtReminderHour = 9;

/// Phone notifications on the morning a debt is due to be paid back. Only
/// the person who wrote the debt down gets one. They are set on the phone
/// itself (no server or account), and set again whenever the debts change.
class DebtReminders {
  DebtReminders._();

  static final instance = DebtReminders._();

  /// Off in tests and anywhere but Android.
  static bool enabled =
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  /// Set in the phone test, where the system's question about
  /// notifications would cover the app.
  static bool askForPermission = true;

  static const _payloadPrefix = 'debt:';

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

  AndroidFlutterLocalNotificationsPlugin? get _android => _plugin
      .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin
      >();

  /// Asks once for leave to show notifications (Android 13 on).
  Future<void> askPermission() async {
    if (!enabled || !askForPermission) return;
    try {
      await _init();
      await _android?.requestNotificationsPermission();
    } on Object {
      // Reminders are a help, never a reason to stop.
    }
  }

  static const _details = NotificationDetails(
    android: AndroidNotificationDetails(
      'debt_due',
      'Qarz muddati',
      channelDescription: 'Qarz qaytarish kuni kelganda eslatadi',
      importance: Importance.high,
      priority: Priority.high,
    ),
  );

  /// Sets a reminder for each of [debts] that is open, has a due date still
  /// ahead, and was written by [myUserId]; removes the others.
  Future<void> reschedule(
    List<DebtStatus> debts,
    String myUserId,
    Currency? Function(String id) currencyById,
  ) async {
    if (!enabled) return;
    try {
      await _init();
      for (final p in await _plugin.pendingNotificationRequests()) {
        if (p.payload?.startsWith(_payloadPrefix) ?? false) {
          await _plugin.cancel(id: p.id);
        }
      }
      final now = DateTime.now();
      for (final d in debts) {
        final due = d.debt.dueDate;
        if (due == null || d.closed) continue;
        if (myUserId.isNotEmpty &&
            d.debt.createdBy.isNotEmpty &&
            d.debt.createdBy != myUserId) {
          continue;
        }
        final at = DateTime(due.year, due.month, due.day, debtReminderHour);
        if (!at.isAfter(now)) continue;
        final currency = currencyById(d.debt.currencyId);
        if (currency == null) continue;
        final left = formatMoney(d.left, currency);
        final name = d.debt.personName;
        await _plugin.zonedSchedule(
          id: notificationId(d.debt.id),
          scheduledDate: tz.TZDateTime.from(at, tz.UTC),
          notificationDetails: _details,
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          title: 'Bugun qarz qaytariladigan kun',
          body: d.direction == DebtDirection.lent
              ? 'Sizga qarzdor: $name, $left'
              : 'Sizning qarzingiz: $name, $left',
          payload: '$_payloadPrefix${d.debt.id}',
        );
      }
    } on Object {
      // A phone that refuses alarms still has the banner on Home.
    }
  }

  /// A steady number for a debt's reminder.
  static int notificationId(String debtId) {
    var h = 0;
    for (final c in debtId.codeUnits) {
      h = (h * 31 + c) & 0x3fffffff;
    }
    return h;
  }
}

/// Sets the debt reminders again whenever the debts change.
class DebtReminderScope extends StatefulWidget {
  const DebtReminderScope({super.key, required this.child});

  final Widget child;

  @override
  State<DebtReminderScope> createState() => _DebtReminderScopeState();
}

class _DebtReminderScopeState extends State<DebtReminderScope> {
  String? _last;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final catalog = Catalog.of(context);
    final access = FamilyScope.of(context);
    final me = access.myUserId;
    // A member who linked Telegram gets debt reminders from the bot.
    final debts = access.remindersInTelegram ? <DebtStatus>[] : catalog.debts;
    final key = [
      me,
      for (final d in debts)
        if (!d.closed && d.debt.dueDate != null)
          '${d.debt.id}:${d.debt.dueDate!.millisecondsSinceEpoch}:${d.left}'
              ':${d.debt.personName}',
    ].join('|');
    if (key == _last) return;
    _last = key;
    DebtReminders.instance.reschedule(debts, me, catalog.currency);
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
