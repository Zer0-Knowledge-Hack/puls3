import 'dart:convert';
import 'dart:typed_data';

import 'package:puls3_domain/puls3_domain.dart' hide Hire, Payment;

import '../agent/agent_catalog_service.dart';
import '../agent/catalog_allowlist.dart';
import '../agent/custodied_wallets.dart';
import '../agent/hidden_agents.dart';
import '../agent/registry_reader.dart';
import '../chain/escrow_deadline.dart';
import '../generated/protocol.dart';
import '../ledger/ledger_errors.dart';
import '../runtime/run_manifest.dart';
import 'agent_price_below_minimum.dart';
import 'escrow_preparation_store.dart';
import 'escrow_relay_service.dart';
import 'hire_lifecycle_store.dart';
import 'hire_relay_config.dart';

/// Creates hires (ADR-0005). It never moves funds or signs: it stores the
/// hire and hands the consumer's wallet the unsigned `create_job` the relay
/// prepared. The payment is verified by the escrow effects
/// (`HireEscrowEffects`) when the chain tracker confirms a `fund` submission.
class HireService {
  HireService({
    required this.hires,
    required this.preparations,
    required this.relay,
    required this.registry,
    required this.catalog,
    required this.custody,
    required this.config,
    this.unpublished = noStudioAgents,
    this.hidden = HiddenAgents.none,
    this.allowlist = CatalogAllowlist.off,
    this.studioAgents = noStudioAgents,
    AgentSummaryLookup? agentOf,
    this.manifests,
    this.approvalWindow,
    void Function(String message)? warn,
    DateTime Function()? now,
  }) : _agentOf = agentOf,
       _warn = warn,
       _now = now ?? DateTime.now;

  /// The longest input a hire may carry, in runes: the highest input limit a
  /// manifest can set (ADR-0004). An agent's own limit can be lower.
  static const maxInputLength = 8000;

  /// The longest idempotency key a client may send.
  static const maxRequestIdLength = 200;

  final HireLifecycleStore hires;
  final EscrowPreparationStore preparations;
  final EscrowRelayService relay;
  final RegistryReader registry;
  final AgentCatalogService catalog;

  /// The one custody rule: which payment wallets the server can sign for.
  final CustodyLookup custody;

  /// Which agents are Studio agents without a published version.
  final PublicationLookup unpublished;

  /// The agents maintainers hid (`PULS3_HIDDEN_AGENT_IDS`). A new hire of one
  /// is refused; the catalog lookup itself is not filtered, because the relay
  /// and `getHire` share it and a job already funded must still settle or
  /// refund.
  final HiddenAgents hidden;

  /// The launch catalog rule (ADR-0019 D1, #564). When on, a new hire of an
  /// agent outside the Studio and not reviewed is refused as if unknown; a
  /// repeated request for an existing hire still returns it.
  final CatalogAllowlist allowlist;

  /// Which registry ids are Studio registrations, for [allowlist].
  final StudioAgentsLookup studioAgents;
  final HireRelayConfig config;

  /// The manifests hires run, for [hireTerms]. Null reads no manifest, so
  /// every agent has 0 children.
  final RunManifestSource? manifests;

  /// Reads the escrow's approval window, for [hireTerms]. Null reads none.
  final EscrowApprovalWindow? approvalWindow;

  /// Where a setting that cannot be read is reported without failing.
  final void Function(String message)? _warn;
  final DateTime Function() _now;

  /// Finds the hired agent by registry id. The wiring passes the catalog
  /// index (`hireAgentLookup`); without it, the whole [catalog] is read.
  final AgentSummaryLookup? _agentOf;

  Future<AgentSummary?> _agent(int registryId) async {
    final lookup = _agentOf;
    if (lookup != null) return lookup(registryId);
    return (await catalog.list())
        .where((a) => a.registryId == registryId)
        .firstOrNull;
  }

  /// Creates the hire of [requestId], or returns the one it already
  /// created, with the `create_job` envelope to sign.
  ///
  /// [requestId] is unique per [consumer]. Repeating it with the same
  /// [agentId] and [input] returns the existing hire; with anything else it
  /// is `IdempotencyKeyReused`. The envelope is prepared first and the hire
  /// and its preparation are stored in one transaction, so a failed
  /// preparation leaves no hire behind. The caller has already checked that
  /// [consumer] is the session wallet.
  ///
  /// An agent whose payment wallet is not custodied is refused with
  /// [AgentCannotDeliver] before anything is stored: the server could never
  /// sign its `submit`, so the payment would sit in the escrow until expiry.
  /// A Studio agent whose deploy is not `active` (published) is refused the
  /// same way: it has no version the server could run.
  ///
  /// [subcontractReserve] (USDC stroops, default 0) is the cap the consumer
  /// funds beside the price for child jobs (ADR-0011 D1): a hire with one is
  /// later funded with `fund_with_reserve`, a hire without one with `fund`
  /// as before. It must be 0 or more and at most the platform ceiling, else
  /// [HireRequestInvalid]. [allowRelatedParty] (default true) is the
  /// consumer's related-party choice (D10). Both are part of the request:
  /// a retry with other values is `IdempotencyKeyReused`.
  ///
  /// An [input] longer than [maxInputLength] is `InputTooLong`, and a
  /// [requestId] longer than [maxRequestIdLength] is [HireRequestInvalid].
  ///
  /// An agent priced below [minimumAgentPrice] is refused with
  /// [AgentPriceBelowMinimum] (ADR-0019 D3).
  ///
  /// An agent in [hidden] is refused as [AgentUnavailable], like one that does
  /// not exist. The same applies to an agent excluded by [allowlist] when the
  /// launch rule is on. A repeated [requestId] still returns the hire it
  /// already created, so hiding or excluding an agent never strands a job that
  /// is already funded.
  Future<CreateHireResult> createHire({
    required int agentId,
    required String consumer,
    required String input,
    required String requestId,
    int? subcontractReserve,
    bool? allowRelatedParty,
  }) async {
    final reserve = subcontractReserve ?? 0;
    final relatedParty = allowRelatedParty ?? true;
    final StellarAddress consumerAddress;
    try {
      consumerAddress = StellarAddress.parse(consumer);
    } on InvalidStellarAddress catch (e) {
      throw HireRequestInvalid(
        message: 'Invalid consumer address: $consumer ($e)',
      );
    }
    if (requestId.trim().isEmpty) {
      throw HireRequestInvalid(message: 'requestId must not be blank.');
    }
    _checkReserve(reserve);

    final existing = await hires.findHireByRequest(consumer, requestId);
    if (existing != null) {
      return _repeat(
        existing,
        consumerAddress,
        agentId,
        input,
        reserve,
        relatedParty,
      );
    }

    // After the lookup, so a hire stored before these limits can be retried.
    if (requestId.length > maxRequestIdLength) {
      throw HireRequestInvalid(
        message: 'requestId must be at most $maxRequestIdLength characters.',
      );
    }
    _checkInput(input);

    if (hidden.contains(agentId)) throw AgentUnavailable(agentId: agentId);
    if (!await allowlist.allows(agentId, studioAgents)) {
      throw AgentUnavailable(agentId: agentId);
    }

    final durationSeconds = config.jobDurationSeconds;

    final AgentSummary? agent;
    final StellarAddress? liveWallet;
    try {
      agent = await _agent(agentId);
      // The payee is read live, never from the catalog or its index: a stale
      // wallet would make a job the funding check rejects, and the payment
      // would sit in the escrow until expiry.
      liveWallet = agent == null
          ? null
          : await registry.agentWallet(AgentId(agentId));
    } on AgentCatalogUnavailable catch (e) {
      throw HireLedgerUnavailable(message: e.message);
    } on LedgerException catch (e) {
      throw HireLedgerUnavailable(message: e.message);
    }
    if (agent == null || liveWallet == null) {
      throw AgentUnavailable(agentId: agentId);
    }
    if (agent.priceUsdcStroops < minimumAgentPrice.stroops) {
      // A subcontract does not come through here, so it stays exempt
      // (ADR-0019 D3).
      throw AgentPriceBelowMinimum(agent.priceUsdcStroops);
    }
    final agentWallet = liveWallet.value;
    final deliverable = await isDeliverable(
      registryId: agentId,
      wallet: agentWallet,
      custody: custody,
      unpublished: unpublished,
    );
    if (!deliverable) {
      // The server would never send this agent's `submit`, so the escrow would
      // hold the consumer's payment until the job expires (#276).
      throw AgentCannotDeliver(agentId: agentId);
    }

    final Uint8List? rawManifest;
    try {
      rawManifest = await registry.agentMetadata(
        AgentId(agentId),
        'puls3.manifestVersion',
      );
    } on LedgerException catch (e) {
      throw HireLedgerUnavailable(message: e.message);
    }
    final manifestVersion = _manifestVersion(rawManifest, agentId);

    final nowSec = _now().toUtc().millisecondsSinceEpoch ~/ 1000;
    final expiredAt = nowSec + durationSeconds;
    final price = agent.priceUsdcStroops;
    final draft = await relay.draftCreateJob(
      wallet: consumerAddress,
      provider: StellarAddress.parse(agentWallet),
      agentId: agentId,
      price: price,
      expiredAt: expiredAt,
    );

    try {
      final (hire, preparation) = await preparations.inTransaction((
        transaction,
      ) async {
        final hire = await hires.insertHire(
          NewHire(
            consumer: consumer,
            agentId: agentId,
            price: price,
            manifestVersion: manifestVersion,
            expiredAt: expiredAt,
            requestId: requestId,
            input: input,
            subcontractReserve: reserve,
            allowRelatedParty: relatedParty,
          ),
          transaction: transaction,
        );
        final stored = await preparations.insert(
          relay.newPreparation(draft, hire.id),
          transaction: transaction,
        );
        return (hire, stored);
      });
      return CreateHireResult(
        hire: hire.toProtocol(),
        preparedCreateJob: relay.preparedOf(preparation),
      );
    } on HireRequestConflict {
      // A concurrent call with the same request won the insert.
      final winner = await hires.findHireByRequest(consumer, requestId);
      if (winner == null) rethrow;
      return _repeat(
        winner,
        consumerAddress,
        agentId,
        input,
        reserve,
        relatedParty,
      );
    }
  }

  /// What a consumer may fund beside the price before hiring [agentId]
  /// (`HireEndpoint.getHireTerms`): the platform reserve ceiling and the
  /// subcontract opt-in of the agent's current manifest, the version a new
  /// hire would pin (`puls3.manifestVersion`).
  ///
  /// It never fails on the terms themselves: an unreadable ceiling is 0 and
  /// reported, and a missing or unreadable manifest has 0 children. A hidden
  /// or unknown agent is [AgentUnavailable], like [createHire]; so is an agent
  /// the [allowlist] excludes while the launch rule is on. A chain that cannot
  /// be read is [HireLedgerUnavailable].
  Future<HireTerms> hireTerms(int agentId) async {
    if (hidden.contains(agentId)) throw AgentUnavailable(agentId: agentId);
    if (!await allowlist.allows(agentId, studioAgents)) {
      throw AgentUnavailable(agentId: agentId);
    }
    final RunManifest? manifest;
    try {
      final agent = await _agent(agentId);
      if (agent == null) throw AgentUnavailable(agentId: agentId);
      manifest = await _currentManifest(agentId);
    } on AgentCatalogUnavailable catch (e) {
      throw HireLedgerUnavailable(message: e.message);
    } on LedgerException catch (e) {
      throw HireLedgerUnavailable(message: e.message);
    }
    return HireTerms(
      reserveMaxStroops: config.subcontractReserveMaxOrZero(
        onInvalid: (key) => _warn?.call(
          '$key is not a valid reserve ceiling; hire terms show 0',
        ),
      ),
      maxChildren: manifest?.effectiveMaxChildren ?? 0,
      suggestedReserveStroops: manifest?.subcontract?.suggestedReserve ?? 0,
      approvalWindowSeconds: await _approvalWindowOrNull(),
    );
  }

  /// The escrow's approval window in seconds, or null when it cannot be read:
  /// the terms are informative and never fail on it.
  Future<int?> _approvalWindowOrNull() async {
    final read = approvalWindow;
    if (read == null) return null;
    try {
      return await read();
    } on Exception catch (e) {
      _warn?.call(
        'The approval window could not be read (${e.runtimeType}); '
        'hire terms omit it',
      );
      return null;
    }
  }

  /// The manifest a new hire of [agentId] would run, or null when its
  /// version or the manifest itself is unknown.
  Future<RunManifest?> _currentManifest(int agentId) async {
    final source = manifests;
    if (source == null) return null;
    final raw = await registry.agentMetadata(
      AgentId(agentId),
      'puls3.manifestVersion',
    );
    final int version;
    try {
      version = _manifestVersion(raw, agentId);
    } on HireRequestInvalid {
      return null;
    }
    return source.find(agentId, version);
  }

  /// Refuses an input no agent accepts, before anything is stored or paid.
  static void _checkInput(String input) {
    if (input.runes.length > maxInputLength) {
      throw Puls3ApiException(
        code: 'InputTooLong',
        message: 'The input must be at most $maxInputLength characters.',
      );
    }
  }

  /// Refuses a negative reserve, or one above the platform ceiling. The
  /// ceiling is read only for a reserve above 0.
  void _checkReserve(int reserve) {
    if (reserve < 0) {
      throw HireRequestInvalid(
        message: 'subcontractReserve must not be negative.',
      );
    }
    if (reserve == 0) return;
    final ceiling = config.subcontractReserveMaxStroops;
    if (reserve > ceiling) {
      throw HireRequestInvalid(
        message:
            'subcontractReserve $reserve is above the platform ceiling '
            '$ceiling.',
      );
    }
  }

  /// The answer to a request that already created [existing].
  Future<CreateHireResult> _repeat(
    HireRow existing,
    StellarAddress consumer,
    int agentId,
    String input,
    int reserve,
    bool allowRelatedParty,
  ) async {
    if (existing.agentId != agentId ||
        existing.input != input ||
        existing.subcontractReserve != reserve ||
        existing.allowRelatedParty != allowRelatedParty) {
      throw Puls3ApiException(code: 'IdempotencyKeyReused');
    }
    return CreateHireResult(
      hire: existing.toProtocol(),
      preparedCreateJob: await relay.currentCreateJob(existing, consumer),
    );
  }

  int _manifestVersion(Uint8List? raw, int agentId) {
    if (raw == null || raw.isEmpty) {
      throw HireRequestInvalid(
        message: 'Agent $agentId has no puls3.manifestVersion metadata.',
      );
    }
    try {
      final text = utf8.decode(raw, allowMalformed: false).trim();
      final parsed = int.tryParse(text);
      if (parsed == null || parsed < 1) {
        throw HireRequestInvalid(
          message: 'Agent $agentId has invalid manifest version: $text',
        );
      }
      return parsed;
    } on FormatException {
      throw HireRequestInvalid(
        message: 'Agent $agentId has invalid manifest version encoding.',
      );
    }
  }
}
