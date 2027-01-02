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

/// A one-use code from the app that links a Telegram account. Works for 10 minutes.
abstract class TelegramLinkCode
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  TelegramLinkCode._({
    this.id,
    required this.code,
    required this.userId,
    required this.expiresAt,
  });

  factory TelegramLinkCode({
    int? id,
    required String code,
    required _isc.UuidValue userId,
    required DateTime expiresAt,
  }) = _TelegramLinkCodeImpl;

  factory TelegramLinkCode.fromJson(Map<String, dynamic> jsonSerialization) {
    return TelegramLinkCode(
      id: jsonSerialization['id'] as int?,
      code: jsonSerialization['code'] as String,
      userId: _isc.UuidValueJsonExtension.fromJson(jsonSerialization['userId']),
      expiresAt: _isc.DateTimeJsonExtension.fromJson(
        jsonSerialization['expiresAt'],
      ),
    );
  }

  /// The database id, set if the object has been inserted into the
  /// database or if it has been fetched from the database. Otherwise,
  /// the id will be null.
  int? id;

  String code;

  _isc.UuidValue userId;

  DateTime expiresAt;

  /// Returns a shallow copy of this [TelegramLinkCode]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  TelegramLinkCode copyWith({
    int? id,
    String? code,
    _isc.UuidValue? userId,
    DateTime? expiresAt,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'TelegramLinkCode',
      if (id != null) 'id': id,
      'code': code,
      'userId': userId.toJson(),
      'expiresAt': expiresAt.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'TelegramLinkCode',
      if (id != null) 'id': id,
      'code': code,
      'userId': userId.toJson(),
      'expiresAt': expiresAt.toJson(),
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _TelegramLinkCodeImpl extends TelegramLinkCode {
  _TelegramLinkCodeImpl({
    int? id,
    required String code,
    required _isc.UuidValue userId,
    required DateTime expiresAt,
  }) : super._(
         id: id,
         code: code,
         userId: userId,
         expiresAt: expiresAt,
       );

  /// Returns a shallow copy of this [TelegramLinkCode]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  TelegramLinkCode copyWith({
    Object? id = _Undefined,
    String? code,
    _isc.UuidValue? userId,
    DateTime? expiresAt,
  }) {
    return TelegramLinkCode(
      id: id is int? ? id : this.id,
      code: code ?? this.code,
      userId: userId ?? this.userId,
      expiresAt: expiresAt ?? this.expiresAt,
    );
  }
}
