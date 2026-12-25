import 'package:puls3_domain/puls3_domain.dart' show ToolPolicy;

import '../ledger/stellar_config.dart';
import '../studio/studio_tool_policy.dart';
import 'paid_tool_calls.dart';
import 'tool_budget.dart';

/// Turns the paid tools of ADR-0006 on: `on`, and only on testnet. Off by
/// default, so no server pays a provider until it is set.
const paidToolsVariable = 'PULS3_PAID_TOOLS';

/// The CAIP-2 network of [passphrase], or `null` for a network puls3 does
/// not list integrations on.
String? caipNetwork(String passphrase) => switch (passphrase) {
  'Test SDF Network ; September 2015' => 'stellar:testnet',
  'Public Global Stellar Network ; September 2015' => 'stellar:pubnet',
  _ => null,
};

/// The amounts TIA is asked about, in US dollars.
const _minUsd = 0.01;
const _maxUsd = 1000000;

/// TIA's testnet x402 API (remesa-tia-testnet.vercel.app), the first listed
/// integration (#275 deliverable 7). Prices, `payTo` and network are the
/// ones its 402 answered on 2026-12-09; `checkListing` re-checks them.
final tiaTestnet = ListedIntegration(
  pinned: PinnedIntegration(
    id: 'tia',
    version: '1',
    network: 'stellar:testnet',
    allowedPayTo: {'GB6GCGWLKAMGQI2D7VIO2VLZFREBJBGCAP7E7ZGXHWWNZIXWLPX5YO7Q'},
    operations: [
      IntegrationOperation(
        id: 'getQuote',
        url: Uri.parse('https://remesa-tia-testnet.vercel.app/v1/quote'),
        maxPrice: 1000000,
        description:
            'Live USD/MXN exchange quote from TIA: rate, bid, ask, spread and '
            '24-hour figures. Costs 0.10 USDC.',
        parameters: [
          OperationParameter(
            name: 'amount',
            description: 'The amount to send, in US dollars.',
            type: OperationParameterType.number,
            maxLength: 12,
            minimum: _minUsd,
            maximum: _maxUsd,
          ),
        ],
      ),
      IntegrationOperation(
        id: 'getRoute',
        url: Uri.parse('https://remesa-tia-testnet.vercel.app/v1/route'),
        maxPrice: 2500000,
        description:
            'The best route to send US dollars to Mexico (Bitso, stablecoin '
            'or SPEI), with its cost. Costs 0.25 USDC.',
        parameters: [
          OperationParameter(
            name: 'amount',
            description: 'The amount to send, in US dollars.',
            type: OperationParameterType.number,
            required: true,
            maxLength: 12,
            minimum: _minUsd,
            maximum: _maxUsd,
          ),
        ],
      ),
    ],
    receiptUrl: 'https://remesa-tia-testnet.vercel.app/v1/receipt/tx/{txHash}',
  ),
  probes: {
    'getQuote': {'amount': '100'},
    'getRoute': {'amount': '100'},
  },
  mockUrl: Uri.parse('https://remesa-tia-testnet.vercel.app/v1/quote/mock'),
);

/// An integration puls3 lists (ADR-0006 D8): the pinned manifest the runtime
/// pays through, plus what the curated check needs.
final class ListedIntegration {
  ListedIntegration({
    required this.pinned,
    required this.probes,
    this.mockUrl,
  }) {
    for (final id in pinned.operations.keys) {
      if (!probes.containsKey(id)) {
        throw ArgumentError.value(id, 'probes', 'operation without a probe');
      }
    }
  }

  final PinnedIntegration pinned;

  /// Per operation, the query the curated check sends to read its 402.
  final Map<String, Map<String, String>> probes;

  /// The provider's free mock, which Studio test runs call instead of paying
  /// (ADR-0006 open decision 2).
  final Uri? mockUrl;
}

/// Why paid tools are off on this server, or `null` when they are on.
String? paidToolsOffReason(
  Map<String, String> env, {
  required StellarConfig stellar,
}) {
  if (env[paidToolsVariable] != 'on') return '$paidToolsVariable is not "on"';
  if (caipNetwork(stellar.networkPassphrase) != 'stellar:testnet') {
    return 'paid tools are testnet only (ADR-0006 Phase 1)';
  }
  return null;
}

/// The integrations this server lists: TIA on testnet when paid tools are
/// on, none otherwise. The Studio deploy and the runtime both read it, so a
/// draft deploys with a tool exactly when hires can call it.
List<ListedIntegration> serverIntegrations(
  Map<String, String> env, {
  required StellarConfig stellar,
}) =>
    paidToolsOffReason(env, stellar: stellar) == null ? [tiaTestnet] : const [];

/// The Studio's tool policy over [integrations].
ToolPolicy studioToolPolicyFor(List<ListedIntegration> integrations) =>
    toolPolicyFor(
      listed: {
        for (final i in integrations)
          i.pinned.id: i.pinned.operations.keys.toSet(),
      },
      ceilings: const ToolSpendCeilings(),
    );
