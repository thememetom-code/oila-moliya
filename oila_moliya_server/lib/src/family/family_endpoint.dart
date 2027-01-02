import 'package:serverpod/serverpod.dart';

import '../generated/protocol.dart';
import 'family_service.dart';
import 'permissions.dart';

/// Making a family, joining one with a code, and the owner's settings for
/// each member.
class FamilyEndpoint extends Endpoint {
  @override
  bool get requireLogin => true;

  /// The caller's family, or null when they are not in one yet.
  Future<FamilyState?> mine(Session session) async {
    final me = await findMember(session, currentUser(session));
    if (me == null) return null;
    return buildState(session, await loadContext(session));
  }

  /// Makes a new family with the caller as owner.
  Future<FamilyState> create(
    Session session,
    String familyName,
    String displayName,
    String? mainCurrencyId,
  ) async {
    final userId = currentUser(session);
    return session.db.transaction((tx) async {
      if (await findMember(session, userId, transaction: tx) != null) {
        throw familyError('already_in_family', 'Siz allaqachon oiladasiz.');
      }
      var code = newInviteCode();
      while (await Family.db.findFirstRow(
            session,
            where: (f) => f.inviteCode.equals(code),
            transaction: tx,
          ) !=
          null) {
        code = newInviteCode();
      }
      final family = await Family.db.insertRow(
        session,
        Family(
          name: cleanName(familyName, 'Oilamiz'),
          ownerUserId: userId,
          inviteCode: code,
          mainCurrencyId: mainCurrencyId,
        ),
        transaction: tx,
      );
      await FamilyMember.db.insertRow(
        session,
        applyPreset(
          blankMember(
            familyId: family.id!,
            userId: userId,
            displayName: cleanName(displayName, 'Egasi'),
          ),
          'owner',
        ),
        transaction: tx,
      );
      return buildState(
        session,
        await loadContext(session, transaction: tx),
        transaction: tx,
      );
    });
  }

  /// Joins the family whose invite code is [code].
  Future<FamilyState> join(
    Session session,
    String code,
    String displayName,
  ) async {
    final userId = currentUser(session);
    return session.db.transaction((tx) async {
      if (await findMember(session, userId, transaction: tx) != null) {
        throw familyError('already_in_family', 'Siz allaqachon oiladasiz.');
      }
      final family = await Family.db.findFirstRow(
        session,
        where: (f) => f.inviteCode.equals(normalizeCode(code)),
        transaction: tx,
      );
      if (family == null) {
        throw familyError(
          'bad_code',
          'Bunday taklif kodi yoʻq. Kodni tekshirib qayta kiriting.',
        );
      }
      await FamilyMember.db.insertRow(
        session,
        applyPreset(
          blankMember(
            familyId: family.id!,
            userId: userId,
            displayName: cleanName(displayName, 'Aʼzo'),
          ),
          joinPreset,
        ),
        transaction: tx,
      );
      return buildState(
        session,
        await loadContext(session, transaction: tx),
        transaction: tx,
      );
    });
  }

  /// Makes a new invite code; the old one stops working.
  Future<FamilyState> renewInviteCode(Session session) async {
    final ctx = await loadContext(session);
    _requireManager(ctx);
    var code = newInviteCode();
    while (await Family.db.findFirstRow(
          session,
          where: (f) => f.inviteCode.equals(code),
        ) !=
        null) {
      code = newInviteCode();
    }
    await Family.db.updateRow(session, ctx.family.copyWith(inviteCode: code));
    return buildState(session, await loadContext(session));
  }

  /// Renames the family or changes the main currency.
  Future<FamilyState> updateFamily(
    Session session,
    String name,
    String? mainCurrencyId,
  ) async {
    final ctx = await loadContext(session);
    if (!ctx.canManageSetup) {
      throw familyError(
        'not_allowed',
        'Buni faqat oila sozlamalarini '
            'boshqaradigan aʼzo oʻzgartira oladi.',
      );
    }
    await Family.db.updateRow(
      session,
      ctx.family.copyWith(
        name: cleanName(name, ctx.family.name),
        mainCurrencyId: mainCurrencyId,
      ),
    );
    return buildState(session, await loadContext(session));
  }

  /// Changes a member's name, preset or switches. Giving a preset fills
  /// every switch from it; otherwise the switches are taken as sent and the
  /// member becomes "custom" if they differ from their preset.
  Future<FamilyState> updateMember(
    Session session,
    FamilyMember changes,
  ) async {
    final ctx = await loadContext(session);
    final target = await _targetMember(session, ctx, changes.id);
    final isSelfNameOnly = target.id == ctx.me.id;
    if (!ctx.canManageMembers && !isSelfNameOnly) {
      throw familyError(
        'not_allowed',
        'Aʼzolarni faqat oila egasi yoki '
            'admin boshqaradi.',
      );
    }
    var updated = target.copyWith(
      displayName: cleanName(changes.displayName, target.displayName),
    );
    final changesRights = ctx.canManageMembers && !isOwner(target);
    if (changesRights) {
      if (changes.preset == 'owner') {
        throw familyError('not_allowed', 'Oila egasi faqat bitta boʻladi.');
      }
      if (presetNames.contains(changes.preset) &&
          changes.preset != target.preset) {
        updated = applyPreset(updated, changes.preset);
      } else {
        final custom = updated.copyWith(
          seesAllAccounts: changes.seesAllAccounts,
          sharedAccountsLevel: Level.parse(changes.sharedAccountsLevel).name,
          canAddEntries: changes.canAddEntries,
          canEditOthers: changes.canEditOthers,
          canManageSetup: changes.canManageSetup,
          canManageMembers: changes.canManageMembers,
          canManageBudgets: changes.canManageBudgets,
          canSeeFullReport: changes.canSeeFullReport,
        );
        updated = custom.copyWith(preset: _presetOf(custom));
      }
    }
    updated = updated.copyWith(
      permissionsVersion: target.permissionsVersion + 1,
    );
    await FamilyMember.db.updateRow(session, updated);
    return buildState(session, await loadContext(session));
  }

  /// Sets what [memberId] may do with one account: none, view or add, or
  /// "default" to go back to what their preset gives.
  Future<FamilyState> setAccountAccess(
    Session session,
    int memberId,
    String accountId,
    String level,
  ) async {
    final ctx = await loadContext(session);
    _requireManager(ctx);
    final target = await _targetMember(session, ctx, memberId);
    if (isOwner(target)) {
      throw familyError('not_allowed', 'Oila egasi hamma hisoblarni koʻradi.');
    }
    await session.db.transaction((tx) async {
      await AccountAccess.db.deleteWhere(
        session,
        where: (a) =>
            a.memberId.equals(memberId) & a.accountId.equals(accountId),
        transaction: tx,
      );
      if (level != 'default') {
        await AccountAccess.db.insertRow(
          session,
          AccountAccess(
            familyId: ctx.family.id!,
            memberId: memberId,
            accountId: accountId,
            level: Level.parse(level).name,
          ),
          transaction: tx,
        );
      }
      await FamilyMember.db.updateRow(
        session,
        target.copyWith(permissionsVersion: target.permissionsVersion + 1),
        transaction: tx,
      );
    });
    return buildState(session, await loadContext(session));
  }

  /// Takes a member out of the family. Their entries stay.
  Future<FamilyState> removeMember(Session session, int memberId) async {
    final ctx = await loadContext(session);
    _requireManager(ctx);
    final target = await _targetMember(session, ctx, memberId);
    if (isOwner(target) || target.id == ctx.me.id) {
      throw familyError('not_allowed', 'Bu aʼzoni olib tashlab boʻlmaydi.');
    }
    await session.db.transaction((tx) async {
      await AccountAccess.db.deleteWhere(
        session,
        where: (a) => a.memberId.equals(memberId),
        transaction: tx,
      );
      await FamilyMember.db.deleteRow(session, target, transaction: tx);
      await TelegramLink.db.deleteWhere(
        session,
        where: (l) => l.userId.equals(target.userId),
        transaction: tx,
      );
    });
    return buildState(session, await loadContext(session));
  }

  /// Leaves the family. The owner cannot leave.
  Future<void> leave(Session session) async {
    final ctx = await loadContext(session);
    if (isOwner(ctx.me)) {
      throw familyError('not_allowed', 'Oila egasi oiladan chiqa olmaydi.');
    }
    await session.db.transaction((tx) async {
      await AccountAccess.db.deleteWhere(
        session,
        where: (a) => a.memberId.equals(ctx.me.id!),
        transaction: tx,
      );
      await FamilyMember.db.deleteRow(session, ctx.me, transaction: tx);
      await TelegramLink.db.deleteWhere(
        session,
        where: (l) => l.userId.equals(ctx.me.userId),
        transaction: tx,
      );
    });
  }

  void _requireManager(MemberContext ctx) {
    if (!ctx.canManageMembers) {
      throw familyError(
        'not_allowed',
        'Aʼzolarni faqat oila egasi yoki '
            'admin boshqaradi.',
      );
    }
  }

  Future<FamilyMember> _targetMember(
    Session session,
    MemberContext ctx,
    int? memberId,
  ) async {
    final target = memberId == null
        ? null
        : await FamilyMember.db.findById(session, memberId);
    if (target == null || target.familyId != ctx.family.id) {
      throw familyError('no_member', 'Bunday aʼzo topilmadi.');
    }
    return target;
  }

  /// The preset whose switches [m] has, or "custom".
  String _presetOf(FamilyMember m) {
    for (final p in presetNames) {
      if (_sameSwitches(applyPreset(m, p), m)) return p;
    }
    return 'custom';
  }

  bool _sameSwitches(FamilyMember a, FamilyMember b) =>
      a.seesAllAccounts == b.seesAllAccounts &&
      a.sharedAccountsLevel == b.sharedAccountsLevel &&
      a.canAddEntries == b.canAddEntries &&
      a.canEditOthers == b.canEditOthers &&
      a.canManageSetup == b.canManageSetup &&
      a.canManageMembers == b.canManageMembers &&
      a.canManageBudgets == b.canManageBudgets &&
      a.canSeeFullReport == b.canSeeFullReport;
}
