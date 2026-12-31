/// What the app expects a server-prepared transaction to do. The screen that
/// asks for a signature builds it from what the user saw, and the wallet
/// adapter signs only a transaction that does exactly that.
///
/// The TypeScript SDK has the same rules (`Expectation` in `guard.ts`).
sealed class ExpectedCall {
  const ExpectedCall();
}

/// The harmless envelope of the demo gateways (`demoEnvelope`).
final class DemoCall extends ExpectedCall {
  const DemoCall();
}

/// `create_job` on the escrow: a job for [agentId], judged by the signer.
final class CreateJobCall extends ExpectedCall {
  const CreateJobCall({required this.agentId, required this.priceUsdcStroops});

  final int agentId;

  /// The price shown to the user: the job budget must be exactly this.
  final int priceUsdcStroops;
}

/// `fund` or `fund_with_reserve` on the escrow: pays exactly the price and
/// the reserve shown to the user into their job with [agentId].
final class FundCall extends ExpectedCall {
  const FundCall({
    required this.jobId,
    required this.agentId,
    required this.priceUsdcStroops,
    this.reserveUsdcStroops = 0,
  });

  /// The escrow job of the hire.
  final int jobId;
  final int agentId;
  final int priceUsdcStroops;

  /// The subcontract reserve funded beside the price (#334).
  final int reserveUsdcStroops;
}

/// `complete` on the escrow: releases the payment of the user's job, whose
/// delivery must be [result].
final class CompleteJobCall extends ExpectedCall {
  const CompleteJobCall({
    required this.jobId,
    required this.agentId,
    required this.priceUsdcStroops,
    required this.result,
  });

  /// The escrow job of the hire on screen.
  final int jobId;

  /// The result the user reviewed; null, which is refused, without one.
  final String? result;
  final int agentId;
  final int priceUsdcStroops;
}

/// `reject` on the escrow: refunds the user's job with [reason].
final class RejectJobCall extends ExpectedCall {
  const RejectJobCall({
    required this.jobId,
    required this.agentId,
    required this.priceUsdcStroops,
    required this.result,
    required this.reason,
  });

  /// The escrow job of the hire on screen.
  final int jobId;

  /// The result the user reviewed; null when the hire has no delivery, and
  /// then the job must have none either.
  final String? result;
  final int agentId;
  final int priceUsdcStroops;

  /// The reason sent to the server; the call carries its SHA-256.
  final String reason;
}

/// `claim_refund` on the escrow. Anyone may call it and the refund always
/// goes to the job's client, so only the job number is checked.
final class ClaimRefundCall extends ExpectedCall {
  const ClaimRefundCall({required this.jobId});

  /// The escrow job of the hire on screen.
  final int jobId;
}

/// `give_feedback` on the Reputation Registry: [score] for [agentId].
final class GiveFeedbackCall extends ExpectedCall {
  const GiveFeedbackCall({required this.agentId, required this.score});

  final int agentId;
  final int score;
}

/// `register_full` on the Identity Registry with the values of a draft.
final class RegisterAgentCall extends ExpectedCall {
  const RegisterAgentCall({
    required this.catalogId,
    required this.name,
    required this.description,
    required this.skillIds,
    required this.modelId,
    required this.priceUsdcStroops,
  });

  /// `studio-<draft id>`.
  final String catalogId;
  final String name;
  final String description;
  final List<String> skillIds;
  final String modelId;
  final int priceUsdcStroops;
}

/// The two signatures of a version update, in order: the version is signed
/// once the hash is confirmed.
enum ManifestStep { hash, version }

/// `set_metadata` on the Identity Registry: the manifest key of [step] for
/// [agentId], and no other key (a version update).
final class UpdateAgentCall extends ExpectedCall {
  const UpdateAgentCall({
    required this.agentId,
    required this.catalogId,
    required this.step,
  });

  final int agentId;

  /// The `id` metadata [agentId] must have on chain: the draft the user is
  /// deploying. The server chose the number, so it is not trusted alone.
  final String catalogId;
  final ManifestStep step;
}
