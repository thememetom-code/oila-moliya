/* AUTOMATICALLY GENERATED CODE DO NOT MODIFY */
/*   To generate run: "serverpod generate"    */

// ignore_for_file: implementation_imports
// ignore_for_file: library_private_types_in_public_api
// ignore_for_file: non_constant_identifier_names
// ignore_for_file: public_member_api_docs
// ignore_for_file: type_literal_in_constant_pattern
// ignore_for_file: use_super_parameters
// ignore_for_file: invalid_use_of_internal_member

// ignore_for_file: no_leading_underscores_for_library_prefixes
import 'package:serverpod_client/serverpod_client.dart' as _isc;

/// What the status check returns.
abstract class ServerStatus
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  ServerStatus._({
    required this.version,
    required this.databaseOk,
    required this.serverTime,
  });

  factory ServerStatus({
    required String version,
    required bool databaseOk,
    required DateTime serverTime,
  }) = _ServerStatusImpl;

  factory ServerStatus.fromJson(Map<String, dynamic> jsonSerialization) {
    return ServerStatus(
      version: jsonSerialization['version'] as String,
      databaseOk: _isc.BoolJsonExtension.fromJson(
        jsonSerialization['databaseOk'],
      ),
      serverTime: _isc.DateTimeJsonExtension.fromJson(
        jsonSerialization['serverTime'],
      ),
    );
  }

  String version;

  bool databaseOk;

  DateTime serverTime;

  /// Returns a shallow copy of this [ServerStatus]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  ServerStatus copyWith({
    String? version,
    bool? databaseOk,
    DateTime? serverTime,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'ServerStatus',
      'version': version,
      'databaseOk': databaseOk,
      'serverTime': serverTime.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'ServerStatus',
      'version': version,
      'databaseOk': databaseOk,
      'serverTime': serverTime.toJson(),
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _ServerStatusImpl extends ServerStatus {
  _ServerStatusImpl({
    required String version,
    required bool databaseOk,
    required DateTime serverTime,
  }) : super._(
         version: version,
         databaseOk: databaseOk,
         serverTime: serverTime,
       );

  /// Returns a shallow copy of this [ServerStatus]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  ServerStatus copyWith({
    String? version,
    bool? databaseOk,
    DateTime? serverTime,
  }) {
    return ServerStatus(
      version: version ?? this.version,
      databaseOk: databaseOk ?? this.databaseOk,
      serverTime: serverTime ?? this.serverTime,
    );
  }
}
