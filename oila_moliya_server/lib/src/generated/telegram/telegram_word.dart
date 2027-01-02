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

/// A word the bot learned for a category, from a family member's pick:
/// after "yandex" goes on Transport once, it goes there by itself.
abstract class TelegramWord
    implements _is.TableRow<int?>, _is.ProtocolSerialization {
  TelegramWord._({
    this.id,
    required this.familyId,
    required this.word,
    required this.categoryId,
  });

  factory TelegramWord({
    int? id,
    required int familyId,
    required String word,
    required String categoryId,
  }) = _TelegramWordImpl;

  factory TelegramWord.fromJson(Map<String, dynamic> jsonSerialization) {
    return TelegramWord(
      id: jsonSerialization['id'] as int?,
      familyId: jsonSerialization['familyId'] as int,
      word: jsonSerialization['word'] as String,
      categoryId: jsonSerialization['categoryId'] as String,
    );
  }

  static final t = TelegramWordTable();

  static const db = TelegramWordRepository._();

  @override
  int? id;

  int familyId;

  String word;

  String categoryId;

  @override
  _is.Table<int?> get table => t;

  /// Returns a shallow copy of this [TelegramWord]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  TelegramWord copyWith({
    int? id,
    int? familyId,
    String? word,
    String? categoryId,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'TelegramWord',
      if (id != null) 'id': id,
      'familyId': familyId,
      'word': word,
      'categoryId': categoryId,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'TelegramWord',
      if (id != null) 'id': id,
      'familyId': familyId,
      'word': word,
      'categoryId': categoryId,
    };
  }

  static TelegramWordInclude include() {
    return TelegramWordInclude._();
  }

  static TelegramWordIncludeList includeList({
    _is.WhereExpressionBuilder<TelegramWordTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<TelegramWordTable>? orderBy,
    _is.OrderByListBuilder<TelegramWordTable>? orderByList,
    TelegramWordInclude? include,
  }) {
    return TelegramWordIncludeList._(
      where: where,
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(TelegramWord.t),
      orderByList: orderByList?.call(TelegramWord.t),
      include: include,
    );
  }

  @override
  String toString() {
    return _is.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _TelegramWordImpl extends TelegramWord {
  _TelegramWordImpl({
    int? id,
    required int familyId,
    required String word,
    required String categoryId,
  }) : super._(
         id: id,
         familyId: familyId,
         word: word,
         categoryId: categoryId,
       );

  /// Returns a shallow copy of this [TelegramWord]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  @override
  TelegramWord copyWith({
    Object? id = _Undefined,
    int? familyId,
    String? word,
    String? categoryId,
  }) {
    return TelegramWord(
      id: id is int? ? id : this.id,
      familyId: familyId ?? this.familyId,
      word: word ?? this.word,
      categoryId: categoryId ?? this.categoryId,
    );
  }
}

class TelegramWordUpdateTable extends _is.UpdateTable<TelegramWordTable> {
  TelegramWordUpdateTable(super.table);

  _is.ColumnValue<int, int> familyId(int value) => _is.ColumnValue(
    table.familyId,
    value,
  );

  _is.ColumnValue<String, String> word(String value) => _is.ColumnValue(
    table.word,
    value,
  );

  _is.ColumnValue<String, String> categoryId(String value) => _is.ColumnValue(
    table.categoryId,
    value,
  );
}

class TelegramWordTable extends _is.Table<int?> {
  TelegramWordTable({super.tableRelation}) : super(tableName: 'telegram_word') {
    updateTable = TelegramWordUpdateTable(this);
    familyId = _is.ColumnInt(
      'familyId',
      this,
    );
    word = _is.ColumnString(
      'word',
      this,
    );
    categoryId = _is.ColumnString(
      'categoryId',
      this,
    );
  }

  late final TelegramWordUpdateTable updateTable;

  late final _is.ColumnInt familyId;

  late final _is.ColumnString word;

  late final _is.ColumnString categoryId;

  @override
  List<_is.Column> get columns => [
    id,
    familyId,
    word,
    categoryId,
  ];
}

class TelegramWordInclude extends _is.IncludeObject {
  TelegramWordInclude._();

  @override
  Map<String, _is.Include?> get includes => {};

  @override
  _is.Table<int?> get table => TelegramWord.t;
}

class TelegramWordIncludeList extends _is.IncludeList {
  TelegramWordIncludeList._({
    _is.WhereExpressionBuilder<TelegramWordTable>? where,
    super.limit,
    super.offset,
    super.orderBy,
    super.orderByList,
    super.include,
  }) {
    super.where = where?.call(TelegramWord.t);
  }

  @override
  Map<String, _is.Include?> get includes => include?.includes ?? {};

  @override
  _is.Table<int?> get table => TelegramWord.t;
}

class TelegramWordRepository {
  const TelegramWordRepository._();

  /// Returns a list of [TelegramWord]s matching the given query parameters.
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
  Future<List<TelegramWord>> find(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<TelegramWordTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<TelegramWordTable>? orderBy,
    _is.OrderByListBuilder<TelegramWordTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.find<TelegramWord>(
      where: where?.call(TelegramWord.t),
      orderBy: orderBy?.call(TelegramWord.t),
      orderByList: orderByList?.call(TelegramWord.t),
      limit: limit,
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Emits [TelegramWord]s matching the given query parameters every time the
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
  /// to that set. Pass [Table] instances such as `TelegramWord.t`.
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
  _ida.Stream<List<TelegramWord>> watch(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<TelegramWordTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<TelegramWordTable>? orderBy,
    _is.OrderByListBuilder<TelegramWordTable>? orderByList,
    Duration? throttle = const Duration(milliseconds: 30),
    Iterable<_is.Table>? alsoTriggerOnTables,
  }) {
    return session.db.watch<TelegramWord>(
      where: where?.call(TelegramWord.t),
      orderBy: orderBy?.call(TelegramWord.t),
      orderByList: orderByList?.call(TelegramWord.t),
      limit: limit,
      offset: offset,
      throttle: throttle,
      alsoTriggerOnTables: alsoTriggerOnTables,
    );
  }

  /// Returns the first matching [TelegramWord] matching the given query parameters.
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
  Future<TelegramWord?> findFirstRow(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<TelegramWordTable>? where,
    int? offset,
    _is.OrderByBuilder<TelegramWordTable>? orderBy,
    _is.OrderByListBuilder<TelegramWordTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findFirstRow<TelegramWord>(
      where: where?.call(TelegramWord.t),
      orderBy: orderBy?.call(TelegramWord.t),
      orderByList: orderByList?.call(TelegramWord.t),
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Finds a single [TelegramWord] by its [id] or null if no such row exists.
  Future<TelegramWord?> findById(
    _is.DatabaseSession session,
    int id, {
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findById<TelegramWord>(
      id,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Inserts all [TelegramWord]s in the list and returns the inserted rows.
  ///
  /// The returned [TelegramWord]s will have their `id` fields set.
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
  Future<List<TelegramWord>> insert(
    _is.DatabaseSession session,
    List<TelegramWord> rows, {
    _is.Transaction? transaction,
    bool ignoreConflicts = false,
    bool noReturn = false,
  }) async {
    return session.db.insert<TelegramWord>(
      rows,
      transaction: transaction,
      ignoreConflicts: ignoreConflicts,
      noReturn: noReturn,
    );
  }

  /// Inserts a single [TelegramWord] and returns the inserted row.
  ///
  /// The returned [TelegramWord] will have its `id` field set.
  Future<TelegramWord> insertRow(
    _is.DatabaseSession session,
    TelegramWord row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.insertRow<TelegramWord>(
      row,
      transaction: transaction,
    );
  }

  /// Upserts all [TelegramWord]s in the list and returns the resulting rows.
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
  /// The returned [TelegramWord]s will have their `id` fields set.
  ///
  /// This is an atomic operation, meaning that if one of the rows fails,
  /// none of the rows will be affected.
  ///
  /// If [noReturn] is set to `true`, the resulting rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<TelegramWord>> upsert(
    _is.DatabaseSession session,
    List<TelegramWord> rows, {
    required _is.ColumnSelections<TelegramWordTable> conflictColumns,
    _is.ColumnSelections<TelegramWordTable>? updateColumns,
    _is.WhereExpressionBuilder<TelegramWordTable>? updateWhere,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.upsert<TelegramWord>(
      rows,
      conflictColumns: conflictColumns(TelegramWord.t),
      updateColumns: updateColumns?.call(TelegramWord.t),
      updateWhere: updateWhere?.call(TelegramWord.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Upserts a single [TelegramWord] and returns the resulting row.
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
  /// The returned [TelegramWord] will have its `id` field set.
  Future<TelegramWord?> upsertRow(
    _is.DatabaseSession session,
    TelegramWord row, {
    required _is.ColumnSelections<TelegramWordTable> conflictColumns,
    _is.ColumnSelections<TelegramWordTable>? updateColumns,
    _is.WhereExpressionBuilder<TelegramWordTable>? updateWhere,
    _is.Transaction? transaction,
  }) async {
    return session.db.upsertRow<TelegramWord>(
      row,
      conflictColumns: conflictColumns(TelegramWord.t),
      updateColumns: updateColumns?.call(TelegramWord.t),
      updateWhere: updateWhere?.call(TelegramWord.t),
      transaction: transaction,
    );
  }

  /// Updates all [TelegramWord]s in the list and returns the updated rows. If
  /// [columns] is provided, only those columns will be updated. Defaults to
  /// all columns.
  /// This is an atomic operation, meaning that if one of the rows fails to
  /// update, none of the rows will be updated.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<TelegramWord>> update(
    _is.DatabaseSession session,
    List<TelegramWord> rows, {
    _is.ColumnSelections<TelegramWordTable>? columns,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.update<TelegramWord>(
      rows,
      columns: columns?.call(TelegramWord.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Updates a single [TelegramWord]. The row needs to have its id set.
  /// Optionally, a list of [columns] can be provided to only update those
  /// columns. Defaults to all columns.
  Future<TelegramWord> updateRow(
    _is.DatabaseSession session,
    TelegramWord row, {
    _is.ColumnSelections<TelegramWordTable>? columns,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateRow<TelegramWord>(
      row,
      columns: columns?.call(TelegramWord.t),
      transaction: transaction,
    );
  }

  /// Updates a single [TelegramWord] by its [id] with the specified [columnValues].
  /// Returns the updated row or null if no row with the given id exists.
  Future<TelegramWord?> updateById(
    _is.DatabaseSession session,
    int id, {
    required _is.ColumnValueListBuilder<TelegramWordUpdateTable> columnValues,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateById<TelegramWord>(
      id,
      columnValues: columnValues(TelegramWord.t.updateTable),
      transaction: transaction,
    );
  }

  /// Updates all [TelegramWord]s matching the [where] expression with the specified [columnValues].
  /// Returns the list of updated rows.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<TelegramWord>> updateWhere(
    _is.DatabaseSession session, {
    required _is.ColumnValueListBuilder<TelegramWordUpdateTable> columnValues,
    required _is.WhereExpressionBuilder<TelegramWordTable> where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<TelegramWordTable>? orderBy,
    _is.OrderByListBuilder<TelegramWordTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.updateWhere<TelegramWord>(
      columnValues: columnValues(TelegramWord.t.updateTable),
      where: where(TelegramWord.t),
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(TelegramWord.t),
      orderByList: orderByList?.call(TelegramWord.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes all [TelegramWord]s in the list and returns the deleted rows.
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
  Future<List<TelegramWord>> delete(
    _is.DatabaseSession session,
    List<TelegramWord> rows, {
    _is.OrderByBuilder<TelegramWordTable>? orderBy,
    _is.OrderByListBuilder<TelegramWordTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.delete<TelegramWord>(
      rows,
      orderBy: orderBy?.call(TelegramWord.t),
      orderByList: orderByList?.call(TelegramWord.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes a single [TelegramWord].
  Future<TelegramWord> deleteRow(
    _is.DatabaseSession session,
    TelegramWord row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.deleteRow<TelegramWord>(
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
  Future<List<TelegramWord>> deleteWhere(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<TelegramWordTable> where,
    _is.OrderByBuilder<TelegramWordTable>? orderBy,
    _is.OrderByListBuilder<TelegramWordTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.deleteWhere<TelegramWord>(
      where: where(TelegramWord.t),
      orderBy: orderBy?.call(TelegramWord.t),
      orderByList: orderByList?.call(TelegramWord.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Counts the number of rows matching the [where] expression. If omitted,
  /// will return the count of all rows in the table.
  Future<int> count(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<TelegramWordTable>? where,
    int? limit,
    _is.Transaction? transaction,
  }) async {
    return session.db.count<TelegramWord>(
      where: where?.call(TelegramWord.t),
      limit: limit,
      transaction: transaction,
    );
  }

  /// Acquires row-level locks on [TelegramWord] rows matching the [where] expression.
  Future<void> lockRows(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<TelegramWordTable> where,
    required _is.LockMode lockMode,
    required _is.Transaction transaction,
    _is.LockBehavior lockBehavior = _is.LockBehavior.wait,
  }) async {
    return session.db.lockRows<TelegramWord>(
      where: where(TelegramWord.t),
      lockMode: lockMode,
      lockBehavior: lockBehavior,
      transaction: transaction,
    );
  }
}
