import 'package:serverpod/serverpod.dart';

import '../family/family_service.dart';
import '../family/permissions.dart';
import '../generated/protocol.dart';
import 'telegram_bot.dart';

/// The app's Telegram screen: whether this person's Telegram is linked, a
/// fresh link code, and unlinking.
class TelegramEndpoint extends Endpoint {
  @override
  bool get requireLogin => true;

  Future<TelegramState> status(Session session) async =>
      _state(session, await _link(session));

  /// A one-use code for the bot, working for 10 minutes.
  Future<TelegramState> newLinkCode(Session session) async {
    final bot = TelegramBot.instance;
    if (bot == null) {
      throw familyError('bot_off', 'Telegram bot hali sozlanmagan.');
    }
    // Only a family member can link, so the bot always knows their family.
    await loadContext(session);
    final code = await bot.newCode(session, currentUser(session));
    return _state(
      session,
      await _link(session),
      code: code.code,
      codeExpiresAt: code.expiresAt,
    );
  }

  /// Unlinks this person's Telegram and tells the chat.
  Future<TelegramState> unlink(Session session) async {
    final link = await _link(session);
    if (link != null) {
      await TelegramLink.db.deleteRow(session, link);
      await TelegramBot.instance?.sayUnlinked(link.chatId);
    }
    return _state(session, null);
  }

  /// An Admin adds a family member who will use only the Telegram bot (no
  /// app sign-in), and gets the code to pass on to them. They start as a
  /// Child, like anyone who joins, and the Admin can change that.
  Future<TelegramState> addTelegramMember(
    Session session,
    String displayName,
  ) async {
    final bot = TelegramBot.instance;
    if (bot == null) {
      throw familyError('bot_off', 'Telegram bot hali sozlanmagan.');
    }
    final ctx = await loadContext(session);
    _requireManager(ctx);
    final member = await FamilyMember.db.insertRow(
      session,
      applyPreset(
        blankMember(
          familyId: ctx.family.id!,
          userId: const Uuid().v4obj(),
          displayName: cleanName(displayName, 'Aʼzo'),
        ),
        joinPreset,
      ).copyWith(telegramOnly: true),
    );
    final code = await bot.newCode(session, member.userId);
    return _state(
      session,
      null,
      code: code.code,
      codeExpiresAt: code.expiresAt,
    );
  }

  /// A fresh code for a Telegram-only member, and whether they are linked.
  Future<TelegramState> memberLinkCode(Session session, int memberId) async {
    final bot = TelegramBot.instance;
    if (bot == null) {
      throw familyError('bot_off', 'Telegram bot hali sozlanmagan.');
    }
    final ctx = await loadContext(session);
    _requireManager(ctx);
    final target = await FamilyMember.db.findById(session, memberId);
    if (target == null ||
        target.familyId != ctx.family.id ||
        !target.telegramOnly) {
      throw familyError('no_member', 'Bunday Telegram aʼzosi topilmadi.');
    }
    final link = await TelegramLink.db.findFirstRow(
      session,
      where: (l) => l.userId.equals(target.userId),
    );
    if (link != null) return _state(session, link);
    final code = await bot.newCode(session, target.userId);
    return _state(
      session,
      null,
      code: code.code,
      codeExpiresAt: code.expiresAt,
    );
  }

  void _requireManager(MemberContext ctx) {
    if (!ctx.canManageMembers) {
      throw familyError(
        'not_allowed',
        'Aʼzolarni faqat oila egasi yoki admin boshqaradi.',
      );
    }
  }

  Future<TelegramLink?> _link(Session session) => TelegramLink.db.findFirstRow(
    session,
    where: (l) => l.userId.equals(currentUser(session)),
  );

  TelegramState _state(
    Session session,
    TelegramLink? link, {
    String? code,
    DateTime? codeExpiresAt,
  }) {
    final bot = TelegramBot.instance;
    return TelegramState(
      botReady: bot != null && bot.username != null,
      botUsername: bot?.username,
      linked: link != null,
      telegramName: link?.telegramName,
      linkedAt: link?.linkedAt,
      code: code,
      codeExpiresAt: codeExpiresAt,
    );
  }
}
