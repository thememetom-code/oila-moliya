import 'dart:async';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';

/// Telegram's script (telegram-web-app.js, loaded in web/index.html) puts
/// `Telegram.WebApp` on the page when the app runs inside Telegram.
extension type _WebApp(JSObject _) implements JSObject {
  external String? get initData;
  external String? get colorScheme;
  external void ready();
  external void expand();
  external String? get platform;
  external void onEvent(String name, JSFunction callback);
  external void offEvent(String name, JSFunction callback);
  external bool isVersionAtLeast(String version);
  external void showScanQrPopup(JSObject params, JSFunction callback);
  external void closeScanQrPopup();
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

bool canScanQr() {
  final app = _app();
  if (app == null || (app.initData ?? '').isEmpty) return false;
  // Telegram's desktop and web apps have no camera scanner.
  final platform = app.platform ?? '';
  if (platform != 'android' && platform != 'ios') return false;
  try {
    return app.isVersionAtLeast('6.4');
  } on Object {
    return false;
  }
}

Future<String?> scanQr(String hint, bool Function(String text) accept) {
  final app = _app();
  if (app == null || !canScanQr()) return Future.value();
  final done = Completer<String?>();
  late final JSFunction closed;
  closed = (() {
    app.offEvent('scanQrPopupClosed', closed);
    if (!done.isCompleted) done.complete(null);
  }).toJS;
  app.onEvent('scanQrPopupClosed', closed);
  final params = JSObject()..setProperty('text'.toJS, hint.toJS);
  try {
    app.showScanQrPopup(
      params,
      ((JSString text) {
        final value = text.toDart;
        if (!accept(value)) return false.toJS;
        if (!done.isCompleted) done.complete(value);
        app.offEvent('scanQrPopupClosed', closed);
        return true.toJS;
      }).toJS,
    );
  } on Object {
    app.offEvent('scanQrPopupClosed', closed);
    if (!done.isCompleted) done.complete(null);
  }
  return done.future;
}
