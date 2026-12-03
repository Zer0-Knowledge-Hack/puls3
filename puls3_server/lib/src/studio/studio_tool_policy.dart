import 'package:puls3_domain/puls3_domain.dart';

import '../payment/tool_budget.dart';

/// The integrations Studio agents may call as tools, and the server's
/// ceilings on what they pay for them (ADR-0006 D2, D7, open decision 1).
///
/// No integration is listed until TIA's integration manifest lands (#275,
/// deliverable 7), so a draft with `tools` does not deploy yet.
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
