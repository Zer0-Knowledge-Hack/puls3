import '../generated/protocol.dart';
import 'catalog_allowlist.dart';
import 'catalog_reader.dart';
import 'custodied_wallets.dart';

/// Applies the launch [CatalogAllowlist] (ADR-0019 D1, #564) to an inner
/// [CatalogReader].
///
/// With the rule on, [list] keeps only Studio registrations and reviewed ids,
/// and [get] answers `null` for any other agent, as if it did not exist. With
/// the rule off, both pass through untouched.
final class AllowlistCatalogReader implements CatalogReader {
  AllowlistCatalogReader({
    required CatalogReader inner,
    required CatalogAllowlist allowlist,
    StudioAgentsLookup studioAgents = noStudioAgents,
  }) : _inner = inner,
       _allowlist = allowlist,
       _studioAgents = studioAgents;

  final CatalogReader _inner;
  final CatalogAllowlist _allowlist;
  final StudioAgentsLookup _studioAgents;

  @override
  Future<List<AgentSummary>> list() async {
    final agents = await _inner.list();
    if (!_allowlist.enabled || agents.isEmpty) return agents;
    final allowed = await _allowlist.allowedAmong({
      for (final agent in agents) agent.registryId,
    }, _studioAgents);
    return [
      for (final agent in agents)
        if (allowed.contains(agent.registryId)) agent,
    ];
  }

  @override
  Future<AgentSummary?> get(String id) async {
    final agent = await _inner.get(id);
    if (agent == null || !_allowlist.enabled) return agent;
    return await _allowlist.allows(agent.registryId, _studioAgents)
        ? agent
        : null;
  }
}
