import 'dart:convert';

import '../ledger/ledger_errors.dart';
import '../ledger/sc_val_json.dart';
import '../ledger/soroban_rpc_client.dart';
import 'x402/sac_transfer.dart' show rawKey;
import 'x402/x402_xdr.dart';

/// A signed provider payment to look for on chain.
final class SignedTransfer {
  const SignedTransfer({
    required this.asset,
    required this.payer,
    required this.payTo,
    required this.amount,
    required this.ledgerAtSigning,
    required this.expirationLedger,
    required this.authNonce,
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

  /// The nonce of the signed authorization entry, as 16 hex digits.
  final String authNonce;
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
  SorobanSettlementLookup(
    this._rpc, {
    this.timeout = const Duration(seconds: 20),
  });

  final SorobanRpcClient _rpc;

  /// How long one check may take before the chain counts as unreadable.
  final Duration timeout;

  static const _pageSize = 200;

  @override
  Future<SettlementCheck> check(
    SignedTransfer transfer, {
    Set<String> known = const {},
  }) async {
    // The RPC does not keep the filters in the cursor, so every page sends
    // them. It refuses a ledger range together with a cursor.
    final filters = [
      RpcEventFilter(
        contractIds: [transfer.asset],
        topics: [
          [
            _symbol('transfer'),
            _account(transfer.payer),
            _account(transfer.payTo),
            '*',
          ],
        ],
      ),
    ];
    final elapsed = Stopwatch()..start();
    String? cursor;
    var latest = 0;
    do {
      final left = timeout - elapsed.elapsed;
      if (left <= Duration.zero) throw _tooSlow();
      final page = await _rpc
          .getEvents(
            startLedger: cursor == null ? transfer.ledgerAtSigning : null,
            endLedger: cursor == null ? transfer.expirationLedger + 1 : null,
            filters: filters,
            cursor: cursor,
            limit: _pageSize,
          )
          .timeout(left, onTimeout: () => throw _tooSlow());
      latest = page.latestLedger;
      for (final event in page.events) {
        final hash = event.txHash;
        if (hash == null || known.contains(hash)) continue;
        if (!_matches(event, transfer)) continue;
        // Another call can pay the same amount to the same provider: only
        // the transaction that carries this signature is this payment.
        if (await _carries(
          hash,
          transfer,
        ).timeout(
          timeout - elapsed.elapsed,
          onTimeout: () => throw _tooSlow(),
        )) {
          return Settled(hash);
        }
      }
      // Events come in ledger order: none after this one can match.
      cursor =
          page.events.isEmpty ||
              page.events.last.ledger > transfer.expirationLedger
          ? null
          : page.cursor;
    } while (cursor != null);
    return latest > transfer.expirationLedger
        ? const Lapsed()
        : const SettlementPending();
  }

  /// Whether the transaction [hash] holds the authorization [transfer] was
  /// signed with: the payer's address followed by the entry's nonce, as the
  /// address credentials encode them.
  Future<bool> _carries(String hash, SignedTransfer transfer) async {
    final credentials =
        (X402XdrWriter()
              // ScAddress: account, ed25519 public key.
              ..uint32(0)
              ..uint32(0)
              ..fixed(rawKey(transfer.payer))
              ..fixed([
                for (var i = 0; i < transfer.authNonce.length; i += 2)
                  int.parse(transfer.authNonce.substring(i, i + 2), radix: 16),
              ]))
            .toBytes();
    final envelope = await _rpc.getTransactionEnvelope(hash);
    for (var i = 0; i + credentials.length <= envelope.length; i++) {
      var j = 0;
      while (j < credentials.length && envelope[i + j] == credentials[j]) {
        j++;
      }
      if (j == credentials.length) return true;
    }
    return false;
  }

  LedgerUnavailable _tooSlow() =>
      LedgerUnavailable('the settlement check took longer than $timeout');

  /// The `ScVal` topic of the symbol [value].
  static String _symbol(String value) => base64.encode(
    (X402XdrWriter()
          ..uint32(15)
          ..string(value))
        .toBytes(),
  );

  /// The `ScVal` topic of the account [address] (`G…`).
  static String _account(String address) => base64.encode(
    (X402XdrWriter()
          // ScVal address, account, ed25519 public key.
          ..uint32(18)
          ..uint32(0)
          ..uint32(0)
          ..fixed(rawKey(address)))
        .toBytes(),
  );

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
