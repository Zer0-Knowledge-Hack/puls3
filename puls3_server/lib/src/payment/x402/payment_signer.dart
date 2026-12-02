import 'dart:typed_data';

/// Signs Soroban authorization payloads for one Stellar account, the payer of
/// a provider call (ADR-0006 D5, #275).
///
/// The key stays behind this interface: the x402 client hands it a 32-byte
/// payload and gets a signature back. The server's implementation is
/// `CustodiedPaymentSigners`, which decrypts the agent's seed for one
/// signature and drops it.
abstract interface class PaymentSigner {
  /// The account address (`G…`).
  String get address;

  /// The 32-byte ed25519 public key.
  Uint8List get publicKey;

  /// The 64-byte ed25519 signature of [payload].
  Future<Uint8List> sign(Uint8List payload);
}

/// Finds the [PaymentSigner] of a payer wallet.
abstract interface class PaymentSignerSource {
  /// The signer of [payer]. Throws when the server holds no key for it.
  Future<PaymentSigner> signerFor(String payer);
}
