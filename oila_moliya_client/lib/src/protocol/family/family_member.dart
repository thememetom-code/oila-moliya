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

/// One person in a family, with what they may see and do.
abstract class FamilyMember
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  FamilyMember._({
    this.id,
    required this.familyId,
    required this.userId,
    required this.displayName,
    required this.preset,
    required this.seesAllAccounts,
    required this.sharedAccountsLevel,
    required this.canAddEntries,
    required this.canEditOthers,
    required this.canManageSetup,
    required this.canManageMembers,
    required this.canManageBudgets,
    required this.canSeeFullReport,
    int? permissionsVersion,
    DateTime? joinedAt,
    bool? telegramOnly,
  }) : permissionsVersion = permissionsVersion ?? 1,
       joinedAt = joinedAt ?? DateTime.now(),
       telegramOnly = telegramOnly ?? false;

  factory FamilyMember({
    int? id,
    required int familyId,
    required _isc.UuidValue userId,
    required String displayName,
    required String preset,
    required bool seesAllAccounts,
    required String sharedAccountsLevel,
    required bool canAddEntries,
    required bool canEditOthers,
    required bool canManageSetup,
    required bool canManageMembers,
    required bool canManageBudgets,
    required bool canSeeFullReport,
    int? permissionsVersion,
    DateTime? joinedAt,
    bool? telegramOnly,
  }) = _FamilyMemberImpl;

  factory FamilyMember.fromJson(Map<String, dynamic> jsonSerialization) {
    return FamilyMember(
      id: jsonSerialization['id'] as int?,
      familyId: jsonSerialization['familyId'] as int,
      userId: _isc.UuidValueJsonExtension.fromJson(jsonSerialization['userId']),
      displayName: jsonSerialization['displayName'] as String,
      preset: jsonSerialization['preset'] as String,
      seesAllAccounts: _isc.BoolJsonExtension.fromJson(
        jsonSerialization['seesAllAccounts'],
      ),
      sharedAccountsLevel: jsonSerialization['sharedAccountsLevel'] as String,
      canAddEntries: _isc.BoolJsonExtension.fromJson(
        jsonSerialization['canAddEntries'],
      ),
      canEditOthers: _isc.BoolJsonExtension.fromJson(
        jsonSerialization['canEditOthers'],
      ),
      canManageSetup: _isc.BoolJsonExtension.fromJson(
        jsonSerialization['canManageSetup'],
      ),
      canManageMembers: _isc.BoolJsonExtension.fromJson(
        jsonSerialization['canManageMembers'],
      ),
      canManageBudgets: _isc.BoolJsonExtension.fromJson(
        jsonSerialization['canManageBudgets'],
      ),
      canSeeFullReport: _isc.BoolJsonExtension.fromJson(
        jsonSerialization['canSeeFullReport'],
      ),
      permissionsVersion: jsonSerialization['permissionsVersion'] as int?,
      joinedAt: jsonSerialization['joinedAt'] == null
          ? null
          : _isc.DateTimeJsonExtension.fromJson(jsonSerialization['joinedAt']),
      telegramOnly: jsonSerialization['telegramOnly'] == null
          ? null
          : _isc.BoolJsonExtension.fromJson(jsonSerialization['telegramOnly']),
    );
  }

  /// The database id, set if the object has been inserted into the
  /// database or if it has been fetched from the database. Otherwise,
  /// the id will be null.
  int? id;

  int familyId;

  /// The signed-in person (auth user id).
  _isc.UuidValue userId;

  String displayName;

  /// owner, admin, member, child or custom (switches changed by hand).
  String preset;

  /// Sees (and may add to) every account, personal ones included.
  bool seesAllAccounts;

  /// What they get on shared accounts with no setting of their own:
  /// none, view or add.
  String sharedAccountsLevel;

  bool canAddEntries;

  bool canEditOthers;

  /// May add and change accounts, categories and currencies.
  bool canManageSetup;

  bool canManageMembers;

  bool canManageBudgets;

  bool canSeeFullReport;

  /// Goes up whenever what they may see changes, so their phone fetches
  /// everything again.
  int permissionsVersion;

  DateTime joinedAt;

  /// Added by an Admin for the Telegram bot only: no app sign-in.
  bool telegramOnly;

  /// Returns a shallow copy of this [FamilyMember]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  FamilyMember copyWith({
    int? id,
    int? familyId,
    _isc.UuidValue? userId,
    String? displayName,
    String? preset,
    bool? seesAllAccounts,
    String? sharedAccountsLevel,
    bool? canAddEntries,
    bool? canEditOthers,
    bool? canManageSetup,
    bool? canManageMembers,
    bool? canManageBudgets,
    bool? canSeeFullReport,
    int? permissionsVersion,
    DateTime? joinedAt,
    bool? telegramOnly,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'FamilyMember',
      if (id != null) 'id': id,
      'familyId': familyId,
      'userId': userId.toJson(),
      'displayName': displayName,
      'preset': preset,
      'seesAllAccounts': seesAllAccounts,
      'sharedAccountsLevel': sharedAccountsLevel,
      'canAddEntries': canAddEntries,
      'canEditOthers': canEditOthers,
      'canManageSetup': canManageSetup,
      'canManageMembers': canManageMembers,
      'canManageBudgets': canManageBudgets,
      'canSeeFullReport': canSeeFullReport,
      'permissionsVersion': permissionsVersion,
      'joinedAt': joinedAt.toJson(),
      'telegramOnly': telegramOnly,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'FamilyMember',
      if (id != null) 'id': id,
      'familyId': familyId,
      'userId': userId.toJson(),
      'displayName': displayName,
      'preset': preset,
      'seesAllAccounts': seesAllAccounts,
      'sharedAccountsLevel': sharedAccountsLevel,
      'canAddEntries': canAddEntries,
      'canEditOthers': canEditOthers,
      'canManageSetup': canManageSetup,
      'canManageMembers': canManageMembers,
      'canManageBudgets': canManageBudgets,
      'canSeeFullReport': canSeeFullReport,
      'permissionsVersion': permissionsVersion,
      'joinedAt': joinedAt.toJson(),
      'telegramOnly': telegramOnly,
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _FamilyMemberImpl extends FamilyMember {
  _FamilyMemberImpl({
    int? id,
    required int familyId,
    required _isc.UuidValue userId,
    required String displayName,
    required String preset,
    required bool seesAllAccounts,
    required String sharedAccountsLevel,
    required bool canAddEntries,
    required bool canEditOthers,
    required bool canManageSetup,
    required bool canManageMembers,
    required bool canManageBudgets,
    required bool canSeeFullReport,
    int? permissionsVersion,
    DateTime? joinedAt,
    bool? telegramOnly,
  }) : super._(
         id: id,
         familyId: familyId,
         userId: userId,
         displayName: displayName,
         preset: preset,
         seesAllAccounts: seesAllAccounts,
         sharedAccountsLevel: sharedAccountsLevel,
         canAddEntries: canAddEntries,
         canEditOthers: canEditOthers,
         canManageSetup: canManageSetup,
         canManageMembers: canManageMembers,
         canManageBudgets: canManageBudgets,
         canSeeFullReport: canSeeFullReport,
         permissionsVersion: permissionsVersion,
         joinedAt: joinedAt,
         telegramOnly: telegramOnly,
       );

  /// Returns a shallow copy of this [FamilyMember]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  FamilyMember copyWith({
    Object? id = _Undefined,
    int? familyId,
    _isc.UuidValue? userId,
    String? displayName,
    String? preset,
    bool? seesAllAccounts,
    String? sharedAccountsLevel,
    bool? canAddEntries,
    bool? canEditOthers,
    bool? canManageSetup,
    bool? canManageMembers,
    bool? canManageBudgets,
    bool? canSeeFullReport,
    int? permissionsVersion,
    DateTime? joinedAt,
    bool? telegramOnly,
  }) {
    return FamilyMember(
      id: id is int? ? id : this.id,
      familyId: familyId ?? this.familyId,
      userId: userId ?? this.userId,
      displayName: displayName ?? this.displayName,
      preset: preset ?? this.preset,
      seesAllAccounts: seesAllAccounts ?? this.seesAllAccounts,
      sharedAccountsLevel: sharedAccountsLevel ?? this.sharedAccountsLevel,
      canAddEntries: canAddEntries ?? this.canAddEntries,
      canEditOthers: canEditOthers ?? this.canEditOthers,
      canManageSetup: canManageSetup ?? this.canManageSetup,
      canManageMembers: canManageMembers ?? this.canManageMembers,
      canManageBudgets: canManageBudgets ?? this.canManageBudgets,
      canSeeFullReport: canSeeFullReport ?? this.canSeeFullReport,
      permissionsVersion: permissionsVersion ?? this.permissionsVersion,
      joinedAt: joinedAt ?? this.joinedAt,
      telegramOnly: telegramOnly ?? this.telegramOnly,
    );
  }
}
