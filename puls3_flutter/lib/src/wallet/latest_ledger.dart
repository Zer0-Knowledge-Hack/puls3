import 'package:stellar_flutter_sdk/stellar_flutter_sdk.dart';

import 'wallet_port.dart';

/// Reads the sequence of the latest closed ledger.
///
/// It must come from the network and not from the puls3 server: it bounds how
/// long an authorization the server prepared may stay valid.
typedef LatestLedger = Future<int> Function();

/// The public Stellar Testnet RPC, the same one the TypeScript SDK uses.
const testnetRpcUrl = 'https://soroban-testnet.stellar.org';

/// A [LatestLedger] over the RPC at [rpcUrl]. Any failure, or no answer within
/// [timeout], is a [WalletLedgerUnavailable].
LatestLedger testnetLatestLedger({
  String rpcUrl = testnetRpcUrl,
  Duration timeout = const Duration(seconds: 15),
}) {
  final server = SorobanServer(rpcUrl);
  return () async {
    final int? sequence;
    try {
      final answer = await server.getLatestLedger().timeout(timeout);
      sequence = answer.sequence;
    } on Object {
      throw const WalletLedgerUnavailable();
    }
    if (sequence == null || sequence <= 0) {
      throw const WalletLedgerUnavailable();
    }
    return sequence;
  };
}
