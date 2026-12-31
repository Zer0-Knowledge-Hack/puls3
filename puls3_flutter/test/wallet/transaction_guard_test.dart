import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:puls3_flutter/src/domain/stellar_explorer.dart';
import 'package:puls3_flutter/src/wallet/expected_call.dart';
import 'package:puls3_flutter/src/wallet/stellar_chain.dart';
import 'package:puls3_flutter/src/wallet/transaction_guard.dart';
import 'package:puls3_flutter/src/wallet/wallet_port.dart';
import 'package:stellar_flutter_sdk/stellar_flutter_sdk.dart';

const _agentId = 42;
const _price = 5000000;
const _reserve = 2000000;
const _other = 'CDLZFC3SYJYDZT7K67VZ75HPJVIEUVNIXF47ZG2FB2RMQQVU2HHGCYSC';
final _now = DateTime.utc(2026, 12, 29, 12);
const _job = 9;
final _jobId = BigInt.from(_job);

class _FakeChain implements StellarChain {
  EscrowJob? job;
  RegisteredAgent agent = const RegisteredAgent(
    catalogId: 'studio-7',
    manifestVersion: 1,
  );
  bool down = false;
  final reads = <(String, BigInt)>[];

  @override
  Future<int> latestLedger() async => 1;

  @override
  Future<RegisteredAgent> registeredAgent(String registry, int agentId) async {
    expect((registry, agentId), (testnetIdentityRegistryAddress, _agentId));
    return down ? throw const WalletLedgerUnavailable() : agent;
  }

  @override
  Future<EscrowJob?> escrowJob(String escrow, BigInt jobId) async {
    reads.add((escrow, jobId));
    if (down) throw const WalletLedgerUnavailable();
    return job;
  }
}

XdrSCVal _account(String id) => Address.forAccountId(id).toXdrSCVal();
XdrSCVal _contract(String id) => Address.forContractId(id).toXdrSCVal();
XdrSCVal _amount(int value) =>
    XdrSCVal.forI128Parts(BigInt.zero, BigInt.from(value));
XdrSCVal _bytes(String text) => XdrSCVal.forBytes(utf8.encode(text));

void main() {
  final signer = KeyPair.random().accountId;
  final stranger = KeyPair.random().accountId;
  final provider = KeyPair.random().accountId;
  late _FakeChain chain;
  late TransactionGuard guard;

  EscrowJob job({
    String? client,
    String? evaluator,
    int agentId = _agentId,
    int budget = _price,
    String token = testnetUsdcAddress,
    String? result,
  }) => EscrowJob(
    client: client ?? signer,
    evaluator: evaluator ?? signer,
    agentId: agentId,
    token: token,
    budgetUsdcStroops: BigInt.from(budget),
    deliverable: result == null
        ? null
        : Util.bytesToHex(Util.hash(utf8.encode(result))).toLowerCase(),
  );

  setUp(() {
    chain = _FakeChain()..job = job();
    guard = TransactionGuard(chain: chain, now: () => _now);
  });

  SorobanAuthorizedInvocation invocation(
    String contract,
    String function,
    List<XdrSCVal> args, [
    List<SorobanAuthorizedInvocation> nested = const [],
  ]) => SorobanAuthorizedInvocation(
    SorobanAuthorizedFunction.forContractFunction(
      Address.forContractId(contract),
      function,
      args,
    ),
    subInvocations: nested,
  );

  /// A server-prepared call, valid for 10 minutes. By default its only
  /// authorization is the signer's own, for the call itself.
  Transaction call(
    String contract,
    String function,
    List<XdrSCVal> args, {
    List<SorobanAuthorizedInvocation> nested = const [],
    List<SorobanAuthorizationEntry>? auth,
    Duration? validity = const Duration(minutes: 10),
    int fee = 100000,
    int operations = 1,
    Memo? memo,
  }) {
    final builder = TransactionBuilder(Account(signer, BigInt.one))
      ..setMaxOperationFee(fee);
    if (memo != null) builder.addMemo(memo);
    for (var i = 0; i < operations; i++) {
      builder.addOperation(
        InvokeHostFuncOpBuilder(
          InvokeContractHostFunction(contract, function, arguments: args),
          auth:
              auth ??
              [
                SorobanAuthorizationEntry(
                  SorobanCredentials.forSourceAccount(),
                  invocation(contract, function, args, nested),
                ),
              ],
        ).build(),
      );
    }
    if (validity != null) {
      builder.addPreconditions(
        TransactionPreconditions()
          ..timeBounds = TimeBounds(
            0,
            _now.add(validity).millisecondsSinceEpoch ~/ 1000,
          ),
      );
    }
    // Read back like the wallet reads the server's envelope.
    return AbstractTransaction.fromEnvelopeXdrString(
          builder.build().toEnvelopeXdrBase64(),
        )
        as Transaction;
  }

  Future<void> accepts(Transaction tx, ExpectedCall expected) =>
      guard.check(tx, expected, signer);

  Future<void> refuses(Transaction tx, ExpectedCall expected) => expectLater(
    () => guard.check(tx, expected, signer),
    throwsA(isA<WalletInvalidPayload>()),
  );

  /// [args] with the argument at [index] replaced.
  List<XdrSCVal> but(List<XdrSCVal> args, int index, XdrSCVal value) =>
      [...args]..[index] = value;

  test('the contract ids are the testnet deployment', () {
    final deployment =
        jsonDecode(
              File('../contracts/deployments/testnet.json').readAsStringSync(),
            )
            as Map<String, dynamic>;
    String id(String name) => (deployment[name] as Map)['contract_id'];
    expect(testnetEscrowContractAddress, id('escrow'));
    expect(testnetIdentityRegistryAddress, id('identity_registry'));
    expect(testnetReputationRegistryAddress, id('reputation_registry'));
    expect(
      jsonEncode((deployment['escrow'] as Map)['allowed_tokens']),
      contains(testnetUsdcAddress),
    );
  });

  group('every contract call', () {
    final args = [XdrSCVal.forU64(_jobId)];
    const expected = ClaimRefundCall(jobId: _job);
    Transaction refund({
      Duration? validity = const Duration(minutes: 10),
      int fee = 100000,
      int operations = 1,
      List<SorobanAuthorizationEntry>? auth,
    }) => call(
      testnetEscrowContractAddress,
      'claim_refund',
      args,
      validity: validity,
      fee: fee,
      operations: operations,
      auth: auth,
    );

    test('accepts a refund, with or without authorizations', () async {
      await accepts(refund(), expected);
      await accepts(refund(auth: []), expected);
    });

    test('refuses other contracts, functions and argument counts', () async {
      await refuses(call(_other, 'claim_refund', args), expected);
      await refuses(
        call(testnetEscrowContractAddress, 'release', args),
        expected,
      );
      await refuses(
        call(testnetEscrowContractAddress, 'claim_refund', [...args, ...args]),
        expected,
      );
    });

    test('refuses a second operation', () async {
      await refuses(refund(operations: 2), expected);
    });

    test('caps the network fee', () async {
      await accepts(refund(fee: maxFeeStroops), expected);
      await refuses(refund(fee: maxFeeStroops + 1), expected);
    });

    test('refuses a memo', () async {
      final tx = call(
        testnetEscrowContractAddress,
        'claim_refund',
        args,
        memo: Memo.text('hello'),
      );
      await refuses(tx, expected);
    });

    test('says when the only problem is that it expired', () async {
      for (final (validity, expired) in [
        (Duration.zero, isTrue),
        (null, isFalse),
        (maxValidity * 2, isFalse),
      ]) {
        await expectLater(
          () => guard.check(refund(validity: validity), expected, signer),
          throwsA(
            isA<WalletInvalidPayload>().having(
              (e) => e is WalletPayloadExpired,
              'expired',
              expired,
            ),
          ),
        );
      }
    });

    test('refuses expired, endless and too long validity', () async {
      await accepts(refund(validity: maxValidity), expected);
      for (final validity in [
        null,
        Duration.zero,
        const Duration(minutes: -1),
        maxValidity + const Duration(seconds: 1),
        const Duration(days: 3650000),
      ]) {
        await refuses(refund(validity: validity), expected);
      }
    });

    test('refuses an expiration that overflows', () async {
      final tx = refund();
      tx.preconditions!.timeBounds = TimeBounds(0, 848550229189235759);
      await refuses(tx, expected);
    });

    test('refuses the authorization of another account or call', () async {
      final own = invocation(
        testnetEscrowContractAddress,
        'claim_refund',
        args,
      );
      final transfer = invocation(testnetUsdcAddress, 'transfer', [
        _account(signer),
        _account(stranger),
        _amount(1),
      ]);
      SorobanCredentials address(String id) =>
          SorobanCredentials.forAddressLegacy(
            Address.forAccountId(id),
            BigInt.one,
            100,
            XdrSCVal.forVoid(),
          );
      await accepts(
        refund(auth: [SorobanAuthorizationEntry(address(signer), own)]),
        expected,
      );
      for (final entry in [
        SorobanAuthorizationEntry(address(stranger), own),
        SorobanAuthorizationEntry(
          SorobanCredentials.forSourceAccount(),
          transfer,
        ),
        SorobanAuthorizationEntry(
          SorobanCredentials.forSourceAccount(),
          invocation(testnetEscrowContractAddress, 'claim_refund', args, [
            transfer,
          ]),
        ),
      ]) {
        await refuses(refund(auth: [entry]), expected);
      }
    });

    test('refuses a payment and a deployment', () async {
      final payment = TransactionBuilder(Account(signer, BigInt.one))
          .addOperation(
            PaymentOperationBuilder(stranger, AssetTypeNative(), '1').build(),
          )
          .addPreconditions(
            TransactionPreconditions()
              ..timeBounds = TimeBounds(
                0,
                _now.millisecondsSinceEpoch ~/ 1000 + 60,
              ),
          )
          .build();
      await refuses(payment, expected);
    });
  });

  group('create_job', () {
    const expected = CreateJobCall(agentId: _agentId, priceUsdcStroops: _price);
    final args = [
      _account(signer),
      _account(provider),
      _account(signer),
      XdrSCVal.forU64(BigInt.from(1800000000)),
      XdrSCVal.forString(''),
      XdrSCVal.forVoid(),
      XdrSCVal.forU32(_agentId),
      _contract(testnetUsdcAddress),
      _amount(_price),
    ];
    Transaction create(List<XdrSCVal> args) =>
        call(testnetEscrowContractAddress, 'create_job', args);

    test('accepts the job shown to the user', () async {
      await accepts(create(args), expected);
    });

    test(
      'refuses another caller, judge, hook, agent, token or price',
      () async {
        for (final (index, value) in [
          (0, _account(stranger)),
          (2, _account(stranger)),
          (5, _contract(_other)),
          (6, XdrSCVal.forU32(_agentId + 1)),
          (7, _contract(_other)),
          (8, _amount(_price + 1)),
          (8, _amount(_price - 1)),
        ]) {
          await refuses(create(but(args, index, value)), expected);
        }
      },
    );
  });

  group('fund', () {
    const plain = FundCall(
      jobId: _job,
      agentId: _agentId,
      priceUsdcStroops: _price,
    );
    const reserved = FundCall(
      jobId: _job,
      agentId: _agentId,
      priceUsdcStroops: _price,
      reserveUsdcStroops: _reserve,
    );

    SorobanAuthorizedInvocation transfer({
      String token = testnetUsdcAddress,
      String? from,
      XdrSCVal? to,
      int amount = _price,
    }) => invocation(token, 'transfer', [
      _account(from ?? signer),
      to ?? _contract(testnetEscrowContractAddress),
      _amount(amount),
    ]);

    Transaction fund({
      int price = _price,
      int? reserve,
      int feeBps = 300,
      String? caller,
      BigInt? jobId,
      List<SorobanAuthorizedInvocation>? nested,
    }) => call(
      testnetEscrowContractAddress,
      reserve == null ? 'fund' : 'fund_with_reserve',
      [
        _account(caller ?? signer),
        XdrSCVal.forU64(jobId ?? _jobId),
        _amount(price),
        if (reserve != null) _amount(reserve),
        XdrSCVal.forU32(feeBps),
      ],
      nested: nested ?? [transfer(amount: price + (reserve ?? 0))],
    );

    test('accepts the price, and the reserve when there is one', () async {
      await accepts(fund(), plain);
      await accepts(fund(reserve: _reserve), reserved);
      expect(chain.reads, [
        (testnetEscrowContractAddress, _jobId),
        (testnetEscrowContractAddress, _jobId),
      ]);
    });

    test('refuses another price, reserve, fee or caller', () async {
      await refuses(fund(price: _price + 1), plain);
      await refuses(fund(price: _price - 1), plain);
      await refuses(fund(reserve: _reserve), plain);
      await refuses(fund(), reserved);
      await refuses(fund(reserve: _reserve + 1), reserved);
      await refuses(fund(feeBps: maxPlatformFeeBps + 1), plain);
      await refuses(fund(caller: stranger), plain);
      expect(chain.reads, isEmpty);
    });

    test('refuses a transfer other than the amount to the escrow', () async {
      for (final nested in [
        [transfer(amount: _price + 1)],
        [transfer(to: _account(stranger))],
        [transfer(token: _other)],
        [transfer(from: stranger)],
        [transfer(), transfer()],
      ]) {
        await refuses(fund(nested: nested), plain);
      }
    });

    test('refuses the job of another hire', () async {
      await refuses(fund(jobId: _jobId + BigInt.one), plain);
      expect(chain.reads, isEmpty);
    });

    test('refuses a job of another client, judge, agent or price', () async {
      for (final wrong in [
        null,
        job(client: stranger),
        job(evaluator: stranger),
        job(agentId: _agentId + 1),
        job(budget: _price + 1),
        job(token: _other),
      ]) {
        chain.job = wrong;
        await refuses(fund(), plain);
      }
    });

    test('signs nothing when the job cannot be read', () async {
      chain.down = true;
      await expectLater(
        accepts(fund(), plain),
        throwsA(isA<WalletLedgerUnavailable>()),
      );
    });
  });

  group('complete and reject', () {
    const shown = 'El informe: listo ✓';
    const complete = CompleteJobCall(
      jobId: _job,
      agentId: _agentId,
      priceUsdcStroops: _price,
      result: shown,
    );
    const reject = RejectJobCall(
      jobId: _job,
      agentId: _agentId,
      priceUsdcStroops: _price,
      result: shown,
      reason: 'Not what I asked: ¿y el informe?',
    );
    const completeNothing = CompleteJobCall(
      jobId: _job,
      agentId: _agentId,
      priceUsdcStroops: _price,
      result: null,
    );
    const rejectNothing = RejectJobCall(
      jobId: _job,
      agentId: _agentId,
      priceUsdcStroops: _price,
      result: null,
      reason: 'Not what I asked: ¿y el informe?',
    );
    setUp(() => chain.job = job(result: shown));

    Transaction decide(String function, Uint8List reason, {BigInt? jobId}) =>
        call(testnetEscrowContractAddress, function, [
          _account(signer),
          XdrSCVal.forU64(jobId ?? _jobId),
          XdrSCVal.forBytes(reason),
        ]);
    final none = Uint8List(32);
    final reason = Util.hash(utf8.encode(reject.reason));

    test('accept the decision the user took', () async {
      await accepts(decide('complete', none), complete);
      await accepts(decide('reject', reason), reject);
    });

    test('refuse the opposite decision or another reason', () async {
      await refuses(decide('complete', none), reject);
      await refuses(decide('reject', reason), complete);
      await refuses(decide('reject', none), reject);
      await refuses(decide('complete', reason), complete);
    });

    test('refuse the job of another hire', () async {
      final other = _jobId + BigInt.one;
      await refuses(decide('complete', none, jobId: other), complete);
      await refuses(decide('reject', reason, jobId: other), reject);
      expect(chain.reads, isEmpty);
    });

    test('refuse a job with another agent or token', () async {
      for (final wrong in [
        job(agentId: _agentId + 1, result: shown),
        job(token: _other, result: shown),
      ]) {
        chain.job = wrong;
        await refuses(decide('complete', none), complete);
        await refuses(decide('reject', reason), reject);
      }
    });

    test('refuse a delivery other than the result shown', () async {
      for (final wrong in [job(result: 'Another result'), job()]) {
        chain.job = wrong;
        await refuses(decide('complete', none), complete);
        await refuses(decide('reject', reason), reject);
      }
    });

    test('without a result: reject only a job with no delivery', () async {
      await refuses(decide('reject', reason), rejectNothing);
      chain.job = job();
      await accepts(decide('reject', reason), rejectNothing);
    });

    test('never approve a hire with no result', () async {
      await refuses(decide('complete', none), completeNothing);
      chain.job = job();
      await refuses(decide('complete', none), completeNothing);
    });
  });

  group('claim_refund', () {
    const expected = ClaimRefundCall(jobId: _job);
    Transaction claim(BigInt jobId) => call(
      testnetEscrowContractAddress,
      'claim_refund',
      [XdrSCVal.forU64(jobId)],
    );

    test('accepts the job of the hire and refuses another', () async {
      await accepts(claim(_jobId), expected);
      await refuses(claim(_jobId + BigInt.one), expected);
    });
  });

  group('give_feedback', () {
    const expected = GiveFeedbackCall(agentId: _agentId, score: 4);
    final args = [
      _account(signer),
      XdrSCVal.forU32(_agentId),
      _amount(4),
      XdrSCVal.forU32(0),
      XdrSCVal.forString(''),
      XdrSCVal.forString('puls3:job:v1:x:9'),
      XdrSCVal.forString(''),
      XdrSCVal.forString('puls3:job:v1:x:9'),
      XdrSCVal.forBytes(Uint8List(32)),
    ];
    Transaction rate(List<XdrSCVal> args) =>
        call(testnetReputationRegistryAddress, 'give_feedback', args);

    test('accepts the score the user gave', () async {
      await accepts(rate(args), expected);
    });

    test('refuses another caller, agent, score or decimals', () async {
      for (final (index, value) in [
        (0, _account(stranger)),
        (1, XdrSCVal.forU32(_agentId + 1)),
        (2, _amount(1)),
        (3, XdrSCVal.forU32(1)),
      ]) {
        await refuses(rate(but(args, index, value)), expected);
      }
    });
  });

  group('register_full', () {
    const expected = RegisterAgentCall(
      catalogId: 'studio-7',
      name: 'Visa Scout',
      description: 'Checks visa rules.',
      skillIds: ['travel', 'visas'],
      modelId: 'claude-sonnet',
      priceUsdcStroops: _price,
    );
    final hash = Uint8List.fromList(List.generate(32, (i) => i + 100));
    final uri =
        'https://puls3-testnet.serverpod.space/registry/${Util.bytesToHex(hash)}';
    Map<String, XdrSCVal> metadata() => {
      'id': _bytes('studio-7'),
      'name': _bytes('Visa Scout'),
      'description': _bytes('Checks visa rules.'),
      'skills': _bytes('["travel","visas"]'),
      'priceUsdcStroops': _bytes('$_price'),
      'model': _bytes('claude-sonnet'),
      'puls3.manifestVersion': _bytes('1'),
      'puls3.manifestHash': XdrSCVal.forBytes(hash),
    };
    Transaction register(
      Map<String, XdrSCVal> metadata, {
      String? caller,
      String? agentUri,
    }) => call(testnetIdentityRegistryAddress, 'register_full', [
      _account(caller ?? signer),
      XdrSCVal.forString(agentUri ?? uri),
      XdrSCVal.forVec([
        for (final MapEntry(:key, :value) in metadata.entries)
          XdrSCVal.forMap([
            XdrSCMapEntry(XdrSCVal.forSymbol('key'), XdrSCVal.forString(key)),
            XdrSCMapEntry(XdrSCVal.forSymbol('value'), value),
          ]),
      ]),
    ]);

    test('accepts the draft', () async {
      await accepts(register(metadata()), expected);
    });

    test('refuses any value that is not the draft\'s', () async {
      for (final key in metadata().keys) {
        await refuses(
          register(metadata()..[key] = _bytes('other')),
          expected,
        );
        await refuses(register(metadata()..remove(key)), expected);
      }
      await refuses(
        register(metadata()..['agentWallet'] = _bytes(stranger)),
        expected,
      );
    });

    test('refuses another owner or registration file', () async {
      await refuses(register(metadata(), caller: stranger), expected);
      final path = '/registry/${Util.bytesToHex(hash)}';
      for (final uri in [
        '$testnetRegistrationOrigin/registry/00',
        'https://evil.example$path',
        'http://puls3-testnet.serverpod.space$path',
        '$testnetRegistrationOrigin.evil.example$path',
        '$testnetRegistrationOrigin/other$path',
      ]) {
        await refuses(register(metadata(), agentUri: uri), expected);
      }
    });

    test(
      'accepts the origin of another server when the build sets it',
      () async {
        guard = TransactionGuard(
          chain: chain,
          now: () => _now,
          registrationOrigin: 'http://localhost:8082',
        );
        await refuses(register(metadata()), expected);
        await accepts(
          register(
            metadata(),
            agentUri: 'http://localhost:8082/registry/${Util.bytesToHex(hash)}',
          ),
          expected,
        );
      },
    );

    test('a blank origin in the build means the testnet one', () {
      expect(resolveRegistrationOrigin(' '), testnetRegistrationOrigin);
      expect(resolveRegistrationOrigin('http://a:1'), 'http://a:1');
      expect(resolveRegistrationOrigin('http://a:1/'), 'http://a:1');
    });

    test('refuses a first version other than 1', () async {
      await refuses(
        register(metadata()..['puls3.manifestVersion'] = _bytes('2')),
        expected,
      );
    });
  });

  group('set_metadata of a version update', () {
    const expected = UpdateAgentCall(
      agentId: _agentId,
      catalogId: 'studio-7',
      step: ManifestStep.hash,
    );
    const version = UpdateAgentCall(
      agentId: _agentId,
      catalogId: 'studio-7',
      step: ManifestStep.version,
    );
    Transaction update(String key, XdrSCVal value, {int agentId = _agentId}) =>
        call(testnetIdentityRegistryAddress, 'set_metadata', [
          _account(signer),
          XdrSCVal.forU32(agentId),
          XdrSCVal.forString(key),
          value,
        ]);
    final hash = XdrSCVal.forBytes(Uint8List(32));

    test('accepts the manifest hash and version', () async {
      await accepts(update('puls3.manifestHash', hash), expected);
      await accepts(update('puls3.manifestVersion', _bytes('2')), version);
    });

    test('refuses the key of the other step', () async {
      await refuses(update('puls3.manifestHash', hash), version);
      await refuses(update('puls3.manifestVersion', _bytes('2')), expected);
    });

    test('refuses a version that is not the next one', () async {
      for (final next in ['0', '1', '3', '02', '2 ', 'x']) {
        await refuses(update('puls3.manifestVersion', _bytes(next)), version);
      }
      chain.agent = const RegisteredAgent(catalogId: 'studio-7');
      await refuses(update('puls3.manifestVersion', _bytes('2')), version);
      chain.agent = const RegisteredAgent(
        catalogId: 'studio-7',
        manifestVersion: 9,
      );
      await accepts(update('puls3.manifestVersion', _bytes('10')), version);
    });

    test('refuses an agent that is not the one of the draft', () async {
      for (final id in [null, 'studio-8']) {
        chain.agent = RegisteredAgent(catalogId: id);
        await refuses(update('puls3.manifestHash', hash), expected);
      }
      chain.down = true;
      await expectLater(
        accepts(update('puls3.manifestHash', hash), expected),
        throwsA(isA<WalletLedgerUnavailable>()),
      );
    });

    test('refuses other keys, values and agents', () async {
      await refuses(update('priceUsdcStroops', _bytes('1')), expected);
      await refuses(update('puls3.manifestHash', _bytes('2')), expected);
      await refuses(
        update('puls3.manifestHash', hash, agentId: _agentId + 1),
        expected,
      );
    });
  });
}
