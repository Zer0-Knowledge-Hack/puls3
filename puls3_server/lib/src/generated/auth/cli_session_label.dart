/* AUTOMATICALLY GENERATED CODE DO NOT MODIFY */
/*   To generate run: "serverpod generate"    */

// ignore_for_file: implementation_imports
// ignore_for_file: library_private_types_in_public_api
// ignore_for_file: non_constant_identifier_names
// ignore_for_file: public_member_api_docs
// ignore_for_file: type_literal_in_constant_pattern
// ignore_for_file: use_super_parameters
// ignore_for_file: invalid_use_of_internal_member
// ignore_for_file: dead_code, unnecessary_null_comparison

// ignore_for_file: no_leading_underscores_for_library_prefixes
import 'dart:async' as _ida;
import 'package:puls3_server/src/generated/protocol.dart' as _i7k47pdw;
import 'package:serverpod/serverpod.dart' as _is;
import 'package:serverpod_auth_core_server/serverpod_auth_core_server.dart'
    as _iacs;

/// The name the wallet gave one CLI session (#469). Server-only.
abstract class CliSessionLabel
    implements _is.TableRow<int?>, _is.ProtocolSerialization {
  CliSessionLabel._({
    this.id,
    required this.refreshTokenId,
    this.refreshToken,
    required this.label,
  });

  factory CliSessionLabel({
    int? id,
    required _is.UuidValue refreshTokenId,
    _iacs.RefreshToken? refreshToken,
    required String label,
  }) = _CliSessionLabelImpl;

  factory CliSessionLabel.fromJson(Map<String, dynamic> jsonSerialization) {
    return CliSessionLabel(
      id: jsonSerialization['id'] as int?,
      refreshTokenId: _is.UuidValueJsonExtension.fromJson(
        jsonSerialization['refreshTokenId'],
      ),
      refreshToken: jsonSerialization['refreshToken'] == null
          ? null
          : _i7k47pdw.Protocol().deserialize<_iacs.RefreshToken>(
              jsonSerialization['refreshToken'],
            ),
      label: jsonSerialization['label'] as String,
    );
  }

  static final t = CliSessionLabelTable();

  static const db = CliSessionLabelRepository._();

  @override
  int? id;

  _is.UuidValue refreshTokenId;

  /// The CLI session's refresh token. Ending the session deletes the name.
  ///
  /// Serverpod requires a model relation to be nullable here.
  /// CliSessionEndpoint always sets it; the unique index keeps one name per
  /// session.
  _iacs.RefreshToken? refreshToken;

  /// At most `maxCliSessionLabelLength` characters, checked by
  /// `cliSessionLabelOf`.
  String label;

  @override
  _is.Table<int?> get table => t;

  /// Returns a shallow copy of this [CliSessionLabel]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  CliSessionLabel copyWith({
    int? id,
    _is.UuidValue? refreshTokenId,
    _iacs.RefreshToken? refreshToken =
        const _UndefinedCliSessionLabel$refreshToken(),
    String? label,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'CliSessionLabel',
      if (id != null) 'id': id,
      'refreshTokenId': refreshTokenId.toJson(),
      if (refreshToken != null) 'refreshToken': refreshToken?.toJson(),
      'label': label,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {};
  }

  static CliSessionLabelInclude include({
    _iacs.RefreshTokenInclude? refreshToken,
  }) {
    return CliSessionLabelInclude._(refreshToken: refreshToken);
  }

  static CliSessionLabelIncludeList includeList({
    _is.WhereExpressionBuilder<CliSessionLabelTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<CliSessionLabelTable>? orderBy,
    _is.OrderByListBuilder<CliSessionLabelTable>? orderByList,
    CliSessionLabelInclude? include,
  }) {
    return CliSessionLabelIncludeList._(
      where: where,
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(CliSessionLabel.t),
      orderByList: orderByList?.call(CliSessionLabel.t),
      include: include,
    );
  }

  @override
  String toString() {
    return _is.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _UndefinedCliSessionLabel$refreshToken extends _is.UndefinedSentinel
    implements _iacs.RefreshToken {
  const _UndefinedCliSessionLabel$refreshToken();
}

class _CliSessionLabelImpl extends CliSessionLabel {
  _CliSessionLabelImpl({
    int? id,
    required _is.UuidValue refreshTokenId,
    _iacs.RefreshToken? refreshToken,
    required String label,
  }) : super._(
         id: id,
         refreshTokenId: refreshTokenId,
         refreshToken: refreshToken,
         label: label,
       );

  /// Returns a shallow copy of this [CliSessionLabel]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  @override
  CliSessionLabel copyWith({
    Object? id = _Undefined,
    _is.UuidValue? refreshTokenId,
    _iacs.RefreshToken? refreshToken =
        const _UndefinedCliSessionLabel$refreshToken(),
    String? label,
  }) {
    return CliSessionLabel(
      id: id is int? ? id : this.id,
      refreshTokenId: refreshTokenId ?? this.refreshTokenId,
      refreshToken: refreshToken is _is.UndefinedSentinel
          ? this.refreshToken?.copyWith()
          : refreshToken,
      label: label ?? this.label,
    );
  }
}

class CliSessionLabelUpdateTable extends _is.UpdateTable<CliSessionLabelTable> {
  CliSessionLabelUpdateTable(super.table);

  _is.ColumnValue<_is.UuidValue, _is.UuidValue> refreshTokenId(
    _is.UuidValue value,
  ) => _is.ColumnValue(
    table.refreshTokenId,
    value,
  );

  _is.ColumnValue<String, String> label(String value) => _is.ColumnValue(
    table.label,
    value,
  );
}

class CliSessionLabelTable extends _is.Table<int?> {
  CliSessionLabelTable({super.tableRelation})
    : super(tableName: 'cli_session_label') {
    updateTable = CliSessionLabelUpdateTable(this);
    refreshTokenId = _is.ColumnUuid(
      'refreshTokenId',
      this,
    );
    label = _is.ColumnString(
      'label',
      this,
    );
  }

  late final CliSessionLabelUpdateTable updateTable;

  late final _is.ColumnUuid refreshTokenId;

  /// The CLI session's refresh token. Ending the session deletes the name.
  ///
  /// Serverpod requires a model relation to be nullable here.
  /// CliSessionEndpoint always sets it; the unique index keeps one name per
  /// session.
  _iacs.RefreshTokenTable? _refreshToken;

  /// At most `maxCliSessionLabelLength` characters, checked by
  /// `cliSessionLabelOf`.
  late final _is.ColumnString label;

  _iacs.RefreshTokenTable get refreshToken {
    if (_refreshToken != null) return _refreshToken!;
    _refreshToken = _is.createRelationTable(
      relationFieldName: 'refreshToken',
      field: CliSessionLabel.t.refreshTokenId,
      foreignField: _iacs.RefreshToken.t.id,
      tableRelation: tableRelation,
      createTable: (foreignTableRelation) =>
          _iacs.RefreshTokenTable(tableRelation: foreignTableRelation),
    );
    return _refreshToken!;
  }

  @override
  List<_is.Column> get columns => [
    id,
    refreshTokenId,
    label,
  ];

  @override
  _is.Table? getRelationTable(String relationField) {
    if (relationField == 'refreshToken') {
      return refreshToken;
    }
    return null;
  }
}

class CliSessionLabelInclude extends _is.IncludeObject {
  CliSessionLabelInclude._({_iacs.RefreshTokenInclude? refreshToken}) {
    _refreshToken = refreshToken;
  }

  _iacs.RefreshTokenInclude? _refreshToken;

  @override
  Map<String, _is.Include?> get includes => {'refreshToken': _refreshToken};

  @override
  _is.Table<int?> get table => CliSessionLabel.t;
}

class CliSessionLabelIncludeList extends _is.IncludeList {
  CliSessionLabelIncludeList._({
    _is.WhereExpressionBuilder<CliSessionLabelTable>? where,
    super.limit,
    super.offset,
    super.orderBy,
    super.orderByList,
    super.include,
  }) {
    super.where = where?.call(CliSessionLabel.t);
  }

  @override
  Map<String, _is.Include?> get includes => include?.includes ?? {};

  @override
  _is.Table<int?> get table => CliSessionLabel.t;
}

class CliSessionLabelRepository {
  const CliSessionLabelRepository._();

  final attachRow = const CliSessionLabelAttachRowRepository._();

  /// Returns a list of [CliSessionLabel]s matching the given query parameters.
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
  Future<List<CliSessionLabel>> find(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<CliSessionLabelTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<CliSessionLabelTable>? orderBy,
    _is.OrderByListBuilder<CliSessionLabelTable>? orderByList,
    _is.Transaction? transaction,
    CliSessionLabelInclude? include,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.find<CliSessionLabel>(
      where: where?.call(CliSessionLabel.t),
      orderBy: orderBy?.call(CliSessionLabel.t),
      orderByList: orderByList?.call(CliSessionLabel.t),
      limit: limit,
      offset: offset,
      transaction: transaction,
      include: include,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Emits [CliSessionLabel]s matching the given query parameters every time the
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
  /// to that set. Pass [Table] instances such as `CliSessionLabel.t`.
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
  _ida.Stream<List<CliSessionLabel>> watch(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<CliSessionLabelTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<CliSessionLabelTable>? orderBy,
    _is.OrderByListBuilder<CliSessionLabelTable>? orderByList,
    CliSessionLabelInclude? include,
    Duration? throttle = const Duration(milliseconds: 30),
    Iterable<_is.Table>? alsoTriggerOnTables,
  }) {
    return session.db.watch<CliSessionLabel>(
      where: where?.call(CliSessionLabel.t),
      orderBy: orderBy?.call(CliSessionLabel.t),
      orderByList: orderByList?.call(CliSessionLabel.t),
      limit: limit,
      offset: offset,
      include: include,
      throttle: throttle,
      alsoTriggerOnTables: alsoTriggerOnTables,
    );
  }

  /// Returns the first matching [CliSessionLabel] matching the given query parameters.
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
  Future<CliSessionLabel?> findFirstRow(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<CliSessionLabelTable>? where,
    int? offset,
    _is.OrderByBuilder<CliSessionLabelTable>? orderBy,
    _is.OrderByListBuilder<CliSessionLabelTable>? orderByList,
    _is.Transaction? transaction,
    CliSessionLabelInclude? include,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findFirstRow<CliSessionLabel>(
      where: where?.call(CliSessionLabel.t),
      orderBy: orderBy?.call(CliSessionLabel.t),
      orderByList: orderByList?.call(CliSessionLabel.t),
      offset: offset,
      transaction: transaction,
      include: include,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Finds a single [CliSessionLabel] by its [id] or null if no such row exists.
  Future<CliSessionLabel?> findById(
    _is.DatabaseSession session,
    int id, {
    _is.Transaction? transaction,
    CliSessionLabelInclude? include,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findById<CliSessionLabel>(
      id,
      transaction: transaction,
      include: include,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Inserts all [CliSessionLabel]s in the list and returns the inserted rows.
  ///
  /// The returned [CliSessionLabel]s will have their `id` fields set.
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
  Future<List<CliSessionLabel>> insert(
    _is.DatabaseSession session,
    List<CliSessionLabel> rows, {
    _is.Transaction? transaction,
    bool ignoreConflicts = false,
    bool noReturn = false,
  }) async {
    return session.db.insert<CliSessionLabel>(
      rows,
      transaction: transaction,
      ignoreConflicts: ignoreConflicts,
      noReturn: noReturn,
    );
  }

  /// Inserts a single [CliSessionLabel] and returns the inserted row.
  ///
  /// The returned [CliSessionLabel] will have its `id` field set.
  Future<CliSessionLabel> insertRow(
    _is.DatabaseSession session,
    CliSessionLabel row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.insertRow<CliSessionLabel>(
      row,
      transaction: transaction,
    );
  }

  /// Upserts all [CliSessionLabel]s in the list and returns the resulting rows.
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
  /// The returned [CliSessionLabel]s will have their `id` fields set.
  ///
  /// This is an atomic operation, meaning that if one of the rows fails,
  /// none of the rows will be affected.
  ///
  /// If [noReturn] is set to `true`, the resulting rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<CliSessionLabel>> upsert(
    _is.DatabaseSession session,
    List<CliSessionLabel> rows, {
    required _is.ColumnSelections<CliSessionLabelTable> conflictColumns,
    _is.ColumnSelections<CliSessionLabelTable>? updateColumns,
    _is.WhereExpressionBuilder<CliSessionLabelTable>? updateWhere,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.upsert<CliSessionLabel>(
      rows,
      conflictColumns: conflictColumns(CliSessionLabel.t),
      updateColumns: updateColumns?.call(CliSessionLabel.t),
      updateWhere: updateWhere?.call(CliSessionLabel.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Upserts a single [CliSessionLabel] and returns the resulting row.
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
  /// The returned [CliSessionLabel] will have its `id` field set.
  Future<CliSessionLabel?> upsertRow(
    _is.DatabaseSession session,
    CliSessionLabel row, {
    required _is.ColumnSelections<CliSessionLabelTable> conflictColumns,
    _is.ColumnSelections<CliSessionLabelTable>? updateColumns,
    _is.WhereExpressionBuilder<CliSessionLabelTable>? updateWhere,
    _is.Transaction? transaction,
  }) async {
    return session.db.upsertRow<CliSessionLabel>(
      row,
      conflictColumns: conflictColumns(CliSessionLabel.t),
      updateColumns: updateColumns?.call(CliSessionLabel.t),
      updateWhere: updateWhere?.call(CliSessionLabel.t),
      transaction: transaction,
    );
  }

  /// Updates all [CliSessionLabel]s in the list and returns the updated rows. If
  /// [columns] is provided, only those columns will be updated. Defaults to
  /// all columns.
  /// This is an atomic operation, meaning that if one of the rows fails to
  /// update, none of the rows will be updated.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<CliSessionLabel>> update(
    _is.DatabaseSession session,
    List<CliSessionLabel> rows, {
    _is.ColumnSelections<CliSessionLabelTable>? columns,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.update<CliSessionLabel>(
      rows,
      columns: columns?.call(CliSessionLabel.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Updates a single [CliSessionLabel]. The row needs to have its id set.
  /// Optionally, a list of [columns] can be provided to only update those
  /// columns. Defaults to all columns.
  Future<CliSessionLabel> updateRow(
    _is.DatabaseSession session,
    CliSessionLabel row, {
    _is.ColumnSelections<CliSessionLabelTable>? columns,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateRow<CliSessionLabel>(
      row,
      columns: columns?.call(CliSessionLabel.t),
      transaction: transaction,
    );
  }

  /// Updates a single [CliSessionLabel] by its [id] with the specified [columnValues].
  /// Returns the updated row or null if no row with the given id exists.
  Future<CliSessionLabel?> updateById(
    _is.DatabaseSession session,
    int id, {
    required _is.ColumnValueListBuilder<CliSessionLabelUpdateTable>
    columnValues,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateById<CliSessionLabel>(
      id,
      columnValues: columnValues(CliSessionLabel.t.updateTable),
      transaction: transaction,
    );
  }

  /// Updates all [CliSessionLabel]s matching the [where] expression with the specified [columnValues].
  /// Returns the list of updated rows.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<CliSessionLabel>> updateWhere(
    _is.DatabaseSession session, {
    required _is.ColumnValueListBuilder<CliSessionLabelUpdateTable>
    columnValues,
    required _is.WhereExpressionBuilder<CliSessionLabelTable> where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<CliSessionLabelTable>? orderBy,
    _is.OrderByListBuilder<CliSessionLabelTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.updateWhere<CliSessionLabel>(
      columnValues: columnValues(CliSessionLabel.t.updateTable),
      where: where(CliSessionLabel.t),
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(CliSessionLabel.t),
      orderByList: orderByList?.call(CliSessionLabel.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes all [CliSessionLabel]s in the list and returns the deleted rows.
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
  Future<List<CliSessionLabel>> delete(
    _is.DatabaseSession session,
    List<CliSessionLabel> rows, {
    _is.OrderByBuilder<CliSessionLabelTable>? orderBy,
    _is.OrderByListBuilder<CliSessionLabelTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.delete<CliSessionLabel>(
      rows,
      orderBy: orderBy?.call(CliSessionLabel.t),
      orderByList: orderByList?.call(CliSessionLabel.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes a single [CliSessionLabel].
  Future<CliSessionLabel> deleteRow(
    _is.DatabaseSession session,
    CliSessionLabel row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.deleteRow<CliSessionLabel>(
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
  Future<List<CliSessionLabel>> deleteWhere(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<CliSessionLabelTable> where,
    _is.OrderByBuilder<CliSessionLabelTable>? orderBy,
    _is.OrderByListBuilder<CliSessionLabelTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.deleteWhere<CliSessionLabel>(
      where: where(CliSessionLabel.t),
      orderBy: orderBy?.call(CliSessionLabel.t),
      orderByList: orderByList?.call(CliSessionLabel.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Counts the number of rows matching the [where] expression. If omitted,
  /// will return the count of all rows in the table.
  Future<int> count(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<CliSessionLabelTable>? where,
    int? limit,
    _is.Transaction? transaction,
  }) async {
    return session.db.count<CliSessionLabel>(
      where: where?.call(CliSessionLabel.t),
      limit: limit,
      transaction: transaction,
    );
  }

  /// Acquires row-level locks on [CliSessionLabel] rows matching the [where] expression.
  Future<void> lockRows(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<CliSessionLabelTable> where,
    required _is.LockMode lockMode,
    required _is.Transaction transaction,
    _is.LockBehavior lockBehavior = _is.LockBehavior.wait,
  }) async {
    return session.db.lockRows<CliSessionLabel>(
      where: where(CliSessionLabel.t),
      lockMode: lockMode,
      lockBehavior: lockBehavior,
      transaction: transaction,
    );
  }
}

class CliSessionLabelAttachRowRepository {
  const CliSessionLabelAttachRowRepository._();

  /// Creates a relation between the given [CliSessionLabel] and [RefreshToken]
  /// by setting the [CliSessionLabel]'s foreign key `refreshTokenId` to refer to the [RefreshToken].
  Future<void> refreshToken(
    _is.DatabaseSession session,
    CliSessionLabel cliSessionLabel,
    _iacs.RefreshToken refreshToken, {
    _is.Transaction? transaction,
  }) async {
    if (cliSessionLabel.id == null) {
      throw ArgumentError.notNull('cliSessionLabel.id');
    }
    if (refreshToken.id == null) {
      throw ArgumentError.notNull('refreshToken.id');
    }

    var $cliSessionLabel = cliSessionLabel.copyWith(
      refreshTokenId: refreshToken.id,
    );
    await session.db.updateRow<CliSessionLabel>(
      $cliSessionLabel,
      columns: [CliSessionLabel.t.refreshTokenId],
      transaction: transaction,
    );
  }
}
