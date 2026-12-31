import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:puls3_flutter/src/domain/puls3_network.dart';
import 'package:puls3_flutter/src/hire/hire_gateway.dart';
import 'package:puls3_flutter/src/hire/wallet_funds.dart';
import 'package:stellar_flutter_sdk/stellar_flutter_sdk.dart' show StellarSDK;

import '../helpers.dart';

/// The message of the [HireInsufficientFunds] that [check] throws.
String _refusal(void Function() check) {
  try {
    check();
  } on HireInsufficientFunds catch (e) {
    return e.message;
  }
  fail('expected HireInsufficientFunds');
}

void main() {
  group('horizonAmountToStroops', () {
    test('reads Horizon amounts with integer math', () {
      expect(horizonAmountToStroops('0.1000000'), 1000000);
      expect(horizonAmountToStroops('12.5'), 125000000);
      expect(horizonAmountToStroops('0'), 0);
      expect(horizonAmountToStroops('250000.0000001'), 2500000000001);
    });

    test('anything else is not an amount', () {
      for (final amount in ['', '-1.0', '1.12345678', 'abc', '1,5']) {
        expect(
          () => horizonAmountToStroops(amount),
          throwsFormatException,
          reason: amount,
        );
      }
    });
  });

  group('requireFunds', () {
    test('the exact price is enough', () {
      requireFunds(
        const WalletFunds(accountExists: true, usdcStroops: 1000000),
        1000000,
      );
    });

    test('too little USDC names the price and the balance', () {
      final message = _refusal(
        () => requireFunds(
          const WalletFunds(accountExists: true, usdcStroops: 500000),
          1000000,
        ),
      );
      expect(message, contains('costs 0.10 USDC'));
      expect(message, contains('holds 0.05 USDC'));
      expect(message, contains('faucet.circle.com'));
      expect(message, contains('Nothing was signed'));
    });

    test('no trustline names the USDC issuer', () {
      final message = _refusal(
        () => requireFunds(const WalletFunds(accountExists: true), 1000000),
      );
      expect(message, contains('no USDC trustline'));
      expect(message, contains(testnetNetwork.usdcIssuer));
    });

    test('an account not on testnet says to fund it first', () {
      final message = _refusal(
        () => requireFunds(const WalletFunds(accountExists: false), 1000000),
      );
      expect(message, contains('not on Stellar Testnet'));
      expect(message, contains('Friendbot'));
    });

    test('on mainnet no message mentions testnet or a faucet', () {
      for (final funds in const [
        WalletFunds(accountExists: false),
        WalletFunds(accountExists: true),
        WalletFunds(accountExists: true, usdcStroops: 1),
      ]) {
        final message = _refusal(
          () => requireFunds(funds, 1000000, network: mainnetNetwork),
        );
        expect(
          message,
          isNot(
            matches(RegExp('testnet|faucet|friendbot', caseSensitive: false)),
          ),
        );
        expect(message, contains('0.10 USDC'));
        expect(message, contains('Nothing was signed'));
      }
    });
  });

  test('a payment that cannot be prepared names the USDC it needs', () {
    expect(HirePaymentNotPrepared().message, contains('enough testnet USDC'));
    useNetwork(testMainnet);
    expect(HirePaymentNotPrepared().message, contains('enough USDC and XLM'));
  });

  test('reads only the USDC of its network', () async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(() => server.close(force: true));
    const account = 'GCL2Q3PX6FDMF7XMSE7C6UEHYVEER2ZTVIQEJVUSSL4IFQX7YOIZEPOV';
    Map<String, Object> usdc(String issuer, String balance) => {
      'balance': balance,
      'limit': '1000.0000000',
      'buying_liabilities': '0.0000000',
      'selling_liabilities': '0.0000000',
      'last_modified_ledger': 1,
      'is_authorized': true,
      'asset_type': 'credit_alphanum4',
      'asset_code': 'USDC',
      'asset_issuer': issuer,
    };
    server.listen((request) async {
      request.response
        ..headers.contentType = ContentType.json
        ..write(
          jsonEncode({
            '_links': {
              for (final name in const [
                'self',
                'transactions',
                'operations',
                'payments',
                'effects',
                'offers',
                'trades',
                'data',
              ])
                name: {'href': 'http://localhost'},
            },
            'id': account,
            'account_id': account,
            'sequence': '1',
            'subentry_count': 2,
            'last_modified_ledger': 1,
            'thresholds': {
              'low_threshold': 0,
              'med_threshold': 0,
              'high_threshold': 0,
            },
            'flags': {
              'auth_required': false,
              'auth_revocable': false,
              'auth_immutable': false,
              'auth_clawback_enabled': false,
            },
            'balances': [
              usdc(testnetNetwork.usdcIssuer, '5.0000000'),
              usdc(mainnetNetwork.usdcIssuer, '7.0000000'),
            ],
            'signers': <Object>[],
            'data': <String, String>{},
            'num_sponsoring': 0,
            'num_sponsored': 0,
            'paging_token': account,
          }),
        );
      await request.response.close();
    });
    final horizon = StellarSDK('http://127.0.0.1:${server.port}');
    final onTestnet = await fundsReader(testnetNetwork, horizon: horizon)(
      account,
    );
    final onMainnet = await fundsReader(mainnetNetwork, horizon: horizon)(
      account,
    );
    expect(onTestnet.usdcStroops, 50000000);
    expect(onMainnet.usdcStroops, 70000000);
  });
}
