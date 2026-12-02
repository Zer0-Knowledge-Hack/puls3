import 'package:puls3_domain/puls3_domain.dart';

import 'provider_payment_port.dart';
import 'tool_budget.dart';
import 'tool_spend_store.dart';

/// One paid operation of an integration, as its pinned manifest version
/// declares it.
final class IntegrationOperation {
  IntegrationOperation({
    required this.id,
    required this.url,
    required this.maxPrice,
  }) {
    if (url.scheme != 'https') {
      throw ArgumentError.value(url, 'url', 'must be https');
    }
    if (maxPrice <= 0) {
      throw ArgumentError.value(maxPrice, 'maxPrice', 'must be positive');
    }
  }

  final String id;

  /// The endpoint, with any fixed query parameters.
  final Uri url;

  /// The most one call may pay, in stroops.
  final int maxPrice;
}

/// The integration manifest version an agent version pins (ADR-0006 D2).
final class PinnedIntegration {
  PinnedIntegration({
    required this.id,
    required this.version,
    required this.network,
    required this.allowedPayTo,
    required List<IntegrationOperation> operations,
  }) : operations = {for (final op in operations) op.id: op};

  final String id;
  final String version;

  /// The CAIP-2 network it is listed for, for example `stellar:testnet`.
  final String network;

  /// The recipients (`G…`) its payments may go to.
  final Set<String> allowedPayTo;
  final Map<String, IntegrationOperation> operations;
}

/// The server's payment settings for provider calls.
final class ToolPaymentConfig {
  const ToolPaymentConfig({required this.network, required this.usdcSac});

  /// The server's CAIP-2 network.
  final String network;

  /// The configured USDC SAC (`C…`).
  final String usdcSac;
}

/// A tool call refused before any signature. The runtime returns it to the
/// model as a tool error (ADR-0006 D7).
final class ToolCallRefused implements Exception {
  const ToolCallRefused(this.reason);

  final String reason;

  @override
  String toString() => 'ToolCallRefused: $reason';
}

/// The tool executor's `ProviderPaymentPolicy` (ADR-0006 D7, #275
/// deliverable 2): every check before a provider payment is signed, and the
/// per-hire and per-day counters.
final class PaidToolCalls {
  PaidToolCalls({
    required ProviderPaymentPort payments,
    required ToolSpendStore spend,
    required ToolPaymentConfig config,
    DateTime Function()? clock,
  }) : _payments = payments,
       _spend = spend,
       _config = config,
       _clock = clock ?? DateTime.now;

  final ProviderPaymentPort _payments;
  final ToolSpendStore _spend;
  final ToolPaymentConfig _config;
  final DateTime Function() _clock;

  /// Calls [operationId] of [integration] for [hireId], paying from
  /// [agentWallet] within [budget].
  ///
  /// [query] holds the model's arguments; it cannot change the endpoint or
  /// its fixed parameters. Throws [ToolCallRefused] when nothing was signed.
  /// A signed payment always counts toward the caps.
  Future<ProviderCallOutcome> call({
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
      );
    } on ToolSpendCapReached catch (e) {
      throw ToolCallRefused(
        'the ${e.which == ToolSpendCap.perHire ? 'per-hire' : 'per-day'} '
        'tool budget is spent (${e.spent} of ${e.limit} stroops)',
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
    } on Object {
      // The port signs nothing before it throws.
      await _spend.release(reservation.id);
      rethrow;
    }

    final payment = outcome.payment;
    if (payment == null) {
      await _spend.release(reservation.id);
    } else {
      await _spend.settle(
        reservation.id,
        amount: payment.amount,
        status: payment.settled
            ? ToolSpendStatus.settled
            : ToolSpendStatus.unconfirmed,
        payTo: payment.payTo,
        transaction: payment.transaction,
        expirationLedger: payment.expirationLedger,
      );
    }
    return outcome;
  }
}
