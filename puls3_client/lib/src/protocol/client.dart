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
import 'package:http/http.dart' as _i85jenna;
import 'package:puls3_client/src/protocol/agent/agent_summary.dart'
    as _i78wn19p;
import 'package:puls3_client/src/protocol/auth/cli_session.dart' as _ioc4diwu;
import 'package:puls3_client/src/protocol/auth/cli_session_grant.dart'
    as _ic8jwv5t;
import 'package:puls3_client/src/protocol/auth/wallet_challenge.dart'
    as _ig3t6cu4;
import 'package:puls3_client/src/protocol/create_hire_result.dart' as _iyigzt6l;
import 'package:puls3_client/src/protocol/deploy_session.dart' as _itdvkthf;
import 'package:puls3_client/src/protocol/feedback/feedback_eligibility.dart'
    as _isro3926;
import 'package:puls3_client/src/protocol/greetings/greeting.dart' as _igee0kk1;
import 'package:puls3_client/src/protocol/health/backend_health.dart'
    as _iur07860;
import 'package:puls3_client/src/protocol/hire/hire_summary.dart' as _i295g4r8;
import 'package:puls3_client/src/protocol/hire_detail.dart' as _iytku71p;
import 'package:puls3_client/src/protocol/hire_terms.dart' as _is0bhgg8;
import 'package:puls3_client/src/protocol/prepared_transaction.dart'
    as _iy6q6dct;
import 'package:puls3_client/src/protocol/studio/agent_hire_started.dart'
    as _ibs5cz07;
import 'package:puls3_client/src/protocol/studio/agent_manifest_draft.dart'
    as _itfnkyvu;
import 'package:puls3_client/src/protocol/studio/studio_draft.dart'
    as _ixd6q1kd;
import 'package:puls3_client/src/protocol/studio/test_run_result.dart'
    as _i31e8pql;
import 'package:puls3_client/src/protocol/studio/tool_float.dart' as _ixcxkcj8;
import 'package:serverpod_auth_core_client/serverpod_auth_core_client.dart'
    as _iacc;
import 'package:serverpod_auth_idp_client/serverpod_auth_idp_client.dart'
    as _iaic;
import 'package:serverpod_client/serverpod_client.dart' as _isc;
import 'protocol.dart' as _il2as5qe;

/// Serves the agent catalog from the Postgres index, with an on-chain
/// fallback while the index is empty.
///
/// The endpoint depends only on [CatalogReader]; every chain detail lives in
/// [buildAgentCatalogReader] and the services behind it. When the chain is
/// unreachable and nothing is indexed, `list` and `get` may throw
/// [AgentCatalogUnavailable] through the fallback instead of answering with
/// an empty catalog.
/// {@category Endpoint}
class EndpointAgent extends _isc.EndpointRef {
  EndpointAgent(_isc.EndpointCaller caller) : super(caller);

  @override
  String get name => 'agent';

  /// Every agent in the catalog, ordered by registry id.
  _ida.Future<List<_i78wn19p.AgentSummary>> list() =>
      caller.callServerEndpoint<List<_i78wn19p.AgentSummary>>(
        'agent',
        'list',
        {},
      );

  /// The agent with metadata id [id], or `null` when there is none.
  _ida.Future<_i78wn19p.AgentSummary?> get(String id) =>
      caller.callServerEndpoint<_i78wn19p.AgentSummary?>(
        'agent',
        'get',
        {'id': id},
      );
}

/// CLI sessions for the signed-in wallet (#259, ADR-0007 option A′).
///
/// A program without the app (the `puls3` CLI, the MCP server) cannot sign a
/// SEP-10 challenge. The signed-in app asks this endpoint for a separate
/// session of the same wallet and shows its refresh token once; the program
/// seeds its session with it (`PULS3_REFRESH_TOKEN`).
///
/// Every call acts on the caller's own auth user only: no argument names a
/// wallet or a user. A CLI session is its own refresh token row (method
/// [cliSessionMethod]), so revoking it leaves the app's session working and
/// the reverse. It refreshes for at most [cliSessionLifetime] from its
/// creation (`JwtRefreshEndpoint` enforces it).
/// {@category Endpoint}
class EndpointCliSession extends _isc.EndpointRef {
  EndpointCliSession(_isc.EndpointCaller caller) : super(caller);

  @override
  String get name => 'cliSession';

  /// Creates a CLI session for the caller. If the caller already has
  /// [maxCliSessions] live ones, the oldest is revoked first.
  ///
  /// Only the app's own wallet session may call it: a CLI session, or an
  /// access token whose session was revoked, gets `CliSessionNotAllowed`.
  /// Otherwise a CLI session could mint the next one before its 72 hours
  /// end, and never expire.
  ///
  /// [label] is an optional name for [list], checked by [cliSessionLabelOf]
  /// before anything changes.
  ///
  /// The refresh token in the result is a bearer secret: show it once, do
  /// not store or log it.
  _ida.Future<_ic8jwv5t.CliSessionGrant> create({String? label}) =>
      caller.callServerEndpoint<_ic8jwv5t.CliSessionGrant>(
        'cliSession',
        'create',
        {'label': label},
      );

  /// The caller's live CLI sessions, oldest first. No secret is returned.
  /// A session past its lifetime is not listed (it is deleted).
  _ida.Future<List<_ioc4diwu.CliSession>> list() =>
      caller.callServerEndpoint<List<_ioc4diwu.CliSession>>(
        'cliSession',
        'list',
        {},
      );

  /// Revokes the caller's CLI session [id]. Returns false when the caller
  /// has no CLI session with that id, including the app's own session and
  /// another wallet's: neither can be revoked here.
  _ida.Future<bool> revoke(String id) => caller.callServerEndpoint<bool>(
    'cliSession',
    'revoke',
    {'id': id},
  );

  /// Revokes every CLI session of the caller and returns how many ended. The
  /// app's own session and other wallets' sessions are not touched.
  _ida.Future<int> revokeAll() => caller.callServerEndpoint<int>(
    'cliSession',
    'revokeAll',
    {},
  );
}

/// By extending [RefreshJwtTokensEndpoint], the JWT token refresh endpoint
/// is made available on the server and enables automatic token refresh on the client.
///
/// A CLI session (#259) refreshes for at most [cliSessionLifetime] from its
/// creation: past it, its refresh token is deleted and the refresh fails
/// with [RefreshTokenExpiredException], however recently it was used. The
/// app's sessions keep the core's rules.
/// {@category Endpoint}
class EndpointJwtRefresh extends _iacc.EndpointRefreshJwtTokens {
  EndpointJwtRefresh(_isc.EndpointCaller caller) : super(caller);

  @override
  String get name => 'jwtRefresh';

  /// Creates a new token pair for [refreshToken] and rotates it: the old one
  /// stops working.
  ///
  /// Fails with [RefreshTokenMalformedException], [RefreshTokenNotFoundException]
  /// (unknown or revoked), [RefreshTokenExpiredException] (idle for the core's
  /// refresh lifetime, or a CLI session past [cliSessionLifetime]) or
  /// [RefreshTokenInvalidSecretException] (a reused token: the session is
  /// revoked).
  ///
  /// This endpoint is unauthenticated, meaning the client won't include any
  /// authentication information with the call.
  @override
  _ida.Future<_iacc.AuthSuccess> refreshAccessToken({String? refreshToken}) =>
      caller.callServerEndpoint<_iacc.AuthSuccess>(
        'jwtRefresh',
        'refreshAccessToken',
        {'refreshToken': refreshToken},
        authenticated: false,
      );
}

/// SEP-10 wallet sign-in (`client.walletAuth`).
///
/// Both calls are open so a signed-out client can start, and a client that
/// already holds a session can still challenge a different wallet.
/// {@category Endpoint}
class EndpointWalletAuth extends _isc.EndpointRef {
  EndpointWalletAuth(_isc.EndpointCaller caller) : super(caller);

  @override
  String get name => 'walletAuth';

  /// A single-use challenge for [wallet].
  _ida.Future<_ig3t6cu4.WalletChallenge> createChallenge(String wallet) =>
      caller.callServerEndpoint<_ig3t6cu4.WalletChallenge>(
        'walletAuth',
        'createChallenge',
        {'wallet': wallet},
        authenticated: false,
      );

  /// A session for the wallet that signed [signedChallengeXdr].
  _ida.Future<_iacc.AuthSuccess> verifyChallenge(
    String challengeId,
    String wallet,
    String signedChallengeXdr,
  ) => caller.callServerEndpoint<_iacc.AuthSuccess>(
    'walletAuth',
    'verifyChallenge',
    {
      'challengeId': challengeId,
      'wallet': wallet,
      'signedChallengeXdr': signedChallengeXdr,
    },
    authenticated: false,
  );
}

/// Lets the consumer of a completed hire rate it (api.md, `FeedbackEndpoint`).
///
/// It shares the session and services seams of [HireEndpoint]: every method
/// first resolves the caller through the session wallet and only then builds
/// the services, so a caller without a session reaches no store and no chain.
/// The call is relayed, never signed, by the server; the registry call comes
/// from `ReputationCalls` (`PULS3_STELLAR_REPUTATION_REGISTRY`).
/// {@category Endpoint}
class EndpointFeedback extends _isc.EndpointRef {
  EndpointFeedback(_isc.EndpointCaller caller) : super(caller);

  @override
  String get name => 'feedback';

  /// Whether the caller may rate hire [hireId] and, when not, why. [client]
  /// must be the session wallet.
  _ida.Future<_isro3926.FeedbackEligibility> getFeedbackEligibility(
    int hireId,
    String client,
  ) => caller.callServerEndpoint<_isro3926.FeedbackEligibility>(
    'feedback',
    'getFeedbackEligibility',
    {
      'hireId': hireId,
      'client': client,
    },
  );

  /// The unsigned `give_feedback` of hire [hireId], with [score] and
  /// [comment], for the session wallet to sign.
  _ida.Future<_iy6q6dct.PreparedTransaction> prepareFeedback(
    int hireId,
    int score,
    String comment,
  ) => caller.callServerEndpoint<_iy6q6dct.PreparedTransaction>(
    'feedback',
    'prepareFeedback',
    {
      'hireId': hireId,
      'score': score,
      'comment': comment,
    },
  );

  /// Verifies the wallet-signed envelope of [preparationId] and relays it.
  _ida.Future<_iytku71p.HireDetail> submitFeedback(
    int hireId,
    String preparationId,
    String signedTransactionXdr,
  ) => caller.callServerEndpoint<_iytku71p.HireDetail>(
    'feedback',
    'submitFeedback',
    {
      'hireId': hireId,
      'preparationId': preparationId,
      'signedTransactionXdr': signedTransactionXdr,
    },
  );
}

/// This is an example endpoint that returns a greeting message through
/// its [hello] method.
/// {@category Endpoint}
class EndpointGreeting extends _isc.EndpointRef {
  EndpointGreeting(_isc.EndpointCaller caller) : super(caller);

  @override
  String get name => 'greeting';

  /// Returns a personalized greeting message: "Hello {name}".
  _ida.Future<_igee0kk1.Greeting> hello(String name) =>
      caller.callServerEndpoint<_igee0kk1.Greeting>(
        'greeting',
        'hello',
        {'name': name},
      );
}

/// Reports whether the backend is reachable and which app version it runs.
/// {@category Endpoint}
class EndpointHealth extends _isc.EndpointRef {
  EndpointHealth(_isc.EndpointCaller caller) : super(caller);

  @override
  String get name => 'health';

  /// Returns basic health information without requiring authentication.
  _ida.Future<_iur07860.BackendHealth> check() =>
      caller.callServerEndpoint<_iur07860.BackendHealth>(
        'health',
        'check',
        {},
      );
}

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
/// {@category Endpoint}
class EndpointHire extends _isc.EndpointRef {
  EndpointHire(_isc.EndpointCaller caller) : super(caller);

  @override
  String get name => 'hire';

  /// Creates the hire of [requestId] for [consumer] and prepares its
  /// `create_job`; repeating the request returns the same hire.
  ///
  /// [subcontractReserve] (USDC stroops) and [allowRelatedParty] are the
  /// consumer's subcontract cap and related-party choice (ADR-0011 D1, D10).
  /// Left out, the hire never subcontracts, so older clients keep working.
  _ida.Future<_iyigzt6l.CreateHireResult> createHire(
    int agentId,
    String consumer,
    String input,
    String requestId, {
    int? subcontractReserve,
    bool? allowRelatedParty,
  }) => caller.callServerEndpoint<_iyigzt6l.CreateHireResult>(
    'hire',
    'createHire',
    {
      'agentId': agentId,
      'consumer': consumer,
      'input': input,
      'requestId': requestId,
      'subcontractReserve': subcontractReserve,
      'allowRelatedParty': allowRelatedParty,
    },
  );

  /// What the consumer may fund beside the price before hiring [agentId]:
  /// the platform's subcontract reserve ceiling, and the max children and
  /// suggested reserve of the agent's current manifest (ADR-0011 D1, D8).
  /// Read-only public terms, but behind login like every hire method, since
  /// the app reads them on the hire form. A hidden or unknown agent is
  /// `AgentNotFound`, like [createHire].
  _ida.Future<_is0bhgg8.HireTerms> getHireTerms(int agentId) =>
      caller.callServerEndpoint<_is0bhgg8.HireTerms>(
        'hire',
        'getHireTerms',
        {'agentId': agentId},
      );

  /// A fresh unsigned `create_job` for a hire that has no job yet.
  _ida.Future<_iy6q6dct.PreparedTransaction> prepareCreateJob(int hireId) =>
      caller.callServerEndpoint<_iy6q6dct.PreparedTransaction>(
        'hire',
        'prepareCreateJob',
        {'hireId': hireId},
      );

  /// The unsigned `fund` of an open hire.
  _ida.Future<_iy6q6dct.PreparedTransaction> prepareFund(int hireId) =>
      caller.callServerEndpoint<_iy6q6dct.PreparedTransaction>(
        'hire',
        'prepareFund',
        {'hireId': hireId},
      );

  /// The unsigned `complete` of a submitted hire.
  _ida.Future<_iy6q6dct.PreparedTransaction> prepareComplete(int hireId) =>
      caller.callServerEndpoint<_iy6q6dct.PreparedTransaction>(
        'hire',
        'prepareComplete',
        {'hireId': hireId},
      );

  /// The unsigned `reject` of a hire, with the consumer's [reason].
  _ida.Future<_iy6q6dct.PreparedTransaction> prepareReject(
    int hireId,
    String reason,
  ) => caller.callServerEndpoint<_iy6q6dct.PreparedTransaction>(
    'hire',
    'prepareReject',
    {
      'hireId': hireId,
      'reason': reason,
    },
  );

  /// The unsigned `claim_refund` of a funded hire past `expired_at`, so the
  /// consumer can recover the USDC without the server's relay key.
  _ida.Future<_iy6q6dct.PreparedTransaction> prepareClaimRefund(int hireId) =>
      caller.callServerEndpoint<_iy6q6dct.PreparedTransaction>(
        'hire',
        'prepareClaimRefund',
        {'hireId': hireId},
      );

  /// The hire [hireId] as its [consumer] sees it: escrow status, run
  /// progress and result (F6). Read-only, so the app polls it.
  _ida.Future<_iytku71p.HireDetail> getHire(
    int hireId,
    String consumer,
  ) => caller.callServerEndpoint<_iytku71p.HireDetail>(
    'hire',
    'getHire',
    {
      'hireId': hireId,
      'consumer': consumer,
    },
  );

  /// The session wallet's hires, newest first and capped, so the app can
  /// list them (My hires). The consumer is always the session wallet: there
  /// is no wallet parameter to ask for anyone else's. The hires its active
  /// Studio agents made from their own wallets (`hireAgentAs`) are included,
  /// with the paying agent set; ownership is the Studio deploy's owner, the
  /// same rule as `StudioEndpoint.hireAgentAs`.
  _ida.Future<List<_i295g4r8.HireSummary>> listMyHires() =>
      caller.callServerEndpoint<List<_i295g4r8.HireSummary>>(
        'hire',
        'listMyHires',
        {},
      );

  /// Verifies the wallet-signed envelope of [preparationId] and relays it.
  _ida.Future<_iytku71p.HireDetail> submitEscrowCall(
    int hireId,
    String preparationId,
    String signedTransactionXdr,
  ) => caller.callServerEndpoint<_iytku71p.HireDetail>(
    'hire',
    'submitEscrowCall',
    {
      'hireId': hireId,
      'preparationId': preparationId,
      'signedTransactionXdr': signedTransactionXdr,
    },
  );
}

/// Drafts and test runs for the signed-in builder (api.md, `StudioEndpoint`).
///
/// The owner is the session wallet. A draft's prompt is returned only to
/// that wallet. A test run of a paid provider uses the builder's credential;
/// a free `workers-ai` run uses the platform account (#318). Neither creates
/// a hire. Deploy prepares `register_full` and `set_agent_wallet` for the
/// same wallet to sign.
/// {@category Endpoint}
class EndpointStudio extends _isc.EndpointRef {
  EndpointStudio(_isc.EndpointCaller caller) : super(caller);

  @override
  String get name => 'studio';

  /// Creates a draft, or saves a new revision of [draftId].
  ///
  /// [revision] must be the revision the caller last read, unless
  /// [overwrite] is true ("Keep mine").
  _ida.Future<_ixd6q1kd.StudioDraft> saveDraft(
    _itfnkyvu.AgentManifestDraft draft,
    int? draftId,
    int? revision,
    bool? overwrite,
  ) => caller.callServerEndpoint<_ixd6q1kd.StudioDraft>(
    'studio',
    'saveDraft',
    {
      'draft': draft,
      'draftId': draftId,
      'revision': revision,
      'overwrite': overwrite,
    },
  );

  /// One of the caller's drafts.
  _ida.Future<_ixd6q1kd.StudioDraft> getDraft(int draftId) =>
      caller.callServerEndpoint<_ixd6q1kd.StudioDraft>(
        'studio',
        'getDraft',
        {'draftId': draftId},
      );

  /// The caller's drafts, oldest id first. Other wallets' prompts are absent.
  _ida.Future<List<_ixd6q1kd.StudioDraft>> listDrafts() =>
      caller.callServerEndpoint<List<_ixd6q1kd.StudioDraft>>(
        'studio',
        'listDrafts',
        {},
      );

  /// The platform fee in basis points (300 is 3%), so the Studio shows what
  /// the builder receives before publishing a price (ADR-0019 D5). `null` when
  /// this server has no readable `PULS3_PLATFORM_FEE_BPS`: the app then shows
  /// no fee instead of a wrong one. Public, like the contract's `fee_bps`.
  _ida.Future<int?> getPlatformFeeBps() => caller.callServerEndpoint<int?>(
    'studio',
    'getPlatformFeeBps',
    {},
  );

  /// Runs a saved draft once. No hire and no payment.
  _ida.Future<_i31e8pql.TestRunResult> testRun(
    int draftId,
    String input,
  ) => caller.callServerEndpoint<_i31e8pql.TestRunResult>(
    'studio',
    'testRun',
    {
      'draftId': draftId,
      'input': input,
    },
  );

  /// Stores the builder's provider credential for later test runs. The
  /// secret is not returned.
  _ida.Future<void> saveProviderCredential(
    String provider,
    String secret,
    String? accountId,
  ) => caller.callServerEndpoint<void>(
    'studio',
    'saveProviderCredential',
    {
      'provider': provider,
      'secret': secret,
      'accountId': accountId,
    },
  );

  /// Prepares `register_full` for [draftId], creating the agent wallet.
  _ida.Future<_itdvkthf.DeploySession> prepareDeploy(
    int draftId,
    String builder,
  ) => caller.callServerEndpoint<_itdvkthf.DeploySession>(
    'studio',
    'prepareDeploy',
    {
      'draftId': draftId,
      'builder': builder,
    },
  );

  /// Submits the signed `register_full` and returns the session.
  _ida.Future<_itdvkthf.DeploySession> submitRegistration(
    int draftId,
    String preparationId,
    String signedTransactionXdr,
  ) => caller.callServerEndpoint<_itdvkthf.DeploySession>(
    'studio',
    'submitRegistration',
    {
      'draftId': draftId,
      'preparationId': preparationId,
      'signedTransactionXdr': signedTransactionXdr,
    },
  );

  /// The current deploy. Refreshes a submitted transaction from the chain.
  _ida.Future<_itdvkthf.DeploySession> getDeploySession(int draftId) =>
      caller.callServerEndpoint<_itdvkthf.DeploySession>(
        'studio',
        'getDeploySession',
        {'draftId': draftId},
      );

  /// Prepares the builder's `set_agent_wallet` authorization entry.
  _ida.Future<_itdvkthf.DeploySession> prepareWalletAuthorization(
    int draftId,
  ) => caller.callServerEndpoint<_itdvkthf.DeploySession>(
    'studio',
    'prepareWalletAuthorization',
    {'draftId': draftId},
  );

  /// Submits the signed authorization entry inside the agent-signed envelope.
  _ida.Future<_itdvkthf.DeploySession> submitWalletAuthorization(
    int draftId,
    String preparationId,
    String signedAuthorizationEntryXdr,
  ) => caller.callServerEndpoint<_itdvkthf.DeploySession>(
    'studio',
    'submitWalletAuthorization',
    {
      'draftId': draftId,
      'preparationId': preparationId,
      'signedAuthorizationEntryXdr': signedAuthorizationEntryXdr,
    },
  );

  /// Makes the caller's live Studio agent [hiringAgentId] hire [agentId] on
  /// [input], spending at most [budgetUsdcStroops] (#312, SOW week 2).
  ///
  /// The hiring agent's custodied wallet signs `create_job`, `fund` and
  /// `complete`; no human signs. Returns once the hire exists; the rest runs
  /// on the server and every tx hash is logged with `[agent-hire]`.
  _ida.Future<_ibs5cz07.AgentHireStarted> hireAgentAs(
    int hiringAgentId,
    int agentId,
    String input,
    int budgetUsdcStroops,
  ) => caller.callServerEndpoint<_ibs5cz07.AgentHireStarted>(
    'studio',
    'hireAgentAs',
    {
      'hiringAgentId': hiringAgentId,
      'agentId': agentId,
      'input': input,
      'budgetUsdcStroops': budgetUsdcStroops,
    },
  );

  /// The hire [hireId] that the caller's live Studio agent [hiringAgentId]
  /// made with [hireAgentAs] (#312), as the hire detail screen shows it:
  /// escrow status, the `fund` and latest escrow transactions and, once
  /// delivered, the hired agent's result. Read-only, so the app polls it.
  ///
  /// The caller must own the active agent, as for [hireAgentAs]
  /// (`HiringAgentNotOwned`), and the hire's client must be that agent's
  /// wallet (`HireNotOwned`).
  _ida.Future<_iytku71p.HireDetail> getAgentHire(
    int hiringAgentId,
    int hireId,
  ) => caller.callServerEndpoint<_iytku71p.HireDetail>(
    'studio',
    'getAgentHire',
    {
      'hiringAgentId': hiringAgentId,
      'hireId': hireId,
    },
  );

  /// The tool float of [draftId]'s agent (ADR-0006 D6, #275): the USDC its
  /// custodied wallet can spend on tools now, and the caps of its deployed
  /// version. The Studio shows it next to the tool picker, so the builder
  /// knows how much USDC to load. Read-only.
  ///
  /// Before a deploy creates the wallet, `agentWallet` is null and the
  /// balance 0. A ledger that cannot be read is `ChainUnavailable`.
  _ida.Future<_ixcxkcj8.ToolFloat> getToolFloat(int draftId) =>
      caller.callServerEndpoint<_ixcxkcj8.ToolFloat>(
        'studio',
        'getToolFloat',
        {'draftId': draftId},
      );
}

class Modules {
  Modules(Client client) {
    serverpod_auth_idp = _iaic.Caller(client);
    serverpod_auth_core = _iacc.Caller(client);
  }

  late final _iaic.Caller serverpod_auth_idp;

  late final _iacc.Caller serverpod_auth_core;
}

class Client extends _isc.ServerpodClientShared {
  Client(
    String host, {
    dynamic securityContext,
    Duration? streamingConnectionTimeout,
    Duration? connectionTimeout,
    Function(
      _isc.MethodCallContext,
      Object,
      StackTrace,
    )?
    onFailedCall,
    Function(_isc.MethodCallContext)? onSucceededCall,
    bool? disconnectStreamsOnLostInternetConnection,
    _i85jenna.Client? httpClientOverride,
  }) : super(
         host,
         _il2as5qe.Protocol(),
         securityContext: securityContext,
         streamingConnectionTimeout: streamingConnectionTimeout,
         connectionTimeout: connectionTimeout,
         onFailedCall: onFailedCall,
         onSucceededCall: onSucceededCall,
         disconnectStreamsOnLostInternetConnection:
             disconnectStreamsOnLostInternetConnection,
         httpClientOverride: httpClientOverride,
       ) {
    agent = EndpointAgent(this);
    cliSession = EndpointCliSession(this);
    jwtRefresh = EndpointJwtRefresh(this);
    walletAuth = EndpointWalletAuth(this);
    feedback = EndpointFeedback(this);
    greeting = EndpointGreeting(this);
    health = EndpointHealth(this);
    hire = EndpointHire(this);
    studio = EndpointStudio(this);
    modules = Modules(this);
  }

  late final EndpointAgent agent;

  late final EndpointCliSession cliSession;

  late final EndpointJwtRefresh jwtRefresh;

  late final EndpointWalletAuth walletAuth;

  late final EndpointFeedback feedback;

  late final EndpointGreeting greeting;

  late final EndpointHealth health;

  late final EndpointHire hire;

  late final EndpointStudio studio;

  late final Modules modules;

  @override
  Map<String, _isc.EndpointRef> get endpointRefLookup => {
    'agent': agent,
    'cliSession': cliSession,
    'jwtRefresh': jwtRefresh,
    'walletAuth': walletAuth,
    'feedback': feedback,
    'greeting': greeting,
    'health': health,
    'hire': hire,
    'studio': studio,
  };

  @override
  Map<String, _isc.ModuleEndpointCaller> get moduleLookup => {
    'serverpod_auth_idp': modules.serverpod_auth_idp,
    'serverpod_auth_core': modules.serverpod_auth_core,
  };
}
