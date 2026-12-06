import 'dart:typed_data';

import 'package:puls3_domain/puls3_domain.dart';

import '../ledger/classic_asset.dart';
import '../ledger/ledger_errors.dart';
import '../ledger/soroban_rpc_client.dart';
import '../ledger/strkey.dart';
import '../ledger/xdr_reader.dart';
import 'usdc_trustline.dart';

/// The USDC an account holds, read from its trustline.
final class UsdcBalance {
  const UsdcBalance({
    required this.trustline,
    required this.authorized,
    required this.balance,
    required this.sellingLiabilities,
  });

  /// An account without a USDC trustline holds and can spend nothing.
  static const none = UsdcBalance(
    trustline: false,
    authorized: false,
    balance: 0,
    sellingLiabilities: 0,
  );

  /// Whether the account has a USDC trustline at all.
  final bool trustline;

  /// Whether the issuer lets the trustline send USDC (`AUTHORIZED_FLAG`).
  final bool authorized;

  /// The trustline balance, in stroops.
  final int balance;

  /// USDC held back by the account's open sell offers, in stroops.
  final int sellingLiabilities;

  /// What a payment can take now: the balance less what open offers hold
  /// back, and nothing when the trustline is missing or not authorized.
  int get spendable {
    if (!trustline || !authorized) return 0;
    final free = balance - sellingLiabilities;
    return free < 0 ? 0 : free;
  }
}

/// Reads the USDC [UsdcBalance] of an account, such as a custodied agent
/// wallet whose USDC pays its tools (ADR-0006 D6).
abstract interface class UsdcBalanceReader {
  /// Throws a [LedgerException] when the ledger cannot be read.
  Future<UsdcBalance> balanceOf(StellarAddress account);
}

/// [UsdcBalanceReader] over Soroban RPC: one `getLedgerEntries` call for the
/// account's trustline to [asset]. A G-account's USDC lives in that
/// trustline, and the USDC Stellar Asset Contract moves the same balance.
final class RpcUsdcBalanceReader implements UsdcBalanceReader {
  RpcUsdcBalanceReader({
    required SorobanRpcClient rpc,
    required ClassicAsset asset,
  }) : _rpc = rpc,
       _asset = asset;

  final SorobanRpcClient _rpc;
  final ClassicAsset _asset;

  @override
  Future<UsdcBalance> balanceOf(StellarAddress account) async {
    final entry = await _rpc.ledgerEntry(trustlineKey(account, _asset));
    if (entry == null) return UsdcBalance.none;
    try {
      return parseTrustlineEntry(entry, account: account, asset: _asset);
    } on FormatException catch (e) {
      throw LedgerUnavailable(
        'getLedgerEntries answered a trustline that does not parse: '
        '${e.message}',
      );
    }
  }
}

/// The balance in a `LedgerEntryData` TRUSTLINE of [account] for [asset].
///
/// The entry is: type, account id, asset, balance, limit, flags, then an
/// extension that holds the liabilities from version 1 on. Throws a
/// [FormatException] when it is not that trustline or is truncated.
UsdcBalance parseTrustlineEntry(
  Uint8List entry, {
  required StellarAddress account,
  required ClassicAsset asset,
}) {
  final reader = XdrReader(entry);
  if (reader.uint32() != _ledgerEntryTypeTrustline) {
    throw const FormatException('not a trustline entry');
  }
  if (reader.uint32() != _publicKeyTypeEd25519 ||
      !_same(reader.opaque(32), rawKey(account))) {
    throw const FormatException('a trustline of another account');
  }
  final assetXdr = asset.toXdr();
  if (!_same(reader.opaque(assetXdr.length), assetXdr)) {
    throw const FormatException('a trustline to another asset');
  }
  final balance = reader.int64();
  reader.int64(); // limit
  final flags = reader.uint32();
  var selling = 0;
  switch (reader.uint32()) {
    case 0:
      break;
    case 1:
      reader.int64(); // buying liabilities
      selling = reader.int64();
    default:
      throw const FormatException('unknown trustline extension');
  }
  return UsdcBalance(
    trustline: true,
    authorized: flags & _authorizedFlag != 0,
    balance: balance,
    sellingLiabilities: selling,
  );
}

bool _same(List<int> a, List<int> b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}

// From Stellar-ledger-entries.x.
const _ledgerEntryTypeTrustline = 1;
const _publicKeyTypeEd25519 = 0;
const _authorizedFlag = 1;
