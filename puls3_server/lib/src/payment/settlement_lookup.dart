import '../ledger/ledger_errors.dart';
import '../ledger/sc_val_json.dart';
import '../ledger/soroban_rpc_client.dart';

/// A signed provider payment to look for on chain.
final class SignedTransfer {
  const SignedTransfer({
    required this.asset,
    required this.payer,
    required this.payTo,
    required this.amount,
    required this.ledgerAtSigning,
    required this.expirationLedger,
  });

  /// The USDC SAC (`C…`).
  final String asset;
  final String payer;
  final String payTo;

  /// Stroops.
  final int amount;
  final int ledgerAtSigning;

  /// The last ledger the signature can settle in.
  final int expirationLedger;
}

/// What the chain says about a signed payment.
sealed class SettlementCheck {
  const SettlementCheck();
}

/// The transfer is on chain, in [transaction].
final class Settled extends SettlementCheck {
  const Settled(this.transaction);

  final String transaction;
}

/// Not on chain yet, and the signature can still settle.
final class SettlementPending extends SettlementCheck {
  const SettlementPending();
}

/// The signature expired and the transfer is not on chain: nothing was paid.
final class Lapsed extends SettlementCheck {
  const Lapsed();
}

/// Finds whether a signed provider payment settled (ADR-0006 open
/// decision 6), before any retry.
abstract interface class PaymentSettlementLookup {
  /// Checks [transfer]. [known] are settlement transactions already
  /// attributed to other calls of the same payer, so a second payment of the
  /// same amount to the same provider is not mistaken for this one.
  ///
  /// Throws [LedgerException] when the chain cannot be read; that is never
  /// "not paid".
  Future<SettlementCheck> check(
    SignedTransfer transfer, {
    Set<String> known = const {},
  });
}

/// [PaymentSettlementLookup] over the SAC's `transfer` events
/// (`getEvents`), between the signing ledger and the expiration.
final class SorobanSettlementLookup implements PaymentSettlementLookup {
  SorobanSettlementLookup(this._rpc);

  final SorobanRpcClient _rpc;

  static const _pageSize = 200;

  @override
  Future<SettlementCheck> check(
    SignedTransfer transfer, {
    Set<String> known = const {},
  }) async {
    String? cursor;
    var latest = 0;
    do {
      final page = cursor == null
          ? await _rpc.getEvents(
              startLedger: transfer.ledgerAtSigning,
              endLedger: transfer.expirationLedger + 1,
              filters: [
                RpcEventFilter(contractIds: [transfer.asset]),
              ],
              limit: _pageSize,
            )
          : await _rpc.getEvents(cursor: cursor, limit: _pageSize);
      latest = page.latestLedger;
      for (final event in page.events) {
        final hash = event.txHash;
        if (hash == null || known.contains(hash)) continue;
        if (_matches(event, transfer)) return Settled(hash);
      }
      cursor = page.events.isEmpty ? null : page.cursor;
    } while (cursor != null);
    return latest > transfer.expirationLedger
        ? const Lapsed()
        : const SettlementPending();
  }

  bool _matches(RpcEvent event, SignedTransfer transfer) {
    if (!event.inSuccessfulContractCall ||
        event.contractId != transfer.asset ||
        event.ledger > transfer.expirationLedger) {
      return false;
    }
    final topics = event.topicJson;
    if (topics.length < 3) return false;
    try {
      if (readSymbol(topics[0]) != 'transfer') return false;
      if (readAddress(topics[1]).value != transfer.payer) return false;
      if (readAddress(topics[2]).value != transfer.payTo) return false;
      final value = event.valueJson;
      final amount = value is Map && value.containsKey('map')
          ? readMap(value)['amount']
          : value;
      return readI128(amount) == BigInt.from(transfer.amount);
    } on LedgerUnavailable {
      return false;
    } on FormatException {
      return false;
    }
  }
}
