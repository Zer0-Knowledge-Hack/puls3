import '../domain/puls3_network.dart';
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:puls3_client/puls3_client.dart';

import 'hire_gateway.dart';
import 'hire_receipt_mapping.dart';
import 'wallet_funds.dart';
import 'wallet_session.dart';

/// `client.hire.createHire`.
typedef CreateHireCall =
    Future<CreateHireResult> Function(
      int agentId,
      String consumer,
      String input,
      String requestId, {
      int? subcontractReserve,
      bool? allowRelatedParty,
    });

/// `client.hire.getHireTerms`.
typedef GetHireTermsCall = Future<HireTerms> Function(int agentId);

/// `client.hire.prepareCreateJob`, `prepareFund` or `prepareComplete`.
typedef PrepareEscrowCall = Future<PreparedTransaction> Function(int hireId);

/// `client.hire.prepareReject`.
typedef PrepareRejectCall =
    Future<PreparedTransaction> Function(int hireId, String reason);

/// `client.hire.prepareClaimRefund`.
typedef PrepareClaimRefundCall =
    Future<PreparedTransaction> Function(int hireId);

/// `client.hire.submitEscrowCall`.
typedef SubmitEscrowCall =
    Future<HireDetail> Function(
      int hireId,
      String preparationId,
      String signedTransactionXdr,
    );

/// `client.feedback.prepareFeedback`.
typedef PrepareFeedbackCall =
    Future<PreparedTransaction> Function(int hireId, int score, String comment);

/// `client.feedback.submitFeedback`.
typedef SubmitFeedbackCall =
    Future<HireDetail> Function(
      int hireId,
      String preparationId,
      String signedTransactionXdr,
    );

/// `client.hire.getHire`.
typedef GetHireCall = Future<HireDetail> Function(int hireId, String consumer);

/// `HireEndpoint.listMyHires`: the session wallet's hires.
typedef ListMyHiresCall = Future<List<HireSummary>> Function();

/// [HireGateway] over `HireEndpoint` (api.md, F5-3 to F5-5, F6) and
/// `FeedbackEndpoint` (F7).
///
/// [prepareFund] waits for the `create_job` confirmation by asking again
/// while the server answers that the job is still being created
/// (`InvalidHireTransition` with no status, or `SubmissionInProgress`), up
/// to [confirmationTimeout].
class ServerHireGateway implements HireGateway {
  ServerHireGateway({
    required this._createHire,
    required this._prepareCreateJob,
    required this._prepareFund,
    required this._prepareComplete,
    required this._prepareReject,
    required this._prepareClaimRefund,
    required this._submitEscrowCall,
    required this._getHire,
    required this._prepareFeedback,
    required this._submitFeedback,
    this._listMyHires,
    this._getHireTerms,
    this._session,
    this._readFunds,
    this.callTimeout = const Duration(seconds: 30),
    this.pollInterval = const Duration(seconds: 3),
    this.confirmationTimeout = const Duration(minutes: 2),
  });

  final CreateHireCall _createHire;
  final PrepareEscrowCall _prepareCreateJob;
  final PrepareEscrowCall _prepareFund;
  final PrepareEscrowCall _prepareComplete;
  final PrepareRejectCall _prepareReject;
  final PrepareClaimRefundCall _prepareClaimRefund;
  final SubmitEscrowCall _submitEscrowCall;
  final GetHireCall _getHire;
  final PrepareFeedbackCall _prepareFeedback;
  final SubmitFeedbackCall _submitFeedback;

  /// Lists the session wallet's hires. Without it, My hires reports the
  /// server as unavailable.
  final ListMyHiresCall? _listMyHires;

  /// Reads the subcontract terms of an agent (#334). Without it, no reserve
  /// is offered.
  final GetHireTermsCall? _getHireTerms;

  /// The wallet session (#136). Without it, the server is called with no
  /// session and answers `NotAuthenticated`.
  final WalletSession? _session;

  /// Reads the consumer's USDC before any signature (api.md F5-2). Without
  /// it, the server's simulation of the `fund` is the only check.
  final ReadWalletFunds? _readFunds;

  /// Upper bound for one server call.
  final Duration callTimeout;

  /// Pause between two checks while the `create_job` confirms.
  final Duration pollInterval;

  /// Upper bound for the `create_job` confirmation.
  final Duration confirmationTimeout;

  @override
  bool get isDemo => false;

  @override
  Future<void> ensureSignedIn(String wallet, ChallengeSigner sign) async {
    final session = _session;
    if (session == null) return;
    await _call(() => session.ensureSignedIn(wallet, sign));
  }

  @override
  Future<void> forgetSession() async => _session?.forget();

  @override
  Future<void> checkFunds(String consumer, int priceUsdcStroops) async {
    final readFunds = _readFunds;
    if (readFunds == null) return;
    final WalletFunds funds;
    try {
      funds = await readFunds(consumer).timeout(callTimeout);
    } on Object catch (e) {
      // An unreadable balance never blocks a payment: the server simulates
      // the `fund` before anything is signed.
      debugPrint('Wallet funds not checked: ${e.runtimeType}');
      return;
    }
    requireFunds(funds, priceUsdcStroops);
  }

  @override
  Future<HireStart> createHire({
    required int agentId,
    required String consumer,
    required String input,
    required String requestId,
    int subcontractReserve = 0,
    bool allowRelatedParty = true,
  }) async {
    // A plain hire sends no subcontract terms, so the server keeps its
    // defaults (no reserve, related party allowed), exactly as before #334.
    final reserved = subcontractReserve > 0;
    final result = await _call(
      () => _createHire(
        agentId,
        consumer,
        input,
        requestId,
        subcontractReserve: reserved ? subcontractReserve : null,
        allowRelatedParty: reserved ? allowRelatedParty : null,
      ),
    );
    final prepared = result.preparedCreateJob;
    return HireStart(
      hireId: result.hire.id,
      createJob: prepared == null ? null : _preparation(prepared),
    );
  }

  @override
  Future<SubcontractTerms> hireTerms(int agentId) async {
    final read = _getHireTerms;
    if (read == null) return SubcontractTerms.none;
    final terms = await _call(() => read(agentId));
    return SubcontractTerms(
      reserveMaxStroops: terms.reserveMaxStroops,
      maxChildren: terms.maxChildren,
      suggestedReserveStroops: terms.suggestedReserveStroops,
      approvalWindow: switch (terms.approvalWindowSeconds) {
        final seconds? when seconds > 0 => Duration(seconds: seconds),
        _ => null,
      },
    );
  }

  @override
  Future<EscrowPreparation> prepareCreateJob(int hireId) async => _preparation(
    await _call(() => _prepareCreateJob(hireId), createJob: true),
  );

  @override
  Future<EscrowPreparation> prepareFund(int hireId) async {
    final deadline = DateTime.now().add(confirmationTimeout);
    while (true) {
      try {
        return _preparation(
          await _call(() => _prepareFund(hireId), fund: true),
        );
      } on _JobNotReady {
        if (DateTime.now().isAfter(deadline)) {
          throw const HireBackendUnavailable(
            'The escrow job is taking longer than usual to confirm. '
            'Try again in a moment.',
          );
        }
        await Future<void>.delayed(pollInterval);
      }
    }
  }

  @override
  Future<EscrowPreparation> prepareComplete(int hireId) async =>
      _preparation(await _call(() => _prepareComplete(hireId)));

  @override
  Future<EscrowPreparation> prepareReject(int hireId, String reason) async =>
      _preparation(await _call(() => _prepareReject(hireId, reason)));

  @override
  Future<EscrowPreparation> prepareClaimRefund(int hireId) async =>
      _preparation(await _call(() => _prepareClaimRefund(hireId)));

  @override
  Future<EscrowPreparation> prepareFeedback(
    int hireId,
    int score,
    String comment,
  ) async => _preparation(
    await _call(
      () => _prepareFeedback(hireId, score, comment),
      feedback: true,
    ),
  );

  @override
  Future<EscrowSubmission> submitFeedback(
    int hireId,
    EscrowPreparation preparation,
    String signedTransaction,
  ) async {
    final detail = await _call(
      () => _submitFeedback(
        hireId,
        preparation.preparationId,
        signedTransaction,
      ),
      feedback: true,
    );
    final submission = detail.feedbackSubmission;
    if (submission == null) {
      throw const HireBackendUnavailable(
        'The server did not report the rating.',
      );
    }
    if (submission.state == 'failed') {
      throw _outcome(submission.errorCode);
    }
    final transaction = submission.transaction;
    if (transaction == null) {
      throw const HireBackendUnavailable(
        'The server did not report the rating transaction.',
      );
    }
    return EscrowSubmission(
      transactionHash: transaction,
      state: submission.state,
      explorerUrl: submission.explorerUrl,
    );
  }

  @override
  Future<EscrowSubmission> submit(
    int hireId,
    EscrowPreparation preparation,
    String signedTransaction,
  ) async {
    final detail = await _call(
      () => _submitEscrowCall(
        hireId,
        preparation.preparationId,
        signedTransaction,
      ),
    );
    final submission = detail.escrowSubmission;
    if (submission == null) {
      throw const HireBackendUnavailable(
        'The server did not report the submission.',
      );
    }
    if (submission.state == 'failed') {
      throw _outcome(submission.errorCode);
    }
    final transaction = submission.transaction;
    if (transaction == null) {
      throw const HireBackendUnavailable(
        'The server did not report the transaction.',
      );
    }
    return EscrowSubmission(
      transactionHash: transaction,
      state: submission.state,
      explorerUrl: submission.explorerUrl ?? detail.paymentExplorerUrl,
    );
  }

  @override
  Future<List<HireSummaryItem>> listMyHires(String consumer) async {
    final list = _listMyHires;
    if (list == null) {
      throw const HireBackendUnavailable('Your hires cannot be listed yet.');
    }
    final hires = await _call(list);
    return [
      for (final hire in hires)
        HireSummaryItem(
          hireId: hire.id,
          agentName: hire.agentName,
          inputPreview: hire.inputPreview,
          priceUsdcStroops: hire.priceUsdcStroops,
          status: hire.status,
          approvalDeadline: hire.approvalDeadline,
          needsAction: hire.needsAction,
          paidByAgentId: hire.paidByAgentId,
          paidByAgentName: hire.paidByAgentName,
        ),
    ];
  }

  @override
  Future<HireProgress> getHire(int hireId, String consumer) async {
    final detail = await _call(() => _getHire(hireId, consumer));
    final hire = detail.hire;
    // The latest submission is the `fund` until the agent submits, so it
    // also carries the payment link when the hire has no payment yet.
    final latest = detail.escrowSubmission;
    final latestFund = latest != null && latest.purpose == 'fund'
        ? latest
        : null;
    // A `fund` that failed without moving funds is not a payment.
    final fundFailed =
        hire.paymentTransaction == null &&
        latestFund != null &&
        latestFund.state == 'failed' &&
        _fundNeverMovedFunds.contains(latestFund.errorCode);
    final fund = fundFailed ? null : latestFund;
    final decision =
        latest != null &&
            (latest.purpose == 'complete' || latest.purpose == 'reject')
        ? latest
        : null;
    final paymentTransaction = hire.paymentTransaction ?? fund?.transaction;
    final feedback = detail.feedbackSubmission;
    return HireProgress(
      hireId: hire.id,
      agentName: detail.agent.name,
      agentRegistryId: detail.agent.registryId,
      agentWallet: detail.agent.wallet,
      jobId: detail.jobId,
      priceUsdcStroops: hire.price,
      input: detail.input,
      status: hire.status,
      runtimeStatus: hire.runtimeStatus,
      failureReason: hire.failureReason,
      rejectedFrom: hire.rejectedFrom,
      result: detail.result,
      paymentTransaction: paymentTransaction,
      fundFailed: fundFailed,
      paymentExplorerUrl:
          detail.paymentExplorerUrl ??
          (fund?.transaction == paymentTransaction ? fund?.explorerUrl : null),
      approvalDeadline: detail.approvalDeadline,
      expiresAt: detail.expiresAt,
      runFinished: detail.runFinished,
      submitErrorCode: detail.submitErrorCode,
      decisionTransaction: decision?.transaction,
      decisionExplorerUrl: decision?.explorerUrl,
      feedbackTransaction: hire.feedbackReference,
      feedbackState: feedback?.state,
      feedbackErrorCode: feedback?.errorCode,
      feedbackScore: detail.feedbackScore,
      feedbackExplorerUrl: feedback?.transaction == hire.feedbackReference
          ? feedback?.explorerUrl
          : null,
      subcontractReserveUsdcStroops: hire.subcontractReserve,
      receipt: hireReceiptEntries(detail.receipt),
    );
  }

  EscrowPreparation _preparation(PreparedTransaction prepared) {
    final xdr = prepared.unsignedTransactionXdr;
    if (xdr == null || xdr.isEmpty) {
      throw const HireRejected('The server sent no transaction to sign.');
    }
    return EscrowPreparation(
      preparationId: prepared.preparationId,
      purpose: prepared.purpose,
      unsignedTransaction: xdr,
    );
  }

  /// Runs one server call and maps its failure to a [HireGatewayException].
  Future<T> _call<T>(
    Future<T> Function() call, {
    bool createJob = false,
    bool fund = false,
    bool feedback = false,
  }) async {
    try {
      return await call().timeout(callTimeout);
    } on Puls3ApiException catch (e) {
      throw _map(e, createJob: createJob, fund: fund, feedback: feedback);
    } on TimeoutException {
      throw const HireBackendUnavailable('The puls3 server did not answer.');
    } on ServerpodClientUnauthorized {
      // The client already tried its one refresh. A 401 here means the
      // stored session is expired or revoked: forget it and ask for a new
      // challenge instead of reporting an unreachable server (#261).
      await _session?.forget();
      throw const HireNotSignedIn();
    } on ServerpodClientException {
      throw const HireBackendUnavailable('The puls3 server did not answer.');
    }
  }

  /// api.md, "Typed error transport" and the `HireEndpoint` rows.
  static Exception _map(
    Puls3ApiException e, {
    bool createJob = false,
    required bool fund,
    required bool feedback,
  }) {
    final reason = e.details?['reason'];
    return switch (e.code) {
      'AuthenticationUnavailable' ||
      'NotAuthenticated' => const HireNotSignedIn(),
      // walletAuth (api.md): the challenge or its signature was refused;
      // a new attempt asks for a fresh challenge.
      'ChallengeNotFound' ||
      'ChallengeExpired' ||
      'ChallengeConsumed' ||
      'InvalidWalletSignature' => const HireSignInFailed(),
      'ChallengeRateLimited' => const HireBackendUnavailable(
        'Too many sign-in attempts. Wait a minute, then try again.',
      ),
      // F7: the rating's own rules (FeedbackEndpoint, api.md).
      'HireNotOwned' when feedback => const HireWrongWallet(),
      'HireAlreadyRated' => const HireAlreadyRated(),
      'HireNotCompleted' => const HireNotRatable(),
      'FeedbackFromAgentOwner' => const HireOwnerCannotRate(),
      'InvalidFeedback' => const HireInvalidRating(),
      // The relay refuses a new give_feedback while an earlier one is in
      // flight, or while one has an unknown outcome (api.md, Feedback).
      'SubmissionInProgress' when feedback => const HireRatingInProgress(),
      'OutcomeUnknown' when feedback => const HireRatingOutcomeUnknown(),
      'InvalidHireId' ||
      'HireNotFound' ||
      'HireNotOwned' => const HireNotFound(),
      'AgentNotFound' || 'AgentInactive' => const HireAgentUnavailable(
        'This agent is not accepting hires.',
      ),
      'AgentCannotDeliver' => const HireAgentCannotDeliver(),
      'PriceBelowMinimum' => const HirePriceBelowMinimum(),
      'JobAmountAboveMax' => const HireAmountAboveMaximum(),
      'PreparationExpired' => const HirePreparationExpired(),
      'PaymentAlreadySubmitted' => const HirePaymentAlreadySubmitted(),
      'ApprovalWindowTooShort' => const HireApprovalWindowTooShort(),
      'ChainUnavailable' when fund && reason == 'simulationFailed' =>
        HirePaymentNotPrepared(),
      // The create_job is still confirming (no status yet, or its
      // submission in flight): prepareFund asks again.
      'InvalidHireTransition' when fund && e.details?['status'] == null =>
        const _JobNotReady(),
      'SubmissionInProgress' when fund => const _JobNotReady(),
      'SubmissionInProgress' when createJob => const HireCreateJobPending(),
      // The create_job confirmed before this retry: go on to fund.
      'InvalidHireTransition'
          when createJob && e.details?['status'] == 'open' =>
        const HireCreateJobPending(),
      // A resumed hire that is already paid: never prepare a second fund.
      'InvalidHireTransition'
          when fund &&
              const {
                'funded',
                'submitted',
                'completed',
              }.contains(e.details?['status']) =>
        const HirePaymentAlreadySubmitted(),
      'InvalidHireTransition'
          when const {'rejected', 'expired'}.contains(e.details?['status']) =>
        const HireClosed(),
      // The server no longer has this preparation: prepare it again.
      'PreparationNotFound' => const HireSubmissionFailed(
        'The prepared transaction is no longer available. Try again to '
        'prepare a new one.',
      ),
      'ChainUnavailable' ||
      'ChainDataUnavailable' ||
      'PersistenceUnavailable' => HireBackendUnavailable(
        '${activeNetwork.name} could not be reached. Try again in a moment.',
      ),
      _ => HireRejected(e.message ?? 'The server refused this hire.'),
    };
  }

  /// The only failures that prove a `fund` moved nothing. Any other code
  /// keeps the payment, so a new code never reopens it by default.
  static const _fundNeverMovedFunds = {
    'TransactionFailed',
    'SubmissionRejected',
    'PreparationExpired',
  };

  /// A submission the server tracked and marked `failed`.
  static HireGatewayException _outcome(String? code) => switch (code) {
    'PreparationExpired' => const HirePreparationExpired(),
    // Final failures of this preparation: the retry prepares a new one.
    'SubmissionRejected' || 'TransactionFailed' => HireSubmissionFailed(
      'The network rejected the transaction ($code). Try again to prepare '
      'a new one.',
    ),
    // The fund transaction succeeded but does not match this hire: the
    // funds moved and stay in the escrow (api.md F5-5).
    'JobMismatch' || 'JobEvidenceUnavailable' => const HireRejected(
      'The payment does not match this hire. The funds stay in the escrow '
      'and return to you after the job expires.',
    ),
    _ => HireRejected(
      'The network rejected the transaction'
      '${code == null ? '' : ' ($code)'}.',
    ),
  };
}

/// The `create_job` is not confirmed yet.
final class _JobNotReady implements Exception {
  const _JobNotReady();
}
