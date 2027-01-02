import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

/// Sends calls to Telegram's Bot API. Tests use a fake in its place.
abstract class TelegramApi {
  /// Calls [method] with [params] and returns Telegram's `result`, or null
  /// when Telegram refused the call or could not be reached.
  Future<Object?> call(String method, [Map<String, Object?> params = const {}]);

  /// Sends a PNG picture to [chatId], with an optional caption.
  Future<Object?> sendPhoto(int chatId, List<int> png, {String? caption});
}

/// The real Bot API over HTTPS. The token never goes into a log or an error.
class HttpTelegramApi implements TelegramApi {
  HttpTelegramApi(this._token);

  final String _token;
  final HttpClient _http = HttpClient()
    ..connectionTimeout = const Duration(seconds: 10);

  /// The last error Telegram gave, without the token, for the server log.
  String? lastError;

  @override
  Future<Object?> call(
    String method, [
    Map<String, Object?> params = const {},
  ]) async {
    try {
      final req = await _http
          .postUrl(Uri.parse('https://api.telegram.org/bot$_token/$method'))
          .timeout(const Duration(seconds: 15));
      req.headers.contentType = ContentType.json;
      req.add(utf8.encode(jsonEncode(params)));
      final res = await req.close().timeout(const Duration(seconds: 20));
      final text = await res
          .transform(utf8.decoder)
          .join()
          .timeout(const Duration(seconds: 20));
      final body = jsonDecode(text);
      if (body is Map && body['ok'] == true) {
        lastError = null;
        return body['result'];
      }
      lastError = body is Map
          ? '$method: ${body['error_code']} ${body['description']}'
          : '$method: HTTP ${res.statusCode}';
      return null;
    } catch (e) {
      // The error text of a failed connection can hold the address, which
      // holds the token, so only its kind is kept.
      lastError = '$method: ${e.runtimeType}';
      return null;
    }
  }

  @override
  Future<Object?> sendPhoto(
    int chatId,
    List<int> png, {
    String? caption,
  }) async {
    const boundary = 'oila-moliya-photo-boundary';
    final body = BytesBuilder()
      ..add(utf8.encode(_field(boundary, 'chat_id', '$chatId')))
      ..add(
        caption == null
            ? const <int>[]
            : utf8.encode(_field(boundary, 'caption', caption)),
      )
      ..add(
        utf8.encode(
          '--$boundary\r\nContent-Disposition: form-data; name="photo"; '
          'filename="chart.png"\r\nContent-Type: image/png\r\n\r\n',
        ),
      )
      ..add(png)
      ..add(utf8.encode('\r\n--$boundary--\r\n'));
    try {
      final req = await _http
          .postUrl(Uri.parse('https://api.telegram.org/bot$_token/sendPhoto'))
          .timeout(const Duration(seconds: 15));
      req.headers.set(
        HttpHeaders.contentTypeHeader,
        'multipart/form-data; boundary=$boundary',
      );
      req.add(body.takeBytes());
      final res = await req.close().timeout(const Duration(seconds: 30));
      final text = await res.transform(utf8.decoder).join();
      final decoded = jsonDecode(text);
      if (decoded is Map && decoded['ok'] == true) return decoded['result'];
      lastError = 'sendPhoto: HTTP ${res.statusCode}';
      return null;
    } catch (e) {
      lastError = 'sendPhoto: ${e.runtimeType}';
      return null;
    }
  }

  static String _field(String boundary, String name, String value) =>
      '--$boundary\r\nContent-Disposition: form-data; name="$name"\r\n\r\n'
      '$value\r\n';
}
