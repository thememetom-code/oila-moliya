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

/// The whole family's income or spending in one month, added up per
/// category, currency and the member who made the entries. Sent without the
/// entries behind it.
abstract class ReportTotal
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  ReportTotal._({
    required this.monthIndex,
    required this.type,
    this.categoryId,
    required this.currencyId,
    required this.createdBy,
    required this.amount,
  });

  factory ReportTotal({
    required int monthIndex,
    required String type,
    String? categoryId,
    required String currencyId,
    required String createdBy,
    required int amount,
  }) = _ReportTotalImpl;

  factory ReportTotal.fromJson(Map<String, dynamic> jsonSerialization) {
    return ReportTotal(
      monthIndex: jsonSerialization['monthIndex'] as int,
      type: jsonSerialization['type'] as String,
      categoryId: jsonSerialization['categoryId'] as String?,
      currencyId: jsonSerialization['currencyId'] as String,
      createdBy: jsonSerialization['createdBy'] as String,
      amount: jsonSerialization['amount'] as int,
    );
  }

  /// Which month of the request, counted from 0.
  int monthIndex;

  /// expense or income.
  String type;

  String? categoryId;

  String currencyId;

  /// The auth user id of the member who made the entries.
  String createdBy;

  int amount;

  /// Returns a shallow copy of this [ReportTotal]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  ReportTotal copyWith({
    int? monthIndex,
    String? type,
    String? categoryId,
    String? currencyId,
    String? createdBy,
    int? amount,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'ReportTotal',
      'monthIndex': monthIndex,
      'type': type,
      if (categoryId != null) 'categoryId': categoryId,
      'currencyId': currencyId,
      'createdBy': createdBy,
      'amount': amount,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'ReportTotal',
      'monthIndex': monthIndex,
      'type': type,
      if (categoryId != null) 'categoryId': categoryId,
      'currencyId': currencyId,
      'createdBy': createdBy,
      'amount': amount,
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _ReportTotalImpl extends ReportTotal {
  _ReportTotalImpl({
    required int monthIndex,
    required String type,
    String? categoryId,
    required String currencyId,
    required String createdBy,
    required int amount,
  }) : super._(
         monthIndex: monthIndex,
         type: type,
         categoryId: categoryId,
         currencyId: currencyId,
         createdBy: createdBy,
         amount: amount,
       );

  /// Returns a shallow copy of this [ReportTotal]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  ReportTotal copyWith({
    int? monthIndex,
    String? type,
    Object? categoryId = _Undefined,
    String? currencyId,
    String? createdBy,
    int? amount,
  }) {
    return ReportTotal(
      monthIndex: monthIndex ?? this.monthIndex,
      type: type ?? this.type,
      categoryId: categoryId is String? ? categoryId : this.categoryId,
      currencyId: currencyId ?? this.currencyId,
      createdBy: createdBy ?? this.createdBy,
      amount: amount ?? this.amount,
    );
  }
}
