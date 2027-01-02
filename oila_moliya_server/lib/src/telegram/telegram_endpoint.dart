import 'package:serverpod/serverpod.dart';

import '../family/family_service.dart';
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
