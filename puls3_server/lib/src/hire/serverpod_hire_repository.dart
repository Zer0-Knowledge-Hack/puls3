import 'package:meta/meta.dart';
import 'package:puls3_domain/puls3_domain.dart';
import 'package:serverpod/serverpod.dart';

import '../chain/submission_values.dart';
import '../generated/protocol.dart' hide Hire, Payment;
import '../runtime/hire_run_store.dart';
import '../runtime/serverpod_hire_run_store.dart';
import 'hire_lifecycle_store.dart';
import 'hire_settlement.dart';

/// PostgreSQL-backed implementation of [HireRepository] using Serverpod ORM.
///
/// A unique violation (SQLSTATE 23505) surfaces as a [DatabaseQueryException]
/// whose `constraintName` is the violated index; [recordPayment] maps the
/// three `hire_payment` indexes to [HirePaymentConflict].
///
/// It is also the [HireLifecycleStore]: the relay's view of a hire adds the
/// idempotency key, the input and the escrow job id (design D10).
///
/// Recording a payment also queues the hire's agent run (#20) in the same
/// transaction, so every funded hire has exactly one run.
class ServerpodHireRepository implements HireRepository, HireLifecycleStore {
  ServerpodHireRepository(this.session, {DateTime Function()? now})
    : _now = now ?? DateTime.now;

  final Session session;
  final DateTime Function() _now;

  @override
  Future<Hire> create({
    required AgentId agentId,
    required StellarAddress consumer,
    required UsdcAmount price,
    required int manifestVersion,
    required int expiredAt,
  }) async {
    final record = await HireRecord.db.insertRow(
      session,
      HireRecord(
        consumer: consumer.value,
        agentId: agentId.value,
        price: price.stroops,
        manifestVersion: manifestVersion,
        expiredAt: expiredAt,
      ),
    );

    return Hire(
      id: HireId(record.id!),
      agentId: agentId,
      consumer: consumer,
      price: price,
      manifestVersion: manifestVersion,
    );
  }

  @override
  Future<HireRow?> findHire(int id) async {
    final record = await HireRecord.db.findById(session, id);
    return record == null ? null : _row(record);
  }

  @override
  Future<HireRow?> findHireByRequest(String consumer, String requestId) async {
    final record = await HireRecord.db.findFirstRow(
      session,
      where: (t) => t.consumer.equals(consumer) & t.requestId.equals(requestId),
    );
    return record == null ? null : _row(record);
  }

  @override
  Future<HireRow> insertHire(NewHire hire, {Transaction? transaction}) async {
    try {
      final record = await HireRecord.db.insertRow(
        session,
        HireRecord(
          consumer: hire.consumer,
          agentId: hire.agentId,
          price: hire.price,
          manifestVersion: hire.manifestVersion,
          expiredAt: hire.expiredAt,
          requestId: hire.requestId,
          input: hire.input,
          subcontractReserve: hire.subcontractReserve,
          allowRelatedParty: hire.allowRelatedParty,
          parentHireId: hire.parentHireId,
        ),
        transaction: transaction,
      );
      return _row(record, transaction: transaction);
    } on DatabaseQueryException catch (e) {
      if (e.code == _uniqueViolation && e.constraintName == _requestIndex) {
        throw const HireRequestConflict();
      }
      rethrow;
    }
  }

  @override
  Future<JobBinding> bindJob(
    int hireId,
    int jobId, {
    required int expiredAt,
    String? escrow,
  }) async {
    final record = await HireRecord.db.findById(session, hireId);
    if (record == null) throw StateError('hire $hireId does not exist');
    if (record.jobId == jobId) return JobBinding.alreadyBound;
    if (record.jobId != null) return JobBinding.taken;
    try {
      final updated = await HireRecord.db.updateWhere(
        session,
        columnValues: (t) => [
          t.jobId(jobId),
          t.expiredAt(expiredAt),
          t.escrow(escrow),
        ],
        where: (t) => t.id.equals(hireId) & t.jobId.equals(null),
      );
      if (updated.isNotEmpty) return JobBinding.bound;
    } on DatabaseQueryException catch (e) {
      if (e.code == _uniqueViolation && e.constraintName == _jobIdIndex) {
        return JobBinding.taken;
      }
      rethrow;
    }
    // A concurrent bind won the conditional update.
    final current = await HireRecord.db.findById(session, hireId);
    return current?.jobId == jobId ? JobBinding.alreadyBound : JobBinding.taken;
  }

  @override
  Future<List<HireRow>> listWithJob({int afterId = 0, int limit = 100}) async {
    if (limit < 1) {
      throw ArgumentError.value(limit, 'limit', 'must be at least 1');
    }
    final records = await HireRecord.db.find(
      session,
      where: (t) => t.jobId.notEquals(null) & (t.id > afterId),
      orderBy: (t) => t.id,
      limit: limit,
    );
    final rows = <HireRow>[];
    for (final record in records) {
      rows.add(await _row(record));
    }
    return rows;
  }

  @override
  Future<List<HireRow>> listByConsumer(
    String consumer, {
    int limit = 100,
  }) async {
    if (limit < 1) {
      throw ArgumentError.value(limit, 'limit', 'must be at least 1');
    }
    // `hire_consumer_request_idx` leads with `consumer`.
    final records = await HireRecord.db.find(
      session,
      where: (t) => t.consumer.equals(consumer),
      orderByList: (t) => [t.id.desc()],
      limit: limit,
    );
    return [for (final record in records) await _row(record)];
  }

  /// The reputation of [client] from the hires it made through this server
  /// (ADR-0005 D8). Each hire is rebuilt by [findById], so where a reject
  /// came from follows the confirmed submissions; a `reject` sent to the
  /// chain without this server is not seen.
  Future<ClientReputation> clientReputation(StellarAddress client) async {
    final records = await HireRecord.db.find(
      session,
      where: (t) => t.consumer.equals(client.value),
    );
    final hires = <Hire>[];
    for (final record in records) {
      final hire = await findById(HireId(record.id!));
      if (hire != null) hires.add(hire);
    }
    return ClientReputation.from(hires);
  }

  /// The wire view of [record]: no status until the job exists, `open`
  /// after, `funded` once a payment is recorded, then the escrow state
  /// derived from confirmed submissions (see [_settlement]).
  Future<HireRow> _row(HireRecord record, {Transaction? transaction}) async {
    final payment = await HirePaymentRecord.db.findFirstRow(
      session,
      where: (t) => t.hireId.equals(record.id!),
      transaction: transaction,
    );
    return HireRow(
      id: record.id!,
      consumer: record.consumer,
      agentId: record.agentId,
      price: record.price,
      manifestVersion: record.manifestVersion,
      expiredAt: record.expiredAt,
      requestId: record.requestId,
      input: record.input,
      jobId: record.jobId,
      escrow: record.escrow,
      subcontractReserve: record.subcontractReserve,
      allowRelatedParty: record.allowRelatedParty,
      parentHireId: record.parentHireId,
      paymentTransaction: payment?.transactionHash,
      payee: payment?.payee,
      status: payment != null
          ? await _settlement(record.id!, transaction: transaction) ??
                HireStatus.funded
          : record.jobId != null
          ? HireStatus.open
          : null,
    );
  }

  /// How a funded hire settled, from its confirmed escrow submissions.
  ///
  /// The status is derived on read, so it needs no column and no write by
  /// the tracker. A confirmed record never changes, so concurrent trackers
  /// and repeated reads agree. It uses `chain_submission_hire_idx`.
  Future<HireStatus?> _settlement(
    int hireId, {
    Transaction? transaction,
  }) async {
    final purposes = await _confirmedPurposes(
      hireId,
      transaction: transaction,
    );
    return fundedHireSettlement(purposes);
  }

  Future<Set<SubmissionPurpose>> _confirmedPurposes(
    int hireId, {
    Transaction? transaction,
  }) async {
    final settled = await ChainSubmission.db.find(
      session,
      where: (t) =>
          t.hireId.equals(hireId) &
          t.state.equals(SubmissionState.confirmed.wireName) &
          t.purpose.inSet({
            for (final purpose in settlementPurposes) purpose.wireName,
          }),
      transaction: transaction,
    );
    return {
      for (final row in settled) ?SubmissionPurpose.tryParse(row.purpose),
    };
  }

  @override
  Future<Hire?> findById(HireId id) async {
    final hireRecord = await HireRecord.db.findById(session, id.value);
    if (hireRecord == null) return null;

    final paymentRecord = await HirePaymentRecord.db.findFirstRow(
      session,
      where: (t) => t.hireId.equals(id.value),
    );

    final open = Hire(
      id: HireId(hireRecord.id!),
      agentId: AgentId(hireRecord.agentId),
      consumer: StellarAddress.parse(hireRecord.consumer),
      price: UsdcAmount.stroops(hireRecord.price),
      manifestVersion: hireRecord.manifestVersion,
      subcontractReserve: UsdcAmount.stroops(hireRecord.subcontractReserve),
      allowRelatedParty: hireRecord.allowRelatedParty,
      parentHireId: switch (hireRecord.parentHireId) {
        final parent? => HireId(parent),
        null => null,
      },
    );

    if (paymentRecord == null) {
      return open;
    }

    final payment = Payment(
      transaction: TransactionHash.parse(paymentRecord.transactionHash),
      hireId: open.id,
      payer: StellarAddress.parse(paymentRecord.payer),
      payee: StellarAddress.parse(paymentRecord.payee),
      amount: UsdcAmount.stroops(paymentRecord.amount),
    );

    final funded = open.fund(payment, agentWallet: payment.payee);
    final run = await HireRunRecord.db.findFirstRow(
      session,
      where: (t) => t.hireId.equals(id.value),
    );
    final replayed = run == null ? funded : _replayRun(funded, run);
    return _replaySettlement(
      replayed,
      await _confirmedPurposes(id.value),
    );
  }

  /// [funded] moved through the domain to match its confirmed escrow
  /// submissions. `reject` records `rejectedFrom` as `submitted` only when
  /// a `submit` was also confirmed.
  static Hire _replaySettlement(
    Hire funded,
    Set<SubmissionPurpose> purposes,
  ) {
    final settlement = fundedHireSettlement(purposes);
    return switch (settlement) {
      HireStatus.submitted => funded.submit(),
      HireStatus.completed => funded.submit().complete(),
      HireStatus.rejected =>
        purposes.contains(SubmissionPurpose.submit)
            ? funded.submit().reject()
            : funded.reject(),
      HireStatus.expired => funded.expire(),
      _ => funded,
    };
  }

  /// [funded] with its stored run applied through the domain transitions.
  static Hire _replayRun(Hire funded, HireRunRecord run) =>
      switch (HireRunState.parse(run.state)) {
        HireRunState.queued => funded,
        // A run waiting for its child is still working (ADR-0011 D7).
        HireRunState.running ||
        HireRunState.awaitingChild ||
        HireRunState.succeeded => funded.startRun(),
        HireRunState.failed =>
          (run.startedAt == null ? funded : funded.startRun()).failRun(
            reason: run.failureReason ?? runFailedWithoutReason,
          ),
      };

  @override
  Future<int?> preparedExpiry(HireId id) async =>
      (await HireRecord.db.findById(session, id.value))?.expiredAt;

  @override
  Future<Hire> recordPayment(Hire funded, Payment payment, int jobId) async {
    final fundedHire = funded.status == HireStatus.funded
        ? funded
        : funded.fund(payment, agentWallet: payment.payee);

    try {
      await session.db.transaction((transaction) async {
        await HirePaymentRecord.db.insertRow(
          session,
          HirePaymentRecord(
            hireId: funded.id.value,
            transactionHash: payment.transaction.value,
            jobId: jobId,
            payer: payment.payer.value,
            payee: payment.payee.value,
            amount: payment.amount.stroops,
          ),
          transaction: transaction,
        );
        await ServerpodHireRunStore.enqueue(
          session,
          funded.id.value,
          _now().toUtc(),
          transaction: transaction,
        );
      });
      return fundedHire;
    } on DatabaseQueryException catch (e) {
      final index = hirePaymentIndexOf(
        code: e.code,
        constraintName: e.constraintName,
      );
      if (index == null) rethrow;
      if (index == HirePaymentIndex.hireId) {
        final existing = await HirePaymentRecord.db.findFirstRow(
          session,
          where: (t) => t.hireId.equals(funded.id.value),
        );
        if (existing?.transactionHash == payment.transaction.value) {
          return fundedHire;
        }
      }
      throw HirePaymentConflict(index);
    }
  }
}

/// The `hire_payment` index violated by a database error, or null when the
/// error is not a unique violation (SQLSTATE `23505`) of one of them. The
/// repository rethrows the error in that case.
@visibleForTesting
HirePaymentIndex? hirePaymentIndexOf({
  required String? code,
  required String? constraintName,
}) => code == _uniqueViolation ? _indexByName[constraintName] : null;

/// SQLSTATE of a unique violation.
const _uniqueViolation = '23505';

/// Unique indexes of `hire` (`hire.spy.yaml`).
const _requestIndex = 'hire_consumer_request_idx';
const _jobIdIndex = 'hire_job_id_idx';

/// The unique indexes of `hire_payment`, by the name the migration gives
/// them (`hire_payment.spy.yaml`). Any other violated constraint is not a
/// payment conflict and is rethrown.
const _indexByName = {
  'hire_id': HirePaymentIndex.hireId,
  'transaction_hash': HirePaymentIndex.transactionHash,
  'job_id': HirePaymentIndex.jobId,
};
