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

/// A word the bot learned for a category, from a family member's pick:
/// after "yandex" goes on Transport once, it goes there by itself.
abstract class TelegramWord
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  TelegramWord._({
    this.id,
    required this.familyId,
    required this.word,
    required this.categoryId,
  });

  factory TelegramWord({
    int? id,
    required int familyId,
    required String word,
    required String categoryId,
  }) = _TelegramWordImpl;

  factory TelegramWord.fromJson(Map<String, dynamic> jsonSerialization) {
    return TelegramWord(
      id: jsonSerialization['id'] as int?,
      familyId: jsonSerialization['familyId'] as int,
      word: jsonSerialization['word'] as String,
      categoryId: jsonSerialization['categoryId'] as String,
    );
  }

  /// The database id, set if the object has been inserted into the
  /// database or if it has been fetched from the database. Otherwise,
  /// the id will be null.
  int? id;

  int familyId;

  String word;

  String categoryId;

  /// Returns a shallow copy of this [TelegramWord]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  TelegramWord copyWith({
    int? id,
    int? familyId,
    String? word,
    String? categoryId,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'TelegramWord',
      if (id != null) 'id': id,
      'familyId': familyId,
      'word': word,
      'categoryId': categoryId,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'TelegramWord',
      if (id != null) 'id': id,
      'familyId': familyId,
      'word': word,
      'categoryId': categoryId,
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _TelegramWordImpl extends TelegramWord {
  _TelegramWordImpl({
    int? id,
    required int familyId,
    required String word,
    required String categoryId,
  }) : super._(
         id: id,
         familyId: familyId,
         word: word,
         categoryId: categoryId,
       );

  /// Returns a shallow copy of this [TelegramWord]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  TelegramWord copyWith({
    Object? id = _Undefined,
    int? familyId,
    String? word,
    String? categoryId,
  }) {
    return TelegramWord(
      id: id is int? ? id : this.id,
      familyId: familyId ?? this.familyId,
      word: word ?? this.word,
      categoryId: categoryId ?? this.categoryId,
    );
  }
}
