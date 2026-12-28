// Serverpod's Flutter packages still build on package:flutter/material.dart.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

/// Fresh green accent, light cards on a soft grey background (plan: "like Mint").
/// Tom chose this green and the house-and-coin icon (look 1) on Dec 28.
const brandGreen = Color(0xFF12A150);

/// Brand green a little deeper, so white text on buttons stays easy to read
/// (contrast 4.6:1); the big Home card and the app icon use [brandGreen].
const _primaryLight = Color(0xFF0D8741);

/// A lighter brand green for dark mode, with dark text on it.
const _primaryDark = Color(0xFF62DE85);

/// Red is kept for overspending only.
const overspendRed = Color(0xFFD93B3B);

ThemeData buildTheme(Brightness brightness) {
  final isLight = brightness == Brightness.light;
  // Soft containers from Material's tonal scheme, with the brand green itself
  // as the main colour (the tonal scheme alone turns it olive).
  final scheme =
      ColorScheme.fromSeed(
        seedColor: brandGreen,
        brightness: brightness,
      ).copyWith(
        primary: isLight ? _primaryLight : _primaryDark,
        onPrimary: isLight ? Colors.white : const Color(0xFF003917),
      );
  final background = isLight
      ? const Color(0xFFF4F6F8)
      : const Color(0xFF111416);
  return ThemeData(
    useMaterial3: true,
    // Inter shows the Uzbek letters oʻ and gʻ correctly (bundled in assets).
    fontFamily: 'Inter',
    colorScheme: scheme,
    scaffoldBackgroundColor: background,
    appBarTheme: AppBarTheme(
      backgroundColor: background,
      surfaceTintColor: Colors.transparent,
      centerTitle: false,
      titleTextStyle: TextStyle(
        fontSize: 22,
        fontWeight: FontWeight.w700,
        color: scheme.onSurface,
      ),
    ),
    cardTheme: CardThemeData(
      elevation: 0,
      color: isLight ? Colors.white : const Color(0xFF1B1F22),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      margin: EdgeInsets.zero,
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: isLight ? Colors.white : const Color(0xFF1B1F22),
      indicatorColor: scheme.primaryContainer,
      labelTextStyle: WidgetStatePropertyAll(
        TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: scheme.onSurface,
        ),
      ),
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: scheme.primary,
      foregroundColor: scheme.onPrimary,
      shape: const CircleBorder(),
    ),
  );
}
