import 'dart:async';

import 'package:http/http.dart' as http;

import 'provider_payment_port.dart';
import 'x402/payment_rpc.dart';
import 'x402/payment_signer.dart';
import 'x402/sac_transfer.dart' show UnexpectedAuthorization;
import 'x402/terms.dart';
import 'x402/x402_client.dart';

/// The only network paid on: Phase 1 is testnet only (#542).
const _paidNetwork = 'stellar:testnet';

/// The token contract errors a `transfer` simulation gives when the payer
/// cannot pay: not enough balance (#10) or no trustline (#13).
final _payerCannotPay = RegExp(r'Error\(Contract, #(10|13)\)');

/// [ProviderPaymentPort] over the Dart x402 client of the #164 spike.
final class X402ProviderPayment implements ProviderPaymentPort {
  X402ProviderPayment({
    required X402Client client,
    required PaymentSignerSource signers,
  }) : _client = client,
       _signers = signers;

  final X402Client _client;
  final PaymentSignerSource _signers;

  @override
  Future<ProviderCallOutcome> call(ProviderCall call) async {
    if (call.url.scheme != 'https') {
      throw ProviderPaymentRefused(['the provider URL is not https']);
    }
    final limits = call.limits;
    if (limits.network != _paidNetwork) {
      throw ProviderPaymentRefused(['only $_paidNetwork can be paid on']);
    }
    final signer = await _signers.signerFor(call.payer.value);
    final policy = PaymentPolicy(
      network: limits.network,
      assets: limits.assets,
      payTo: limits.payTo,
      maxAmount: BigInt.from(limits.maxAmount),
      maxTimeoutSeconds: limits.maxTimeoutSeconds,
    );

    final PaidResult result;
    try {
      result = await _client.get(call.url, signer: signer, policy: policy);
    } on TermsRejected catch (e) {
      throw ProviderPaymentRefused(e.reasons);
    } on UnexpectedAuthorization catch (e) {
      throw ProviderPaymentRefused([e.message]);
    } on FormatException catch (e) {
      throw ProviderPaymentRefused(['malformed 402: ${e.message}']);
    } on PaymentOutcomeUnknown catch (e) {
      return ProviderUnanswered(
        payment: _payment(e.signed, null),
        reason: '${e.cause.runtimeType}',
      );
    } on SimulationFailed catch (e) {
      // The only contract simulated is the asset's transfer from the payer.
      if (_payerCannotPay.hasMatch(e.message)) throw ProviderFundsShort();
      throw ProviderUnreachable(e.message);
    } on http.ClientException catch (e) {
      throw ProviderUnreachable(e.message);
    } on TimeoutException {
      throw ProviderUnreachable('the provider did not answer in time');
    }

    final signed = result.signed;
    final response = result.response;
    final payment = signed == null ? null : _payment(signed, result.payment);
    // Decoding throws on a bad charset or content type. After a signature
    // that must not look like a call where nothing was signed.
    final String body;
    try {
      body = response.body;
    } on FormatException catch (e) {
      if (payment == null) {
        throw ProviderUnreachable('the provider answer cannot be read');
      }
      return ProviderUnanswered(payment: payment, reason: '${e.runtimeType}');
    }
    return ProviderAnswered(
      statusCode: response.statusCode,
      body: body,
      contentType: response.headers['content-type'],
      payment: payment,
    );
  }

  ProviderPayment _payment(SignedPayment signed, PaymentResponse? receipt) {
    final terms = signed.terms;
    final settled = receipt != null && receipt.success;
    return ProviderPayment(
      amount: terms.amount.toInt(),
      asset: terms.asset,
      payTo: terms.payTo,
      network: terms.network,
      expirationLedger: signed.expirationLedger,
      ledgerAtSigning: signed.ledgerAtSigning,
      authNonce: signed.authNonce,
      transaction: settled ? receipt.transaction : null,
      settled: settled,
    );
  }
}
