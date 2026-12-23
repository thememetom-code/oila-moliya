/// Google sign-in: the web client ID of the "Oila moliyasi server" client in
/// the Google Cloud project. Not secret. Can be overridden at build time with
/// --dart-define=GOOGLE_SERVER_CLIENT_ID=...
const googleServerClientId = String.fromEnvironment(
  'GOOGLE_SERVER_CLIENT_ID',
  defaultValue:
      '143243785570-6u40dbdujrmaua31uloorggektiuan95.apps.googleusercontent.com',
);
