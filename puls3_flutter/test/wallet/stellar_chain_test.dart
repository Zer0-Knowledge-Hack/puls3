import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:puls3_flutter/src/domain/stellar_explorer.dart';
import 'package:puls3_flutter/src/wallet/stellar_chain.dart';
import 'package:puls3_flutter/src/wallet/wallet_port.dart';
import 'package:stellar_flutter_sdk/stellar_flutter_sdk.dart';

void main() {
  final methods = <String>[];
  setUp(methods.clear);

  /// A local RPC that answers every request with [status] and [body].
  Future<String> rpc(Object body, {int status = 200}) async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(() => server.close(force: true));
    server.listen((request) async {
      final call = jsonDecode(await utf8.decodeStream(request)) as Map;
      methods.add(call['method'] as String);
      request.response
        ..statusCode = status
        ..headers.contentType = ContentType.json
        ..write(jsonEncode(body));
      await request.response.close();
    });
    return 'http://127.0.0.1:${server.port}';
  }

  test('reads the latest sequence from the RPC', () async {
    final url = await rpc({
      'jsonrpc': '2.0',
      'id': 1,
      'result': {'id': 'aa', 'protocolVersion': 30, 'sequence': 6513428},
    });
    expect(await RpcStellarChain(rpcUrl: url).latestLedger(), 6513428);
    expect(methods, ['getLatestLedger']);
  });

  test('an RPC error or an answer without a sequence is refused', () async {
    final error = await rpc({
      'jsonrpc': '2.0',
      'id': 1,
      'error': {'code': -32603, 'message': 'internal'},
    });
    final broken = await rpc({'oops': true}, status: 503);
    for (final url in [error, broken]) {
      await expectLater(
        RpcStellarChain(rpcUrl: url).latestLedger(),
        throwsA(isA<WalletLedgerUnavailable>()),
      );
    }
  });

  group('contract reads', () {
    final client = KeyPair.random().accountId;
    XdrSCMapEntry field(String name, XdrSCVal value) =>
        XdrSCMapEntry(XdrSCVal.forSymbol(name), value);

    Map<String, Object?> simulated(XdrSCVal value) => {
      'jsonrpc': '2.0',
      'id': 1,
      'result': {
        'latestLedger': 10,
        'results': [
          {'auth': <String>[], 'xdr': value.toBase64EncodedXdrString()},
        ],
      },
    };

    test('reads whose job it is and what it pays', () async {
      final url = await rpc(
        simulated(
          XdrSCVal.forMap([
            field('agent_id', XdrSCVal.forU32(42)),
            field('budget', XdrSCVal.forI128Parts(BigInt.zero, BigInt.from(7))),
            field('client', XdrSCVal.forAccountAddress(client)),
            field('evaluator', XdrSCVal.forAccountAddress(client)),
          ]),
        ),
      );
      final job = await RpcStellarChain(
        rpcUrl: url,
      ).escrowJob(testnetEscrowContractAddress, BigInt.from(9));
      expect(methods, ['simulateTransaction']);
      expect(job?.client, client);
      expect(job?.evaluator, client);
      expect(job?.agentId, 42);
      expect(job?.budgetUsdcStroops, BigInt.from(7));
    });

    test('a job the contract does not know is null', () async {
      final url = await rpc({
        'jsonrpc': '2.0',
        'id': 1,
        'result': {
          'latestLedger': 10,
          'error': 'HostError: Error(Contract, #1)\n\nEvent log',
        },
      });
      expect(
        await RpcStellarChain(
          rpcUrl: url,
        ).escrowJob(testnetEscrowContractAddress, BigInt.one),
        isNull,
      );
    });

    test('any other simulation error is not a missing job', () async {
      for (final error in [
        'HostError: Error(Contract, #10)',
        'HostError: Error(Storage, MissingValue)',
        'HostError: Error(Budget, ExceededLimit)\nError(Contract, #1)',
      ]) {
        final url = await rpc({
          'jsonrpc': '2.0',
          'id': 1,
          'result': {'latestLedger': 10, 'error': error},
        });
        await expectLater(
          RpcStellarChain(
            rpcUrl: url,
          ).escrowJob(testnetEscrowContractAddress, BigInt.one),
          throwsA(isA<WalletLedgerUnavailable>()),
          reason: error,
        );
      }
    });

    test('an answer that is not a job is refused', () async {
      final url = await rpc(simulated(XdrSCVal.forVoid()));
      await expectLater(
        RpcStellarChain(
          rpcUrl: url,
        ).escrowJob(testnetEscrowContractAddress, BigInt.one),
        throwsA(isA<WalletLedgerUnavailable>()),
      );
    });

    test('reads which draft an agent is and which account it pays', () async {
      final id = await RpcStellarChain(
        rpcUrl: await rpc(
          simulated(XdrSCVal.forBytes(utf8.encode('studio-7'))),
        ),
      ).registeredAgent(testnetIdentityRegistryAddress, 42);
      expect(id.catalogId, 'studio-7');
      expect(id.manifestVersion, isNull);
      expect(methods, List.filled(3, 'simulateTransaction'));

      final version = await RpcStellarChain(
        rpcUrl: await rpc(simulated(XdrSCVal.forBytes(utf8.encode('12')))),
      ).registeredAgent(testnetIdentityRegistryAddress, 42);
      expect(version.manifestVersion, 12);

      final wallet = await RpcStellarChain(
        rpcUrl: await rpc(simulated(XdrSCVal.forAccountAddress(client))),
      ).registeredAgent(testnetIdentityRegistryAddress, 42);
      expect(wallet.catalogId, isNull);
      expect(wallet.paymentWallet, client);
    });
  });
}
