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

/// The model and tokens of one Studio test run (#663). No text is stored.
abstract class TestRunUsageRecord
    implements _is.TableRow<int?>, _is.ProtocolSerialization {
  TestRunUsageRecord._({
    this.id,
    required this.draftId,
    required this.modelProvider,
    required this.modelId,
    this.inputTokens,
    this.outputTokens,
    required this.createdAt,
  });

  factory TestRunUsageRecord({
    int? id,
    required int draftId,
    required String modelProvider,
    required String modelId,
    int? inputTokens,
    int? outputTokens,
    required DateTime createdAt,
  }) = _TestRunUsageRecordImpl;

  factory TestRunUsageRecord.fromJson(Map<String, dynamic> jsonSerialization) {
    return TestRunUsageRecord(
      id: jsonSerialization['id'] as int?,
      draftId: jsonSerialization['draftId'] as int,
      modelProvider: jsonSerialization['modelProvider'] as String,
      modelId: jsonSerialization['modelId'] as String,
      inputTokens: jsonSerialization['inputTokens'] as int?,
      outputTokens: jsonSerialization['outputTokens'] as int?,
      createdAt: _is.DateTimeJsonExtension.fromJson(
        jsonSerialization['createdAt'],
      ),
    );
  }

  static final t = TestRunUsageRecordTable();

  static const db = TestRunUsageRecordRepository._();

  @override
  int? id;

  int draftId;

  /// The draft manifest's model.provider and model.id.
  String modelProvider;

  String modelId;

  /// Null when the provider did not report them.
  int? inputTokens;

  int? outputTokens;

  DateTime createdAt;

  @override
  _is.Table<int?> get table => t;

  /// Returns a shallow copy of this [TestRunUsageRecord]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  TestRunUsageRecord copyWith({
    int? id,
    int? draftId,
    String? modelProvider,
    String? modelId,
    int? inputTokens,
    int? outputTokens,
    DateTime? createdAt,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'TestRunUsageRecord',
      if (id != null) 'id': id,
      'draftId': draftId,
      'modelProvider': modelProvider,
      'modelId': modelId,
      if (inputTokens != null) 'inputTokens': inputTokens,
      if (outputTokens != null) 'outputTokens': outputTokens,
      'createdAt': createdAt.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {};
  }

  static TestRunUsageRecordInclude include() {
    return TestRunUsageRecordInclude._();
  }

  static TestRunUsageRecordIncludeList includeList({
    _is.WhereExpressionBuilder<TestRunUsageRecordTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<TestRunUsageRecordTable>? orderBy,
    _is.OrderByListBuilder<TestRunUsageRecordTable>? orderByList,
    TestRunUsageRecordInclude? include,
  }) {
    return TestRunUsageRecordIncludeList._(
      where: where,
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(TestRunUsageRecord.t),
      orderByList: orderByList?.call(TestRunUsageRecord.t),
      include: include,
    );
  }

  @override
  String toString() {
    return _is.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _TestRunUsageRecordImpl extends TestRunUsageRecord {
  _TestRunUsageRecordImpl({
    int? id,
    required int draftId,
    required String modelProvider,
    required String modelId,
    int? inputTokens,
    int? outputTokens,
    required DateTime createdAt,
  }) : super._(
         id: id,
         draftId: draftId,
         modelProvider: modelProvider,
         modelId: modelId,
         inputTokens: inputTokens,
         outputTokens: outputTokens,
         createdAt: createdAt,
       );

  /// Returns a shallow copy of this [TestRunUsageRecord]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  @override
  TestRunUsageRecord copyWith({
    Object? id = _Undefined,
    int? draftId,
    String? modelProvider,
    String? modelId,
    Object? inputTokens = _Undefined,
    Object? outputTokens = _Undefined,
    DateTime? createdAt,
  }) {
    return TestRunUsageRecord(
      id: id is int? ? id : this.id,
      draftId: draftId ?? this.draftId,
      modelProvider: modelProvider ?? this.modelProvider,
      modelId: modelId ?? this.modelId,
      inputTokens: inputTokens is int? ? inputTokens : this.inputTokens,
      outputTokens: outputTokens is int? ? outputTokens : this.outputTokens,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}

class TestRunUsageRecordUpdateTable
    extends _is.UpdateTable<TestRunUsageRecordTable> {
  TestRunUsageRecordUpdateTable(super.table);

  _is.ColumnValue<int, int> draftId(int value) => _is.ColumnValue(
    table.draftId,
    value,
  );

  _is.ColumnValue<String, String> modelProvider(String value) =>
      _is.ColumnValue(
        table.modelProvider,
        value,
      );

  _is.ColumnValue<String, String> modelId(String value) => _is.ColumnValue(
    table.modelId,
    value,
  );

  _is.ColumnValue<int, int> inputTokens(int? value) => _is.ColumnValue(
    table.inputTokens,
    value,
  );

  _is.ColumnValue<int, int> outputTokens(int? value) => _is.ColumnValue(
    table.outputTokens,
    value,
  );

  _is.ColumnValue<DateTime, DateTime> createdAt(DateTime value) =>
      _is.ColumnValue(
        table.createdAt,
        value,
      );
}

class TestRunUsageRecordTable extends _is.Table<int?> {
  TestRunUsageRecordTable({super.tableRelation})
    : super(tableName: 'test_run_usage') {
    updateTable = TestRunUsageRecordUpdateTable(this);
    draftId = _is.ColumnInt(
      'draftId',
      this,
    );
    modelProvider = _is.ColumnString(
      'modelProvider',
      this,
    );
    modelId = _is.ColumnString(
      'modelId',
      this,
    );
    inputTokens = _is.ColumnInt(
      'inputTokens',
      this,
    );
    outputTokens = _is.ColumnInt(
      'outputTokens',
      this,
    );
    createdAt = _is.ColumnDateTime(
      'createdAt',
      this,
    );
  }

  late final TestRunUsageRecordUpdateTable updateTable;

  late final _is.ColumnInt draftId;

  /// The draft manifest's model.provider and model.id.
  late final _is.ColumnString modelProvider;

  late final _is.ColumnString modelId;

  /// Null when the provider did not report them.
  late final _is.ColumnInt inputTokens;

  late final _is.ColumnInt outputTokens;

  late final _is.ColumnDateTime createdAt;

  @override
  List<_is.Column> get columns => [
    id,
    draftId,
    modelProvider,
    modelId,
    inputTokens,
    outputTokens,
    createdAt,
  ];
}

class TestRunUsageRecordInclude extends _is.IncludeObject {
  TestRunUsageRecordInclude._();

  @override
  Map<String, _is.Include?> get includes => {};

  @override
  _is.Table<int?> get table => TestRunUsageRecord.t;
}

class TestRunUsageRecordIncludeList extends _is.IncludeList {
  TestRunUsageRecordIncludeList._({
    _is.WhereExpressionBuilder<TestRunUsageRecordTable>? where,
    super.limit,
    super.offset,
    super.orderBy,
    super.orderByList,
    super.include,
  }) {
    super.where = where?.call(TestRunUsageRecord.t);
  }

  @override
  Map<String, _is.Include?> get includes => include?.includes ?? {};

  @override
  _is.Table<int?> get table => TestRunUsageRecord.t;
}

class TestRunUsageRecordRepository {
  const TestRunUsageRecordRepository._();

  /// Returns a list of [TestRunUsageRecord]s matching the given query parameters.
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
  Future<List<TestRunUsageRecord>> find(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<TestRunUsageRecordTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<TestRunUsageRecordTable>? orderBy,
    _is.OrderByListBuilder<TestRunUsageRecordTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.find<TestRunUsageRecord>(
      where: where?.call(TestRunUsageRecord.t),
      orderBy: orderBy?.call(TestRunUsageRecord.t),
      orderByList: orderByList?.call(TestRunUsageRecord.t),
      limit: limit,
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Emits [TestRunUsageRecord]s matching the given query parameters every time the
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
  /// to that set. Pass [Table] instances such as `TestRunUsageRecord.t`.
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
  _ida.Stream<List<TestRunUsageRecord>> watch(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<TestRunUsageRecordTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<TestRunUsageRecordTable>? orderBy,
    _is.OrderByListBuilder<TestRunUsageRecordTable>? orderByList,
    Duration? throttle = const Duration(milliseconds: 30),
    Iterable<_is.Table>? alsoTriggerOnTables,
  }) {
    return session.db.watch<TestRunUsageRecord>(
      where: where?.call(TestRunUsageRecord.t),
      orderBy: orderBy?.call(TestRunUsageRecord.t),
      orderByList: orderByList?.call(TestRunUsageRecord.t),
      limit: limit,
      offset: offset,
      throttle: throttle,
      alsoTriggerOnTables: alsoTriggerOnTables,
    );
  }

  /// Returns the first matching [TestRunUsageRecord] matching the given query parameters.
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
  Future<TestRunUsageRecord?> findFirstRow(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<TestRunUsageRecordTable>? where,
    int? offset,
    _is.OrderByBuilder<TestRunUsageRecordTable>? orderBy,
    _is.OrderByListBuilder<TestRunUsageRecordTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findFirstRow<TestRunUsageRecord>(
      where: where?.call(TestRunUsageRecord.t),
      orderBy: orderBy?.call(TestRunUsageRecord.t),
      orderByList: orderByList?.call(TestRunUsageRecord.t),
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Finds a single [TestRunUsageRecord] by its [id] or null if no such row exists.
  Future<TestRunUsageRecord?> findById(
    _is.DatabaseSession session,
    int id, {
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findById<TestRunUsageRecord>(
      id,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Inserts all [TestRunUsageRecord]s in the list and returns the inserted rows.
  ///
  /// The returned [TestRunUsageRecord]s will have their `id` fields set.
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
  Future<List<TestRunUsageRecord>> insert(
    _is.DatabaseSession session,
    List<TestRunUsageRecord> rows, {
    _is.Transaction? transaction,
    bool ignoreConflicts = false,
    bool noReturn = false,
  }) async {
    return session.db.insert<TestRunUsageRecord>(
      rows,
      transaction: transaction,
      ignoreConflicts: ignoreConflicts,
      noReturn: noReturn,
    );
  }

  /// Inserts a single [TestRunUsageRecord] and returns the inserted row.
  ///
  /// The returned [TestRunUsageRecord] will have its `id` field set.
  Future<TestRunUsageRecord> insertRow(
    _is.DatabaseSession session,
    TestRunUsageRecord row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.insertRow<TestRunUsageRecord>(
      row,
      transaction: transaction,
    );
  }

  /// Upserts all [TestRunUsageRecord]s in the list and returns the resulting rows.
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
  /// The returned [TestRunUsageRecord]s will have their `id` fields set.
  ///
  /// This is an atomic operation, meaning that if one of the rows fails,
  /// none of the rows will be affected.
  ///
  /// If [noReturn] is set to `true`, the resulting rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<TestRunUsageRecord>> upsert(
    _is.DatabaseSession session,
    List<TestRunUsageRecord> rows, {
    required _is.ColumnSelections<TestRunUsageRecordTable> conflictColumns,
    _is.ColumnSelections<TestRunUsageRecordTable>? updateColumns,
    _is.WhereExpressionBuilder<TestRunUsageRecordTable>? updateWhere,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.upsert<TestRunUsageRecord>(
      rows,
      conflictColumns: conflictColumns(TestRunUsageRecord.t),
      updateColumns: updateColumns?.call(TestRunUsageRecord.t),
      updateWhere: updateWhere?.call(TestRunUsageRecord.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Upserts a single [TestRunUsageRecord] and returns the resulting row.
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
  /// The returned [TestRunUsageRecord] will have its `id` field set.
  Future<TestRunUsageRecord?> upsertRow(
    _is.DatabaseSession session,
    TestRunUsageRecord row, {
    required _is.ColumnSelections<TestRunUsageRecordTable> conflictColumns,
    _is.ColumnSelections<TestRunUsageRecordTable>? updateColumns,
    _is.WhereExpressionBuilder<TestRunUsageRecordTable>? updateWhere,
    _is.Transaction? transaction,
  }) async {
    return session.db.upsertRow<TestRunUsageRecord>(
      row,
      conflictColumns: conflictColumns(TestRunUsageRecord.t),
      updateColumns: updateColumns?.call(TestRunUsageRecord.t),
      updateWhere: updateWhere?.call(TestRunUsageRecord.t),
      transaction: transaction,
    );
  }

  /// Updates all [TestRunUsageRecord]s in the list and returns the updated rows. If
  /// [columns] is provided, only those columns will be updated. Defaults to
  /// all columns.
  /// This is an atomic operation, meaning that if one of the rows fails to
  /// update, none of the rows will be updated.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<TestRunUsageRecord>> update(
    _is.DatabaseSession session,
    List<TestRunUsageRecord> rows, {
    _is.ColumnSelections<TestRunUsageRecordTable>? columns,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.update<TestRunUsageRecord>(
      rows,
      columns: columns?.call(TestRunUsageRecord.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Updates a single [TestRunUsageRecord]. The row needs to have its id set.
  /// Optionally, a list of [columns] can be provided to only update those
  /// columns. Defaults to all columns.
  Future<TestRunUsageRecord> updateRow(
    _is.DatabaseSession session,
    TestRunUsageRecord row, {
    _is.ColumnSelections<TestRunUsageRecordTable>? columns,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateRow<TestRunUsageRecord>(
      row,
      columns: columns?.call(TestRunUsageRecord.t),
      transaction: transaction,
    );
  }

  /// Updates a single [TestRunUsageRecord] by its [id] with the specified [columnValues].
  /// Returns the updated row or null if no row with the given id exists.
  Future<TestRunUsageRecord?> updateById(
    _is.DatabaseSession session,
    int id, {
    required _is.ColumnValueListBuilder<TestRunUsageRecordUpdateTable>
    columnValues,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateById<TestRunUsageRecord>(
      id,
      columnValues: columnValues(TestRunUsageRecord.t.updateTable),
      transaction: transaction,
    );
  }

  /// Updates all [TestRunUsageRecord]s matching the [where] expression with the specified [columnValues].
  /// Returns the list of updated rows.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<TestRunUsageRecord>> updateWhere(
    _is.DatabaseSession session, {
    required _is.ColumnValueListBuilder<TestRunUsageRecordUpdateTable>
    columnValues,
    required _is.WhereExpressionBuilder<TestRunUsageRecordTable> where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<TestRunUsageRecordTable>? orderBy,
    _is.OrderByListBuilder<TestRunUsageRecordTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.updateWhere<TestRunUsageRecord>(
      columnValues: columnValues(TestRunUsageRecord.t.updateTable),
      where: where(TestRunUsageRecord.t),
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(TestRunUsageRecord.t),
      orderByList: orderByList?.call(TestRunUsageRecord.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes all [TestRunUsageRecord]s in the list and returns the deleted rows.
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
  Future<List<TestRunUsageRecord>> delete(
    _is.DatabaseSession session,
    List<TestRunUsageRecord> rows, {
    _is.OrderByBuilder<TestRunUsageRecordTable>? orderBy,
    _is.OrderByListBuilder<TestRunUsageRecordTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.delete<TestRunUsageRecord>(
      rows,
      orderBy: orderBy?.call(TestRunUsageRecord.t),
      orderByList: orderByList?.call(TestRunUsageRecord.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes a single [TestRunUsageRecord].
  Future<TestRunUsageRecord> deleteRow(
    _is.DatabaseSession session,
    TestRunUsageRecord row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.deleteRow<TestRunUsageRecord>(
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
  Future<List<TestRunUsageRecord>> deleteWhere(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<TestRunUsageRecordTable> where,
    _is.OrderByBuilder<TestRunUsageRecordTable>? orderBy,
    _is.OrderByListBuilder<TestRunUsageRecordTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.deleteWhere<TestRunUsageRecord>(
      where: where(TestRunUsageRecord.t),
      orderBy: orderBy?.call(TestRunUsageRecord.t),
      orderByList: orderByList?.call(TestRunUsageRecord.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Counts the number of rows matching the [where] expression. If omitted,
  /// will return the count of all rows in the table.
  Future<int> count(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<TestRunUsageRecordTable>? where,
    int? limit,
    _is.Transaction? transaction,
  }) async {
    return session.db.count<TestRunUsageRecord>(
      where: where?.call(TestRunUsageRecord.t),
      limit: limit,
      transaction: transaction,
    );
  }

  /// Acquires row-level locks on [TestRunUsageRecord] rows matching the [where] expression.
  Future<void> lockRows(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<TestRunUsageRecordTable> where,
    required _is.LockMode lockMode,
    required _is.Transaction transaction,
    _is.LockBehavior lockBehavior = _is.LockBehavior.wait,
  }) async {
    return session.db.lockRows<TestRunUsageRecord>(
      where: where(TestRunUsageRecord.t),
      lockMode: lockMode,
      lockBehavior: lockBehavior,
      transaction: transaction,
    );
  }
}
