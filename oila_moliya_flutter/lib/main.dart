// Flutter's Material and localization libraries are deprecated in favour of
// separate packages; Serverpod's Flutter packages still build on them.
// ignore_for_file: deprecated_member_use
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';

import 'package:serverpod_auth_idp_flutter/serverpod_auth_idp_flutter.dart';

import 'client.dart';
import 'config.dart';
import 'data/database.dart';
import 'sync/sync_service.dart';
import 'telegram/telegram_web_app.dart';
import 'theme.dart';
import 'ui/catalog.dart';
import 'ui/family_setup_screen.dart';
import 'ui/mini_app_gate.dart';
import 'ui/sign_in_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  Intl.defaultLocale = 'uz';
  await initializeDateFormatting('uz');
  await initializeClient();
  // The web build runs as the Telegram Mini App: no Google sign-in there,
  // Telegram's own sign-in instead (MiniAppGate).
  if (kIsWeb) {
    TelegramWebApp.start();
    if (TelegramWebApp.inTelegram) {
      themeMode.value = TelegramWebApp.isDark
          ? ThemeMode.dark
          : ThemeMode.light;
      TelegramWebApp.onThemeChanged(() {
        themeMode.value = TelegramWebApp.isDark
            ? ThemeMode.dark
            : ThemeMode.light;
      });
    }
  }
  if (!kIsWeb && googleServerClientId.isNotEmpty) {
    await GoogleSignInService.instance.ensureInitialized(
      auth: client.auth,
      serverClientId: googleServerClientId,
    );
  }
  // Entries are kept in a database on the phone, so the app works offline.
  final db = AppDatabase.onPhone(
    currentUser: () => client.auth.authInfo?.authUserId.toString() ?? '',
  );
  // Sends the phone's changes to the family's server and fetches theirs.
  final sync = SyncService(db, client);
  await sync.start();
  client.auth.authInfoListenable.addListener(sync.sync);
  runApp(OilaMoliyaApp(db: db, sync: sync));
}

/// Light or dark: the phone's setting, or Telegram's inside the Mini App.
final themeMode = ValueNotifier(ThemeMode.system);

class OilaMoliyaApp extends StatelessWidget {
  const OilaMoliyaApp({super.key, required this.db, this.sync, this.home});

  final AppDatabase db;

  /// Null in tests, where there is no server.
  final SyncService? sync;

  /// Only for tests: a screen to open in place of sign-in.
  final Widget? home;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder(
      valueListenable: themeMode,
      builder: (context, mode, _) => _app(mode),
    );
  }

  Widget _app(ThemeMode mode) {
    return MaterialApp(
      title: 'Oila moliyasi',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(Brightness.light),
      darkTheme: buildTheme(Brightness.dark),
      themeMode: mode,
      // Uzbek (Latin) only.
      locale: const Locale('uz'),
      supportedLocales: const [Locale('uz')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      // Every screen, sheets included, reads the phone's accounts and
      // categories from here.
      builder: (context, child) => FamilyScope(
        sync: sync,
        child: CatalogScope(db: db, child: child!),
      ),
      home: home ?? const AuthGate(),
    );
  }
}

/// Shows the sign-in screen until the person is signed in, then the family
/// setup until the phone is in a family. Before Google sign-in is set up (no
/// client ID yet), the app opens straight on the tabs.
class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    if (kIsWeb) return const MiniAppGate(child: FamilyGate());
    if (googleServerClientId.isEmpty) return const FamilyGate();
    return ValueListenableBuilder(
      valueListenable: client.auth.authInfoListenable,
      builder: (context, _, _) => client.auth.isAuthenticated
          ? const FamilyGate()
          : const SignInScreen(),
    );
  }
}
