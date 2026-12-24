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

/// A refusal the app shows to the person, in Uzbek.
abstract class FamilyException
    implements
        _isc.SerializableException,
        _isc.SerializableModel,
        _isc.ProtocolSerialization {
  FamilyException._({
    required this.reason,
    required this.message,
  });

  factory FamilyException({
    required String reason,
    required String message,
  }) = _FamilyExceptionImpl;

  factory FamilyException.fromJson(Map<String, dynamic> jsonSerialization) {
    return FamilyException(
      reason: jsonSerialization['reason'] as String,
      message: jsonSerialization['message'] as String,
    );
  }

  /// Short machine-readable reason, such as not_in_family or bad_code.
  String reason;

  String message;

  /// Returns a shallow copy of this [FamilyException]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  FamilyException copyWith({
    String? reason,
    String? message,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'FamilyException',
      'reason': reason,
      'message': message,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'FamilyException',
      'reason': reason,
      'message': message,
    };
  }

  @override
  String toString() {
    return 'FamilyException(reason: $reason, message: $message)';
  }
}

class _FamilyExceptionImpl extends FamilyException {
  _FamilyExceptionImpl({
    required String reason,
    required String message,
  }) : super._(
         reason: reason,
         message: message,
       );

  /// Returns a shallow copy of this [FamilyException]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  FamilyException copyWith({
    String? reason,
    String? message,
  }) {
    return FamilyException(
      reason: reason ?? this.reason,
      message: message ?? this.message,
    );
  }
}
