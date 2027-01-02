import 'dart:async';
import 'dart:convert';

// ignore: deprecated_member_use
import 'package:flutter/widgets.dart';
import 'package:drift/drift.dart' show TableUpdateQuery;
import 'package:oila_moliya_client/oila_moliya_client.dart';

import '../data/database.dart';
import '../data/report_math.dart';
import '../data/seed.dart';
import 'family_access.dart';

const _settingFamily = 'family_state';
const _settingSince = settingSyncSince;
const _settingVersion = 'sync_permissions_version';

enum SyncStatus { idle, syncing, offline }

/// Keeps the phone's records and the server's in step: sends what changed
/// on the phone, then fetches what changed on the server since the last
/// sync. Runs after each change, when the app comes back to the screen, and
/// every two minutes while it is open. With no internet, changes wait on
/// the phone and go out on the next sync.
class SyncService extends ChangeNotifier with WidgetsBindingObserver {
  SyncService(this.db, this.client);

  final AppDatabase db;
  final Client client;

  FamilyState? _state;
  FamilyState? get state => _state;
  late FamilyAccess access = FamilyAccess(null);

  SyncStatus status = SyncStatus.idle;
  DateTime? lastSync;

  /// Set when the server says this person is no longer in the family.
  bool removedFromFamily = false;

  bool _syncing = false;
  Timer? _debounce;
  Timer? _timer;
  StreamSubscription<Object?>? _changes;

  static const pushBatch = 200;

  /// Loads the family saved on the phone and starts syncing.
  Future<void> start() async {
    final saved = await db.getSetting(_settingFamily);
    if (saved != null) {
      try {
        _setState(FamilyState.fromJson(jsonDecode(saved)));
      } on Object {
        _setState(null);
      }
    }
    WidgetsBinding.instance.addObserver(this);
    _changes = db
        .tableUpdates(
          TableUpdateQuery.onAllTables([
            db.currencies,
            db.accounts,
            db.categories,
            db.budgets,
            db.goals,
            db.debts,
            db.entries,
            db.shoppingItems,
            db.shoppingProducts,
            db.shoppingTemplates,
            db.shoppingTrips,
            db.shoppingGroupCategories,
          ]),
        )
        .listen((_) {
          if (!_syncing) _schedule();
        });
    _timer = Timer.periodic(const Duration(minutes: 2), (_) => sync());
    unawaited(sync());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) unawaited(sync());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _debounce?.cancel();
    _timer?.cancel();
    _changes?.cancel();
    super.dispose();
  }

  void _schedule() {
    _debounce?.cancel();
    _debounce = Timer(const Duration(seconds: 2), () => sync());
  }

  void _setState(FamilyState? s) {
    _state = s;
    access = FamilyAccess(s);
    notifyListeners();
  }

  Future<void> _saveState(FamilyState s) async {
    final json = jsonEncode(s.toJson());
    if (_state != null && json == jsonEncode(_state!.toJson())) return;
    await db.setSetting(_settingFamily, json);
    final main = s.mainCurrencyId;
    if (main != null && await db.getSetting(settingMainCurrency) != main) {
      await db.setSetting(settingMainCurrency, main);
    }
    _setState(s);
  }

  Future<int> _int(String key) async =>
      int.tryParse(await db.getSetting(key) ?? '') ?? 0;

  // ------------------------------------------------------------ the family

  /// The family the signed-in person is already in on the server (after a
  /// reinstall, or on a second phone), or null.
  Future<FamilyState?> findExisting() => client.family.mine();

  /// Makes a family with this phone's records in it. Nothing on the phone
  /// is removed: it is all sent to the server as the family's.
  Future<void> create(String familyName, String yourName) async {
    if ((await db.select(db.currencies).get()).isEmpty) {
      await insertStartingData(db);
    }
    final main = await db.getSetting(settingMainCurrency);
    final s = await client.family.create(familyName, yourName, main);
    await _attach(s);
  }

  /// Joins a family with its invite code. The phone's own records are
  /// removed first; the family's come from the server.
  Future<void> join(String code, String yourName) async {
    final s = await client.family.join(code, yourName);
    await db.wipeAll();
    await _attach(s);
  }

  /// Uses the family the person is already in, after emptying the phone.
  Future<void> attachExisting(FamilyState s) async {
    await db.wipeAll();
    await _attach(s);
  }

  Future<void> _attach(FamilyState s) async {
    removedFromFamily = false;
    await db.setSetting(_settingSince, '0');
    await db.setSetting(_settingVersion, '${s.me.permissionsVersion}');
    await _saveState(s);
    await sync();
  }

  /// Runs [call] on the server and saves the family it returns.
  Future<void> change(Future<FamilyState> Function(EndpointFamily f) call) =>
      call(client.family).then(_saveState).then((_) => sync());

  /// Sends what is waiting, then empties the phone, for signing out. Returns
  /// false (and keeps everything) when changes could not be sent.
  Future<bool> prepareSignOut() async {
    if (_state != null) {
      await sync();
      if ((await db.dirtyRecords(limit: 1)).isNotEmpty) return false;
    }
    await _forget();
    return true;
  }

  /// Leaves the family and empties the phone.
  Future<void> leave() async {
    await client.family.leave();
    await _forget();
  }

  Future<void> _forget() async {
    await db.wipeAll();
    _setState(null);
  }

  // ------------------------------------------------------------- cheques

  /// Whether someone in the family already entered cheque [key], in the
  /// app or in the Telegram bot. False when the server cannot be asked.
  Future<bool> chequeSeen(String key) async {
    if (_state == null) return false;
    try {
      return await client.cheque.seen(key).timeout(const Duration(seconds: 4));
    } on Object {
      return false;
    }
  }

  /// Tells the family's other phones and the bot that cheque [key] is in.
  Future<void> markCheque(String key) async {
    if (_state == null) return;
    try {
      await client.cheque.mark(key).timeout(const Duration(seconds: 8));
    } on Object {
      // Only the warning for a second scan is lost.
    }
  }

  // ------------------------------------------------------------------ sync

  /// Sends the phone's changes and fetches the server's. Safe to call at any
  /// time; does nothing when a sync is already running.
  Future<void> sync() async {
    if (_syncing || _state == null) return;
    _syncing = true;
    status = SyncStatus.syncing;
    notifyListeners();
    try {
      var refetchAll = false;
      while (true) {
        final batch = await db.dirtyRecords(limit: pushBatch);
        if (batch.isEmpty) break;
        final result = await client.sync.push([
          for (final c in batch)
            SyncChange(
              kind: c.kind,
              recordId: c.id,
              data: jsonEncode(c.data),
              deleted: c.deleted,
              updatedAt: c.updatedAt.toUtc(),
            ),
        ]);
        // Refused changes are dropped: the server's copy comes back below.
        await db.markSent(batch);
        if (result.rejected.isNotEmpty) refetchAll = true;
        if (batch.length < pushBatch) break;
      }
      var since = await _int(_settingSince);
      var version = refetchAll ? -1 : await _int(_settingVersion);
      // All pages are saved together, so an account never arrives without
      // its currency.
      final fetched = <RemoteRecord>[];
      while (true) {
        final r = await client.sync.pullWithDebts(since, version);
        await _saveState(r.state);
        if (r.resetRequired) {
          // What this person may see changed: fetch everything again.
          await db.dropSynced();
          fetched.clear();
          since = 0;
          version = r.state.me.permissionsVersion;
          await db.setSetting(_settingSince, '0');
          await db.setSetting(_settingVersion, '$version');
          continue;
        }
        for (final c in r.records) {
          fetched.add(
            RemoteRecord(
              kind: c.kind,
              id: c.recordId,
              data: jsonDecode(c.data) as Map<String, dynamic>,
              deleted: c.deleted,
              updatedAt: c.updatedAt,
              createdBy: c.createdBy,
            ),
          );
        }
        since = r.nextSince;
        if (!r.hasMore) break;
      }
      await db.applyRemote(fetched);
      await db.setSetting(_settingSince, '$since');
      status = SyncStatus.idle;
      lastSync = DateTime.now();
    } on FamilyException catch (e) {
      status = SyncStatus.idle;
      if (e.reason == 'not_in_family') {
        removedFromFamily = true;
        await _forget();
      }
    } on Object {
      // No internet or the server is away: try again later.
      status = SyncStatus.offline;
    } finally {
      _syncing = false;
      notifyListeners();
    }
    if (status == SyncStatus.idle &&
        _state != null &&
        (await db.dirtyRecords(limit: 1)).isNotEmpty) {
      _schedule();
    }
  }
}

extension BudgetTotals on SyncService {
  /// The whole family's expenses per category for the month that starts at
  /// [monthStart], as the server adds them up (it counts accounts this
  /// person may not open). The last answer is kept on the phone for when
  /// there is no internet. Entries this phone has not sent yet are not in
  /// it. Null when there is no family or no answer yet.
  Future<SpentByCategory?> familySpent(DateTime monthStart) async {
    if (state == null) return null;
    final end = DateTime(monthStart.year, monthStart.month + 1);
    final key = 'spent_${monthKey(monthStart)}';
    try {
      final rows = await client.budget.spent(
        monthStart.millisecondsSinceEpoch,
        end.millisecondsSinceEpoch,
      );
      final out = <String, Map<String, int>>{};
      for (final r in rows) {
        addSpent(out, r.categoryId, r.currencyId, r.amount);
      }
      await db.setSetting(key, jsonEncode(out));
      return out;
    } on Object {
      final saved = await db.getSetting(key);
      if (saved == null) return null;
      try {
        final json = jsonDecode(saved) as Map<String, dynamic>;
        return {
          for (final c in json.entries)
            c.key: {
              for (final v in (c.value as Map<String, dynamic>).entries)
                v.key: v.value as int,
            },
        };
      } on Object {
        return null;
      }
    }
  }
}

extension FamilyReport on SyncService {
  /// The whole family's income and spending for [months] (month starts,
  /// oldest first), added up per category, currency and member, for those
  /// allowed the full report. The last answer is kept on the phone for when
  /// there is no internet. Entries this phone has not sent yet are not in
  /// it. Null when there is no family or no answer yet.
  Future<List<ReportRow>?> familyReport(List<DateTime> months) async {
    if (state == null || months.isEmpty) return null;
    final keys = [for (final m in months) monthKey(m)];
    final key = 'report_${keys.first}_${keys.last}';
    final bounds = [
      for (final m in months) m.millisecondsSinceEpoch,
      DateTime(months.last.year, months.last.month + 1).millisecondsSinceEpoch,
    ];
    List<ReportRow> read(List<dynamic> rows) => [
      for (final r in rows.cast<Map<String, dynamic>>())
        ReportRow(
          month: keys[r['m'] as int],
          type: EntryType.values.byName(r['t'] as String),
          categoryId: r['c'] as String?,
          currencyId: r['k'] as String,
          createdBy: r['w'] as String,
          amount: r['a'] as int,
        ),
    ];
    try {
      final totals = await client.report.totals(bounds);
      final rows = [
        for (final t in totals)
          if (t.monthIndex >= 0 &&
              t.monthIndex < keys.length &&
              (t.type == 'expense' || t.type == 'income'))
            {
              'm': t.monthIndex,
              't': t.type,
              'c': t.categoryId,
              'k': t.currencyId,
              'w': t.createdBy,
              'a': t.amount,
            },
      ];
      await db.setSetting(key, jsonEncode(rows));
      return read(rows);
    } on Object {
      final saved = await db.getSetting(key);
      if (saved == null) return null;
      try {
        return read(jsonDecode(saved) as List<dynamic>);
      } on Object {
        return null;
      }
    }
  }
}

/// Gives every screen the sync service (null in tests, where there is no
/// server) and rebuilds them when the family changes.
class FamilyScope extends InheritedNotifier<SyncService> {
  const FamilyScope({
    super.key,
    required SyncService? sync,
    required super.child,
  }) : super(notifier: sync);

  static SyncService? syncOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<FamilyScope>()?.notifier;

  static FamilyAccess of(BuildContext context) =>
      syncOf(context)?.access ?? FamilyAccess(null);
}
