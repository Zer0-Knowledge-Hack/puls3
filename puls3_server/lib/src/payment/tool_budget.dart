/// The server's hard ceilings on tool spend (ADR-0006 open decision 1).
///
/// A manifest's `tools_budget` above either ceiling is refused.
final class ToolSpendCeilings {
  const ToolSpendCeilings({
    this.perHire = 10000000,
    this.perDay = 250000000,
  });

  /// At most 1 USDC per hire, in stroops.
  final int perHire;

  /// At most 25 USDC per agent per day, in stroops.
  final int perDay;
}

/// A `tools_budget` outside the server's ceilings, or not positive.
final class ToolBudgetInvalid implements Exception {
  const ToolBudgetInvalid(this.message);

  final String message;

  @override
  String toString() => 'ToolBudgetInvalid: $message';
}

/// How much an agent may pay providers (ADR-0006 D6), in stroops.
final class ToolBudget {
  const ToolBudget._(this.perHire, this.perDay);

  /// The budget a manifest declares, checked against [ceilings].
  ///
  /// Throws [ToolBudgetInvalid] when a cap is not positive or above its
  /// ceiling.
  factory ToolBudget.declared({
    required int perHire,
    required int perDay,
    ToolSpendCeilings ceilings = const ToolSpendCeilings(),
  }) {
    if (perHire <= 0 || perDay <= 0) {
      throw const ToolBudgetInvalid('the tool spend caps must be positive');
    }
    if (perHire > ceilings.perHire) {
      throw ToolBudgetInvalid(
        'max_spend_per_hire $perHire is above the ceiling ${ceilings.perHire}',
      );
    }
    if (perDay > ceilings.perDay) {
      throw ToolBudgetInvalid(
        'max_spend_per_day $perDay is above the ceiling ${ceilings.perDay}',
      );
    }
    return ToolBudget._(perHire, perDay);
  }

  /// The budget of a manifest with `tools` and no `tools_budget`: per hire
  /// the lower of [price] and the ceiling, per day 5 USDC (or the ceiling,
  /// when lower).
  factory ToolBudget.defaultFor({
    required int price,
    ToolSpendCeilings ceilings = const ToolSpendCeilings(),
  }) {
    if (price <= 0) {
      throw const ToolBudgetInvalid('the agent price must be positive');
    }
    return ToolBudget._(
      price < ceilings.perHire ? price : ceilings.perHire,
      _defaultPerDay < ceilings.perDay ? _defaultPerDay : ceilings.perDay,
    );
  }

  /// `max_spend_per_hire`.
  final int perHire;

  /// `max_spend_per_day`, over the last 24 hours, across the agent's hires.
  final int perDay;

  /// True when one hire may spend more on tools than the agent earns from
  /// it. The Studio warns; the server does not refuse (open decision 1).
  bool exceedsPrice(int price) => perHire > price;

  static const _defaultPerDay = 50000000;
}
