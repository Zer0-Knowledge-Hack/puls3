import 'custodied_wallets.dart';
import 'registry_id_list.dart';

/// The environment variable that turns the launch catalog rule on or off.
///
/// `true` enables it, `false`, unset or blank leaves it off. Any other value
/// is an [ArgumentError] instead of silently leaving the rule off.
const catalogAllowlistEnabledKey = 'PULS3_CATALOG_ALLOWLIST_ENABLED';

/// The environment variable that lists reviewed registry ids.
const reviewedAgentIdsKey = 'PULS3_REVIEWED_AGENT_IDS';

/// The mainnet launch catalog rule (ADR-0019 D1, #564).
///
/// When [enabled], only Studio registrations (an agent with a
/// `studio_deploy` row) and the [reviewedIds] the team listed are visible and
/// can be hired. When disabled, the catalog and hires behave as before.
final class CatalogAllowlist {
  const CatalogAllowlist._({required this.enabled, required this.reviewedIds});

  /// The rule is off: every catalog entry stays visible.
  static const off = CatalogAllowlist._(enabled: false, reviewedIds: <int>{});

  /// Reads the switch and reviewed list from [environment].
  ///
  /// [catalogAllowlistEnabledKey] accepts only `true`, `false`, unset or
  /// blank; anything else, including `TRUE`, `1` or `" true"`, is an
  /// [ArgumentError]. [reviewedAgentIdsKey] is a comma-separated list of
  /// non-negative registry ids, like `PULS3_HIDDEN_AGENT_IDS`; unset or blank
  /// means none. A malformed entry is an [ArgumentError] naming the setting
  /// and that entry.
  factory CatalogAllowlist.fromEnvironment(Map<String, String> environment) {
    final rawSwitch = environment[catalogAllowlistEnabledKey];
    final bool enabled;
    if (rawSwitch == null || rawSwitch.trim().isEmpty) {
      enabled = false;
    } else if (rawSwitch == 'true') {
      enabled = true;
    } else if (rawSwitch == 'false') {
      enabled = false;
    } else {
      throw ArgumentError.value(
        rawSwitch,
        catalogAllowlistEnabledKey,
        'must be true, false, unset or blank',
      );
    }
    final raw = environment[reviewedAgentIdsKey];
    final reviewed = raw == null || raw.trim().isEmpty
        ? const <int>{}
        : parseRegistryIdList(raw, reviewedAgentIdsKey);
    return CatalogAllowlist._(
      enabled: enabled,
      reviewedIds: Set.unmodifiable(reviewed),
    );
  }

  /// Whether the launch rule is on.
  final bool enabled;

  /// Registry ids the team has reviewed and allows at launch.
  final Set<int> reviewedIds;

  /// Whether [registryId] is allowed without asking about Studio. Signed-in
  /// code should use [allows]/[allowedAmong] instead.
  bool allowsReviewed(int? registryId) =>
      !enabled || (registryId != null && reviewedIds.contains(registryId));

  /// Whether the agent [registryId] may be listed and hired, asking
  /// [studioAgents] only when the rule is on and the id is not reviewed.
  Future<bool> allows(int registryId, StudioAgentsLookup studioAgents) async {
    if (!enabled || reviewedIds.contains(registryId)) return true;
    final studio = await studioAgents({registryId});
    return studio.contains(registryId);
  }

  /// The subset of [registryIds] allowed by the rule, asking
  /// [studioAgents] once for the ids not already reviewed.
  Future<Set<int>> allowedAmong(
    Iterable<int> registryIds,
    StudioAgentsLookup studioAgents,
  ) async {
    final ids = registryIds.toSet();
    if (!enabled || ids.isEmpty) return ids;
    final pending = {
      for (final id in ids)
        if (!reviewedIds.contains(id)) id,
    };
    if (pending.isEmpty) return ids;
    final studio = await studioAgents(pending);
    return {
      for (final id in ids)
        if (reviewedIds.contains(id) || studio.contains(id)) id,
    };
  }
}
