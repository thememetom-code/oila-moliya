import 'package:serverpod/serverpod.dart';

import '../family/family_service.dart';
import '../generated/protocol.dart';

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
