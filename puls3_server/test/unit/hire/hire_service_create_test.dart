import 'dart:convert';
import 'dart:typed_data';

import 'package:puls3_domain/puls3_domain.dart' hide Hire, Payment;
import 'package:puls3_server/src/agent/agent_catalog_service.dart';
import 'package:puls3_server/src/agent/catalog_allowlist.dart';
import 'package:puls3_server/src/agent/custodied_wallets.dart';
import 'package:puls3_server/src/agent/hidden_agents.dart';
import 'package:puls3_server/src/chain/submission_values.dart';
import 'package:puls3_server/src/generated/protocol.dart';
import 'package:puls3_server/src/hire/agent_price_below_minimum.dart';
import 'package:puls3_server/src/hire/hire_lifecycle_store.dart';
import 'package:puls3_server/src/hire/hire_relay_config.dart';
import 'package:puls3_server/src/hire/hire_service.dart';
import 'package:puls3_server/src/ledger/ledger_errors.dart';
import 'package:puls3_server/src/ledger/stellar_config.dart';
import 'package:puls3_server/src/ledger/xdr_invoke_encoder.dart';
import 'package:serverpod/serverpod.dart' show Transaction;
import 'package:test/test.dart';

import '../../support/in_memory_hire_lifecycle_store.dart';
import '../../support/relay_rig.dart';

/// A store whose first insert loses a race: another call stored the hire
/// for the same request just before.
final class _RacingHires extends InMemoryHireLifecycleStore {
  _RacingHires(this.winner);

  final NewHire winner;
  var raced = false;

  @override
  Future<HireRow> insertHire(NewHire hire, {Transaction? transaction}) async {
    if (!raced) {
      raced = true;
      await super.insertHire(winner);
      throw const HireRequestConflict();
    }
    return super.insertHire(hire, transaction: transaction);
  }
}

void main() {
  group('HireService.createHire', () {
    late RelayRig rig;
    late Map<String, String> env;

    Uint8List utf8Bytes(String text) => Uint8List.fromList(utf8.encode(text));

    HireService serviceOn(RelayRig on, Map<String, String> environment) =>
        HireService(
          hires: on.hires,
          preparations: on.preparations,
          relay: on.service,
          registry: on.ledger,
          catalog: AgentCatalogService(on.ledger),
          custody: on.custodyOf,
          config: HireRelayConfig(environment),
          now: () => on.clock,
        );

    void seedAgent(RelayRig on) {
      on.ledger.metadata[7] = {
        'id': utf8Bytes('agt-001'),
        'name': utf8Bytes('Test Agent'),
        'description': utf8Bytes('A helpful test agent for verification.'),
        'skills': utf8Bytes(jsonEncode(['coding', 'testing'])),
        'priceUsdcStroops': utf8Bytes('5000000'),
        'puls3.manifestVersion': utf8Bytes('1'),
      };
    }

    Future<CreateHireResult> create(
      HireService service, {
      int agentId = 7,
      String consumer = alice,
      String input = 'summarise this',
      String requestId = 'request-1',
    }) => service.createHire(
      agentId: agentId,
      consumer: consumer,
      input: input,
      requestId: requestId,
    );

    late HireService service;

    setUp(() {
      rig = RelayRig();
      env = relayEnvironment();
      seedAgent(rig);
      service = serviceOn(rig, env);
    });

    group('the minimum price (ADR-0019 D3)', () {
      HireService priced(int stroops) => HireService(
        hires: rig.hires,
        preparations: rig.preparations,
        relay: rig.service,
        registry: rig.ledger,
        catalog: AgentCatalogService(rig.ledger),
        custody: rig.custodyOf,
        config: HireRelayConfig(env),
        agentOf: (_) async => agentSummary.copyWith(priceUsdcStroops: stroops),
        now: () => rig.clock,
      );

      test('0.09 USDC is refused before anything is stored', () async {
        await expectLater(
          create(priced(900000)),
          throwsA(
            isA<AgentPriceBelowMinimum>().having(
              (e) => e.toApiException().toJson(),
              'transport',
              allOf(
                containsPair('code', 'PriceBelowMinimum'),
                containsPair('details', {
                  'priceUsdcStroops': '900000',
                  'minimumUsdcStroops': '1000000',
                }),
              ),
            ),
          ),
        );
        expect(await rig.hires.findHireByRequest(alice, 'request-1'), isNull);
        expect(rig.codec.built, isEmpty);
      });

      test('0.10 USDC is accepted', () async {
        final result = await create(priced(1000000));
        expect(result.hire.price, 1000000);
      });

      test('a hire stored before the rule can still be retried', () async {
        final first = await create(priced(1000000));
        final again = await create(priced(900000));
        expect(again.hire.id, first.hire.id);
      });
    });

    group('the agent and its payee (#206, I-2)', () {
      HireService withLookup(AgentSummary? Function(int) found) => HireService(
        hires: rig.hires,
        preparations: rig.preparations,
        relay: rig.service,
        registry: rig.ledger,
        catalog: AgentCatalogService(rig.ledger),
        custody: rig.custodyOf,
        config: HireRelayConfig(env),
        agentOf: (id) async => found(id),
        now: () => rig.clock,
      );

      test('the agent comes from the lookup, not the whole catalog', () async {
        // The lookup answers a price the chain does not have: the hire takes
        // it, so the lookup answered and the catalog was not read.
        final fromIndex = agentSummary.copyWith(priceUsdcStroops: 7000000);

        final result = await create(withLookup((_) => fromIndex));

        expect(result.hire.agentId, 7);
        expect(result.hire.price, 7000000);
      });

      test('the payee is read live, not taken from the catalog', () async {
        // The index still has an old wallet; the chain has the current one.
        final stale = agentSummary.copyWith(wallet: stranger);

        await create(withLookup((_) => stale));

        final provider = rig.codec.built.single.spec.args[1];
        String xdr(ScArg arg) => base64Encode(
          encodeInvokeHostFunction(
            contract: StellarConfig.testnet.escrow,
            function: 'create_job',
            args: [arg],
          ),
        );
        expect(
          xdr(provider),
          xdr(ScArg.address(StellarAddress.parse(agentWallet))),
        );
      });

      test('an agent with no wallet on chain is AgentUnavailable', () async {
        rig.ledger.wallets.remove(7);

        await expectLater(
          create(withLookup((_) => agentSummary)),
          throwsA(isA<AgentUnavailable>()),
        );
        expect(rig.hires.all, isEmpty);
      });

      test('an agent the lookup does not know is AgentUnavailable', () async {
        await expectLater(
          create(withLookup((_) => null)),
          throwsA(isA<AgentUnavailable>()),
        );
        expect(rig.hires.all, isEmpty);
      });

      test(
        'a chain outage reading the payee is HireLedgerUnavailable',
        () async {
          rig.ledger.walletError = const LedgerUnavailable('RPC down');

          await expectLater(
            create(withLookup((_) => agentSummary)),
            throwsA(isA<HireLedgerUnavailable>()),
          );
        },
      );
    });

    group('a new request', () {
      test(
        'stores a hire with no status and prepares its create_job',
        () async {
          final result = await create(service);

          final stored = rig.hires.all.single;
          expect(stored.id, result.hire.id);
          expect(stored.consumer, alice);
          expect(stored.agentId, 7);
          expect(stored.price, price);
          expect(stored.manifestVersion, 1);
          expect(stored.input, 'summarise this');
          expect(stored.requestId, 'request-1');
          expect(stored.jobId, isNull);
          expect(result.hire.status, isNull);
          expect(result.hire.agentId, 7);
          expect(result.hire.consumer, alice);
          expect(result.hire.price, price);

          final prepared = result.preparedCreateJob!;
          expect(prepared.purpose, 'createJob');
          expect(prepared.signer, alice);
          final row = (await rig.preparations.findByPreparationId(
            prepared.preparationId,
          ))!;
          expect(row.hireId, result.hire.id);
          expect(row.purpose, SubmissionPurpose.createJob);
          expect(row.transactionHash, prepared.transaction);
        },
      );

      test('expired_at is now plus the configured duration', () async {
        final result = await create(service);

        final expiredAt =
            rig.clock.millisecondsSinceEpoch ~/ 1000 + jobDurationSeconds;
        expect(rig.hires.all.single.expiredAt, expiredAt);
        final row = (await rig.preparations.findByPreparationId(
          result.preparedCreateJob!.preparationId,
        ))!;
        expect(row.jobExpiredAt, expiredAt);
      });

      test(
        'create_job names the agent wallet, consumer, USDC and price',
        () async {
          await create(service);

          final spec = rig.codec.built.single.spec;
          final expiredAt =
              rig.clock.millisecondsSinceEpoch ~/ 1000 + jobDurationSeconds;
          String call(List<ScArg> args) => base64Encode(
            encodeInvokeHostFunction(
              contract: StellarConfig.testnet.escrow,
              function: 'create_job',
              args: args,
            ),
          );
          expect(
            call(spec.args),
            call([
              ScArg.address(rig.wallet),
              ScArg.address(StellarAddress.parse(agentWallet)),
              ScArg.address(rig.wallet),
              ScArg.u64(expiredAt),
              const ScArg.string(''),
              const ScArg.voidValue(),
              const ScArg.u32(7),
              ScArg.address(StellarConfig.testnet.usdcSac),
              const ScArg.i128(price),
            ]),
          );
        },
      );

      test(
        'the first preparation failing persists no hire, and a retry creates it',
        () async {
          rig.accounts.simulationFailure = Puls3ApiException(
            code: 'ChainUnavailable',
            details: {'reason': 'simulationFailed'},
          );

          await expectLater(
            create(service),
            throwsA(
              isA<Puls3ApiException>().having(
                (e) => e.code,
                'code',
                'ChainUnavailable',
              ),
            ),
          );
          expect(rig.hires.all, isEmpty);
          expect(rig.preparations.all, isEmpty);

          rig.accounts.simulationFailure = null;
          final retried = await create(service);

          expect(rig.hires.all.single.id, retried.hire.id);
          expect(retried.preparedCreateJob, isNotNull);
        },
      );
    });

    group('retries with the same requestId', () {
      test('return the existing hire with its current preparation', () async {
        final first = await create(service);

        final again = await create(service);

        expect(again.hire.id, first.hire.id);
        expect(rig.hires.all, hasLength(1));
        expect(
          again.preparedCreateJob!.preparationId,
          first.preparedCreateJob!.preparationId,
        );
        expect(rig.preparations.all, hasLength(1));
      });

      test('prepare a fresh one when the previous expired unused', () async {
        final first = await create(service);
        rig.clock = first.preparedCreateJob!.expiresAt.add(
          const Duration(seconds: 1),
        );

        final again = await create(service);

        expect(again.hire.id, first.hire.id);
        expect(
          again.preparedCreateJob!.preparationId,
          isNot(first.preparedCreateJob!.preparationId),
        );
        final old = (await rig.preparations.findByPreparationId(
          first.preparedCreateJob!.preparationId,
        ))!;
        expect(old.supersededAt, isNotNull);
      });

      test(
        'return no preparation once the create_job is submitted or confirmed',
        () async {
          final first = await create(service);
          final record = await rig.record(
            first.hire.id,
            SubmissionPurpose.createJob,
          );

          final submitted = await create(service);
          await rig.submissions.markConfirmed(record.id);
          final confirmed = await create(service);

          expect(submitted.hire.id, first.hire.id);
          expect(submitted.preparedCreateJob, isNull);
          expect(confirmed.preparedCreateJob, isNull);
        },
      );

      test('prepare again when the submitted create_job failed', () async {
        final first = await create(service);
        // A submit claims the preparation before it stores its record.
        await rig.preparations.claim(first.preparedCreateJob!.preparationId);
        await rig.record(
          first.hire.id,
          SubmissionPurpose.createJob,
          failedWith: SubmissionOutcomeCode.submissionRejected,
        );

        final again = await create(service);

        expect(again.preparedCreateJob, isNotNull);
        expect(
          again.preparedCreateJob!.preparationId,
          isNot(first.preparedCreateJob!.preparationId),
        );
      });

      test(
        'with another agent or input fail IdempotencyKeyReused and change nothing',
        () async {
          await create(service);

          for (final (agentId, input) in [
            (8, 'summarise this'),
            (7, 'something else'),
          ]) {
            await expectLater(
              create(service, agentId: agentId, input: input),
              throwsA(
                isA<Puls3ApiException>().having(
                  (e) => e.code,
                  'code',
                  'IdempotencyKeyReused',
                ),
              ),
            );
          }
          expect(rig.hires.all, hasLength(1));
          expect(rig.preparations.all, hasLength(1));
        },
      );

      test(
        'a lost insert race returns the winner instead of failing',
        () async {
          final racing = _RacingHires(
            const NewHire(
              consumer: alice,
              agentId: 7,
              price: price,
              manifestVersion: 1,
              expiredAt: 1,
              requestId: 'request-1',
              input: 'summarise this',
            ),
          );
          final raced = RelayRig(hires: racing);
          seedAgent(raced);

          final result = await create(serviceOn(raced, env));

          expect(racing.all, hasLength(1));
          expect(result.hire.id, racing.all.single.id);
          expect(result.preparedCreateJob, isNotNull);
        },
      );
    });

    group('the size of a request', () {
      Matcher tooLong = throwsA(
        isA<Puls3ApiException>().having((e) => e.code, 'code', 'InputTooLong'),
      );

      test('an input at the limit is stored, counted in runes', () async {
        final input = '\u{1F600}' * HireService.maxInputLength;

        await create(service, input: input);

        expect(rig.hires.all.single.input, input);
      });

      test('a longer input is InputTooLong and stores nothing', () async {
        await expectLater(
          create(service, input: 'a' * (HireService.maxInputLength + 1)),
          tooLong,
        );

        expect(rig.hires.all, isEmpty);
        expect(rig.codec.built, isEmpty);
      });

      test(
        'a requestId over the limit is refused and stores nothing',
        () async {
          await create(
            service,
            requestId: 'r' * HireService.maxRequestIdLength,
          );

          await expectLater(
            create(
              service,
              requestId: 'r' * (HireService.maxRequestIdLength + 1),
            ),
            throwsA(isA<HireRequestInvalid>()),
          );
          expect(rig.hires.all, hasLength(1));
        },
      );

      test('a hire stored before the limits can still be retried', () async {
        final requestId = 'r' * (HireService.maxRequestIdLength + 1);
        final input = 'a' * (HireService.maxInputLength + 1);
        final stored = await rig.hires.insertHire(
          NewHire(
            consumer: alice,
            agentId: 7,
            price: 5000000,
            manifestVersion: 1,
            expiredAt: 1,
            requestId: requestId,
            input: input,
          ),
        );

        final result = await create(
          service,
          requestId: requestId,
          input: input,
        );

        expect(result.hire.id, stored.id);
        expect(rig.hires.all, hasLength(1));
      });
    });

    test('requestId is scoped per wallet', () async {
      final alices = await create(service);
      final strangers = await create(service, consumer: stranger);

      expect(alices.hire.id, isNot(strangers.hire.id));
      expect(strangers.hire.consumer, stranger);
      expect(rig.hires.all, hasLength(2));
    });

    test('a blank requestId is HireRequestInvalid', () async {
      await expectLater(
        create(service, requestId: ' '),
        throwsA(isA<HireRequestInvalid>()),
      );
      expect(rig.hires.all, isEmpty);
    });

    test(
      'AgentUnavailable when the agent is unknown or has no wallet',
      () async {
        await expectLater(
          create(service, agentId: 99),
          throwsA(isA<AgentUnavailable>().having((e) => e.agentId, 'id', 99)),
        );
        rig.ledger.wallets.remove(7);
        await expectLater(
          // A new service: the catalog of the first one is cached.
          create(serviceOn(rig, env)),
          throwsA(isA<AgentUnavailable>().having((e) => e.agentId, 'id', 7)),
        );
        expect(rig.hires.all, isEmpty);
      },
    );

    test(
      'AgentCannotDeliver when the agent wallet is not custodied',
      () async {
        rig.custodied.remove(agentWallet);

        await expectLater(
          create(service),
          throwsA(
            isA<AgentCannotDeliver>().having((e) => e.agentId, 'id', 7),
          ),
        );
        expect(rig.hires.all, isEmpty);
        expect(rig.preparations.all, isEmpty);
        expect(rig.codec.built, isEmpty);
      },
    );

    HireService withPublication(PublicationLookup unpublished) => HireService(
      hires: rig.hires,
      preparations: rig.preparations,
      relay: rig.service,
      registry: rig.ledger,
      catalog: AgentCatalogService(rig.ledger),
      custody: rig.custodyOf,
      unpublished: unpublished,
      config: HireRelayConfig(env),
      now: () => rig.clock,
    );

    test(
      'AgentCannotDeliver when the agent is an unpublished Studio agent',
      () async {
        await expectLater(
          create(withPublication((ids) async => ids)),
          throwsA(
            isA<AgentCannotDeliver>().having((e) => e.agentId, 'id', 7),
          ),
        );
        expect(rig.hires.all, isEmpty);
        expect(rig.preparations.all, isEmpty);
      },
    );

    test('a published Studio agent is hired', () async {
      await create(withPublication((ids) async => const {}));

      expect(rig.hires.all, hasLength(1));
    });

    test(
      'a legacy testnet agent with only manifestHash and puls3.manifestVersion is hired',
      () async {
        final metadata = rig.ledger.metadata[7]!;
        metadata.remove('puls3.manifestHash');
        metadata['manifestHash'] = Uint8List(32);
        metadata['puls3.manifestVersion'] = utf8Bytes('1');

        final result = await create(service);

        expect(result.hire.agentId, 7);
        expect(result.hire.manifestVersion, 1);
        expect(rig.hires.all, hasLength(1));
      },
    );

    test(
      'HireRequestInvalid when the manifest version is missing or invalid',
      () async {
        final metadata = rig.ledger.metadata[7]!;
        for (final version in [null, 'not-an-int', '0']) {
          version == null
              ? metadata.remove('puls3.manifestVersion')
              : metadata['puls3.manifestVersion'] = utf8Bytes(version);

          await expectLater(
            create(service),
            throwsA(isA<HireRequestInvalid>()),
          );
        }
        expect(rig.hires.all, isEmpty);
      },
    );

    test('HireRequestInvalid on an invalid consumer address', () async {
      await expectLater(
        create(service, consumer: 'not-an-address'),
        throwsA(isA<HireRequestInvalid>()),
      );
      expect(rig.hires.all, isEmpty);
    });

    test('a missing setting fails naming it and persists nothing', () async {
      for (final key in [
        HireRelayConfig.jobDurationKey,
        HireRelayConfig.preparationValidityKey,
        HireRelayConfig.inclusionFeeKey,
      ]) {
        final broken = {...env}..remove(key);
        final bare = RelayRig(environment: broken);
        seedAgent(bare);

        await expectLater(
          create(serviceOn(bare, broken)),
          throwsA(
            isA<HireConfigurationMissing>().having(
              (e) => e.setting,
              'setting',
              key,
            ),
          ),
          reason: key,
        );
        expect(bare.hires.all, isEmpty, reason: key);
        expect(bare.preparations.all, isEmpty, reason: key);
      }
    });

    test('HireLedgerUnavailable when the wallet read fails', () async {
      rig.ledger.walletError = const LedgerUnavailable('Stellar RPC timeout');

      await expectLater(
        create(service),
        throwsA(isA<HireLedgerUnavailable>()),
      );
      expect(rig.hires.all, isEmpty);
    });

    group('hidden agents (#308)', () {
      HireService withHidden(String ids) => HireService(
        hires: rig.hires,
        preparations: rig.preparations,
        relay: rig.service,
        registry: rig.ledger,
        catalog: AgentCatalogService(rig.ledger),
        custody: rig.custodyOf,
        config: HireRelayConfig(env),
        hidden: HiddenAgents.fromEnvironment({hiddenAgentIdsKey: ids}),
        now: () => rig.clock,
      );

      test(
        'a new hire of a hidden agent is refused and stores nothing',
        () async {
          await expectLater(
            create(withHidden('7')),
            throwsA(isA<AgentUnavailable>()),
          );

          expect(rig.hires.all, isEmpty);
          expect(rig.preparations.all, isEmpty);
        },
      );

      test(
        'a repeated request returns the hire created before hiding',
        () async {
          final first = await create(service);

          final again = await create(withHidden('7'));

          expect(again.hire.id, first.hire.id);
        },
      );
    });

    group('launch catalog allowlist (#564)', () {
      HireService withAllowlist(
        Map<String, String> environment, {
        Set<int> studio = const {},
      }) => HireService(
        hires: rig.hires,
        preparations: rig.preparations,
        relay: rig.service,
        registry: rig.ledger,
        catalog: AgentCatalogService(rig.ledger),
        custody: rig.custodyOf,
        config: HireRelayConfig(env),
        allowlist: CatalogAllowlist.fromEnvironment(environment),
        studioAgents: (ids) async => ids.where(studio.contains).toSet(),
        now: () => rig.clock,
      );

      test('rule off allows an agent outside Studio and review', () async {
        final result = await create(withAllowlist(const {}));

        expect(result.hire.agentId, 7);
      });

      test('rule on allows a reviewed id', () async {
        final allowlist = withAllowlist(const {
          catalogAllowlistEnabledKey: 'true',
          reviewedAgentIdsKey: '7',
        });

        final result = await create(allowlist);

        expect(result.hire.agentId, 7);
      });

      test('rule on allows a Studio agent', () async {
        final allowlist = withAllowlist(
          const {
            catalogAllowlistEnabledKey: 'true',
          },
          studio: {7},
        );

        final result = await create(allowlist);

        expect(result.hire.agentId, 7);
      });

      test('rule on refuses any other agent and stores nothing', () async {
        final allowlist = withAllowlist(
          const {
            catalogAllowlistEnabledKey: 'true',
            reviewedAgentIdsKey: '8',
          },
          studio: {8},
        );

        await expectLater(create(allowlist), throwsA(isA<AgentUnavailable>()));
        expect(rig.hires.all, isEmpty);
        expect(rig.preparations.all, isEmpty);
      });

      test(
        'a repeated request returns the hire created before the rule',
        () async {
          final first = await create(service);

          final again = await create(
            withAllowlist(const {catalogAllowlistEnabledKey: 'true'}),
          );

          expect(again.hire.id, first.hire.id);
        },
      );
    });
  });
}
