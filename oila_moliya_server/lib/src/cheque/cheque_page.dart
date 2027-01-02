import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'cheque_text.dart';

/// Opens a cheque's page on the tax site and returns its text.
abstract class ChequePages {
  /// The text of [qr]'s page, or null when it could not be opened.
  Future<String?> read(ChequeQr qr);
}

/// Reads the page over HTTPS. Only soliq.uz addresses are opened, a
/// redirect elsewhere is not followed, and the page is cut at 2 MB.
class HttpChequePages implements ChequePages {
  final HttpClient _http = HttpClient()
    ..connectionTimeout = const Duration(seconds: 10)
    ..userAgent =
        'Mozilla/5.0 (Linux; Android 14) AppleWebKit/537.36 '
        '(KHTML, like Gecko) Chrome/131.0 Mobile Safari/537.36';

  static const _maxBytes = 2 << 20;

  static bool allowed(Uri u) =>
      u.scheme == 'https' &&
      (u.host == 'soliq.uz' || u.host.endsWith('.soliq.uz'));

  @override
  Future<String?> read(ChequeQr qr) async {
    var url = Uri.parse(qr.url);
    try {
      for (var hop = 0; hop < 4; hop++) {
        if (!allowed(url)) return null;
        final req = await _http
            .getUrl(url)
            .timeout(const Duration(seconds: 15));
        req.followRedirects = false;
        req.headers.set(HttpHeaders.acceptHeader, 'text/html');
        req.headers.set(HttpHeaders.acceptLanguageHeader, 'uz,ru;q=0.8');
        final res = await req.close().timeout(const Duration(seconds: 20));
        if (res.isRedirect) {
          final to = res.headers.value(HttpHeaders.locationHeader);
          await res.drain<void>();
          if (to == null) return null;
          url = url.resolve(to);
          continue;
        }
        if (res.statusCode != 200) {
          await res.drain<void>();
          return null;
        }
        final bytes = <int>[];
        await for (final chunk in res.timeout(const Duration(seconds: 30))) {
          bytes.addAll(chunk);
          if (bytes.length > _maxBytes) break;
        }
        return htmlToText(utf8.decode(bytes, allowMalformed: true));
      }
    } on Object {
      return null;
    }
    return null;
  }
}
