import 'dart:convert';

import 'package:serverpod/serverpod.dart';

import '../generated/protocol.dart';
import 'tool_spend_store.dart';

/// PostgreSQL's `unique_violation`.
const _uniqueViolation = '23505';

/// PostgreSQL-backed [ToolSpendStore] over the `tool_spend` table.
///
/// [reserve] takes a transaction advisory lock on the agent wallet, so two
/// concurrent reservations of one agent are checked one after the other and
/// cannot both pass a cap. A hire belongs to one agent, so the same lock
/// covers its per-hire counter.
final class ServerpodToolSpendStore implements ToolSpendStore {
  ServerpodToolSpendStore(this._session);

  final Session _session;

  @override
  Future<ToolSpend> reserve({
    required String agentWallet,
    required int hireId,
    required String integrationId,
    required String operationId,
    required int amount,
    required int perHireCap,
    required int perDayCap,
    required DateTime now,
    String? requestHash,
  }) => _session.db.transaction((transaction) async {
    await _lock(agentWallet, transaction);
    final hire = await _sum(
      (t) => t.hireId.equals(hireId),
      transaction,
    );
    if (hire + amount > perHireCap) {
      throw ToolSpendCapReached(
        ToolSpendCap.perHire,
        spent: hire,
        limit: perHireCap,
      );
    }
    final since = now.toUtc().subtract(const Duration(hours: 24));
    final day = await _sum(
      (t) => t.agentWallet.equals(agentWallet) & (t.createdAt > since),
      transaction,
    );
    if (day + amount > perDayCap) {
      throw ToolSpendCapReached(
        ToolSpendCap.perDay,
        spent: day,
        limit: perDayCap,
      );
    }
    final row = await ToolSpendRecord.db.insertRow(
      _session,
      ToolSpendRecord(
        agentWallet: agentWallet,
        hireId: hireId,
        integrationId: integrationId,
        operationId: operationId,
        amount: amount,
        status: ToolSpendStatus.reserved.name,
        createdAt: now.toUtc(),
        requestHash: requestHash,
        answered: false,
        checkedAt: now.toUtc(),
      ),
      transaction: transaction,
    );
    return _spend(row);
  });

  @override
  Future<void> release(int id) async {
    await ToolSpendRecord.db.deleteWhere(
      _session,
      where: (t) =>
          t.id.equals(id) & t.status.equals(ToolSpendStatus.reserved.name),
    );
  }

  @override
  Future<ToolSpend> settle(
    int id, {
    required int amount,
    required ToolSpendStatus status,
    required String payTo,
    String? transaction,
    required int ledgerAtSigning,
    required int expirationLedger,
    required String authNonce,
    bool answered = false,
  }) async {
    final row = await ToolSpendRecord.db.findById(_session, id);
    if (row == null) throw StateError('no tool spend $id');
    if (amount > row.amount) {
      throw ArgumentError.value(amount, 'amount', 'above the reservation');
    }
    final updated = await ToolSpendRecord.db.updateRow(
      _session,
      row.copyWith(
        amount: amount,
        status: status.name,
        payTo: payTo,
        transaction: transaction,
        ledgerAtSigning: ledgerAtSigning,
        expirationLedger: expirationLedger,
        authNonce: authNonce,
        answered: answered,
      ),
    );
    return _spend(updated);
  }

  @override
  Future<bool> resolve(
    int id, {
    required ToolSpendStatus status,
    String? transaction,
  }) async {
    final row = await ToolSpendRecord.db.findFirstRow(
      _session,
      where: (t) =>
          t.id.equals(id) & t.status.equals(ToolSpendStatus.unconfirmed.name),
    );
    if (row == null) return false;
    try {
      await ToolSpendRecord.db.updateRow(
        _session,
        row.copyWith(status: status.name, transaction: transaction),
      );
    } on DatabaseQueryException catch (e) {
      // The unique index on `transaction`: another row has it.
      if (e.code != _uniqueViolation) rethrow;
      return false;
    }
    return true;
  }

  @override
  Future<void> markAnswered(int id) async {
    final row = await ToolSpendRecord.db.findById(_session, id);
    if (row == null) return;
    await ToolSpendRecord.db.updateRow(_session, row.copyWith(answered: true));
  }

  @override
  Future<List<ToolSpend>> unanswered({
    required int hireId,
    required String integrationId,
    required String operationId,
  }) async {
    final rows = await ToolSpendRecord.db.find(
      _session,
      where: (t) =>
          t.hireId.equals(hireId) &
          t.integrationId.equals(integrationId) &
          t.operationId.equals(operationId) &
          t.answered.equals(false) &
          t.status.notEquals(ToolSpendStatus.lapsed.name),
      orderBy: (t) => t.id,
    );
    return rows.map(_spend).toList();
  }

  @override
  Future<void> markChecked(int id, DateTime at) async {
    final row = await ToolSpendRecord.db.findById(_session, id);
    if (row == null) return;
    await ToolSpendRecord.db.updateRow(
      _session,
      row.copyWith(checkedAt: at.toUtc()),
      columns: (t) => [t.checkedAt],
    );
  }

  @override
  Future<List<ToolSpend>> unconfirmed({int limit = 50}) async {
    final rows = await ToolSpendRecord.db.find(
      _session,
      where: (t) => t.status.equals(ToolSpendStatus.unconfirmed.name),
      orderByList: (t) => [t.checkedAt.asc(), t.id.asc()],
      limit: limit,
    );
    return rows.map(_spend).toList();
  }

  @override
  Future<Set<String>> transactionsOf(String agentWallet) async {
    final rows = await ToolSpendRecord.db.find(
      _session,
      where: (t) =>
          t.agentWallet.equals(agentWallet) & t.transaction.notEquals(null),
    );
    return {for (final row in rows) row.transaction!};
  }

  Future<int> _sum(
    WhereExpressionBuilder<ToolSpendRecordTable> where,
    Transaction transaction,
  ) async {
    final rows = await ToolSpendRecord.db.find(
      _session,
      where: where,
      transaction: transaction,
    );
    return rows.fold<int>(0, (sum, row) => sum + row.amount);
  }

  Future<void> _lock(String wallet, Transaction transaction) async {
    if (_session.db.dialect != DatabaseDialect.postgres) return;
    await _session.db.unsafeQuery(
      'SELECT pg_advisory_xact_lock(@key)',
      parameters: QueryParameters.named({'key': _lockKey(wallet)}),
      transaction: transaction,
    );
  }

  ToolSpend _spend(ToolSpendRecord row) => ToolSpend(
    id: row.id!,
    agentWallet: row.agentWallet,
    hireId: row.hireId,
    integrationId: row.integrationId,
    operationId: row.operationId,
    amount: row.amount,
    status: ToolSpendStatus.values.byName(row.status),
    createdAt: row.createdAt,
    payTo: row.payTo,
    transaction: row.transaction,
    ledgerAtSigning: row.ledgerAtSigning,
    expirationLedger: row.expirationLedger,
    requestHash: row.requestHash,
    answered: row.answered,
    authNonce: row.authNonce,
    checkedAt: row.checkedAt,
  );
}

/// FNV-1a of `tool_spend:` and [wallet], as a signed 64-bit key, distinct
/// from the sign-in lock on the same wallet. A collision only makes two
/// wallets wait on each other.
int _lockKey(String wallet) {
  const offsetBasis = 0xcbf29ce484222325;
  const prime = 0x100000001b3;
  var hash = offsetBasis;
  for (final unit in utf8.encode('tool_spend:$wallet')) {
    hash = (hash ^ unit) * prime;
  }
  return hash.toSigned(64);
}
