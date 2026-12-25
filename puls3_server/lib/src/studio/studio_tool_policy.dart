import 'package:puls3_domain/puls3_domain.dart';

import '../payment/tool_budget.dart';
import '../payment/tool_name.dart';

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
/// the paid tool calls apply the same limits. An operation whose tool name is
/// longer than a model accepts could never be offered, so it is not listed.
///
/// A manifest reference names no integration version: Phase 1 pins one
/// version of each integration per server release.
ToolPolicy toolPolicyFor({
  required Map<String, Set<String>> listed,
  required ToolSpendCeilings ceilings,
}) => ToolPolicy(
  listed: {
    for (final MapEntry(key: integration, value: operations) in listed.entries)
      integration: {
        for (final operation in operations)
          if (toolNameOf(integration, operation).length <= maxToolNameLength)
            operation,
      },
  },
  maxSpendPerHire: ceilings.perHire,
  maxSpendPerDay: ceilings.perDay,
);
