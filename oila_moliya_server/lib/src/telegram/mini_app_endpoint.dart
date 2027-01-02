import 'package:serverpod/serverpod.dart';
import 'package:serverpod_auth_idp_server/core.dart';

import '../family/family_service.dart';
import '../generated/protocol.dart';
import 'mini_app.dart';

/// The Telegram Mini App's sign-in. Telegram signs who opened the app; the
/// person must have linked this Telegram account to the family (Menyu ›
/// Telegram › Ulash, or a Telegram-only member's code). The Mini App then
/// works as that family member, with the same roles as the app.
class MiniAppEndpoint extends Endpoint {
  /// Signs in the family member whose Telegram opened the Mini App.
  Future<AuthSuccess> signIn(Session session, String initData) async {
    final link = await linkFor(session, initData);
    final userId = link.userId;
    final member = await FamilyMember.db.findFirstRow(
      session,
      where: (m) => m.userId.equals(userId) & m.familyId.equals(link.familyId),
    );
    if (member == null) {
      throw familyError(
        'not_in_family',
        'Siz bu oilada emassiz. Telegram’ni ilovadan qayta ulang.',
      );
    }
    final authUser = await AuthUser.db.findById(session, userId);
    if (authUser == null) {
      if (!member.telegramOnly) {
        throw familyError('not_linked', 'Bu akkaunt topilmadi.');
      }
      // A Telegram-only member has no Google sign-in; the Mini App gives
      // them one of their own, under the id the family already knows.
      await AuthUser.db.insertRow(
        session,
        AuthUser(id: userId, scopeNames: const {}),
      );
    } else if (authUser.blocked) {
      throw familyError('not_linked', 'Bu akkaunt bloklangan.');
    }
    return AuthServices.instance.tokenManager.issueToken(
      session,
      authUserId: userId,
      method: 'telegram',
    );
  }

  /// True when the person signed in on this device is the one whose
  /// Telegram opened the Mini App now; false tells the app to sign in again.
  Future<bool> sameUser(Session session, String initData) async {
    final auth = session.authenticated;
    if (auth == null) return false;
    try {
      final link = await linkFor(session, initData);
      return link.userId == auth.authUserId;
    } on FamilyException {
      return false;
    }
  }
}

/// The family link of the Telegram account that opened the Mini App, after
/// checking Telegram's signature. Throws a [FamilyException] the app shows.
Future<TelegramLink> linkFor(Session session, String initData) async {
  final token = MiniApp.botToken;
  if (token == null || token.isEmpty) {
    throw familyError('bot_off', 'Telegram bot hali sozlanmagan.');
  }
  final opener = checkInitData(initData, token);
  if (opener == null) {
    throw familyError(
      'bad_telegram',
      'Telegram maʼlumoti tasdiqlanmadi. Ilovani bot orqali qayta oching.',
    );
  }
  final link = await TelegramLink.db.findFirstRow(
    session,
    where: (l) => l.telegramUserId.equals(opener.telegramUserId),
  );
  if (link == null) {
    throw familyError(
      'not_linked',
      'Bu Telegram akkaunti oilaga ulanmagan.',
    );
  }
  return link;
}
