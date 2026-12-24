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
import '../family/family_state.dart' as _ivorzm2c;
import '../sync/sync_change.dart' as _itluso0r;

/// What changed on the server since the phone's last sync.
abstract class PullResult
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  PullResult._({
    required this.resetRequired,
    required this.records,
    required this.nextSince,
    required this.hasMore,
    required this.state,
  });

  factory PullResult({
    required bool resetRequired,
    required List<_itluso0r.SyncChange> records,
    required int nextSince,
    required bool hasMore,
    required _ivorzm2c.FamilyState state,
  }) = _PullResultImpl;

  factory PullResult.fromJson(Map<String, dynamic> jsonSerialization) {
    return PullResult(
      resetRequired: _isc.BoolJsonExtension.fromJson(
        jsonSerialization['resetRequired'],
      ),
      records: _ix0n1c43.Protocol().deserialize<List<_itluso0r.SyncChange>>(
        jsonSerialization['records'],
      ),
      nextSince: jsonSerialization['nextSince'] as int,
      hasMore: _isc.BoolJsonExtension.fromJson(jsonSerialization['hasMore']),
      state: _ix0n1c43.Protocol().deserialize<_ivorzm2c.FamilyState>(
        jsonSerialization['state'],
      ),
    );
  }

  /// What the person may see changed: drop the synced copies and fetch all.
  bool resetRequired;

  List<_itluso0r.SyncChange> records;

  int nextSince;

  bool hasMore;

  _ivorzm2c.FamilyState state;

  /// Returns a shallow copy of this [PullResult]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  PullResult copyWith({
    bool? resetRequired,
    List<_itluso0r.SyncChange>? records,
    int? nextSince,
    bool? hasMore,
    _ivorzm2c.FamilyState? state,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'PullResult',
      'resetRequired': resetRequired,
      'records': records.toJson(valueToJson: (v) => v.toJson()),
      'nextSince': nextSince,
      'hasMore': hasMore,
      'state': state.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'PullResult',
      'resetRequired': resetRequired,
      'records': records.toJson(valueToJson: (v) => v.toJsonForProtocol()),
      'nextSince': nextSince,
      'hasMore': hasMore,
      'state': state.toJsonForProtocol(),
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _PullResultImpl extends PullResult {
  _PullResultImpl({
    required bool resetRequired,
    required List<_itluso0r.SyncChange> records,
    required int nextSince,
    required bool hasMore,
    required _ivorzm2c.FamilyState state,
  }) : super._(
         resetRequired: resetRequired,
         records: records,
         nextSince: nextSince,
         hasMore: hasMore,
         state: state,
       );

  /// Returns a shallow copy of this [PullResult]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  PullResult copyWith({
    bool? resetRequired,
    List<_itluso0r.SyncChange>? records,
    int? nextSince,
    bool? hasMore,
    _ivorzm2c.FamilyState? state,
  }) {
    return PullResult(
      resetRequired: resetRequired ?? this.resetRequired,
      records: records ?? this.records.map((e0) => e0.copyWith()).toList(),
      nextSince: nextSince ?? this.nextSince,
      hasMore: hasMore ?? this.hasMore,
      state: state ?? this.state.copyWith(),
    );
  }
}
