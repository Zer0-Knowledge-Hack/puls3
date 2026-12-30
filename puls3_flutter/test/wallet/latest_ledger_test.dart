import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:puls3_flutter/src/wallet/latest_ledger.dart';
import 'package:puls3_flutter/src/wallet/wallet_port.dart';

void main() {
  /// A local RPC that answers every request with [status] and [body].
  Future<String> rpc(Object body, {int status = 200}) async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(() => server.close(force: true));
    server.listen((request) async {
      final call = jsonDecode(await utf8.decodeStream(request)) as Map;
      expect(call['method'], 'getLatestLedger');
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
    expect(await testnetLatestLedger(rpcUrl: url)(), 6513428);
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
        testnetLatestLedger(rpcUrl: url)(),
        throwsA(isA<WalletLedgerUnavailable>()),
      );
    }
  });
}
