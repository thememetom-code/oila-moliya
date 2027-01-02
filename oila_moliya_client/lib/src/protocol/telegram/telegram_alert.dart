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

/// A reminder the bot has sent, or one put off until a later day, so each is
/// sent once even when the server restarts.
abstract class TelegramAlert
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  TelegramAlert._({
    this.id,
    required this.userId,
    required this.key,
    this.dueDay,
    this.sentAt,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  factory TelegramAlert({
    int? id,
    required _isc.UuidValue userId,
    required String key,
    String? dueDay,
    DateTime? sentAt,
    DateTime? createdAt,
  }) = _TelegramAlertImpl;

  factory TelegramAlert.fromJson(Map<String, dynamic> jsonSerialization) {
    return TelegramAlert(
      id: jsonSerialization['id'] as int?,
      userId: _isc.UuidValueJsonExtension.fromJson(jsonSerialization['userId']),
      key: jsonSerialization['key'] as String,
      dueDay: jsonSerialization['dueDay'] as String?,
      sentAt: jsonSerialization['sentAt'] == null
          ? null
          : _isc.DateTimeJsonExtension.fromJson(jsonSerialization['sentAt']),
      createdAt: jsonSerialization['createdAt'] == null
          ? null
          : _isc.DateTimeJsonExtension.fromJson(jsonSerialization['createdAt']),
    );
  }

  /// The database id, set if the object has been inserted into the
  /// database or if it has been fetched from the database. Otherwise,
  /// the id will be null.
  int? id;

  /// The family member (auth user id) it is for.
  _isc.UuidValue userId;

  /// What it is about, e.g. rec:<entry id>, debt:<id>:<day>:day,
  /// budget:<category>:<month>:80, week:<day>, later:debt:<id>.
  String key;

  /// For a reminder put off with Keyinroq: the Tashkent day (YYYY-MM-DD)
  /// to send it again.
  String? dueDay;

  /// When it was sent; empty while it waits for dueDay.
  DateTime? sentAt;

  DateTime createdAt;

  /// Returns a shallow copy of this [TelegramAlert]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  TelegramAlert copyWith({
    int? id,
    _isc.UuidValue? userId,
    String? key,
    String? dueDay,
    DateTime? sentAt = const _isc.$UndefinedDateTime(),
    DateTime? createdAt,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'TelegramAlert',
      if (id != null) 'id': id,
      'userId': userId.toJson(),
      'key': key,
      if (dueDay != null) 'dueDay': dueDay,
      if (sentAt != null) 'sentAt': sentAt?.toJson(),
      'createdAt': createdAt.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'TelegramAlert',
      if (id != null) 'id': id,
      'userId': userId.toJson(),
      'key': key,
      if (dueDay != null) 'dueDay': dueDay,
      if (sentAt != null) 'sentAt': sentAt?.toJson(),
      'createdAt': createdAt.toJson(),
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _TelegramAlertImpl extends TelegramAlert {
  _TelegramAlertImpl({
    int? id,
    required _isc.UuidValue userId,
    required String key,
    String? dueDay,
    DateTime? sentAt,
    DateTime? createdAt,
  }) : super._(
         id: id,
         userId: userId,
         key: key,
         dueDay: dueDay,
         sentAt: sentAt,
         createdAt: createdAt,
       );

  /// Returns a shallow copy of this [TelegramAlert]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  TelegramAlert copyWith({
    Object? id = _Undefined,
    _isc.UuidValue? userId,
    String? key,
    Object? dueDay = _Undefined,
    DateTime? sentAt = const _isc.$UndefinedDateTime(),
    DateTime? createdAt,
  }) {
    return TelegramAlert(
      id: id is int? ? id : this.id,
      userId: userId ?? this.userId,
      key: key ?? this.key,
      dueDay: dueDay is String? ? dueDay : this.dueDay,
      sentAt: sentAt is _isc.UndefinedSentinel ? this.sentAt : sentAt,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
