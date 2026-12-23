import 'package:serverpod_auth_idp_server/providers/google.dart';

/// Google sign-in: the app sends the ID token from the phone's Google account,
/// and the server checks it with Google and signs the person in.
class GoogleIdpEndpoint extends GoogleIdpBaseEndpoint {}
