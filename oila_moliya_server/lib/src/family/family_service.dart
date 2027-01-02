import 'dart:math';

import 'package:serverpod/serverpod.dart';
import 'package:serverpod_auth_idp_server/core.dart';

import '../generated/protocol.dart';
import 'permissions.dart';

/// The signed-in person's place in their family, loaded once per call.
class MemberContext {
  MemberContext(this.family, this.me, this.overrides);
  final Family family;
  final FamilyMember me;

  /// Account levels set by hand for [me], by account id.
  final Map<String, Level> overrides;

  bool get canManageMembers => isOwner(me) || me.canManageMembers;
  bool get canManageSetup => isOwner(me) || me.canManageSetup;
  bool get canManageBudgets => isOwner(me) || me.canManageBudgets;
  bool get canSeeFullReport => isOwner(me) || me.canSeeFullReport;
}

FamilyException familyError(String reason, String message) =>
    FamilyException(reason: reason, message: message);

UuidValue currentUser(Session session) {
  final auth = session.authenticated;
  if (auth == null) {
    throw familyError('not_signed_in', 'Avval tizimga kiring.');
  }
  return auth.authUserId;
}

Future<FamilyMember?> findMember(
  Session session,
  UuidValue userId, {
  Transaction? transaction,
}) => FamilyMember.db.findFirstRow(
  session,
  where: (m) => m.userId.equals(userId),
  transaction: transaction,
);

/// Loads the caller's family, or refuses when they are in none.
Future<MemberContext> loadContext(
  Session session, {
  Transaction? transaction,
}) => loadContextFor(session, currentUser(session), transaction: transaction);

/// Loads [userId]'s family, or refuses when they are in none. The Telegram
/// bot uses it for the member a Telegram account is linked to.
Future<MemberContext> loadContextFor(
  Session session,
  UuidValue userId, {
  Transaction? transaction,
}) async {
  final me = await findMember(session, userId, transaction: transaction);
  if (me == null) {
    throw familyError('not_in_family', 'Siz hali hech qaysi oilada emassiz.');
  }
  final family = await Family.db.findById(
    session,
    me.familyId,
    transaction: transaction,
  );
  if (family == null) {
    throw familyError('not_in_family', 'Oila topilmadi.');
  }
  final rows = await AccountAccess.db.find(
    session,
    where: (a) => a.memberId.equals(me.id!),
    transaction: transaction,
  );
  return MemberContext(family, me, {
    for (final r in rows) r.accountId: Level.parse(r.level),
  });
}

Future<FamilyState> buildState(
  Session session,
  MemberContext ctx, {
  Transaction? transaction,
}) async {
  final members = await FamilyMember.db.find(
    session,
    where: (m) => m.familyId.equals(ctx.family.id!),
    orderBy: (m) => m.joinedAt,
    transaction: transaction,
  );
  final access = await AccountAccess.db.find(
    session,
    where: (a) => ctx.canManageMembers
        ? a.familyId.equals(ctx.family.id!)
        : a.memberId.equals(ctx.me.id!),
    transaction: transaction,
  );
  final telegram = await TelegramLink.db.findFirstRow(
    session,
    where: (l) => l.userId.equals(ctx.me.userId),
    transaction: transaction,
  );
  return FamilyState(
    familyId: ctx.family.id!,
    name: ctx.family.name,
    mainCurrencyId: ctx.family.mainCurrencyId,
    ownerUserId: ctx.family.ownerUserId,
    inviteCode: ctx.canManageMembers ? ctx.family.inviteCode : null,
    me: ctx.me,
    members: members,
    access: access,
    telegramLinked: telegram != null && telegram.familyId == ctx.family.id,
  );
}

const _codeLetters = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
final _random = Random.secure();

String newInviteCode() => List.generate(
  6,
  (_) => _codeLetters[_random.nextInt(_codeLetters.length)],
).join();

/// Makes [code] easy to type: no spaces or dashes, upper case.
String normalizeCode(String code) =>
    code.toUpperCase().replaceAll(RegExp(r'[^A-Z0-9]'), '');

String cleanName(String name, String fallback) {
  final n = name.trim();
  if (n.isEmpty) return fallback;
  return n.length > 60 ? n.substring(0, 60) : n;
}

/// Raises the permissions version of every member of [familyId], so each
/// phone fetches what it may see again.
Future<void> bumpAllPermissions(
  Session session,
  int familyId, {
  Transaction? transaction,
}) async {
  final members = await FamilyMember.db.find(
    session,
    where: (m) => m.familyId.equals(familyId),
    transaction: transaction,
  );
  await FamilyMember.db.update(
    session,
    [
      for (final m in members)
        m.copyWith(permissionsVersion: m.permissionsVersion + 1),
    ],
    transaction: transaction,
  );
}
