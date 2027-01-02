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

/// A store cheque already entered by someone in the family, in the app or in
/// the bot, so a second scan of it gets a warning.
abstract class ChequeSeen
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  ChequeSeen._({
    this.id,
    required this.familyId,
    required this.key,
    required this.userId,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  factory ChequeSeen({
    int? id,
    required int familyId,
    required String key,
    required _isc.UuidValue userId,
    DateTime? createdAt,
  }) = _ChequeSeenImpl;

  factory ChequeSeen.fromJson(Map<String, dynamic> jsonSerialization) {
    return ChequeSeen(
      id: jsonSerialization['id'] as int?,
      familyId: jsonSerialization['familyId'] as int,
      key: jsonSerialization['key'] as String,
      userId: _isc.UuidValueJsonExtension.fromJson(jsonSerialization['userId']),
      createdAt: jsonSerialization['createdAt'] == null
          ? null
          : _isc.DateTimeJsonExtension.fromJson(jsonSerialization['createdAt']),
    );
  }

  /// The database id, set if the object has been inserted into the
  /// database or if it has been fetched from the database. Otherwise,
  /// the id will be null.
  int? id;

  int familyId;

  /// The cash register and the cheque number from the QR code: "t/r".
  String key;

  /// Auth user id of whoever entered it.
  _isc.UuidValue userId;

  DateTime createdAt;

  /// Returns a shallow copy of this [ChequeSeen]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  ChequeSeen copyWith({
    int? id,
    int? familyId,
    String? key,
    _isc.UuidValue? userId,
    DateTime? createdAt,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'ChequeSeen',
      if (id != null) 'id': id,
      'familyId': familyId,
      'key': key,
      'userId': userId.toJson(),
      'createdAt': createdAt.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'ChequeSeen',
      if (id != null) 'id': id,
      'familyId': familyId,
      'key': key,
      'userId': userId.toJson(),
      'createdAt': createdAt.toJson(),
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _ChequeSeenImpl extends ChequeSeen {
  _ChequeSeenImpl({
    int? id,
    required int familyId,
    required String key,
    required _isc.UuidValue userId,
    DateTime? createdAt,
  }) : super._(
         id: id,
         familyId: familyId,
         key: key,
         userId: userId,
         createdAt: createdAt,
       );

  /// Returns a shallow copy of this [ChequeSeen]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  ChequeSeen copyWith({
    Object? id = _Undefined,
    int? familyId,
    String? key,
    _isc.UuidValue? userId,
    DateTime? createdAt,
  }) {
    return ChequeSeen(
      id: id is int? ? id : this.id,
      familyId: familyId ?? this.familyId,
      key: key ?? this.key,
      userId: userId ?? this.userId,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
