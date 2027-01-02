import 'dart:async';
import 'dart:convert';

import 'package:serverpod/serverpod.dart';

import 'mini_app.dart';
import 'telegram_api.dart';
import 'telegram_bot.dart';

/// Where Telegram sends the bot's updates, on the server's own address.
const telegramWebhookPath = '/telegram/webhook';

/// Switches the bot on when the server has a bot token
/// (SERVERPOD_PASSWORD_telegramBotToken). Call before `pod.start()`.
void setUpTelegram(Serverpod pod) {
  final token = pod.getPassword('telegramBotToken')?.trim() ?? '';
  if (token.isEmpty) return;
  final bot = TelegramBot(HttpTelegramApi(token));
  TelegramBot.instance = bot;
  MiniApp.botToken = token;
  final secret = pod.getPassword('telegramWebhookSecret')?.trim();
  pod.server.addMiddleware(
    telegramWebhook(bot, secret, () => pod.createSession()),
  );
}

/// Learns the bot's name and tells Telegram where to send updates. Call
/// after `pod.start()`. Only a production server registers the webhook, so
/// a test or a computer never takes the bot's messages away from it.
Future<void> startTelegram(Serverpod pod) async {
  final bot = TelegramBot.instance;
  if (bot == null) return;
  final api = bot.api;
  for (var attempt = 0; attempt < 5 && bot.username == null; attempt++) {
    final me = await api.call('getMe');
    if (me is Map && me['username'] is String) {
      bot.username = me['username'] as String;
    } else {
      await Future<void>.delayed(Duration(seconds: 5 * (attempt + 1)));
    }
  }
  if (bot.username == null) {
    _log(pod, 'Telegram bot: getMe failed (${_err(api)})', LogLevel.error);
    return;
  }
  if (pod.runMode != ServerpodRunMode.production) return;
  final secret = pod.getPassword('telegramWebhookSecret')?.trim() ?? '';
  if (secret.length < 16) {
    _log(
      pod,
      'Telegram bot: no webhook secret, webhook not set',
      LogLevel.error,
    );
    return;
  }
  final server = pod.config.apiServer;
  final url =
      '${server.publicScheme}://${server.publicHost}$telegramWebhookPath';
  final ok = await api.call('setWebhook', {
    'url': url,
    'secret_token': secret,
    'allowed_updates': ['message', 'callback_query', 'my_chat_member'],
    'max_connections': 10,
  });
  await api.call('setMyCommands', {'commands': TelegramBot.commands});
  await api.call('setMyDescription', {
    'description':
        '«Oila moliyasi» ilovasining boti. Ilovada Menyu › Telegram › Ulash '
        'ni bosib, oilangiz hisobini shu yerdan yuriting.',
  });
  await api.call('setMyShortDescription', {
    'short_description': 'Oila moliyasi: xarajat va daromadlar Telegramda',
  });
  // The "Ilova" button in the bot chat opens the Mini App once its files
  // are on the server; the alert timer looks again every few minutes.
  final menu = MenuButton(api, miniAppUrl(pod));
  await menu.refresh();
  startAlerts(pod, bot, menu: menu);
  _log(
    pod,
    ok == true
        ? 'Telegram bot @${bot.username}: webhook set'
        : 'Telegram bot: setWebhook failed (${_err(api)})',
    ok == true ? LogLevel.info : LogLevel.error,
  );
}

/// How often the bot looks for reminders and alerts to send.
const alertInterval = Duration(minutes: 5);

Timer? _alertTimer;

/// Looks for due alerts every [alertInterval] (production only).
void startAlerts(Serverpod pod, TelegramBot bot, {MenuButton? menu}) {
  _alertTimer?.cancel();
  var running = false;
  Future<void> run() async {
    if (running) return;
    running = true;
    final session = await pod.createSession();
    try {
      await menu?.refresh();
      await bot.alerts.tick(session);
    } on Object catch (e) {
      session.log('Telegram alerts failed: $e', level: LogLevel.error);
    } finally {
      await session.close();
      running = false;
    }
  }

  _alertTimer = Timer.periodic(alertInterval, (_) => unawaited(run()));
  unawaited(run());
}

String _err(TelegramApi api) =>
    api is HttpTelegramApi ? (api.lastError ?? 'unknown') : 'unknown';

void _log(Serverpod pod, String message, LogLevel level) {
  unawaited(() async {
    final session = await pod.createSession();
    try {
      session.log(message, level: level);
    } finally {
      await session.close();
    }
  }());
}

/// Takes Telegram's POSTs to [telegramWebhookPath] before they reach the
/// endpoints. A request without the secret header is refused.
Middleware telegramWebhook(
  TelegramBot bot,
  String? secret,
  Future<Session> Function() newSession,
) {
  return (Handler next) {
    return (Request req) async {
      final status = await answerWebhook(
        bot: bot,
        secret: secret,
        newSession: newSession,
        path: req.url.path,
        isPost: req.method == Method.post,
        token: req.headers['x-telegram-bot-api-secret-token']?.firstOrNull,
        readBody: () => req.readAsString(maxLength: 256 * 1024),
      );
      return switch (status) {
        null => next(req),
        200 => Response.ok(),
        403 => Response.forbidden(),
        400 => Response.badRequest(),
        _ => Response.notFound(),
      };
    };
  };
}

/// The HTTP status the webhook answers a request with, after handling the
/// update in it; null when the request is not for the webhook.
Future<int?> answerWebhook({
  required TelegramBot bot,
  required String? secret,
  required Future<Session> Function() newSession,
  required String path,
  required bool isPost,
  required String? token,
  required Future<String> Function() readBody,
}) async {
  if (path != telegramWebhookPath) return null;
  if (!isPost) return 404;
  if (secret == null ||
      secret.length < 16 ||
      token == null ||
      !_sameText(token, secret)) {
    return 403;
  }
  Object? update;
  try {
    update = jsonDecode(await readBody());
  } catch (_) {
    return 400;
  }
  if (update is Map<String, dynamic>) {
    final session = await newSession();
    try {
      await bot.handleUpdate(session, update);
    } finally {
      await session.close();
    }
  }
  return 200;
}

/// Compares in the same time whatever the text, so timing shows nothing.
bool _sameText(String a, String b) {
  if (a.length != b.length) return false;
  var diff = 0;
  for (var i = 0; i < a.length; i++) {
    diff |= a.codeUnitAt(i) ^ b.codeUnitAt(i);
  }
  return diff == 0;
}
