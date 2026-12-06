import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:puls3_domain/puls3_domain.dart';
import 'package:puls3_server/src/agent/usdc_balance.dart';
import 'package:puls3_server/src/agent/usdc_trustline.dart';
import 'package:puls3_server/src/ledger/classic_asset.dart';
import 'package:puls3_server/src/ledger/ledger_errors.dart';
import 'package:puls3_server/src/ledger/soroban_rpc_client.dart';
import 'package:puls3_server/src/ledger/strkey.dart';
import 'package:puls3_server/src/ledger/xdr_invoke_encoder.dart';
import 'package:test/test.dart';

final _wallet = StellarAddress.parse(
  'GCJOMHOLKJJUMFCBC56ZIZTINBAFARFQIWNM4MA4GJ6RJZQI4KH3RIB3',
);
final _other = StellarAddress.parse(
  'GAFUYV5G3SBKIPAFDVAKZVGYNJY3YCMO2KD6OXTU2KYCIEMTM3SMIFKY',
);
const _asset = ClassicAsset.circleTestnetUsdc;

/// A `LedgerEntryData` TRUSTLINE, version 0 or (with liabilities) 1.
List<int> _trustline({
  StellarAddress? account,
  ClassicAsset asset = _asset,
  int balance = 0,
  int flags = 1,
  ({int buying, int selling})? liabilities,
}) {
  final out = XdrWriter()
    ..uint32(1) // TRUSTLINE
    ..uint32(0) // PUBLIC_KEY_TYPE_ED25519
    ..opaque(rawKey(account ?? _wallet))
    ..raw(asset.toXdr())
    ..int64(balance)
    ..int64(0x7fffffffffffffff) // limit
    ..uint32(flags);
  if (liabilities == null) {
    out.uint32(0);
  } else {
    out
      ..uint32(1)
      ..int64(liabilities.buying)
      ..int64(liabilities.selling)
      ..uint32(0); // TrustLineEntryV1 extension
  }
  return out.bytes;
}

/// A Soroban RPC node whose `getLedgerEntries` answers [entries].
({SorobanRpcClient rpc, List<String> keys}) _node(
  List<Map<String, Object?>> Function() entries, {
  int status = 200,
}) {
  final keys = <String>[];
  final client = MockClient((request) async {
    final body = jsonDecode(request.body) as Map<String, Object?>;
    expect(body['method'], 'getLedgerEntries');
    final params = body['params']! as Map<String, Object?>;
    keys.add((params['keys']! as List).single as String);
    return http.Response(
      jsonEncode({
        'jsonrpc': '2.0',
        'id': body['id'],
        'result': {'entries': entries(), 'latestLedger': 10},
      }),
      status,
    );
  });
  return (
    rpc: SorobanRpcClient(
      httpClient: client,
      url: Uri.parse('https://rpc.test'),
      timeout: const Duration(seconds: 5),
    ),
    keys: keys,
  );
}

void main() {
  group('parseTrustlineEntry', () {
    UsdcBalance parse(List<int> entry) => parseTrustlineEntry(
      Uint8List.fromList(entry),
      account: _wallet,
      asset: _asset,
    );

    test('reads the balance of an authorized version 0 trustline', () {
      final balance = parse(_trustline(balance: 12500000));
      expect(balance.trustline, isTrue);
      expect(balance.authorized, isTrue);
      expect(balance.balance, 12500000);
      expect(balance.sellingLiabilities, 0);
      expect(balance.spendable, 12500000);
    });

    test('takes the selling liabilities of a version 1 trustline off', () {
      final balance = parse(
        _trustline(
          balance: 12500000,
          liabilities: (buying: 9000000, selling: 2500000),
        ),
      );
      expect(balance.sellingLiabilities, 2500000);
      expect(balance.spendable, 10000000);
    });

    test('a trustline that is not authorized can spend nothing', () {
      for (final flags in [0, 2]) {
        final balance = parse(_trustline(balance: 12500000, flags: flags));
        expect(balance.authorized, isFalse, reason: 'flags $flags');
        expect(balance.balance, 12500000);
        expect(balance.spendable, 0);
      }
    });

    test('refuses another account, another asset or another entry', () {
      expect(
        () => parse(_trustline(account: _other)),
        throwsA(isA<FormatException>()),
      );
      expect(
        () => parse(
          _trustline(
            asset: ClassicAsset.parse('EURC:${_asset.issuer}'),
          ),
        ),
        throwsA(isA<FormatException>()),
      );
      expect(
        () => parse([0, 0, 0, 0, ..._trustline().skip(4)]),
        throwsA(isA<FormatException>()),
      );
      expect(
        () => parse(_trustline().take(60).toList()),
        throwsA(isA<FormatException>()),
      );
    });
  });

  group('RpcUsdcBalanceReader', () {
    test('reads the trustline key of the wallet and its balance', () async {
      final node = _node(
        () => [
          {'xdr': base64Encode(_trustline(balance: 30000000))},
        ],
      );
      final reader = RpcUsdcBalanceReader(rpc: node.rpc, asset: _asset);

      final balance = await reader.balanceOf(_wallet);

      expect(balance.spendable, 30000000);
      expect(node.keys, [base64Encode(trustlineKey(_wallet, _asset))]);
    });

    test('a wallet without a trustline holds nothing', () async {
      final node = _node(() => []);
      final balance = await RpcUsdcBalanceReader(
        rpc: node.rpc,
        asset: _asset,
      ).balanceOf(_wallet);
      expect(balance.trustline, isFalse);
      expect(balance.spendable, 0);
    });

    test('an entry that does not parse is LedgerUnavailable', () async {
      final node = _node(
        () => [
          {'xdr': base64Encode(_trustline(account: _other))},
        ],
      );
      await expectLater(
        RpcUsdcBalanceReader(rpc: node.rpc, asset: _asset).balanceOf(_wallet),
        throwsA(isA<LedgerUnavailable>()),
      );
    });

    test('an unreachable node is LedgerUnavailable', () async {
      final node = _node(() => [], status: 503);
      await expectLater(
        RpcUsdcBalanceReader(rpc: node.rpc, asset: _asset).balanceOf(_wallet),
        throwsA(isA<LedgerUnavailable>()),
      );
    });
  });
}
