// Flutter's Material and localization libraries are deprecated in favour of
// separate packages; Serverpod's Flutter packages still build on them.
// ignore_for_file: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';

import 'package:serverpod_auth_idp_flutter/serverpod_auth_idp_flutter.dart';

import 'client.dart';
import 'config.dart';
import 'theme.dart';
import 'ui/shell.dart';
import 'ui/sign_in_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  Intl.defaultLocale = 'uz';
  await initializeDateFormatting('uz');
  await initializeClient();
  if (googleServerClientId.isNotEmpty) {
    await GoogleSignInService.instance.ensureInitialized(
      auth: client.auth,
      serverClientId: googleServerClientId,
    );
  }
  runApp(const OilaMoliyaApp());
}

class OilaMoliyaApp extends StatelessWidget {
  const OilaMoliyaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Oila moliyasi',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(Brightness.light),
      darkTheme: buildTheme(Brightness.dark),
      themeMode: ThemeMode.system,
      // Uzbek (Latin) only.
      locale: const Locale('uz'),
      supportedLocales: const [Locale('uz')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: const AuthGate(),
    );
  }
}

/// Shows the sign-in screen until the person is signed in. Before Google
/// sign-in is set up (no client ID yet), the app opens straight on the tabs.
class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    if (googleServerClientId.isEmpty) return const AppShell();
    return ValueListenableBuilder(
      valueListenable: client.auth.authInfoListenable,
      builder: (context, _, _) =>
          client.auth.isAuthenticated ? const AppShell() : const SignInScreen(),
    );
  }
}
