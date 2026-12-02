import 'dart:convert';
import 'dart:typed_data';

import 'package:puls3_domain/puls3_domain.dart';
import 'package:stellar_dart/stellar_dart.dart' as stellar;

import '../payment/x402/payment_signer.dart';
import '../payment/x402/sac_transfer.dart' show rawKey;
import 'agent_wallet_custody.dart';
import 'agent_wallet_store.dart';
import 'secret_cipher.dart';

/// [PaymentSignerSource] over the encrypted agent wallets (ADR-0003
/// decision 4, ADR-0006 D5).
///
/// The seed is decrypted inside [PaymentSigner.sign] for one signature and
/// is never kept, returned or logged. Only the signature leaves.
final class CustodiedPaymentSigners implements PaymentSignerSource {
  CustodiedPaymentSigners({
    required AgentWalletStore wallets,
    required SecretCipher cipher,
  }) : _wallets = wallets,
       _cipher = cipher;

  final AgentWalletStore _wallets;
  final SecretCipher _cipher;

  @override
  Future<PaymentSigner> signerFor(String payer) async {
    final address = StellarAddress.parse(payer);
    final stored = await _wallets.findByAddress(address);
    if (stored == null) {
      throw const AgentWalletCustodyUnavailable(
        'No custodied key for this agent wallet',
      );
    }
    return _CustodiedPaymentSigner(
      address.value,
      rawKey(address.value),
      () => _cipher.decrypt(stored.secret, aad: utf8.encode(address.value)),
    );
  }
}

final class _CustodiedPaymentSigner implements PaymentSigner {
  _CustodiedPaymentSigner(this.address, this.publicKey, this._seed);

  @override
  final String address;

  @override
  final Uint8List publicKey;

  final Future<List<int>> Function() _seed;

  @override
  Future<Uint8List> sign(Uint8List payload) async {
    final key = stellar.StellarPrivateKey.fromBase32(
      utf8.decode(await _seed()),
    );
    if (key.toPublicKey().toAddress().baseAddress != address) {
      throw const AgentWalletCustodyUnavailable(
        'The custodied key does not match this agent wallet',
      );
    }
    return Uint8List.fromList(key.sign(payload).signature);
  }

  @override
  String toString() => 'CustodiedPaymentSigner($address)';
}
