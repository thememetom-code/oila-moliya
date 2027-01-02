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

/// What a bot message's buttons act on, or what the bot waits for the person
/// to type next. Button data in Telegram is short, so it holds only this
/// row's id and a choice number.
abstract class TelegramPending
    implements _is.TableRow<int?>, _is.ProtocolSerialization {
  TelegramPending._({
    this.id,
    required this.telegramUserId,
    required this.kind,
    required this.data,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  factory TelegramPending({
    int? id,
    required int telegramUserId,
    required String kind,
    required String data,
    DateTime? createdAt,
  }) = _TelegramPendingImpl;

  factory TelegramPending.fromJson(Map<String, dynamic> jsonSerialization) {
    return TelegramPending(
      id: jsonSerialization['id'] as int?,
      telegramUserId: jsonSerialization['telegramUserId'] as int,
      kind: jsonSerialization['kind'] as String,
      data: jsonSerialization['data'] as String,
      createdAt: jsonSerialization['createdAt'] == null
          ? null
          : _is.DateTimeJsonExtension.fromJson(jsonSerialization['createdAt']),
    );
  }

  static final t = TelegramPendingTable();

  static const db = TelegramPendingRepository._();

  @override
  int? id;

  int telegramUserId;

  /// entry (buttons under a saved entry), pick (a list to choose from),
  /// guided (the step-by-step Qoʻshish), note or amount (waiting for text).
  String kind;

  /// JSON with the entry id, the choices and the step.
  String data;

  DateTime createdAt;

  @override
  _is.Table<int?> get table => t;

  /// Returns a shallow copy of this [TelegramPending]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  TelegramPending copyWith({
    int? id,
    int? telegramUserId,
    String? kind,
    String? data,
    DateTime? createdAt,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'TelegramPending',
      if (id != null) 'id': id,
      'telegramUserId': telegramUserId,
      'kind': kind,
      'data': data,
      'createdAt': createdAt.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'TelegramPending',
      if (id != null) 'id': id,
      'telegramUserId': telegramUserId,
      'kind': kind,
      'data': data,
      'createdAt': createdAt.toJson(),
    };
  }

  static TelegramPendingInclude include() {
    return TelegramPendingInclude._();
  }

  static TelegramPendingIncludeList includeList({
    _is.WhereExpressionBuilder<TelegramPendingTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<TelegramPendingTable>? orderBy,
    _is.OrderByListBuilder<TelegramPendingTable>? orderByList,
    TelegramPendingInclude? include,
  }) {
    return TelegramPendingIncludeList._(
      where: where,
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(TelegramPending.t),
      orderByList: orderByList?.call(TelegramPending.t),
      include: include,
    );
  }

  @override
  String toString() {
    return _is.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _TelegramPendingImpl extends TelegramPending {
  _TelegramPendingImpl({
    int? id,
    required int telegramUserId,
    required String kind,
    required String data,
    DateTime? createdAt,
  }) : super._(
         id: id,
         telegramUserId: telegramUserId,
         kind: kind,
         data: data,
         createdAt: createdAt,
       );

  /// Returns a shallow copy of this [TelegramPending]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  @override
  TelegramPending copyWith({
    Object? id = _Undefined,
    int? telegramUserId,
    String? kind,
    String? data,
    DateTime? createdAt,
  }) {
    return TelegramPending(
      id: id is int? ? id : this.id,
      telegramUserId: telegramUserId ?? this.telegramUserId,
      kind: kind ?? this.kind,
      data: data ?? this.data,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}

class TelegramPendingUpdateTable extends _is.UpdateTable<TelegramPendingTable> {
  TelegramPendingUpdateTable(super.table);

  _is.ColumnValue<int, int> telegramUserId(int value) => _is.ColumnValue(
    table.telegramUserId,
    value,
  );

  _is.ColumnValue<String, String> kind(String value) => _is.ColumnValue(
    table.kind,
    value,
  );

  _is.ColumnValue<String, String> data(String value) => _is.ColumnValue(
    table.data,
    value,
  );

  _is.ColumnValue<DateTime, DateTime> createdAt(DateTime value) =>
      _is.ColumnValue(
        table.createdAt,
        value,
      );
}

class TelegramPendingTable extends _is.Table<int?> {
  TelegramPendingTable({super.tableRelation})
    : super(tableName: 'telegram_pending') {
    updateTable = TelegramPendingUpdateTable(this);
    telegramUserId = _is.ColumnInt(
      'telegramUserId',
      this,
    );
    kind = _is.ColumnString(
      'kind',
      this,
    );
    data = _is.ColumnString(
      'data',
      this,
    );
    createdAt = _is.ColumnDateTime(
      'createdAt',
      this,
      hasDefault: true,
    );
  }

  late final TelegramPendingUpdateTable updateTable;

  late final _is.ColumnInt telegramUserId;

  /// entry (buttons under a saved entry), pick (a list to choose from),
  /// guided (the step-by-step Qoʻshish), note or amount (waiting for text).
  late final _is.ColumnString kind;

  /// JSON with the entry id, the choices and the step.
  late final _is.ColumnString data;

  late final _is.ColumnDateTime createdAt;

  @override
  List<_is.Column> get columns => [
    id,
    telegramUserId,
    kind,
    data,
    createdAt,
  ];
}

class TelegramPendingInclude extends _is.IncludeObject {
  TelegramPendingInclude._();

  @override
  Map<String, _is.Include?> get includes => {};

  @override
  _is.Table<int?> get table => TelegramPending.t;
}

class TelegramPendingIncludeList extends _is.IncludeList {
  TelegramPendingIncludeList._({
    _is.WhereExpressionBuilder<TelegramPendingTable>? where,
    super.limit,
    super.offset,
    super.orderBy,
    super.orderByList,
    super.include,
  }) {
    super.where = where?.call(TelegramPending.t);
  }

  @override
  Map<String, _is.Include?> get includes => include?.includes ?? {};

  @override
  _is.Table<int?> get table => TelegramPending.t;
}

class TelegramPendingRepository {
  const TelegramPendingRepository._();

  /// Returns a list of [TelegramPending]s matching the given query parameters.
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
  Future<List<TelegramPending>> find(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<TelegramPendingTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<TelegramPendingTable>? orderBy,
    _is.OrderByListBuilder<TelegramPendingTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.find<TelegramPending>(
      where: where?.call(TelegramPending.t),
      orderBy: orderBy?.call(TelegramPending.t),
      orderByList: orderByList?.call(TelegramPending.t),
      limit: limit,
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Emits [TelegramPending]s matching the given query parameters every time the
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
  /// to that set. Pass [Table] instances such as `TelegramPending.t`.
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
  _ida.Stream<List<TelegramPending>> watch(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<TelegramPendingTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<TelegramPendingTable>? orderBy,
    _is.OrderByListBuilder<TelegramPendingTable>? orderByList,
    Duration? throttle = const Duration(milliseconds: 30),
    Iterable<_is.Table>? alsoTriggerOnTables,
  }) {
    return session.db.watch<TelegramPending>(
      where: where?.call(TelegramPending.t),
      orderBy: orderBy?.call(TelegramPending.t),
      orderByList: orderByList?.call(TelegramPending.t),
      limit: limit,
      offset: offset,
      throttle: throttle,
      alsoTriggerOnTables: alsoTriggerOnTables,
    );
  }

  /// Returns the first matching [TelegramPending] matching the given query parameters.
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
  Future<TelegramPending?> findFirstRow(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<TelegramPendingTable>? where,
    int? offset,
    _is.OrderByBuilder<TelegramPendingTable>? orderBy,
    _is.OrderByListBuilder<TelegramPendingTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findFirstRow<TelegramPending>(
      where: where?.call(TelegramPending.t),
      orderBy: orderBy?.call(TelegramPending.t),
      orderByList: orderByList?.call(TelegramPending.t),
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Finds a single [TelegramPending] by its [id] or null if no such row exists.
  Future<TelegramPending?> findById(
    _is.DatabaseSession session,
    int id, {
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findById<TelegramPending>(
      id,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Inserts all [TelegramPending]s in the list and returns the inserted rows.
  ///
  /// The returned [TelegramPending]s will have their `id` fields set.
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
  Future<List<TelegramPending>> insert(
    _is.DatabaseSession session,
    List<TelegramPending> rows, {
    _is.Transaction? transaction,
    bool ignoreConflicts = false,
    bool noReturn = false,
  }) async {
    return session.db.insert<TelegramPending>(
      rows,
      transaction: transaction,
      ignoreConflicts: ignoreConflicts,
      noReturn: noReturn,
    );
  }

  /// Inserts a single [TelegramPending] and returns the inserted row.
  ///
  /// The returned [TelegramPending] will have its `id` field set.
  Future<TelegramPending> insertRow(
    _is.DatabaseSession session,
    TelegramPending row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.insertRow<TelegramPending>(
      row,
      transaction: transaction,
    );
  }

  /// Upserts all [TelegramPending]s in the list and returns the resulting rows.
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
  /// The returned [TelegramPending]s will have their `id` fields set.
  ///
  /// This is an atomic operation, meaning that if one of the rows fails,
  /// none of the rows will be affected.
  ///
  /// If [noReturn] is set to `true`, the resulting rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<TelegramPending>> upsert(
    _is.DatabaseSession session,
    List<TelegramPending> rows, {
    required _is.ColumnSelections<TelegramPendingTable> conflictColumns,
    _is.ColumnSelections<TelegramPendingTable>? updateColumns,
    _is.WhereExpressionBuilder<TelegramPendingTable>? updateWhere,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.upsert<TelegramPending>(
      rows,
      conflictColumns: conflictColumns(TelegramPending.t),
      updateColumns: updateColumns?.call(TelegramPending.t),
      updateWhere: updateWhere?.call(TelegramPending.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Upserts a single [TelegramPending] and returns the resulting row.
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
  /// The returned [TelegramPending] will have its `id` field set.
  Future<TelegramPending?> upsertRow(
    _is.DatabaseSession session,
    TelegramPending row, {
    required _is.ColumnSelections<TelegramPendingTable> conflictColumns,
    _is.ColumnSelections<TelegramPendingTable>? updateColumns,
    _is.WhereExpressionBuilder<TelegramPendingTable>? updateWhere,
    _is.Transaction? transaction,
  }) async {
    return session.db.upsertRow<TelegramPending>(
      row,
      conflictColumns: conflictColumns(TelegramPending.t),
      updateColumns: updateColumns?.call(TelegramPending.t),
      updateWhere: updateWhere?.call(TelegramPending.t),
      transaction: transaction,
    );
  }

  /// Updates all [TelegramPending]s in the list and returns the updated rows. If
  /// [columns] is provided, only those columns will be updated. Defaults to
  /// all columns.
  /// This is an atomic operation, meaning that if one of the rows fails to
  /// update, none of the rows will be updated.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<TelegramPending>> update(
    _is.DatabaseSession session,
    List<TelegramPending> rows, {
    _is.ColumnSelections<TelegramPendingTable>? columns,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.update<TelegramPending>(
      rows,
      columns: columns?.call(TelegramPending.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Updates a single [TelegramPending]. The row needs to have its id set.
  /// Optionally, a list of [columns] can be provided to only update those
  /// columns. Defaults to all columns.
  Future<TelegramPending> updateRow(
    _is.DatabaseSession session,
    TelegramPending row, {
    _is.ColumnSelections<TelegramPendingTable>? columns,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateRow<TelegramPending>(
      row,
      columns: columns?.call(TelegramPending.t),
      transaction: transaction,
    );
  }

  /// Updates a single [TelegramPending] by its [id] with the specified [columnValues].
  /// Returns the updated row or null if no row with the given id exists.
  Future<TelegramPending?> updateById(
    _is.DatabaseSession session,
    int id, {
    required _is.ColumnValueListBuilder<TelegramPendingUpdateTable>
    columnValues,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateById<TelegramPending>(
      id,
      columnValues: columnValues(TelegramPending.t.updateTable),
      transaction: transaction,
    );
  }

  /// Updates all [TelegramPending]s matching the [where] expression with the specified [columnValues].
  /// Returns the list of updated rows.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<TelegramPending>> updateWhere(
    _is.DatabaseSession session, {
    required _is.ColumnValueListBuilder<TelegramPendingUpdateTable>
    columnValues,
    required _is.WhereExpressionBuilder<TelegramPendingTable> where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<TelegramPendingTable>? orderBy,
    _is.OrderByListBuilder<TelegramPendingTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.updateWhere<TelegramPending>(
      columnValues: columnValues(TelegramPending.t.updateTable),
      where: where(TelegramPending.t),
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(TelegramPending.t),
      orderByList: orderByList?.call(TelegramPending.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes all [TelegramPending]s in the list and returns the deleted rows.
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
  Future<List<TelegramPending>> delete(
    _is.DatabaseSession session,
    List<TelegramPending> rows, {
    _is.OrderByBuilder<TelegramPendingTable>? orderBy,
    _is.OrderByListBuilder<TelegramPendingTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.delete<TelegramPending>(
      rows,
      orderBy: orderBy?.call(TelegramPending.t),
      orderByList: orderByList?.call(TelegramPending.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes a single [TelegramPending].
  Future<TelegramPending> deleteRow(
    _is.DatabaseSession session,
    TelegramPending row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.deleteRow<TelegramPending>(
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
  Future<List<TelegramPending>> deleteWhere(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<TelegramPendingTable> where,
    _is.OrderByBuilder<TelegramPendingTable>? orderBy,
    _is.OrderByListBuilder<TelegramPendingTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.deleteWhere<TelegramPending>(
      where: where(TelegramPending.t),
      orderBy: orderBy?.call(TelegramPending.t),
      orderByList: orderByList?.call(TelegramPending.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Counts the number of rows matching the [where] expression. If omitted,
  /// will return the count of all rows in the table.
  Future<int> count(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<TelegramPendingTable>? where,
    int? limit,
    _is.Transaction? transaction,
  }) async {
    return session.db.count<TelegramPending>(
      where: where?.call(TelegramPending.t),
      limit: limit,
      transaction: transaction,
    );
  }

  /// Acquires row-level locks on [TelegramPending] rows matching the [where] expression.
  Future<void> lockRows(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<TelegramPendingTable> where,
    required _is.LockMode lockMode,
    required _is.Transaction transaction,
    _is.LockBehavior lockBehavior = _is.LockBehavior.wait,
  }) async {
    return session.db.lockRows<TelegramPending>(
      where: where(TelegramPending.t),
      lockMode: lockMode,
      lockBehavior: lockBehavior,
      transaction: transaction,
    );
  }
}
