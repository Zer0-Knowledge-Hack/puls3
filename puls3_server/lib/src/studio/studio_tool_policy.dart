import 'package:puls3_domain/puls3_domain.dart';

import '../payment/tool_budget.dart';

/// The integrations Studio agents may call as tools, and the server's
/// ceilings on what they pay for them (ADR-0006 D2, D7, open decision 1).
///
/// It lists nothing: the deploy wiring passes the server's listing instead
/// (`serverIntegrations`, which lists TIA on testnet when paid tools are on).
/// This default keeps a service built without that wiring, as in tests,
/// from deploying tools.
final studioServerToolPolicy = toolPolicyFor(
  listed: const {},
  ceilings: const ToolSpendCeilings(),
);

/// A [ToolPolicy] over [listed] with the server's [ceilings], so deploy and
/// the paid tool calls apply the same limits.
ToolPolicy toolPolicyFor({
  required Map<String, Set<String>> listed,
  required ToolSpendCeilings ceilings,
}) => ToolPolicy(
  listed: listed,
  maxSpendPerHire: ceilings.perHire,
  maxSpendPerDay: ceilings.perDay,
);
