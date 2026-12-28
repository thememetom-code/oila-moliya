import 'dart:async';
import 'dart:convert';
import 'dart:io';

// ignore: deprecated_member_use
import 'package:flutter/foundation.dart';

/// This install file's version and build number, written in by the build-apk
/// workflow (--dart-define). A build without them (tests, the virtual-phone
/// check, a developer's run) has build 0 and never offers an update.
const appVersion = String.fromEnvironment('APP_VERSION', defaultValue: '');
const appBuild = int.fromEnvironment('APP_BUILD', defaultValue: 0);

/// Where the newest install file and its version.json are kept.
const downloadBase = 'https://pul.en-ersi.uz/yuklab-olish/';
const installFileUrl = '${downloadBase}oila-moliyasi.apk';
const _versionUrl = '${downloadBase}version.json';

/// The newest install file on the server, as version.json describes it.
@immutable
class AvailableUpdate {
  const AvailableUpdate({required this.version, required this.build});

  final String version;
  final int build;

  /// Reads `{"version":"0.6.0","build":12}`; null when it isn't that shape.
  static AvailableUpdate? parse(String body) {
    try {
      final data = jsonDecode(body);
      if (data is! Map) return null;
      final version = data['version'];
      final build = data['build'];
      if (version is! String || build is! int) return null;
      return AvailableUpdate(version: version, build: build);
    } on FormatException {
      return null;
    }
  }

  /// True when this is newer than the build running on the phone.
  bool isNewerThan(int runningBuild) =>
      runningBuild > 0 && build > runningBuild;
}

/// Asks the server, at most every few hours, whether a newer install file is
/// there. Home listens to [available] and shows a banner while it is set.
class UpdateChecker {
  UpdateChecker({
    this.runningBuild = appBuild,
    Future<String?> Function()? fetch,
  }) : _fetch = fetch ?? _fetchVersionJson;

  /// The one checker the app uses.
  static final instance = UpdateChecker();

  final int runningBuild;
  final Future<String?> Function() _fetch;

  /// The newer install file, or null when the phone is up to date.
  final available = ValueNotifier<AvailableUpdate?>(null);

  /// Set when the person taps "Keyinroq"; the banner comes back for the next
  /// newer build, or after the app is started again.
  int _dismissedBuild = 0;
  DateTime? _lastCheck;

  static const _every = Duration(hours: 6);

  Future<void> check({bool force = false}) async {
    if (runningBuild <= 0) return;
    final now = DateTime.now();
    if (!force && _lastCheck != null && now.difference(_lastCheck!) < _every) {
      return;
    }
    _lastCheck = now;
    final body = await _fetch();
    if (body == null) return; // No internet: try again next time.
    final update = AvailableUpdate.parse(body);
    available.value =
        update != null &&
            update.isNewerThan(runningBuild) &&
            update.build > _dismissedBuild
        ? update
        : null;
  }

  void dismiss() {
    _dismissedBuild = available.value?.build ?? _dismissedBuild;
    available.value = null;
  }

  static Future<String?> _fetchVersionJson() async {
    final http = HttpClient()..connectionTimeout = const Duration(seconds: 8);
    try {
      // The query keeps a phone or proxy cache from answering with an old file.
      final uri = Uri.parse(
        '$_versionUrl?t=${DateTime.now().millisecondsSinceEpoch}',
      );
      final request = await http.getUrl(uri);
      final response = await request.close().timeout(
        const Duration(seconds: 10),
      );
      if (response.statusCode != 200) return null;
      return await response
          .transform(utf8.decoder)
          .join()
          .timeout(const Duration(seconds: 10));
    } on Object {
      return null;
    } finally {
      http.close(force: true);
    }
  }
}
