import 'package:puls3_domain/puls3_domain.dart';
import 'package:puls3_server/src/ledger/stellar_config.dart';
import 'package:puls3_server/src/payment/listed_integrations.dart';
import 'package:test/test.dart';

void main() {
  final testnet = StellarConfig.testnet;

  test('TIA lists getQuote and getRoute at their testnet prices', () {
    final pinned = tiaTestnet.pinned;
    expect(pinned.id, 'tia');
    expect(pinned.network, 'stellar:testnet');
    expect(pinned.allowedPayTo, {
      'GB6GCGWLKAMGQI2D7VIO2VLZFREBJBGCAP7E7ZGXHWWNZIXWLPX5YO7Q',
    });
    expect(pinned.operations.keys, ['getQuote', 'getRoute']);
    expect(pinned.operations['getQuote']!.maxPrice, 1000000);
    expect(pinned.operations['getRoute']!.maxPrice, 2500000);
    expect(
      pinned.operations['getRoute']!.parameters.single.required,
      isTrue,
    );
    expect(
      pinned.receiptFor('ab').toString(),
      'https://remesa-tia-testnet.vercel.app/v1/receipt/tx/ab',
    );
    expect(tiaTestnet.mockUrl!.path, '/v1/quote/mock');
  });

  test('every TIA amount is a positive, bounded number', () {
    for (final op in tiaTestnet.pinned.operations.values) {
      final amount = op.parameters.single;
      expect(amount.minimum, 0.01);
      expect(amount.maximum, 1000000);
    }
  });

  test('every TIA operation is https on the same host', () {
    for (final op in tiaTestnet.pinned.operations.values) {
      expect(op.url.scheme, 'https');
      expect(op.url.host, 'remesa-tia-testnet.vercel.app');
    }
  });

  group('the server listing', () {
    test('is empty by default', () {
      expect(serverIntegrations(const {}, stellar: testnet), isEmpty);
      expect(paidToolsOffReason(const {}, stellar: testnet), isNotNull);
    });

    test('lists TIA on testnet when paid tools are on', () {
      final env = {paidToolsVariable: 'on'};
      expect(paidToolsOffReason(env, stellar: testnet), isNull);
      expect(serverIntegrations(env, stellar: testnet), [tiaTestnet]);
    });

    test('lists nothing on another network, even when on', () {
      final pubnet = StellarConfig.fromEnvironment({
        'PULS3_STELLAR_NETWORK_PASSPHRASE':
            'Public Global Stellar Network ; September 2015',
      });
      final env = {paidToolsVariable: 'on'};
      expect(paidToolsOffReason(env, stellar: pubnet), contains('testnet'));
      expect(serverIntegrations(env, stellar: pubnet), isEmpty);
    });

    test('only "on" turns it on', () {
      expect(
        serverIntegrations({paidToolsVariable: 'true'}, stellar: testnet),
        isEmpty,
      );
    });
  });

  test('the Studio policy lists exactly the listed operations', () {
    final policy = studioToolPolicyFor([tiaTestnet]);
    expect(
      policy.lists(ToolRef(integration: 'tia', operation: 'getRoute')),
      isTrue,
    );
    expect(
      policy.lists(ToolRef(integration: 'tia', operation: 'alert')),
      isFalse,
    );
    expect(policy.maxSpendPerHire, 10000000);
    expect(policy.maxSpendPerDay, 250000000);
    expect(studioToolPolicyFor(const []).listed, isEmpty);
  });

  test('caipNetwork knows testnet and pubnet only', () {
    expect(caipNetwork('Test SDF Network ; September 2015'), 'stellar:testnet');
    expect(
      caipNetwork('Public Global Stellar Network ; September 2015'),
      'stellar:pubnet',
    );
    expect(caipNetwork('Standalone Network ; February 2017'), isNull);
  });
}
