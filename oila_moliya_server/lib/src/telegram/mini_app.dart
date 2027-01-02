import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:serverpod/serverpod.dart';

import 'telegram_api.dart';

/// Where the Mini App (the app's web build) is served on the server's own
/// address. The menu button in the bot chat opens this page.
const miniAppPath = '/ilova/';

/// The Mini App's files inside the server container, mounted read-only from
/// /srv/oila-moliya/miniapp. The build-miniapp job puts each build in its own
/// folder there and points `current` at the newest.
const miniAppFolder = '/app/miniapp';

/// How long Telegram's signed details of who opened the Mini App stay good.
const initDataMaxAge = Duration(hours: 24);

/// The Mini App settings the server has: the bot's key for checking who
/// opened the app. Set by setUpTelegram.
class MiniApp {
  MiniApp._();

  static String? botToken;
}

/// Who opened the Mini App, as Telegram signed it.
class MiniAppOpener {
  MiniAppOpener({required this.telegramUserId, required this.authDate});

  final int telegramUserId;
  final DateTime authDate;
}

/// Checks Telegram's signed details of who opened the Mini App
/// (Telegram.WebApp.initData) with the bot's key, as Telegram describes for
/// Mini Apps: the hash is HMAC-SHA256 of the sorted fields, keyed with
/// HMAC-SHA256("WebAppData", bot token). Returns null when the signature is
/// wrong, the details are older than [maxAge], or no user is in them.
MiniAppOpener? checkInitData(
  String initData,
  String botToken, {
  DateTime? now,
  Duration maxAge = initDataMaxAge,
}) {
  if (initData.isEmpty || initData.length > 8192 || botToken.isEmpty) {
    return null;
  }
  final Map<String, String> fields;
  try {
    fields = Uri.splitQueryString(initData);
  } on Object {
    return null;
  }
  final hash = fields['hash'];
  if (hash == null || hash.length != 64) return null;
  final check = (fields.keys.where((k) => k != 'hash').toList()..sort())
      .map((k) => '$k=${fields[k]}')
      .join('\n');
  final secret = Hmac(
    sha256,
    utf8.encode('WebAppData'),
  ).convert(utf8.encode(botToken)).bytes;
  final expected = Hmac(sha256, secret).convert(utf8.encode(check)).toString();
  if (!_sameText(expected, hash.toLowerCase())) return null;

  final authSeconds = int.tryParse(fields['auth_date'] ?? '');
  if (authSeconds == null) return null;
  final authDate = DateTime.fromMillisecondsSinceEpoch(
    authSeconds * 1000,
    isUtc: true,
  );
  final clock = (now ?? DateTime.now()).toUtc();
  // A little slack for a phone clock ahead of the server's.
  if (clock.difference(authDate) > maxAge ||
      authDate.difference(clock) > const Duration(minutes: 5)) {
    return null;
  }

  final Object? user;
  try {
    user = jsonDecode(fields['user'] ?? '');
  } on FormatException {
    return null;
  }
  if (user is! Map || user['id'] is! int) return null;
  return MiniAppOpener(
    telegramUserId: user['id'] as int,
    authDate: authDate,
  );
}

/// Compares in the same time whatever the text, so timing shows nothing.
bool _sameText(String a, String b) {
  if (a.length != b.length) return false;
  var diff = 0;
  for (var i = 0; i < a.length; i++) {
    diff |= a.codeUnitAt(i) ^ b.codeUnitAt(i);
  }
  return diff == 0;
}

/// The Mini App's address on the server's public host.
String miniAppUrl(Serverpod pod) {
  final server = pod.config.apiServer;
  return '${server.publicScheme}://${server.publicHost}$miniAppPath';
}

/// Whether a Mini App build has been put on the server.
bool miniAppReady([String folder = miniAppFolder]) =>
    File('$folder/current/index.html').existsSync();

/// Keeps the bot chat's menu button in step with the Mini App: "Ilova" opens
/// it once its files are on the server, and the commands list shows before
/// that. Only calls Telegram when the state changes.
class MenuButton {
  MenuButton(this.api, this.url, {this.ready = miniAppReady});

  final TelegramApi api;
  final String url;
  final bool Function() ready;

  bool? _shown;

  Future<void> refresh() async {
    final want = ready();
    if (_shown == want) return;
    final ok = await api.call('setChatMenuButton', {
      'menu_button': want
          ? {
              'type': 'web_app',
              'text': 'Ilova',
              'web_app': {'url': url},
            }
          : {'type': 'commands'},
    });
    if (ok == true) _shown = want;
  }
}

/// Serves the Mini App's files under [miniAppPath] from [folder]/current,
/// before the request reaches the endpoints. Files are sent gzipped when a
/// .gz copy is there and the browser takes gzip, and answer 304 when the
/// browser already has them, so reopening the Mini App is quick.
Middleware miniAppFiles({String folder = miniAppFolder}) {
  return (Handler next) {
    return (Request req) async {
      final path = '/${req.url.path}'.replaceAll(RegExp('/+'), '/');
      if (path != miniAppPath.substring(0, miniAppPath.length - 1) &&
          !path.startsWith(miniAppPath)) {
        return next(req);
      }
      if (req.method != Method.get && req.method != Method.head) {
        return Response.notFound();
      }
      final file = await findMiniAppFile(folder, path);
      if (file == null) return Response.notFound();
      if (file.redirect) {
        return Response.movedPermanently(Uri.parse(miniAppPath));
      }
      final acceptsGzip = (req.headers['accept-encoding'] ?? const <String>[])
          .any((v) => v.contains('gzip'));
      final gz = File('${file.file.path}.gz');
      final sendGz = acceptsGzip && await gz.exists();
      final source = sendGz ? gz : file.file;
      final stat = await source.stat();
      final etag =
          '"${stat.size.toRadixString(16)}-'
          '${stat.modified.millisecondsSinceEpoch.toRadixString(16)}"';
      final headers = <String, Iterable<String>>{
        // Flutter's file names carry no version, so the browser always
        // asks, and the ETag lets the server answer "not changed".
        'cache-control': ['no-cache'],
        'etag': [etag],
        'vary': ['Accept-Encoding'],
        'x-content-type-options': ['nosniff'],
        if (sendGz) 'content-encoding': ['gzip'],
      };
      final seen = req.headers['if-none-match'] ?? const <String>[];
      if (seen.any((v) => v.split(',').map((s) => s.trim()).contains(etag))) {
        return Response.notModified(headers: Headers.fromMap(headers));
      }
      final mime = mimeTypeFor(file.file.path);
      return Response.ok(
        headers: Headers.fromMap(headers),
        body: Body.fromDataStream(
          source.openRead().map(
            (b) => b is Uint8List ? b : Uint8List.fromList(b),
          ),
          mimeType: mime.$1,
          encoding: mime.$2 ? utf8 : null,
          contentLength: stat.size,
        ),
      );
    };
  };
}

/// A Mini App file found for a request path.
class MiniAppFile {
  MiniAppFile(this.file, {this.redirect = false});

  final File file;

  /// True for "/ilova" without its last slash.
  final bool redirect;
}

/// The file for [path] inside [folder]/current, or null. Never leaves that
/// folder: paths with "..", hidden names or backslashes are refused.
Future<MiniAppFile?> findMiniAppFile(String folder, String path) async {
  final root = Directory('$folder/current');
  if (!await root.exists()) return null;
  if (path == miniAppPath.substring(0, miniAppPath.length - 1)) {
    return MiniAppFile(File('${root.path}/index.html'), redirect: true);
  }
  var rest = path.substring(miniAppPath.length);
  if (rest.isEmpty) rest = 'index.html';
  final parts = rest.split('/');
  if (parts.any(
    (p) => p.isEmpty || p.startsWith('.') || p.contains('\\') || p == '..',
  )) {
    return null;
  }
  // Never hand out the gzipped copies or source maps by their own names.
  if (rest.endsWith('.gz') || rest.endsWith('.map')) return null;
  final file = File('${root.path}/$rest');
  if (await FileSystemEntity.type(file.path) != FileSystemEntityType.file) {
    return null;
  }
  // The resolved file must still be inside the build folder.
  final realRoot = await root.resolveSymbolicLinks();
  final realFile = await file.resolveSymbolicLinks();
  if (!realFile.startsWith('$realRoot/')) return null;
  return MiniAppFile(file);
}

/// The content type for a Mini App file, and whether it is text.
(MimeType, bool) mimeTypeFor(String path) {
  final dot = path.lastIndexOf('.');
  final ext = dot < 0 ? '' : path.substring(dot + 1).toLowerCase();
  return switch (ext) {
    'html' => (MimeType.html, true),
    'js' || 'mjs' => (MimeType.javascript, true),
    'json' => (MimeType.json, true),
    'css' => (MimeType.css, true),
    'wasm' => (const MimeType('application', 'wasm'), false),
    'png' => (const MimeType('image', 'png'), false),
    'svg' => (const MimeType('image', 'svg+xml'), true),
    'ico' => (const MimeType('image', 'x-icon'), false),
    'ttf' => (const MimeType('font', 'ttf'), false),
    'otf' => (const MimeType('font', 'otf'), false),
    'woff2' => (const MimeType('font', 'woff2'), false),
    'bin' => (MimeType.octetStream, false),
    'frag' => (MimeType.octetStream, false),
    _ => (MimeType.octetStream, false),
  };
}
