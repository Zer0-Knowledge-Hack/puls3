import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:puls3_server/src/ledger/ledger_errors.dart';
import 'package:puls3_server/src/ledger/soroban_rpc_client.dart';
import 'package:puls3_server/src/payment/settlement_lookup.dart';
import 'package:test/test.dart';

import 'x402_support.dart';

const _payer = 'GDVEU3DD4KOFECV66VIHWEZOYX4ZKR3WV27L464SIIPOU2IUI3JCZA57';

const _transfer = SignedTransfer(
  asset: usdc,
  payer: _payer,
  payTo: tiaPayTo,
  amount: 1000000,
  ledgerAtSigning: 1000,
  expirationLedger: 1050,
);

Map<String, Object?> _event({
  String from = _payer,
  String to = tiaPayTo,
  Object? value = const {'i128': '1000000'},
  String contract = usdc,
  int ledger = 1010,
  String tx = 'aa',
  String symbol = 'transfer',
}) => {
  'ledger': ledger,
  'contractId': contract,
  'topicJson': [
    {'symbol': symbol},
    {'address': from},
    {'address': to},
    {'string': 'USDC:GBBD47IF6LWK7P7MDEVSCWR7DPUWV3NY3DTQEVFL4NAT4AQH3ZLLFLA5'},
  ],
  'valueJson': value,
  'txHash': tx * 32,
};

void main() {
  late List<Map<String, Object?>> requests;

  SorobanSettlementLookup lookupOver(
    Map<String, Object?> Function(int call) pages,
  ) {
    requests = [];
    return SorobanSettlementLookup(
      SorobanRpcClient(
        url: Uri.parse('https://rpc.test'),
        timeout: const Duration(seconds: 5),
        httpClient: MockClient((request) async {
          final body = jsonDecode(request.body) as Map<String, Object?>;
          requests.add(body);
          final result = pages(requests.length - 1);
          return http.Response(
            jsonEncode({'jsonrpc': '2.0', 'id': body['id'], 'result': result}),
            200,
          );
        }),
      ),
    );
  }

  Map<String, Object?> page(
    List<Map<String, Object?>> events, {
    int latest = 1020,
    String? cursor,
  }) => {'events': events, 'latestLedger': latest, 'cursor': ?cursor};

  test('finds the matching transfer and reads the signing window', () async {
    final check = await lookupOver(
      (_) => [
        page([_event()]),
      ].single,
    ).check(_transfer);
    expect(check, isA<Settled>());
    expect((check as Settled).transaction, 'aa' * 32);
    final params = requests.single['params'] as Map;
    expect(params['startLedger'], 1000);
    expect(params['endLedger'], 1051);
    expect((params['filters'] as List).single['contractIds'], [usdc]);
  });

  test('a muxed transfer map is read too', () async {
    final check = await lookupOver(
      (_) => page([
        _event(
          value: {
            'map': [
              {
                'key': {'symbol': 'amount'},
                'val': {'i128': '1000000'},
              },
              {
                'key': {'symbol': 'to_muxed_id'},
                'val': {'u64': '7'},
              },
            ],
          },
        ),
      ]),
    ).check(_transfer);
    expect(check, isA<Settled>());
  });

  group('other transfers do not count', () {
    final cases = {
      'another payer': _event(from: otherAccount),
      'another payee': _event(to: otherAccount),
      'another amount': _event(value: const {'i128': '999999'}),
      'another event': _event(symbol: 'mint'),
      'after the expiration': _event(ledger: 1051),
    };
    cases.forEach((name, event) {
      test(name, () async {
        final check = await lookupOver(
          (_) => page([event], latest: 1060),
        ).check(_transfer);
        expect(check, isA<Lapsed>());
      });
    });

    test('a transaction already attributed to another call', () async {
      final check = await lookupOver(
        (_) => page([_event()], latest: 1060),
      ).check(_transfer, known: {'aa' * 32});
      expect(check, isA<Lapsed>());
    });
  });

  test('pending while the signature can still settle', () async {
    final check = await lookupOver(
      (_) => page(const [], latest: 1040),
    ).check(_transfer);
    expect(check, isA<SettlementPending>());
  });

  test('reads every page', () async {
    final check = await lookupOver(
      (call) => call == 0
          ? page([_event(from: otherAccount)], cursor: 'next')
          : page([_event(tx: 'bb')]),
    ).check(_transfer);
    expect((check as Settled).transaction, 'bb' * 32);
    expect((requests[1]['params'] as Map)['pagination'], {
      'limit': 200,
      'cursor': 'next',
    });
  });

  test('an unreadable chain is an error, never "not paid"', () async {
    final lookup = SorobanSettlementLookup(
      SorobanRpcClient(
        url: Uri.parse('https://rpc.test'),
        timeout: const Duration(seconds: 5),
        httpClient: MockClient((_) async => http.Response('down', 503)),
      ),
    );
    await expectLater(
      lookup.check(_transfer),
      throwsA(isA<LedgerException>()),
    );
  });
}
