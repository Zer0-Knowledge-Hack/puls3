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

/// One provider payment of an agent's tools, or its reservation (ADR-0006
/// D7, #275). Reserved before the payment is signed, for the most the call
/// may pay; deleted when nothing was signed, or settled to what was paid.
/// The per-hire and per-day caps sum these rows, so a restart does not reset
/// them.
abstract class ToolSpendRecord
    implements _is.TableRow<int?>, _is.ProtocolSerialization {
  ToolSpendRecord._({
    this.id,
    required this.agentWallet,
    required this.hireId,
    required this.integrationId,
    required this.operationId,
    required this.amount,
    required this.status,
    required this.createdAt,
    this.payTo,
    this.transaction,
    this.ledgerAtSigning,
    this.expirationLedger,
    this.requestHash,
    required this.answered,
    this.authNonce,
    required this.checkedAt,
  });

  factory ToolSpendRecord({
    int? id,
    required String agentWallet,
    required int hireId,
    required String integrationId,
    required String operationId,
    required int amount,
    required String status,
    required DateTime createdAt,
    String? payTo,
    String? transaction,
    int? ledgerAtSigning,
    int? expirationLedger,
    String? requestHash,
    required bool answered,
    String? authNonce,
    required DateTime checkedAt,
  }) = _ToolSpendRecordImpl;

  factory ToolSpendRecord.fromJson(Map<String, dynamic> jsonSerialization) {
    return ToolSpendRecord(
      id: jsonSerialization['id'] as int?,
      agentWallet: jsonSerialization['agentWallet'] as String,
      hireId: jsonSerialization['hireId'] as int,
      integrationId: jsonSerialization['integrationId'] as String,
      operationId: jsonSerialization['operationId'] as String,
      amount: jsonSerialization['amount'] as int,
      status: jsonSerialization['status'] as String,
      createdAt: _is.DateTimeJsonExtension.fromJson(
        jsonSerialization['createdAt'],
      ),
      payTo: jsonSerialization['payTo'] as String?,
      transaction: jsonSerialization['transaction'] as String?,
      ledgerAtSigning: jsonSerialization['ledgerAtSigning'] as int?,
      expirationLedger: jsonSerialization['expirationLedger'] as int?,
      requestHash: jsonSerialization['requestHash'] as String?,
      answered: _is.BoolJsonExtension.fromJson(jsonSerialization['answered']),
      authNonce: jsonSerialization['authNonce'] as String?,
      checkedAt: _is.DateTimeJsonExtension.fromJson(
        jsonSerialization['checkedAt'],
      ),
    );
  }

  static final t = ToolSpendRecordTable();

  static const db = ToolSpendRecordRepository._();

  @override
  int? id;

  /// The paying agent wallet (G…).
  String agentWallet;

  int hireId;

  String integrationId;

  String operationId;

  /// Stroops: the reserved maximum, then what was paid.
  int amount;

  /// reserved, settled, unconfirmed or lapsed. Every status but reserved is a
  /// signed payment, and every row counts toward the caps.
  String status;

  DateTime createdAt;

  String? payTo;

  /// The settlement transaction hash, when known.
  String? transaction;

  /// The latest ledger when the payment was signed, where reconciliation
  /// starts looking for the transfer.
  int? ledgerAtSigning;

  /// The last ledger the signed payment can settle in.
  int? expirationLedger;

  /// A digest of the request paid for, to recover the same answer.
  String? requestHash;

  /// Whether the answer paid for reached the runtime.
  bool answered;

  /// The nonce of the signed authorization entry, which ties an on-chain
  /// transfer to this payment.
  String? authNonce;

  /// When the reconciler last looked at it; createdAt before the first time.
  DateTime checkedAt;

  @override
  _is.Table<int?> get table => t;

  /// Returns a shallow copy of this [ToolSpendRecord]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  ToolSpendRecord copyWith({
    int? id,
    String? agentWallet,
    int? hireId,
    String? integrationId,
    String? operationId,
    int? amount,
    String? status,
    DateTime? createdAt,
    String? payTo,
    String? transaction,
    int? ledgerAtSigning,
    int? expirationLedger,
    String? requestHash,
    bool? answered,
    String? authNonce,
    DateTime? checkedAt,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'ToolSpendRecord',
      if (id != null) 'id': id,
      'agentWallet': agentWallet,
      'hireId': hireId,
      'integrationId': integrationId,
      'operationId': operationId,
      'amount': amount,
      'status': status,
      'createdAt': createdAt.toJson(),
      if (payTo != null) 'payTo': payTo,
      if (transaction != null) 'transaction': transaction,
      if (ledgerAtSigning != null) 'ledgerAtSigning': ledgerAtSigning,
      if (expirationLedger != null) 'expirationLedger': expirationLedger,
      if (requestHash != null) 'requestHash': requestHash,
      'answered': answered,
      if (authNonce != null) 'authNonce': authNonce,
      'checkedAt': checkedAt.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {};
  }

  static ToolSpendRecordInclude include() {
    return ToolSpendRecordInclude._();
  }

  static ToolSpendRecordIncludeList includeList({
    _is.WhereExpressionBuilder<ToolSpendRecordTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<ToolSpendRecordTable>? orderBy,
    _is.OrderByListBuilder<ToolSpendRecordTable>? orderByList,
    ToolSpendRecordInclude? include,
  }) {
    return ToolSpendRecordIncludeList._(
      where: where,
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(ToolSpendRecord.t),
      orderByList: orderByList?.call(ToolSpendRecord.t),
      include: include,
    );
  }

  @override
  String toString() {
    return _is.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _ToolSpendRecordImpl extends ToolSpendRecord {
  _ToolSpendRecordImpl({
    int? id,
    required String agentWallet,
    required int hireId,
    required String integrationId,
    required String operationId,
    required int amount,
    required String status,
    required DateTime createdAt,
    String? payTo,
    String? transaction,
    int? ledgerAtSigning,
    int? expirationLedger,
    String? requestHash,
    required bool answered,
    String? authNonce,
    required DateTime checkedAt,
  }) : super._(
         id: id,
         agentWallet: agentWallet,
         hireId: hireId,
         integrationId: integrationId,
         operationId: operationId,
         amount: amount,
         status: status,
         createdAt: createdAt,
         payTo: payTo,
         transaction: transaction,
         ledgerAtSigning: ledgerAtSigning,
         expirationLedger: expirationLedger,
         requestHash: requestHash,
         answered: answered,
         authNonce: authNonce,
         checkedAt: checkedAt,
       );

  /// Returns a shallow copy of this [ToolSpendRecord]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  @override
  ToolSpendRecord copyWith({
    Object? id = _Undefined,
    String? agentWallet,
    int? hireId,
    String? integrationId,
    String? operationId,
    int? amount,
    String? status,
    DateTime? createdAt,
    Object? payTo = _Undefined,
    Object? transaction = _Undefined,
    Object? ledgerAtSigning = _Undefined,
    Object? expirationLedger = _Undefined,
    Object? requestHash = _Undefined,
    bool? answered,
    Object? authNonce = _Undefined,
    DateTime? checkedAt,
  }) {
    return ToolSpendRecord(
      id: id is int? ? id : this.id,
      agentWallet: agentWallet ?? this.agentWallet,
      hireId: hireId ?? this.hireId,
      integrationId: integrationId ?? this.integrationId,
      operationId: operationId ?? this.operationId,
      amount: amount ?? this.amount,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
      payTo: payTo is String? ? payTo : this.payTo,
      transaction: transaction is String? ? transaction : this.transaction,
      ledgerAtSigning: ledgerAtSigning is int?
          ? ledgerAtSigning
          : this.ledgerAtSigning,
      expirationLedger: expirationLedger is int?
          ? expirationLedger
          : this.expirationLedger,
      requestHash: requestHash is String? ? requestHash : this.requestHash,
      answered: answered ?? this.answered,
      authNonce: authNonce is String? ? authNonce : this.authNonce,
      checkedAt: checkedAt ?? this.checkedAt,
    );
  }
}

class ToolSpendRecordUpdateTable extends _is.UpdateTable<ToolSpendRecordTable> {
  ToolSpendRecordUpdateTable(super.table);

  _is.ColumnValue<String, String> agentWallet(String value) => _is.ColumnValue(
    table.agentWallet,
    value,
  );

  _is.ColumnValue<int, int> hireId(int value) => _is.ColumnValue(
    table.hireId,
    value,
  );

  _is.ColumnValue<String, String> integrationId(String value) =>
      _is.ColumnValue(
        table.integrationId,
        value,
      );

  _is.ColumnValue<String, String> operationId(String value) => _is.ColumnValue(
    table.operationId,
    value,
  );

  _is.ColumnValue<int, int> amount(int value) => _is.ColumnValue(
    table.amount,
    value,
  );

  _is.ColumnValue<String, String> status(String value) => _is.ColumnValue(
    table.status,
    value,
  );

  _is.ColumnValue<DateTime, DateTime> createdAt(DateTime value) =>
      _is.ColumnValue(
        table.createdAt,
        value,
      );

  _is.ColumnValue<String, String> payTo(String? value) => _is.ColumnValue(
    table.payTo,
    value,
  );

  _is.ColumnValue<String, String> transaction(String? value) => _is.ColumnValue(
    table.transaction,
    value,
  );

  _is.ColumnValue<int, int> ledgerAtSigning(int? value) => _is.ColumnValue(
    table.ledgerAtSigning,
    value,
  );

  _is.ColumnValue<int, int> expirationLedger(int? value) => _is.ColumnValue(
    table.expirationLedger,
    value,
  );

  _is.ColumnValue<String, String> requestHash(String? value) => _is.ColumnValue(
    table.requestHash,
    value,
  );

  _is.ColumnValue<bool, bool> answered(bool value) => _is.ColumnValue(
    table.answered,
    value,
  );

  _is.ColumnValue<String, String> authNonce(String? value) => _is.ColumnValue(
    table.authNonce,
    value,
  );

  _is.ColumnValue<DateTime, DateTime> checkedAt(DateTime value) =>
      _is.ColumnValue(
        table.checkedAt,
        value,
      );
}

class ToolSpendRecordTable extends _is.Table<int?> {
  ToolSpendRecordTable({super.tableRelation}) : super(tableName: 'tool_spend') {
    updateTable = ToolSpendRecordUpdateTable(this);
    agentWallet = _is.ColumnString(
      'agentWallet',
      this,
    );
    hireId = _is.ColumnInt(
      'hireId',
      this,
    );
    integrationId = _is.ColumnString(
      'integrationId',
      this,
    );
    operationId = _is.ColumnString(
      'operationId',
      this,
    );
    amount = _is.ColumnInt(
      'amount',
      this,
    );
    status = _is.ColumnString(
      'status',
      this,
    );
    createdAt = _is.ColumnDateTime(
      'createdAt',
      this,
    );
    payTo = _is.ColumnString(
      'payTo',
      this,
    );
    transaction = _is.ColumnString(
      'transaction',
      this,
    );
    ledgerAtSigning = _is.ColumnInt(
      'ledgerAtSigning',
      this,
    );
    expirationLedger = _is.ColumnInt(
      'expirationLedger',
      this,
    );
    requestHash = _is.ColumnString(
      'requestHash',
      this,
    );
    answered = _is.ColumnBool(
      'answered',
      this,
    );
    authNonce = _is.ColumnString(
      'authNonce',
      this,
    );
    checkedAt = _is.ColumnDateTime(
      'checkedAt',
      this,
    );
  }

  late final ToolSpendRecordUpdateTable updateTable;

  /// The paying agent wallet (G…).
  late final _is.ColumnString agentWallet;

  late final _is.ColumnInt hireId;

  late final _is.ColumnString integrationId;

  late final _is.ColumnString operationId;

  /// Stroops: the reserved maximum, then what was paid.
  late final _is.ColumnInt amount;

  /// reserved, settled, unconfirmed or lapsed. Every status but reserved is a
  /// signed payment, and every row counts toward the caps.
  late final _is.ColumnString status;

  late final _is.ColumnDateTime createdAt;

  late final _is.ColumnString payTo;

  /// The settlement transaction hash, when known.
  late final _is.ColumnString transaction;

  /// The latest ledger when the payment was signed, where reconciliation
  /// starts looking for the transfer.
  late final _is.ColumnInt ledgerAtSigning;

  /// The last ledger the signed payment can settle in.
  late final _is.ColumnInt expirationLedger;

  /// A digest of the request paid for, to recover the same answer.
  late final _is.ColumnString requestHash;

  /// Whether the answer paid for reached the runtime.
  late final _is.ColumnBool answered;

  /// The nonce of the signed authorization entry, which ties an on-chain
  /// transfer to this payment.
  late final _is.ColumnString authNonce;

  /// When the reconciler last looked at it; createdAt before the first time.
  late final _is.ColumnDateTime checkedAt;

  @override
  List<_is.Column> get columns => [
    id,
    agentWallet,
    hireId,
    integrationId,
    operationId,
    amount,
    status,
    createdAt,
    payTo,
    transaction,
    ledgerAtSigning,
    expirationLedger,
    requestHash,
    answered,
    authNonce,
    checkedAt,
  ];
}

class ToolSpendRecordInclude extends _is.IncludeObject {
  ToolSpendRecordInclude._();

  @override
  Map<String, _is.Include?> get includes => {};

  @override
  _is.Table<int?> get table => ToolSpendRecord.t;
}

class ToolSpendRecordIncludeList extends _is.IncludeList {
  ToolSpendRecordIncludeList._({
    _is.WhereExpressionBuilder<ToolSpendRecordTable>? where,
    super.limit,
    super.offset,
    super.orderBy,
    super.orderByList,
    super.include,
  }) {
    super.where = where?.call(ToolSpendRecord.t);
  }

  @override
  Map<String, _is.Include?> get includes => include?.includes ?? {};

  @override
  _is.Table<int?> get table => ToolSpendRecord.t;
}

class ToolSpendRecordRepository {
  const ToolSpendRecordRepository._();

  /// Returns a list of [ToolSpendRecord]s matching the given query parameters.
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
  Future<List<ToolSpendRecord>> find(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<ToolSpendRecordTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<ToolSpendRecordTable>? orderBy,
    _is.OrderByListBuilder<ToolSpendRecordTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.find<ToolSpendRecord>(
      where: where?.call(ToolSpendRecord.t),
      orderBy: orderBy?.call(ToolSpendRecord.t),
      orderByList: orderByList?.call(ToolSpendRecord.t),
      limit: limit,
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Emits [ToolSpendRecord]s matching the given query parameters every time the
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
  /// to that set. Pass [Table] instances such as `ToolSpendRecord.t`.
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
  _ida.Stream<List<ToolSpendRecord>> watch(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<ToolSpendRecordTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<ToolSpendRecordTable>? orderBy,
    _is.OrderByListBuilder<ToolSpendRecordTable>? orderByList,
    Duration? throttle = const Duration(milliseconds: 30),
    Iterable<_is.Table>? alsoTriggerOnTables,
  }) {
    return session.db.watch<ToolSpendRecord>(
      where: where?.call(ToolSpendRecord.t),
      orderBy: orderBy?.call(ToolSpendRecord.t),
      orderByList: orderByList?.call(ToolSpendRecord.t),
      limit: limit,
      offset: offset,
      throttle: throttle,
      alsoTriggerOnTables: alsoTriggerOnTables,
    );
  }

  /// Returns the first matching [ToolSpendRecord] matching the given query parameters.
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
  Future<ToolSpendRecord?> findFirstRow(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<ToolSpendRecordTable>? where,
    int? offset,
    _is.OrderByBuilder<ToolSpendRecordTable>? orderBy,
    _is.OrderByListBuilder<ToolSpendRecordTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findFirstRow<ToolSpendRecord>(
      where: where?.call(ToolSpendRecord.t),
      orderBy: orderBy?.call(ToolSpendRecord.t),
      orderByList: orderByList?.call(ToolSpendRecord.t),
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Finds a single [ToolSpendRecord] by its [id] or null if no such row exists.
  Future<ToolSpendRecord?> findById(
    _is.DatabaseSession session,
    int id, {
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findById<ToolSpendRecord>(
      id,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Inserts all [ToolSpendRecord]s in the list and returns the inserted rows.
  ///
  /// The returned [ToolSpendRecord]s will have their `id` fields set.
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
  Future<List<ToolSpendRecord>> insert(
    _is.DatabaseSession session,
    List<ToolSpendRecord> rows, {
    _is.Transaction? transaction,
    bool ignoreConflicts = false,
    bool noReturn = false,
  }) async {
    return session.db.insert<ToolSpendRecord>(
      rows,
      transaction: transaction,
      ignoreConflicts: ignoreConflicts,
      noReturn: noReturn,
    );
  }

  /// Inserts a single [ToolSpendRecord] and returns the inserted row.
  ///
  /// The returned [ToolSpendRecord] will have its `id` field set.
  Future<ToolSpendRecord> insertRow(
    _is.DatabaseSession session,
    ToolSpendRecord row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.insertRow<ToolSpendRecord>(
      row,
      transaction: transaction,
    );
  }

  /// Upserts all [ToolSpendRecord]s in the list and returns the resulting rows.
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
  /// The returned [ToolSpendRecord]s will have their `id` fields set.
  ///
  /// This is an atomic operation, meaning that if one of the rows fails,
  /// none of the rows will be affected.
  ///
  /// If [noReturn] is set to `true`, the resulting rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<ToolSpendRecord>> upsert(
    _is.DatabaseSession session,
    List<ToolSpendRecord> rows, {
    required _is.ColumnSelections<ToolSpendRecordTable> conflictColumns,
    _is.ColumnSelections<ToolSpendRecordTable>? updateColumns,
    _is.WhereExpressionBuilder<ToolSpendRecordTable>? updateWhere,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.upsert<ToolSpendRecord>(
      rows,
      conflictColumns: conflictColumns(ToolSpendRecord.t),
      updateColumns: updateColumns?.call(ToolSpendRecord.t),
      updateWhere: updateWhere?.call(ToolSpendRecord.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Upserts a single [ToolSpendRecord] and returns the resulting row.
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
  /// The returned [ToolSpendRecord] will have its `id` field set.
  Future<ToolSpendRecord?> upsertRow(
    _is.DatabaseSession session,
    ToolSpendRecord row, {
    required _is.ColumnSelections<ToolSpendRecordTable> conflictColumns,
    _is.ColumnSelections<ToolSpendRecordTable>? updateColumns,
    _is.WhereExpressionBuilder<ToolSpendRecordTable>? updateWhere,
    _is.Transaction? transaction,
  }) async {
    return session.db.upsertRow<ToolSpendRecord>(
      row,
      conflictColumns: conflictColumns(ToolSpendRecord.t),
      updateColumns: updateColumns?.call(ToolSpendRecord.t),
      updateWhere: updateWhere?.call(ToolSpendRecord.t),
      transaction: transaction,
    );
  }

  /// Updates all [ToolSpendRecord]s in the list and returns the updated rows. If
  /// [columns] is provided, only those columns will be updated. Defaults to
  /// all columns.
  /// This is an atomic operation, meaning that if one of the rows fails to
  /// update, none of the rows will be updated.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<ToolSpendRecord>> update(
    _is.DatabaseSession session,
    List<ToolSpendRecord> rows, {
    _is.ColumnSelections<ToolSpendRecordTable>? columns,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.update<ToolSpendRecord>(
      rows,
      columns: columns?.call(ToolSpendRecord.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Updates a single [ToolSpendRecord]. The row needs to have its id set.
  /// Optionally, a list of [columns] can be provided to only update those
  /// columns. Defaults to all columns.
  Future<ToolSpendRecord> updateRow(
    _is.DatabaseSession session,
    ToolSpendRecord row, {
    _is.ColumnSelections<ToolSpendRecordTable>? columns,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateRow<ToolSpendRecord>(
      row,
      columns: columns?.call(ToolSpendRecord.t),
      transaction: transaction,
    );
  }

  /// Updates a single [ToolSpendRecord] by its [id] with the specified [columnValues].
  /// Returns the updated row or null if no row with the given id exists.
  Future<ToolSpendRecord?> updateById(
    _is.DatabaseSession session,
    int id, {
    required _is.ColumnValueListBuilder<ToolSpendRecordUpdateTable>
    columnValues,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateById<ToolSpendRecord>(
      id,
      columnValues: columnValues(ToolSpendRecord.t.updateTable),
      transaction: transaction,
    );
  }

  /// Updates all [ToolSpendRecord]s matching the [where] expression with the specified [columnValues].
  /// Returns the list of updated rows.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<ToolSpendRecord>> updateWhere(
    _is.DatabaseSession session, {
    required _is.ColumnValueListBuilder<ToolSpendRecordUpdateTable>
    columnValues,
    required _is.WhereExpressionBuilder<ToolSpendRecordTable> where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<ToolSpendRecordTable>? orderBy,
    _is.OrderByListBuilder<ToolSpendRecordTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.updateWhere<ToolSpendRecord>(
      columnValues: columnValues(ToolSpendRecord.t.updateTable),
      where: where(ToolSpendRecord.t),
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(ToolSpendRecord.t),
      orderByList: orderByList?.call(ToolSpendRecord.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes all [ToolSpendRecord]s in the list and returns the deleted rows.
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
  Future<List<ToolSpendRecord>> delete(
    _is.DatabaseSession session,
    List<ToolSpendRecord> rows, {
    _is.OrderByBuilder<ToolSpendRecordTable>? orderBy,
    _is.OrderByListBuilder<ToolSpendRecordTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.delete<ToolSpendRecord>(
      rows,
      orderBy: orderBy?.call(ToolSpendRecord.t),
      orderByList: orderByList?.call(ToolSpendRecord.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes a single [ToolSpendRecord].
  Future<ToolSpendRecord> deleteRow(
    _is.DatabaseSession session,
    ToolSpendRecord row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.deleteRow<ToolSpendRecord>(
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
  Future<List<ToolSpendRecord>> deleteWhere(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<ToolSpendRecordTable> where,
    _is.OrderByBuilder<ToolSpendRecordTable>? orderBy,
    _is.OrderByListBuilder<ToolSpendRecordTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.deleteWhere<ToolSpendRecord>(
      where: where(ToolSpendRecord.t),
      orderBy: orderBy?.call(ToolSpendRecord.t),
      orderByList: orderByList?.call(ToolSpendRecord.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Counts the number of rows matching the [where] expression. If omitted,
  /// will return the count of all rows in the table.
  Future<int> count(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<ToolSpendRecordTable>? where,
    int? limit,
    _is.Transaction? transaction,
  }) async {
    return session.db.count<ToolSpendRecord>(
      where: where?.call(ToolSpendRecord.t),
      limit: limit,
      transaction: transaction,
    );
  }

  /// Acquires row-level locks on [ToolSpendRecord] rows matching the [where] expression.
  Future<void> lockRows(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<ToolSpendRecordTable> where,
    required _is.LockMode lockMode,
    required _is.Transaction transaction,
    _is.LockBehavior lockBehavior = _is.LockBehavior.wait,
  }) async {
    return session.db.lockRows<ToolSpendRecord>(
      where: where(ToolSpendRecord.t),
      lockMode: lockMode,
      lockBehavior: lockBehavior,
      transaction: transaction,
    );
  }
}
