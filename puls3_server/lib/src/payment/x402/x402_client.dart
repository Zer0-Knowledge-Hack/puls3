import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import 'payment_rpc.dart';
import 'payment_signer.dart';
import 'sac_transfer.dart';
import 'terms.dart';

const _networkPassphrases = {
  'stellar:testnet': 'Test SDF Network ; September 2015',
  'stellar:pubnet': 'Public Global Stellar Network ; September 2015',
};

/// The inclusion fee of the payload transaction. The facilitator rebuilds
/// the transaction and pays its own fee, so this only has to simulate.
const _baseFee = 100;

/// The largest provider response that is read into memory.
const maxResponseBytes = 1 << 20;

/// Sends [request] and reads at most [maxResponseBytes] of the answer. A
/// longer one is an [http.ClientException], like an answer that never
/// arrived.
Future<http.Response> sendBounded(
  http.Client client,
  http.BaseRequest request,
) async {
  final streamed = await client.send(request);
  final body = BytesBuilder(copy: false);
  await for (final chunk in streamed.stream) {
    if (body.length + chunk.length > maxResponseBytes) {
      throw http.ClientException('the response is too large', request.url);
    }
    body.add(chunk);
  }
  return http.Response.bytes(
    body.takeBytes(),
    streamed.statusCode,
    headers: streamed.headers,
    request: streamed.request,
  );
}

/// The decoded `PAYMENT-RESPONSE` header.
final class PaymentResponse {
  PaymentResponse(this.json);

  final Map<String, Object?> json;

  bool get success => json['success'] == true;

  /// The provider writes this JSON, so a field of another type is absent.
  String? _text(String field) {
    final value = json[field];
    return value is String ? value : null;
  }

  String? get transaction => _text('transaction');
  String? get network => _text('network');
  String? get payer => _text('payer');
}

/// A payment that was signed and sent with `PAYMENT-SIGNATURE`.
///
/// Once it exists the facilitator may settle it whatever the provider answers,
/// so it is kept even when the call fails (#275, reconciliation).
final class SignedPayment {
  SignedPayment({
    required this.terms,
    required this.expirationLedger,
    required this.ledgerAtSigning,
    required this.authNonce,
  });

  final PaymentRequirements terms;

  /// The last ledger the signature is valid in. After it closes, the payment
  /// can no longer settle.
  final int expirationLedger;
  final int ledgerAtSigning;

  /// The nonce of the signed authorization entry, as 16 hex digits.
  final String authNonce;
}

/// What one call returned.
final class PaidResult {
  PaidResult({required this.response, this.signed, this.payment});

  final http.Response response;

  /// The payment sent, or null when the server did not ask for one.
  final SignedPayment? signed;

  /// The provider's settlement receipt, when it sent one.
  final PaymentResponse? payment;
}

/// The payment was signed and sent, and no answer came back. Whether it
/// settled is unknown until the chain or the facilitator is asked.
final class PaymentOutcomeUnknown implements Exception {
  PaymentOutcomeUnknown(this.signed, this.cause);

  final SignedPayment signed;
  final Object cause;

  @override
  String toString() => 'PaymentOutcomeUnknown: ${cause.runtimeType}';
}

/// A Dart x402 v2 client for the Stellar `exact` scheme (from the #164 spike).
///
/// It reads the 402 terms, checks them against a [PaymentPolicy], simulates
/// the SAC `transfer`, signs the payer's authorization entry and retries with
/// `PAYMENT-SIGNATURE`. A facilitator on the provider's side settles.
final class X402Client {
  X402Client({
    required this.rpc,
    http.Client? httpClient,
    DateTime Function()? clock,
    this.requestTimeout = const Duration(seconds: 30),
    this.paidRequestTimeout = const Duration(seconds: 60),
  }) : _http = httpClient ?? http.Client(),
       _clock = clock ?? DateTime.now;

  final PaymentRpc rpc;

  /// How long the unpaid request may take before the provider counts as
  /// unreachable. Nothing is signed by then.
  final Duration requestTimeout;

  /// How long the paid request may take before its answer counts as lost.
  /// At least 30 s in production (ADR-0006 open decision 6): a paid call to
  /// TIA took 29–56 s in the #164 spike.
  final Duration paidRequestTimeout;
  final http.Client _http;
  final DateTime Function() _clock;

  /// GETs [url], paying with [signer] within [policy] when it answers 402.
  ///
  /// Throws [TermsRejected] or [UnexpectedAuthorization] before any
  /// signature, and [PaymentOutcomeUnknown] when the paid request got no
  /// answer.
  Future<PaidResult> get(
    Uri url, {
    required PaymentSigner signer,
    required PaymentPolicy policy,
  }) async {
    final first = await _send(url, const {}, requestTimeout);
    if (first.statusCode != 402) return PaidResult(response: first);

    final header = first.headers['payment-required'];
    if (header == null) {
      throw const FormatException('402 without a PAYMENT-REQUIRED header');
    }
    final required = PaymentRequired.decodeHeader(header);
    final terms = policy.choose(required);

    final built = await _buildPayment(terms, signer);
    final signed = SignedPayment(
      terms: terms,
      expirationLedger: built.expirationLedger,
      ledgerAtSigning: built.ledgerAtSigning,
      authNonce: built.authNonce,
    );
    final payload = {
      'x402Version': required.x402Version,
      'resource': ?required.resource,
      'accepted': terms.json,
      'payload': {'transaction': base64.encode(built.envelope)},
    };
    final http.Response paid;
    try {
      paid = await _send(url, {
        'PAYMENT-SIGNATURE': base64.encode(utf8.encode(jsonEncode(payload))),
      }, paidRequestTimeout);
    } on Object catch (e) {
      throw PaymentOutcomeUnknown(signed, e);
    }
    return PaidResult(
      response: paid,
      signed: signed,
      payment: _receipt(paid.headers['payment-response']),
    );
  }

  /// One GET that does not follow redirects, so a signed payment is only ever
  /// sent to [url].
  Future<http.Response> _send(
    Uri url,
    Map<String, String> headers,
    Duration timeout,
  ) async {
    final request = http.Request('GET', url)
      ..followRedirects = false
      ..headers.addAll(headers);
    return sendBounded(_http, request).timeout(timeout);
  }

  PaymentResponse? _receipt(String? header) {
    if (header == null) return null;
    try {
      final body = jsonDecode(utf8.decode(base64.decode(header.trim())));
      return body is Map<String, Object?> ? PaymentResponse(body) : null;
    } on FormatException {
      return null;
    }
  }

  Future<_BuiltPayment> _buildPayment(
    PaymentRequirements terms,
    PaymentSigner signer,
  ) async {
    final passphrase = _networkPassphrases[terms.network];
    if (passphrase == null) {
      throw TermsRejected(['unknown network ${terms.network}']);
    }
    final transfer = SacTransfer(
      asset: terms.asset,
      from: signer.address,
      to: terms.payTo,
      amount: terms.amount,
    );
    final maxTime =
        _clock().millisecondsSinceEpoch ~/ 1000 + terms.maxTimeoutSeconds;

    final recorded = await rpc.simulate(
      transfer.envelope(fee: _baseFee, maxTime: maxTime),
    );
    final entry = _onlyExpectedEntry(recorded.auth, transfer, signer);

    final ledger = await rpc.latestLedger();
    final closeSeconds = await rpc.ledgerCloseSeconds();
    // Rounded down, so the signature never outlives maxTimeoutSeconds.
    final expiration = ledger + terms.maxTimeoutSeconds ~/ closeSeconds;
    final signedEntry = await entry.sign(
      signer,
      networkId(passphrase),
      expiration,
    );

    // Re-simulate with the signature: verifying it costs resources the
    // recording run did not count.
    final enforced = await rpc.simulate(
      transfer.envelope(
        fee: _baseFee + recorded.minResourceFee,
        maxTime: maxTime,
        auth: [signedEntry],
        sorobanData: recorded.transactionData,
      ),
    );
    final envelope = transfer.envelope(
      fee: _baseFee + enforced.minResourceFee,
      maxTime: maxTime,
      auth: [signedEntry],
      sorobanData: enforced.transactionData,
    );
    final nonce = [
      for (final byte in entry.nonceXdr) byte.toRadixString(16).padLeft(2, '0'),
    ].join();
    return _BuiltPayment(envelope, expiration, ledger, nonce);
  }

  /// The one entry the payer must sign, checked before signing: it must be
  /// for the payer's account and authorize exactly [transfer].
  AuthEntry _onlyExpectedEntry(
    List<Uint8List> auth,
    SacTransfer transfer,
    PaymentSigner signer,
  ) {
    if (auth.length != 1) {
      throw UnexpectedAuthorization('${auth.length} auth entries, expected 1');
    }
    final entry = AuthEntry.parse(auth.single);
    if (!sameBytes(entry.address, signer.publicKey)) {
      throw UnexpectedAuthorization('the entry is not for the payer');
    }
    if (!sameBytes(entry.invocation, transfer.expectedInvocation())) {
      throw UnexpectedAuthorization(
        'the entry authorizes something other than the transfer',
      );
    }
    return entry;
  }
}

final class _BuiltPayment {
  _BuiltPayment(
    this.envelope,
    this.expirationLedger,
    this.ledgerAtSigning,
    this.authNonce,
  );

  final Uint8List envelope;
  final int expirationLedger;
  final int ledgerAtSigning;
  final String authNonce;
}
