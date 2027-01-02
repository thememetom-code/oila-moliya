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

/// What a bot message's buttons act on, or what the bot waits for the person
/// to type next. Button data in Telegram is short, so it holds only this
/// row's id and a choice number.
abstract class TelegramPending
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  TelegramPending._({
    this.id,
    required this.telegramUserId,
    required this.kind,
    required this.data,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  factory TelegramPending({
    int? id,
    required int telegramUserId,
    required String kind,
    required String data,
    DateTime? createdAt,
  }) = _TelegramPendingImpl;

  factory TelegramPending.fromJson(Map<String, dynamic> jsonSerialization) {
    return TelegramPending(
      id: jsonSerialization['id'] as int?,
      telegramUserId: jsonSerialization['telegramUserId'] as int,
      kind: jsonSerialization['kind'] as String,
      data: jsonSerialization['data'] as String,
      createdAt: jsonSerialization['createdAt'] == null
          ? null
          : _isc.DateTimeJsonExtension.fromJson(jsonSerialization['createdAt']),
    );
  }

  /// The database id, set if the object has been inserted into the
  /// database or if it has been fetched from the database. Otherwise,
  /// the id will be null.
  int? id;

  int telegramUserId;

  /// entry (buttons under a saved entry), pick (a list to choose from),
  /// guided (the step-by-step Qoʻshish), note or amount (waiting for text).
  String kind;

  /// JSON with the entry id, the choices and the step.
  String data;

  DateTime createdAt;

  /// Returns a shallow copy of this [TelegramPending]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  TelegramPending copyWith({
    int? id,
    int? telegramUserId,
    String? kind,
    String? data,
    DateTime? createdAt,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'TelegramPending',
      if (id != null) 'id': id,
      'telegramUserId': telegramUserId,
      'kind': kind,
      'data': data,
      'createdAt': createdAt.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'TelegramPending',
      if (id != null) 'id': id,
      'telegramUserId': telegramUserId,
      'kind': kind,
      'data': data,
      'createdAt': createdAt.toJson(),
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _TelegramPendingImpl extends TelegramPending {
  _TelegramPendingImpl({
    int? id,
    required int telegramUserId,
    required String kind,
    required String data,
    DateTime? createdAt,
  }) : super._(
         id: id,
         telegramUserId: telegramUserId,
         kind: kind,
         data: data,
         createdAt: createdAt,
       );

  /// Returns a shallow copy of this [TelegramPending]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  TelegramPending copyWith({
    Object? id = _Undefined,
    int? telegramUserId,
    String? kind,
    String? data,
    DateTime? createdAt,
  }) {
    return TelegramPending(
      id: id is int? ? id : this.id,
      telegramUserId: telegramUserId ?? this.telegramUserId,
      kind: kind ?? this.kind,
      data: data ?? this.data,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
