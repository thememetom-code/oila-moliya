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

/// What one member may do with one account, set by hand: none, view or add.
abstract class AccountAccess
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  AccountAccess._({
    this.id,
    required this.familyId,
    required this.memberId,
    required this.accountId,
    required this.level,
  });

  factory AccountAccess({
    int? id,
    required int familyId,
    required int memberId,
    required String accountId,
    required String level,
  }) = _AccountAccessImpl;

  factory AccountAccess.fromJson(Map<String, dynamic> jsonSerialization) {
    return AccountAccess(
      id: jsonSerialization['id'] as int?,
      familyId: jsonSerialization['familyId'] as int,
      memberId: jsonSerialization['memberId'] as int,
      accountId: jsonSerialization['accountId'] as String,
      level: jsonSerialization['level'] as String,
    );
  }

  /// The database id, set if the object has been inserted into the
  /// database or if it has been fetched from the database. Otherwise,
  /// the id will be null.
  int? id;

  int familyId;

  int memberId;

  /// The account's id, made on the phone that created it.
  String accountId;

  String level;

  /// Returns a shallow copy of this [AccountAccess]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  AccountAccess copyWith({
    int? id,
    int? familyId,
    int? memberId,
    String? accountId,
    String? level,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'AccountAccess',
      if (id != null) 'id': id,
      'familyId': familyId,
      'memberId': memberId,
      'accountId': accountId,
      'level': level,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'AccountAccess',
      if (id != null) 'id': id,
      'familyId': familyId,
      'memberId': memberId,
      'accountId': accountId,
      'level': level,
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _AccountAccessImpl extends AccountAccess {
  _AccountAccessImpl({
    int? id,
    required int familyId,
    required int memberId,
    required String accountId,
    required String level,
  }) : super._(
         id: id,
         familyId: familyId,
         memberId: memberId,
         accountId: accountId,
         level: level,
       );

  /// Returns a shallow copy of this [AccountAccess]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  AccountAccess copyWith({
    Object? id = _Undefined,
    int? familyId,
    int? memberId,
    String? accountId,
    String? level,
  }) {
    return AccountAccess(
      id: id is int? ? id : this.id,
      familyId: familyId ?? this.familyId,
      memberId: memberId ?? this.memberId,
      accountId: accountId ?? this.accountId,
      level: level ?? this.level,
    );
  }
}
