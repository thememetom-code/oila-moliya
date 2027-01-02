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

/// A family member's Telegram account, linked once with a code from the app.
abstract class TelegramLink
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  TelegramLink._({
    this.id,
    required this.telegramUserId,
    required this.chatId,
    required this.userId,
    required this.familyId,
    required this.telegramName,
    this.defaultAccountId,
    DateTime? linkedAt,
  }) : linkedAt = linkedAt ?? DateTime.now();

  factory TelegramLink({
    int? id,
    required int telegramUserId,
    required int chatId,
    required _isc.UuidValue userId,
    required int familyId,
    required String telegramName,
    String? defaultAccountId,
    DateTime? linkedAt,
  }) = _TelegramLinkImpl;

  factory TelegramLink.fromJson(Map<String, dynamic> jsonSerialization) {
    return TelegramLink(
      id: jsonSerialization['id'] as int?,
      telegramUserId: jsonSerialization['telegramUserId'] as int,
      chatId: jsonSerialization['chatId'] as int,
      userId: _isc.UuidValueJsonExtension.fromJson(jsonSerialization['userId']),
      familyId: jsonSerialization['familyId'] as int,
      telegramName: jsonSerialization['telegramName'] as String,
      defaultAccountId: jsonSerialization['defaultAccountId'] as String?,
      linkedAt: jsonSerialization['linkedAt'] == null
          ? null
          : _isc.DateTimeJsonExtension.fromJson(jsonSerialization['linkedAt']),
    );
  }

  /// The database id, set if the object has been inserted into the
  /// database or if it has been fetched from the database. Otherwise,
  /// the id will be null.
  int? id;

  /// Telegram's id of the person (from the bot's updates).
  int telegramUserId;

  /// The private chat with the bot, where its messages go.
  int chatId;

  /// The signed-in person (auth user id) this Telegram account acts as.
  _isc.UuidValue userId;

  int familyId;

  /// Shown in the app: @username, or the first name when there is none.
  String telegramName;

  /// The account quick entries use, picked once in the bot (stage 2).
  String? defaultAccountId;

  DateTime linkedAt;

  /// Returns a shallow copy of this [TelegramLink]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  TelegramLink copyWith({
    int? id,
    int? telegramUserId,
    int? chatId,
    _isc.UuidValue? userId,
    int? familyId,
    String? telegramName,
    String? defaultAccountId,
    DateTime? linkedAt,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'TelegramLink',
      if (id != null) 'id': id,
      'telegramUserId': telegramUserId,
      'chatId': chatId,
      'userId': userId.toJson(),
      'familyId': familyId,
      'telegramName': telegramName,
      if (defaultAccountId != null) 'defaultAccountId': defaultAccountId,
      'linkedAt': linkedAt.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'TelegramLink',
      if (id != null) 'id': id,
      'telegramUserId': telegramUserId,
      'chatId': chatId,
      'userId': userId.toJson(),
      'familyId': familyId,
      'telegramName': telegramName,
      if (defaultAccountId != null) 'defaultAccountId': defaultAccountId,
      'linkedAt': linkedAt.toJson(),
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _TelegramLinkImpl extends TelegramLink {
  _TelegramLinkImpl({
    int? id,
    required int telegramUserId,
    required int chatId,
    required _isc.UuidValue userId,
    required int familyId,
    required String telegramName,
    String? defaultAccountId,
    DateTime? linkedAt,
  }) : super._(
         id: id,
         telegramUserId: telegramUserId,
         chatId: chatId,
         userId: userId,
         familyId: familyId,
         telegramName: telegramName,
         defaultAccountId: defaultAccountId,
         linkedAt: linkedAt,
       );

  /// Returns a shallow copy of this [TelegramLink]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  TelegramLink copyWith({
    Object? id = _Undefined,
    int? telegramUserId,
    int? chatId,
    _isc.UuidValue? userId,
    int? familyId,
    String? telegramName,
    Object? defaultAccountId = _Undefined,
    DateTime? linkedAt,
  }) {
    return TelegramLink(
      id: id is int? ? id : this.id,
      telegramUserId: telegramUserId ?? this.telegramUserId,
      chatId: chatId ?? this.chatId,
      userId: userId ?? this.userId,
      familyId: familyId ?? this.familyId,
      telegramName: telegramName ?? this.telegramName,
      defaultAccountId: defaultAccountId is String?
          ? defaultAccountId
          : this.defaultAccountId,
      linkedAt: linkedAt ?? this.linkedAt,
    );
  }
}
