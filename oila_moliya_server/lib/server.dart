import 'dart:async';

import 'package:serverpod_auth_idp_server/core.dart';
import 'package:serverpod_auth_idp_server/providers/google.dart';

import 'src/generated/serverpod.dart';
import 'src/telegram/telegram_server.dart';

/// The starting point of the Oila moliya server.
void run(List<String> args) async {
  final pod = Serverpod(args);

  // Google sign-in is switched on once the server has the Google client secret
  // (SERVERPOD_PASSWORD_googleClientSecret, written by the google-signin-setup job).
  final googleSecret = pod.getPassword('googleClientSecret');
  final hasGoogle = googleSecret != null && googleSecret.trim().isNotEmpty;

  pod.initializeAuthServices(
    tokenManagerBuilders: [JwtConfigFromPasswords()],
    identityProviderBuilders: [
      if (hasGoogle) GoogleIdpConfigFromPasswords(),
    ],
  );

  // The Telegram bot, when the server has its token.
  setUpTelegram(pod);

  await pod.start();
  unawaited(startTelegram(pod));
}
