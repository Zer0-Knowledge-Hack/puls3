import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:puls3_flutter/src/domain/puls3_network.dart';
import 'package:puls3_flutter/src/domain/stellar_explorer.dart';
import 'package:puls3_flutter/src/wallet/demo_envelope.dart';
import 'package:puls3_flutter/src/wallet/expected_call.dart';
import 'package:puls3_flutter/src/wallet/freighter/freighter_bridge.dart';
import 'package:puls3_flutter/src/wallet/freighter/freighter_wallet.dart';
import 'package:puls3_flutter/src/wallet/stellar_chain.dart';
import 'package:puls3_flutter/src/wallet/transaction_guard.dart';
import 'package:puls3_flutter/src/wallet/wallet_port.dart';
import 'package:stellar_flutter_sdk/stellar_flutter_sdk.dart';

import '../helpers.dart';

/// Stands in for the Freighter extension; signs with a real test key.
class FakeBridge implements FreighterBridge {
  FakeBridge(this.key);

  final KeyPair key;
  String network = stellarTestnetPassphrase;
  String? activeAddress;

  /// The network the extension really signs for, when it ignores the request.
  String? signingNetwork;
  Object? failure;
  String Function(String xdr)? signer;
  AuthEntrySignature Function(String preimage)? authSigner;
  int signCalls = 0;
  int authCalls = 0;

  FreighterSession get _session => FreighterSession(
    address: activeAddress ?? key.accountId,
    networkPassphrase: network,
  );

  @override
  Future<FreighterSession> connect() async {
    if (failure case final f?) throw f;
    return _session;
  }

  @override
  Future<FreighterSession> currentSession() async => _session;

  @override
  Future<String> signTransaction(
    String xdr,
    String networkPassphrase,
    String address,
  ) async {
    signCalls++;
    if (failure case final f?) throw f;
    final custom = signer;
    if (custom != null) return custom(xdr);
    final tx = AbstractTransaction.fromEnvelopeXdrString(xdr) as Transaction;
    tx.sign(key, Network(signingNetwork ?? networkPassphrase));
    return tx.toEnvelopeXdrBase64();
  }

  @override
  Future<AuthEntrySignature> signAuthEntryPreimage(
    String preimageXdr,
    String networkPassphrase,
    String address,
  ) async {
    authCalls++;
    if (failure case final f?) throw f;
    return authSigner?.call(preimageXdr) ??
        AuthEntrySignature(
          signature: base64Encode(
            key.sign(Util.hash(base64Decode(preimageXdr))),
          ),
          signerAddress: key.accountId,
        );
  }
}

const _destination = 'GCL2Q3PX6FDMF7XMSE7C6UEHYVEER2ZTVIQEJVUSSL4IFQX7YOIZEPOV';

/// A harmless envelope, like the demo's, that [DemoCall] accepts.
Transaction _unsigned(String source, {String? operationSource}) {
  final op = ManageDataOperationBuilder('puls3', Uint8List.fromList([1]));
  if (operationSource != null) op.setSourceAccount(operationSource);
  return (TransactionBuilder(
    Account(source, BigInt.one),
  )..addOperation(op.build())).build();
}

/// The network as the wallet reads it.
class _FakeChain implements StellarChain {
  int? ledger = _latest;
  late RegisteredAgent agent;

  @override
  Future<int> latestLedger() async =>
      ledger ?? (throw const WalletLedgerUnavailable());

  @override
  Future<RegisteredAgent> registeredAgent(String registry, int agentId) async =>
      agent;

  @override
  Future<EscrowJob?> escrowJob(String escrow, BigInt jobId) async => null;
}

const _registry = testnetIdentityRegistryAddress;
const _otherContract =
    'CDLZFC3SYJYDZT7K67VZ75HPJVIEUVNIXF47ZG2FB2RMQQVU2HHGCYSC';
const _agentId = 42;
const _catalogId = 'studio-7';
const _agentWallet = _destination;
const _latest = 4953000;

SorobanAuthorizedInvocation _call(
  String caller, {
  String contract = _registry,
  String function = 'set_agent_wallet',
  List<XdrSCVal>? args,
  List<SorobanAuthorizedInvocation>? subInvocations,
}) => SorobanAuthorizedInvocation(
  SorobanAuthorizedFunction(
    contractFn: XdrInvokeContractArgs(
      Address.forContractId(contract).toXdr(),
      function,
      args ??
          [
            Address.forAccountId(caller).toXdrSCVal(),
            XdrSCVal.forU32(_agentId),
            Address.forAccountId(_agentWallet).toXdrSCVal(),
          ],
    ),
  ),
  subInvocations: subInvocations,
);

/// The builder's `set_agent_wallet` entry, as the server prepares it.
SorobanAuthorizationEntry _authEntry(
  String address, {
  int expiration = _latest + 180,
  SorobanCredentials? credentials,
  SorobanAuthorizedInvocation? call,
}) => SorobanAuthorizationEntry(
  credentials ??
      SorobanCredentials.forAddressLegacy(
        Address.forAccountId(address),
        BigInt.from(424242),
        expiration,
        XdrSCVal.forVoid(),
      ),
  call ?? _call(address),
);

AgentWalletAuthorization _authorization(String entryXdr) =>
    AgentWalletAuthorization(
      entryXdr: entryXdr,
      agentId: _agentId,
      catalogId: _catalogId,
      agentWallet: _agentWallet,
    );

void main() {
  late KeyPair key;
  late FakeBridge bridge;
  late FreighterWallet wallet;
  late _FakeChain chain;

  setUp(() {
    key = KeyPair.random();
    bridge = FakeBridge(key);
    chain = _FakeChain()
      ..agent = RegisteredAgent(
        catalogId: _catalogId,
        paymentWallet: key.accountId,
      );
    wallet = FreighterWallet(bridge, guard: TransactionGuard(chain: chain));
  });

  group('connect and network guard', () {
    test('connects on Testnet and exposes address and network', () async {
      expect(await wallet.connect(), key.accountId);
      expect(wallet.address, key.accountId);
      expect(wallet.network, stellarTestnetPassphrase);
      expect(wallet.name, 'Freighter');
    });

    test(
      'refuses a wallet on another network and stays disconnected',
      () async {
        bridge.network = Network.PUBLIC.networkPassphrase;
        // Settle the future before checking the state it leaves behind.
        await expectLater(wallet.connect(), throwsA(isA<WalletWrongNetwork>()));
        expect(wallet.address, isNull);
      },
    );

    test('a declined connection is a typed, recoverable error', () async {
      bridge.failure = const WalletSignatureRejected();
      await expectLater(
        wallet.connect(),
        throwsA(isA<WalletSignatureRejected>()),
      );
      bridge.failure = null;
      expect(await wallet.connect(), key.accountId);
    });

    test('disconnect forgets the session', () async {
      await wallet.connect();
      await wallet.disconnect();
      expect(wallet.address, isNull);
      expect(wallet.network, isNull);
    });
  });

  group('on mainnet', () {
    setUp(() {
      bridge.network = Network.PUBLIC.networkPassphrase;
      wallet = FreighterWallet(
        bridge,
        guard: TransactionGuard(chain: chain, network: testMainnet),
      );
    });

    test('signs for the public network, and nothing else', () async {
      await wallet.connect();
      expect(wallet.network, Network.PUBLIC.networkPassphrase);
      final xdr = _unsigned(key.accountId).toEnvelopeXdrBase64();
      final signed =
          AbstractTransaction.fromEnvelopeXdrString(
                await wallet.signTransaction(xdr, const DemoCall()),
              )
              as Transaction;
      final signature = signed.signatures.single.signature.signature;
      expect(key.verify(signed.hash(Network.PUBLIC), signature), isTrue);

      bridge.signingNetwork = stellarTestnetPassphrase;
      await expectLater(
        wallet.signTransaction(xdr, const DemoCall()),
        throwsA(isA<WalletInvalidPayload>()),
      );
    });

    test('refuses a testnet wallet, also after connecting', () async {
      await wallet.connect();
      bridge.network = stellarTestnetPassphrase;
      await expectLater(
        wallet.signTransaction(
          _unsigned(key.accountId).toEnvelopeXdrBase64(),
          const DemoCall(),
        ),
        throwsA(isA<WalletWrongNetwork>()),
      );
      await expectLater(wallet.connect(), throwsA(isA<WalletWrongNetwork>()));
      expect(bridge.signCalls, 0);
    });

    test('refuses the authorization of a testnet contract', () async {
      await wallet.connect();
      await expectLater(
        wallet.signAuthEntry(
          _authorization(_authEntry(key.accountId).toBase64EncodedXdrString()),
        ),
        throwsA(isA<WalletInvalidPayload>()),
      );
      expect(bridge.authCalls, 0);
    });

    test(
      'signs the agent wallet authorization for the public network',
      () async {
        await wallet.connect();
        final entry = _authEntry(
          key.accountId,
          call: _call(key.accountId, contract: testMainnet.identityRegistry),
        );
        String? asked;
        bridge.authSigner = (preimage) {
          asked = preimage;
          return AuthEntrySignature(
            signature: base64Encode(
              key.sign(Util.hash(base64Decode(preimage))),
            ),
            signerAddress: key.accountId,
          );
        };
        await wallet.signAuthEntry(
          _authorization(entry.toBase64EncodedXdrString()),
        );
        final expected = XdrDataOutputStream();
        XdrHashIDPreimage.encode(expected, entry.buildPreimage(Network.PUBLIC));
        expect(asked, base64Encode(expected.bytes));
      },
    );

    test('accepts a sign-in challenge of the public network only', () async {
      await wallet.connect();
      final server = KeyPair.random();
      SignInChallenge challenge(Network signedFor, String passphrase) {
        final now = DateTime.now().millisecondsSinceEpoch ~/ 1000;
        final first = ManageDataOperationBuilder(
          'api.example auth',
          Uint8List.fromList(List.filled(64, 65)),
        )..setSourceAccount(key.accountId);
        final second = ManageDataOperationBuilder(
          'web_auth_domain',
          utf8.encode('api.example'),
        )..setSourceAccount(server.accountId);
        final tx =
            (TransactionBuilder(
                    Account(server.accountId, BigInt.from(-1)),
                  )
                  ..addOperation(first.build())
                  ..addOperation(second.build())
                  ..addPreconditions(
                    TransactionPreconditions()
                      ..timeBounds = TimeBounds(now - 10, now + 300),
                  ))
                .build();
        tx.sign(server, signedFor);
        return SignInChallenge(
          transactionXdr: tx.toEnvelopeXdrBase64(),
          networkPassphrase: passphrase,
        );
      }

      await wallet.signChallenge(
        challenge(Network.PUBLIC, stellarMainnetPassphrase),
      );
      expect(bridge.signCalls, 1);
      await expectLater(
        wallet.signChallenge(
          challenge(Network.TESTNET, stellarTestnetPassphrase),
        ),
        throwsA(isA<WalletWrongNetwork>()),
      );
      await expectLater(
        wallet.signChallenge(
          challenge(Network.TESTNET, stellarMainnetPassphrase),
        ),
        throwsA(isA<WalletInvalidPayload>()),
      );
      expect(bridge.signCalls, 1);
    });
  });

  group('signTransaction returns signed XDR', () {
    test('signs a server-prepared envelope unchanged', () async {
      await wallet.connect();
      final unsigned = _unsigned(key.accountId);
      final signedXdr = await wallet.signTransaction(
        unsigned.toEnvelopeXdrBase64(),
        const DemoCall(),
      );
      final signed =
          AbstractTransaction.fromEnvelopeXdrString(signedXdr) as Transaction;
      expect(signed.toXdrBase64(), unsigned.toXdrBase64());
      expect(
        key.verify(
          signed.hash(Network.TESTNET),
          signed.signatures.single.signature.signature,
        ),
        isTrue,
      );
    });

    test('the demo envelope is valid for the connected account', () async {
      await wallet.connect();
      final signed = await wallet.signTransaction(
        demoEnvelope(key.accountId, note: 'deploy Visa Scout'),
        const DemoCall(),
      );
      expect(bridge.signCalls, 1);
      expect(
        AbstractTransaction.fromEnvelopeXdrString(signed),
        isA<Transaction>(),
      );
    });

    test('refuses before the prompt what the app did not expect', () async {
      await wallet.connect();
      final payment = TransactionBuilder(Account(key.accountId, BigInt.one))
          .addOperation(
            PaymentOperationBuilder(
              _destination,
              AssetTypeNative(),
              '1',
            ).build(),
          )
          .build()
          .toEnvelopeXdrBase64();
      for (final expected in const [
        DemoCall(),
        FundCall(jobId: 1, agentId: 1, priceUsdcStroops: 1),
      ]) {
        await expectLater(
          wallet.signTransaction(payment, expected),
          throwsA(isA<WalletInvalidPayload>()),
        );
      }
      expect(bridge.signCalls, 0);
    });

    test('refuses before the prompt when not connected', () async {
      await expectLater(
        wallet.signTransaction(
          _unsigned(key.accountId).toEnvelopeXdrBase64(),
          const DemoCall(),
        ),
        throwsA(isA<WalletUnavailable>()),
      );
      expect(bridge.signCalls, 0);
    });

    test('refuses another account\'s transaction before the prompt', () async {
      await wallet.connect();
      await expectLater(
        wallet.signTransaction(
          _unsigned(KeyPair.random().accountId).toEnvelopeXdrBase64(),
          const DemoCall(),
        ),
        throwsA(isA<WalletInvalidPayload>()),
      );
      await expectLater(
        wallet.signTransaction(
          _unsigned(
            key.accountId,
            operationSource: KeyPair.random().accountId,
          ).toEnvelopeXdrBase64(),
          const DemoCall(),
        ),
        throwsA(isA<WalletInvalidPayload>()),
      );
      expect(bridge.signCalls, 0);
    });

    test('refuses malformed XDR before the prompt', () async {
      await wallet.connect();
      final valid = base64Decode(
        _unsigned(key.accountId).toEnvelopeXdrBase64(),
      );
      for (final xdr in [
        '',
        'not base64!',
        base64Encode(valid.sublist(0, valid.length - 8)),
        base64Encode([...valid, 0, 0, 0, 0]),
      ]) {
        await expectLater(
          wallet.signTransaction(xdr, const DemoCall()),
          throwsA(isA<WalletInvalidPayload>()),
        );
      }
      expect(bridge.signCalls, 0);
    });

    test('#69: refuses a fee-bump envelope before the prompt', () async {
      await wallet.connect();
      final foreign = KeyPair.random();
      final inner = _unsigned(foreign.accountId)
        ..sign(foreign, Network.TESTNET);
      final feeBump = FeeBumpTransactionBuilder(
        inner,
      ).setBaseFee(200).setFeeAccount(key.accountId).build();
      await expectLater(
        wallet.signTransaction(feeBump.toEnvelopeXdrBase64(), const DemoCall()),
        throwsA(isA<WalletInvalidPayload>()),
      );
      expect(bridge.signCalls, 0);
    });

    test('detects an account or network switch before the prompt', () async {
      await wallet.connect();
      bridge.activeAddress = KeyPair.random().accountId;
      await expectLater(
        wallet.signTransaction(
          _unsigned(key.accountId).toEnvelopeXdrBase64(),
          const DemoCall(),
        ),
        throwsA(isA<WalletAccountChanged>()),
      );
      bridge.activeAddress = null;
      bridge.network = Network.PUBLIC.networkPassphrase;
      await expectLater(
        wallet.signTransaction(
          _unsigned(key.accountId).toEnvelopeXdrBase64(),
          const DemoCall(),
        ),
        throwsA(isA<WalletWrongNetwork>()),
      );
      expect(bridge.signCalls, 0);
    });

    test('rejects an answer that changed the transaction', () async {
      await wallet.connect();
      bridge.signer = (_) {
        final other = _unsigned(key.accountId, operationSource: key.accountId)
          ..sign(key, Network.TESTNET);
        return other.toEnvelopeXdrBase64();
      };
      await expectLater(
        wallet.signTransaction(
          _unsigned(key.accountId).toEnvelopeXdrBase64(),
          const DemoCall(),
        ),
        throwsA(isA<WalletInvalidPayload>()),
      );
    });

    test('rejects a signature from another key or for mainnet', () async {
      await wallet.connect();
      bridge.signer = (xdr) {
        final tx =
            AbstractTransaction.fromEnvelopeXdrString(xdr) as Transaction;
        tx.sign(KeyPair.random(), Network.TESTNET);
        return tx.toEnvelopeXdrBase64();
      };
      await expectLater(
        wallet.signTransaction(
          _unsigned(key.accountId).toEnvelopeXdrBase64(),
          const DemoCall(),
        ),
        throwsA(isA<WalletInvalidPayload>()),
      );
      bridge.signer = (xdr) {
        final tx =
            AbstractTransaction.fromEnvelopeXdrString(xdr) as Transaction;
        tx.sign(key, Network.PUBLIC);
        return tx.toEnvelopeXdrBase64();
      };
      await expectLater(
        wallet.signTransaction(
          _unsigned(key.accountId).toEnvelopeXdrBase64(),
          const DemoCall(),
        ),
        throwsA(isA<WalletInvalidPayload>()),
      );
    });

    test('a declined signature is a typed error', () async {
      await wallet.connect();
      bridge.failure = const WalletSignatureRejected();
      await expectLater(
        wallet.signTransaction(
          _unsigned(key.accountId).toEnvelopeXdrBase64(),
          const DemoCall(),
        ),
        throwsA(isA<WalletSignatureRejected>()),
      );
    });
  });

  group('signAuthEntry', () {
    test('signs the preimage like the SDK signer', () async {
      await wallet.connect();
      final signedXdr = await wallet.signAuthEntry(
        _authorization(_authEntry(key.accountId).toBase64EncodedXdrString()),
      );
      final expected = _authEntry(key.accountId)..sign(key, Network.TESTNET);
      expect(signedXdr, expected.toBase64EncodedXdrString());
    });

    test('#69: refuses an entry without an expiration ledger', () async {
      await wallet.connect();
      await expectLater(
        wallet.signAuthEntry(
          _authorization(
            _authEntry(key.accountId, expiration: 0).toBase64EncodedXdrString(),
          ),
        ),
        throwsA(isA<WalletInvalidPayload>()),
      );
      expect(bridge.authCalls, 0);
    });

    test('#69: refuses trailing bytes before the prompt', () async {
      await wallet.connect();
      final bytes = base64Decode(
        _authEntry(key.accountId).toBase64EncodedXdrString(),
      );
      await expectLater(
        wallet.signAuthEntry(
          _authorization(base64Encode([...bytes, 0, 0, 0, 0])),
        ),
        throwsA(isA<WalletInvalidPayload>()),
      );
      expect(bridge.authCalls, 0);
    });

    test('#69: refuses contract-address credentials', () async {
      await wallet.connect();
      final entry = _authEntry(
        key.accountId,
        credentials: SorobanCredentials.forAddressLegacy(
          Address.forContractId(
            'CDLZFC3SYJYDZT7K67VZ75HPJVIEUVNIXF47ZG2FB2RMQQVU2HHGCYSC',
          ),
          BigInt.one,
          4953189,
          XdrSCVal.forVoid(),
        ),
      );
      await expectLater(
        wallet.signAuthEntry(_authorization(entry.toBase64EncodedXdrString())),
        throwsA(isA<WalletInvalidPayload>()),
      );
      expect(bridge.authCalls, 0);
    });

    test('refuses another account\'s entry and a foreign signature', () async {
      await wallet.connect();
      await expectLater(
        wallet.signAuthEntry(
          _authorization(
            _authEntry(KeyPair.random().accountId).toBase64EncodedXdrString(),
          ),
        ),
        throwsA(isA<WalletInvalidPayload>()),
      );
      expect(bridge.authCalls, 0);

      final foreign = KeyPair.random();
      bridge.authSigner = (preimage) => AuthEntrySignature(
        signature: base64Encode(
          foreign.sign(Util.hash(base64Decode(preimage))),
        ),
      );
      await expectLater(
        wallet.signAuthEntry(
          _authorization(_authEntry(key.accountId).toBase64EncodedXdrString()),
        ),
        throwsA(isA<WalletInvalidPayload>()),
      );
    });
  });

  group('signAuthEntry: only the expected set_agent_wallet', () {
    Future<void> refuses(
      SorobanAuthorizationEntry entry, {
      Matcher? error,
    }) async {
      await wallet.connect();
      await expectLater(
        wallet.signAuthEntry(_authorization(entry.toBase64EncodedXdrString())),
        throwsA(error ?? isA<WalletInvalidPayload>()),
      );
      expect(bridge.authCalls, 0, reason: 'the wallet must not be prompted');
    }

    List<XdrSCVal> args({String? caller, int? agentId, String? agentWallet}) =>
        [
          Address.forAccountId(caller ?? key.accountId).toXdrSCVal(),
          XdrSCVal.forU32(agentId ?? _agentId),
          Address.forAccountId(agentWallet ?? _agentWallet).toXdrSCVal(),
        ];

    test('refuses another contract', () async {
      await refuses(
        _authEntry(
          key.accountId,
          call: _call(key.accountId, contract: _otherContract),
        ),
      );
    });

    test('refuses another function', () async {
      await refuses(
        _authEntry(
          key.accountId,
          call: _call(key.accountId, function: 'transfer_from'),
        ),
      );
    });

    test('refuses a contract deployment', () async {
      await refuses(
        _authEntry(
          key.accountId,
          call: SorobanAuthorizedInvocation(
            SorobanAuthorizedFunction(
              createContractHostFn: XdrCreateContractArgs(
                XdrContractIDPreimage(
                  XdrContractIDPreimageType.CONTRACT_ID_PREIMAGE_FROM_ASSET,
                )..fromAsset = AssetTypeNative().toXdr(),
                XdrContractExecutable.forAsset(),
              ),
            ),
          ),
        ),
      );
    });

    test('refuses another caller, agent or agent wallet', () async {
      final other = KeyPair.random().accountId;
      for (final wrong in [
        args(caller: other),
        args(agentId: _agentId + 1),
        args(agentWallet: other),
      ]) {
        await refuses(
          _authEntry(key.accountId, call: _call(key.accountId, args: wrong)),
        );
      }
    });

    test('refuses missing or extra arguments', () async {
      for (final wrong in [
        args().sublist(0, 2),
        [...args(), XdrSCVal.forVoid()],
      ]) {
        await refuses(
          _authEntry(key.accountId, call: _call(key.accountId, args: wrong)),
        );
      }
    });

    test('refuses an agent id of another type', () async {
      final wrong = args()..[1] = XdrSCVal.forU64(BigInt.from(_agentId));
      await refuses(
        _authEntry(key.accountId, call: _call(key.accountId, args: wrong)),
      );
    });

    test('refuses further calls under set_agent_wallet', () async {
      await refuses(
        _authEntry(
          key.accountId,
          call: _call(
            key.accountId,
            subInvocations: [
              _call(
                key.accountId,
                contract: _otherContract,
                function: 'transfer',
              ),
            ],
          ),
        ),
      );
    });

    test('refuses another draft\'s agent and one already bound', () async {
      await wallet.connect();
      final entry = _authorization(
        _authEntry(key.accountId).toBase64EncodedXdrString(),
      );
      for (final agent in [
        RegisteredAgent(catalogId: 'studio-8', paymentWallet: key.accountId),
        RegisteredAgent(paymentWallet: key.accountId),
        RegisteredAgent(
          catalogId: _catalogId,
          paymentWallet: KeyPair.random().accountId,
        ),
        const RegisteredAgent(catalogId: _catalogId),
      ]) {
        chain.agent = agent;
        await expectLater(
          wallet.signAuthEntry(entry),
          throwsA(isA<WalletInvalidPayload>()),
        );
      }
      expect(bridge.signCalls, 0);
    });

    test('refuses an expired entry and one valid for too long', () async {
      await refuses(
        _authEntry(key.accountId, expiration: _latest),
        error: isA<WalletPayloadExpired>(),
      );
      await refuses(
        _authEntry(key.accountId, expiration: _latest + maxAuthLedgers + 1),
      );
    });

    test('signs up to the longest accepted expiration', () async {
      await wallet.connect();
      await wallet.signAuthEntry(
        _authorization(
          _authEntry(
            key.accountId,
            expiration: _latest + maxAuthLedgers,
          ).toBase64EncodedXdrString(),
        ),
      );
      expect(bridge.authCalls, 1);
    });

    test('signs nothing when the latest ledger is unknown', () async {
      chain.ledger = null;
      await refuses(
        _authEntry(key.accountId),
        error: isA<WalletLedgerUnavailable>(),
      );
    });
  });

  group('a transaction that expires while the prompt is open', () {
    final start = DateTime.utc(2026, 12, 30, 12);
    late DateTime now;
    late String xdr;

    setUp(() async {
      now = start;
      wallet = FreighterWallet(
        bridge,
        guard: TransactionGuard(chain: chain, now: () => now),
      );
      await wallet.connect();
      final refund = TransactionBuilder(Account(key.accountId, BigInt.one))
          .addOperation(
            InvokeHostFuncOpBuilder(
              InvokeContractHostFunction(
                testnetEscrowContractAddress,
                'claim_refund',
                arguments: [XdrSCVal.forU64(BigInt.one)],
              ),
            ).build(),
          )
          .addPreconditions(
            TransactionPreconditions()
              ..timeBounds = TimeBounds(
                0,
                start.millisecondsSinceEpoch ~/ 1000 + 90,
              ),
          )
          .build();
      xdr = refund.toEnvelopeXdrBase64();
    });

    Future<void> fails(WalletException failure, Matcher error) {
      bridge.signer = (_) {
        now = start.add(const Duration(seconds: 91));
        throw failure;
      };
      return expectLater(
        wallet.signTransaction(xdr, const ClaimRefundCall(jobId: 1)),
        throwsA(error),
      );
    }

    test('is reported as expired, not as a locked wallet', () async {
      await fails(const WalletUnavailable(), isA<WalletPayloadExpired>());
    });

    test('is reported as expired, not as a silent wallet', () async {
      await fails(const WalletTimedOut(), isA<WalletPayloadExpired>());
    });

    test('a rejection stays a rejection', () async {
      await fails(
        const WalletSignatureRejected(),
        isA<WalletSignatureRejected>(),
      );
    });

    test('a locked wallet is still reported while it is valid', () async {
      bridge.signer = (_) => throw const WalletUnavailable();
      await expectLater(
        wallet.signTransaction(xdr, const ClaimRefundCall(jobId: 1)),
        throwsA(isA<WalletUnavailable>()),
      );
    });
  });

  group('signChallenge: SEP-10 sign-in (#136)', () {
    late KeyPair server;
    const homeDomain = 'puls3-testnet.api.serverpod.space';
    final now = DateTime.now().toUtc().millisecondsSinceEpoch ~/ 1000;

    /// A challenge shaped like the server's `StellarSep10Codec`: server
    /// source, sequence 0, `<home domain> auth` from the wallet, then
    /// `web_auth_domain` from the server, valid for 900 seconds.
    Transaction challenge({
      String? source,
      String? clientAccount,
      String name = '$homeDomain auth',
      int sequenceBefore = -1,
      int? minTime,
      int? maxTime,
      bool withTimeBounds = true,
      bool extraPayment = false,
      String? secondOperationSource,
      String secondOperationName = 'web_auth_domain',
      String webAuthDomain = 'puls3.dev',
      KeyPair? signer,
      bool signed = true,
    }) {
      final builder =
          TransactionBuilder(
              Account(
                source ?? server.accountId,
                BigInt.from(sequenceBefore),
              ),
            )
            ..addOperation(
              ManageDataOperationBuilder(
                name,
                Uint8List.fromList(List.filled(48, 65)),
              ).setSourceAccount(clientAccount ?? key.accountId).build(),
            )
            ..addOperation(
              ManageDataOperationBuilder(
                    secondOperationName,
                    Uint8List.fromList(webAuthDomain.codeUnits),
                  )
                  .setSourceAccount(
                    secondOperationSource ?? source ?? server.accountId,
                  )
                  .build(),
            );
      if (extraPayment) {
        builder.addOperation(
          PaymentOperationBuilder(
            _destination,
            AssetTypeNative(),
            '1',
          ).setSourceAccount(key.accountId).build(),
        );
      }
      if (withTimeBounds) {
        builder.addPreconditions(
          TransactionPreconditions()
            ..timeBounds = TimeBounds(
              minTime ?? now - 10,
              maxTime ?? now + 900,
            ),
        );
      }
      final tx = builder.build();
      if (signed) tx.sign(signer ?? server, Network.TESTNET);
      return tx;
    }

    SignInChallenge signIn(
      Transaction tx, {
      String? serverSigningKey,
      String? home,
      String? webAuth,
      String passphrase = stellarTestnetPassphrase,
    }) => SignInChallenge(
      transactionXdr: tx.toEnvelopeXdrBase64(),
      networkPassphrase: passphrase,
      serverSigningKey: serverSigningKey,
      homeDomain: home,
      webAuthDomain: webAuth,
    );

    Matcher refused(String reason) => throwsA(
      isA<WalletInvalidPayload>().having(
        (e) => e.reason,
        'reason',
        contains(reason),
      ),
    );

    setUp(() async {
      server = KeyPair.random();
      await wallet.connect();
    });

    test(
      'signs a valid challenge and returns it signed by the wallet',
      () async {
        final tx = challenge();

        final signedXdr = await wallet.signChallenge(
          signIn(tx, serverSigningKey: server.accountId, home: homeDomain),
        );

        final signed =
            AbstractTransaction.fromEnvelopeXdrString(signedXdr) as Transaction;
        expect(
          signed.toXdrBase64(),
          tx.toXdrBase64(),
          reason: 'body unchanged',
        );
        expect(signed.signatures, hasLength(2), reason: 'server + wallet');
        final hash = signed.hash(Network.TESTNET);
        expect(
          signed.signatures.any(
            (s) => key.verify(hash, s.signature.signature),
          ),
          isTrue,
        );
        expect(bridge.signCalls, 1);
      },
    );

    test(
      'works without the server key and home domain (static builds)',
      () async {
        await wallet.signChallenge(signIn(challenge()));
        expect(bridge.signCalls, 1);
      },
    );

    test('signTransaction would refuse the same challenge: the server is its '
        'source', () {
      expect(
        wallet.signTransaction(
          challenge().toEnvelopeXdrBase64(),
          const DemoCall(),
        ),
        throwsA(isA<WalletInvalidPayload>()),
      );
    });

    test('refuses a challenge that could be submitted (sequence not 0)', () {
      expect(
        wallet.signChallenge(signIn(challenge(sequenceBefore: 41))),
        refused('sequence number 0'),
      );
      expect(bridge.signCalls, 0);
    });

    test('refuses a transaction whose source is the wallet itself', () {
      expect(
        wallet.signChallenge(
          signIn(
            challenge(
              source: key.accountId,
              secondOperationSource: key.accountId,
            ),
          ),
        ),
        refused('must come from the server'),
      );
    });

    test('refuses any operation other than manage_data', () {
      expect(
        wallet.signChallenge(signIn(challenge(extraPayment: true))),
        refused('only contain manage_data'),
      );
      expect(bridge.signCalls, 0);
    });

    test('refuses a challenge for another account', () {
      expect(
        wallet.signChallenge(
          signIn(challenge(clientAccount: KeyPair.random().accountId)),
        ),
        refused('not for your account'),
      );
    });

    test('refuses a later operation sourced from another account', () {
      expect(
        wallet.signChallenge(
          signIn(challenge(secondOperationSource: key.accountId)),
        ),
        refused('for another account'),
      );
    });

    test('refuses a first operation that is not "<domain> auth"', () {
      expect(
        wallet.signChallenge(signIn(challenge(name: 'transfer'))),
        refused('not for this server'),
      );
      expect(
        wallet.signChallenge(
          signIn(challenge(), home: 'evil.example'),
        ),
        refused('not for this server'),
      );
    });

    test('refuses a challenge from another server key when it is known', () {
      expect(
        wallet.signChallenge(
          signIn(challenge(), serverSigningKey: KeyPair.random().accountId),
        ),
        refused('not from the puls3 server'),
      );
    });

    test('signs a challenge whose web_auth_domain is the pinned one', () async {
      await wallet.signChallenge(
        signIn(
          challenge(webAuthDomain: homeDomain),
          serverSigningKey: server.accountId,
          home: homeDomain,
          webAuth: homeDomain,
        ),
      );
      expect(bridge.signCalls, 1);
    });

    test('refuses a challenge without a web_auth_domain operation', () {
      expect(
        wallet.signChallenge(
          signIn(challenge(secondOperationName: 'nonce')),
        ),
        refused('does not name its auth server'),
      );
      expect(bridge.signCalls, 0);
    });

    test('refuses a web_auth_domain other than the pinned one', () {
      expect(
        wallet.signChallenge(
          signIn(challenge(webAuthDomain: 'evil.example'), webAuth: homeDomain),
        ),
        refused('not for this server'),
      );
      expect(bridge.signCalls, 0);
    });

    test('refuses a challenge the server did not sign', () {
      expect(
        wallet.signChallenge(signIn(challenge(signed: false))),
        refused('not signed by the puls3 server'),
      );
      expect(
        wallet.signChallenge(
          signIn(
            challenge(signer: KeyPair.random()),
            serverSigningKey: server.accountId,
          ),
        ),
        refused('not signed by the puls3 server'),
      );
      expect(bridge.signCalls, 0);
    });

    test('refuses a challenge without time bounds or outside them', () {
      expect(
        wallet.signChallenge(signIn(challenge(withTimeBounds: false))),
        refused('no expiry'),
      );
      expect(
        wallet.signChallenge(
          signIn(challenge(minTime: now - 2000, maxTime: now - 1000)),
        ),
        refused('expired'),
      );
    });

    test('refuses another network before any prompt', () {
      expect(
        wallet.signChallenge(
          signIn(
            challenge(),
            passphrase: 'Public Global Stellar Network ; September 2015',
          ),
        ),
        throwsA(isA<WalletWrongNetwork>()),
      );
      expect(bridge.signCalls, 0);
    });

    test('refuses a wallet answer that changed the challenge', () async {
      bridge.signer = (_) {
        final other = challenge(name: 'other.example auth');
        other.sign(key, Network.TESTNET);
        return other.toEnvelopeXdrBase64();
      };
      expect(
        wallet.signChallenge(signIn(challenge())),
        refused('changed the transaction'),
      );
    });

    test(
      'refuses a wallet answer with no new signature from the account',
      () async {
        bridge.signer = (xdr) => xdr;
        expect(
          wallet.signChallenge(signIn(challenge())),
          refused('did not add a signature'),
        );
      },
    );
  });
}
