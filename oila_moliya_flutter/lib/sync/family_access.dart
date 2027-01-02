import 'package:oila_moliya_client/oila_moliya_client.dart';

import '../data/database.dart';

/// What one member may do with one account.
enum Level {
  none,
  view,
  add;

  static Level parse(String? s) =>
      Level.values.firstWhere((l) => l.name == s, orElse: () => Level.none);
}

/// Names of the presets, in Uzbek.
String presetName(String preset) => switch (preset) {
  'owner' => 'Oila egasi',
  'admin' => 'Admin',
  'member' => 'Aʼzo',
  'child' => 'Bola',
  _ => 'Oʻzgacha',
};

/// What the signed-in member may see and do, worked out on the phone the
/// same way the server checks it. With no family (tests, or before the
/// family is set up) everything is allowed.
class FamilyAccess {
  FamilyAccess(this.state);

  final FamilyState? state;

  FamilyMember? get me => state?.me;
  bool get inFamily => state != null;
  bool get isOwner => me?.preset == 'owner';
  String get myUserId => me?.userId.toString() ?? '';

  bool get canManageSetup =>
      !inFamily || isOwner || (me?.canManageSetup ?? false);
  bool get canManageMembers =>
      !inFamily || isOwner || (me?.canManageMembers ?? false);
  bool get canEditOthers =>
      !inFamily || isOwner || (me?.canEditOthers ?? false);
  bool get canManageBudgets =>
      !inFamily || isOwner || (me?.canManageBudgets ?? false);

  /// May see the whole family's report; otherwise the Hisobot tab shows
  /// only the entries this person made.
  bool get canSeeFullReport =>
      !inFamily || isOwner || (me?.canSeeFullReport ?? false);

  /// Sees every account, so the phone has every entry and can add up the
  /// budget bars itself.
  bool get seesEverything =>
      !inFamily || isOwner || (me?.seesAllAccounts ?? false);

  /// More than one person, so entries show who made them.
  bool get isShared => (state?.members.length ?? 0) > 1;

  late final Map<String, Level> _overrides = {
    for (final a in state?.access ?? const <AccountAccess>[])
      if (a.memberId == me?.id) a.accountId: Level.parse(a.level),
  };

  /// [m]'s level on [account], from their switches and the access set by
  /// hand ([overrides], by account id).
  static Level levelOf(
    FamilyMember m,
    Account account,
    Map<String, Level> overrides,
  ) {
    Level level;
    final owner = account.ownerUserId;
    if (m.preset == 'owner' || m.seesAllAccounts) {
      level = Level.add;
    } else if (overrides.containsKey(account.id)) {
      level = overrides[account.id]!;
    } else if (owner == m.userId.toString()) {
      level = Level.add;
    } else if (owner == null || owner.isEmpty) {
      level = Level.parse(m.sharedAccountsLevel);
    } else {
      level = Level.none;
    }
    if (level == Level.add && !m.canAddEntries) level = Level.view;
    return level;
  }

  Level level(Account account) {
    final m = me;
    if (m == null) return Level.add;
    return levelOf(m, account, _overrides);
  }

  bool canAddTo(Account account) => level(account) == Level.add;

  /// Whether the signed-in member may change or delete [entry].
  bool canChange(Entry entry, Account? Function(String id) accountById) {
    if (!inFamily) return true;
    final mine = entry.createdBy == myUserId || entry.createdBy.isEmpty;
    if (!mine && !canEditOthers) return false;
    for (final id in [entry.accountId, ?entry.toAccountId]) {
      final a = accountById(id);
      if (a == null || !canAddTo(a)) return false;
    }
    return true;
  }

  /// Whether the signed-in member may change or stop [plan], a repeating
  /// payment: the same rule as for an entry.
  bool canChangeRecurring(
    Recurring plan,
    Account? Function(String id) accountById,
  ) {
    if (!inFamily) return true;
    final mine = plan.createdBy == myUserId || plan.createdBy.isEmpty;
    if (!mine && !canEditOthers) return false;
    return canAddToAll([plan.accountId, ?plan.toAccountId], accountById);
  }

  /// Whether the signed-in member may add (or skip) [plan]'s due payments:
  /// anyone who may add to its accounts.
  bool canAddDue(Recurring plan, Account? Function(String id) accountById) =>
      canAddToAll([plan.accountId, ?plan.toAccountId], accountById);

  bool canAddToAll(
    List<String> accountIds,
    Account? Function(String id) accountById,
  ) {
    for (final id in accountIds) {
      final a = accountById(id);
      if (a == null || !canAddTo(a)) return false;
    }
    return true;
  }

  /// Whether [plan]'s reminders show on this phone: only for the person who
  /// set it up.
  /// This member linked Telegram, so the bot sends their reminders and the
  /// phone sets none (they would come twice otherwise).
  bool get remindersInTelegram => state?.telegramLinked ?? false;

  bool remindsMe(Recurring plan) =>
      !inFamily || plan.createdBy.isEmpty || plan.createdBy == myUserId;

  /// Whether the signed-in member may change or delete [debt]: their own,
  /// or anyone's for the owner and Admins who may change others' records.
  bool canChangeDebt(Debt debt) {
    if (!inFamily) return true;
    final mine = debt.createdBy == myUserId || debt.createdBy.isEmpty;
    if (mine) return isOwner || (me?.canAddEntries ?? false);
    return seesEverything && canEditOthers;
  }

  FamilyMember? memberByUser(String userId) {
    for (final m in state?.members ?? const <FamilyMember>[]) {
      if (m.userId.toString() == userId) return m;
    }
    return null;
  }

  /// The name shown for whoever made a record.
  String? nameOf(String userId) {
    if (userId.isEmpty) return null;
    if (userId == myUserId) return 'Siz';
    return memberByUser(userId)?.displayName;
  }
}
