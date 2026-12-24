import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:puls3_domain/puls3_domain.dart';
import 'package:puls3_server/src/ledger/escrow_job_window.dart';
import 'package:puls3_server/src/ledger/ledger_errors.dart';
import 'package:puls3_server/src/ledger/soroban_rpc_client.dart';
import 'package:test/test.dart';

// Built with `@stellar/stellar-base` 15.0.0, not with the code under test:
// the persistent entry `JobApprovalWindow(35)` of the contract whose 32 bytes
// are all 7, holding 43200.
final _escrow = StellarAddress.parse(
  'CADQOBYHA4DQOBYHA4DQOBYHA4DQOBYHA4DQOBYHA4DQOBYHA4DQP5KR',
);
const _key =
    'AAAABgAAAAEHBwcHBwcHBwcHBwcHBwcHBwcHBwcHBwcHBwcHBwcHBwAAABAAAAABAAAAAgAA'
    'AA8AAAARSm9iQXBwcm92YWxXaW5kb3cAAAAAAAAFAAAAAAAAACMAAAAB';
const _entry =
    'AAAABgAAAAAAAAABBwcHBwcHBwcHBwcHBwcHBwcHBwcHBwcHBwcHBwcHBwcAAAAQAAAAAQAA'
    'AAIAAAAPAAAAEUpvYkFwcHJvdmFsV2luZG93AAAAAAAABQAAAAAAAAAjAAAAAQAAAAUAAAAA'
    'AACowA==';

void main() {
  late List<Map<String, Object?>> requests;

  Future<int?> read(Map<String, Object?> answer) {
    requests = [];
    final rpc = SorobanRpcClient(
      url: Uri.parse('https://rpc.example'),
      timeout: const Duration(seconds: 5),
      httpClient: MockClient((request) async {
        requests.add(jsonDecode(request.body) as Map<String, Object?>);
        return http.Response(
          jsonEncode({'jsonrpc': '2.0', 'id': 1, ...answer}),
          200,
        );
      }),
    );
    return ledgerJobApprovalWindow(rpc, escrow: _escrow)(35);
  }

  Map<String, Object?> entries(List<String> xdr) => {
    'result': {
      'entries': [
        for (final data in xdr) {'xdr': data},
      ],
      'latestLedger': 10,
    },
  };

  String changed(void Function(Uint8List bytes) change) {
    final bytes = Uint8List.fromList(base64Decode(_entry));
    change(bytes);
    return base64Encode(bytes);
  }

  test('reads the snapshot of the job', () async {
    expect(await read(entries([_entry])), 43200);

    expect(requests.single['method'], 'getLedgerEntries');
    expect((requests.single['params']! as Map)['keys'], [_key]);
  });

  test('is null when the escrow stores no snapshot', () async {
    expect(await read(entries([])), isNull);
  });

  final broken = {
    'another kind of entry': changed((b) => b[3] = 0),
    "another job's entry": changed((b) => b[b.length - 17] = 36),
    'a value that is not a u64': changed((b) => b[b.length - 9] = 6),
    'a value above 63 bits': changed((b) => b[b.length - 8] = 0x80),
    'a truncated entry': base64Encode(base64Decode(_entry).sublist(0, 60)),
    'trailing bytes': base64Encode([...base64Decode(_entry), 0, 0, 0, 0]),
  };
  for (final MapEntry(key: name, value: data) in broken.entries) {
    test('$name is LedgerUnavailable, never a missing snapshot', () async {
      await expectLater(
        read(entries([data])),
        throwsA(isA<LedgerUnavailable>()),
      );
    });
  }

  test('a node error is a LedgerException, never a missing snapshot', () async {
    await expectLater(
      read({
        'error': {'code': -32603, 'message': 'down'},
      }),
      throwsA(isA<LedgerException>()),
    );
  });
}
