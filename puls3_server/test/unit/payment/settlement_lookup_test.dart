import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:puls3_server/src/ledger/ledger_errors.dart';
import 'package:puls3_server/src/ledger/soroban_rpc_client.dart';
import 'package:puls3_server/src/payment/settlement_lookup.dart';
import 'package:puls3_server/src/payment/x402/sac_transfer.dart' show rawKey;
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
  authNonce: _nonce,
);

/// The nonce of the signature under test, and another's.
const _nonce = '00000000075bcd15';
const _otherNonce = '0000000000000007';

/// An envelope that carries the authorization of [_payer] with [nonce].
String _envelope(String nonce) => base64.encode([
  ...List.filled(12, 9),
  // ScAddress: account, ed25519 key. The nonce follows it.
  0, 0, 0, 0, 0, 0, 0, 0,
  ...rawKey(_payer),
  for (var i = 0; i < 16; i += 2)
    int.parse(nonce.substring(i, i + 2), radix: 16),
  ...List.filled(12, 9),
]);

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

  /// What `getTransaction` answers per hash; this signature's when absent.
  late Map<String, Map<String, Object?>> transactions;

  setUp(() => transactions = {});

  Map<String, Object?> transaction(Map<String, Object?> body) =>
      transactions[(body['params'] as Map)['hash']] ??
      {'status': 'SUCCESS', 'envelopeXdr': _envelope(_nonce)};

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
          final Map<String, Object?> result;
          if (body['method'] == 'getTransaction') {
            result = transaction(body);
          } else {
            requests.add(body);
            result = pages(requests.length - 1);
          }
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

  test('later pages keep the filters and send no ledger range', () async {
    await lookupOver(
      (call) => call == 0
          ? page([_event(from: otherAccount)], cursor: 'next')
          : page(const []),
    ).check(_transfer);
    final first = requests[0]['params'] as Map;
    final second = requests[1]['params'] as Map;
    expect(second['filters'], first['filters']);
    // The RPC refuses a ledger range together with a cursor.
    expect(second.containsKey('startLedger'), isFalse);
    expect(second.containsKey('endLedger'), isFalse);
  });

  test('the RPC matches the transfer of this payer to this payee', () async {
    await lookupOver((_) => page(const [])).check(_transfer);
    final filter =
        ((requests.single['params'] as Map)['filters'] as List).single as Map;
    final segments = (filter['topics'] as List).single as List;
    expect(segments, hasLength(4));
    expect(segments[0], 'AAAADwAAAAh0cmFuc2Zlcg==');
    for (final (index, address) in [(1, _payer), (2, tiaPayTo)]) {
      final bytes = base64.decode(segments[index] as String);
      // ScVal address, account, ed25519 key.
      expect(bytes.sublist(0, 12), [0, 0, 0, 18, 0, 0, 0, 0, 0, 0, 0, 0]);
      expect(bytes.sublist(12), rawKey(address));
    }
    expect(segments[3], '*');
  });

  test('stops at the first event past the expiration', () async {
    final check = await lookupOver(
      (_) => page(
        [_event(from: otherAccount, ledger: 1060)],
        latest: 1070,
        cursor: 'next',
      ),
    ).check(_transfer);
    expect(check, isA<Lapsed>());
    expect(requests, hasLength(1));
  });

  test('a lookup that takes too long is an error', () async {
    var calls = 0;
    final lookup = SorobanSettlementLookup(
      SorobanRpcClient(
        url: Uri.parse('https://rpc.test'),
        timeout: const Duration(seconds: 5),
        httpClient: MockClient((request) async {
          calls++;
          await Future<void>.delayed(const Duration(milliseconds: 40));
          final body = jsonDecode(request.body) as Map<String, Object?>;
          return http.Response(
            jsonEncode({
              'jsonrpc': '2.0',
              'id': body['id'],
              'result': page([_event(from: otherAccount)], cursor: 'next'),
            }),
            200,
          );
        }),
      ),
      timeout: const Duration(milliseconds: 100),
    );
    await expectLater(
      lookup.check(_transfer),
      throwsA(isA<LedgerException>()),
    );
    final stopped = calls;
    await Future<void>.delayed(const Duration(milliseconds: 150));
    expect(calls, stopped, reason: 'no page is read after giving up');
  });

  group('a transfer is this payment only with its signature', () {
    test('another signature of the same amount is skipped', () async {
      transactions['aa' * 32] = {
        'status': 'SUCCESS',
        'envelopeXdr': _envelope(_otherNonce),
      };
      final check = await lookupOver(
        (_) => page([_event(), _event(tx: 'bb')]),
      ).check(_transfer);
      expect((check as Settled).transaction, 'bb' * 32);
    });

    test('with no transfer of its own it lapses', () async {
      transactions['aa' * 32] = {
        'status': 'SUCCESS',
        'envelopeXdr': _envelope(_otherNonce),
      };
      final check = await lookupOver(
        (_) => page([_event()], latest: 1060),
      ).check(_transfer);
      expect(check, isA<Lapsed>());
    });

    test('a transaction that cannot be read is an error', () async {
      transactions['aa' * 32] = {'status': 'NOT_FOUND'};
      final lookup = lookupOver((_) => page([_event()], latest: 1060));
      await expectLater(
        lookup.check(_transfer),
        throwsA(isA<LedgerException>()),
      );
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
