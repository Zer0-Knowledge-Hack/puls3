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

/// One change of an agent's marketplace page (ADR-0022): text its builder
/// wrote. A row is never edited, so a review decides about an exact text.
abstract class AgentPageRevisionRecord
    implements _is.TableRow<int?>, _is.ProtocolSerialization {
  AgentPageRevisionRecord._({
    this.id,
    required this.registryAgentId,
    required this.revision,
    required this.owner,
    this.longDescription,
    this.exampleInput,
    this.exampleOutput,
    this.authorName,
    required this.createdAt,
  });

  factory AgentPageRevisionRecord({
    int? id,
    required int registryAgentId,
    required int revision,
    required String owner,
    String? longDescription,
    String? exampleInput,
    String? exampleOutput,
    String? authorName,
    required DateTime createdAt,
  }) = _AgentPageRevisionRecordImpl;

  factory AgentPageRevisionRecord.fromJson(
    Map<String, dynamic> jsonSerialization,
  ) {
    return AgentPageRevisionRecord(
      id: jsonSerialization['id'] as int?,
      registryAgentId: jsonSerialization['registryAgentId'] as int,
      revision: jsonSerialization['revision'] as int,
      owner: jsonSerialization['owner'] as String,
      longDescription: jsonSerialization['longDescription'] as String?,
      exampleInput: jsonSerialization['exampleInput'] as String?,
      exampleOutput: jsonSerialization['exampleOutput'] as String?,
      authorName: jsonSerialization['authorName'] as String?,
      createdAt: _is.DateTimeJsonExtension.fromJson(
        jsonSerialization['createdAt'],
      ),
    );
  }

  static final t = AgentPageRevisionRecordTable();

  static const db = AgentPageRevisionRecordRepository._();

  @override
  int? id;

  int registryAgentId;

  /// From 1, one more for each change.
  int revision;

  /// The wallet that owned the agent on chain when it saved the change.
  String owner;

  String? longDescription;

  String? exampleInput;

  String? exampleOutput;

  /// A label the builder chose, not an identity.
  String? authorName;

  DateTime createdAt;

  @override
  _is.Table<int?> get table => t;

  /// Returns a shallow copy of this [AgentPageRevisionRecord]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  AgentPageRevisionRecord copyWith({
    int? id,
    int? registryAgentId,
    int? revision,
    String? owner,
    String? longDescription,
    String? exampleInput,
    String? exampleOutput,
    String? authorName,
    DateTime? createdAt,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'AgentPageRevisionRecord',
      if (id != null) 'id': id,
      'registryAgentId': registryAgentId,
      'revision': revision,
      'owner': owner,
      if (longDescription != null) 'longDescription': longDescription,
      if (exampleInput != null) 'exampleInput': exampleInput,
      if (exampleOutput != null) 'exampleOutput': exampleOutput,
      if (authorName != null) 'authorName': authorName,
      'createdAt': createdAt.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {};
  }

  static AgentPageRevisionRecordInclude include() {
    return AgentPageRevisionRecordInclude._();
  }

  static AgentPageRevisionRecordIncludeList includeList({
    _is.WhereExpressionBuilder<AgentPageRevisionRecordTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<AgentPageRevisionRecordTable>? orderBy,
    _is.OrderByListBuilder<AgentPageRevisionRecordTable>? orderByList,
    AgentPageRevisionRecordInclude? include,
  }) {
    return AgentPageRevisionRecordIncludeList._(
      where: where,
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(AgentPageRevisionRecord.t),
      orderByList: orderByList?.call(AgentPageRevisionRecord.t),
      include: include,
    );
  }

  @override
  String toString() {
    return _is.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _AgentPageRevisionRecordImpl extends AgentPageRevisionRecord {
  _AgentPageRevisionRecordImpl({
    int? id,
    required int registryAgentId,
    required int revision,
    required String owner,
    String? longDescription,
    String? exampleInput,
    String? exampleOutput,
    String? authorName,
    required DateTime createdAt,
  }) : super._(
         id: id,
         registryAgentId: registryAgentId,
         revision: revision,
         owner: owner,
         longDescription: longDescription,
         exampleInput: exampleInput,
         exampleOutput: exampleOutput,
         authorName: authorName,
         createdAt: createdAt,
       );

  /// Returns a shallow copy of this [AgentPageRevisionRecord]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  @override
  AgentPageRevisionRecord copyWith({
    Object? id = _Undefined,
    int? registryAgentId,
    int? revision,
    String? owner,
    Object? longDescription = _Undefined,
    Object? exampleInput = _Undefined,
    Object? exampleOutput = _Undefined,
    Object? authorName = _Undefined,
    DateTime? createdAt,
  }) {
    return AgentPageRevisionRecord(
      id: id is int? ? id : this.id,
      registryAgentId: registryAgentId ?? this.registryAgentId,
      revision: revision ?? this.revision,
      owner: owner ?? this.owner,
      longDescription: longDescription is String?
          ? longDescription
          : this.longDescription,
      exampleInput: exampleInput is String? ? exampleInput : this.exampleInput,
      exampleOutput: exampleOutput is String?
          ? exampleOutput
          : this.exampleOutput,
      authorName: authorName is String? ? authorName : this.authorName,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}

class AgentPageRevisionRecordUpdateTable
    extends _is.UpdateTable<AgentPageRevisionRecordTable> {
  AgentPageRevisionRecordUpdateTable(super.table);

  _is.ColumnValue<int, int> registryAgentId(int value) => _is.ColumnValue(
    table.registryAgentId,
    value,
  );

  _is.ColumnValue<int, int> revision(int value) => _is.ColumnValue(
    table.revision,
    value,
  );

  _is.ColumnValue<String, String> owner(String value) => _is.ColumnValue(
    table.owner,
    value,
  );

  _is.ColumnValue<String, String> longDescription(String? value) =>
      _is.ColumnValue(
        table.longDescription,
        value,
      );

  _is.ColumnValue<String, String> exampleInput(String? value) =>
      _is.ColumnValue(
        table.exampleInput,
        value,
      );

  _is.ColumnValue<String, String> exampleOutput(String? value) =>
      _is.ColumnValue(
        table.exampleOutput,
        value,
      );

  _is.ColumnValue<String, String> authorName(String? value) => _is.ColumnValue(
    table.authorName,
    value,
  );

  _is.ColumnValue<DateTime, DateTime> createdAt(DateTime value) =>
      _is.ColumnValue(
        table.createdAt,
        value,
      );
}

class AgentPageRevisionRecordTable extends _is.Table<int?> {
  AgentPageRevisionRecordTable({super.tableRelation})
    : super(tableName: 'agent_page_revision') {
    updateTable = AgentPageRevisionRecordUpdateTable(this);
    registryAgentId = _is.ColumnInt(
      'registryAgentId',
      this,
    );
    revision = _is.ColumnInt(
      'revision',
      this,
    );
    owner = _is.ColumnString(
      'owner',
      this,
    );
    longDescription = _is.ColumnString(
      'longDescription',
      this,
    );
    exampleInput = _is.ColumnString(
      'exampleInput',
      this,
    );
    exampleOutput = _is.ColumnString(
      'exampleOutput',
      this,
    );
    authorName = _is.ColumnString(
      'authorName',
      this,
    );
    createdAt = _is.ColumnDateTime(
      'createdAt',
      this,
    );
  }

  late final AgentPageRevisionRecordUpdateTable updateTable;

  late final _is.ColumnInt registryAgentId;

  /// From 1, one more for each change.
  late final _is.ColumnInt revision;

  /// The wallet that owned the agent on chain when it saved the change.
  late final _is.ColumnString owner;

  late final _is.ColumnString longDescription;

  late final _is.ColumnString exampleInput;

  late final _is.ColumnString exampleOutput;

  /// A label the builder chose, not an identity.
  late final _is.ColumnString authorName;

  late final _is.ColumnDateTime createdAt;

  @override
  List<_is.Column> get columns => [
    id,
    registryAgentId,
    revision,
    owner,
    longDescription,
    exampleInput,
    exampleOutput,
    authorName,
    createdAt,
  ];
}

class AgentPageRevisionRecordInclude extends _is.IncludeObject {
  AgentPageRevisionRecordInclude._();

  @override
  Map<String, _is.Include?> get includes => {};

  @override
  _is.Table<int?> get table => AgentPageRevisionRecord.t;
}

class AgentPageRevisionRecordIncludeList extends _is.IncludeList {
  AgentPageRevisionRecordIncludeList._({
    _is.WhereExpressionBuilder<AgentPageRevisionRecordTable>? where,
    super.limit,
    super.offset,
    super.orderBy,
    super.orderByList,
    super.include,
  }) {
    super.where = where?.call(AgentPageRevisionRecord.t);
  }

  @override
  Map<String, _is.Include?> get includes => include?.includes ?? {};

  @override
  _is.Table<int?> get table => AgentPageRevisionRecord.t;
}

class AgentPageRevisionRecordRepository {
  const AgentPageRevisionRecordRepository._();

  /// Returns a list of [AgentPageRevisionRecord]s matching the given query parameters.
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
  Future<List<AgentPageRevisionRecord>> find(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<AgentPageRevisionRecordTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<AgentPageRevisionRecordTable>? orderBy,
    _is.OrderByListBuilder<AgentPageRevisionRecordTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.find<AgentPageRevisionRecord>(
      where: where?.call(AgentPageRevisionRecord.t),
      orderBy: orderBy?.call(AgentPageRevisionRecord.t),
      orderByList: orderByList?.call(AgentPageRevisionRecord.t),
      limit: limit,
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Emits [AgentPageRevisionRecord]s matching the given query parameters every time the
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
  /// to that set. Pass [Table] instances such as `AgentPageRevisionRecord.t`.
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
  _ida.Stream<List<AgentPageRevisionRecord>> watch(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<AgentPageRevisionRecordTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<AgentPageRevisionRecordTable>? orderBy,
    _is.OrderByListBuilder<AgentPageRevisionRecordTable>? orderByList,
    Duration? throttle = const Duration(milliseconds: 30),
    Iterable<_is.Table>? alsoTriggerOnTables,
  }) {
    return session.db.watch<AgentPageRevisionRecord>(
      where: where?.call(AgentPageRevisionRecord.t),
      orderBy: orderBy?.call(AgentPageRevisionRecord.t),
      orderByList: orderByList?.call(AgentPageRevisionRecord.t),
      limit: limit,
      offset: offset,
      throttle: throttle,
      alsoTriggerOnTables: alsoTriggerOnTables,
    );
  }

  /// Returns the first matching [AgentPageRevisionRecord] matching the given query parameters.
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
  Future<AgentPageRevisionRecord?> findFirstRow(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<AgentPageRevisionRecordTable>? where,
    int? offset,
    _is.OrderByBuilder<AgentPageRevisionRecordTable>? orderBy,
    _is.OrderByListBuilder<AgentPageRevisionRecordTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findFirstRow<AgentPageRevisionRecord>(
      where: where?.call(AgentPageRevisionRecord.t),
      orderBy: orderBy?.call(AgentPageRevisionRecord.t),
      orderByList: orderByList?.call(AgentPageRevisionRecord.t),
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Finds a single [AgentPageRevisionRecord] by its [id] or null if no such row exists.
  Future<AgentPageRevisionRecord?> findById(
    _is.DatabaseSession session,
    int id, {
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findById<AgentPageRevisionRecord>(
      id,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Inserts all [AgentPageRevisionRecord]s in the list and returns the inserted rows.
  ///
  /// The returned [AgentPageRevisionRecord]s will have their `id` fields set.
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
  Future<List<AgentPageRevisionRecord>> insert(
    _is.DatabaseSession session,
    List<AgentPageRevisionRecord> rows, {
    _is.Transaction? transaction,
    bool ignoreConflicts = false,
    bool noReturn = false,
  }) async {
    return session.db.insert<AgentPageRevisionRecord>(
      rows,
      transaction: transaction,
      ignoreConflicts: ignoreConflicts,
      noReturn: noReturn,
    );
  }

  /// Inserts a single [AgentPageRevisionRecord] and returns the inserted row.
  ///
  /// The returned [AgentPageRevisionRecord] will have its `id` field set.
  Future<AgentPageRevisionRecord> insertRow(
    _is.DatabaseSession session,
    AgentPageRevisionRecord row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.insertRow<AgentPageRevisionRecord>(
      row,
      transaction: transaction,
    );
  }

  /// Upserts all [AgentPageRevisionRecord]s in the list and returns the resulting rows.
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
  /// The returned [AgentPageRevisionRecord]s will have their `id` fields set.
  ///
  /// This is an atomic operation, meaning that if one of the rows fails,
  /// none of the rows will be affected.
  ///
  /// If [noReturn] is set to `true`, the resulting rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<AgentPageRevisionRecord>> upsert(
    _is.DatabaseSession session,
    List<AgentPageRevisionRecord> rows, {
    required _is.ColumnSelections<AgentPageRevisionRecordTable> conflictColumns,
    _is.ColumnSelections<AgentPageRevisionRecordTable>? updateColumns,
    _is.WhereExpressionBuilder<AgentPageRevisionRecordTable>? updateWhere,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.upsert<AgentPageRevisionRecord>(
      rows,
      conflictColumns: conflictColumns(AgentPageRevisionRecord.t),
      updateColumns: updateColumns?.call(AgentPageRevisionRecord.t),
      updateWhere: updateWhere?.call(AgentPageRevisionRecord.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Upserts a single [AgentPageRevisionRecord] and returns the resulting row.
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
  /// The returned [AgentPageRevisionRecord] will have its `id` field set.
  Future<AgentPageRevisionRecord?> upsertRow(
    _is.DatabaseSession session,
    AgentPageRevisionRecord row, {
    required _is.ColumnSelections<AgentPageRevisionRecordTable> conflictColumns,
    _is.ColumnSelections<AgentPageRevisionRecordTable>? updateColumns,
    _is.WhereExpressionBuilder<AgentPageRevisionRecordTable>? updateWhere,
    _is.Transaction? transaction,
  }) async {
    return session.db.upsertRow<AgentPageRevisionRecord>(
      row,
      conflictColumns: conflictColumns(AgentPageRevisionRecord.t),
      updateColumns: updateColumns?.call(AgentPageRevisionRecord.t),
      updateWhere: updateWhere?.call(AgentPageRevisionRecord.t),
      transaction: transaction,
    );
  }

  /// Updates all [AgentPageRevisionRecord]s in the list and returns the updated rows. If
  /// [columns] is provided, only those columns will be updated. Defaults to
  /// all columns.
  /// This is an atomic operation, meaning that if one of the rows fails to
  /// update, none of the rows will be updated.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<AgentPageRevisionRecord>> update(
    _is.DatabaseSession session,
    List<AgentPageRevisionRecord> rows, {
    _is.ColumnSelections<AgentPageRevisionRecordTable>? columns,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.update<AgentPageRevisionRecord>(
      rows,
      columns: columns?.call(AgentPageRevisionRecord.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Updates a single [AgentPageRevisionRecord]. The row needs to have its id set.
  /// Optionally, a list of [columns] can be provided to only update those
  /// columns. Defaults to all columns.
  Future<AgentPageRevisionRecord> updateRow(
    _is.DatabaseSession session,
    AgentPageRevisionRecord row, {
    _is.ColumnSelections<AgentPageRevisionRecordTable>? columns,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateRow<AgentPageRevisionRecord>(
      row,
      columns: columns?.call(AgentPageRevisionRecord.t),
      transaction: transaction,
    );
  }

  /// Updates a single [AgentPageRevisionRecord] by its [id] with the specified [columnValues].
  /// Returns the updated row or null if no row with the given id exists.
  Future<AgentPageRevisionRecord?> updateById(
    _is.DatabaseSession session,
    int id, {
    required _is.ColumnValueListBuilder<AgentPageRevisionRecordUpdateTable>
    columnValues,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateById<AgentPageRevisionRecord>(
      id,
      columnValues: columnValues(AgentPageRevisionRecord.t.updateTable),
      transaction: transaction,
    );
  }

  /// Updates all [AgentPageRevisionRecord]s matching the [where] expression with the specified [columnValues].
  /// Returns the list of updated rows.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<AgentPageRevisionRecord>> updateWhere(
    _is.DatabaseSession session, {
    required _is.ColumnValueListBuilder<AgentPageRevisionRecordUpdateTable>
    columnValues,
    required _is.WhereExpressionBuilder<AgentPageRevisionRecordTable> where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<AgentPageRevisionRecordTable>? orderBy,
    _is.OrderByListBuilder<AgentPageRevisionRecordTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.updateWhere<AgentPageRevisionRecord>(
      columnValues: columnValues(AgentPageRevisionRecord.t.updateTable),
      where: where(AgentPageRevisionRecord.t),
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(AgentPageRevisionRecord.t),
      orderByList: orderByList?.call(AgentPageRevisionRecord.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes all [AgentPageRevisionRecord]s in the list and returns the deleted rows.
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
  Future<List<AgentPageRevisionRecord>> delete(
    _is.DatabaseSession session,
    List<AgentPageRevisionRecord> rows, {
    _is.OrderByBuilder<AgentPageRevisionRecordTable>? orderBy,
    _is.OrderByListBuilder<AgentPageRevisionRecordTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.delete<AgentPageRevisionRecord>(
      rows,
      orderBy: orderBy?.call(AgentPageRevisionRecord.t),
      orderByList: orderByList?.call(AgentPageRevisionRecord.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes a single [AgentPageRevisionRecord].
  Future<AgentPageRevisionRecord> deleteRow(
    _is.DatabaseSession session,
    AgentPageRevisionRecord row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.deleteRow<AgentPageRevisionRecord>(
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
  Future<List<AgentPageRevisionRecord>> deleteWhere(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<AgentPageRevisionRecordTable> where,
    _is.OrderByBuilder<AgentPageRevisionRecordTable>? orderBy,
    _is.OrderByListBuilder<AgentPageRevisionRecordTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.deleteWhere<AgentPageRevisionRecord>(
      where: where(AgentPageRevisionRecord.t),
      orderBy: orderBy?.call(AgentPageRevisionRecord.t),
      orderByList: orderByList?.call(AgentPageRevisionRecord.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Counts the number of rows matching the [where] expression. If omitted,
  /// will return the count of all rows in the table.
  Future<int> count(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<AgentPageRevisionRecordTable>? where,
    int? limit,
    _is.Transaction? transaction,
  }) async {
    return session.db.count<AgentPageRevisionRecord>(
      where: where?.call(AgentPageRevisionRecord.t),
      limit: limit,
      transaction: transaction,
    );
  }

  /// Acquires row-level locks on [AgentPageRevisionRecord] rows matching the [where] expression.
  Future<void> lockRows(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<AgentPageRevisionRecordTable> where,
    required _is.LockMode lockMode,
    required _is.Transaction transaction,
    _is.LockBehavior lockBehavior = _is.LockBehavior.wait,
  }) async {
    return session.db.lockRows<AgentPageRevisionRecord>(
      where: where(AgentPageRevisionRecord.t),
      lockMode: lockMode,
      lockBehavior: lockBehavior,
      transaction: transaction,
    );
  }
}
