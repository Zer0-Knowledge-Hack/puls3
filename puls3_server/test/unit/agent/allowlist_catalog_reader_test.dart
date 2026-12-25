import 'package:puls3_server/src/agent/allowlist_catalog_reader.dart';
import 'package:puls3_server/src/agent/catalog_allowlist.dart';
import 'package:puls3_server/src/agent/catalog_reader.dart';
import 'package:puls3_server/src/generated/protocol.dart';
import 'package:test/test.dart';

AgentSummary _agent(int registryId) => AgentSummary(
  id: 'agt-$registryId',
  registryId: registryId,
  name: 'Agent $registryId',
  description: 'A helpful test agent for verification.',
  skills: const ['coding'],
  priceUsdcStroops: 5000000,
);

final class _FixedCatalog implements CatalogReader {
  _FixedCatalog(this.agents);

  final List<AgentSummary> agents;

  @override
  Future<List<AgentSummary>> list() async => agents;

  @override
  Future<AgentSummary?> get(String id) async {
    for (final agent in agents) {
      if (agent.id == id) return agent;
    }
    return null;
  }
}

void main() {
  final catalog = _FixedCatalog([
    _agent(7),
    _agent(12),
    _agent(15),
    _agent(31),
  ]);

  group('AllowlistCatalogReader', () {
    test('rule on lists Studio and reviewed ids, and hides the rest', () async {
      final asked = <Set<int>>[];
      final reader = AllowlistCatalogReader(
        inner: catalog,
        allowlist: CatalogAllowlist.fromEnvironment(const {
          catalogAllowlistEnabledKey: 'true',
          reviewedAgentIdsKey: '12',
        }),
        studioAgents: (ids) async {
          asked.add(ids);
          return ids.where((id) => id == 31).toSet();
        },
      );

      final agents = await reader.list();

      expect(agents.map((a) => a.registryId), [12, 31]);
      expect(asked, [
        {7, 15, 31},
      ]);
      expect(await reader.get('agt-12'), isNotNull);
      expect(await reader.get('agt-31'), isNotNull);
      expect(await reader.get('agt-7'), isNull);
      expect(await reader.get('agt-15'), isNull);
      expect(await reader.get('agt-999'), isNull);
    });

    test('rule on refuses an agent with no Studio registration', () async {
      final reader = AllowlistCatalogReader(
        inner: catalog,
        allowlist: CatalogAllowlist.fromEnvironment(const {
          catalogAllowlistEnabledKey: 'true',
        }),
        studioAgents: (ids) async => const {},
      );

      expect(await reader.list(), isEmpty);
      expect(await reader.get('agt-7'), isNull);
    });

    test('rule off returns the inner catalog and never asks Studio', () async {
      var asked = 0;
      final reader = AllowlistCatalogReader(
        inner: catalog,
        allowlist: CatalogAllowlist.off,
        studioAgents: (ids) async {
          asked++;
          return ids;
        },
      );

      expect(await reader.list(), await catalog.list());
      expect(await reader.get('agt-15'), isNotNull);
      expect(asked, 0);
    });
  });
}
