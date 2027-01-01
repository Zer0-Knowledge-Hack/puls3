import 'dart:convert';
import 'dart:typed_data';

import 'package:puls3_domain/puls3_domain.dart';
import 'package:puls3_server/src/agent/agent_wallet_custody.dart';
import 'package:puls3_server/src/agent/stellar_agent_wallet_custody.dart';
import 'package:puls3_server/src/agent/usdc_trustline.dart';
import 'package:puls3_server/src/chain/submission_ledger.dart';
import 'package:puls3_server/src/generated/protocol.dart'
    hide AgentManifestDraft;
import 'package:puls3_server/src/hire/chain_accounts.dart';
import 'package:puls3_server/src/ledger/envelope_codec.dart';
import 'package:puls3_server/src/ledger/ledger_errors.dart';
import 'package:puls3_server/src/ledger/soroban_rpc_client.dart';
import 'package:puls3_server/src/ledger/stellar_config.dart';
import 'package:puls3_server/src/ledger/strkey.dart';
import 'package:puls3_server/src/ledger/xdr_invoke_encoder.dart';
import 'package:puls3_server/src/studio/auth_entry.dart';
import 'package:puls3_server/src/studio/deploy_chain.dart';
import 'package:puls3_server/src/studio/memory_studio_draft_store.dart';
import 'package:puls3_server/src/studio/registration_call.dart';
import 'package:puls3_server/src/studio/registration_document.dart';
import 'package:puls3_server/src/studio/studio_agent_version.dart';
import 'package:puls3_server/src/studio/studio_deploy_service.dart';
import 'package:puls3_server/src/studio/studio_deploy_store.dart';
import 'package:puls3_server/src/studio/studio_draft_service.dart';
import 'package:puls3_server/src/studio/studio_model_policy.dart';
import 'package:puls3_server/src/runtime/run_manifest.dart';
import 'package:puls3_server/src/runtime/studio_run_manifest_source.dart';
import 'package:test/test.dart';

import '../support/fake_envelope_codec.dart';

const _owner = 'GABKNX5HWXUYTWF6ORIKYO2NHTAPJ67OIF46TPP2IEMVGWXGBQXIHF5H';
const _agent = 'GBRPYHIL2CI3FNQ4BXLFMNDLFJUNPU2HY3ZMFSHONUCEOASW7QC7OX2H';

/// The `latestLedger` the fake simulation reports.
const _latestLedger = 1000;

/// [_latestLedger] plus 300 s of validity at 5 s a ledger plus 60 ledgers.
const _expirationLedger = _latestLedger + 60 + 60;

const _secondPrompt = 'You are a private editor. Never repeat this sentence.';
const _thirdPrompt = 'You are a strict editor. Keep this sentence private.';

void main() {
  late _Rig rig;

  setUp(() => rig = _Rig());

  test(
    'on the public network prepareDeploy refuses before the wallet or '
    'register_full, and again on retry (#659)',
    () async {
      final rig = _Rig(stellar: _publicNetwork);
      final draftId = await rig.saveDraft();

      for (var attempt = 0; attempt < 2; attempt++) {
        await expectLater(
          rig.service.prepareDeploy(owner: rig.owner, draftId: draftId),
          throwsA(
            isA<Puls3ApiException>()
                .having((e) => e.code, 'code', 'AgentPublishingUnavailable')
                .having((e) => e.details, 'details', {
                  'reason': 'publicNetwork',
                })
                .having((e) => e.message, 'message', isNotEmpty),
          ),
        );
      }
      expect(rig.wallets.created, 0);
      expect(rig.codec.built, isEmpty);
      expect(rig.accounts.simulated, isEmpty);
      expect(await rig.deploys.findByDraft(draftId), isNull);
    },
  );

  test(
    'prepareDeploy returns an unsigned register_full for the owner',
    () async {
      final draftId = await rig.saveDraft();

      final row = await rig.service.prepareDeploy(
        owner: rig.owner,
        draftId: draftId,
      );

      expect(row.state, 'awaitingRegistrationSignature');
      expect(row.agentWallet, _agent);
      expect(row.unsignedEnvelopeXdr, isNotEmpty);
      expect(row.registrationHash, hasLength(64));
      expect(row.registrationUri, startsWith('https://puls3.test/registry/'));
      expect(row.manifestSalt, matches(RegExp(r'^[0-9a-f]{64}$')));
      final expectedHash = saltedManifestHash(
        rig.validated,
        decodeManifestSalt(row.manifestSalt!),
      );
      expect(
        row.registrationUri,
        registrationUri(Uri.parse('https://puls3.test'), expectedHash),
      );
      final built = rig.codec.built.single.spec;
      expect(built.function, 'register_full');
      expect(built.source, rig.owner);
      expect(built.contract, StellarConfig.testnet.identityRegistry);
      expect(
        encodeInvokeHostFunction(
          contract: built.contract,
          function: built.function,
          args: built.args,
        ),
        encodeInvokeHostFunction(
          contract: StellarConfig.testnet.identityRegistry,
          function: 'register_full',
          args: registerFullArgs(
            caller: rig.owner,
            agentUri: row.registrationUri,
            manifestHash: expectedHash,
            manifest: rig.validated,
            catalogId: 'studio-$draftId',
          ),
        ),
      );
      expect(rig.sent, isEmpty);
    },
  );

  test(
    'deploying the same manifest twice uses two distinct salts and hashes',
    () async {
      final firstRig = _Rig();
      final secondRig = _Rig();
      final firstDraftId = await firstRig.saveDraft();
      final secondDraftId = await secondRig.saveDraft();

      final first = await firstRig.service.prepareDeploy(
        owner: firstRig.owner,
        draftId: firstDraftId,
      );
      final second = await secondRig.service.prepareDeploy(
        owner: secondRig.owner,
        draftId: secondDraftId,
      );

      expect(first.manifestSalt, matches(RegExp(r'^[0-9a-f]{64}$')));
      expect(second.manifestSalt, matches(RegExp(r'^[0-9a-f]{64}$')));
      expect(first.manifestSalt, isNot(second.manifestSalt));
      expect(first.registrationUri, isNot(second.registrationUri));
    },
  );

  test(
    'submitRegistration keeps the hash and waits for the agent id',
    () async {
      final draftId = await rig.saveDraft();
      final prepared = await rig.service.prepareDeploy(
        owner: rig.owner,
        draftId: draftId,
      );
      rig.transactions.next = const ChainTx(ChainTxStatus.pending);

      final submitted = await rig.service.submitRegistration(
        owner: rig.owner,
        draftId: draftId,
        preparationId: prepared.preparationId!,
        signedTransactionXdr: FakeEnvelopeCodec.sign(
          prepared.unsignedEnvelopeXdr!,
        ),
      );

      expect(submitted.state, 'registrationSubmitted');
      expect(submitted.registrationHash, prepared.registrationHash);
      expect(rig.sent, hasLength(1));
      expect(rig.sentHashes, [prepared.registrationHash]);

      rig.transactions.next = const ChainTx(ChainTxStatus.success, agentId: 42);
      final confirmed = await rig.service.getDeploySession(
        owner: rig.owner,
        draftId: draftId,
      );
      expect(confirmed.state, 'awaitingWalletAuthorization');
      expect(confirmed.registryAgentId, 42);
    },
  );

  test('a draft with a tool that is not listed does not deploy', () async {
    final saved = await rig.drafts.save(
      owner: rig.owner,
      document: {
        ...rig.manifest.toJson(),
        'tools': [
          {'integration': 'tia', 'operation': 'getRoute'},
        ],
      },
    );

    await expectLater(
      rig.service.prepareDeploy(owner: rig.owner, draftId: saved.draftId),
      throwsA(
        isA<InvalidManifest>().having((e) => e.problems, 'problems', [
          ManifestProblem.toolNotListed,
        ]),
      ),
    );
    expect(rig.sent, isEmpty);
    expect(await rig.deploys.findByDraft(saved.draftId), isNull);
  });

  test('prepareWalletAuthorization returns the builder auth entry', () async {
    final draftId = await rig.registered();
    final entry = _addressEntry(rig.owner, expiration: 0);

    rig.accounts.simulation = SimulationData(
      transactionData: base64Encode(const [1, 2, 3, 4]),
      minResourceFee: 50,
      auth: [_sourceEntry(), entry],
      latestLedger: _latestLedger,
    );

    final row = await rig.service.prepareWalletAuthorization(
      owner: rig.owner,
      draftId: draftId,
    );

    expect(row.state, 'awaitingWalletAuthorization');
    final expected = withExpirationLedger(entry, _expirationLedger);
    expect(row.authorizationEntryXdr, expected);
    expect(row.signatureExpirationLedger, _expirationLedger);
    expect(readAuthEntry(expected).covers(rig.owner), isTrue);
    final draft = WalletAuthDraft.parse(row.walletAuthJson!);
    expect(draft.auth, [_sourceEntry(), expected]);
    expect(draft.builderIndex, 1);
    expect(rig.accounts.simulated.last.function, 'set_agent_wallet');
    expect(rig.accounts.simulated.last.source.value, _agent);
  });

  test(
    'the simulated zero expiration becomes the latest ledger plus the window',
    () async {
      final draftId = await rig.registered();
      rig.accounts.simulation = SimulationData(
        transactionData: base64Encode(const [1, 2, 3, 4]),
        minResourceFee: 50,
        auth: [_addressEntry(rig.owner, expiration: 0)],
        latestLedger: 5000,
      );

      final row = await rig.service.prepareWalletAuthorization(
        owner: rig.owner,
        draftId: draftId,
      );

      // 300 s of validity at 5 s per ledger, plus a 60-ledger margin.
      expect(row.signatureExpirationLedger, 5000 + 60 + 60);
      expect(
        readAuthEntry(row.authorizationEntryXdr!).expirationLedger,
        5120,
      );
    },
  );

  test(
    'prepareWalletAuthorization ensures the wallet USDC trustline before '
    'it reads the sequence',
    () async {
      final draftId = await rig.registered();
      rig.accounts.simulation = SimulationData(
        transactionData: base64Encode(const [1, 2, 3, 4]),
        minResourceFee: 50,
        auth: [_addressEntry(rig.owner, expiration: 0)],
        latestLedger: _latestLedger,
      );
      final readsBefore = rig.accounts.sequenceReads;

      await rig.service.prepareWalletAuthorization(
        owner: rig.owner,
        draftId: draftId,
      );

      expect(rig.trustlines.calls, [
        (StellarAddress.parse(_agent), readsBefore),
      ]);
    },
  );

  test('a trustline that cannot be added is a chain error', () async {
    final draftId = await rig.registered();
    rig.accounts.simulation = SimulationData(
      transactionData: base64Encode(const [1, 2, 3, 4]),
      minResourceFee: 50,
      auth: [_addressEntry(rig.owner, expiration: 0)],
      latestLedger: _latestLedger,
    );
    rig.trustlines.failure = const LedgerUnavailable('ChangeTrust failed');

    await expectLater(
      rig.service.prepareWalletAuthorization(
        owner: rig.owner,
        draftId: draftId,
      ),
      throwsA(
        isA<Puls3ApiException>().having(
          (e) => e.code,
          'code',
          'ChainUnavailable',
        ),
      ),
    );
    expect(
      rig.accounts.simulated.where((s) => s.function == 'set_agent_wallet'),
      isEmpty,
    );
  });

  test(
    'prepareDeploy names an agent already registered with the same registration file (#424)',
    () async {
      final draftId = await rig.saveDraft();
      // identity-registry `UriAlreadyRegistered = 100`.
      rig.accounts.failure = const LedgerContractError(
        100,
        'HostError: Error(Contract, #100)',
      );

      await expectLater(
        rig.service.prepareDeploy(owner: rig.owner, draftId: draftId),
        throwsA(
          isA<Puls3ApiException>()
              .having((e) => e.code, 'code', 'AgentAlreadyRegistered')
              .having(
                (e) => e.details?['agentUri'],
                'agentUri',
                startsWith('https://puls3.test/registry/'),
              ),
        ),
      );
    },
  );

  test(
    'prepareDeploy keeps another register_full rejection a chain error',
    () async {
      final draftId = await rig.saveDraft();
      rig.accounts.failure = const LedgerContractError(
        3,
        'HostError: Error(Contract, #3)',
      );

      await expectLater(
        rig.service.prepareDeploy(owner: rig.owner, draftId: draftId),
        throwsA(
          isA<Puls3ApiException>()
              .having((e) => e.code, 'code', 'ChainUnavailable')
              .having(
                (e) => e.details?['reason'],
                'reason',
                'simulationFailed',
              ),
        ),
      );
    },
  );

  test('a simulation without the latest ledger is a chain error', () async {
    final draftId = await rig.registered();
    rig.accounts.simulation = SimulationData(
      transactionData: base64Encode(const [1, 2, 3, 4]),
      minResourceFee: 50,
      auth: [_addressEntry(rig.owner, expiration: 0)],
    );

    await expectLater(
      rig.service.prepareWalletAuthorization(
        owner: rig.owner,
        draftId: draftId,
      ),
      throwsA(
        isA<Puls3ApiException>().having(
          (e) => e.code,
          'code',
          'ChainUnavailable',
        ),
      ),
    );
  });

  test('a changed invocation is rejected before it is signed', () async {
    final draftId = await rig.registered();
    final entry = _addressEntry(rig.owner);
    rig.accounts.simulation = SimulationData(
      transactionData: base64Encode(const [1, 2, 3, 4]),
      minResourceFee: 50,
      auth: [entry],
      latestLedger: _latestLedger,
    );
    final prepared = await rig.service.prepareWalletAuthorization(
      owner: rig.owner,
      draftId: draftId,
    );

    await expectLater(
      rig.service.submitWalletAuthorization(
        owner: rig.owner,
        draftId: draftId,
        preparationId: prepared.preparationId!,
        signedAuthorizationEntryXdr: _addressEntry(
          rig.owner,
          invocation: 7,
          expiration: _expirationLedger,
        ),
      ),
      throwsA(
        isA<Puls3ApiException>().having(
          (e) => e.code,
          'code',
          'InvalidAuthorizationEntry',
        ),
      ),
    );
    expect(rig.sent, hasLength(1));
  });

  test(
    'a confirmed wallet publishes without the prompt and activates it',
    () async {
      final draftId = await rig.registered();
      final entry = _addressEntry(rig.owner);
      rig.accounts.simulation = SimulationData(
        transactionData: base64Encode(const [1, 2, 3, 4]),
        minResourceFee: 50,
        auth: [entry],
        latestLedger: _latestLedger,
      );
      final prepared = await rig.service.prepareWalletAuthorization(
        owner: rig.owner,
        draftId: draftId,
      );
      rig.transactions.next = const ChainTx(ChainTxStatus.success);

      final row = await rig.service.submitWalletAuthorization(
        owner: rig.owner,
        draftId: draftId,
        preparationId: prepared.preparationId!,
        signedAuthorizationEntryXdr: _signedAddressEntry(
          rig.owner,
          expiration: _expirationLedger,
        ),
      );

      expect(row.state, 'active');
      expect(rig.assembler.specs.last.function, 'set_agent_wallet');
      expect(
        rig.codec.built.last.sim.auth,
        contains(_signedAddressEntry(rig.owner, expiration: _expirationLedger)),
      );
      final document = jsonEncode(registrationDocument(rig.validated));
      expect(document.contains(rig.validated.systemPrompt), isFalse);
      expect(document.contains(row.manifestSalt!), isFalse);
      expect(document, contains('https://puls3.org'));
      final v1 = await rig.versions.find(42, 1);
      expect(v1!.manifestSalt, row.manifestSalt);
      final recomputed = saltedManifestHash(
        rig.validated,
        decodeManifestSalt(v1.manifestSalt!),
      );
      expect(
        row.registrationUri,
        registrationUri(Uri.parse('https://puls3.test'), recomputed),
      );
      final source = StudioRunManifestSource(
        lookup: (agentId, version) async {
          final found = await rig.versions.find(agentId, version);
          if (found == null) return null;
          return (manifestJson: found.manifestJson, owner: found.owner);
        },
        fallback: _MissingManifests(),
      );
      final run = await source.find(42, 1);
      expect(run, isA<OwnedRunManifest>());
      expect(run!.systemPrompt, rig.validated.systemPrompt);
      expect((run as OwnedRunManifest).owner, _owner);
    },
  );

  test('a new version keeps the agent and the previous snapshot', () async {
    final draftId = await rig.active();
    final first = await rig.deploys.findByDraft(draftId);
    const nextPrompt = 'You are a private editor. Never repeat this sentence.';
    final edited = AgentManifestDraft(
      name: rig.manifest.name,
      description: rig.manifest.description,
      skills: rig.manifest.skills,
      model: rig.manifest.model,
      systemPrompt: nextPrompt,
      inputType: rig.manifest.inputType,
      inputMaxChars: rig.manifest.inputMaxChars,
      outputType: rig.manifest.outputType,
      outputMaxChars: rig.manifest.outputMaxChars,
      price: rig.manifest.price,
    );
    await rig.drafts.save(
      owner: rig.owner,
      document: edited.toJson(),
      draftId: draftId,
      overwrite: true,
    );
    rig.accounts.simulation = const SimulationData(
      transactionData: 'AQIDBA==',
      minResourceFee: 20,
    );
    rig.codec.built.clear();

    final prepared = await rig.service.prepareDeploy(
      owner: rig.owner,
      draftId: draftId,
    );

    expect(prepared.state, 'awaitingRegistrationSignature');
    expect(prepared.registryAgentId, 42);
    expect(prepared.agentWallet, first!.agentWallet);
    expect(prepared.registrationUri, first.registrationUri);
    expect(prepared.registrationHash, first.registrationHash);
    expect(prepared.manifestSalt, first.manifestSalt);
    final update = versionUpdateOf(prepared.walletAuthJson);
    expect(update, isNotNull);
    expect(update!.manifestSalt, matches(RegExp(r'^[0-9a-f]{64}$')));
    expect(update.manifestSalt, isNot(first.manifestSalt));
    final editedV2 = edited.validate(
      studioServerModelPolicy,
      ManifestVersion(2),
    );
    final expectedV2Hash = saltedManifestHash(
      editedV2,
      decodeManifestSalt(update.manifestSalt!),
    );
    final hashUpdate = rig.codec.built.single.spec;
    expect(hashUpdate.function, 'set_metadata');
    expect(hashUpdate.source, rig.owner);
    expect(
      encodeInvokeHostFunction(
        contract: hashUpdate.contract,
        function: hashUpdate.function,
        args: hashUpdate.args,
      ),
      encodeInvokeHostFunction(
        contract: StellarConfig.testnet.identityRegistry,
        function: 'set_metadata',
        args: setMetadataArgs(
          caller: rig.owner,
          agentId: 42,
          key: 'puls3.manifestHash',
          value: expectedV2Hash,
        ),
      ),
    );

    rig.transactions.next = const ChainTx(ChainTxStatus.success);
    final versionStep = await rig.service.submitRegistration(
      owner: rig.owner,
      draftId: draftId,
      preparationId: prepared.preparationId!,
      signedTransactionXdr: FakeEnvelopeCodec.sign(
        prepared.unsignedEnvelopeXdr!,
      ),
    );
    expect(versionStep.state, 'awaitingWalletAuthorization');
    final versionUpdate = rig.codec.built.last.spec;
    expect(
      encodeInvokeHostFunction(
        contract: versionUpdate.contract,
        function: versionUpdate.function,
        args: versionUpdate.args,
      ),
      encodeInvokeHostFunction(
        contract: StellarConfig.testnet.identityRegistry,
        function: 'set_metadata',
        args: setMetadataArgs(
          caller: rig.owner,
          agentId: 42,
          key: 'puls3.manifestVersion',
          value: Uint8List.fromList(utf8.encode('2')),
        ),
      ),
    );

    rig.transactions.next = const ChainTx(ChainTxStatus.success);
    final live = await rig.service.submitWalletAuthorization(
      owner: rig.owner,
      draftId: draftId,
      preparationId: versionStep.preparationId!,
      signedAuthorizationEntryXdr: FakeEnvelopeCodec.sign(
        versionStep.unsignedEnvelopeXdr!,
      ),
    );

    expect(live.state, 'active');
    expect(live.registryAgentId, 42);
    expect(live.manifestSalt, update.manifestSalt);
    expect((await rig.versions.find(42, 1))!.manifestSalt, first.manifestSalt);
    expect((await rig.versions.find(42, 2))!.manifestSalt, update.manifestSalt);
    expect(
      rig.codec.built.where((call) => call.spec.function == 'register_full'),
      isEmpty,
    );
    final source = StudioRunManifestSource(
      lookup: (agentId, version) async {
        final found = await rig.versions.find(agentId, version);
        if (found == null) return null;
        return (manifestJson: found.manifestJson, owner: found.owner);
      },
      fallback: _MissingManifests(),
    );
    final previous = await source.find(42, 1);
    final next = await source.find(42, 2);
    expect(previous!.systemPrompt, rig.validated.systemPrompt);
    expect(next!.systemPrompt, nextPrompt);
    final document = jsonEncode(
      registrationDocument(
        edited.validate(studioServerModelPolicy, ManifestVersion(2)),
      ),
    );
    expect(document.contains(nextPrompt), isFalse);
    expect(document, contains('"manifestVersion":2'));
  });

  test(
    'retrying a version whose hash is on chain reuses the manifest salt',
    () async {
      final draftId = await rig.active();
      final failed = await rig.failVersionStep(draftId, _secondPrompt);
      final update = versionUpdateOf(failed.walletAuthJson)!;

      final retried = await rig.service.prepareDeploy(
        owner: rig.owner,
        draftId: draftId,
      );

      expect(retried.state, 'awaitingRegistrationSignature');
      final retry = versionUpdateOf(retried.walletAuthJson)!;
      expect(retry.manifestSalt, update.manifestSalt);
      expect(retry.version, update.version);
    },
  );

  test(
    'the salt of the hash on chain is kept until a new hash confirms',
    () async {
      final draftId = await rig.active();
      final failed = await rig.failVersionStep(draftId, _secondPrompt);
      final onChain = versionUpdateOf(failed.walletAuthJson)!;

      await rig.editPrompt(draftId, _thirdPrompt);
      final edited = await rig.service.prepareDeploy(
        owner: rig.owner,
        draftId: draftId,
      );
      final pending = versionUpdateOf(edited.walletAuthJson)!;
      expect(pending.manifestSalt, isNot(onChain.manifestSalt));
      expect(pending.onChain!.manifestSalt, onChain.manifestSalt);
      expect(pending.onChain!.manifestJson, onChain.manifestJson);

      await rig.editPrompt(draftId, _secondPrompt);
      rig.transactions.next = const ChainTx(ChainTxStatus.failed);
      await rig.service.submitRegistration(
        owner: rig.owner,
        draftId: draftId,
        preparationId: edited.preparationId!,
        signedTransactionXdr: FakeEnvelopeCodec.sign(
          edited.unsignedEnvelopeXdr!,
        ),
      );
      final reverted = await rig.service.prepareDeploy(
        owner: rig.owner,
        draftId: draftId,
      );
      expect(
        versionUpdateOf(reverted.walletAuthJson)!.manifestSalt,
        onChain.manifestSalt,
      );

      rig.transactions.next = const ChainTx(ChainTxStatus.success);
      final confirmed = await rig.service.submitRegistration(
        owner: rig.owner,
        draftId: draftId,
        preparationId: reverted.preparationId!,
        signedTransactionXdr: FakeEnvelopeCodec.sign(
          reverted.unsignedEnvelopeXdr!,
        ),
      );
      final now = versionUpdateOf(confirmed.walletAuthJson)!;
      expect(now.onChain!.manifestSalt, now.manifestSalt);
    },
  );

  test('an expired hash step is prepared again and completes', () async {
    final draftId = await rig.active();
    final expired = await rig.prepareUpdate(draftId, _secondPrompt);
    rig.clock = rig.clock.add(const Duration(days: 1));

    final prepared = await rig.service.prepareDeploy(
      owner: rig.owner,
      draftId: draftId,
    );

    expect(prepared.state, 'awaitingRegistrationSignature');
    expect(prepared.expiresAt!.isAfter(rig.clock), isTrue);
    expect(
      versionUpdateOf(prepared.walletAuthJson)!.manifestSalt,
      versionUpdateOf(expired.walletAuthJson)!.manifestSalt,
    );
    final live = await rig.confirmVersion(
      draftId,
      await rig.confirmHash(draftId, prepared),
    );
    expect(live.state, 'active');
    expect((await rig.versions.find(42, 2)), isNotNull);
  });

  test(
    'an expired version step is prepared again with the salt on chain',
    () async {
      final draftId = await rig.active();
      final versionStep = await rig.confirmHash(
        draftId,
        await rig.prepareUpdate(draftId, _secondPrompt),
      );
      final onChain = versionUpdateOf(versionStep.walletAuthJson)!.onChain!;
      rig.clock = rig.clock.add(const Duration(days: 1));
      rig.codec.built.clear();

      final prepared = await rig.service.prepareDeploy(
        owner: rig.owner,
        draftId: draftId,
      );

      expect(prepared.state, 'awaitingRegistrationSignature');
      expect(prepared.expiresAt!.isAfter(rig.clock), isTrue);
      final update = versionUpdateOf(prepared.walletAuthJson)!;
      expect(update.manifestSalt, onChain.manifestSalt);
      expect(update.onChain!.manifestSalt, onChain.manifestSalt);
      final spec = rig.codec.built.single.spec;
      final hash = saltedManifestHash(
        AgentManifestDraft.fromJson(
          jsonDecode(onChain.manifestJson),
        ).validate(studioServerModelPolicy, ManifestVersion(2)),
        decodeManifestSalt(onChain.manifestSalt),
      );
      expect(
        encodeInvokeHostFunction(
          contract: spec.contract,
          function: spec.function,
          args: spec.args,
        ),
        encodeInvokeHostFunction(
          contract: StellarConfig.testnet.identityRegistry,
          function: 'set_metadata',
          args: setMetadataArgs(
            caller: rig.owner,
            agentId: 42,
            key: 'puls3.manifestHash',
            value: hash,
          ),
        ),
      );
      final live = await rig.confirmVersion(
        draftId,
        await rig.confirmHash(draftId, prepared),
      );
      expect(live.state, 'active');
      expect(live.manifestSalt, onChain.manifestSalt);
    },
  );

  test(
    'an expired update is prepared again after the edit is undone',
    () async {
      final draftId = await rig.active();
      await rig.confirmHash(
        draftId,
        await rig.prepareUpdate(draftId, _secondPrompt),
      );
      await rig.editPrompt(draftId, rig.manifest.systemPrompt!);
      rig.clock = rig.clock.add(const Duration(days: 1));

      final prepared = await rig.service.prepareDeploy(
        owner: rig.owner,
        draftId: draftId,
      );

      expect(prepared.state, 'awaitingRegistrationSignature');
      expect(prepared.expiresAt!.isAfter(rig.clock), isTrue);
    },
  );

  test('a pending update that has not expired is reused', () async {
    final draftId = await rig.active();
    final hashStep = await rig.prepareUpdate(draftId, _secondPrompt);
    rig.clock = rig.clock.add(const Duration(seconds: 299));
    rig.codec.built.clear();

    final again = await rig.service.prepareDeploy(
      owner: rig.owner,
      draftId: draftId,
    );
    expect(again.unsignedEnvelopeXdr, hashStep.unsignedEnvelopeXdr);
    expect(rig.codec.built, isEmpty);

    final versionStep = await rig.confirmHash(draftId, again);
    rig.codec.built.clear();
    final same = await rig.service.prepareDeploy(
      owner: rig.owner,
      draftId: draftId,
    );
    expect(same.state, 'awaitingWalletAuthorization');
    expect(same.unsignedEnvelopeXdr, versionStep.unsignedEnvelopeXdr);
    expect(rig.codec.built, isEmpty);
  });

  test('a submitted update is never prepared again while pending', () async {
    final draftId = await rig.active();
    final hashStep = await rig.prepareUpdate(draftId, _secondPrompt);
    rig.transactions.next = const ChainTx(ChainTxStatus.pending);
    await rig.service.submitRegistration(
      owner: rig.owner,
      draftId: draftId,
      preparationId: hashStep.preparationId!,
      signedTransactionXdr: FakeEnvelopeCodec.sign(
        hashStep.unsignedEnvelopeXdr!,
      ),
    );
    rig.clock = rig.clock.add(const Duration(days: 1));
    rig.codec.built.clear();

    final submitted = await rig.service.prepareDeploy(
      owner: rig.owner,
      draftId: draftId,
    );
    expect(submitted.state, 'registrationSubmitted');
    expect(rig.codec.built, isEmpty);

    rig.transactions.next = const ChainTx(ChainTxStatus.success);
    final versionStep = await rig.service.getDeploySession(
      owner: rig.owner,
      draftId: draftId,
    );
    rig.transactions.next = const ChainTx(ChainTxStatus.pending);
    await rig.service.submitWalletAuthorization(
      owner: rig.owner,
      draftId: draftId,
      preparationId: versionStep.preparationId!,
      signedAuthorizationEntryXdr: FakeEnvelopeCodec.sign(
        versionStep.unsignedEnvelopeXdr!,
      ),
    );
    rig.clock = rig.clock.add(const Duration(days: 1));
    rig.codec.built.clear();

    final waiting = await rig.service.prepareDeploy(
      owner: rig.owner,
      draftId: draftId,
    );
    expect(waiting.state, 'walletAuthorizationSubmitted');
    expect(rig.codec.built, isEmpty);
  });
}

String _sourceEntry() => base64Encode((XdrWriter()..uint32(0)).bytes);

String _addressEntry(
  StellarAddress account, {
  int invocation = 0x10,
  int expiration = 100,
}) {
  final out = XdrWriter()
    ..uint32(1)
    ..uint32(0)
    ..uint32(0)
    ..opaque(rawKey(account))
    ..int64(9)
    ..uint32(expiration)
    ..uint32(1)
    ..uint32(invocation);
  return base64Encode(out.bytes);
}

String _signedAddressEntry(
  StellarAddress account, {
  int expiration = 100,
}) {
  final out = XdrWriter()
    ..uint32(1)
    ..uint32(0)
    ..uint32(0)
    ..opaque(rawKey(account))
    ..int64(9)
    ..uint32(expiration)
    ..uint32(3)
    ..uint32(1)
    ..uint32(0x10);
  return base64Encode(out.bytes);
}

final class _Rig {
  _Rig({StellarConfig? stellar}) {
    drafts = StudioDraftService(MemoryStudioDraftStore());
    deploys = MemoryStudioDeployStore();
    versions = MemoryAgentVersionStore();
    codec = FakeEnvelopeCodec();
    assembler = _Assembler(codec);
    accounts = _Accounts();
    transactions = _Transactions();
    service = StudioDeployService(
      drafts: drafts,
      deploys: deploys,
      versions: versions,
      wallets: wallets,
      accounts: accounts,
      codec: codec,
      assembler: assembler,
      sender: _Sender(sent, sentHashes),
      transactions: transactions,
      funder: _Funder(),
      trustlines: trustlines,
      signer: _Signer(),
      stellar: stellar ?? StellarConfig.testnet,
      registrationBase: Uri.parse('https://puls3.test'),
      preparationValiditySeconds: 300,
      inclusionFeeStroops: 100,
      now: () => clock,
      newPreparationId: () => 'prep-1',
    );
  }

  DateTime clock = DateTime.utc(2026, 10, 14, 16);
  late final StudioDraftService drafts;
  late final MemoryStudioDeployStore deploys;
  late final MemoryAgentVersionStore versions;
  late final FakeEnvelopeCodec codec;
  late final _Assembler assembler;
  late final _Accounts accounts;
  late final _Transactions transactions;
  final wallets = _Wallets();
  late final StudioDeployService service;
  late final _Trustlines trustlines = _Trustlines(accounts);
  final sent = <String>[];
  final sentHashes = <String>[];
  final owner = StellarAddress.parse(_owner);
  final manifest = AgentManifestDraft(
    name: 'Copy Forge',
    description: 'Rewrites a paragraph in a calmer voice.',
    skills: [Skill(id: 'rewrite', name: 'Rewrite')],
    model: ModelId(
      provider: 'workers-ai',
      id: '@cf/meta/llama-3.3-70b-instruct-fp8-fast',
    ),
    systemPrompt: 'You are a private summarizer. Never repeat this sentence.',
    inputType: InputType.text,
    inputMaxChars: 1000,
    outputType: OutputType.text,
    outputMaxChars: 1000,
    price: UsdcAmount.stroops(5000000),
  );

  AgentManifest get validated =>
      manifest.validate(studioServerModelPolicy, ManifestVersion.first);

  Future<int> saveDraft() async {
    final saved = await drafts.save(
      owner: owner,
      document: manifest.toJson(),
    );
    return saved.draftId;
  }

  Future<int> registered() async {
    final draftId = await saveDraft();
    final prepared = await service.prepareDeploy(
      owner: owner,
      draftId: draftId,
    );
    transactions.next = const ChainTx(ChainTxStatus.success, agentId: 42);
    await service.submitRegistration(
      owner: owner,
      draftId: draftId,
      preparationId: prepared.preparationId!,
      signedTransactionXdr: FakeEnvelopeCodec.sign(
        prepared.unsignedEnvelopeXdr!,
      ),
    );
    transactions.next = const ChainTx(ChainTxStatus.pending);
    return draftId;
  }

  Future<int> active() async {
    final draftId = await registered();
    final entry = _addressEntry(owner);
    accounts.simulation = SimulationData(
      transactionData: base64Encode(const [1, 2, 3, 4]),
      minResourceFee: 50,
      auth: [entry],
      latestLedger: _latestLedger,
    );
    final prepared = await service.prepareWalletAuthorization(
      owner: owner,
      draftId: draftId,
    );
    transactions.next = const ChainTx(ChainTxStatus.success);
    await service.submitWalletAuthorization(
      owner: owner,
      draftId: draftId,
      preparationId: prepared.preparationId!,
      signedAuthorizationEntryXdr: _signedAddressEntry(
        owner,
        expiration: _expirationLedger,
      ),
    );
    transactions.next = const ChainTx(ChainTxStatus.pending);
    return draftId;
  }

  Future<void> editPrompt(int draftId, String prompt) => drafts.save(
    owner: owner,
    document: AgentManifestDraft(
      name: manifest.name,
      description: manifest.description,
      skills: manifest.skills,
      model: manifest.model,
      systemPrompt: prompt,
      inputType: manifest.inputType,
      inputMaxChars: manifest.inputMaxChars,
      outputType: manifest.outputType,
      outputMaxChars: manifest.outputMaxChars,
      price: manifest.price,
    ).toJson(),
    draftId: draftId,
    overwrite: true,
  );

  Future<StudioDeployRow> prepareUpdate(int draftId, String prompt) async {
    await editPrompt(draftId, prompt);
    accounts.simulation = const SimulationData(
      transactionData: 'AQIDBA==',
      minResourceFee: 20,
    );
    return service.prepareDeploy(owner: owner, draftId: draftId);
  }

  Future<StudioDeployRow> confirmHash(int draftId, StudioDeployRow row) {
    transactions.next = const ChainTx(ChainTxStatus.success);
    return service.submitRegistration(
      owner: owner,
      draftId: draftId,
      preparationId: row.preparationId!,
      signedTransactionXdr: FakeEnvelopeCodec.sign(row.unsignedEnvelopeXdr!),
    );
  }

  Future<StudioDeployRow> confirmVersion(int draftId, StudioDeployRow row) {
    transactions.next = const ChainTx(ChainTxStatus.success);
    return service.submitWalletAuthorization(
      owner: owner,
      draftId: draftId,
      preparationId: row.preparationId!,
      signedAuthorizationEntryXdr: FakeEnvelopeCodec.sign(
        row.unsignedEnvelopeXdr!,
      ),
    );
  }

  /// Confirms the hash transaction of a new version and fails the version one.
  Future<StudioDeployRow> failVersionStep(int draftId, String prompt) async {
    await editPrompt(draftId, prompt);
    accounts.simulation = const SimulationData(
      transactionData: 'AQIDBA==',
      minResourceFee: 20,
    );
    final prepared = await service.prepareDeploy(
      owner: owner,
      draftId: draftId,
    );
    transactions.next = const ChainTx(ChainTxStatus.success);
    final versionStep = await service.submitRegistration(
      owner: owner,
      draftId: draftId,
      preparationId: prepared.preparationId!,
      signedTransactionXdr: FakeEnvelopeCodec.sign(
        prepared.unsignedEnvelopeXdr!,
      ),
    );
    transactions.next = const ChainTx(ChainTxStatus.failed);
    return service.submitWalletAuthorization(
      owner: owner,
      draftId: draftId,
      preparationId: versionStep.preparationId!,
      signedAuthorizationEntryXdr: FakeEnvelopeCodec.sign(
        versionStep.unsignedEnvelopeXdr!,
      ),
    );
  }
}

final class _MissingManifests implements RunManifestSource {
  @override
  Future<RunManifest?> find(int agentId, int manifestVersion) async => null;
}

final class _Wallets implements AgentWalletCustody {
  int created = 0;

  @override
  Future<StellarAddress> create({
    required StellarAddress owner,
    required String idempotencyKey,
  }) async {
    created++;
    return StellarAddress.parse(_agent);
  }
}

/// [StellarConfig.testnet] with the public passphrase.
final _publicNetwork = StellarConfig(
  rpcUrl: StellarConfig.testnet.rpcUrl,
  networkPassphrase: publicNetworkPassphrase,
  usdcSac: StellarConfig.testnet.usdcSac,
  identityRegistry: StellarConfig.testnet.identityRegistry,
  escrow: StellarConfig.testnet.escrow,
  simulationSource: StellarConfig.testnet.simulationSource,
);

final class _Accounts implements ChainAccounts {
  SimulationData simulation = const SimulationData(
    transactionData: 'AQIDBA==',
    minResourceFee: 20,
  );
  final simulated = <EnvelopeSpec>[];
  int sequenceReads = 0;

  /// The rejection the next simulations raise, as the RPC client raises it.
  LedgerException? failure;

  @override
  Future<int> sequenceOf(StellarAddress account) async {
    sequenceReads++;
    return 10;
  }

  @override
  Future<SimulationData> simulate(EnvelopeSpec spec) async {
    simulated.add(spec);
    final failure = this.failure;
    if (failure != null) throw failure;
    return simulation;
  }

  @override
  Future<SimulationData> simulateRaw(EnvelopeSpec spec) => simulate(spec);

  @override
  Future<AccountAuthority?> authorityOf(StellarAddress account) async =>
      const AccountAuthority(masterWeight: 1, mediumThreshold: 0, signers: {});
}

final class _Assembler implements AddressAuthAssembler {
  _Assembler(this.codec);

  final FakeEnvelopeCodec codec;
  final specs = <EnvelopeSpec>[];

  @override
  PreparedEnvelope assembleAllowingAddressAuth(
    EnvelopeSpec spec,
    SimulationData sim,
  ) {
    specs.add(spec);
    return codec.build(spec, sim);
  }
}

final class _Sender implements SubmissionLedger {
  _Sender(this.sent, this.sentHashes);

  final List<String> sent;

  /// The expected hash of every send, in call order.
  final List<String> sentHashes;

  @override
  Future<TransactionLookup> lookup(String hash) => throw UnimplementedError();

  @override
  Future<SendTransactionResult> resend(
    String envelopeXdr,
    String expectedHash,
  ) async {
    sent.add(envelopeXdr);
    sentHashes.add(expectedHash);
    return SendTransactionResult(
      status: SendTransactionStatus.pending,
      hash: expectedHash,
    );
  }
}

final class _Transactions implements ChainTxReader {
  ChainTx next = const ChainTx(ChainTxStatus.pending);

  @override
  Future<ChainTx> read(String hash) async => next;
}

final class _Funder implements AccountFunder {
  @override
  Future<void> fund(StellarAddress account) async {}
}

final class _Trustlines implements TrustlineEnsurer {
  _Trustlines(this.accounts);

  final _Accounts accounts;
  LedgerException? failure;

  /// The wallet of each call, and how many sequence reads came before it.
  final calls = <(StellarAddress, int)>[];

  @override
  Future<bool> ensure(StellarAddress account) async {
    calls.add((account, accounts.sequenceReads));
    if (failure case final failure?) throw failure;
    return true;
  }
}

final class _Signer implements AgentEnvelopeSigner {
  @override
  Future<String> sign(
    PreparedEnvelope envelope,
    StellarAddress address,
  ) async => 'signed';
}
