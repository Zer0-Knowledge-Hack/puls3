import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:puls3_server/src/chain/chain_log.dart';
import 'package:puls3_server/src/payment/listed_integrations.dart';
import 'package:puls3_server/src/payment/listing_check.dart';
import 'package:puls3_server/src/payment/x402/x402_client.dart'
    show maxResponseBytes;
import 'package:test/test.dart';

import 'x402_support.dart';

/// A TIA that answers 402 with [route] for /v1/route, the listed quote terms
/// for /v1/quote, and [mockStatus] for the mock.
MockClient _tia({
  Map<String, Object?>? route,
  int routeStatus = 402,
  int mockStatus = 200,
  List<Uri>? seen,
}) => MockClient((request) async {
  seen?.add(request.url);
  final path = request.url.path;
  if (path == '/v1/quote/mock') return http.Response('{}', mockStatus);
  final terms_ = path == '/v1/route'
      ? (route ?? terms(amount: '2500000'))
      : terms(amount: '1000000');
  if (path == '/v1/route' && routeStatus != 402) {
    return http.Response('', routeStatus);
  }
  return http.Response(
    '{}',
    402,
    headers: {
      'payment-required': paymentRequiredHeader([terms_]),
    },
  );
});

Future<List<ListingProblem>> _check(MockClient client) =>
    checkListing(tiaTestnet, usdcSac: usdc, client: client);

void main() {
  test('the listed terms pass, and every operation is probed', () async {
    final seen = <Uri>[];
    expect(await _check(_tia(seen: seen)), isEmpty);
    expect(seen.map((u) => '${u.path}?${u.query}'), [
      '/v1/quote?amount=100',
      '/v1/route?amount=100',
      '/v1/quote/mock?',
    ]);
  });

  final cases = {
    'a price above the listing': terms(amount: '2500001'),
    'a payTo outside the listing': terms(
      amount: '2500000',
      payTo: otherAccount,
    ),
    'another network': terms(amount: '2500000', network: 'stellar:pubnet'),
    'another asset': terms(amount: '2500000', asset: otherContract),
    'a long signature lifetime': terms(
      amount: '2500000',
      maxTimeoutSeconds: 3600,
    ),
  };
  cases.forEach((name, offered) {
    test('$name is a problem', () async {
      final problems = await _check(_tia(route: offered));
      expect(problems.single.operation, 'getRoute');
    });
  });

  test('an operation that does not answer 402 is a problem', () async {
    final problems = await _check(_tia(routeStatus: 500));
    expect(problems.single, (
      operation: 'getRoute',
      problem: 'answered 500, not 402',
    ));
  });

  test('each problem is logged as a warning', () async {
    final logged = <(ChainLogLevel, String)>[];
    await warnListingProblems(
      [tiaTestnet],
      usdcSac: usdc,
      client: _tia(mockStatus: 404),
      log: (level, message) => logged.add((level, message)),
    );
    expect(logged, [
      (
        ChainLogLevel.warning,
        'The listing of tia does not hold: mock answered 404, not 200',
      ),
    ]);
  });

  test('a listing that holds logs nothing', () async {
    final logged = <String>[];
    await warnListingProblems(
      [tiaTestnet],
      usdcSac: usdc,
      client: _tia(),
      log: (_, message) => logged.add(message),
    );
    expect(logged, isEmpty);
  });

  test('an answer too large to read is a problem', () async {
    final client = MockClient(
      (_) async => http.Response.bytes(Uint8List(maxResponseBytes + 1), 402),
    );
    final problems = await _check(client);
    expect(problems.map((p) => p.problem).toSet(), {
      'no answer: ClientException',
    });
    expect(problems.map((p) => p.operation), ['getQuote', 'getRoute', 'mock']);
  });

  test('a mock that does not answer 200 is a problem', () async {
    final problems = await _check(_tia(mockStatus: 404));
    expect(problems.single.operation, 'mock');
  });
}
