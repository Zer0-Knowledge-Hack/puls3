import 'package:puls3_domain/puls3_domain.dart';

/// What one provider call may pay, checked before any signature (ADR-0006 D7).
///
/// The caller builds it from the integration's pinned manifest and the
/// agent's caps. Nothing here comes from the model.
final class ProviderPaymentLimits {
  ProviderPaymentLimits({
    required this.network,
    required this.assets,
    required this.payTo,
    required this.maxAmount,
    this.maxTimeoutSeconds = 600,
  }) {
    if (maxAmount <= 0) {
      throw ArgumentError.value(maxAmount, 'maxAmount', 'must be positive');
    }
    if (payTo.isEmpty || assets.isEmpty) {
      throw ArgumentError('payTo and assets must not be empty');
    }
  }

  /// The CAIP-2 network, for example `stellar:testnet`.
  final String network;

  /// The asset contracts (`C…`) the payment may use: the configured USDC SAC.
  final Set<String> assets;

  /// The integration's allow-listed recipients (`G…`).
  final Set<String> payTo;

  /// The most one call may pay, in stroops: the smaller of the operation's
  /// price and what is left under the caps.
  final int maxAmount;

  /// The longest signature lifetime accepted, in seconds.
  final int maxTimeoutSeconds;
}

/// One paid GET to a provider, from [payer]'s custodied wallet.
final class ProviderCall {
  ProviderCall({required this.payer, required this.url, required this.limits});

  final StellarAddress payer;
  final Uri url;
  final ProviderPaymentLimits limits;
}

/// A payment that was signed and sent to the provider.
///
/// The provider's facilitator may settle it whatever the call returns, so a
/// signed payment counts toward the caps even without a receipt, and is
/// reconciled before any retry (#275, deliverable 3).
final class ProviderPayment {
  ProviderPayment({
    required this.amount,
    required this.asset,
    required this.payTo,
    required this.network,
    required this.expirationLedger,
    required this.ledgerAtSigning,
    required this.authNonce,
    this.transaction,
    this.settled = false,
  });

  /// Stroops.
  final int amount;
  final String asset;
  final String payTo;
  final String network;

  /// After this ledger closes the payment can no longer settle.
  final int expirationLedger;
  final int ledgerAtSigning;

  /// The nonce of the signed authorization entry, as 16 hex digits. It tells
  /// this signature's transfer apart from any other of the same amount.
  final String authNonce;

  /// The settlement transaction hash from the provider's receipt.
  final String? transaction;

  /// True when the provider's receipt says the payment settled. False means
  /// unknown, not unpaid.
  final bool settled;
}

/// What a provider call returned.
sealed class ProviderCallOutcome {
  const ProviderCallOutcome();

  /// The payment sent, or null when the provider asked for none.
  ProviderPayment? get payment;
}

/// The provider answered, with or without a payment.
final class ProviderAnswered extends ProviderCallOutcome {
  const ProviderAnswered({
    required this.statusCode,
    required this.body,
    this.contentType,
    this.payment,
  });

  final int statusCode;
  final String body;
  final String? contentType;

  @override
  final ProviderPayment? payment;

  bool get ok => statusCode >= 200 && statusCode < 300;
}

/// The payment was signed and sent, and no answer came back.
final class ProviderUnanswered extends ProviderCallOutcome {
  const ProviderUnanswered({required this.payment, required this.reason});

  @override
  final ProviderPayment payment;
  final String reason;
}

/// The provider's terms, or the authorization it asked for, are outside the
/// call's limits. Nothing was signed.
final class ProviderPaymentRefused implements Exception {
  ProviderPaymentRefused(this.reasons);

  final List<String> reasons;

  @override
  String toString() => 'ProviderPaymentRefused: ${reasons.join('; ')}';
}

/// The provider or the Soroban RPC could not be reached before any
/// signature. Nothing was paid.
final class ProviderUnreachable implements Exception {
  ProviderUnreachable(this.message);

  final String message;

  @override
  String toString() => 'ProviderUnreachable: $message';
}

/// The payer does not hold enough of the asset, or cannot hold it, so the
/// transfer would fail. Nothing was signed.
final class ProviderFundsShort implements Exception {
  ProviderFundsShort();

  @override
  String toString() => 'ProviderFundsShort';
}

/// Pays third-party APIs per call with x402 from an agent's custodied wallet
/// (ADR-0006 D4, D5). The key never leaves custody: the adapter signs through
/// a signer the custody adapter implements.
abstract interface class ProviderPaymentPort {
  /// GETs [call]'s URL, paying within its limits when the provider asks.
  ///
  /// Throws [ProviderPaymentRefused], [ProviderFundsShort] or
  /// [ProviderUnreachable] when nothing was signed. Once a payment is signed it always returns, with the
  /// payment on the outcome.
  Future<ProviderCallOutcome> call(ProviderCall call);
}
