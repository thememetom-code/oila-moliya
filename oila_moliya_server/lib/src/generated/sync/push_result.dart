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
import 'package:oila_moliya_server/src/generated/protocol.dart' as _ibe2g88r;
import 'package:serverpod/serverpod.dart' as _is;

/// Which sent records were saved and which were refused.
abstract class PushResult
    implements _is.SerializableModel, _is.ProtocolSerialization {
  PushResult._({
    required this.accepted,
    required this.rejected,
  });

  factory PushResult({
    required List<String> accepted,
    required List<String> rejected,
  }) = _PushResultImpl;

  factory PushResult.fromJson(Map<String, dynamic> jsonSerialization) {
    return PushResult(
      accepted: _ibe2g88r.Protocol().deserialize<List<String>>(
        jsonSerialization['accepted'],
      ),
      rejected: _ibe2g88r.Protocol().deserialize<List<String>>(
        jsonSerialization['rejected'],
      ),
    );
  }

  List<String> accepted;

  List<String> rejected;

  /// Returns a shallow copy of this [PushResult]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  PushResult copyWith({
    List<String>? accepted,
    List<String>? rejected,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'PushResult',
      'accepted': accepted.toJson(),
      'rejected': rejected.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'PushResult',
      'accepted': accepted.toJson(),
      'rejected': rejected.toJson(),
    };
  }

  @override
  String toString() {
    return _is.SerializationManager.encode(this);
  }
}

class _PushResultImpl extends PushResult {
  _PushResultImpl({
    required List<String> accepted,
    required List<String> rejected,
  }) : super._(
         accepted: accepted,
         rejected: rejected,
       );

  /// Returns a shallow copy of this [PushResult]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  @override
  PushResult copyWith({
    List<String>? accepted,
    List<String>? rejected,
  }) {
    return PushResult(
      accepted: accepted ?? this.accepted.map((e0) => e0).toList(),
      rejected: rejected ?? this.rejected.map((e0) => e0).toList(),
    );
  }
}
