import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:puls3_domain/puls3_domain.dart' hide Hire, Payment;

import '../agent/custodied_wallets.dart';
import '../agent/hidden_agents.dart';
import '../chain/chain_log.dart';
import '../chain/chain_submission_store.dart';
import '../chain/escrow_deadline.dart' show EscrowApprovalWindow;
import '../chain/submission_ledger.dart';
import '../chain/submission_values.dart';
import '../feedback/reputation_calls.dart' show ContractCall;
import '../generated/protocol.dart';
import '../ledger/envelope_codec.dart';
import '../ledger/ledger_errors.dart';
import '../ledger/soroban_rpc_client.dart';
import '../ledger/stellar_config.dart';
import '../ledger/xdr_invoke_encoder.dart' show ScArg;
import 'chain_accounts.dart';
import 'escrow_preparation_store.dart';
import 'hire_lifecycle_store.dart';
import 'hire_relay_config.dart';

/// The catalog entry of an agent, or `null` when there is none.
typedef AgentSummaryLookup = Future<AgentSummary?> Function(int registryId);

/// The escrow refused a `create_child_job` simulation with one of the
/// subcontract errors of ADR-0011 (reserve, depth or cycle). Repeating the
/// same call gives the same answer.
final class SubcontractRejected implements Exception {
  const SubcontractRejected(this.error);

  final EscrowSubcontractError error;

  @override
  String toString() => 'SubcontractRejected: ${error.name} (#${error.code})';
}

/// An unsigned envelope built for a hire that may not be stored yet
/// (`createHire` prepares first and persists hire and preparation together).
final class PreparationDraft {
  const PreparationDraft._({
    required this.purpose,
    required this.signer,
    required this.envelope,
    required this.sequence,
    required this.validUntil,
    this.jobExpiredAt,
    this.rejectReason,
  });

  final SubmissionPurpose purpose;
  final StellarAddress signer;
  final PreparedEnvelope envelope;

  /// The sequence number the envelope uses.
  final int sequence;
  final DateTime validUntil;
  final int? jobExpiredAt;
  final String? rejectReason;
}

/// Prepares the escrow calls a session wallet signs and relays the signed
/// envelopes to the chain (api.md Decision A, "Server relay submission").
///
/// The server never signs. A submit is accepted only when the signed
/// envelope is the prepared one plus the session wallet's signature, and the
/// record is stored before the envelope is sent. Chain outcomes of a send
/// never throw: the record carries them and the tracker finishes the job.
///
/// Every failure the wire contract names is a [Puls3ApiException] with the
/// catalog code. A missing setting is a [HireConfigurationMissing].
final class EscrowRelayService {
  EscrowRelayService({
    required EscrowPreparationStore preparations,
    required ChainSubmissionStore submissions,
    required HireLifecycleStore hires,
    required ChainAccounts accounts,
    required EnvelopeCodec codec,
    required SubmissionLedger sender,
    required LedgerPort agentWallets,
    required AgentSummaryLookup agents,
    required StellarConfig stellar,
    required HireRelayConfig config,
    required EscrowApprovalWindow approvalWindow,
    HiddenAgents hidden = HiddenAgents.none,
    CustodyLookup? custody,
    PublicationLookup unpublished = noStudioAgents,
    DateTime Function()? now,
    String Function()? newPreparationId,
    ChainLog log = ignoreChainLog,
  }) : _preparations = preparations,
       _submissions = submissions,
       _hires = hires,
       _accounts = accounts,
       _codec = codec,
       _sender = sender,
       _agentWallets = agentWallets,
       _agents = agents,
       _stellar = stellar,
       _config = config,
       _approvalWindow = approvalWindow,
       _hidden = hidden,
       _custody = custody,
       _unpublished = unpublished,
       _now = now ?? DateTime.now,
       _newPreparationId = newPreparationId ?? _randomPreparationId,
       _log = log;

  final EscrowPreparationStore _preparations;
  final ChainSubmissionStore _submissions;
  final HireLifecycleStore _hires;
  final ChainAccounts _accounts;
  final EnvelopeCodec _codec;
  final SubmissionLedger _sender;
  final LedgerPort _agentWallets;
  final AgentSummaryLookup _agents;
  final StellarConfig _stellar;
  final HireRelayConfig _config;
  final EscrowApprovalWindow _approvalWindow;
  final HiddenAgents _hidden;
  final CustodyLookup? _custody;
  final PublicationLookup _unpublished;
  final DateTime Function() _now;
  final String Function() _newPreparationId;
  final ChainLog _log;

  int get _nowSeconds => _now().toUtc().millisecondsSinceEpoch ~/ 1000;

  Future<PreparedTransaction> prepareCreateJob(
    StellarAddress wallet,
    int hireId,
  ) => _prepare(wallet, hireId, SubmissionPurpose.createJob);

  /// The unsigned `fund` of an open hire. Refused with
  /// `ApprovalWindowTooShort` while the escrow gives the client less time to
  /// review than [HireRelayConfig.minApprovalWindowSeconds] (#669).
  Future<PreparedTransaction> prepareFund(StellarAddress wallet, int hireId) =>
      _prepare(wallet, hireId, SubmissionPurpose.fund);

  Future<PreparedTransaction> prepareComplete(
    StellarAddress wallet,
    int hireId,
  ) => _prepare(wallet, hireId, SubmissionPurpose.complete);

  Future<PreparedTransaction> prepareReject(
    StellarAddress wallet,
    int hireId,
    String reason,
  ) => _prepare(wallet, hireId, SubmissionPurpose.reject, reason: reason);

  /// The unsigned `claim_refund` of a funded hire past `expired_at`, signed
  /// by its consumer. `claim_refund` is permissionless: this returns the
  /// USDC without `escrowRelaySigningKey` (the tracker's automatic refund is
  /// the same contract call, signed by the relay account).
  Future<PreparedTransaction> prepareClaimRefund(
    StellarAddress wallet,
    int hireId,
  ) => _prepare(wallet, hireId, SubmissionPurpose.claimRefund);

  /// The unsigned `give_feedback` of a completed hire. [call] is built by
  /// the feedback service: the registry contract is not the escrow.
  Future<PreparedTransaction> prepareFeedback(
    StellarAddress wallet,
    int hireId,
    ContractCall call, {
    int? feedbackScore,
  }) => _prepare(
    wallet,
    hireId,
    SubmissionPurpose.giveFeedback,
    call: call,
    feedbackScore: feedbackScore,
  );

  Future<PreparedTransaction> _prepare(
    StellarAddress wallet,
    int hireId,
    SubmissionPurpose purpose, {
    String? reason,
    ContractCall? call,
    int? feedbackScore,
  }) async {
    final hire = await _ownedHire(wallet, hireId);
    if (reason != null && reason.trim().isEmpty) {
      throw _api('InvalidRejectReason');
    }
    if (!_allows(purpose, hire.status)) throw _invalidTransition(hire, purpose);
    // The contract refuses a refund before `expired_at`; check the stored
    // expiry first so the app gets a stable code instead of a simulation
    // failure.
    if (purpose == SubmissionPurpose.claimRefund &&
        _nowSeconds < hire.expiredAt) {
      throw _invalidTransition(hire, purpose);
    }
    final records = await _submissions.listByHire(hire.id);
    if (records.any((r) => r.state == SubmissionState.submitted)) {
      throw _api('SubmissionInProgress');
    }
    // A transaction whose outcome nobody can prove may have moved funds:
    // nothing new is prepared for the hire until someone resolves it.
    if (records.any(_outcomeUnknown)) throw _api('OutcomeUnknown');
    if (purpose == SubmissionPurpose.fund && records.any(_fundReachedChain)) {
      throw _api('PaymentAlreadySubmitted');
    }
    if ((purpose == SubmissionPurpose.createJob ||
            purpose == SubmissionPurpose.fund) &&
        _hidden.contains(hire.agentId)) {
      throw AgentUnavailable(agentId: hire.agentId);
    }

    final PreparationDraft draft;
    switch (purpose) {
      case SubmissionPurpose.createJob:
        final provider = await _providerOf(hire.agentId);
        await _requireDeliverable(hire.agentId, provider);
        draft = await draftCreateJob(
          wallet: wallet,
          provider: provider,
          agentId: hire.agentId,
          price: hire.price,
          expiredAt: _nowSeconds + _config.jobDurationSeconds,
        );
      case SubmissionPurpose.giveFeedback:
        final feedbackCall = call!;
        draft = await _draft(
          wallet: wallet,
          purpose: purpose,
          function: feedbackCall.function,
          args: feedbackCall.args,
          contract: feedbackCall.contract,
        );
      case SubmissionPurpose.claimRefund:
        final jobId = hire.jobId ?? (throw _invalidTransition(hire, purpose));
        draft = await _draft(
          wallet: wallet,
          purpose: purpose,
          function: 'claim_refund',
          args: [ScArg.u64(jobId)],
        );
      default:
        if (purpose == SubmissionPurpose.fund && _custody != null) {
          final provider = await _providerOf(hire.agentId);
          await _requireDeliverable(hire.agentId, provider);
        }
        if (purpose == SubmissionPurpose.fund) await _requireReviewTime();
        draft = await _draft(
          wallet: wallet,
          purpose: purpose,
          function: _functionOf(hire, purpose),
          args: _jobArgs(hire, wallet, purpose, reason),
          rejectReason: reason,
        );
    }
    final stored = await _preparations.inTransaction((transaction) async {
      await _preparations.supersedeCurrent(hire.id, transaction: transaction);
      return _preparations.insert(
        newPreparation(draft, hire.id, feedbackScore: feedbackScore),
        transaction: transaction,
      );
    });
    return preparedOf(stored);
  }

  /// Builds the first `create_job` of a hire that is not stored yet.
  ///
  /// Nothing is persisted: the caller stores the draft with [newPreparation]
  /// in the transaction that inserts the hire.
  Future<PreparationDraft> draftCreateJob({
    required StellarAddress wallet,
    required StellarAddress provider,
    required int agentId,
    required int price,
    required int expiredAt,
  }) => _draft(
    wallet: wallet,
    purpose: SubmissionPurpose.createJob,
    function: SubmissionPurpose.createJob.contractFunction,
    args: [
      ScArg.address(wallet),
      ScArg.address(provider),
      ScArg.address(wallet),
      ScArg.u64(expiredAt),
      // The description is not part of the contract with the app (P5).
      const ScArg.string(''),
      const ScArg.voidValue(),
      ScArg.u32(agentId),
      ScArg.address(_stellar.usdcSac),
      ScArg.i128(price),
    ],
    jobExpiredAt: expiredAt,
  );

  /// Builds the `create_child_job` that the parent's provider
  /// [parentProvider] (agent A's custodied wallet) signs to draw a child job
  /// for [provider] from the reserve of [parentJobId] (ADR-0011 D2).
  ///
  /// Nothing is persisted and nothing is signed: the subcontract executor
  /// signs through custody and records the submission. The simulation is
  /// read raw, so a reserve, depth or cycle refusal is a
  /// [SubcontractRejected] and any other contract refusal stays a
  /// [LedgerContractError]. [reserve] is the child's own sub-reserve; the
  /// server passes 0 until depth 2 is enabled (D5).
  Future<PreparationDraft> draftCreateChildJob({
    required StellarAddress parentProvider,
    required int parentJobId,
    required StellarAddress provider,
    required StellarAddress evaluator,
    required int expiredAt,
    required int agentId,
    required int budget,
    int reserve = 0,
  }) async {
    try {
      return await _draft(
        wallet: parentProvider,
        purpose: SubmissionPurpose.createChildJob,
        function: SubmissionPurpose.createChildJob.contractFunction,
        args: [
          ScArg.address(parentProvider),
          ScArg.u64(parentJobId),
          ScArg.address(provider),
          ScArg.address(evaluator),
          ScArg.u64(expiredAt),
          // The subtask stays off-chain, like the create_job description.
          const ScArg.string(''),
          ScArg.u32(agentId),
          ScArg.i128(budget),
          ScArg.i128(reserve),
        ],
        jobExpiredAt: expiredAt,
        rawSimulation: true,
      );
    } on LedgerContractError catch (e) {
      final refused = EscrowSubcontractError.of(e);
      if (refused != null) throw SubcontractRejected(refused);
      rethrow;
    }
  }

  /// The row to store for [draft] once its [hireId] is known.
  NewPreparation newPreparation(
    PreparationDraft draft,
    int hireId, {
    int? feedbackScore,
  }) => NewPreparation(
    preparationId: _newPreparationId(),
    hireId: hireId,
    purpose: draft.purpose,
    signer: draft.signer.value,
    unsignedEnvelopeXdr: draft.envelope.envelopeXdr,
    transactionHash: draft.envelope.hashHex,
    sequence: draft.sequence,
    validUntil: draft.validUntil,
    jobExpiredAt: draft.jobExpiredAt,
    rejectReason: draft.rejectReason,
    feedbackScore: feedbackScore,
  );

  /// The wire form of a stored preparation.
  PreparedTransaction preparedOf(StoredPreparation stored) =>
      PreparedTransaction(
        preparationId: stored.preparationId,
        purpose: stored.purpose.wireName,
        signer: stored.signer,
        networkPassphrase: _stellar.networkPassphrase,
        unsignedTransactionXdr: stored.unsignedEnvelopeXdr,
        transaction: stored.transactionHash,
        expiresAt: stored.validUntil,
      );

  /// The `create_job` preparation `createHire` returns for an existing
  /// hire: the current one while unused and unexpired, a fresh one
  /// otherwise, and `null` once the call was submitted or confirmed.
  Future<PreparedTransaction?> currentCreateJob(
    HireRow hire,
    StellarAddress wallet,
  ) async {
    final records = await _submissions.listByHire(hire.id);
    final underway = records.any(
      (r) =>
          r.purpose == SubmissionPurpose.createJob &&
          r.state != SubmissionState.failed,
    );
    if (underway || hire.status != null) return null;
    final current = await _preparations.findCurrent(hire.id);
    if (current != null &&
        current.purpose == SubmissionPurpose.createJob &&
        current.submittedAt == null &&
        _now().toUtc().isBefore(current.validUntil)) {
      return preparedOf(current);
    }
    return prepareCreateJob(wallet, hire.id);
  }

  Future<HireDetail> submitEscrowCall(
    StellarAddress wallet,
    int hireId,
    String preparationId,
    String signedTransactionXdr,
  ) async {
    final hire = await _ownedHire(wallet, hireId);
    final prepared = await _preparations.findByPreparationId(preparationId);
    if (prepared == null ||
        prepared.hireId != hire.id ||
        prepared.signer != wallet.value) {
      throw _api('PreparationNotFound');
    }
    if (prepared.supersededAt != null) throw _expired('superseded');
    if (!_now().toUtc().isBefore(prepared.validUntil)) {
      throw _expired('timeBounds');
    }

    final signed = _verify(prepared, wallet, signedTransactionXdr);

    final existing = await _submissions.findByPreparation(preparationId);
    if (existing != null) return _detail(hire, existing, await _agentOf(hire));
    if (!_allows(prepared.purpose, hire.status)) {
      throw _invalidTransition(hire, prepared.purpose);
    }

    // `HireDetail.agent` is required, so the catalog is read before anything
    // is stored or sent: once the envelope is on its way the answer must not
    // depend on a read that can fail.
    final agent = await _agentOf(hire);
    final StoredSubmission? stored;
    try {
      stored = await _preparations.inTransaction(
        (transaction) async =>
            await _preparations.claim(preparationId, transaction: transaction)
            ? await _submissions.insertSubmitted(
                purpose: prepared.purpose,
                transactionHash: signed.hashHex,
                signedEnvelopeXdr: signedTransactionXdr,
                validUntil: prepared.validUntil,
                preparationId: preparationId,
                hireId: hire.id,
                transaction: transaction,
              )
            : null,
      );
    } on ChainSubmissionConflict catch (conflict) {
      // The claim rolled back with the failed insert.
      if (conflict.index != ChainSubmissionIndex.preparationId) {
        throw _api('InternalError');
      }
      final winner = await _submissions.findByPreparation(preparationId);
      if (winner == null) throw _api('InternalError');
      return _detail(hire, winner, agent);
    }
    if (stored == null) throw _expired('superseded');
    return _detail(hire, await _send(stored), agent);
  }

  /// Checks [signedXdr] against [prepared] in the order the contract fixes:
  /// well-formed, same body, signed by [wallet].
  SignedEnvelope _verify(
    StoredPreparation prepared,
    StellarAddress wallet,
    String signedXdr,
  ) {
    final SignedEnvelope signed;
    try {
      signed = _codec.parse(signedXdr);
    } on InvalidSignedEnvelope catch (e) {
      throw _api('InvalidSignedEnvelope', {'reason': e.reason.name});
    }
    final expected = _codec.parse(prepared.unsignedEnvelopeXdr).body;
    if (!_sameBytes(expected, signed.body)) {
      throw _api('EnvelopeMismatch', {
        'field':
            _codec.firstDifference(expected, signed.body) ??
            EnvelopeField.other,
      });
    }
    final check = _codec.verify(signed, wallet, signed.hash);
    if (check != SignatureCheck.valid) {
      throw _api('InvalidTransactionSignature', {'reason': check.name});
    }
    return signed;
  }

  /// Sends the stored envelope once and returns the record as it is after.
  Future<StoredSubmission> _send(StoredSubmission record) async {
    try {
      final result = await _sender.resend(
        record.signedEnvelopeXdr,
        record.transactionHash,
      );
      switch (result.status) {
        case SendTransactionStatus.pending || SendTransactionStatus.duplicate:
          await _submissions.recordSend(record.id, _now());
        case SendTransactionStatus.tryAgainLater:
          break;
        case SendTransactionStatus.error:
          _log(
            ChainLogLevel.warning,
            'The node refused submission ${record.id}: ${result.errorResultXdr}',
          );
          await _reject(record);
      }
    } on RpcRequestRejected catch (e) {
      _log(
        ChainLogLevel.warning,
        'The node rejected the envelope of submission ${record.id}: $e',
      );
      await _reject(record);
    } on LedgerException catch (e) {
      _log(
        ChainLogLevel.warning,
        'Submission ${record.id} stays submitted, the node is unreachable: $e',
      );
    }
    return (await _submissions.findByPreparation(record.preparationId!)) ??
        record;
  }

  Future<void> _reject(StoredSubmission record) => _submissions.markFailed(
    record.id,
    SubmissionOutcomeCode.submissionRejected,
  );

  /// Refuses to prepare a payment while the escrow's approval window is
  /// shorter than the configured minimum.
  ///
  /// `fund` snapshots the window and takes no minimum from the client, so it
  /// is read from the escrow each time. A change that lands after this read
  /// and before the `fund` confirms is not caught: that needs the contract.
  Future<void> _requireReviewTime() async {
    final minimum = _config.minApprovalWindowSeconds;
    final int window;
    try {
      window = await _approvalWindow();
    } on LedgerException {
      throw _api('ChainDataUnavailable');
    } on FormatException {
      throw _api('ChainDataUnavailable');
    }
    if (window < minimum) {
      throw _api('ApprovalWindowTooShort', {
        'windowSeconds': '$window',
        'minimumSeconds': '$minimum',
      });
    }
  }

  /// The catalog entry of the hire's agent.
  Future<AgentSummary> _agentOf(HireRow hire) async {
    try {
      return await _agents(hire.agentId) ??
          (throw _api('ChainDataUnavailable'));
    } on LedgerException {
      throw _api('ChainDataUnavailable');
    } on AgentCatalogUnavailable {
      throw _api('ChainDataUnavailable');
    }
  }

  HireDetail _detail(
    HireRow hire,
    StoredSubmission record,
    AgentSummary agent,
  ) {
    final jobId = hire.jobId;
    return HireDetail(
      hire: hire.toProtocol(),
      agent: agent,
      input: hire.input ?? '',
      jobId: jobId,
      expiresAt: jobId == null
          ? null
          : DateTime.fromMillisecondsSinceEpoch(
              hire.expiredAt * 1000,
              isUtc: true,
            ),
      escrowSubmission: record.toProtocol(),
    );
  }

  Future<PreparationDraft> _draft({
    required StellarAddress wallet,
    required SubmissionPurpose purpose,
    required String function,
    required List<ScArg> args,
    StellarAddress? contract,
    int? jobExpiredAt,
    String? rejectReason,
    bool rawSimulation = false,
  }) async {
    // Both settings are read before the chain is, so a missing one fails
    // before anything is read or stored.
    final validitySeconds = _config.preparationValiditySeconds;
    final inclusionFee = _config.inclusionFeeStroops;
    final accountSequence = await _accounts.sequenceOf(wallet);
    final validUntil = _nowSeconds + validitySeconds;
    final spec = EnvelopeSpec(
      source: wallet,
      accountSequence: accountSequence,
      contract: contract ?? _stellar.escrow,
      function: function,
      args: args,
      inclusionFee: inclusionFee,
      validUntil: validUntil,
    );
    final SimulationData simulation;
    // A `fund` is read raw too: the caller must learn that the amount is above
    // the maximum per job, which no retry fixes.
    final readRaw = rawSimulation || purpose == SubmissionPurpose.fund;
    try {
      simulation = readRaw
          ? await _accounts.simulateRaw(spec)
          : await _accounts.simulate(spec);
    } on LedgerContractError catch (e) {
      if (rawSimulation) rethrow;
      if (purpose == SubmissionPurpose.fund &&
          e.code == jobAmountAboveMaxCode) {
        // The transport names it, so the consumer is not told to retry.
        throw _api('JobAmountAboveMax');
      }
      throw chainUnavailable();
    } on LedgerException {
      // A wallet-signed prepare reports an unreadable or rejected simulation
      // as ChainUnavailable, as before. Only the server-signed submit sender
      // acts on a deterministic contract code (#262).
      throw chainUnavailable();
    }
    final PreparedEnvelope envelope;
    try {
      envelope = _codec.build(spec, simulation);
    } on UnsupportedAuthorization {
      throw _api('InternalError');
    }
    return PreparationDraft._(
      purpose: purpose,
      signer: wallet,
      envelope: envelope,
      sequence: accountSequence + 1,
      validUntil: DateTime.fromMillisecondsSinceEpoch(
        validUntil * 1000,
        isUtc: true,
      ),
      jobExpiredAt: jobExpiredAt,
      rejectReason: rejectReason,
    );
  }

  /// The contract function of [purpose] on the job of [hire]: a `fund` of a
  /// hire with a subcontract reserve calls `fund_with_reserve` (ADR-0011 D1).
  static String _functionOf(HireRow hire, SubmissionPurpose purpose) =>
      purpose == SubmissionPurpose.fund && hire.subcontractReserve > 0
      ? fundWithReserveFunction
      : purpose.contractFunction;

  /// The arguments of the calls on an existing job.
  List<ScArg> _jobArgs(
    HireRow hire,
    StellarAddress wallet,
    SubmissionPurpose purpose,
    String? reason,
  ) {
    final jobId = hire.jobId ?? (throw _invalidTransition(hire, purpose));
    final fund = purpose == SubmissionPurpose.fund;
    return [
      ScArg.address(wallet),
      ScArg.u64(jobId),
      switch (purpose) {
        SubmissionPurpose.fund => ScArg.i128(hire.price),
        SubmissionPurpose.complete => ScArg.bytes32(Uint8List(32)),
        _ => ScArg.bytes32(
          Uint8List.fromList(sha256.convert(utf8.encode(reason!)).bytes),
        ),
      },
      // fund_with_reserve(caller, job_id, expected_budget, reserve,
      // max_fee_bps): the reserve sits before the fee bound.
      if (fund && hire.subcontractReserve > 0)
        ScArg.i128(hire.subcontractReserve),
      if (fund) ScArg.u32(_config.platformFeeBps),
    ];
  }

  Future<StellarAddress> _providerOf(int agentId) async {
    try {
      return await _agentWallets.agentWallet(AgentId(agentId)) ??
          (throw AgentUnavailable(agentId: agentId));
    } on LedgerException {
      throw chainUnavailable();
    }
  }

  Future<void> _requireDeliverable(int agentId, StellarAddress provider) async {
    final custody = _custody;
    if (custody == null) return;
    final deliverable = await isDeliverable(
      registryId: agentId,
      wallet: provider.value,
      custody: custody,
      unpublished: _unpublished,
    );
    if (!deliverable) throw AgentCannotDeliver(agentId: agentId);
  }

  Future<HireRow> _ownedHire(StellarAddress wallet, int hireId) async {
    if (hireId < 1) throw _api('InvalidHireId');
    final hire = await _hires.findHire(hireId);
    if (hire == null) throw _api('HireNotFound');
    if (hire.consumer != wallet.value) throw _api('HireNotOwned');
    return hire;
  }

  /// Whether a hire with [status] may take the call of [purpose] (api.md,
  /// "Hire escrow states").
  static bool _allows(SubmissionPurpose purpose, HireStatus? status) =>
      switch (purpose) {
        SubmissionPurpose.createJob => status == null,
        SubmissionPurpose.fund => status == HireStatus.open,
        SubmissionPurpose.complete => status == HireStatus.submitted,
        SubmissionPurpose.giveFeedback => status == HireStatus.completed,
        SubmissionPurpose.reject =>
          status == HireStatus.open ||
              status == HireStatus.funded ||
              status == HireStatus.submitted,
        SubmissionPurpose.claimRefund => status == HireStatus.funded,
        _ => false,
      };

  static bool _outcomeUnknown(StoredSubmission record) =>
      record.state == SubmissionState.failed &&
      record.errorCode == SubmissionOutcomeCode.outcomeUnknown;

  /// A `fund` that succeeded on chain although the hire could not be bound
  /// to it: funds moved, so no new funding is prepared.
  static bool _fundReachedChain(StoredSubmission record) =>
      record.purpose == SubmissionPurpose.fund &&
      record.state == SubmissionState.failed &&
      (record.errorCode == SubmissionOutcomeCode.jobMismatch ||
          record.errorCode == SubmissionOutcomeCode.jobEvidenceUnavailable);

  static Puls3ApiException _invalidTransition(
    HireRow hire,
    SubmissionPurpose purpose,
  ) => _api('InvalidHireTransition', {
    if (hire.status case final status?) 'status': status.name,
    'purpose': purpose.wireName,
  });

  static Puls3ApiException _expired(String reason) =>
      _api('PreparationExpired', {'reason': reason});

  static Puls3ApiException _api(String code, [Map<String, String>? details]) =>
      Puls3ApiException(code: code, details: details);

  static bool _sameBytes(Uint8List a, Uint8List b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}

String _randomPreparationId() {
  final random = Random.secure();
  return List.generate(
    16,
    (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0'),
  ).join();
}
