import 'package:serverpod/serverpod.dart';

import '../generated/protocol.dart';
import 'hire_run_store.dart';
import 'run_usage.dart';

/// PostgreSQL-backed [HireRunStore] using the Serverpod ORM.
///
/// Runs are created by [enqueue], which the hire repository calls in the
/// same transaction that records the hire's payment.
final class ServerpodHireRunStore implements HireRunStore {
  ServerpodHireRunStore(this.session);

  final Session session;

  /// Queues the run of hire [hireId], inside [transaction] when given. The
  /// unique `hireId` index makes a second call fail, which aborts the
  /// transaction that would have recorded a second payment.
  static Future<void> enqueue(
    Session session,
    int hireId,
    DateTime at, {
    Transaction? transaction,
  }) => HireRunRecord.db.insertRow(
    session,
    HireRunRecord(
      hireId: hireId,
      state: HireRunState.queued.name,
      queuedAt: at,
    ),
    transaction: transaction,
  );

  /// Queues a run for every paid hire that has none, and returns how many it
  /// queued. Hires paid before the `hire_run` table existed have a payment
  /// but no run; new payments queue their run in the same transaction. The
  /// runtime calls it once at startup.
  Future<int> enqueueMissing(DateTime at) async {
    final paid = {
      for (final payment in await HirePaymentRecord.db.find(session))
        payment.hireId,
    };
    if (paid.isEmpty) return 0;
    final withRun = {
      for (final run in await HireRunRecord.db.find(
        session,
        where: (t) => t.hireId.inSet(paid),
      ))
        run.hireId,
    };
    var queued = 0;
    for (final hireId in paid.difference(withRun).toList()..sort()) {
      try {
        await enqueue(session, hireId, at.toUtc());
        queued++;
      } on DatabaseQueryException catch (e) {
        // Another instance queued it first: the unique index kept one run.
        // Any other database error is not a duplicate and is rethrown.
        if (!isDuplicateRun(code: e.code, constraintName: e.constraintName)) {
          rethrow;
        }
      }
    }
    return queued;
  }

  @override
  Future<HireRun?> find(int hireId) async {
    final record = await HireRunRecord.db.findFirstRow(
      session,
      where: (t) => t.hireId.equals(hireId),
    );
    return record == null ? null : _run(record);
  }

  @override
  Future<List<QueuedRun>> listQueued({int limit = 10, DateTime? now}) async {
    final runs = await HireRunRecord.db.find(
      session,
      where: (t) {
        final queued = t.state.equals(HireRunState.queued.name);
        if (now == null) return queued;
        return queued &
            (t.notBefore.equals(null) | (t.notBefore <= now.toUtc()));
      },
      orderBy: (t) => t.id,
      limit: limit,
    );
    if (runs.isEmpty) return const [];
    final hires = {
      for (final hire in await HireRecord.db.find(
        session,
        where: (t) => t.id.inSet(runs.map((r) => r.hireId).toSet()),
      ))
        hire.id!: hire,
    };
    return [
      for (final run in runs)
        if (hires[run.hireId] case final hire?)
          QueuedRun(
            hireId: run.hireId,
            agentId: hire.agentId,
            manifestVersion: hire.manifestVersion,
            input: hire.input ?? '',
            expiredAt: hire.expiredAt,
            attempts: run.attempts,
            reserveStroops: hire.subcontractReserve,
            loopState: run.loopState,
          ),
    ];
  }

  @override
  Future<List<AwaitingChildEntry>> listAwaitingChild({int limit = 10}) async {
    final runs = await HireRunRecord.db.find(
      session,
      where: (t) => t.state.equals(HireRunState.awaitingChild.name),
      orderBy: (t) => t.id,
      limit: limit,
    );
    if (runs.isEmpty) return const [];
    final hires = {
      for (final hire in await HireRecord.db.find(
        session,
        where: (t) => t.id.inSet(runs.map((r) => r.hireId).toSet()),
      ))
        hire.id!: hire,
    };
    // A row the runner cannot resume is listed as damaged, never dropped:
    // a dropped row would hold its place under the limit on every pass.
    return [
      for (final run in runs)
        switch ((hires[run.hireId], run)) {
          (null, _) => DamagedAwaitingRun(run.hireId, hireMissing: true),
          (
            final hire?,
            HireRunRecord(
              loopState: final loopState?,
              pendingToolCallId: final pendingToolCallId?,
              childHireId: final childHireId?,
              childRequest: final childRequest?,
            ),
          ) =>
            AwaitingRun(
              hireId: run.hireId,
              agentId: hire.agentId,
              manifestVersion: hire.manifestVersion,
              input: hire.input ?? '',
              expiredAt: hire.expiredAt,
              attempts: run.attempts,
              reserveStroops: hire.subcontractReserve,
              loopState: loopState,
              pendingToolCallId: pendingToolCallId,
              childHireId: childHireId,
              childRequest: childRequest,
            ),
          _ => DamagedAwaitingRun(run.hireId),
        },
    ];
  }

  @override
  Future<List<int>> listRunningStartedBefore(DateTime before) async {
    final runs = await HireRunRecord.db.find(
      session,
      where: (t) =>
          t.state.equals(HireRunState.running.name) &
          (t.startedAt < before.toUtc()),
    );
    return [for (final run in runs) run.hireId];
  }

  @override
  Future<bool> markRunning(int hireId, DateTime at) async {
    final updated = await HireRunRecord.db.updateWhere(
      session,
      columnValues: (t) => [
        t.state(HireRunState.running.name),
        t.startedAt(at.toUtc()),
      ],
      where: (t) =>
          t.hireId.equals(hireId) & t.state.equals(HireRunState.queued.name),
    );
    return updated.isNotEmpty;
  }

  @override
  Future<bool> markRetry(
    int hireId,
    String reason, {
    required DateTime notBefore,
    required DateTime at,
    String? loopState,
  }) async {
    final run = await HireRunRecord.db.findFirstRow(
      session,
      where: (t) =>
          t.hireId.equals(hireId) & t.state.equals(HireRunState.running.name),
    );
    if (run == null) return false;
    // Conditional on the attempts read, so two writers count one retry.
    final updated = await HireRunRecord.db.updateWhere(
      session,
      columnValues: (t) => [
        t.state(HireRunState.queued.name),
        t.attempts(run.attempts + 1),
        t.notBefore(notBefore.toUtc()),
        t.lastError(reason),
        t.startedAt(null),
        if (loopState != null) t.loopState(loopState),
      ],
      where: (t) =>
          t.hireId.equals(hireId) &
          t.state.equals(HireRunState.running.name) &
          t.attempts.equals(run.attempts),
    );
    return updated.isNotEmpty;
  }

  @override
  Future<bool> markAwaitingChild(
    int hireId, {
    required String loopState,
    required String pendingToolCallId,
    required int childHireId,
    required String childRequest,
    required DateTime at,
  }) async {
    final updated = await HireRunRecord.db.updateWhere(
      session,
      columnValues: (t) => [
        t.state(HireRunState.awaitingChild.name),
        t.loopState(loopState),
        t.pendingToolCallId(pendingToolCallId),
        t.childHireId(childHireId),
        t.childRequest(childRequest),
      ],
      where: (t) =>
          t.hireId.equals(hireId) & t.state.equals(HireRunState.running.name),
    );
    return updated.isNotEmpty;
  }

  @override
  Future<bool> markResumed(
    int hireId,
    DateTime at, {
    required String loopState,
  }) async {
    final updated = await HireRunRecord.db.updateWhere(
      session,
      columnValues: (t) => [
        t.state(HireRunState.running.name),
        t.startedAt(at.toUtc()),
        t.loopState(loopState),
        t.pendingToolCallId(null),
        t.childHireId(null),
        t.childRequest(null),
      ],
      where: (t) =>
          t.hireId.equals(hireId) &
          t.state.equals(HireRunState.awaitingChild.name),
    );
    return updated.isNotEmpty;
  }

  @override
  Future<void> startUsage(
    int hireId, {
    required String provider,
    required String model,
    required bool earlierCalls,
  }) => HireRunRecord.db.updateWhere(
    session,
    columnValues: (t) => [
      t.modelProvider(provider),
      t.modelId(model),
      t.inputTokens(earlierCalls ? null : 0),
      t.outputTokens(earlierCalls ? null : 0),
    ],
    where: (t) => t.hireId.equals(hireId) & t.modelId.equals(null),
  );

  @override
  Future<void> addUsage(int hireId, RunUsage usage) async {
    final input = usage.inputTokens;
    final output = usage.outputTokens;
    if (input == null || output == null) {
      await HireRunRecord.db.updateWhere(
        session,
        columnValues: (t) => [t.inputTokens(null), t.outputTokens(null)],
        where: (t) => t.hireId.equals(hireId),
      );
      return;
    }
    final run = await HireRunRecord.db.findFirstRow(
      session,
      where: (t) => t.hireId.equals(hireId),
    );
    final storedInput = run?.inputTokens;
    final storedOutput = run?.outputTokens;
    // Unreported stays unreported.
    if (storedInput == null || storedOutput == null) return;
    // One writer per running run; the condition keeps a concurrent
    // "unreported" (the stale sweep) from being overwritten.
    await HireRunRecord.db.updateWhere(
      session,
      columnValues: (t) => [
        t.inputTokens(storedInput + input),
        t.outputTokens(storedOutput + output),
      ],
      where: (t) =>
          t.hireId.equals(hireId) &
          t.inputTokens.equals(storedInput) &
          t.outputTokens.equals(storedOutput),
    );
  }

  @override
  Future<bool> markSucceeded(int hireId, String result, DateTime at) async {
    final updated = await HireRunRecord.db.updateWhere(
      session,
      columnValues: (t) => [
        t.state(HireRunState.succeeded.name),
        t.result(result),
        t.finishedAt(at.toUtc()),
      ],
      where: (t) =>
          t.hireId.equals(hireId) & t.state.equals(HireRunState.running.name),
    );
    return updated.isNotEmpty;
  }

  @override
  Future<bool> markFailed(int hireId, String reason, DateTime at) async {
    final updated = await HireRunRecord.db.updateWhere(
      session,
      columnValues: (t) => [
        t.state(HireRunState.failed.name),
        t.failureReason(reason),
        t.finishedAt(at.toUtc()),
      ],
      where: (t) =>
          t.hireId.equals(hireId) &
          t.state.inSet({
            HireRunState.queued.name,
            HireRunState.running.name,
            HireRunState.awaitingChild.name,
          }),
    );
    return updated.isNotEmpty;
  }

  static HireRun _run(HireRunRecord record) => HireRun(
    hireId: record.hireId,
    state: HireRunState.parse(record.state),
    queuedAt: record.queuedAt,
    startedAt: record.startedAt,
    finishedAt: record.finishedAt,
    result: record.result,
    failureReason: record.failureReason,
    loopState: record.loopState,
    pendingToolCallId: record.pendingToolCallId,
    childHireId: record.childHireId,
    childRequest: record.childRequest,
    modelProvider: record.modelProvider,
    modelId: record.modelId,
    inputTokens: record.inputTokens,
    outputTokens: record.outputTokens,
  );
}

/// Whether a failed insert into `hire_run` is the unique violation
/// (SQLSTATE 23505) of `hire_run_hire_idx`: the hire already has its run.
bool isDuplicateRun({required String? code, required String? constraintName}) =>
    code == _uniqueViolation && constraintName == _hireIndex;

/// SQLSTATE of a unique violation.
const _uniqueViolation = '23505';

/// The unique index on `hire_run.hireId` (`hire_run.spy.yaml`).
const _hireIndex = 'hire_run_hire_idx';
