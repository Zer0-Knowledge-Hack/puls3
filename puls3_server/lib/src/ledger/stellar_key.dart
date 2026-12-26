import 'dart:typed_data';

import 'package:puls3_domain/puls3_domain.dart';
import 'package:stellar_dart/stellar_dart.dart' as stellar;

import 'envelope_codec.dart';
import 'stellar_envelope_codec.dart';

/// The ed25519 key of a Stellar account the server signs with.
///
/// The rest of the server uses this type instead of `stellar_dart`, which only
/// the ledger adapter may import (ADR-0001 section 4, #533). [toString] never
/// includes the secret.
final class StellarSigningKey {
  StellarSigningKey._(this._key);

  /// The key of a 32-byte ed25519 [seed].
  factory StellarSigningKey.fromSeed(List<int> seed) =>
      StellarSigningKey._(stellar.StellarPrivateKey.fromBytes(seed));

  /// The key of an `S…` [secret]. Throws when it is not a Stellar secret; a
  /// caller must not log that error, which may describe the input.
  factory StellarSigningKey.fromSecret(String secret) =>
      StellarSigningKey._(stellar.StellarPrivateKey.fromBase32(secret));

  final stellar.StellarPrivateKey _key;

  /// The public `G…` account of this key.
  StellarAddress get address =>
      StellarAddress.parse(_key.toPublicKey().toAddress().baseAddress);

  /// Stellar secret seed (`S…`). Never log this.
  String get secret => _key.toBase32();

  /// The 64-byte ed25519 signature of [payload].
  Uint8List sign(Uint8List payload) =>
      Uint8List.fromList(_key.sign(payload).signature);

  /// Signs [prepared] and returns the signed envelope as base64 XDR.
  String signEnvelope(StellarEnvelopeCodec codec, PreparedEnvelope prepared) =>
      codec.sign(prepared, _key);

  @override
  String toString() => 'StellarSigningKey(${address.value})';
}

/// The `G…` account of the 32 raw ed25519 public key bytes [publicKey]: the
/// inverse of `rawKey` for an account.
StellarAddress accountOfPublicKey(Uint8List publicKey) => StellarAddress.parse(
  stellar.StellarPublicKey.fromPublicBytes(publicKey).toAddress().baseAddress,
);
