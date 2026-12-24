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

/// The server's copy of one record made on a phone: a currency, account,
/// category or entry. The record itself is kept as JSON; the fields the
/// permission checks need are kept beside it.
abstract class SyncRecord
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  SyncRecord._({
    this.id,
    required this.familyId,
    required this.kind,
    required this.recordId,
    required this.data,
    required this.seq,
    required this.deleted,
    required this.createdBy,
    this.accountId,
    this.toAccountId,
    this.ownerUserId,
    required this.updatedAt,
  });

  factory SyncRecord({
    int? id,
    required int familyId,
    required String kind,
    required String recordId,
    required String data,
    required int seq,
    required bool deleted,
    required String createdBy,
    String? accountId,
    String? toAccountId,
    String? ownerUserId,
    required DateTime updatedAt,
  }) = _SyncRecordImpl;

  factory SyncRecord.fromJson(Map<String, dynamic> jsonSerialization) {
    return SyncRecord(
      id: jsonSerialization['id'] as int?,
      familyId: jsonSerialization['familyId'] as int,
      kind: jsonSerialization['kind'] as String,
      recordId: jsonSerialization['recordId'] as String,
      data: jsonSerialization['data'] as String,
      seq: jsonSerialization['seq'] as int,
      deleted: _isc.BoolJsonExtension.fromJson(jsonSerialization['deleted']),
      createdBy: jsonSerialization['createdBy'] as String,
      accountId: jsonSerialization['accountId'] as String?,
      toAccountId: jsonSerialization['toAccountId'] as String?,
      ownerUserId: jsonSerialization['ownerUserId'] as String?,
      updatedAt: _isc.DateTimeJsonExtension.fromJson(
        jsonSerialization['updatedAt'],
      ),
    );
  }

  /// The database id, set if the object has been inserted into the
  /// database or if it has been fetched from the database. Otherwise,
  /// the id will be null.
  int? id;

  int familyId;

  /// currency, account, category or entry.
  String kind;

  String recordId;

  String data;

  /// The family's change number when this was last saved.
  int seq;

  bool deleted;

  /// Auth user id of whoever made it.
  String createdBy;

  /// Entries: the account the money left or entered, and for transfers the
  /// receiving account.
  String? accountId;

  String? toAccountId;

  /// Accounts: the member it belongs to (auth user id), empty when shared.
  String? ownerUserId;

  /// When it was last changed on a phone; the later change wins.
  DateTime updatedAt;

  /// Returns a shallow copy of this [SyncRecord]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  SyncRecord copyWith({
    int? id,
    int? familyId,
    String? kind,
    String? recordId,
    String? data,
    int? seq,
    bool? deleted,
    String? createdBy,
    String? accountId,
    String? toAccountId,
    String? ownerUserId,
    DateTime? updatedAt,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'SyncRecord',
      if (id != null) 'id': id,
      'familyId': familyId,
      'kind': kind,
      'recordId': recordId,
      'data': data,
      'seq': seq,
      'deleted': deleted,
      'createdBy': createdBy,
      if (accountId != null) 'accountId': accountId,
      if (toAccountId != null) 'toAccountId': toAccountId,
      if (ownerUserId != null) 'ownerUserId': ownerUserId,
      'updatedAt': updatedAt.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'SyncRecord',
      if (id != null) 'id': id,
      'familyId': familyId,
      'kind': kind,
      'recordId': recordId,
      'data': data,
      'seq': seq,
      'deleted': deleted,
      'createdBy': createdBy,
      if (accountId != null) 'accountId': accountId,
      if (toAccountId != null) 'toAccountId': toAccountId,
      if (ownerUserId != null) 'ownerUserId': ownerUserId,
      'updatedAt': updatedAt.toJson(),
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _SyncRecordImpl extends SyncRecord {
  _SyncRecordImpl({
    int? id,
    required int familyId,
    required String kind,
    required String recordId,
    required String data,
    required int seq,
    required bool deleted,
    required String createdBy,
    String? accountId,
    String? toAccountId,
    String? ownerUserId,
    required DateTime updatedAt,
  }) : super._(
         id: id,
         familyId: familyId,
         kind: kind,
         recordId: recordId,
         data: data,
         seq: seq,
         deleted: deleted,
         createdBy: createdBy,
         accountId: accountId,
         toAccountId: toAccountId,
         ownerUserId: ownerUserId,
         updatedAt: updatedAt,
       );

  /// Returns a shallow copy of this [SyncRecord]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  SyncRecord copyWith({
    Object? id = _Undefined,
    int? familyId,
    String? kind,
    String? recordId,
    String? data,
    int? seq,
    bool? deleted,
    String? createdBy,
    Object? accountId = _Undefined,
    Object? toAccountId = _Undefined,
    Object? ownerUserId = _Undefined,
    DateTime? updatedAt,
  }) {
    return SyncRecord(
      id: id is int? ? id : this.id,
      familyId: familyId ?? this.familyId,
      kind: kind ?? this.kind,
      recordId: recordId ?? this.recordId,
      data: data ?? this.data,
      seq: seq ?? this.seq,
      deleted: deleted ?? this.deleted,
      createdBy: createdBy ?? this.createdBy,
      accountId: accountId is String? ? accountId : this.accountId,
      toAccountId: toAccountId is String? ? toAccountId : this.toAccountId,
      ownerUserId: ownerUserId is String? ? ownerUserId : this.ownerUserId,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
