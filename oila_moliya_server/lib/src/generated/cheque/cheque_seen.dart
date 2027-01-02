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
import 'dart:async' as _ida;
import 'package:serverpod/serverpod.dart' as _is;

/// A store cheque already entered by someone in the family, in the app or in
/// the bot, so a second scan of it gets a warning.
abstract class ChequeSeen
    implements _is.TableRow<int?>, _is.ProtocolSerialization {
  ChequeSeen._({
    this.id,
    required this.familyId,
    required this.key,
    required this.userId,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  factory ChequeSeen({
    int? id,
    required int familyId,
    required String key,
    required _is.UuidValue userId,
    DateTime? createdAt,
  }) = _ChequeSeenImpl;

  factory ChequeSeen.fromJson(Map<String, dynamic> jsonSerialization) {
    return ChequeSeen(
      id: jsonSerialization['id'] as int?,
      familyId: jsonSerialization['familyId'] as int,
      key: jsonSerialization['key'] as String,
      userId: _is.UuidValueJsonExtension.fromJson(jsonSerialization['userId']),
      createdAt: jsonSerialization['createdAt'] == null
          ? null
          : _is.DateTimeJsonExtension.fromJson(jsonSerialization['createdAt']),
    );
  }

  static final t = ChequeSeenTable();

  static const db = ChequeSeenRepository._();

  @override
  int? id;

  int familyId;

  /// The cash register and the cheque number from the QR code: "t/r".
  String key;

  /// Auth user id of whoever entered it.
  _is.UuidValue userId;

  DateTime createdAt;

  @override
  _is.Table<int?> get table => t;

  /// Returns a shallow copy of this [ChequeSeen]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  ChequeSeen copyWith({
    int? id,
    int? familyId,
    String? key,
    _is.UuidValue? userId,
    DateTime? createdAt,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'ChequeSeen',
      if (id != null) 'id': id,
      'familyId': familyId,
      'key': key,
      'userId': userId.toJson(),
      'createdAt': createdAt.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'ChequeSeen',
      if (id != null) 'id': id,
      'familyId': familyId,
      'key': key,
      'userId': userId.toJson(),
      'createdAt': createdAt.toJson(),
    };
  }

  static ChequeSeenInclude include() {
    return ChequeSeenInclude._();
  }

  static ChequeSeenIncludeList includeList({
    _is.WhereExpressionBuilder<ChequeSeenTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<ChequeSeenTable>? orderBy,
    _is.OrderByListBuilder<ChequeSeenTable>? orderByList,
    ChequeSeenInclude? include,
  }) {
    return ChequeSeenIncludeList._(
      where: where,
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(ChequeSeen.t),
      orderByList: orderByList?.call(ChequeSeen.t),
      include: include,
    );
  }

  @override
  String toString() {
    return _is.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _ChequeSeenImpl extends ChequeSeen {
  _ChequeSeenImpl({
    int? id,
    required int familyId,
    required String key,
    required _is.UuidValue userId,
    DateTime? createdAt,
  }) : super._(
         id: id,
         familyId: familyId,
         key: key,
         userId: userId,
         createdAt: createdAt,
       );

  /// Returns a shallow copy of this [ChequeSeen]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  @override
  ChequeSeen copyWith({
    Object? id = _Undefined,
    int? familyId,
    String? key,
    _is.UuidValue? userId,
    DateTime? createdAt,
  }) {
    return ChequeSeen(
      id: id is int? ? id : this.id,
      familyId: familyId ?? this.familyId,
      key: key ?? this.key,
      userId: userId ?? this.userId,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}

class ChequeSeenUpdateTable extends _is.UpdateTable<ChequeSeenTable> {
  ChequeSeenUpdateTable(super.table);

  _is.ColumnValue<int, int> familyId(int value) => _is.ColumnValue(
    table.familyId,
    value,
  );

  _is.ColumnValue<String, String> key(String value) => _is.ColumnValue(
    table.key,
    value,
  );

  _is.ColumnValue<_is.UuidValue, _is.UuidValue> userId(_is.UuidValue value) =>
      _is.ColumnValue(
        table.userId,
        value,
      );

  _is.ColumnValue<DateTime, DateTime> createdAt(DateTime value) =>
      _is.ColumnValue(
        table.createdAt,
        value,
      );
}

class ChequeSeenTable extends _is.Table<int?> {
  ChequeSeenTable({super.tableRelation}) : super(tableName: 'cheque_seen') {
    updateTable = ChequeSeenUpdateTable(this);
    familyId = _is.ColumnInt(
      'familyId',
      this,
    );
    key = _is.ColumnString(
      'key',
      this,
    );
    userId = _is.ColumnUuid(
      'userId',
      this,
    );
    createdAt = _is.ColumnDateTime(
      'createdAt',
      this,
      hasDefault: true,
    );
  }

  late final ChequeSeenUpdateTable updateTable;

  late final _is.ColumnInt familyId;

  /// The cash register and the cheque number from the QR code: "t/r".
  late final _is.ColumnString key;

  /// Auth user id of whoever entered it.
  late final _is.ColumnUuid userId;

  late final _is.ColumnDateTime createdAt;

  @override
  List<_is.Column> get columns => [
    id,
    familyId,
    key,
    userId,
    createdAt,
  ];
}

class ChequeSeenInclude extends _is.IncludeObject {
  ChequeSeenInclude._();

  @override
  Map<String, _is.Include?> get includes => {};

  @override
  _is.Table<int?> get table => ChequeSeen.t;
}

class ChequeSeenIncludeList extends _is.IncludeList {
  ChequeSeenIncludeList._({
    _is.WhereExpressionBuilder<ChequeSeenTable>? where,
    super.limit,
    super.offset,
    super.orderBy,
    super.orderByList,
    super.include,
  }) {
    super.where = where?.call(ChequeSeen.t);
  }

  @override
  Map<String, _is.Include?> get includes => include?.includes ?? {};

  @override
  _is.Table<int?> get table => ChequeSeen.t;
}

class ChequeSeenRepository {
  const ChequeSeenRepository._();

  /// Returns a list of [ChequeSeen]s matching the given query parameters.
  ///
  /// Use [where] to specify which items to include in the return value.
  /// If none is specified, all items will be returned.
  ///
  /// To specify the order of the items use [orderBy] or [orderByList]
  /// when sorting by multiple columns.
  ///
  /// The maximum number of items can be set by [limit]. If no limit is set,
  /// all items matching the query will be returned.
  ///
  /// [offset] defines how many items to skip, after which [limit] (or all)
  /// items are read from the database.
  ///
  /// ```dart
  /// var persons = await Persons.db.find(
  ///   session,
  ///   where: (t) => t.lastName.equals('Jones'),
  ///   orderBy: (t) => t.firstName,
  ///   limit: 100,
  /// );
  /// ```
  Future<List<ChequeSeen>> find(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<ChequeSeenTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<ChequeSeenTable>? orderBy,
    _is.OrderByListBuilder<ChequeSeenTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.find<ChequeSeen>(
      where: where?.call(ChequeSeen.t),
      orderBy: orderBy?.call(ChequeSeen.t),
      orderByList: orderByList?.call(ChequeSeen.t),
      limit: limit,
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Emits [ChequeSeen]s matching the given query parameters every time the
  /// source tables are modified.
  ///
  /// Use [where] to specify which items to include in the return value.
  /// If none is specified, all items will be returned.
  ///
  /// To specify the order of the items use [orderBy] or [orderByList]
  /// when sorting by multiple columns.
  ///
  /// The maximum number of items can be set by [limit]. If no limit is set,
  /// all items matching the query will be returned.
  ///
  /// [offset] defines how many items to skip, after which [limit] (or all)
  /// items are read from the database.
  ///
  /// Use [throttle] to specify the minimum interval between queries. It can
  /// also be set to `null`, in which case the stream will only be throttled
  /// when its subscription is paused.
  ///
  /// Source tables are collected from the queried table, [where], [orderBy],
  /// [orderByList], and the [include] graph. [alsoTriggerOnTables] is added
  /// to that set. Pass [Table] instances such as `ChequeSeen.t`.
  ///
  /// Raw [Expression] SQL is not inspected. Tables referenced only in raw
  /// SQL must be passed via [alsoTriggerOnTables].
  ///
  /// The stream always reads committed state and never joins an ambient
  /// [Transaction]. Emissions for a write fire after that write commits.
  ///
  /// Currently only supported on SQLite. Calling this method on PostgreSQL
  /// throws an [UnsupportedError].
  ///
  /// ```dart
  /// var subscription = Persons.db.watch(
  ///   session,
  ///   where: (t) => t.lastName.equals('Jones'),
  ///   orderBy: (t) => t.firstName,
  ///   limit: 100,
  /// ).listen((persons) {
  ///   // Handle the latest matching rows.
  /// });
  /// ```
  _ida.Stream<List<ChequeSeen>> watch(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<ChequeSeenTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<ChequeSeenTable>? orderBy,
    _is.OrderByListBuilder<ChequeSeenTable>? orderByList,
    Duration? throttle = const Duration(milliseconds: 30),
    Iterable<_is.Table>? alsoTriggerOnTables,
  }) {
    return session.db.watch<ChequeSeen>(
      where: where?.call(ChequeSeen.t),
      orderBy: orderBy?.call(ChequeSeen.t),
      orderByList: orderByList?.call(ChequeSeen.t),
      limit: limit,
      offset: offset,
      throttle: throttle,
      alsoTriggerOnTables: alsoTriggerOnTables,
    );
  }

  /// Returns the first matching [ChequeSeen] matching the given query parameters.
  ///
  /// Use [where] to specify which items to include in the return value.
  /// If none is specified, all items will be returned.
  ///
  /// To specify the order use [orderBy] or [orderByList]
  /// when sorting by multiple columns.
  ///
  /// [offset] defines how many items to skip, after which the next one will be picked.
  ///
  /// ```dart
  /// var youngestPerson = await Persons.db.findFirstRow(
  ///   session,
  ///   where: (t) => t.lastName.equals('Jones'),
  ///   orderBy: (t) => t.age,
  /// );
  /// ```
  Future<ChequeSeen?> findFirstRow(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<ChequeSeenTable>? where,
    int? offset,
    _is.OrderByBuilder<ChequeSeenTable>? orderBy,
    _is.OrderByListBuilder<ChequeSeenTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findFirstRow<ChequeSeen>(
      where: where?.call(ChequeSeen.t),
      orderBy: orderBy?.call(ChequeSeen.t),
      orderByList: orderByList?.call(ChequeSeen.t),
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Finds a single [ChequeSeen] by its [id] or null if no such row exists.
  Future<ChequeSeen?> findById(
    _is.DatabaseSession session,
    int id, {
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findById<ChequeSeen>(
      id,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Inserts all [ChequeSeen]s in the list and returns the inserted rows.
  ///
  /// The returned [ChequeSeen]s will have their `id` fields set.
  ///
  /// This is an atomic operation, meaning that if one of the rows fails to
  /// insert, none of the rows will be inserted.
  ///
  /// If [ignoreConflicts] is set to `true`, rows that conflict with existing
  /// rows are silently skipped, and only the successfully inserted rows are
  /// returned.
  ///
  /// If [noReturn] is set to `true`, the inserted rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<ChequeSeen>> insert(
    _is.DatabaseSession session,
    List<ChequeSeen> rows, {
    _is.Transaction? transaction,
    bool ignoreConflicts = false,
    bool noReturn = false,
  }) async {
    return session.db.insert<ChequeSeen>(
      rows,
      transaction: transaction,
      ignoreConflicts: ignoreConflicts,
      noReturn: noReturn,
    );
  }

  /// Inserts a single [ChequeSeen] and returns the inserted row.
  ///
  /// The returned [ChequeSeen] will have its `id` field set.
  Future<ChequeSeen> insertRow(
    _is.DatabaseSession session,
    ChequeSeen row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.insertRow<ChequeSeen>(
      row,
      transaction: transaction,
    );
  }

  /// Upserts all [ChequeSeen]s in the list and returns the resulting rows.
  ///
  /// If a row conflicts on the given [conflictColumns], the existing row is
  /// updated with the new values. Otherwise, a new row is inserted.
  ///
  /// If [updateColumns] is provided, only those columns will be updated on
  /// conflict. If null, all non-conflict, non-id columns are updated.
  ///
  /// If [updateWhere] is provided, the update only applies to rows matching the
  /// given expression. Conflicting rows that don't match are skipped and not
  /// returned, so the resulting list may be shorter than [rows].
  ///
  /// The returned [ChequeSeen]s will have their `id` fields set.
  ///
  /// This is an atomic operation, meaning that if one of the rows fails,
  /// none of the rows will be affected.
  ///
  /// If [noReturn] is set to `true`, the resulting rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<ChequeSeen>> upsert(
    _is.DatabaseSession session,
    List<ChequeSeen> rows, {
    required _is.ColumnSelections<ChequeSeenTable> conflictColumns,
    _is.ColumnSelections<ChequeSeenTable>? updateColumns,
    _is.WhereExpressionBuilder<ChequeSeenTable>? updateWhere,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.upsert<ChequeSeen>(
      rows,
      conflictColumns: conflictColumns(ChequeSeen.t),
      updateColumns: updateColumns?.call(ChequeSeen.t),
      updateWhere: updateWhere?.call(ChequeSeen.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Upserts a single [ChequeSeen] and returns the resulting row.
  ///
  /// If the row conflicts on the given [conflictColumns], the existing row is
  /// updated. Otherwise, a new row is inserted.
  ///
  /// If [updateColumns] is provided, only those columns will be updated on
  /// conflict. If null, all non-conflict, non-id columns are updated.
  ///
  /// If [updateWhere] is provided, the update only applies when the existing
  /// row matches the expression. Returns `null` if no row was affected — for
  /// example when [updateWhere] does not match the conflicting row.
  ///
  /// The returned [ChequeSeen] will have its `id` field set.
  Future<ChequeSeen?> upsertRow(
    _is.DatabaseSession session,
    ChequeSeen row, {
    required _is.ColumnSelections<ChequeSeenTable> conflictColumns,
    _is.ColumnSelections<ChequeSeenTable>? updateColumns,
    _is.WhereExpressionBuilder<ChequeSeenTable>? updateWhere,
    _is.Transaction? transaction,
  }) async {
    return session.db.upsertRow<ChequeSeen>(
      row,
      conflictColumns: conflictColumns(ChequeSeen.t),
      updateColumns: updateColumns?.call(ChequeSeen.t),
      updateWhere: updateWhere?.call(ChequeSeen.t),
      transaction: transaction,
    );
  }

  /// Updates all [ChequeSeen]s in the list and returns the updated rows. If
  /// [columns] is provided, only those columns will be updated. Defaults to
  /// all columns.
  /// This is an atomic operation, meaning that if one of the rows fails to
  /// update, none of the rows will be updated.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<ChequeSeen>> update(
    _is.DatabaseSession session,
    List<ChequeSeen> rows, {
    _is.ColumnSelections<ChequeSeenTable>? columns,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.update<ChequeSeen>(
      rows,
      columns: columns?.call(ChequeSeen.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Updates a single [ChequeSeen]. The row needs to have its id set.
  /// Optionally, a list of [columns] can be provided to only update those
  /// columns. Defaults to all columns.
  Future<ChequeSeen> updateRow(
    _is.DatabaseSession session,
    ChequeSeen row, {
    _is.ColumnSelections<ChequeSeenTable>? columns,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateRow<ChequeSeen>(
      row,
      columns: columns?.call(ChequeSeen.t),
      transaction: transaction,
    );
  }

  /// Updates a single [ChequeSeen] by its [id] with the specified [columnValues].
  /// Returns the updated row or null if no row with the given id exists.
  Future<ChequeSeen?> updateById(
    _is.DatabaseSession session,
    int id, {
    required _is.ColumnValueListBuilder<ChequeSeenUpdateTable> columnValues,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateById<ChequeSeen>(
      id,
      columnValues: columnValues(ChequeSeen.t.updateTable),
      transaction: transaction,
    );
  }

  /// Updates all [ChequeSeen]s matching the [where] expression with the specified [columnValues].
  /// Returns the list of updated rows.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<ChequeSeen>> updateWhere(
    _is.DatabaseSession session, {
    required _is.ColumnValueListBuilder<ChequeSeenUpdateTable> columnValues,
    required _is.WhereExpressionBuilder<ChequeSeenTable> where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<ChequeSeenTable>? orderBy,
    _is.OrderByListBuilder<ChequeSeenTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.updateWhere<ChequeSeen>(
      columnValues: columnValues(ChequeSeen.t.updateTable),
      where: where(ChequeSeen.t),
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(ChequeSeen.t),
      orderByList: orderByList?.call(ChequeSeen.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes all [ChequeSeen]s in the list and returns the deleted rows.
  ///
  /// To specify the order of the returned rows use [orderBy] or [orderByList]
  /// when sorting by multiple columns.
  ///
  /// This is an atomic operation, meaning that if one of the rows fail to
  /// be deleted, none of the rows will be deleted.
  ///
  /// If [noReturn] is set to `true`, the deleted rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<ChequeSeen>> delete(
    _is.DatabaseSession session,
    List<ChequeSeen> rows, {
    _is.OrderByBuilder<ChequeSeenTable>? orderBy,
    _is.OrderByListBuilder<ChequeSeenTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.delete<ChequeSeen>(
      rows,
      orderBy: orderBy?.call(ChequeSeen.t),
      orderByList: orderByList?.call(ChequeSeen.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes a single [ChequeSeen].
  Future<ChequeSeen> deleteRow(
    _is.DatabaseSession session,
    ChequeSeen row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.deleteRow<ChequeSeen>(
      row,
      transaction: transaction,
    );
  }

  /// Deletes all rows matching the [where] expression.
  ///
  /// To specify the order of the returned rows use [orderBy] or [orderByList]
  /// when sorting by multiple columns.
  ///
  /// If [noReturn] is set to `true`, the deleted rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<ChequeSeen>> deleteWhere(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<ChequeSeenTable> where,
    _is.OrderByBuilder<ChequeSeenTable>? orderBy,
    _is.OrderByListBuilder<ChequeSeenTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.deleteWhere<ChequeSeen>(
      where: where(ChequeSeen.t),
      orderBy: orderBy?.call(ChequeSeen.t),
      orderByList: orderByList?.call(ChequeSeen.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Counts the number of rows matching the [where] expression. If omitted,
  /// will return the count of all rows in the table.
  Future<int> count(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<ChequeSeenTable>? where,
    int? limit,
    _is.Transaction? transaction,
  }) async {
    return session.db.count<ChequeSeen>(
      where: where?.call(ChequeSeen.t),
      limit: limit,
      transaction: transaction,
    );
  }

  /// Acquires row-level locks on [ChequeSeen] rows matching the [where] expression.
  Future<void> lockRows(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<ChequeSeenTable> where,
    required _is.LockMode lockMode,
    required _is.Transaction transaction,
    _is.LockBehavior lockBehavior = _is.LockBehavior.wait,
  }) async {
    return session.db.lockRows<ChequeSeen>(
      where: where(ChequeSeen.t),
      lockMode: lockMode,
      lockBehavior: lockBehavior,
      transaction: transaction,
    );
  }
}
