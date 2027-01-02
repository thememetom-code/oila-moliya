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

/// What the app's Telegram screen shows.
abstract class TelegramState
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  TelegramState._({
    required this.botReady,
    this.botUsername,
    required this.linked,
    this.telegramName,
    this.linkedAt,
    this.code,
    this.codeExpiresAt,
  });

  factory TelegramState({
    required bool botReady,
    String? botUsername,
    required bool linked,
    String? telegramName,
    DateTime? linkedAt,
    String? code,
    DateTime? codeExpiresAt,
  }) = _TelegramStateImpl;

  factory TelegramState.fromJson(Map<String, dynamic> jsonSerialization) {
    return TelegramState(
      botReady: _isc.BoolJsonExtension.fromJson(jsonSerialization['botReady']),
      botUsername: jsonSerialization['botUsername'] as String?,
      linked: _isc.BoolJsonExtension.fromJson(jsonSerialization['linked']),
      telegramName: jsonSerialization['telegramName'] as String?,
      linkedAt: jsonSerialization['linkedAt'] == null
          ? null
          : _isc.DateTimeJsonExtension.fromJson(jsonSerialization['linkedAt']),
      code: jsonSerialization['code'] as String?,
      codeExpiresAt: jsonSerialization['codeExpiresAt'] == null
          ? null
          : _isc.DateTimeJsonExtension.fromJson(
              jsonSerialization['codeExpiresAt'],
            ),
    );
  }

  /// The server has a bot token and the bot answers.
  bool botReady;

  /// The bot's @username, without the @.
  String? botUsername;

  bool linked;

  String? telegramName;

  DateTime? linkedAt;

  /// A fresh link code, only right after the app asked for one.
  String? code;

  DateTime? codeExpiresAt;

  /// Returns a shallow copy of this [TelegramState]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  TelegramState copyWith({
    bool? botReady,
    String? botUsername,
    bool? linked,
    String? telegramName,
    DateTime? linkedAt = const _isc.$UndefinedDateTime(),
    String? code,
    DateTime? codeExpiresAt = const _isc.$UndefinedDateTime(),
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'TelegramState',
      'botReady': botReady,
      if (botUsername != null) 'botUsername': botUsername,
      'linked': linked,
      if (telegramName != null) 'telegramName': telegramName,
      if (linkedAt != null) 'linkedAt': linkedAt?.toJson(),
      if (code != null) 'code': code,
      if (codeExpiresAt != null) 'codeExpiresAt': codeExpiresAt?.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'TelegramState',
      'botReady': botReady,
      if (botUsername != null) 'botUsername': botUsername,
      'linked': linked,
      if (telegramName != null) 'telegramName': telegramName,
      if (linkedAt != null) 'linkedAt': linkedAt?.toJson(),
      if (code != null) 'code': code,
      if (codeExpiresAt != null) 'codeExpiresAt': codeExpiresAt?.toJson(),
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _TelegramStateImpl extends TelegramState {
  _TelegramStateImpl({
    required bool botReady,
    String? botUsername,
    required bool linked,
    String? telegramName,
    DateTime? linkedAt,
    String? code,
    DateTime? codeExpiresAt,
  }) : super._(
         botReady: botReady,
         botUsername: botUsername,
         linked: linked,
         telegramName: telegramName,
         linkedAt: linkedAt,
         code: code,
         codeExpiresAt: codeExpiresAt,
       );

  /// Returns a shallow copy of this [TelegramState]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  TelegramState copyWith({
    bool? botReady,
    Object? botUsername = _Undefined,
    bool? linked,
    Object? telegramName = _Undefined,
    DateTime? linkedAt = const _isc.$UndefinedDateTime(),
    Object? code = _Undefined,
    DateTime? codeExpiresAt = const _isc.$UndefinedDateTime(),
  }) {
    return TelegramState(
      botReady: botReady ?? this.botReady,
      botUsername: botUsername is String? ? botUsername : this.botUsername,
      linked: linked ?? this.linked,
      telegramName: telegramName is String? ? telegramName : this.telegramName,
      linkedAt: linkedAt is _isc.UndefinedSentinel ? this.linkedAt : linkedAt,
      code: code is String? ? code : this.code,
      codeExpiresAt: codeExpiresAt is _isc.UndefinedSentinel
          ? this.codeExpiresAt
          : codeExpiresAt,
    );
  }
}
