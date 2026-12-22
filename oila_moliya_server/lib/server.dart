import 'package:serverpod_auth_idp_server/core.dart';

import 'src/generated/serverpod.dart';

/// The starting point of the Oila moliya server.
void run(List<String> args) async {
  final pod = Serverpod(args);

  // Sign-in tokens. Google sign-in is added once the Google Cloud project exists.
  pod.initializeAuthServices(
    tokenManagerBuilders: [JwtConfigFromPasswords()],
    identityProviderBuilders: [],
  );

  await pod.start();
}
