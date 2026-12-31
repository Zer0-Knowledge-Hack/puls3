import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:serverpod/serverpod.dart';

import '../agent/agent_catalog_service.dart';
import '../agent/agent_catalog_wiring.dart' show catalogConsoleLog;
import '../agent/catalog_allowlist.dart';
import '../agent/custodied_wallets.dart';
import '../agent/hidden_agents.dart';
import '../agent/serverpod_agent_index_repository.dart';
import '../agent/studio_draft_owners.dart';
import '../chain/escrow_deadline.dart';
import '../chain/serverpod_chain_submission_store.dart';
import '../chain/submission_ledger.dart';
import '../feedback/feedback_service.dart';
import '../feedback/reputation_wiring.dart';
import '../ledger/contract_reader.dart';
import '../ledger/envelope_codec.dart';
import '../ledger/soroban_ledger.dart';
import '../ledger/soroban_rpc_client.dart';
import '../ledger/soroban_submission_ledger.dart';
import '../ledger/stellar_config.dart';
import '../ledger/stellar_envelope_codec.dart';
import '../runtime/demo_manifests.dart';
import '../runtime/run_manifest.dart';
import '../runtime/serverpod_hire_run_store.dart';
import '../runtime/studio_run_manifest_source.dart';
import '../studio/serverpod_studio_agent_version_store.dart';
import 'explorer_links.dart';
import 'chain_accounts.dart';
import 'escrow_relay_service.dart';
import 'hire_agent_lookup.dart';
import 'hire_query_service.dart';
import 'hire_relay_config.dart';
import 'hire_service.dart';
import 'serverpod_escrow_preparation_store.dart';
import 'serverpod_hire_receipt_store.dart';
import 'serverpod_hire_repository.dart';

/// The services one `HireEndpoint` request works with.
final class HireServices {
  const HireServices({
    required this.hires,
    required this.relay,
    this.query,
    this.feedback,
  });

  final HireService hires;
  final EscrowRelayService relay;

  /// Reads a hire for `getHire`. Null only in tests that do not read hires.
  final HireQueryService? query;

  /// Rates a hire for `FeedbackEndpoint`. Null only in tests that do not.
  final FeedbackService? feedback;
}

/// Builds the [HireServices] of one request on its database [Session].
typedef HireServicesBuilder = HireServices Function(Session session);

/// The parts of the hire services that belong to the process, not to a
/// request: the RPC client, the agent catalog cache and the codec.
///
/// Nothing here reads the `PULS3_ESCROW_*`, `PULS3_PLATFORM_FEE_BPS` or
/// `PULS3_HIRE_*` settings. [HireRelayConfig] reads them when an operation
/// needs one, so a missing key fails that operation with
/// `HireConfigurationMissing` and never stops the server or another endpoint.
final class HireWiring {
  HireWiring._({
    required this.stellar,
    required this.ledger,
    required this.catalog,
    required this.codec,
    required this.accounts,
    required this.sender,
    required this.config,
    required this.hidden,
    required this.allowlist,
    required this.approvalWindow,
  });

  /// Builds the wiring from [environment] (the process environment when
  /// omitted) and [httpClient] (a new client when omitted).
  factory HireWiring.fromEnvironment({
    Map<String, String>? environment,
    http.Client? httpClient,
  }) {
    final env = environment ?? Platform.environment;
    final stellar = StellarConfig.fromEnvironment(env);
    final rpc = SorobanRpcClient(
      httpClient: httpClient ?? http.Client(),
      url: stellar.rpcUrl,
      timeout: stellar.rpcTimeout,
    );
    final ledger = SorobanLedger(rpc, stellar);
    return HireWiring._(
      stellar: stellar,
      ledger: ledger,
      catalog: AgentCatalogService(
        ledger,
        log: catalogConsoleLog,
        // A Studio id belongs to its draft's owner (#381).
        owners: studioDraftOwnersOf(
          () async => Serverpod.instance.createSession(),
        ),
      ),
      codec: StellarEnvelopeCodec.forPassphrase(stellar.networkPassphrase),
      accounts: RpcChainAccounts(rpc),
      sender: SorobanSubmissionLedger(rpc, escrow: stellar.escrow),
      config: HireRelayConfig(env),
      hidden: HiddenAgents.fromEnvironment(env),
      allowlist: CatalogAllowlist.fromEnvironment(env),
      approvalWindow: contractApprovalWindow(
        ContractReader(rpc, source: stellar.simulationSource),
        escrow: stellar.escrow,
      ),
    );
  }

  final StellarConfig stellar;
  final SorobanLedger ledger;
  final AgentCatalogService catalog;
  final EnvelopeCodec codec;
  final ChainAccounts accounts;
  final SubmissionLedger sender;
  final HireRelayConfig config;

  /// The agents `PULS3_HIDDEN_AGENT_IDS` hides from new hires.
  final HiddenAgents hidden;

  /// The launch catalog rule (`PULS3_CATALOG_ALLOWLIST_ENABLED`, #564).
  final CatalogAllowlist allowlist;

  /// Reads the escrow's approval window, for the hire terms and before each
  /// payment is prepared.
  final EscrowApprovalWindow approvalWindow;

  /// The services of one request, with stores on [session].
  HireServices servicesOn(Session session) {
    final repository = ServerpodHireRepository(session);
    final preparations = ServerpodEscrowPreparationStore(session);
    final submissions = ServerpodChainSubmissionStore(session);
    // One agent from the catalog index, not the whole catalog (#206, I-2).
    final agentOf = hireAgentLookup(
      index: ServerpodAgentIndexRepository(
        session,
        network: stellar.networkPassphrase,
      ),
      fallback: catalog,
    );
    final relay = EscrowRelayService(
      preparations: preparations,
      submissions: submissions,
      hires: repository,
      accounts: accounts,
      codec: codec,
      sender: sender,
      agentWallets: ledger,
      agents: agentOf,
      stellar: stellar,
      config: config,
      approvalWindow: approvalWindow,
      hidden: hidden,
      custody: custodyOn(session),
      unpublished: publicationOn(session),
    );
    return HireServices(
      hires: HireService(
        hires: repository,
        preparations: preparations,
        relay: relay,
        registry: ledger,
        catalog: catalog,
        custody: custodyOn(session),
        unpublished: publicationOn(session),
        config: config,
        hidden: hidden,
        allowlist: allowlist,
        studioAgents: studioAgentsOn(session),
        agentOf: agentOf,
        // The same manifests the runtime runs (agent_runtime_wiring.dart).
        manifests: StudioRunManifestSource.onVersions(
          ServerpodStudioAgentVersionStore(session),
          fallback: SeededRunManifestSource(
            registry: ledger,
            manifests: demoManifests,
          ),
        ),
        approvalWindow: approvalWindow,
        warn: (message) => session.log(message, level: LogLevel.warning),
      ),
      relay: relay,
      feedback: FeedbackService(
        hires: repository,
        submissions: submissions,
        preparations: preparations,
        owners: ledger,
        calls: reputationCallsFor(stellar),
        relay: relay,
      ),
      query: HireQueryService(
        hires: repository,
        runs: ServerpodHireRunStore(session),
        submissions: submissions,
        preparations: preparations,
        agents: agentOf,
        jobs: ledger,
        custody: custodyOn(session),
        receipts: ServerpodHireReceiptStore(session),
        transactionUrl: stellarExpertTransactionUrls(
          stellar.networkPassphrase,
        ),
      ),
    );
  }
}
