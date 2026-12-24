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

/// One record sent between a phone and the server.
abstract class SyncChange
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  SyncChange._({
    required this.kind,
    required this.recordId,
    required this.data,
    required this.deleted,
    required this.updatedAt,
    this.createdBy,
  });

  factory SyncChange({
    required String kind,
    required String recordId,
    required String data,
    required bool deleted,
    required DateTime updatedAt,
    String? createdBy,
  }) = _SyncChangeImpl;

  factory SyncChange.fromJson(Map<String, dynamic> jsonSerialization) {
    return SyncChange(
      kind: jsonSerialization['kind'] as String,
      recordId: jsonSerialization['recordId'] as String,
      data: jsonSerialization['data'] as String,
      deleted: _isc.BoolJsonExtension.fromJson(jsonSerialization['deleted']),
      updatedAt: _isc.DateTimeJsonExtension.fromJson(
        jsonSerialization['updatedAt'],
      ),
      createdBy: jsonSerialization['createdBy'] as String?,
    );
  }

  String kind;

  String recordId;

  String data;

  bool deleted;

  DateTime updatedAt;

  String? createdBy;

  /// Returns a shallow copy of this [SyncChange]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  SyncChange copyWith({
    String? kind,
    String? recordId,
    String? data,
    bool? deleted,
    DateTime? updatedAt,
    String? createdBy,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'SyncChange',
      'kind': kind,
      'recordId': recordId,
      'data': data,
      'deleted': deleted,
      'updatedAt': updatedAt.toJson(),
      if (createdBy != null) 'createdBy': createdBy,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'SyncChange',
      'kind': kind,
      'recordId': recordId,
      'data': data,
      'deleted': deleted,
      'updatedAt': updatedAt.toJson(),
      if (createdBy != null) 'createdBy': createdBy,
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _SyncChangeImpl extends SyncChange {
  _SyncChangeImpl({
    required String kind,
    required String recordId,
    required String data,
    required bool deleted,
    required DateTime updatedAt,
    String? createdBy,
  }) : super._(
         kind: kind,
         recordId: recordId,
         data: data,
         deleted: deleted,
         updatedAt: updatedAt,
         createdBy: createdBy,
       );

  /// Returns a shallow copy of this [SyncChange]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  SyncChange copyWith({
    String? kind,
    String? recordId,
    String? data,
    bool? deleted,
    DateTime? updatedAt,
    Object? createdBy = _Undefined,
  }) {
    return SyncChange(
      kind: kind ?? this.kind,
      recordId: recordId ?? this.recordId,
      data: data ?? this.data,
      deleted: deleted ?? this.deleted,
      updatedAt: updatedAt ?? this.updatedAt,
      createdBy: createdBy is String? ? createdBy : this.createdBy,
    );
  }
}
