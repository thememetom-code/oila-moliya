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

/// A reminder the bot has sent, or one put off until a later day, so each is
/// sent once even when the server restarts.
abstract class TelegramAlert
    implements _is.TableRow<int?>, _is.ProtocolSerialization {
  TelegramAlert._({
    this.id,
    required this.userId,
    required this.key,
    this.dueDay,
    this.sentAt,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  factory TelegramAlert({
    int? id,
    required _is.UuidValue userId,
    required String key,
    String? dueDay,
    DateTime? sentAt,
    DateTime? createdAt,
  }) = _TelegramAlertImpl;

  factory TelegramAlert.fromJson(Map<String, dynamic> jsonSerialization) {
    return TelegramAlert(
      id: jsonSerialization['id'] as int?,
      userId: _is.UuidValueJsonExtension.fromJson(jsonSerialization['userId']),
      key: jsonSerialization['key'] as String,
      dueDay: jsonSerialization['dueDay'] as String?,
      sentAt: jsonSerialization['sentAt'] == null
          ? null
          : _is.DateTimeJsonExtension.fromJson(jsonSerialization['sentAt']),
      createdAt: jsonSerialization['createdAt'] == null
          ? null
          : _is.DateTimeJsonExtension.fromJson(jsonSerialization['createdAt']),
    );
  }

  static final t = TelegramAlertTable();

  static const db = TelegramAlertRepository._();

  @override
  int? id;

  /// The family member (auth user id) it is for.
  _is.UuidValue userId;

  /// What it is about, e.g. rec:<entry id>, debt:<id>:<day>:day,
  /// budget:<category>:<month>:80, week:<day>, later:debt:<id>.
  String key;

  /// For a reminder put off with Keyinroq: the Tashkent day (YYYY-MM-DD)
  /// to send it again.
  String? dueDay;

  /// When it was sent; empty while it waits for dueDay.
  DateTime? sentAt;

  DateTime createdAt;

  @override
  _is.Table<int?> get table => t;

  /// Returns a shallow copy of this [TelegramAlert]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  TelegramAlert copyWith({
    int? id,
    _is.UuidValue? userId,
    String? key,
    String? dueDay,
    DateTime? sentAt = const _is.$UndefinedDateTime(),
    DateTime? createdAt,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'TelegramAlert',
      if (id != null) 'id': id,
      'userId': userId.toJson(),
      'key': key,
      if (dueDay != null) 'dueDay': dueDay,
      if (sentAt != null) 'sentAt': sentAt?.toJson(),
      'createdAt': createdAt.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'TelegramAlert',
      if (id != null) 'id': id,
      'userId': userId.toJson(),
      'key': key,
      if (dueDay != null) 'dueDay': dueDay,
      if (sentAt != null) 'sentAt': sentAt?.toJson(),
      'createdAt': createdAt.toJson(),
    };
  }

  static TelegramAlertInclude include() {
    return TelegramAlertInclude._();
  }

  static TelegramAlertIncludeList includeList({
    _is.WhereExpressionBuilder<TelegramAlertTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<TelegramAlertTable>? orderBy,
    _is.OrderByListBuilder<TelegramAlertTable>? orderByList,
    TelegramAlertInclude? include,
  }) {
    return TelegramAlertIncludeList._(
      where: where,
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(TelegramAlert.t),
      orderByList: orderByList?.call(TelegramAlert.t),
      include: include,
    );
  }

  @override
  String toString() {
    return _is.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _TelegramAlertImpl extends TelegramAlert {
  _TelegramAlertImpl({
    int? id,
    required _is.UuidValue userId,
    required String key,
    String? dueDay,
    DateTime? sentAt,
    DateTime? createdAt,
  }) : super._(
         id: id,
         userId: userId,
         key: key,
         dueDay: dueDay,
         sentAt: sentAt,
         createdAt: createdAt,
       );

  /// Returns a shallow copy of this [TelegramAlert]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  @override
  TelegramAlert copyWith({
    Object? id = _Undefined,
    _is.UuidValue? userId,
    String? key,
    Object? dueDay = _Undefined,
    DateTime? sentAt = const _is.$UndefinedDateTime(),
    DateTime? createdAt,
  }) {
    return TelegramAlert(
      id: id is int? ? id : this.id,
      userId: userId ?? this.userId,
      key: key ?? this.key,
      dueDay: dueDay is String? ? dueDay : this.dueDay,
      sentAt: sentAt is _is.UndefinedSentinel ? this.sentAt : sentAt,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}

class TelegramAlertUpdateTable extends _is.UpdateTable<TelegramAlertTable> {
  TelegramAlertUpdateTable(super.table);

  _is.ColumnValue<_is.UuidValue, _is.UuidValue> userId(_is.UuidValue value) =>
      _is.ColumnValue(
        table.userId,
        value,
      );

  _is.ColumnValue<String, String> key(String value) => _is.ColumnValue(
    table.key,
    value,
  );

  _is.ColumnValue<String, String> dueDay(String? value) => _is.ColumnValue(
    table.dueDay,
    value,
  );

  _is.ColumnValue<DateTime, DateTime> sentAt(DateTime? value) =>
      _is.ColumnValue(
        table.sentAt,
        value,
      );

  _is.ColumnValue<DateTime, DateTime> createdAt(DateTime value) =>
      _is.ColumnValue(
        table.createdAt,
        value,
      );
}

class TelegramAlertTable extends _is.Table<int?> {
  TelegramAlertTable({super.tableRelation})
    : super(tableName: 'telegram_alert') {
    updateTable = TelegramAlertUpdateTable(this);
    userId = _is.ColumnUuid(
      'userId',
      this,
    );
    key = _is.ColumnString(
      'key',
      this,
    );
    dueDay = _is.ColumnString(
      'dueDay',
      this,
    );
    sentAt = _is.ColumnDateTime(
      'sentAt',
      this,
    );
    createdAt = _is.ColumnDateTime(
      'createdAt',
      this,
      hasDefault: true,
    );
  }

  late final TelegramAlertUpdateTable updateTable;

  /// The family member (auth user id) it is for.
  late final _is.ColumnUuid userId;

  /// What it is about, e.g. rec:<entry id>, debt:<id>:<day>:day,
  /// budget:<category>:<month>:80, week:<day>, later:debt:<id>.
  late final _is.ColumnString key;

  /// For a reminder put off with Keyinroq: the Tashkent day (YYYY-MM-DD)
  /// to send it again.
  late final _is.ColumnString dueDay;

  /// When it was sent; empty while it waits for dueDay.
  late final _is.ColumnDateTime sentAt;

  late final _is.ColumnDateTime createdAt;

  @override
  List<_is.Column> get columns => [
    id,
    userId,
    key,
    dueDay,
    sentAt,
    createdAt,
  ];
}

class TelegramAlertInclude extends _is.IncludeObject {
  TelegramAlertInclude._();

  @override
  Map<String, _is.Include?> get includes => {};

  @override
  _is.Table<int?> get table => TelegramAlert.t;
}

class TelegramAlertIncludeList extends _is.IncludeList {
  TelegramAlertIncludeList._({
    _is.WhereExpressionBuilder<TelegramAlertTable>? where,
    super.limit,
    super.offset,
    super.orderBy,
    super.orderByList,
    super.include,
  }) {
    super.where = where?.call(TelegramAlert.t);
  }

  @override
  Map<String, _is.Include?> get includes => include?.includes ?? {};

  @override
  _is.Table<int?> get table => TelegramAlert.t;
}

class TelegramAlertRepository {
  const TelegramAlertRepository._();

  /// Returns a list of [TelegramAlert]s matching the given query parameters.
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
  Future<List<TelegramAlert>> find(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<TelegramAlertTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<TelegramAlertTable>? orderBy,
    _is.OrderByListBuilder<TelegramAlertTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.find<TelegramAlert>(
      where: where?.call(TelegramAlert.t),
      orderBy: orderBy?.call(TelegramAlert.t),
      orderByList: orderByList?.call(TelegramAlert.t),
      limit: limit,
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Emits [TelegramAlert]s matching the given query parameters every time the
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
  /// to that set. Pass [Table] instances such as `TelegramAlert.t`.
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
  _ida.Stream<List<TelegramAlert>> watch(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<TelegramAlertTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<TelegramAlertTable>? orderBy,
    _is.OrderByListBuilder<TelegramAlertTable>? orderByList,
    Duration? throttle = const Duration(milliseconds: 30),
    Iterable<_is.Table>? alsoTriggerOnTables,
  }) {
    return session.db.watch<TelegramAlert>(
      where: where?.call(TelegramAlert.t),
      orderBy: orderBy?.call(TelegramAlert.t),
      orderByList: orderByList?.call(TelegramAlert.t),
      limit: limit,
      offset: offset,
      throttle: throttle,
      alsoTriggerOnTables: alsoTriggerOnTables,
    );
  }

  /// Returns the first matching [TelegramAlert] matching the given query parameters.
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
  Future<TelegramAlert?> findFirstRow(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<TelegramAlertTable>? where,
    int? offset,
    _is.OrderByBuilder<TelegramAlertTable>? orderBy,
    _is.OrderByListBuilder<TelegramAlertTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findFirstRow<TelegramAlert>(
      where: where?.call(TelegramAlert.t),
      orderBy: orderBy?.call(TelegramAlert.t),
      orderByList: orderByList?.call(TelegramAlert.t),
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Finds a single [TelegramAlert] by its [id] or null if no such row exists.
  Future<TelegramAlert?> findById(
    _is.DatabaseSession session,
    int id, {
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findById<TelegramAlert>(
      id,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Inserts all [TelegramAlert]s in the list and returns the inserted rows.
  ///
  /// The returned [TelegramAlert]s will have their `id` fields set.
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
  Future<List<TelegramAlert>> insert(
    _is.DatabaseSession session,
    List<TelegramAlert> rows, {
    _is.Transaction? transaction,
    bool ignoreConflicts = false,
    bool noReturn = false,
  }) async {
    return session.db.insert<TelegramAlert>(
      rows,
      transaction: transaction,
      ignoreConflicts: ignoreConflicts,
      noReturn: noReturn,
    );
  }

  /// Inserts a single [TelegramAlert] and returns the inserted row.
  ///
  /// The returned [TelegramAlert] will have its `id` field set.
  Future<TelegramAlert> insertRow(
    _is.DatabaseSession session,
    TelegramAlert row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.insertRow<TelegramAlert>(
      row,
      transaction: transaction,
    );
  }

  /// Upserts all [TelegramAlert]s in the list and returns the resulting rows.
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
  /// The returned [TelegramAlert]s will have their `id` fields set.
  ///
  /// This is an atomic operation, meaning that if one of the rows fails,
  /// none of the rows will be affected.
  ///
  /// If [noReturn] is set to `true`, the resulting rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<TelegramAlert>> upsert(
    _is.DatabaseSession session,
    List<TelegramAlert> rows, {
    required _is.ColumnSelections<TelegramAlertTable> conflictColumns,
    _is.ColumnSelections<TelegramAlertTable>? updateColumns,
    _is.WhereExpressionBuilder<TelegramAlertTable>? updateWhere,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.upsert<TelegramAlert>(
      rows,
      conflictColumns: conflictColumns(TelegramAlert.t),
      updateColumns: updateColumns?.call(TelegramAlert.t),
      updateWhere: updateWhere?.call(TelegramAlert.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Upserts a single [TelegramAlert] and returns the resulting row.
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
  /// The returned [TelegramAlert] will have its `id` field set.
  Future<TelegramAlert?> upsertRow(
    _is.DatabaseSession session,
    TelegramAlert row, {
    required _is.ColumnSelections<TelegramAlertTable> conflictColumns,
    _is.ColumnSelections<TelegramAlertTable>? updateColumns,
    _is.WhereExpressionBuilder<TelegramAlertTable>? updateWhere,
    _is.Transaction? transaction,
  }) async {
    return session.db.upsertRow<TelegramAlert>(
      row,
      conflictColumns: conflictColumns(TelegramAlert.t),
      updateColumns: updateColumns?.call(TelegramAlert.t),
      updateWhere: updateWhere?.call(TelegramAlert.t),
      transaction: transaction,
    );
  }

  /// Updates all [TelegramAlert]s in the list and returns the updated rows. If
  /// [columns] is provided, only those columns will be updated. Defaults to
  /// all columns.
  /// This is an atomic operation, meaning that if one of the rows fails to
  /// update, none of the rows will be updated.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<TelegramAlert>> update(
    _is.DatabaseSession session,
    List<TelegramAlert> rows, {
    _is.ColumnSelections<TelegramAlertTable>? columns,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.update<TelegramAlert>(
      rows,
      columns: columns?.call(TelegramAlert.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Updates a single [TelegramAlert]. The row needs to have its id set.
  /// Optionally, a list of [columns] can be provided to only update those
  /// columns. Defaults to all columns.
  Future<TelegramAlert> updateRow(
    _is.DatabaseSession session,
    TelegramAlert row, {
    _is.ColumnSelections<TelegramAlertTable>? columns,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateRow<TelegramAlert>(
      row,
      columns: columns?.call(TelegramAlert.t),
      transaction: transaction,
    );
  }

  /// Updates a single [TelegramAlert] by its [id] with the specified [columnValues].
  /// Returns the updated row or null if no row with the given id exists.
  Future<TelegramAlert?> updateById(
    _is.DatabaseSession session,
    int id, {
    required _is.ColumnValueListBuilder<TelegramAlertUpdateTable> columnValues,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateById<TelegramAlert>(
      id,
      columnValues: columnValues(TelegramAlert.t.updateTable),
      transaction: transaction,
    );
  }

  /// Updates all [TelegramAlert]s matching the [where] expression with the specified [columnValues].
  /// Returns the list of updated rows.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<TelegramAlert>> updateWhere(
    _is.DatabaseSession session, {
    required _is.ColumnValueListBuilder<TelegramAlertUpdateTable> columnValues,
    required _is.WhereExpressionBuilder<TelegramAlertTable> where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<TelegramAlertTable>? orderBy,
    _is.OrderByListBuilder<TelegramAlertTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.updateWhere<TelegramAlert>(
      columnValues: columnValues(TelegramAlert.t.updateTable),
      where: where(TelegramAlert.t),
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(TelegramAlert.t),
      orderByList: orderByList?.call(TelegramAlert.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes all [TelegramAlert]s in the list and returns the deleted rows.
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
  Future<List<TelegramAlert>> delete(
    _is.DatabaseSession session,
    List<TelegramAlert> rows, {
    _is.OrderByBuilder<TelegramAlertTable>? orderBy,
    _is.OrderByListBuilder<TelegramAlertTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.delete<TelegramAlert>(
      rows,
      orderBy: orderBy?.call(TelegramAlert.t),
      orderByList: orderByList?.call(TelegramAlert.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes a single [TelegramAlert].
  Future<TelegramAlert> deleteRow(
    _is.DatabaseSession session,
    TelegramAlert row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.deleteRow<TelegramAlert>(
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
  Future<List<TelegramAlert>> deleteWhere(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<TelegramAlertTable> where,
    _is.OrderByBuilder<TelegramAlertTable>? orderBy,
    _is.OrderByListBuilder<TelegramAlertTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.deleteWhere<TelegramAlert>(
      where: where(TelegramAlert.t),
      orderBy: orderBy?.call(TelegramAlert.t),
      orderByList: orderByList?.call(TelegramAlert.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Counts the number of rows matching the [where] expression. If omitted,
  /// will return the count of all rows in the table.
  Future<int> count(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<TelegramAlertTable>? where,
    int? limit,
    _is.Transaction? transaction,
  }) async {
    return session.db.count<TelegramAlert>(
      where: where?.call(TelegramAlert.t),
      limit: limit,
      transaction: transaction,
    );
  }

  /// Acquires row-level locks on [TelegramAlert] rows matching the [where] expression.
  Future<void> lockRows(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<TelegramAlertTable> where,
    required _is.LockMode lockMode,
    required _is.Transaction transaction,
    _is.LockBehavior lockBehavior = _is.LockBehavior.wait,
  }) async {
    return session.db.lockRows<TelegramAlert>(
      where: where(TelegramAlert.t),
      lockMode: lockMode,
      lockBehavior: lockBehavior,
      transaction: transaction,
    );
  }
}
