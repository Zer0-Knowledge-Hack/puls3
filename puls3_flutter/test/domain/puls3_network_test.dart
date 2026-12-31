import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:puls3_flutter/src/domain/project_links.dart';
import 'package:puls3_flutter/src/domain/puls3_network.dart';
import 'package:puls3_flutter/src/domain/stellar_explorer.dart';
import 'package:stellar_flutter_sdk/stellar_flutter_sdk.dart';

import '../helpers.dart';

/// [testMainnet] with other values.
Puls3Network _mainnet({
  String? identity,
  String? reputation,
  String? origin,
  String? rpc,
}) => Puls3Network(
  id: testMainnet.id,
  shortName: testMainnet.shortName,
  passphrase: testMainnet.passphrase,
  escrow: testMainnet.escrow,
  identityRegistry: identity ?? testMainnet.identityRegistry,
  reputationRegistry: reputation ?? testMainnet.reputationRegistry,
  usdc: testMainnet.usdc,
  usdcIssuer: testMainnet.usdcIssuer,
  registrationOrigin: origin ?? testMainnet.registrationOrigin,
  rpcUrl: rpc ?? testMainnet.rpcUrl,
  horizonUrl: testMainnet.horizonUrl,
  explorerUrl: testMainnet.explorerUrl,
);

void main() {
  group('resolveNetwork', () {
    test('testnet unless the build says mainnet', () {
      expect(resolveNetwork(''), same(testnetNetwork));
      expect(resolveNetwork(' '), same(testnetNetwork));
      expect(resolveNetwork('testnet'), same(testnetNetwork));
      expect(resolveNetwork('mainnet'), same(mainnetNetwork));
      expect(resolveNetwork(' Public '), same(mainnetNetwork));
    });

    test('a typo is refused', () {
      expect(() => resolveNetwork('mainet'), throwsStateError);
    });

    test('tests run on testnet', () {
      expect(networkOfBuild().passphrase, Network.TESTNET.networkPassphrase);
    });
  });

  group('withOverrides', () {
    test('blank values keep the ones of the network', () {
      // --dart-define-from-file=../.env defines an unset value as ''.
      final same = testnetNetwork.withOverrides(
        escrow: '  \t',
        registrationOrigin: ' / ',
      );
      expect(same.escrow, testnetEscrowContractAddress);
      expect(same.registrationOrigin, testnetRegistrationOrigin);
      expect(same.rpcUrl, testnetNetwork.rpcUrl);
    });

    test('set values win, trimmed and without a final slash', () {
      final other = testnetNetwork.withOverrides(
        escrow: ' CUSTOM ',
        registrationOrigin: 'http://localhost:8082/',
        rpcUrl: ' https://rpc.example ',
      );
      expect(other.escrow, 'CUSTOM');
      expect(other.registrationOrigin, 'http://localhost:8082');
      expect(other.rpcUrl, 'https://rpc.example');
      expect(other.passphrase, testnetNetwork.passphrase);
      expect(other.identityRegistry, testnetNetwork.identityRegistry);
    });
  });

  test('mainnet uses the public network', () {
    expect(mainnetNetwork.isMainnet, isTrue);
    expect(testnetNetwork.isMainnet, isFalse);
    expect(mainnetNetwork.passphrase, Network.PUBLIC.networkPassphrase);
    expect(mainnetNetwork.name, 'Stellar Mainnet');
    expect(
      mainnetNetwork.transactionUrl('ab'),
      'https://stellar.expert/explorer/public/tx/ab',
    );
  });

  test('the explorer links follow the network of the app', () {
    useNetwork(testMainnet);
    const base = 'https://stellar.expert/explorer/public';
    expect(stellarExpertTxUrl('ab'), '$base/tx/ab');
    expect(stellarExpertAccountUrl('GA'), '$base/account/GA');
    expect(stellarExpertContractUrl('CA'), '$base/contract/CA');
    expect(defaultEscrowContractAddress, testMainnet.escrow);
  });

  test('the mainnet contracts are the recorded deployment', () {
    final file = File('../contracts/deployments/mainnet.json');
    if (!file.existsSync()) {
      expect(mainnetNetwork.escrow, isEmpty);
      expect(mainnetNetwork.identityRegistry, isEmpty);
      expect(mainnetNetwork.reputationRegistry, isEmpty);
      return;
    }
    final contracts =
        (jsonDecode(file.readAsStringSync()) as Map)['contracts'] as Map;
    String id(String name) => (contracts[name] as Map)['contract_id'] as String;
    expect(mainnetNetwork.escrow, id('escrow'));
    expect(mainnetNetwork.identityRegistry, id('identity_registry'));
    expect(mainnetNetwork.reputationRegistry, id('reputation_registry'));
  });

  test('the testnet signing key is the one of the SDK', () {
    final sdk = File('../puls3_sdk_ts/src/network.ts').readAsStringSync();
    expect(sdk, contains("serverSigningKey: '$testnetSigningKey'"));
  });

  group('mainnetBuildProblem', () {
    String? problem({
      Puls3Network network = testMainnet,
      String apiUrl = 'https://api.example/',
      String wallet = 'freighter',
      String hire = 'server',
      String studio = 'server',
      Map<String, String> authPins = const {'homeDomain': 'api.example'},
    }) => mainnetBuildProblem(
      network,
      apiUrl: apiUrl,
      wallet: wallet,
      hire: hire,
      studio: studio,
      authPins: authPins,
    );

    test('a complete mainnet build may start', () => expect(problem(), isNull));

    test('testnet is never stopped', () {
      expect(
        problem(
          network: testnetNetwork,
          apiUrl: 'http://localhost:8080',
          wallet: 'mock',
          hire: 'demo',
          studio: 'demo',
          authPins: const {'homeDomain': ''},
        ),
        isNull,
      );
    });

    test('today mainnet is not deployed, so its build does not start', () {
      expect(problem(network: mainnetNetwork), contains('escrow contract'));
    });

    test('a testnet value under the mainnet name is refused', () {
      for (final network in [
        testMainnet.withOverrides(escrow: testnetNetwork.escrow),
        testMainnet.withOverrides(
          registrationOrigin: testnetNetwork.registrationOrigin,
        ),
        testMainnet.withOverrides(rpcUrl: testnetNetwork.rpcUrl),
      ]) {
        expect(problem(network: network), contains('is the testnet one'));
      }
      for (final url in [
        testnetApiUrl,
        'https://PULS3-TESTNET.serverpod.space//',
        'https://puls3-testnet.api.serverpod.space./',
        'https://soroban-testnet.stellar.org/',
      ]) {
        expect(problem(apiUrl: url), contains('is the testnet one'));
        for (final network in [
          testMainnet.withOverrides(registrationOrigin: url),
          testMainnet.withOverrides(rpcUrl: url),
        ]) {
          expect(problem(network: network), contains('is the testnet one'));
        }
      }
      expect(
        problem(
          authPins: const {'homeDomain': 'puls3-testnet.api.serverpod.space'},
        ),
        contains('is the testnet one'),
      );
      expect(
        problem(authPins: const {'serverSigningKey': ' $testnetSigningKey '}),
        contains('serverSigningKey is the testnet one'),
      );
      expect(
        problem(network: _mainnet(identity: testnetNetwork.identityRegistry)),
        contains('Identity Registry is the testnet one'),
      );
      expect(
        problem(
          network: _mainnet(reputation: testnetNetwork.reputationRegistry),
        ),
        contains('Reputation Registry is the testnet one'),
      );
    });

    test('an empty or unusable URL is refused', () {
      expect(
        problem(network: _mainnet(origin: '')),
        contains('registration origin is not set'),
      );
      expect(
        problem(network: _mainnet(rpc: '')),
        contains('RPC URL is not set'),
      );
      expect(problem(apiUrl: 'https:'), contains('https URL'));
      expect(
        problem(network: _mainnet(rpc: 'http://rpc.example')),
        contains('https URL'),
      );
    });

    test('a demo backend, plain http or a missing sign-in pin is refused', () {
      expect(problem(wallet: 'mock'), contains('WALLET=freighter'));
      expect(problem(hire: 'demo'), contains('HIRE=server'));
      expect(problem(studio: 'demo'), contains('STUDIO=server'));
      expect(problem(apiUrl: 'http://api.example/'), contains('https'));
      expect(
        problem(authPins: const {'homeDomain': ' '}),
        contains('homeDomain'),
      );
    });
  });
}
