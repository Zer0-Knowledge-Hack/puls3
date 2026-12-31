import 'package:meta/meta.dart';
import 'package:puls3_domain/puls3_domain.dart' hide Hire, Payment;
import 'package:serverpod/serverpod.dart';

import '../generated/protocol.dart';
import '../studio/studio_endpoint.dart';
import 'agent_price_below_minimum.dart';
import 'escrow_relay_service.dart';
import 'hire_services.dart';
import 'session_wallet.dart';

/// Creates hires and relays their escrow calls (api.md, `HireEndpoint`).
///
/// Every method first resolves the caller through [SessionWallet.requireLogin]
/// and only then builds the services, so a caller without a session reaches no
/// store and no chain. Wallet parameters must equal the session wallet
/// (`WalletMismatch`), and ownership of a hire is checked against the session
/// wallet by the services.
///
/// Follow-ups: `InputTooLong` has no documented limit, so the input length is
/// not checked here; `PersistenceUnavailable` is not mapped, so a database
/// failure surfaces as Serverpod's own internal error.
class HireEndpoint extends Endpoint {
  static SessionWallet? _sessionWallet;
  static HireServicesBuilder? _servicesBuilder;
  static HireWiring? _wiring;

  /// A request without an access token is HTTP 401 before the method runs.
  @override
  bool get requireLogin => true;

  static SessionWallet get _wallet =>
      _sessionWallet ?? const WalletSessionWallet();

  /// Replaces the session seam, for tests. `null` restores [WalletSessionWallet].
  @visibleForTesting
  static set sessionWallet(SessionWallet? wallet) => _sessionWallet = wallet;

  /// Replaces how a request's services are built, for tests. `null` restores
  /// the default, which builds them from the `PULS3_*` environment on the
  /// first request that gets past login.
  @visibleForTesting
  static set servicesBuilder(HireServicesBuilder? builder) =>
      _servicesBuilder = builder;

  static HireServices _servicesOn(Session session) {
    final builder = _servicesBuilder;
    if (builder != null) return builder(session);
    return (_wiring ??= HireWiring.fromEnvironment()).servicesOn(session);
  }

  /// The caller's wallet through the session seam, for the other endpoints
  /// of the hire flow that share it.
  static Future<StellarAddress> sessionWalletOf(Session session) =>
      _wallet.requireLogin(session);

  /// The services of a request, for the other endpoints of the hire flow.
  static HireServices servicesOf(Session session) => _servicesOn(session);

  /// Creates the hire of [requestId] for [consumer] and prepares its
  /// `create_job`; repeating the request returns the same hire.
  ///
  /// [subcontractReserve] (USDC stroops) and [allowRelatedParty] are the
  /// consumer's subcontract cap and related-party choice (ADR-0011 D1, D10).
  /// Left out, the hire never subcontracts, so older clients keep working.
  Future<CreateHireResult> createHire(
    Session session,
    int agentId,
    String consumer,
    String input,
    String requestId, {
    int? subcontractReserve,
    bool? allowRelatedParty,
  }) async {
    final wallet = await _wallet.requireLogin(session);
    _requireSameWallet(wallet, consumer);
    // Registry ids are the contract's u32 and start at 0 (#291).
    try {
      AgentId(agentId);
    } on InvalidAgentId {
      throw Puls3ApiException(code: 'InvalidAgentId');
    }
    try {
      return await _servicesOn(session).hires.createHire(
        agentId: agentId,
        consumer: consumer,
        input: input,
        requestId: requestId,
        subcontractReserve: subcontractReserve,
        allowRelatedParty: allowRelatedParty,
      );
    } on AgentUnavailable {
      throw Puls3ApiException(code: 'AgentNotFound');
    } on AgentCannotDeliver {
      throw Puls3ApiException(
        code: 'AgentCannotDeliver',
        message: 'This agent cannot be hired yet.',
      );
    } on AgentPriceBelowMinimum catch (e) {
      throw e.toApiException();
    } on HireRequestInvalid catch (e) {
      throw Puls3ApiException(code: 'InvalidHire', message: e.message);
    } on HireLedgerUnavailable {
      throw Puls3ApiException(code: 'ChainUnavailable');
    }
  }

  /// What the consumer may fund beside the price before hiring [agentId]:
  /// the platform's subcontract reserve ceiling, and the max children and
  /// suggested reserve of the agent's current manifest (ADR-0011 D1, D8).
  /// Read-only public terms, but behind login like every hire method, since
  /// the app reads them on the hire form. A hidden or unknown agent is
  /// `AgentNotFound`, like [createHire].
  Future<HireTerms> getHireTerms(Session session, int agentId) async {
    await _wallet.requireLogin(session);
    try {
      AgentId(agentId);
    } on InvalidAgentId {
      throw Puls3ApiException(code: 'InvalidAgentId');
    }
    try {
      return await _servicesOn(session).hires.hireTerms(agentId);
    } on AgentUnavailable {
      throw Puls3ApiException(code: 'AgentNotFound');
    } on HireLedgerUnavailable {
      throw Puls3ApiException(code: 'ChainUnavailable');
    }
  }

  /// A fresh unsigned `create_job` for a hire that has no job yet.
  Future<PreparedTransaction> prepareCreateJob(Session session, int hireId) =>
      _prepare(
        session,
        (relay, wallet) => relay.prepareCreateJob(wallet, hireId),
      );

  /// The unsigned `fund` of an open hire.
  Future<PreparedTransaction> prepareFund(Session session, int hireId) =>
      _prepare(session, (relay, wallet) => relay.prepareFund(wallet, hireId));

  /// The unsigned `complete` of a submitted hire.
  Future<PreparedTransaction> prepareComplete(Session session, int hireId) =>
      _prepare(
        session,
        (relay, wallet) => relay.prepareComplete(wallet, hireId),
      );

  /// The unsigned `reject` of a hire, with the consumer's [reason].
  Future<PreparedTransaction> prepareReject(
    Session session,
    int hireId,
    String reason,
  ) => _prepare(
    session,
    (relay, wallet) => relay.prepareReject(wallet, hireId, reason),
  );

  /// The unsigned `claim_refund` of a funded hire past `expired_at`, so the
  /// consumer can recover the USDC without the server's relay key.
  Future<PreparedTransaction> prepareClaimRefund(
    Session session,
    int hireId,
  ) => _prepare(
    session,
    (relay, wallet) => relay.prepareClaimRefund(wallet, hireId),
  );

  /// The hire [hireId] as its [consumer] sees it: escrow status, run
  /// progress and result (F6). Read-only, so the app polls it.
  Future<HireDetail> getHire(
    Session session,
    int hireId,
    String consumer,
  ) async {
    final wallet = await _wallet.requireLogin(session);
    _requireSameWallet(wallet, consumer);
    final query =
        _servicesOn(session).query ??
        (throw StateError('HireServices has no query service'));
    return query.getHire(wallet, hireId);
  }

  /// The session wallet's hires, newest first and capped, so the app can
  /// list them (My hires). The consumer is always the session wallet: there
  /// is no wallet parameter to ask for anyone else's. The hires its active
  /// Studio agents made from their own wallets (`hireAgentAs`) are included,
  /// with the paying agent set; ownership is the Studio deploy's owner, the
  /// same rule as `StudioEndpoint.hireAgentAs`.
  Future<List<HireSummary>> listMyHires(Session session) async {
    final wallet = await _wallet.requireLogin(session);
    final query =
        _servicesOn(session).query ??
        (throw StateError('HireServices has no query service'));
    final owned = await StudioEndpoint.deployStoreOf(
      session,
    ).listActiveByOwner(wallet.value);
    return query.listMyHires(
      wallet,
      agents: [
        for (final deploy in owned)
          if (deploy.registryAgentId case final id?)
            (registryId: id, wallet: deploy.agentWallet),
      ],
    );
  }

  /// Verifies the wallet-signed envelope of [preparationId] and relays it.
  Future<HireDetail> submitEscrowCall(
    Session session,
    int hireId,
    String preparationId,
    String signedTransactionXdr,
  ) async {
    final wallet = await _wallet.requireLogin(session);
    return _servicesOn(session).relay.submitEscrowCall(
      wallet,
      hireId,
      preparationId,
      signedTransactionXdr,
    );
  }

  Future<PreparedTransaction> _prepare(
    Session session,
    Future<PreparedTransaction> Function(
      EscrowRelayService relay,
      StellarAddress wallet,
    )
    call,
  ) async {
    final wallet = await _wallet.requireLogin(session);
    try {
      return await call(_servicesOn(session).relay, wallet);
    } on AgentUnavailable {
      throw Puls3ApiException(code: 'AgentNotFound');
    } on AgentCannotDeliver {
      throw Puls3ApiException(
        code: 'AgentCannotDeliver',
        message: 'This agent cannot be hired yet.',
      );
    }
  }

  /// Fails with `InvalidStellarAddress` or `WalletMismatch` unless [address]
  /// is the session [wallet].
  static void _requireSameWallet(StellarAddress wallet, String address) {
    final StellarAddress parsed;
    try {
      parsed = StellarAddress.parse(address);
    } on InvalidStellarAddress {
      throw Puls3ApiException(code: 'InvalidStellarAddress');
    }
    if (parsed != wallet) throw Puls3ApiException(code: 'WalletMismatch');
  }
}
