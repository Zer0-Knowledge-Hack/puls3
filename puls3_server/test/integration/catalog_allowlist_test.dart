import 'package:puls3_server/src/agent/allowlist_catalog_reader.dart';
import 'package:puls3_server/src/agent/catalog_allowlist.dart';
import 'package:puls3_server/src/agent/catalog_reader.dart';
import 'package:puls3_server/src/agent/custodied_wallets.dart';
import 'package:puls3_server/src/generated/protocol.dart';
import 'package:test/test.dart';

import 'test_tools/serverpod_test_tools.dart';

const _owner = 'GAFUYV5G3SBKIPAFDVAKZVGYNJY3YCMO2KD6OXTU2KYCIEMTM3SMIFKY';
const _wallet = 'GDWVBEPVODIA7D3A2II7LBR7FLD4TZDFOVWWVAXUAYPV4F4J5ZIIKWNF';

AgentSummary _agent(int registryId) => AgentSummary(
  id: 'it-allowlist-$registryId',
  registryId: registryId,
  name: 'Agent $registryId',
  description: 'A helpful test agent for verification.',
  skills: const ['coding'],
  priceUsdcStroops: 5000000,
  wallet: _wallet,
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
  group('catalog allowlist persistence', () {
    withServerpod('studio agents and reviewed ids', (sessionBuilder, _) {
      test('studioAgents reads studio_deploy rows only', () async {
        final session = sessionBuilder.build();
        await StudioDeployRecord.db.insertRow(
          session,
          StudioDeployRecord(
            draftId: 9501,
            owner: _owner,
            state: 'active',
            agentWallet: _wallet,
            registrationUri: 'ipfs://allowlist',
            registryAgentId: 9501,
            updatedAt: DateTime.utc(2026, 12, 23),
          ),
        );
        await StudioDeployRecord.db.insertRow(
          session,
          StudioDeployRecord(
            draftId: 9502,
            owner: _owner,
            state: 'draft',
            agentWallet: _wallet,
            registrationUri: 'ipfs://allowlist-unregistered',
            updatedAt: DateTime.utc(2026, 12, 23),
          ),
        );

        expect(await studioAgents(session, {9501, 9502, 9503}), {9501});
        expect(await studioAgents(session, const {}), isEmpty);
      });

      test('rule on keeps Studio and reviewed ids and hides others', () async {
        final session = sessionBuilder.build();
        await StudioDeployRecord.db.insertRow(
          session,
          StudioDeployRecord(
            draftId: 9601,
            owner: _owner,
            state: 'active',
            agentWallet: _wallet,
            registrationUri: 'ipfs://allowlist-9601',
            registryAgentId: 9601,
            updatedAt: DateTime.utc(2026, 12, 23),
          ),
        );
        final catalog = _FixedCatalog([
          _agent(9601),
          _agent(9602),
          _agent(9603),
        ]);
        final reader = AllowlistCatalogReader(
          inner: catalog,
          allowlist: CatalogAllowlist.fromEnvironment(const {
            catalogAllowlistEnabledKey: 'true',
            reviewedAgentIdsKey: '9602',
          }),
          studioAgents: studioAgentsOn(session),
        );

        final agents = await reader.list();

        expect(agents.map((a) => a.registryId), [9601, 9602]);
        expect(await reader.get('it-allowlist-9601'), isNotNull);
        expect(await reader.get('it-allowlist-9602'), isNotNull);
        expect(await reader.get('it-allowlist-9603'), isNull);
      });

      test('rule off returns every agent', () async {
        final session = sessionBuilder.build();
        final catalog = _FixedCatalog([_agent(9701), _agent(9702)]);
        final reader = AllowlistCatalogReader(
          inner: catalog,
          allowlist: CatalogAllowlist.off,
          studioAgents: studioAgentsOn(session),
        );

        expect(await reader.list(), await catalog.list());
        expect(await reader.get('it-allowlist-9702'), isNotNull);
      });
    });
  }, tags: 'integration');
}
