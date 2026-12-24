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

/// A family: everyone in it shares one money book.
abstract class Family implements _is.TableRow<int?>, _is.ProtocolSerialization {
  Family._({
    this.id,
    required this.name,
    required this.ownerUserId,
    required this.inviteCode,
    this.mainCurrencyId,
    int? changeCounter,
    DateTime? createdAt,
  }) : changeCounter = changeCounter ?? 0,
       createdAt = createdAt ?? DateTime.now();

  factory Family({
    int? id,
    required String name,
    required _is.UuidValue ownerUserId,
    required String inviteCode,
    String? mainCurrencyId,
    int? changeCounter,
    DateTime? createdAt,
  }) = _FamilyImpl;

  factory Family.fromJson(Map<String, dynamic> jsonSerialization) {
    return Family(
      id: jsonSerialization['id'] as int?,
      name: jsonSerialization['name'] as String,
      ownerUserId: _is.UuidValueJsonExtension.fromJson(
        jsonSerialization['ownerUserId'],
      ),
      inviteCode: jsonSerialization['inviteCode'] as String,
      mainCurrencyId: jsonSerialization['mainCurrencyId'] as String?,
      changeCounter: jsonSerialization['changeCounter'] as int?,
      createdAt: jsonSerialization['createdAt'] == null
          ? null
          : _is.DateTimeJsonExtension.fromJson(jsonSerialization['createdAt']),
    );
  }

  static final t = FamilyTable();

  static const db = FamilyRepository._();

  @override
  int? id;

  String name;

  /// The person who created the family. They always see and may do everything.
  _is.UuidValue ownerUserId;

  /// The code others type to join. The owner can make a new one.
  String inviteCode;

  /// The id (made on the owner's phone) of the currency reports are shown in.
  String? mainCurrencyId;

  /// Counts saved changes. Each saved record gets the next number, so a phone
  /// fetches only what changed since its last sync.
  int changeCounter;

  DateTime createdAt;

  @override
  _is.Table<int?> get table => t;

  /// Returns a shallow copy of this [Family]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  Family copyWith({
    int? id,
    String? name,
    _is.UuidValue? ownerUserId,
    String? inviteCode,
    String? mainCurrencyId,
    int? changeCounter,
    DateTime? createdAt,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'Family',
      if (id != null) 'id': id,
      'name': name,
      'ownerUserId': ownerUserId.toJson(),
      'inviteCode': inviteCode,
      if (mainCurrencyId != null) 'mainCurrencyId': mainCurrencyId,
      'changeCounter': changeCounter,
      'createdAt': createdAt.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'Family',
      if (id != null) 'id': id,
      'name': name,
      'ownerUserId': ownerUserId.toJson(),
      'inviteCode': inviteCode,
      if (mainCurrencyId != null) 'mainCurrencyId': mainCurrencyId,
      'changeCounter': changeCounter,
      'createdAt': createdAt.toJson(),
    };
  }

  static FamilyInclude include() {
    return FamilyInclude._();
  }

  static FamilyIncludeList includeList({
    _is.WhereExpressionBuilder<FamilyTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<FamilyTable>? orderBy,
    _is.OrderByListBuilder<FamilyTable>? orderByList,
    FamilyInclude? include,
  }) {
    return FamilyIncludeList._(
      where: where,
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(Family.t),
      orderByList: orderByList?.call(Family.t),
      include: include,
    );
  }

  @override
  String toString() {
    return _is.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _FamilyImpl extends Family {
  _FamilyImpl({
    int? id,
    required String name,
    required _is.UuidValue ownerUserId,
    required String inviteCode,
    String? mainCurrencyId,
    int? changeCounter,
    DateTime? createdAt,
  }) : super._(
         id: id,
         name: name,
         ownerUserId: ownerUserId,
         inviteCode: inviteCode,
         mainCurrencyId: mainCurrencyId,
         changeCounter: changeCounter,
         createdAt: createdAt,
       );

  /// Returns a shallow copy of this [Family]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  @override
  Family copyWith({
    Object? id = _Undefined,
    String? name,
    _is.UuidValue? ownerUserId,
    String? inviteCode,
    Object? mainCurrencyId = _Undefined,
    int? changeCounter,
    DateTime? createdAt,
  }) {
    return Family(
      id: id is int? ? id : this.id,
      name: name ?? this.name,
      ownerUserId: ownerUserId ?? this.ownerUserId,
      inviteCode: inviteCode ?? this.inviteCode,
      mainCurrencyId: mainCurrencyId is String?
          ? mainCurrencyId
          : this.mainCurrencyId,
      changeCounter: changeCounter ?? this.changeCounter,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}

class FamilyUpdateTable extends _is.UpdateTable<FamilyTable> {
  FamilyUpdateTable(super.table);

  _is.ColumnValue<String, String> name(String value) => _is.ColumnValue(
    table.name,
    value,
  );

  _is.ColumnValue<_is.UuidValue, _is.UuidValue> ownerUserId(
    _is.UuidValue value,
  ) => _is.ColumnValue(
    table.ownerUserId,
    value,
  );

  _is.ColumnValue<String, String> inviteCode(String value) => _is.ColumnValue(
    table.inviteCode,
    value,
  );

  _is.ColumnValue<String, String> mainCurrencyId(String? value) =>
      _is.ColumnValue(
        table.mainCurrencyId,
        value,
      );

  _is.ColumnValue<int, int> changeCounter(int value) => _is.ColumnValue(
    table.changeCounter,
    value,
  );

  _is.ColumnValue<DateTime, DateTime> createdAt(DateTime value) =>
      _is.ColumnValue(
        table.createdAt,
        value,
      );
}

class FamilyTable extends _is.Table<int?> {
  FamilyTable({super.tableRelation}) : super(tableName: 'family') {
    updateTable = FamilyUpdateTable(this);
    name = _is.ColumnString(
      'name',
      this,
    );
    ownerUserId = _is.ColumnUuid(
      'ownerUserId',
      this,
    );
    inviteCode = _is.ColumnString(
      'inviteCode',
      this,
    );
    mainCurrencyId = _is.ColumnString(
      'mainCurrencyId',
      this,
    );
    changeCounter = _is.ColumnInt(
      'changeCounter',
      this,
      hasDefault: true,
    );
    createdAt = _is.ColumnDateTime(
      'createdAt',
      this,
      hasDefault: true,
    );
  }

  late final FamilyUpdateTable updateTable;

  late final _is.ColumnString name;

  /// The person who created the family. They always see and may do everything.
  late final _is.ColumnUuid ownerUserId;

  /// The code others type to join. The owner can make a new one.
  late final _is.ColumnString inviteCode;

  /// The id (made on the owner's phone) of the currency reports are shown in.
  late final _is.ColumnString mainCurrencyId;

  /// Counts saved changes. Each saved record gets the next number, so a phone
  /// fetches only what changed since its last sync.
  late final _is.ColumnInt changeCounter;

  late final _is.ColumnDateTime createdAt;

  @override
  List<_is.Column> get columns => [
    id,
    name,
    ownerUserId,
    inviteCode,
    mainCurrencyId,
    changeCounter,
    createdAt,
  ];
}

class FamilyInclude extends _is.IncludeObject {
  FamilyInclude._();

  @override
  Map<String, _is.Include?> get includes => {};

  @override
  _is.Table<int?> get table => Family.t;
}

class FamilyIncludeList extends _is.IncludeList {
  FamilyIncludeList._({
    _is.WhereExpressionBuilder<FamilyTable>? where,
    super.limit,
    super.offset,
    super.orderBy,
    super.orderByList,
    super.include,
  }) {
    super.where = where?.call(Family.t);
  }

  @override
  Map<String, _is.Include?> get includes => include?.includes ?? {};

  @override
  _is.Table<int?> get table => Family.t;
}

class FamilyRepository {
  const FamilyRepository._();

  /// Returns a list of [Family]s matching the given query parameters.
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
  Future<List<Family>> find(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<FamilyTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<FamilyTable>? orderBy,
    _is.OrderByListBuilder<FamilyTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.find<Family>(
      where: where?.call(Family.t),
      orderBy: orderBy?.call(Family.t),
      orderByList: orderByList?.call(Family.t),
      limit: limit,
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Emits [Family]s matching the given query parameters every time the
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
  /// to that set. Pass [Table] instances such as `Family.t`.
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
  _ida.Stream<List<Family>> watch(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<FamilyTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<FamilyTable>? orderBy,
    _is.OrderByListBuilder<FamilyTable>? orderByList,
    Duration? throttle = const Duration(milliseconds: 30),
    Iterable<_is.Table>? alsoTriggerOnTables,
  }) {
    return session.db.watch<Family>(
      where: where?.call(Family.t),
      orderBy: orderBy?.call(Family.t),
      orderByList: orderByList?.call(Family.t),
      limit: limit,
      offset: offset,
      throttle: throttle,
      alsoTriggerOnTables: alsoTriggerOnTables,
    );
  }

  /// Returns the first matching [Family] matching the given query parameters.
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
  Future<Family?> findFirstRow(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<FamilyTable>? where,
    int? offset,
    _is.OrderByBuilder<FamilyTable>? orderBy,
    _is.OrderByListBuilder<FamilyTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findFirstRow<Family>(
      where: where?.call(Family.t),
      orderBy: orderBy?.call(Family.t),
      orderByList: orderByList?.call(Family.t),
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Finds a single [Family] by its [id] or null if no such row exists.
  Future<Family?> findById(
    _is.DatabaseSession session,
    int id, {
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findById<Family>(
      id,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Inserts all [Family]s in the list and returns the inserted rows.
  ///
  /// The returned [Family]s will have their `id` fields set.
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
  Future<List<Family>> insert(
    _is.DatabaseSession session,
    List<Family> rows, {
    _is.Transaction? transaction,
    bool ignoreConflicts = false,
    bool noReturn = false,
  }) async {
    return session.db.insert<Family>(
      rows,
      transaction: transaction,
      ignoreConflicts: ignoreConflicts,
      noReturn: noReturn,
    );
  }

  /// Inserts a single [Family] and returns the inserted row.
  ///
  /// The returned [Family] will have its `id` field set.
  Future<Family> insertRow(
    _is.DatabaseSession session,
    Family row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.insertRow<Family>(
      row,
      transaction: transaction,
    );
  }

  /// Upserts all [Family]s in the list and returns the resulting rows.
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
  /// The returned [Family]s will have their `id` fields set.
  ///
  /// This is an atomic operation, meaning that if one of the rows fails,
  /// none of the rows will be affected.
  ///
  /// If [noReturn] is set to `true`, the resulting rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<Family>> upsert(
    _is.DatabaseSession session,
    List<Family> rows, {
    required _is.ColumnSelections<FamilyTable> conflictColumns,
    _is.ColumnSelections<FamilyTable>? updateColumns,
    _is.WhereExpressionBuilder<FamilyTable>? updateWhere,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.upsert<Family>(
      rows,
      conflictColumns: conflictColumns(Family.t),
      updateColumns: updateColumns?.call(Family.t),
      updateWhere: updateWhere?.call(Family.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Upserts a single [Family] and returns the resulting row.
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
  /// The returned [Family] will have its `id` field set.
  Future<Family?> upsertRow(
    _is.DatabaseSession session,
    Family row, {
    required _is.ColumnSelections<FamilyTable> conflictColumns,
    _is.ColumnSelections<FamilyTable>? updateColumns,
    _is.WhereExpressionBuilder<FamilyTable>? updateWhere,
    _is.Transaction? transaction,
  }) async {
    return session.db.upsertRow<Family>(
      row,
      conflictColumns: conflictColumns(Family.t),
      updateColumns: updateColumns?.call(Family.t),
      updateWhere: updateWhere?.call(Family.t),
      transaction: transaction,
    );
  }

  /// Updates all [Family]s in the list and returns the updated rows. If
  /// [columns] is provided, only those columns will be updated. Defaults to
  /// all columns.
  /// This is an atomic operation, meaning that if one of the rows fails to
  /// update, none of the rows will be updated.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<Family>> update(
    _is.DatabaseSession session,
    List<Family> rows, {
    _is.ColumnSelections<FamilyTable>? columns,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.update<Family>(
      rows,
      columns: columns?.call(Family.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Updates a single [Family]. The row needs to have its id set.
  /// Optionally, a list of [columns] can be provided to only update those
  /// columns. Defaults to all columns.
  Future<Family> updateRow(
    _is.DatabaseSession session,
    Family row, {
    _is.ColumnSelections<FamilyTable>? columns,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateRow<Family>(
      row,
      columns: columns?.call(Family.t),
      transaction: transaction,
    );
  }

  /// Updates a single [Family] by its [id] with the specified [columnValues].
  /// Returns the updated row or null if no row with the given id exists.
  Future<Family?> updateById(
    _is.DatabaseSession session,
    int id, {
    required _is.ColumnValueListBuilder<FamilyUpdateTable> columnValues,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateById<Family>(
      id,
      columnValues: columnValues(Family.t.updateTable),
      transaction: transaction,
    );
  }

  /// Updates all [Family]s matching the [where] expression with the specified [columnValues].
  /// Returns the list of updated rows.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<Family>> updateWhere(
    _is.DatabaseSession session, {
    required _is.ColumnValueListBuilder<FamilyUpdateTable> columnValues,
    required _is.WhereExpressionBuilder<FamilyTable> where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<FamilyTable>? orderBy,
    _is.OrderByListBuilder<FamilyTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.updateWhere<Family>(
      columnValues: columnValues(Family.t.updateTable),
      where: where(Family.t),
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(Family.t),
      orderByList: orderByList?.call(Family.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes all [Family]s in the list and returns the deleted rows.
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
  Future<List<Family>> delete(
    _is.DatabaseSession session,
    List<Family> rows, {
    _is.OrderByBuilder<FamilyTable>? orderBy,
    _is.OrderByListBuilder<FamilyTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.delete<Family>(
      rows,
      orderBy: orderBy?.call(Family.t),
      orderByList: orderByList?.call(Family.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes a single [Family].
  Future<Family> deleteRow(
    _is.DatabaseSession session,
    Family row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.deleteRow<Family>(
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
  Future<List<Family>> deleteWhere(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<FamilyTable> where,
    _is.OrderByBuilder<FamilyTable>? orderBy,
    _is.OrderByListBuilder<FamilyTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.deleteWhere<Family>(
      where: where(Family.t),
      orderBy: orderBy?.call(Family.t),
      orderByList: orderByList?.call(Family.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Counts the number of rows matching the [where] expression. If omitted,
  /// will return the count of all rows in the table.
  Future<int> count(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<FamilyTable>? where,
    int? limit,
    _is.Transaction? transaction,
  }) async {
    return session.db.count<Family>(
      where: where?.call(Family.t),
      limit: limit,
      transaction: transaction,
    );
  }

  /// Acquires row-level locks on [Family] rows matching the [where] expression.
  Future<void> lockRows(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<FamilyTable> where,
    required _is.LockMode lockMode,
    required _is.Transaction transaction,
    _is.LockBehavior lockBehavior = _is.LockBehavior.wait,
  }) async {
    return session.db.lockRows<Family>(
      where: where(Family.t),
      lockMode: lockMode,
      lockBehavior: lockBehavior,
      transaction: transaction,
    );
  }
}
