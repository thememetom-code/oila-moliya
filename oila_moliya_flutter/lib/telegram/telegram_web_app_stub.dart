/// Outside the web build there is no Telegram Mini App.
String initData() => '';

String colorScheme() => '';

void start() {}

void onThemeChanged(void Function() onChange) {}

bool canScanQr() => false;

Future<String?> scanQr(String hint, bool Function(String text) accept) async =>
    null;
