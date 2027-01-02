import 'package:serverpod/serverpod.dart';

import '../generated/protocol.dart';

/// Lets the app check that the server and its database answer.
class StatusEndpoint extends Endpoint {
  /// Server version, shown in the app's settings.
  static const serverVersion = '0.11.0';

  Future<ServerStatus> check(Session session) async {
    var databaseOk = false;
    try {
      await session.db.unsafeQuery('SELECT 1');
      databaseOk = true;
    } catch (_) {
      databaseOk = false;
    }
    return ServerStatus(
      version: serverVersion,
      databaseOk: databaseOk,
      serverTime: DateTime.now().toUtc(),
    );
  }
}
