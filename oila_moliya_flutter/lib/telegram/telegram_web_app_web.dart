import 'dart:js_interop';
import 'dart:js_interop_unsafe';

/// Telegram's script (telegram-web-app.js, loaded in web/index.html) puts
/// `Telegram.WebApp` on the page when the app runs inside Telegram.
extension type _WebApp(JSObject _) implements JSObject {
  external String? get initData;
  external String? get colorScheme;
  external void ready();
  external void expand();
  external void onEvent(String name, JSFunction callback);
}

_WebApp? _app() {
  final telegram = globalContext.getProperty<JSObject?>('Telegram'.toJS);
  final app = telegram?.getProperty<JSObject?>('WebApp'.toJS);
  return app == null ? null : _WebApp(app);
}

String initData() => _app()?.initData ?? '';

String colorScheme() => _app()?.colorScheme ?? '';

void start() {
  final app = _app();
  if (app == null || (app.initData ?? '').isEmpty) return;
  app.ready();
  app.expand();
}

void onThemeChanged(void Function() onChange) {
  _app()?.onEvent('themeChanged', onChange.toJS);
}
