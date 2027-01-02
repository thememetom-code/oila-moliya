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
import 'package:oila_moliya_client/src/protocol/protocol.dart' as _ix0n1c43;
import 'package:serverpod_client/serverpod_client.dart' as _isc;
import '../family/account_access.dart' as _ic3ohjdk;
import '../family/family_member.dart' as _i3w7muzv;

/// What a phone needs to know about its family.
abstract class FamilyState
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  FamilyState._({
    required this.familyId,
    required this.name,
    this.mainCurrencyId,
    required this.ownerUserId,
    this.inviteCode,
    required this.me,
    required this.members,
    required this.access,
    this.telegramLinked,
  });

  factory FamilyState({
    required int familyId,
    required String name,
    String? mainCurrencyId,
    required _isc.UuidValue ownerUserId,
    String? inviteCode,
    required _i3w7muzv.FamilyMember me,
    required List<_i3w7muzv.FamilyMember> members,
    required List<_ic3ohjdk.AccountAccess> access,
    bool? telegramLinked,
  }) = _FamilyStateImpl;

  factory FamilyState.fromJson(Map<String, dynamic> jsonSerialization) {
    return FamilyState(
      familyId: jsonSerialization['familyId'] as int,
      name: jsonSerialization['name'] as String,
      mainCurrencyId: jsonSerialization['mainCurrencyId'] as String?,
      ownerUserId: _isc.UuidValueJsonExtension.fromJson(
        jsonSerialization['ownerUserId'],
      ),
      inviteCode: jsonSerialization['inviteCode'] as String?,
      me: _ix0n1c43.Protocol().deserialize<_i3w7muzv.FamilyMember>(
        jsonSerialization['me'],
      ),
      members: _ix0n1c43.Protocol().deserialize<List<_i3w7muzv.FamilyMember>>(
        jsonSerialization['members'],
      ),
      access: _ix0n1c43.Protocol().deserialize<List<_ic3ohjdk.AccountAccess>>(
        jsonSerialization['access'],
      ),
      telegramLinked: jsonSerialization['telegramLinked'] == null
          ? null
          : _isc.BoolJsonExtension.fromJson(
              jsonSerialization['telegramLinked'],
            ),
    );
  }

  int familyId;

  String name;

  String? mainCurrencyId;

  _isc.UuidValue ownerUserId;

  /// Only for members who may manage members.
  String? inviteCode;

  _i3w7muzv.FamilyMember me;

  List<_i3w7muzv.FamilyMember> members;

  /// Access set by hand: the caller's own, or everyone's for managers.
  List<_ic3ohjdk.AccountAccess> access;

  /// The caller has linked Telegram, so their reminders come from the bot
  /// and the phone sets none (stage 4 of the bot).
  bool? telegramLinked;

  /// Returns a shallow copy of this [FamilyState]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  FamilyState copyWith({
    int? familyId,
    String? name,
    String? mainCurrencyId,
    _isc.UuidValue? ownerUserId,
    String? inviteCode,
    _i3w7muzv.FamilyMember? me,
    List<_i3w7muzv.FamilyMember>? members,
    List<_ic3ohjdk.AccountAccess>? access,
    bool? telegramLinked,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'FamilyState',
      'familyId': familyId,
      'name': name,
      if (mainCurrencyId != null) 'mainCurrencyId': mainCurrencyId,
      'ownerUserId': ownerUserId.toJson(),
      if (inviteCode != null) 'inviteCode': inviteCode,
      'me': me.toJson(),
      'members': members.toJson(valueToJson: (v) => v.toJson()),
      'access': access.toJson(valueToJson: (v) => v.toJson()),
      if (telegramLinked != null) 'telegramLinked': telegramLinked,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'FamilyState',
      'familyId': familyId,
      'name': name,
      if (mainCurrencyId != null) 'mainCurrencyId': mainCurrencyId,
      'ownerUserId': ownerUserId.toJson(),
      if (inviteCode != null) 'inviteCode': inviteCode,
      'me': me.toJsonForProtocol(),
      'members': members.toJson(valueToJson: (v) => v.toJsonForProtocol()),
      'access': access.toJson(valueToJson: (v) => v.toJsonForProtocol()),
      if (telegramLinked != null) 'telegramLinked': telegramLinked,
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _FamilyStateImpl extends FamilyState {
  _FamilyStateImpl({
    required int familyId,
    required String name,
    String? mainCurrencyId,
    required _isc.UuidValue ownerUserId,
    String? inviteCode,
    required _i3w7muzv.FamilyMember me,
    required List<_i3w7muzv.FamilyMember> members,
    required List<_ic3ohjdk.AccountAccess> access,
    bool? telegramLinked,
  }) : super._(
         familyId: familyId,
         name: name,
         mainCurrencyId: mainCurrencyId,
         ownerUserId: ownerUserId,
         inviteCode: inviteCode,
         me: me,
         members: members,
         access: access,
         telegramLinked: telegramLinked,
       );

  /// Returns a shallow copy of this [FamilyState]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  FamilyState copyWith({
    int? familyId,
    String? name,
    Object? mainCurrencyId = _Undefined,
    _isc.UuidValue? ownerUserId,
    Object? inviteCode = _Undefined,
    _i3w7muzv.FamilyMember? me,
    List<_i3w7muzv.FamilyMember>? members,
    List<_ic3ohjdk.AccountAccess>? access,
    Object? telegramLinked = _Undefined,
  }) {
    return FamilyState(
      familyId: familyId ?? this.familyId,
      name: name ?? this.name,
      mainCurrencyId: mainCurrencyId is String?
          ? mainCurrencyId
          : this.mainCurrencyId,
      ownerUserId: ownerUserId ?? this.ownerUserId,
      inviteCode: inviteCode is String? ? inviteCode : this.inviteCode,
      me: me ?? this.me.copyWith(),
      members: members ?? this.members.map((e0) => e0.copyWith()).toList(),
      access: access ?? this.access.map((e0) => e0.copyWith()).toList(),
      telegramLinked: telegramLinked is bool?
          ? telegramLinked
          : this.telegramLinked,
    );
  }
}
