import 'dart:convert';
import 'dart:io';

import 'package:puls3_domain/puls3_domain.dart' hide AgentManifestDraft, Hire;
import 'package:puls3_server/src/generated/protocol.dart';
import 'package:puls3_server/src/agent/agent_catalog_service.dart';
import 'package:puls3_server/src/agent/usdc_balance.dart';
import 'package:puls3_server/src/hire/agent_hire_service.dart';
import 'package:puls3_server/src/hire/hire_endpoint.dart';
import 'package:puls3_server/src/hire/hire_query_service.dart';
import 'package:puls3_server/src/hire/hire_receipt_store.dart';
import 'package:puls3_server/src/hire/hire_relay_config.dart';
import 'package:puls3_server/src/hire/hire_service.dart';
import 'package:puls3_server/src/hire/hire_services.dart';
import 'package:puls3_server/src/hire/session_wallet.dart';
import 'package:puls3_server/src/ledger/ledger_errors.dart';
import 'package:puls3_server/src/runtime/runtime_task.dart';
import 'package:puls3_server/src/studio/builder_credential.dart';
import 'package:puls3_server/src/studio/memory_studio_draft_store.dart';
import 'package:puls3_server/src/studio/studio_deploy_store.dart';
import 'package:puls3_server/src/studio/studio_draft_service.dart';
import 'package:puls3_server/src/studio/studio_endpoint.dart';
import 'package:puls3_server/src/studio/studio_model_policy.dart';
import 'package:puls3_server/src/studio/studio_test_run_service.dart';
import 'package:puls3_server/src/studio/test_run_quota.dart';
import 'package:serverpod/serverpod.dart'
    show AuthenticationFailureReason, NotAuthorizedException, Session;
import 'package:test/test.dart';

import '../support/in_memory_hire_receipt_store.dart';
import '../support/in_memory_hire_run_store.dart';
import '../support/relay_rig.dart' as relay;

final class _UnusedSession implements Session {
  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('The endpoint must not use the session');
}

final class _FakeSessionWallet implements SessionWallet {
  _FakeSessionWallet(this.events, {this.wallet, this.failure});

  final List<String> events;
  final StellarAddress? wallet;
  final Object? failure;

  @override
  Future<StellarAddress> requireLogin(Session session) async {
    events.add('requireLogin');
    final failure = this.failure;
    if (failure != null) throw failure;
    return wallet!;
  }
}

void main() {
  const owner = 'GABKNX5HWXUYTWF6ORIKYO2NHTAPJ67OIF46TPP2IEMVGWXGBQXIHF5H';
  const prompt = 'You are a private summarizer. Never repeat this sentence.';
  final session = _UnusedSession();
  final endpoint = StudioEndpoint();

  late List<String> events;
  late MemoryStudioDraftStore store;

  setUp(() {
    events = [];
    store = MemoryStudioDraftStore();
    StudioEndpoint.sessionWallet = _FakeSessionWallet(
      events,
      wallet: StellarAddress.parse(owner),
    );
    StudioEndpoint.services = (_) {
      events.add('services');
      return StudioDraftService(store);
    };
  });

  tearDown(() {
    StudioEndpoint.sessionWallet = null;
    StudioEndpoint.services = null;
    StudioEndpoint.testRuns = null;
    StudioEndpoint.credentialStores = null;
  });

  AgentManifestDraft draft({String? systemPrompt}) => AgentManifestDraft(
    name: 'Copy Forge',
    description: 'Rewrites a paragraph in a calmer voice.',
    systemPrompt: systemPrompt,
  );

  test('a caller without a session never reaches the store', () async {
    StudioEndpoint.sessionWallet = _FakeSessionWallet(
      events,
      failure: NotAuthorizedException(
        reason: AuthenticationFailureReason.unauthenticated,
      ),
    );
    expect(
      () => endpoint.saveDraft(session, draft(), null, null, null),
      throwsA(isA<NotAuthorizedException>()),
    );
    expect(events, ['requireLogin']);
  });

  test('save and get return the prompt only to the session wallet', () async {
    final saved = await endpoint.saveDraft(
      session,
      draft(systemPrompt: prompt),
      null,
      null,
      null,
    );
    expect(saved.revision, 1);
    expect(saved.manifest.systemPrompt, prompt);
    expect(events, ['requireLogin', 'services']);

    final loaded = await endpoint.getDraft(session, saved.draftId);
    expect(loaded.manifest.systemPrompt, prompt);

    final listed = await endpoint.listDrafts(session);
    expect(listed.single.draftId, saved.draftId);
    expect(listed.single.manifest.systemPrompt, prompt);
  });

  test('the subcontract opt-in is saved, read back and kept for the deploy '
      '(#334 T8.1)', () async {
    final saved = await endpoint.saveDraft(
      session,
      draft().copyWith(
        subcontract: ManifestSubcontract(
          maxChildren: 1,
          suggestedReserve: 2000000,
        ),
      ),
      null,
      null,
      null,
    );
    expect(saved.manifest.subcontract?.maxChildren, 1);
    expect(saved.manifest.subcontract?.suggestedReserve, 2000000);

    final loaded = await endpoint.getDraft(session, saved.draftId);
    expect(loaded.manifest.subcontract?.maxChildren, 1);
    expect(loaded.manifest.subcontract?.suggestedReserve, 2000000);

    final stored = await StudioDraftService(
      store,
    ).get(owner: StellarAddress.parse(owner), draftId: saved.draftId);
    expect(
      stored.manifest.subcontract,
      SubcontractOptIn(maxChildren: 1, suggestedReserve: 2000000),
    );
  });

  test('a draft without the opt-in reads back without it', () async {
    final saved = await endpoint.saveDraft(session, draft(), null, null, null);
    expect(saved.manifest.subcontract, isNull);
    final loaded = await endpoint.getDraft(session, saved.draftId);
    expect(loaded.manifest.subcontract, isNull);
  });

  test(
    'a stale revision is DraftVersionConflict and keeps the prompt',
    () async {
      final saved = await endpoint.saveDraft(
        session,
        draft(systemPrompt: prompt),
        null,
        null,
        null,
      );
      await endpoint.saveDraft(
        session,
        draft(systemPrompt: 'second'),
        saved.draftId,
        1,
        false,
      );
      expect(
        () => endpoint.saveDraft(
          session,
          draft(systemPrompt: 'stale'),
          saved.draftId,
          1,
          false,
        ),
        throwsA(
          isA<Puls3ApiException>().having(
            (e) => e.code,
            'code',
            'DraftVersionConflict',
          ),
        ),
      );
      final current = await endpoint.getDraft(session, saved.draftId);
      expect(current.manifest.systemPrompt, 'second');
    },
  );

  test(
    'an invalid manifest is InvalidManifest and lists the problem',
    () async {
      expect(
        () => endpoint.saveDraft(
          session,
          AgentManifestDraft(name: 'x' * 49),
          null,
          null,
          null,
        ),
        throwsA(
          isA<Puls3ApiException>()
              .having((e) => e.code, 'code', 'InvalidManifest')
              .having(
                (e) => e.details?['problems'],
                'problems',
                contains('nameTooLong'),
              ),
        ),
      );
    },
  );

  test('another session wallet gets DraftNotOwned and no prompt', () async {
    final store = MemoryStudioDraftStore();
    StudioEndpoint.services = (_) => StudioDraftService(store);
    final saved = await endpoint.saveDraft(
      session,
      draft(systemPrompt: prompt),
      null,
      null,
      null,
    );
    const intruder = 'GBRPYHIL2CI3FNQ4BXLFMNDLFJUNPU2HY3ZMFSHONUCEOASW7QC7OX2H';
    StudioEndpoint.sessionWallet = _FakeSessionWallet(
      events,
      wallet: StellarAddress.parse(intruder),
    );

    Future<void> expectOwned(Future<Object?> call) async {
      try {
        await call;
        fail('expected DraftNotOwned');
      } on Puls3ApiException catch (e) {
        expect(e.code, 'DraftNotOwned');
        expect(e.message, isNot(contains(prompt)));
        expect(e.details?.values.join(), isNot(contains(prompt)));
        expect('$e', isNot(contains(prompt)));
      }
    }

    await expectOwned(endpoint.getDraft(session, saved.draftId));
    await expectOwned(
      endpoint.saveDraft(
        session,
        draft(systemPrompt: 'intruder'),
        saved.draftId,
        1,
        false,
      ),
    );
    expect(await endpoint.listDrafts(session), isEmpty);

    StudioEndpoint.sessionWallet = _FakeSessionWallet(
      events,
      wallet: StellarAddress.parse(owner),
    );
    final still = await endpoint.getDraft(session, saved.draftId);
    expect(still.manifest.systemPrompt, prompt);
    expect(still.revision, 1);
  });

  test('a caller without a session never starts a test run', () {
    StudioEndpoint.sessionWallet = _FakeSessionWallet(
      events,
      failure: NotAuthorizedException(
        reason: AuthenticationFailureReason.unauthenticated,
      ),
    );
    var called = false;
    StudioEndpoint.testRuns = (_) {
      called = true;
      throw StateError('must not build a runner');
    };
    expect(
      () => endpoint.testRun(session, 1, 'Hi'),
      throwsA(isA<NotAuthorizedException>()),
    );
    expect(called, isFalse);
    expect(events, ['requireLogin']);
  });

  test('a test run returns the output and hides a provider failure', () async {
    const secretPrompt =
        'You are Brief Bot. Reply with at most five bullet points.';
    final drafts = MemoryStudioDraftStore();
    final saved = await StudioDraftService(drafts).save(
      owner: StellarAddress.parse(owner),
      document: {
        'name': 'Brief Bot',
        'description':
            'Summarizes long text into a short brief with the key points.',
        'skills': [
          {
            'id': 'summarize',
            'name': 'Summarize',
            'description': 'Turns a long text into five bullet points.',
            'tags': ['summary'],
          },
        ],
        'model': {
          'provider': 'workers-ai',
          'id': '@cf/meta/llama-3.3-70b-instruct-fp8-fast',
        },
        'system_prompt': secretPrompt,
        'input': {'type': 'text', 'max_chars': 100},
        'output': {'type': 'markdown', 'max_chars': 2000},
        'price': {'asset': 'USDC', 'amount': 1000000},
      },
    );
    final credentials = MemoryBuilderCredentialStore();
    StudioTestRunService runs({
      StudioTestRunner? run,
      StudioTeamTestRunner? runTeam,
    }) => StudioTestRunService(
      drafts: StudioDraftService(drafts),
      quota: MemoryTestRunQuota(),
      credentials: credentials,
      policy: studioServerModelPolicy,
      now: () => DateTime.utc(2026, 10, 14, 15),
      run: run ?? (task, credential) async => 'five bullets',
      runTeam: runTeam ?? (task) async => 'five bullets',
    );
    StudioEndpoint.testRuns = (_) => runs();
    await runs().saveCredential(
      owner: StellarAddress.parse(owner),
      credential: const BuilderProviderCredential(
        provider: 'workers-ai',
        secret: 'builder-token',
        accountId: 'builder-account',
      ),
    );

    final result = await endpoint.testRun(session, saved.draftId, 'Hi');
    expect(result.output, 'five bullets');
    expect(result.remainingDailyRuns, 19);
    expect('$result', isNot(contains(secretPrompt)));

    StudioEndpoint.testRuns = (_) => runs(
      runTeam: (task) async {
        throw const RuntimeProviderFailed(status: 503, errorType: 'down');
      },
    );
    try {
      await endpoint.testRun(session, saved.draftId, 'Hi');
      fail('expected AgentExecutionFailed');
    } on Puls3ApiException catch (e) {
      expect(e.code, 'AgentExecutionFailed');
      expect(e.details?['reason'], contains('provider_error'));
      expect(e.details?['reason'], isNot(contains(secretPrompt)));
      expect('$e', isNot(contains(secretPrompt)));
    }
  });

  test('a missing credential is CredentialMissing', () async {
    final saved = await StudioDraftService(store).save(
      owner: StellarAddress.parse(owner),
      document: {
        'name': 'Brief Bot',
        'description':
            'Summarizes long text into a short brief with the key points.',
        'skills': [
          {
            'id': 'summarize',
            'name': 'Summarize',
            'description': 'Turns a long text into five bullet points.',
            'tags': ['summary'],
          },
        ],
        'model': {
          'provider': 'anthropic',
          'id': 'claude-haiku-5-5',
        },
        'system_prompt': prompt,
        'input': {'type': 'text', 'max_chars': 100},
        'output': {'type': 'markdown', 'max_chars': 2000},
        'price': {'asset': 'USDC', 'amount': 1000000},
      },
    );
    StudioEndpoint.testRuns = (_) => StudioTestRunService(
      drafts: StudioDraftService(store),
      quota: MemoryTestRunQuota(),
      credentials: MemoryBuilderCredentialStore(),
      policy: studioServerModelPolicy,
      run: (task, credential) async => 'no',
      runTeam: (task) async => 'no',
    );
    await expectLater(
      () => endpoint.testRun(session, saved.draftId, 'Hi'),
      throwsA(
        isA<Puls3ApiException>().having(
          (e) => e.code,
          'code',
          'CredentialMissing',
        ),
      ),
    );
  });

  test('an empty provider secret is CredentialInvalid', () async {
    StudioEndpoint.testRuns = (_) => StudioTestRunService(
      drafts: StudioDraftService(store),
      quota: MemoryTestRunQuota(),
      credentials: MemoryBuilderCredentialStore(),
      policy: studioServerModelPolicy,
      run: (task, credential) async => 'no',
      runTeam: (task) async => 'no',
    );
    await expectLater(
      () => endpoint.saveProviderCredential(
        session,
        'workers-ai',
        '  ',
        'acct',
      ),
      throwsA(
        isA<Puls3ApiException>().having(
          (e) => e.code,
          'code',
          'CredentialInvalid',
        ),
      ),
    );
  });

  test('an unknown provider is ProviderUnsupported', () async {
    StudioEndpoint.testRuns = (_) => StudioTestRunService(
      drafts: StudioDraftService(store),
      quota: MemoryTestRunQuota(),
      credentials: MemoryBuilderCredentialStore(),
      policy: studioServerModelPolicy,
      run: (task, credential) async => 'no',
      runTeam: (task) async => 'no',
    );
    await expectLater(
      () => endpoint.saveProviderCredential(
        session,
        'unknown-provider',
        'builder-token',
        null,
      ),
      throwsA(
        isA<Puls3ApiException>().having(
          (e) => e.code,
          'code',
          'ProviderUnsupported',
        ),
      ),
    );
  });

  group('getPlatformFeeBps (ADR-0019 D5)', () {
    test('is the configured fee, 0 included', () {
      int? fee(String value) =>
          StudioEndpoint.platformFeeBpsOf({'PULS3_PLATFORM_FEE_BPS': value});
      expect(fee('300'), 300);
      expect(fee('0'), 0);
    });

    test('is null when it is missing or out of range', () {
      expect(StudioEndpoint.platformFeeBpsOf({}), isNull);
      expect(
        StudioEndpoint.platformFeeBpsOf({'PULS3_PLATFORM_FEE_BPS': '1001'}),
        isNull,
      );
    });
  });

  group('builder credential store (#235)', () {
    test('saveProviderCredential and testRun use the endpoint store', () async {
      final saved = await StudioDraftService(store).save(
        owner: StellarAddress.parse(owner),
        document: {
          'name': 'Copy Forge',
          'description': 'Rewrites a paragraph in a calmer voice.',
          'skills': [
            {'id': 'rewrite', 'name': 'Rewrite'},
          ],
          'model': {
            'provider': 'anthropic',
            'id': 'claude-haiku-5-5',
          },
          'system_prompt': prompt,
          'input': {'type': 'text', 'max_chars': 100},
          'output': {'type': 'markdown', 'max_chars': 2000},
          'price': {'asset': 'USDC', 'amount': 1000000},
        },
      );
      final credentials = MemoryBuilderCredentialStore();
      StudioEndpoint.credentialStores = (_) => credentials;
      BuilderProviderCredential? used;
      StudioEndpoint.testRuns = (s) => StudioTestRunService(
        drafts: StudioDraftService(store),
        quota: MemoryTestRunQuota(),
        credentials: StudioEndpoint.credentialsOn(s),
        policy: studioServerModelPolicy,
        run: (task, credential) async {
          used = credential;
          return 'ok';
        },
        runTeam: (task) async => 'ok',
      );

      await endpoint.saveProviderCredential(
        session,
        'anthropic',
        'builder-token',
        null,
      );
      await endpoint.testRun(session, saved.draftId, 'Hi');

      expect(used!.secret, 'builder-token');
      expect(
        (await credentials.find(
          owner: owner,
          provider: 'anthropic',
        ))!.accountId,
        isNull,
      );
    });

    test(
      'without the custody key a credential is refused, not kept in memory',
      () async {
        try {
          await endpoint.saveProviderCredential(
            session,
            'workers-ai',
            'builder-token',
            'builder-account',
          );
          fail('expected RuntimeUnavailable');
        } on Puls3ApiException catch (e) {
          expect(e.code, 'RuntimeUnavailable');
          expect('$e', isNot(contains('builder-token')));
        }
      },
      skip: Platform.environment.containsKey('PULS3_AGENT_WALLET_SECRET_KEY')
          ? 'PULS3_AGENT_WALLET_SECRET_KEY is set in this environment'
          : false,
    );
  });

  group('hireAgentAs (#312)', () {
    const agentWallet =
        'GCJOMHOLKJJUMFCBC56ZIZTINBAFARFQIWNM4MA4GJ6RJZQI4KH3RIB3';
    const stranger = 'GAFUYV5G3SBKIPAFDVAKZVGYNJY3YCMO2KD6OXTU2KYCIEMTM3SMIFKY';
    late MemoryStudioDeployStore deploys;
    late List<String> launched;

    Future<void> deployed({
      int registryAgentId = 7,
      String by = owner,
      String state = 'active',
    }) => deploys.save(
      StudioDeployRow(
        draftId: registryAgentId,
        owner: by,
        state: state,
        agentWallet: agentWallet,
        registrationUri: 'https://puls3.test/registry/abc',
        registryAgentId: registryAgentId,
        updatedAt: DateTime.utc(2026),
      ),
    );

    setUp(() {
      deploys = MemoryStudioDeployStore();
      launched = [];
      StudioEndpoint.deployStores = (_) => deploys;
      StudioEndpoint.agentHires =
          ({
            required session,
            required hiringWallet,
            required agentId,
            required input,
            required budgetUsdcStroops,
            required requestId,
          }) async {
            launched.add(
              '${hiringWallet.value} $agentId $input $budgetUsdcStroops',
            );
            return 31;
          };
    });

    tearDown(() {
      StudioEndpoint.deployStores = null;
      StudioEndpoint.agentHires = null;
    });

    Matcher refused(String code) =>
        throwsA(isA<Puls3ApiException>().having((e) => e.code, 'code', code));

    test('the owner starts the hire with the hiring agent wallet', () async {
      await deployed();
      final started = await endpoint.hireAgentAs(
        session,
        7,
        42,
        'Summarise this.',
        2000000,
      );

      expect(started.hireId, 31);
      expect(started.hiringWallet, agentWallet);
      expect(started.state, 'started');
      expect(launched, ['$agentWallet 42 Summarise this. 2000000']);
    });

    test('another wallet\'s agent is HiringAgentNotOwned', () async {
      await deployed(by: stranger);
      await expectLater(
        endpoint.hireAgentAs(session, 7, 42, 'x', 2000000),
        refused('HiringAgentNotOwned'),
      );
      expect(launched, isEmpty);
    });

    test('an agent that is not active is HiringAgentNotOwned', () async {
      await deployed(state: 'walletAuthorizationSubmitted');
      await expectLater(
        endpoint.hireAgentAs(session, 7, 42, 'x', 2000000),
        refused('HiringAgentNotOwned'),
      );
      expect(launched, isEmpty);
    });

    test('an unknown hiring agent is HiringAgentNotOwned', () async {
      await expectLater(
        endpoint.hireAgentAs(session, 7, 42, 'x', 2000000),
        refused('HiringAgentNotOwned'),
      );
    });

    test('an agent cannot hire itself', () async {
      await deployed();
      await expectLater(
        endpoint.hireAgentAs(session, 7, 7, 'x', 2000000),
        refused('SelfHireNotAllowed'),
      );
      expect(launched, isEmpty);
    });

    test('an empty input or a non-positive budget is InvalidHire', () async {
      await deployed();
      await expectLater(
        endpoint.hireAgentAs(session, 7, 42, '  ', 2000000),
        refused('InvalidHire'),
      );
      await expectLater(
        endpoint.hireAgentAs(session, 7, 42, 'x', 0),
        refused('InvalidHire'),
      );
      expect(launched, isEmpty);
    });

    test('a price over the budget is BudgetExceeded', () async {
      await deployed();
      StudioEndpoint.agentHires =
          ({
            required session,
            required hiringWallet,
            required agentId,
            required input,
            required budgetUsdcStroops,
            required requestId,
          }) async => throw const AgentHireOverBudget(
            priceUsdcStroops: 3000000,
            budgetUsdcStroops: 2000000,
          );
      await expectLater(
        endpoint.hireAgentAs(session, 7, 42, 'x', 2000000),
        refused('BudgetExceeded'),
      );
    });

    group('getAgentHire', () {
      late List<String> reads;

      HireDetail detailFor(String consumer) => HireDetail(
        hire: Hire(
          id: 31,
          agentId: 42,
          consumer: consumer,
          price: 2000000,
          manifestVersion: 1,
          status: 'completed',
          paymentTransaction: 'ab' * 32,
        ),
        agent: AgentSummary(
          id: 'agt-042',
          registryId: 42,
          name: 'Summarizer',
          description: 'Summarises text.',
          skills: const ['summarize'],
          priceUsdcStroops: 2000000,
        ),
        input: 'Summarise this.',
        result: 'A summary.',
      );

      void hireOf(String consumer) {
        StudioEndpoint.agentHireReads = (_, wallet, hireId) async {
          reads.add('${wallet.value} $hireId');
          return detailFor(consumer);
        };
      }

      setUp(() => reads = []);
      tearDown(() => StudioEndpoint.agentHireReads = null);

      test('the owner reads the hire of their agent as its wallet', () async {
        await deployed();
        hireOf(agentWallet);

        final detail = await endpoint.getAgentHire(session, 7, 31);

        expect(reads, ['$agentWallet 31']);
        expect(detail.hire.consumer, agentWallet);
        expect(detail.result, 'A summary.');
      });

      test('an agent of another wallet is HiringAgentNotOwned', () async {
        await deployed(by: stranger);
        hireOf(agentWallet);
        await expectLater(
          endpoint.getAgentHire(session, 7, 31),
          refused('HiringAgentNotOwned'),
        );
        expect(reads, isEmpty);
      });

      test('includes the receipt of the hire its agent made (#334)', () async {
        await deployed();
        final rig = relay.RelayRig();
        final receipts = InMemoryHireReceiptStore();
        HireEndpoint.servicesBuilder = (_) => HireServices(
          hires: HireService(
            hires: rig.hires,
            preparations: rig.preparations,
            relay: rig.service,
            registry: rig.ledger,
            catalog: AgentCatalogService(rig.ledger),
            custody: rig.custodyOf,
            config: HireRelayConfig(relay.relayEnvironment()),
          ),
          relay: rig.service,
          query: HireQueryService(
            hires: rig.hires,
            runs: InMemoryHireRunStore(),
            submissions: rig.submissions,
            preparations: rig.preparations,
            agents: (registryId) async => AgentSummary(
              id: 'agt-042',
              registryId: registryId,
              name: 'Summarizer',
              description: 'Summarises text.',
              skills: const ['summarize'],
              priceUsdcStroops: relay.price,
            ),
            receipts: receipts,
          ),
        );
        addTearDown(() => HireEndpoint.servicesBuilder = null);
        final hire = await rig.hire(
          status: HireStatus.funded,
          consumer: agentWallet,
        );
        await receipts.insert(
          NewReceiptLine(
            parentHireId: hire.id,
            childHireId: 77,
            providerAgentId: 9,
            providerWallet: stranger,
            budget: 1000000,
            relatedParty: true,
            justification: 'Own suite, cheapest.',
          ),
        );

        final detail = await endpoint.getAgentHire(session, 7, hire.id);

        expect(detail.receipt, hasLength(1));
        expect(detail.receipt!.single.childHireId, 77);
        expect(detail.receipt!.single.relatedParty, isTrue);
      });

      test('a hire whose client is another wallet is HireNotOwned', () async {
        await deployed();
        hireOf(stranger);
        await expectLater(
          endpoint.getAgentHire(session, 7, 31),
          refused('HireNotOwned'),
        );
      });
    });
  });

  group('getToolFloat (#275)', () {
    const agentWallet =
        'GCJOMHOLKJJUMFCBC56ZIZTINBAFARFQIWNM4MA4GJ6RJZQI4KH3RIB3';
    const stranger = 'GAFUYV5G3SBKIPAFDVAKZVGYNJY3YCMO2KD6OXTU2KYCIEMTM3SMIFKY';
    late MemoryStudioDeployStore deploys;
    late _Balances balances;

    Map<String, Object?> document({Map<String, Object?> extra = const {}}) => {
      'name': 'Copy Forge',
      'description': 'Rewrites marketing copy.',
      'skills': [
        {'id': 'rewrite', 'name': 'Rewrite', 'description': '', 'tags': []},
      ],
      'model': {
        'provider': 'workers-ai',
        'id': '@cf/meta/llama-3.3-70b-instruct-fp8-fast',
      },
      'system_prompt': 'You rewrite copy in a clear voice.',
      'input': {'type': 'text', 'max_chars': 4000},
      'output': {'type': 'markdown', 'max_chars': 8000},
      'price': {'asset': 'USDC', 'amount': 3000000},
      ...extra,
    };

    const tools = {
      'tools': [
        {'integration': 'tia', 'operation': 'getRoute'},
      ],
    };

    Future<int> savedDraft() async =>
        (await endpoint.saveDraft(session, draft(), null, null, null)).draftId;

    Future<void> deployed(
      int draftId, {
      Map<String, Object?>? manifest,
      String by = owner,
    }) => deploys.save(
      StudioDeployRow(
        draftId: draftId,
        owner: by,
        state: 'active',
        agentWallet: agentWallet,
        registrationUri: 'https://puls3.test/registry/abc',
        manifestJson: manifest == null ? null : jsonEncode(manifest),
        registryAgentId: 7,
        updatedAt: DateTime.utc(2026),
      ),
    );

    setUp(() {
      deploys = MemoryStudioDeployStore();
      balances = _Balances();
      StudioEndpoint.deployStores = (_) => deploys;
      StudioEndpoint.usdcBalances = balances;
    });

    tearDown(() {
      StudioEndpoint.deployStores = null;
      StudioEndpoint.usdcBalances = null;
    });

    Matcher refused(String code) =>
        throwsA(isA<Puls3ApiException>().having((e) => e.code, 'code', code));

    test('reads the spendable USDC of the agent wallet and the caps of its '
        'deployed version', () async {
      final draftId = await savedDraft();
      await deployed(
        draftId,
        manifest: document(
          extra: {
            ...tools,
            'tools_budget': {
              'max_spend_per_hire': 2000000,
              'max_spend_per_day': 30000000,
            },
          },
        ),
      );
      balances.next = const UsdcBalance(
        trustline: true,
        authorized: true,
        balance: 45000000,
        sellingLiabilities: 5000000,
      );

      final float = await endpoint.getToolFloat(session, draftId);

      expect(balances.read, [agentWallet]);
      expect(float.agentWallet, agentWallet);
      expect(float.trustline, isTrue);
      expect(float.balanceUsdcStroops, 40000000);
      expect(float.maxSpendPerHireUsdcStroops, 2000000);
      expect(float.maxSpendPerDayUsdcStroops, 30000000);
    });

    test('a version with tools and no budget shows the default caps', () async {
      final draftId = await savedDraft();
      await deployed(draftId, manifest: document(extra: tools));

      final float = await endpoint.getToolFloat(session, draftId);

      expect(float.maxSpendPerHireUsdcStroops, 3000000);
      expect(float.maxSpendPerDayUsdcStroops, 50000000);
    });

    test(
      'a version without tools has no caps but still shows the balance',
      () async {
        final draftId = await savedDraft();
        await deployed(draftId, manifest: document());
        balances.next = const UsdcBalance(
          trustline: true,
          authorized: true,
          balance: 1000000,
          sellingLiabilities: 0,
        );

        final float = await endpoint.getToolFloat(session, draftId);

        expect(float.balanceUsdcStroops, 1000000);
        expect(float.maxSpendPerHireUsdcStroops, isNull);
        expect(float.maxSpendPerDayUsdcStroops, isNull);
      },
    );

    test('before a deploy there is no wallet and nothing is read', () async {
      final draftId = await savedDraft();

      final float = await endpoint.getToolFloat(session, draftId);

      expect(float.agentWallet, isNull);
      expect(float.trustline, isFalse);
      expect(float.balanceUsdcStroops, 0);
      expect(balances.read, isEmpty);
    });

    test('a wallet without a trustline holds nothing', () async {
      final draftId = await savedDraft();
      await deployed(draftId, manifest: document(extra: tools));
      balances.next = UsdcBalance.none;

      final float = await endpoint.getToolFloat(session, draftId);

      expect(float.agentWallet, agentWallet);
      expect(float.trustline, isFalse);
      expect(float.balanceUsdcStroops, 0);
    });

    test(
      'a draft of another wallet is DraftNotOwned and reads nothing',
      () async {
        final draftId = await savedDraft();
        await deployed(draftId, manifest: document(extra: tools));
        StudioEndpoint.sessionWallet = _FakeSessionWallet(
          events,
          wallet: StellarAddress.parse(stranger),
        );

        await expectLater(
          endpoint.getToolFloat(session, draftId),
          refused('DraftNotOwned'),
        );
        expect(balances.read, isEmpty);
      },
    );

    test('an unknown draft is DraftNotFound', () async {
      await expectLater(
        endpoint.getToolFloat(session, 404),
        refused('DraftNotFound'),
      );
    });

    test('a ledger that cannot be read is ChainUnavailable', () async {
      final draftId = await savedDraft();
      await deployed(draftId, manifest: document(extra: tools));
      balances.failure = const LedgerUnavailable('getLedgerEntries timed out');

      await expectLater(
        endpoint.getToolFloat(session, draftId),
        refused('ChainUnavailable'),
      );
    });
  });
}

/// Answers [next], or throws [failure], and records each wallet read.
final class _Balances implements UsdcBalanceReader {
  UsdcBalance next = UsdcBalance.none;
  Object? failure;
  final read = <String>[];

  @override
  Future<UsdcBalance> balanceOf(StellarAddress account) async {
    read.add(account.value);
    final failure = this.failure;
    if (failure != null) throw failure;
    return next;
  }
}
