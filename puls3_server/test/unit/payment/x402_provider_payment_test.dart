import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:puls3_domain/puls3_domain.dart';
import 'package:puls3_server/src/agent/aes_gcm_secret_cipher.dart';
import 'package:puls3_server/src/agent/agent_wallet_custody.dart';
import 'package:puls3_server/src/agent/agent_wallet_store.dart';
import 'package:puls3_server/src/agent/custodied_payment_signers.dart';
import 'package:puls3_server/src/agent/secret_cipher.dart';
import 'package:puls3_server/src/agent/stellar_agent_wallet_custody.dart';
import 'package:puls3_server/src/payment/provider_payment_port.dart';
import 'package:puls3_server/src/payment/x402/payment_rpc.dart';
import 'package:puls3_server/src/payment/x402/x402_client.dart';
import 'package:puls3_server/src/payment/x402_provider_payment.dart';
import 'package:test/test.dart';

import 'x402_support.dart';

const _owner = 'GABKNX5HWXUYTWF6ORIKYO2NHTAPJ67OIF46TPP2IEMVGWXGBQXIHF5H';
final _url = Uri.parse('https://tia.test/v1/quote?amount=100');

void main() {
  late _MemoryWallets wallets;
  late _CountingCipher cipher;
  late StellarAddress payer;

  setUp(() async {
    wallets = _MemoryWallets();
    cipher = _CountingCipher(
      AesGcmSecretCipher(
        keys: {1: List<int>.generate(32, (i) => i)},
        writeKeyVersion: 1,
      ),
    );
    payer = await StellarAgentWalletCustody(
      wallets: wallets,
      cipher: cipher,
      random: Random(7),
    ).create(owner: StellarAddress.parse(_owner), idempotencyKey: 'deploy-1');
  });

  ProviderPaymentPort portFor(
    http.Client provider, {
    PaymentRpc? rpc,
    Duration requestTimeout = const Duration(seconds: 30),
    Duration paidTimeout = const Duration(seconds: 60),
  }) => X402ProviderPayment(
    client: X402Client(
      requestTimeout: requestTimeout,
      paidRequestTimeout: paidTimeout,
      rpc:
          rpc ??
          FakeRpc(
            payer: payer.value,
            invocation: tiaInvocation(payer.value),
          ),
      httpClient: provider,
      clock: () => DateTime.utc(2026, 12, 1),
    ),
    signers: CustodiedPaymentSigners(wallets: wallets, cipher: cipher),
  );

  ProviderCall callTo(Uri url, {int maxAmount = 2500000}) => ProviderCall(
    payer: payer,
    url: url,
    limits: ProviderPaymentLimits(
      network: 'stellar:testnet',
      assets: {usdc},
      payTo: {tiaPayTo},
      maxAmount: maxAmount,
    ),
  );

  /// A provider that asks for payment, then answers the paid request with
  /// [paid].
  http.Client providerThen(Future<http.Response> Function() paid) =>
      MockClient((request) async {
        if (request.headers['PAYMENT-SIGNATURE'] == null) {
          return http.Response(
            '{}',
            402,
            headers: {
              'payment-required': paymentRequiredHeader([terms()]),
            },
          );
        }
        return paid();
      });

  test('pays from the custodied wallet and returns the receipt', () async {
    final server = FakeResourceServer([terms()]);
    final outcome = await portFor(server.client).call(callTo(_url));

    final answered = outcome as ProviderAnswered;
    expect(answered.ok, isTrue);
    expect(answered.body, '{"rate":17.2}');
    final payment = answered.payment!;
    expect(payment.amount, 1000000);
    expect(payment.payTo, tiaPayTo);
    expect(payment.asset, usdc);
    expect(payment.network, 'stellar:testnet');
    expect(payment.settled, isTrue);
    expect(payment.transaction, 'ab' * 32);
    expect(cipher.decrypts, 1);
  });

  group('refused before the key is decrypted', () {
    final cases = {
      'payTo outside the allow-list': terms(payTo: otherAccount),
      'another network': terms(network: 'stellar:pubnet'),
      'another asset': terms(asset: otherContract),
      'above the call maximum': terms(amount: '1000001'),
    };
    cases.forEach((name, offered) {
      test(name, () async {
        final server = FakeResourceServer([offered]);
        await expectLater(
          portFor(server.client).call(callTo(_url, maxAmount: 1000000)),
          throwsA(isA<ProviderPaymentRefused>()),
        );
        expect(cipher.decrypts, 0);
        expect(server.requests, hasLength(1));
      });
    });

    test('a URL that is not https', () async {
      final server = FakeResourceServer([terms()]);
      await expectLater(
        portFor(server.client).call(callTo(Uri.parse('http://tia.test/q'))),
        throwsA(isA<ProviderPaymentRefused>()),
      );
      expect(server.requests, isEmpty);
      expect(cipher.decrypts, 0);
    });

    test('an authorization other than the transfer', () async {
      final rpc = FakeRpc(
        payer: payer.value,
        invocation: tiaInvocation(payer.value, to: otherAccount),
      );
      await expectLater(
        portFor(
          FakeResourceServer([terms()]).client,
          rpc: rpc,
        ).call(callTo(_url)),
        throwsA(isA<ProviderPaymentRefused>()),
      );
      expect(cipher.decrypts, 0);
    });
  });

  test('a payer the server does not custody is refused', () async {
    final server = FakeResourceServer([terms()]);
    final call = ProviderCall(
      payer: StellarAddress.parse(otherAccount),
      url: _url,
      limits: callTo(_url).limits,
    );
    await expectLater(
      portFor(server.client).call(call),
      throwsA(isA<AgentWalletCustodyUnavailable>()),
    );
    expect(server.requests, isEmpty);
  });

  test('a free answer pays nothing and decrypts nothing', () async {
    final provider = MockClient((_) async => http.Response('{"ok":1}', 200));
    final outcome = await portFor(provider).call(callTo(_url));
    expect(outcome.payment, isNull);
    expect((outcome as ProviderAnswered).ok, isTrue);
    expect(cipher.decrypts, 0);
  });

  test('a 504 after signing keeps the payment, as unknown', () async {
    final provider = providerThen(
      () async => http.Response('FUNCTION_INVOCATION_TIMEOUT', 504),
    );
    final outcome = await portFor(provider).call(callTo(_url));

    final answered = outcome as ProviderAnswered;
    expect(answered.statusCode, 504);
    expect(answered.payment!.amount, 1000000);
    expect(answered.payment!.settled, isFalse);
    expect(answered.payment!.transaction, isNull);
    expect(answered.payment!.expirationLedger, greaterThan(1000));
  });

  test('no answer after signing returns the payment as unanswered', () async {
    final provider = providerThen(
      () async => throw http.ClientException('connection reset'),
    );
    final outcome = await portFor(provider).call(callTo(_url));

    final unanswered = outcome as ProviderUnanswered;
    expect(unanswered.payment.amount, 1000000);
    expect(unanswered.payment.settled, isFalse);
  });

  group('a payer without the funds is told apart, and nothing is signed', () {
    final cases = {
      'not enough balance': 'HostError: Error(Contract, #10)',
      'no trustline': 'HostError: Error(Contract, #13)',
    };
    cases.forEach((name, error) {
      test(name, () async {
        final server = FakeResourceServer([terms()]);
        await expectLater(
          portFor(server.client, rpc: _FailingRpc(error)).call(callTo(_url)),
          throwsA(isA<ProviderFundsShort>()),
        );
        expect(server.requests, hasLength(1));
      });
    });

    test('any other simulation error is unreachable', () async {
      final server = FakeResourceServer([terms()]);
      await expectLater(
        portFor(
          server.client,
          rpc: _FailingRpc('HostError: Error(Contract, #1)'),
        ).call(callTo(_url)),
        throwsA(isA<ProviderUnreachable>()),
      );
    });
  });

  test('the payment carries the nonce of the signature it sent', () async {
    final server = FakeResourceServer([terms()]);
    final outcome = await portFor(server.client).call(callTo(_url));
    // The nonce of the entry `unsignedEntry` builds, as hex.
    expect(outcome.payment!.authNonce, '00000000075bcd15');
  });

  test('a network other than testnet is refused before signing', () async {
    final server = FakeResourceServer([terms(network: 'stellar:pubnet')]);
    final call = ProviderCall(
      payer: payer,
      url: _url,
      limits: ProviderPaymentLimits(
        network: 'stellar:pubnet',
        assets: {usdc},
        payTo: {tiaPayTo},
        maxAmount: 2500000,
      ),
    );

    await expectLater(
      portFor(server.client).call(call),
      throwsA(isA<ProviderPaymentRefused>()),
    );
    expect(server.requests, isEmpty);
    expect(cipher.decrypts, 0);
  });

  test('an unpaid request that takes too long is unreachable', () async {
    final provider = MockClient((request) async {
      await Future<void>.delayed(const Duration(seconds: 2));
      return http.Response('{}', 200);
    });
    await expectLater(
      portFor(
        provider,
        requestTimeout: const Duration(milliseconds: 50),
      ).call(callTo(_url)),
      throwsA(isA<ProviderUnreachable>()),
    );
    expect(cipher.decrypts, 0);
  });

  test('a paid answer that takes too long counts as lost', () async {
    final provider = providerThen(() async {
      await Future<void>.delayed(const Duration(seconds: 2));
      return http.Response('{"rate":17.2}', 200);
    });
    final outcome = await portFor(
      provider,
      paidTimeout: const Duration(milliseconds: 50),
    ).call(callTo(_url));
    final unanswered = outcome as ProviderUnanswered;
    expect(unanswered.reason, 'TimeoutException');
    expect(unanswered.payment.amount, 1000000);
  });

  group('a paid answer that cannot be read keeps the signed payment', () {
    final cases = {
      'body that is not its charset': () async => http.Response.bytes(
        [0xc3, 0x28],
        200,
        headers: {'content-type': 'application/json'},
      ),
      'content type that does not parse': () async => http.Response.bytes(
        [0x7b, 0x7d],
        200,
        headers: {'content-type': 'garbage'},
      ),
    };
    cases.forEach((name, paid) {
      test(name, () async {
        final outcome = await portFor(providerThen(paid)).call(callTo(_url));
        expect(outcome, isA<ProviderUnanswered>());
        expect(outcome.payment, isNotNull);
      });
    });

    test('a receipt with fields of the wrong type', () async {
      final receipt = base64.encode(
        utf8.encode('{"success":true,"transaction":1}'),
      );
      final outcome = await portFor(
        providerThen(
          () async => http.Response(
            '{}',
            200,
            headers: {'payment-response': receipt},
          ),
        ),
      ).call(callTo(_url));
      expect((outcome as ProviderAnswered).payment!.transaction, isNull);
    });
  });

  test('the paid request does not follow redirects', () async {
    final provider = _RecordingClient(
      providerThen(
        () async => http.Response(
          '',
          302,
          headers: {'location': 'https://elsewhere.test/'},
        ),
      ),
    );
    final outcome = await portFor(provider).call(callTo(_url));
    expect((outcome as ProviderAnswered).statusCode, 302);
    expect(provider.followRedirects, [false, false]);
  });

  test('the signer shows only the address', () async {
    final signer = await CustodiedPaymentSigners(
      wallets: wallets,
      cipher: cipher,
    ).signerFor(payer.value);
    expect('$signer', 'CustodiedPaymentSigner(${payer.value})');
    expect(cipher.decrypts, 0);
  });
}

final class _CountingCipher implements SecretCipher {
  _CountingCipher(this._inner);

  final SecretCipher _inner;
  int decrypts = 0;

  @override
  int get writeKeyVersion => _inner.writeKeyVersion;

  @override
  Future<EncryptedSecret> encrypt(
    List<int> plaintext, {
    required List<int> aad,
  }) => _inner.encrypt(plaintext, aad: aad);

  @override
  Future<List<int>> decrypt(EncryptedSecret secret, {required List<int> aad}) {
    decrypts++;
    return _inner.decrypt(secret, aad: aad);
  }
}

final class _MemoryWallets implements AgentWalletStore {
  final rows = <StoredAgentWallet>[];

  @override
  Future<StoredAgentWallet> save({
    required StellarAddress owner,
    required StellarAddress address,
    required String idempotencyKey,
    required EncryptedSecret secret,
    required DateTime createdAt,
  }) async {
    final wallet = StoredAgentWallet(
      id: rows.length + 1,
      owner: owner,
      address: address,
      idempotencyKey: idempotencyKey,
      secret: secret,
      createdAt: createdAt,
    );
    rows.add(wallet);
    return wallet;
  }

  @override
  Future<StoredAgentWallet?> findByIdempotencyKey(String key) async {
    for (final row in rows) {
      if (row.idempotencyKey == key) return row;
    }
    return null;
  }

  @override
  Future<StoredAgentWallet?> findByAddress(StellarAddress address) async {
    for (final row in rows) {
      if (row.address == address) return row;
    }
    return null;
  }
}

/// Records whether each request would follow redirects, then forwards it.
final class _RecordingClient extends http.BaseClient {
  _RecordingClient(this._inner);

  final http.Client _inner;
  final followRedirects = <bool>[];

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) {
    followRedirects.add(request.followRedirects);
    return _inner.send(request);
  }
}

/// A [PaymentRpc] whose simulation fails with [error], as for a transfer the
/// contract rejects.
final class _FailingRpc implements PaymentRpc {
  _FailingRpc(this.error);

  final String error;

  @override
  Future<int> latestLedger() async => 1000;

  @override
  Future<int> ledgerCloseSeconds() async => 5;

  @override
  Future<Simulation> simulate(Uint8List envelope) async =>
      throw SimulationFailed(error);
}
