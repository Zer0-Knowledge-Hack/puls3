import 'dart:async';
import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:http/http.dart' as http;
import 'package:puls3_domain/puls3_domain.dart';

import '../ledger/ledger_errors.dart';
import 'provider_payment_port.dart';
import 'settlement_lookup.dart';
import 'tool_budget.dart';
import 'tool_spend_store.dart';
import 'x402/x402_client.dart' show sendBounded;

/// The JSON type of an [OperationParameter], as the model sends it.
enum OperationParameterType { string, integer, number, boolean }

/// One query parameter the model may set on an [IntegrationOperation]. The
/// model supplies only these: never the endpoint, the recipient, the asset
/// or the amount (ADR-0006 D3).
final class OperationParameter {
  OperationParameter({
    required this.name,
    required this.description,
    this.type = OperationParameterType.string,
    this.required = false,
    this.maxLength = 200,
    this.minimum,
    this.maximum,
    List<String>? allowed,
  }) : allowed = allowed == null ? null : List.unmodifiable(allowed) {
    if (!_parameterName.hasMatch(name)) {
      throw ArgumentError.value(name, 'name', 'not a plain parameter name');
    }
    if (maxLength < 1) {
      throw ArgumentError.value(maxLength, 'maxLength', 'below 1');
    }
  }

  final String name;
  final String description;
  final OperationParameterType type;
  final bool required;

  /// The longest value, in runes, once written as text.
  final int maxLength;

  /// The only values accepted, when the provider takes a closed set.
  final List<String>? allowed;

  /// The lowest and highest number accepted, for a numeric parameter.
  final num? minimum;
  final num? maximum;

  static final _parameterName = RegExp(r'^[A-Za-z][A-Za-z0-9_]{0,63}$');
}

/// One paid operation of an integration, as its pinned manifest version
/// declares it.
final class IntegrationOperation {
  IntegrationOperation({
    required this.id,
    required this.url,
    required this.maxPrice,
    this.description = '',
    List<OperationParameter> parameters = const [],
  }) : parameters = List.unmodifiable(parameters) {
    if (url.scheme != 'https') {
      throw ArgumentError.value(url, 'url', 'must be https');
    }
    if (maxPrice <= 0) {
      throw ArgumentError.value(maxPrice, 'maxPrice', 'must be positive');
    }
    final names = <String>{};
    for (final parameter in this.parameters) {
      if (!names.add(parameter.name)) {
        throw ArgumentError.value(parameter.name, 'parameters', 'duplicate');
      }
      if (url.queryParameters.containsKey(parameter.name)) {
        throw ArgumentError.value(
          parameter.name,
          'parameters',
          'fixed by the url',
        );
      }
    }
  }

  final String id;

  /// The endpoint, with any fixed query parameters.
  final Uri url;

  /// The most one call may pay, in stroops.
  final int maxPrice;

  /// What the operation answers, shown to the model.
  final String description;

  /// The query parameters the model may set, in the order shown to it.
  final List<OperationParameter> parameters;
}

/// The integration manifest version an agent version pins (ADR-0006 D2).
final class PinnedIntegration {
  PinnedIntegration({
    required this.id,
    required this.version,
    required this.network,
    required this.allowedPayTo,
    required List<IntegrationOperation> operations,
    this.receiptUrl,
  }) : operations = {for (final op in operations) op.id: op} {
    final receipt = receiptUrl;
    if (receipt != null &&
        (!receipt.startsWith('https://') || !receipt.contains('{txHash}'))) {
      throw ArgumentError.value(
        receipt,
        'receiptUrl',
        'must be https and contain {txHash}',
      );
    }
  }

  final String id;
  final String version;

  /// The CAIP-2 network it is listed for, for example `stellar:testnet`.
  final String network;

  /// The recipients (`G…`) its payments may go to.
  final Set<String> allowedPayTo;
  final Map<String, IntegrationOperation> operations;

  /// The provider's free receipt endpoint, with `{txHash}` where the
  /// settlement transaction goes, for example TIA's
  /// `https://…/v1/receipt/tx/{txHash}`. It recovers the answer of a call
  /// that was paid and lost. Null when the provider has none.
  final String? receiptUrl;

  Uri? receiptFor(String transaction) => receiptUrl == null
      ? null
      : Uri.parse(
          receiptUrl!.replaceAll('{txHash}', Uri.encodeComponent(transaction)),
        );
}

/// The server's payment settings for provider calls.
final class ToolPaymentConfig {
  const ToolPaymentConfig({required this.network, required this.usdcSac});

  /// The server's CAIP-2 network.
  final String network;

  /// The configured USDC SAC (`C…`).
  final String usdcSac;
}

/// Why a tool call was refused.
enum ToolRefusal {
  /// The call, or the provider's terms, are outside what may be paid.
  refused,

  /// A tool budget cap is spent.
  budgetSpent,

  /// The agent wallet does not hold enough to pay.
  fundsShort,

  /// An earlier call to the operation may have paid and gave no answer.
  outcomeUnknown,
}

/// A tool call refused before any signature. The runtime returns it to the
/// model as a tool error (ADR-0006 D7).
final class ToolCallRefused implements Exception {
  const ToolCallRefused(this.reason, {this.kind = ToolRefusal.refused});

  final String reason;
  final ToolRefusal kind;

  @override
  String toString() => 'ToolCallRefused: $reason';
}

/// What a tool call gives the runtime.
sealed class ToolCallResult {
  const ToolCallResult();
}

/// The provider's answer.
final class ToolAnswer extends ToolCallResult {
  const ToolAnswer({
    required this.body,
    this.contentType,
    this.payment,
    this.recovered = false,
  });

  final String body;
  final String? contentType;
  final ProviderPayment? payment;

  /// True when the paid answer was lost and this one came from the
  /// provider's receipt endpoint.
  final bool recovered;
}

/// The call gave no answer. The runtime returns it to the model as a tool
/// error.
final class ToolFailure extends ToolCallResult {
  const ToolFailure(this.reason, {required this.retryable, this.payment});

  final String reason;

  /// True when calling again cannot pay twice: nothing was signed, or the
  /// signature expired without settling.
  final bool retryable;

  /// The payment the failed call signed, if any. It counts toward the caps.
  final ProviderPayment? payment;
}

/// The tool executor's `ProviderPaymentPolicy` (ADR-0006 D7, #275
/// deliverable 2): every check before a provider payment is signed, and the
/// per-hire and per-day counters.
final class PaidToolCalls {
  PaidToolCalls({
    required ProviderPaymentPort payments,
    required ToolSpendStore spend,
    required ToolPaymentConfig config,
    required PaymentSettlementLookup settlements,
    required http.Client receipts,
    DateTime Function()? clock,
    this.receiptTimeout = const Duration(seconds: 30),
  }) : _payments = payments,
       _spend = spend,
       _config = config,
       _settlements = settlements,
       _receipts = receipts,
       _clock = clock ?? DateTime.now;

  final ProviderPaymentPort _payments;
  final ToolSpendStore _spend;
  final ToolPaymentConfig _config;
  final PaymentSettlementLookup _settlements;
  final http.Client _receipts;
  final DateTime Function() _clock;
  final Duration receiptTimeout;

  /// Calls [operationId] of [integration] for [hireId], paying from
  /// [agentWallet] within [budget].
  ///
  /// [query] holds the model's arguments; it cannot change the endpoint or
  /// its fixed parameters. Throws [ToolCallRefused] when nothing was signed.
  /// A signed payment always counts toward the caps. A paid call that lost
  /// its answer is reconciled on chain before this returns (#275
  /// deliverable 3). While a call of [hireId] to the operation may still
  /// settle, no new one is made; once it settled, the same call is answered
  /// from the receipt instead of being paid again (#542, A5). Once a payment
  /// is signed this returns a result carrying it, whatever fails afterwards.
  Future<ToolCallResult> call({
    required StellarAddress agentWallet,
    required int hireId,
    required PinnedIntegration integration,
    required String operationId,
    required ToolBudget budget,
    Map<String, String> query = const {},
  }) async {
    final operation = integration.operations[operationId];
    if (operation == null) {
      throw ToolCallRefused(
        'operation $operationId is not in ${integration.id} '
        '${integration.version}',
      );
    }
    if (integration.network != _config.network) {
      throw ToolCallRefused(
        '${integration.id} is listed for ${integration.network}, '
        'not ${_config.network}',
      );
    }
    final fixed = operation.url.queryParameters;
    final clash = query.keys.where(fixed.containsKey).toList();
    if (clash.isNotEmpty) {
      throw ToolCallRefused('arguments may not set ${clash.join(', ')}');
    }
    final url = operation.url.replace(
      queryParameters: {...fixed, ...query},
    );

    final requestHash = _requestHash(url);
    final recovered = await _earlier(
      hireId: hireId,
      integration: integration,
      operationId: operation.id,
      requestHash: requestHash,
    );
    if (recovered != null) return recovered;

    final ToolSpend reservation;
    try {
      reservation = await _spend.reserve(
        agentWallet: agentWallet.value,
        hireId: hireId,
        integrationId: integration.id,
        operationId: operation.id,
        amount: operation.maxPrice,
        perHireCap: budget.perHire,
        perDayCap: budget.perDay,
        now: _clock().toUtc(),
        requestHash: requestHash,
      );
    } on ToolSpendCapReached catch (e) {
      throw ToolCallRefused(
        'the ${e.which == ToolSpendCap.perHire ? 'per-hire' : 'per-day'} '
        'tool budget is spent (${e.spent} of ${e.limit} stroops)',
        kind: ToolRefusal.budgetSpent,
      );
    }

    final ProviderCallOutcome outcome;
    try {
      outcome = await _payments.call(
        ProviderCall(
          payer: agentWallet,
          url: url,
          limits: ProviderPaymentLimits(
            network: _config.network,
            assets: {_config.usdcSac},
            payTo: integration.allowedPayTo,
            maxAmount: operation.maxPrice,
          ),
        ),
      );
    } on ProviderPaymentRefused catch (e) {
      await _spend.release(reservation.id);
      throw ToolCallRefused(e.reasons.join('; '));
    } on ProviderFundsShort {
      await _spend.release(reservation.id);
      throw const ToolCallRefused(
        'the agent wallet does not hold enough USDC',
        kind: ToolRefusal.fundsShort,
      );
    } on Object {
      // The port signs nothing before it throws.
      await _spend.release(reservation.id);
      rethrow;
    }

    final payment = outcome.payment;
    if (payment == null) {
      await _spend.release(reservation.id);
      return _unpaid(outcome);
    }
    final answer = outcome is ProviderAnswered && outcome.ok
        ? ToolAnswer(
            body: outcome.body,
            contentType: outcome.contentType,
            payment: payment,
          )
        : null;
    // Signed: nothing from here on may read as "nothing was paid".
    try {
      // The provider's receipt is a claim: only a transaction found on
      // chain is recorded.
      await _spend.settle(
        reservation.id,
        amount: payment.amount,
        status: ToolSpendStatus.unconfirmed,
        payTo: payment.payTo,
        ledgerAtSigning: payment.ledgerAtSigning,
        expirationLedger: payment.expirationLedger,
        authNonce: payment.authNonce,
        answered: answer != null,
      );
      if (answer == null) {
        return await _lost(reservation.id, agentWallet, integration, payment);
      }
      if (payment.transaction != null) {
        await _confirm(reservation.id, agentWallet, payment);
      }
      return answer;
    } on Object {
      // The row stays as it is, so the call is not made again.
      return answer ??
          ToolFailure(
            'the payment was sent and its outcome could not be recorded',
            retryable: false,
            payment: payment,
          );
    }
  }

  /// Looks at the calls of this hire to the operation that may have paid and
  /// gave no answer, before another is made. Returns the recovered answer of
  /// the same request, null when a new call may be made, and throws
  /// [ToolCallRefused] otherwise.
  Future<ToolAnswer?> _earlier({
    required int hireId,
    required PinnedIntegration integration,
    required String operationId,
    required String requestHash,
  }) async {
    const unknown = ToolCallRefused(
      'an earlier call to this operation may have been paid and gave no '
      'answer',
      kind: ToolRefusal.outcomeUnknown,
    );
    final rows = await _spend.unanswered(
      hireId: hireId,
      integrationId: integration.id,
      operationId: operationId,
    );
    for (final row in rows) {
      var transaction = row.transaction;
      switch (row.status) {
        case ToolSpendStatus.reserved:
          throw unknown;
        case ToolSpendStatus.unconfirmed:
          switch (await _reconcile(row)) {
            case Lapsed():
              continue;
            case Settled(transaction: final hash):
              transaction = hash;
            case SettlementPending() || null:
              throw unknown;
          }
        case ToolSpendStatus.settled || ToolSpendStatus.lapsed:
      }
      if (row.requestHash != requestHash) continue;
      final receipt = transaction == null
          ? null
          : await _receipt(integration, transaction);
      if (receipt == null) throw unknown;
      await _spend.markAnswered(row.id);
      return ToolAnswer(
        body: receipt.body,
        contentType: receipt.headers['content-type'],
        recovered: true,
      );
    }
    return null;
  }

  static String _requestHash(Uri url) {
    final query = url.queryParameters;
    final sorted = {for (final k in query.keys.toList()..sort()) k: query[k]};
    return sha256.convert(utf8.encode(jsonEncode(sorted))).toString();
  }

  /// Records what the chain shows for [payment]. When it cannot be read, or
  /// shows nothing yet, the row stays unconfirmed for [reconcileUnconfirmed].
  Future<void> _confirm(
    int spendId,
    StellarAddress agentWallet,
    ProviderPayment payment,
  ) async {
    try {
      final check = await _settlements.check(
        _transfer(agentWallet.value, payment.payTo, payment),
        known: await _spend.transactionsOf(agentWallet.value),
      );
      if (check case Settled(:final transaction)) {
        await _spend.resolve(
          spendId,
          status: ToolSpendStatus.settled,
          transaction: transaction,
        );
      }
    } on Exception {
      // The answer is paid for: never lose it over its bookkeeping.
      return;
    }
  }

  /// The provider answered without asking for payment.
  ToolCallResult _unpaid(ProviderCallOutcome outcome) {
    if (outcome is ProviderAnswered && outcome.ok) {
      return ToolAnswer(body: outcome.body, contentType: outcome.contentType);
    }
    final status = outcome is ProviderAnswered ? outcome.statusCode : 0;
    return ToolFailure(
      'the provider answered $status',
      retryable: status == 429 || status >= 500,
    );
  }

  /// A signed payment whose answer was lost: find whether it settled, and
  /// recover the answer from the receipt endpoint when it did (ADR-0006 open
  /// decision 6). Nothing here signs or pays again.
  Future<ToolCallResult> _lost(
    int spendId,
    StellarAddress agentWallet,
    PinnedIntegration integration,
    ProviderPayment payment,
  ) async {
    final String transaction;
    final SettlementCheck check;
    try {
      check = await _settlements.check(
        _transfer(agentWallet.value, payment.payTo, payment),
        known: await _spend.transactionsOf(agentWallet.value),
      );
    } on LedgerException {
      return ToolFailure(
        'the payment was sent and the chain cannot be read to check it',
        retryable: false,
        payment: payment,
      );
    }
    switch (check) {
      case Settled(transaction: final hash)
          when await _spend.resolve(
            spendId,
            status: ToolSpendStatus.settled,
            transaction: hash,
          ):
        transaction = hash;
      // A transaction another call already has is not this one's.
      case Settled() || SettlementPending():
        return ToolFailure(
          'the payment was sent and has not settled yet',
          retryable: false,
          payment: payment,
        );
      case Lapsed():
        await _spend.resolve(spendId, status: ToolSpendStatus.lapsed);
        return ToolFailure(
          'the provider did not answer and the payment did not settle',
          retryable: true,
          payment: payment,
        );
    }
    final recovered = await _receipt(integration, transaction);
    if (recovered != null) {
      await _spend.markAnswered(spendId);
      return ToolAnswer(
        body: recovered.body,
        contentType: recovered.headers['content-type'],
        payment: payment,
        recovered: true,
      );
    }
    return ToolFailure(
      'the payment settled and the provider gave no answer',
      retryable: false,
      payment: payment,
    );
  }

  /// The provider's receipt for [transaction], fetched without paying.
  Future<http.Response?> _receipt(
    PinnedIntegration integration,
    String transaction,
  ) async {
    final url = integration.receiptFor(transaction);
    if (url == null) return null;
    try {
      final request = http.Request('GET', url)..followRedirects = false;
      final response = await sendBounded(
        _receipts,
        request,
      ).timeout(receiptTimeout);
      if (response.statusCode != 200) return null;
      response.body; // A bad charset or content type throws here.
      return response;
    } on http.ClientException {
      return null;
    } on TimeoutException {
      return null;
    } on FormatException {
      return null;
    }
  }

  SignedTransfer _transfer(
    String payer,
    String payTo,
    ProviderPayment payment,
  ) => SignedTransfer(
    asset: payment.asset,
    payer: payer,
    payTo: payTo,
    amount: payment.amount,
    ledgerAtSigning: payment.ledgerAtSigning,
    expirationLedger: payment.expirationLedger,
    authNonce: payment.authNonce,
  );

  /// Reconciles payments left unconfirmed, for example when the chain could
  /// not be read during the call or the payment had not settled yet. Returns
  /// how many it resolved. The runtime runs it periodically.
  Future<int> reconcileUnconfirmed({int limit = 50}) async {
    var resolved = 0;
    for (final row in await _spend.unconfirmed(limit: limit)) {
      final check = await _reconcile(row);
      if (check is Settled || check is Lapsed) resolved++;
    }
    return resolved;
  }

  /// Records what the chain shows for the unconfirmed [row], and returns it.
  /// Null when the chain cannot be read, or the row cannot be checked.
  Future<SettlementCheck?> _reconcile(ToolSpend row) async {
    final payTo = row.payTo;
    final from = row.ledgerAtSigning;
    final until = row.expirationLedger;
    final nonce = row.authNonce;
    // Whatever comes of it, the next sweep looks at the others first.
    await _spend.markChecked(row.id, _clock().toUtc());
    if (payTo == null || from == null || until == null || nonce == null) {
      return null;
    }
    final SettlementCheck check;
    try {
      check = await _settlements.check(
        SignedTransfer(
          asset: _config.usdcSac,
          payer: row.agentWallet,
          payTo: payTo,
          amount: row.amount,
          ledgerAtSigning: from,
          expirationLedger: until,
          authNonce: nonce,
        ),
        known: await _spend.transactionsOf(row.agentWallet),
      );
    } on LedgerException {
      return null;
    }
    switch (check) {
      case Settled(:final transaction):
        final recorded = await _spend.resolve(
          row.id,
          status: ToolSpendStatus.settled,
          transaction: transaction,
        );
        return recorded ? check : null;
      case Lapsed():
        await _spend.resolve(row.id, status: ToolSpendStatus.lapsed);
      case SettlementPending():
    }
    return check;
  }
}
