import '../domain/agent_draft.dart';

/// Backend side of the agent deploy flow (#27): the register/deploy endpoint
/// of #18, shaped after the API contract in docs/architecture/api.md (F4-4 to
/// F4-8). The server prepares the unsigned registration, the builder's wallet
/// signs it unchanged, and the server submits, tracks and activates it.
///
/// The demo uses `FakeDeployGateway`; a Serverpod implementation replaces it
/// once the endpoint exists, without touching the flow or its widgets.
abstract interface class DeployGateway {
  /// True for a stand-in that registers nothing on Stellar. The UI then
  /// labels the whole flow and its result as a demo (no "live on Stellar",
  /// no explorer link for a made-up hash).
  bool get isDemo;

  /// Validates [draft] and prepares the unsigned `register_full` envelope with
  /// [builder] as its source.
  Future<PreparedDeploy> prepare(AgentDraft draft, {required String builder});

  /// Submits the wallet-signed registration and waits until it is final.
  ///
  /// Throws [DeployTransactionFailed] when the chain rejects it.
  Future<Registration> submitRegistration(
    PreparedDeploy prepared,
    String signedTransaction,
  );

  /// Binds the agent wallet, publishes the registration file and activates
  /// the agent. Returns the agent's payment wallet.
  ///
  /// When [walletAuthorization] returns an entry, the flow signs it with
  /// [WalletPort.signAuthEntry] and calls [submitWalletAuthorization] first.
  /// The demo returns null and signs only the registration.
  Future<String> activate(Registration registration);

  /// What the builder must sign to finish the deploy, or null when this step
  /// needs no second signature.
  Future<WalletStepRequest?> walletAuthorization(Registration registration);

  /// Submits the signed authorization entry. Called only when
  /// [walletAuthorization] returned an entry.
  Future<void> submitWalletAuthorization(
    Registration registration,
    String signedAuthorizationEntry,
  );
}

/// A registration the server prepared and the wallet must sign unchanged,
/// or, when resuming a deploy (#321), the registration the chain already
/// confirmed.
class PreparedDeploy {
  const PreparedDeploy({
    required this.preparationId,
    required this.unsignedTransaction,
    this.updatesAgentId,
  }) : registered = null,
       active = false,
       unchanged = false;

  /// The draft is already registered on chain: the flow skips signing and
  /// registering and resumes at activation. When [active] is true the agent
  /// is already live and activation needs no wallet prompt either.
  const PreparedDeploy.registered(
    Registration this.registered, {
    this.active = false,
    this.unchanged = false,
  }) : preparationId = '',
       unsignedTransaction = '',
       updatesAgentId = null;

  /// Empty when [registered] is set.
  final String preparationId;

  /// Base64 unsigned transaction envelope. Empty when [registered] is set.
  final String unsignedTransaction;

  /// The registry id of the agent when this is a new version of it: the
  /// transaction is then a `set_metadata` and not a `register_full`.
  final int? updatesAgentId;

  /// The confirmed registration of a resumed deploy, or null for a new one.
  final Registration? registered;

  /// The resumed agent is already active: nothing is left to sign.
  final bool active;

  /// The agent already was live with this manifest when the deploy started:
  /// there was nothing to update.
  final bool unchanged;
}

/// The second signature of a deploy: a `set_agent_wallet` authorization entry
/// or, for a version update, the `set_metadata` transaction.
class WalletStepRequest {
  const WalletStepRequest({required this.payload, this.agentWallet});

  /// Base64 authorization entry or transaction envelope.
  final String payload;

  /// The payment wallet the deploy created for the agent. An authorization
  /// entry is only signed when it binds this wallet.
  final String? agentWallet;
}

/// A confirmed on-chain registration.
class Registration {
  const Registration({required this.agentId, required this.transactionHash});

  /// The id the Identity Registry assigned.
  final int agentId;

  /// Lowercase hex hash of the `register_full` transaction.
  final String transactionHash;
}

/// A failure reported by the deploy backend.
sealed class DeployGatewayException implements Exception {
  const DeployGatewayException(this.message);

  /// Safe, user-displayable text.
  final String message;

  @override
  String toString() => '$runtimeType: $message';
}

/// The backend answered with an error for a step (internal error,
/// unavailable dependency). Retrying the same step is safe.
final class DeployBackendError extends DeployGatewayException {
  const DeployBackendError(super.message);
}

/// The backend could not be reached or did not answer in time. Retrying the
/// same step is safe: submissions are idempotent per preparation (#77).
final class DeployConnectionError extends DeployGatewayException {
  const DeployConnectionError(super.message);
}

/// The preparation can no longer be submitted: its time bounds passed or a
/// newer one superseded it (API contract #77, `PreparationExpired`). A retry
/// needs a new preparation.
final class DeployPreparationExpired extends DeployGatewayException {
  const DeployPreparationExpired(super.message);
}

/// The chain rejected the registration. A retry needs a new preparation.
final class DeployTransactionFailed extends DeployGatewayException {
  const DeployTransactionFailed(super.message, {this.transactionHash});

  /// The failed transaction, when it reached the chain.
  final String? transactionHash;
}
