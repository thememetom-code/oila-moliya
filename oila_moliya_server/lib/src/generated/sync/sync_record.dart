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

/// The server's copy of one record made on a phone: a currency, account,
/// category or entry. The record itself is kept as JSON; the fields the
/// permission checks need are kept beside it.
abstract class SyncRecord
    implements _is.TableRow<int?>, _is.ProtocolSerialization {
  SyncRecord._({
    this.id,
    required this.familyId,
    required this.kind,
    required this.recordId,
    required this.data,
    required this.seq,
    required this.deleted,
    required this.createdBy,
    this.accountId,
    this.toAccountId,
    this.ownerUserId,
    required this.updatedAt,
  });

  factory SyncRecord({
    int? id,
    required int familyId,
    required String kind,
    required String recordId,
    required String data,
    required int seq,
    required bool deleted,
    required String createdBy,
    String? accountId,
    String? toAccountId,
    String? ownerUserId,
    required DateTime updatedAt,
  }) = _SyncRecordImpl;

  factory SyncRecord.fromJson(Map<String, dynamic> jsonSerialization) {
    return SyncRecord(
      id: jsonSerialization['id'] as int?,
      familyId: jsonSerialization['familyId'] as int,
      kind: jsonSerialization['kind'] as String,
      recordId: jsonSerialization['recordId'] as String,
      data: jsonSerialization['data'] as String,
      seq: jsonSerialization['seq'] as int,
      deleted: _is.BoolJsonExtension.fromJson(jsonSerialization['deleted']),
      createdBy: jsonSerialization['createdBy'] as String,
      accountId: jsonSerialization['accountId'] as String?,
      toAccountId: jsonSerialization['toAccountId'] as String?,
      ownerUserId: jsonSerialization['ownerUserId'] as String?,
      updatedAt: _is.DateTimeJsonExtension.fromJson(
        jsonSerialization['updatedAt'],
      ),
    );
  }

  static final t = SyncRecordTable();

  static const db = SyncRecordRepository._();

  @override
  int? id;

  int familyId;

  /// currency, account, category or entry.
  String kind;

  String recordId;

  String data;

  /// The family's change number when this was last saved.
  int seq;

  bool deleted;

  /// Auth user id of whoever made it.
  String createdBy;

  /// Entries: the account the money left or entered, and for transfers the
  /// receiving account.
  String? accountId;

  String? toAccountId;

  /// Accounts: the member it belongs to (auth user id), empty when shared.
  String? ownerUserId;

  /// When it was last changed on a phone; the later change wins.
  DateTime updatedAt;

  @override
  _is.Table<int?> get table => t;

  /// Returns a shallow copy of this [SyncRecord]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  SyncRecord copyWith({
    int? id,
    int? familyId,
    String? kind,
    String? recordId,
    String? data,
    int? seq,
    bool? deleted,
    String? createdBy,
    String? accountId,
    String? toAccountId,
    String? ownerUserId,
    DateTime? updatedAt,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'SyncRecord',
      if (id != null) 'id': id,
      'familyId': familyId,
      'kind': kind,
      'recordId': recordId,
      'data': data,
      'seq': seq,
      'deleted': deleted,
      'createdBy': createdBy,
      if (accountId != null) 'accountId': accountId,
      if (toAccountId != null) 'toAccountId': toAccountId,
      if (ownerUserId != null) 'ownerUserId': ownerUserId,
      'updatedAt': updatedAt.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'SyncRecord',
      if (id != null) 'id': id,
      'familyId': familyId,
      'kind': kind,
      'recordId': recordId,
      'data': data,
      'seq': seq,
      'deleted': deleted,
      'createdBy': createdBy,
      if (accountId != null) 'accountId': accountId,
      if (toAccountId != null) 'toAccountId': toAccountId,
      if (ownerUserId != null) 'ownerUserId': ownerUserId,
      'updatedAt': updatedAt.toJson(),
    };
  }

  static SyncRecordInclude include() {
    return SyncRecordInclude._();
  }

  static SyncRecordIncludeList includeList({
    _is.WhereExpressionBuilder<SyncRecordTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<SyncRecordTable>? orderBy,
    _is.OrderByListBuilder<SyncRecordTable>? orderByList,
    SyncRecordInclude? include,
  }) {
    return SyncRecordIncludeList._(
      where: where,
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(SyncRecord.t),
      orderByList: orderByList?.call(SyncRecord.t),
      include: include,
    );
  }

  @override
  String toString() {
    return _is.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _SyncRecordImpl extends SyncRecord {
  _SyncRecordImpl({
    int? id,
    required int familyId,
    required String kind,
    required String recordId,
    required String data,
    required int seq,
    required bool deleted,
    required String createdBy,
    String? accountId,
    String? toAccountId,
    String? ownerUserId,
    required DateTime updatedAt,
  }) : super._(
         id: id,
         familyId: familyId,
         kind: kind,
         recordId: recordId,
         data: data,
         seq: seq,
         deleted: deleted,
         createdBy: createdBy,
         accountId: accountId,
         toAccountId: toAccountId,
         ownerUserId: ownerUserId,
         updatedAt: updatedAt,
       );

  /// Returns a shallow copy of this [SyncRecord]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  @override
  SyncRecord copyWith({
    Object? id = _Undefined,
    int? familyId,
    String? kind,
    String? recordId,
    String? data,
    int? seq,
    bool? deleted,
    String? createdBy,
    Object? accountId = _Undefined,
    Object? toAccountId = _Undefined,
    Object? ownerUserId = _Undefined,
    DateTime? updatedAt,
  }) {
    return SyncRecord(
      id: id is int? ? id : this.id,
      familyId: familyId ?? this.familyId,
      kind: kind ?? this.kind,
      recordId: recordId ?? this.recordId,
      data: data ?? this.data,
      seq: seq ?? this.seq,
      deleted: deleted ?? this.deleted,
      createdBy: createdBy ?? this.createdBy,
      accountId: accountId is String? ? accountId : this.accountId,
      toAccountId: toAccountId is String? ? toAccountId : this.toAccountId,
      ownerUserId: ownerUserId is String? ? ownerUserId : this.ownerUserId,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}

class SyncRecordUpdateTable extends _is.UpdateTable<SyncRecordTable> {
  SyncRecordUpdateTable(super.table);

  _is.ColumnValue<int, int> familyId(int value) => _is.ColumnValue(
    table.familyId,
    value,
  );

  _is.ColumnValue<String, String> kind(String value) => _is.ColumnValue(
    table.kind,
    value,
  );

  _is.ColumnValue<String, String> recordId(String value) => _is.ColumnValue(
    table.recordId,
    value,
  );

  _is.ColumnValue<String, String> data(String value) => _is.ColumnValue(
    table.data,
    value,
  );

  _is.ColumnValue<int, int> seq(int value) => _is.ColumnValue(
    table.seq,
    value,
  );

  _is.ColumnValue<bool, bool> deleted(bool value) => _is.ColumnValue(
    table.deleted,
    value,
  );

  _is.ColumnValue<String, String> createdBy(String value) => _is.ColumnValue(
    table.createdBy,
    value,
  );

  _is.ColumnValue<String, String> accountId(String? value) => _is.ColumnValue(
    table.accountId,
    value,
  );

  _is.ColumnValue<String, String> toAccountId(String? value) => _is.ColumnValue(
    table.toAccountId,
    value,
  );

  _is.ColumnValue<String, String> ownerUserId(String? value) => _is.ColumnValue(
    table.ownerUserId,
    value,
  );

  _is.ColumnValue<DateTime, DateTime> updatedAt(DateTime value) =>
      _is.ColumnValue(
        table.updatedAt,
        value,
      );
}

class SyncRecordTable extends _is.Table<int?> {
  SyncRecordTable({super.tableRelation}) : super(tableName: 'sync_record') {
    updateTable = SyncRecordUpdateTable(this);
    familyId = _is.ColumnInt(
      'familyId',
      this,
    );
    kind = _is.ColumnString(
      'kind',
      this,
    );
    recordId = _is.ColumnString(
      'recordId',
      this,
    );
    data = _is.ColumnString(
      'data',
      this,
    );
    seq = _is.ColumnInt(
      'seq',
      this,
    );
    deleted = _is.ColumnBool(
      'deleted',
      this,
    );
    createdBy = _is.ColumnString(
      'createdBy',
      this,
    );
    accountId = _is.ColumnString(
      'accountId',
      this,
    );
    toAccountId = _is.ColumnString(
      'toAccountId',
      this,
    );
    ownerUserId = _is.ColumnString(
      'ownerUserId',
      this,
    );
    updatedAt = _is.ColumnDateTime(
      'updatedAt',
      this,
    );
  }

  late final SyncRecordUpdateTable updateTable;

  late final _is.ColumnInt familyId;

  /// currency, account, category or entry.
  late final _is.ColumnString kind;

  late final _is.ColumnString recordId;

  late final _is.ColumnString data;

  /// The family's change number when this was last saved.
  late final _is.ColumnInt seq;

  late final _is.ColumnBool deleted;

  /// Auth user id of whoever made it.
  late final _is.ColumnString createdBy;

  /// Entries: the account the money left or entered, and for transfers the
  /// receiving account.
  late final _is.ColumnString accountId;

  late final _is.ColumnString toAccountId;

  /// Accounts: the member it belongs to (auth user id), empty when shared.
  late final _is.ColumnString ownerUserId;

  /// When it was last changed on a phone; the later change wins.
  late final _is.ColumnDateTime updatedAt;

  @override
  List<_is.Column> get columns => [
    id,
    familyId,
    kind,
    recordId,
    data,
    seq,
    deleted,
    createdBy,
    accountId,
    toAccountId,
    ownerUserId,
    updatedAt,
  ];
}

class SyncRecordInclude extends _is.IncludeObject {
  SyncRecordInclude._();

  @override
  Map<String, _is.Include?> get includes => {};

  @override
  _is.Table<int?> get table => SyncRecord.t;
}

class SyncRecordIncludeList extends _is.IncludeList {
  SyncRecordIncludeList._({
    _is.WhereExpressionBuilder<SyncRecordTable>? where,
    super.limit,
    super.offset,
    super.orderBy,
    super.orderByList,
    super.include,
  }) {
    super.where = where?.call(SyncRecord.t);
  }

  @override
  Map<String, _is.Include?> get includes => include?.includes ?? {};

  @override
  _is.Table<int?> get table => SyncRecord.t;
}

class SyncRecordRepository {
  const SyncRecordRepository._();

  /// Returns a list of [SyncRecord]s matching the given query parameters.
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
  Future<List<SyncRecord>> find(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<SyncRecordTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<SyncRecordTable>? orderBy,
    _is.OrderByListBuilder<SyncRecordTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.find<SyncRecord>(
      where: where?.call(SyncRecord.t),
      orderBy: orderBy?.call(SyncRecord.t),
      orderByList: orderByList?.call(SyncRecord.t),
      limit: limit,
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Emits [SyncRecord]s matching the given query parameters every time the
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
  /// to that set. Pass [Table] instances such as `SyncRecord.t`.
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
  _ida.Stream<List<SyncRecord>> watch(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<SyncRecordTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<SyncRecordTable>? orderBy,
    _is.OrderByListBuilder<SyncRecordTable>? orderByList,
    Duration? throttle = const Duration(milliseconds: 30),
    Iterable<_is.Table>? alsoTriggerOnTables,
  }) {
    return session.db.watch<SyncRecord>(
      where: where?.call(SyncRecord.t),
      orderBy: orderBy?.call(SyncRecord.t),
      orderByList: orderByList?.call(SyncRecord.t),
      limit: limit,
      offset: offset,
      throttle: throttle,
      alsoTriggerOnTables: alsoTriggerOnTables,
    );
  }

  /// Returns the first matching [SyncRecord] matching the given query parameters.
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
  Future<SyncRecord?> findFirstRow(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<SyncRecordTable>? where,
    int? offset,
    _is.OrderByBuilder<SyncRecordTable>? orderBy,
    _is.OrderByListBuilder<SyncRecordTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findFirstRow<SyncRecord>(
      where: where?.call(SyncRecord.t),
      orderBy: orderBy?.call(SyncRecord.t),
      orderByList: orderByList?.call(SyncRecord.t),
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Finds a single [SyncRecord] by its [id] or null if no such row exists.
  Future<SyncRecord?> findById(
    _is.DatabaseSession session,
    int id, {
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findById<SyncRecord>(
      id,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Inserts all [SyncRecord]s in the list and returns the inserted rows.
  ///
  /// The returned [SyncRecord]s will have their `id` fields set.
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
  Future<List<SyncRecord>> insert(
    _is.DatabaseSession session,
    List<SyncRecord> rows, {
    _is.Transaction? transaction,
    bool ignoreConflicts = false,
    bool noReturn = false,
  }) async {
    return session.db.insert<SyncRecord>(
      rows,
      transaction: transaction,
      ignoreConflicts: ignoreConflicts,
      noReturn: noReturn,
    );
  }

  /// Inserts a single [SyncRecord] and returns the inserted row.
  ///
  /// The returned [SyncRecord] will have its `id` field set.
  Future<SyncRecord> insertRow(
    _is.DatabaseSession session,
    SyncRecord row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.insertRow<SyncRecord>(
      row,
      transaction: transaction,
    );
  }

  /// Upserts all [SyncRecord]s in the list and returns the resulting rows.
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
  /// The returned [SyncRecord]s will have their `id` fields set.
  ///
  /// This is an atomic operation, meaning that if one of the rows fails,
  /// none of the rows will be affected.
  ///
  /// If [noReturn] is set to `true`, the resulting rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<SyncRecord>> upsert(
    _is.DatabaseSession session,
    List<SyncRecord> rows, {
    required _is.ColumnSelections<SyncRecordTable> conflictColumns,
    _is.ColumnSelections<SyncRecordTable>? updateColumns,
    _is.WhereExpressionBuilder<SyncRecordTable>? updateWhere,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.upsert<SyncRecord>(
      rows,
      conflictColumns: conflictColumns(SyncRecord.t),
      updateColumns: updateColumns?.call(SyncRecord.t),
      updateWhere: updateWhere?.call(SyncRecord.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Upserts a single [SyncRecord] and returns the resulting row.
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
  /// The returned [SyncRecord] will have its `id` field set.
  Future<SyncRecord?> upsertRow(
    _is.DatabaseSession session,
    SyncRecord row, {
    required _is.ColumnSelections<SyncRecordTable> conflictColumns,
    _is.ColumnSelections<SyncRecordTable>? updateColumns,
    _is.WhereExpressionBuilder<SyncRecordTable>? updateWhere,
    _is.Transaction? transaction,
  }) async {
    return session.db.upsertRow<SyncRecord>(
      row,
      conflictColumns: conflictColumns(SyncRecord.t),
      updateColumns: updateColumns?.call(SyncRecord.t),
      updateWhere: updateWhere?.call(SyncRecord.t),
      transaction: transaction,
    );
  }

  /// Updates all [SyncRecord]s in the list and returns the updated rows. If
  /// [columns] is provided, only those columns will be updated. Defaults to
  /// all columns.
  /// This is an atomic operation, meaning that if one of the rows fails to
  /// update, none of the rows will be updated.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<SyncRecord>> update(
    _is.DatabaseSession session,
    List<SyncRecord> rows, {
    _is.ColumnSelections<SyncRecordTable>? columns,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.update<SyncRecord>(
      rows,
      columns: columns?.call(SyncRecord.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Updates a single [SyncRecord]. The row needs to have its id set.
  /// Optionally, a list of [columns] can be provided to only update those
  /// columns. Defaults to all columns.
  Future<SyncRecord> updateRow(
    _is.DatabaseSession session,
    SyncRecord row, {
    _is.ColumnSelections<SyncRecordTable>? columns,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateRow<SyncRecord>(
      row,
      columns: columns?.call(SyncRecord.t),
      transaction: transaction,
    );
  }

  /// Updates a single [SyncRecord] by its [id] with the specified [columnValues].
  /// Returns the updated row or null if no row with the given id exists.
  Future<SyncRecord?> updateById(
    _is.DatabaseSession session,
    int id, {
    required _is.ColumnValueListBuilder<SyncRecordUpdateTable> columnValues,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateById<SyncRecord>(
      id,
      columnValues: columnValues(SyncRecord.t.updateTable),
      transaction: transaction,
    );
  }

  /// Updates all [SyncRecord]s matching the [where] expression with the specified [columnValues].
  /// Returns the list of updated rows.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<SyncRecord>> updateWhere(
    _is.DatabaseSession session, {
    required _is.ColumnValueListBuilder<SyncRecordUpdateTable> columnValues,
    required _is.WhereExpressionBuilder<SyncRecordTable> where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<SyncRecordTable>? orderBy,
    _is.OrderByListBuilder<SyncRecordTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.updateWhere<SyncRecord>(
      columnValues: columnValues(SyncRecord.t.updateTable),
      where: where(SyncRecord.t),
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(SyncRecord.t),
      orderByList: orderByList?.call(SyncRecord.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes all [SyncRecord]s in the list and returns the deleted rows.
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
  Future<List<SyncRecord>> delete(
    _is.DatabaseSession session,
    List<SyncRecord> rows, {
    _is.OrderByBuilder<SyncRecordTable>? orderBy,
    _is.OrderByListBuilder<SyncRecordTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.delete<SyncRecord>(
      rows,
      orderBy: orderBy?.call(SyncRecord.t),
      orderByList: orderByList?.call(SyncRecord.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes a single [SyncRecord].
  Future<SyncRecord> deleteRow(
    _is.DatabaseSession session,
    SyncRecord row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.deleteRow<SyncRecord>(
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
  Future<List<SyncRecord>> deleteWhere(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<SyncRecordTable> where,
    _is.OrderByBuilder<SyncRecordTable>? orderBy,
    _is.OrderByListBuilder<SyncRecordTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.deleteWhere<SyncRecord>(
      where: where(SyncRecord.t),
      orderBy: orderBy?.call(SyncRecord.t),
      orderByList: orderByList?.call(SyncRecord.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Counts the number of rows matching the [where] expression. If omitted,
  /// will return the count of all rows in the table.
  Future<int> count(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<SyncRecordTable>? where,
    int? limit,
    _is.Transaction? transaction,
  }) async {
    return session.db.count<SyncRecord>(
      where: where?.call(SyncRecord.t),
      limit: limit,
      transaction: transaction,
    );
  }

  /// Acquires row-level locks on [SyncRecord] rows matching the [where] expression.
  Future<void> lockRows(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<SyncRecordTable> where,
    required _is.LockMode lockMode,
    required _is.Transaction transaction,
    _is.LockBehavior lockBehavior = _is.LockBehavior.wait,
  }) async {
    return session.db.lockRows<SyncRecord>(
      where: where(SyncRecord.t),
      lockMode: lockMode,
      lockBehavior: lockBehavior,
      transaction: transaction,
    );
  }
}
