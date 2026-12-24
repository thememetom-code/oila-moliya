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

/// How much the whole family spent in one category and currency in a
/// stretch of days. Sent without the entries behind it.
abstract class CategorySpent
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  CategorySpent._({
    required this.categoryId,
    required this.currencyId,
    required this.amount,
  });

  factory CategorySpent({
    required String categoryId,
    required String currencyId,
    required int amount,
  }) = _CategorySpentImpl;

  factory CategorySpent.fromJson(Map<String, dynamic> jsonSerialization) {
    return CategorySpent(
      categoryId: jsonSerialization['categoryId'] as String,
      currencyId: jsonSerialization['currencyId'] as String,
      amount: jsonSerialization['amount'] as int,
    );
  }

  String categoryId;

  String currencyId;

  int amount;

  /// Returns a shallow copy of this [CategorySpent]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  CategorySpent copyWith({
    String? categoryId,
    String? currencyId,
    int? amount,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'CategorySpent',
      'categoryId': categoryId,
      'currencyId': currencyId,
      'amount': amount,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'CategorySpent',
      'categoryId': categoryId,
      'currencyId': currencyId,
      'amount': amount,
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _CategorySpentImpl extends CategorySpent {
  _CategorySpentImpl({
    required String categoryId,
    required String currencyId,
    required int amount,
  }) : super._(
         categoryId: categoryId,
         currencyId: currencyId,
         amount: amount,
       );

  /// Returns a shallow copy of this [CategorySpent]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  CategorySpent copyWith({
    String? categoryId,
    String? currencyId,
    int? amount,
  }) {
    return CategorySpent(
      categoryId: categoryId ?? this.categoryId,
      currencyId: currencyId ?? this.currencyId,
      amount: amount ?? this.amount,
    );
  }
}
