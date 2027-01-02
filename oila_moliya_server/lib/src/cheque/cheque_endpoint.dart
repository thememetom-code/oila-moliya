import 'package:serverpod/serverpod.dart';

import '../family/family_service.dart';
import '../generated/protocol.dart';
import 'cheque_page.dart';
import 'cheque_text.dart';

/// Which store cheques the family has already entered, so the app and the
/// bot both warn about a cheque scanned twice.
class ChequeEndpoint extends Endpoint {
  @override
  bool get requireLogin => true;

  /// True when someone in the family already entered the cheque [key]
  /// ("cash register/cheque number" from its QR code).
  Future<bool> seen(Session session, String key) async {
    final ctx = await loadContext(session);
    return chequeSeen(session, ctx.family.id!, key);
  }

  /// Notes that the caller entered the cheque [key].
  Future<void> mark(Session session, String key) async {
    final ctx = await loadContext(session);
    await markChequeSeen(session, ctx.family.id!, key, ctx.me.userId);
  }

  /// The text of a cheque's page on the tax site, read by the server, for
  /// the Telegram Mini App (a browser page cannot open soliq.uz itself).
  /// [qrText] is what the cheque's QR code holds. Null when it is not a tax
  /// cheque's code or the page could not be read; the app then asks for the
  /// amount, as the bot does.
  Future<String?> pageText(Session session, String qrText) async {
    final ctx = await loadContext(session);
    if (qrText.length > 1000) return null;
    final qr = ChequeQr.parse(qrText);
    if (qr == null) return null;
    if (!_pageReads.allow('${ctx.me.userId}', DateTime.now())) {
      throw familyError(
        'too_many',
        'Juda koʻp chek. Bir necha daqiqadan keyin urinib koʻring.',
      );
    }
    final text = await chequePages.read(qr);
    if (text == null) return null;
    return text.length > 200000 ? text.substring(0, 200000) : text;
  }
}

/// How the server opens cheque pages; tests put a fake here.
ChequePages chequePages = HttpChequePages();

final _pageReads = PageReadLimit(perTenMinutes: 30);

/// At most [perTenMinutes] cheque pages per person in any ten minutes.
class PageReadLimit {
  PageReadLimit({required this.perTenMinutes});

  final int perTenMinutes;
  final _times = <String, List<DateTime>>{};

  bool allow(String who, DateTime now) {
    final since = now.subtract(const Duration(minutes: 10));
    final list = (_times[who] ?? const <DateTime>[])
        .where((t) => t.isAfter(since))
        .toList();
    if (list.length >= perTenMinutes) {
      _times[who] = list;
      return false;
    }
    _times[who] = list..add(now);
    return true;
  }
}

bool _validKey(String key) => key.isNotEmpty && key.length <= 120;

Future<bool> chequeSeen(Session s, int familyId, String key) async {
  if (!_validKey(key)) return false;
  return await ChequeSeen.db.findFirstRow(
        s,
        where: (c) => c.familyId.equals(familyId) & c.key.equals(key),
      ) !=
      null;
}

Future<void> markChequeSeen(
  Session s,
  int familyId,
  String key,
  UuidValue userId,
) async {
  if (!_validKey(key) || await chequeSeen(s, familyId, key)) return;
  try {
    await ChequeSeen.db.insertRow(
      s,
      ChequeSeen(familyId: familyId, key: key, userId: userId),
    );
  } on DatabaseException {
    // Marked at the same moment by another phone: already seen.
  }
}
