import 'telegram_web_app_stub.dart'
    if (dart.library.js_interop) 'telegram_web_app_web.dart'
    as impl;

/// The Telegram Mini App around the app, when the app runs as the web
/// build inside Telegram (the bot's "Ilova" button). On the phone app, and
/// in a browser outside Telegram, [inTelegram] is false and the rest does
/// nothing.
class TelegramWebApp {
  TelegramWebApp._();

  /// Telegram's signed details of who opened the Mini App, for the server's
  /// sign-in; empty outside Telegram.
  static String get initData => impl.initData();

  static bool get inTelegram => initData.isNotEmpty;

  /// True when Telegram is in its dark look.
  static bool get isDark => impl.colorScheme() == 'dark';

  /// Tells Telegram the app is ready and opens it to full height.
  static void start() => impl.start();

  /// Calls [onChange] when Telegram switches between light and dark.
  static void onThemeChanged(void Function() onChange) =>
      impl.onThemeChanged(onChange);
}
