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

/// A family: everyone in it shares one money book.
abstract class Family
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  Family._({
    this.id,
    required this.name,
    required this.ownerUserId,
    required this.inviteCode,
    this.mainCurrencyId,
    int? changeCounter,
    DateTime? createdAt,
  }) : changeCounter = changeCounter ?? 0,
       createdAt = createdAt ?? DateTime.now();

  factory Family({
    int? id,
    required String name,
    required _isc.UuidValue ownerUserId,
    required String inviteCode,
    String? mainCurrencyId,
    int? changeCounter,
    DateTime? createdAt,
  }) = _FamilyImpl;

  factory Family.fromJson(Map<String, dynamic> jsonSerialization) {
    return Family(
      id: jsonSerialization['id'] as int?,
      name: jsonSerialization['name'] as String,
      ownerUserId: _isc.UuidValueJsonExtension.fromJson(
        jsonSerialization['ownerUserId'],
      ),
      inviteCode: jsonSerialization['inviteCode'] as String,
      mainCurrencyId: jsonSerialization['mainCurrencyId'] as String?,
      changeCounter: jsonSerialization['changeCounter'] as int?,
      createdAt: jsonSerialization['createdAt'] == null
          ? null
          : _isc.DateTimeJsonExtension.fromJson(jsonSerialization['createdAt']),
    );
  }

  /// The database id, set if the object has been inserted into the
  /// database or if it has been fetched from the database. Otherwise,
  /// the id will be null.
  int? id;

  String name;

  /// The person who created the family. They always see and may do everything.
  _isc.UuidValue ownerUserId;

  /// The code others type to join. The owner can make a new one.
  String inviteCode;

  /// The id (made on the owner's phone) of the currency reports are shown in.
  String? mainCurrencyId;

  /// Counts saved changes. Each saved record gets the next number, so a phone
  /// fetches only what changed since its last sync.
  int changeCounter;

  DateTime createdAt;

  /// Returns a shallow copy of this [Family]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  Family copyWith({
    int? id,
    String? name,
    _isc.UuidValue? ownerUserId,
    String? inviteCode,
    String? mainCurrencyId,
    int? changeCounter,
    DateTime? createdAt,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'Family',
      if (id != null) 'id': id,
      'name': name,
      'ownerUserId': ownerUserId.toJson(),
      'inviteCode': inviteCode,
      if (mainCurrencyId != null) 'mainCurrencyId': mainCurrencyId,
      'changeCounter': changeCounter,
      'createdAt': createdAt.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'Family',
      if (id != null) 'id': id,
      'name': name,
      'ownerUserId': ownerUserId.toJson(),
      'inviteCode': inviteCode,
      if (mainCurrencyId != null) 'mainCurrencyId': mainCurrencyId,
      'changeCounter': changeCounter,
      'createdAt': createdAt.toJson(),
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _FamilyImpl extends Family {
  _FamilyImpl({
    int? id,
    required String name,
    required _isc.UuidValue ownerUserId,
    required String inviteCode,
    String? mainCurrencyId,
    int? changeCounter,
    DateTime? createdAt,
  }) : super._(
         id: id,
         name: name,
         ownerUserId: ownerUserId,
         inviteCode: inviteCode,
         mainCurrencyId: mainCurrencyId,
         changeCounter: changeCounter,
         createdAt: createdAt,
       );

  /// Returns a shallow copy of this [Family]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  Family copyWith({
    Object? id = _Undefined,
    String? name,
    _isc.UuidValue? ownerUserId,
    String? inviteCode,
    Object? mainCurrencyId = _Undefined,
    int? changeCounter,
    DateTime? createdAt,
  }) {
    return Family(
      id: id is int? ? id : this.id,
      name: name ?? this.name,
      ownerUserId: ownerUserId ?? this.ownerUserId,
      inviteCode: inviteCode ?? this.inviteCode,
      mainCurrencyId: mainCurrencyId is String?
          ? mainCurrencyId
          : this.mainCurrencyId,
      changeCounter: changeCounter ?? this.changeCounter,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
