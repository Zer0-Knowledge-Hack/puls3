import 'dart:convert';
import 'dart:typed_data';

import 'package:puls3_domain/puls3_domain.dart';
import 'package:puls3_server/src/agent/agent_index_repository.dart';
import 'package:puls3_server/src/agent/catalog_id_owner.dart';
import 'package:puls3_server/src/agent/catalog_indexer.dart';
import 'package:puls3_server/src/agent/registry_event_reader.dart';
import 'package:puls3_server/src/agent/registry_events.dart';
import 'package:puls3_server/src/agent/registry_reader.dart';
import 'package:puls3_server/src/chain/chain_log.dart';
import 'package:puls3_server/src/generated/protocol.dart';
import 'package:puls3_server/src/ledger/ledger_errors.dart';
import 'package:test/test.dart';

const _wallet = 'GAFUYV5G3SBKIPAFDVAKZVGYNJY3YCMO2KD6OXTU2KYCIEMTM3SMIFKY';
const _owner =
    'GA'
    'FUYV5G3SBKIPAFDVAKZVGYNJY3YCMO2KD6OXTU2KYCIEMTM3SMIFKY';

/// Valid metadata for the seeded agent [n] (`agt-00n`).
Map<String, String> _metadata(int n) => {
  'id': 'agt-00$n',
  'name': 'Agent $n',
  'description': 'Does the job number $n well.',
  'skills': '["code-review","testing"]',
  'priceUsdcStroops': '${n * 1000000}',
  'model': 'claude-$n',
};

final class _FakeRegistry implements RegistryReader {
  _FakeRegistry(this.metadata, {int? total, this.wallets = const {}})
    : total = total ?? metadata.length;

  final Map<int, Map<String, String>> metadata;
  final Map<int, String> wallets;
  int total;
  LedgerException? failure;

  @override
  Future<int> totalAgents() async {
    if (failure != null) throw failure!;
    return total;
  }

  @override
  Future<Uint8List?> agentMetadata(AgentId id, String key) async {
    if (failure != null) throw failure!;
    final value = metadata[id.value]?[key];
    return value == null ? null : Uint8List.fromList(utf8.encode(value));
  }

  @override
  Future<StellarAddress?> agentWallet(AgentId id) async {
    final wallet = wallets[id.value];
    return wallet == null ? null : StellarAddress.parse(wallet);
  }

  /// Owners by registry id; any other agent below [total] is owned by
  /// [_wallet], so a repeated catalog id is a redeploy by the same owner.
  final Map<int, String> owners = {};

  @override
  Future<StellarAddress?> ownerOf(AgentId agent) async {
    if (agent.value >= total) return null;
    return StellarAddress.parse(owners[agent.value] ?? _wallet);
  }
}

final class _FakeEvents implements RegistryEventReader {
  _FakeEvents({
    required this.latest,
    this.events = const [],
    this.truncated = false,
  });

  int latest;
  List<RegistryEvent> events;
  bool truncated;
  LedgerException? latestFailure;
  LedgerException? eventsFailure;
  int? sinceCalled;

  @override
  Future<int> latestLedger() async {
    if (latestFailure != null) throw latestFailure!;
    return latest;
  }

  @override
  Future<RegistryEventBatch> eventsSince(int startLedger) async {
    sinceCalled = startLedger;
    if (eventsFailure != null) throw eventsFailure!;
    return RegistryEventBatch(events: events, truncated: truncated);
  }
}

final class _InMemoryIndex implements AgentIndexRepository {
  final Map<int, AgentSummary> rows = {};
  int? checkpoint;

  @override
  Future<List<AgentSummary>> list() async {
    final newest = <String, AgentSummary>{};
    for (final agent in rows.values) {
      final current = newest[agent.id];
      if (current == null || agent.registryId > current.registryId) {
        newest[agent.id] = agent;
      }
    }
    return newest.values.toList()
      ..sort((a, b) => a.registryId.compareTo(b.registryId));
  }

  @override
  Future<AgentSummary?> findByAgentId(String agentId) async {
    AgentSummary? found;
    for (final agent in rows.values) {
      if (agent.id == agentId &&
          (found == null || agent.registryId > found.registryId)) {
        found = agent;
      }
    }
    return found;
  }

  @override
  Future<AgentSummary?> findByRegistryId(int registryId) async {
    final agent = rows[registryId];
    if (agent == null) return null;
    final newest = await findByAgentId(agent.id);
    return newest?.registryId == registryId ? agent : null;
  }

  @override
  Future<Set<int>> registryIds() async => rows.keys.toSet();

  @override
  Future<bool> isEmpty() async => rows.isEmpty;

  @override
  Future<void> upsertAll(List<AgentSummary> agents) async {
    for (final agent in agents) {
      rows[agent.registryId] = agent;
    }
  }

  @override
  Future<void> removeAll(Set<int> registryIds) async =>
      rows.removeWhere((id, _) => registryIds.contains(id));

  @override
  Future<int?> lastProcessedLedger() async => checkpoint;

  @override
  Future<void> setLastProcessedLedger(int ledger) async {
    checkpoint = ledger;
  }
}

RegisteredEvent _registered(int agentId) => RegisteredEvent(
  agentId: agentId,
  owner: StellarAddress.parse(_owner),
  uri: 'puls3://demo/agt-00$agentId',
);

AgentSummary _stale(int registryId, String name) => AgentSummary(
  id: 'agt-00$registryId',
  registryId: registryId,
  name: name,
  description: 'Does the job number $registryId well.',
  skills: const ['code-review'],
  priceUsdcStroops: 1000000,
);

void main() {
  const log = ignoreChainLog;

  CatalogIndexer indexer(
    _FakeRegistry registry,
    _FakeEvents events,
    _InMemoryIndex index,
  ) => CatalogIndexer(
    registry: registry,
    events: events,
    repository: index,
    log: log,
  );

  group('a Studio id belongs to its draft owner (#381)', () {
    const builder = 'GDKAJMNZ6WOMQ3EWLJI2UOWA3FWNHZM2BR7KJQUGQ2TQV5LZ7FUWJ7EO';
    const squatter = 'GBY33NK3HMKQUKHL7YSCJ2W5JMJ62MEVKEJTRUWNQXBQIFLUVZY6TJ4R';

    CatalogIndexer withDrafts(
      _FakeRegistry registry,
      _FakeEvents events,
      _InMemoryIndex index,
    ) => CatalogIndexer(
      registry: registry,
      events: events,
      repository: index,
      log: log,
      owners: StudioCatalogIdOwners(
        (draftId) async => draftId == 31 ? builder : null,
      ),
    );

    Map<String, String> studio(String name) => _metadata(1)
      ..['id'] = 'studio-31'
      ..['name'] = name;

    test('a squatter that registered first is not indexed', () async {
      final registry =
          _FakeRegistry({
              0: studio('Squatter'),
              1: studio('The real agent'),
            })
            ..owners[0] = squatter
            ..owners[1] = builder;
      final index = _InMemoryIndex();

      final summary = await withDrafts(
        registry,
        _FakeEvents(latest: 500),
        index,
      ).pass();

      expect(index.rows.keys.toList(), [1]);
      expect(summary.foreign, 1);
      expect((await index.findByAgentId('studio-31'))!.name, 'The real agent');
      expect(await index.findByRegistryId(1), isNotNull);
    });

    test('a row indexed before the rule is removed on rehydration', () async {
      // Production today: a registration of a Studio id by another owner was
      // indexed under the old newest-wins rule and shadows the real agent.
      final registry =
          _FakeRegistry({
              0: studio('The real agent'),
              1: studio('Foreign'),
            })
            ..owners[0] = builder
            ..owners[1] = squatter;
      final index = _InMemoryIndex()
        ..rows[0] = _stale(0, 'The real agent').copyWith(id: 'studio-31')
        ..rows[1] = _stale(1, 'Foreign').copyWith(id: 'studio-31')
        ..checkpoint = 500;

      final summary = await withDrafts(
        registry,
        _FakeEvents(latest: 600),
        index,
      ).pass(rehydrateAll: true);

      expect(summary.removed, 1);
      expect(index.rows.keys.toList(), [0]);
      expect((await index.findByAgentId('studio-31'))!.registryId, 0);
    });

    test('a Studio id without a draft is not indexed', () async {
      final registry = _FakeRegistry({0: _metadata(1)..['id'] = 'studio-99'})
        ..owners[0] = builder;
      final index = _InMemoryIndex();

      final summary = await withDrafts(
        registry,
        _FakeEvents(latest: 500),
        index,
      ).pass();

      expect(index.rows, isEmpty);
      expect(summary.foreign, 1);
    });
  });

  group('a repeated catalog id (audit I-1, #206)', () {
    const squatter = 'GBY33NK3HMKQUKHL7YSCJ2W5JMJ62MEVKEJTRUWNQXBQIFLUVZY6TJ4R';

    test('the first pass does not index a copy by another owner', () async {
      final registry = _FakeRegistry({
        0: _metadata(1),
        1: _metadata(1)..['name'] = 'A copy',
      })..owners[1] = squatter;
      final index = _InMemoryIndex();

      final summary = await indexer(
        registry,
        _FakeEvents(latest: 500),
        index,
      ).pass();

      expect(index.rows.keys.toList(), [0]);
      expect(summary.foreign, 1);
      expect(summary.hydrated, 1);
      expect((await index.findByRegistryId(0))!.name, 'Agent 1');
    });

    test('a later copy is not indexed and the agent stays hireable', () async {
      final registry = _FakeRegistry({
        0: _metadata(1),
        1: _metadata(1)..['name'] = 'A copy',
      })..owners[1] = squatter;
      final index = _InMemoryIndex()
        ..rows[0] = _stale(0, 'Agent 1').copyWith(id: 'agt-001')
        ..checkpoint = 500;

      final summary = await indexer(
        registry,
        _FakeEvents(latest: 600, events: [_registered(1)]),
        index,
      ).pass();

      expect(index.rows.keys.toList(), [0]);
      expect(summary.foreign, 1);
      expect(await index.findByRegistryId(0), isNotNull);
      expect((await index.findByAgentId('agt-001'))!.registryId, 0);
    });

    test('a redeploy by the same owner still supersedes', () async {
      final registry = _FakeRegistry({
        0: _metadata(1),
        1: _metadata(1)..['name'] = 'Version 2',
      });
      final index = _InMemoryIndex()
        ..rows[0] = _stale(0, 'Agent 1').copyWith(id: 'agt-001')
        ..checkpoint = 500;

      final summary = await indexer(
        registry,
        _FakeEvents(latest: 600, events: [_registered(1)]),
        index,
      ).pass();

      expect(summary.foreign, 0);
      expect((await index.findByAgentId('agt-001'))!.name, 'Version 2');
      expect(await index.findByRegistryId(0), isNull);
    });
  });

  test('the first pass bootstraps every agent from state', () async {
    final registry = _FakeRegistry(
      {
        0: _metadata(1),
        1: _metadata(2),
      },
      wallets: {0: _wallet},
    );
    final events = _FakeEvents(latest: 500);
    final index = _InMemoryIndex();

    final summary = await indexer(registry, events, index).pass();

    expect(summary.hydrated, 2);
    expect(summary.events, 0);
    expect(index.checkpoint, 500);
    expect(index.rows, hasLength(2));
    expect(index.rows[0]!.id, 'agt-001');
    expect(index.rows[0]!.wallet, _wallet);
    expect(events.sinceCalled, isNull);
  });

  test('a later pass reads only events after the cursor', () async {
    final registry = _FakeRegistry({0: _metadata(1), 1: _metadata(2)});
    final events = _FakeEvents(latest: 600, events: [_registered(1)]);
    final index = _InMemoryIndex()
      ..rows[0] = _stale(0, 'Agent 1')
      ..checkpoint = 500;

    final summary = await indexer(registry, events, index).pass();

    expect(events.sinceCalled, 501);
    expect(summary.events, 1);
    expect(summary.hydrated, 1);
    expect(index.checkpoint, 600);
    expect(index.rows, hasLength(2));
  });

  test('missing agents are recovered even without an event', () async {
    final registry = _FakeRegistry({0: _metadata(1), 1: _metadata(2)});
    final events = _FakeEvents(latest: 600);
    final index = _InMemoryIndex()
      ..rows[0] = _stale(0, 'Agent 1')
      ..checkpoint = 500;

    final summary = await indexer(registry, events, index).pass();

    expect(summary.hydrated, 1);
    expect(index.rows, hasLength(2));
    expect(index.rows[1]!.id, 'agt-002');
  });

  test('running twice does not duplicate rows', () async {
    final registry = _FakeRegistry({0: _metadata(1), 1: _metadata(2)});
    final events = _FakeEvents(latest: 500);
    final index = _InMemoryIndex();
    final subject = indexer(registry, events, index);

    await subject.pass();
    final second = await subject.pass();

    expect(index.rows, hasLength(2));
    expect(
      second.hydrated,
      0,
      reason: 'nothing changed and nothing is missing',
    );
    expect(index.checkpoint, 500);
  });

  test('skips an agent whose metadata is invalid', () async {
    final registry = _FakeRegistry({
      0: _metadata(1),
      1: _metadata(2)..['skills'] = 'not json',
    });
    final index = _InMemoryIndex();

    final summary = await indexer(
      registry,
      _FakeEvents(latest: 500),
      index,
    ).pass();

    expect(summary.hydrated, 1);
    expect(summary.skipped, 1);
    expect(index.rows.keys.toList(), [0]);
  });

  test(
    'a chain outage aborts the pass and leaves the index untouched',
    () async {
      final registry = _FakeRegistry({0: _metadata(1)});
      final index = _InMemoryIndex();
      final events = _FakeEvents(latest: 500)
        ..latestFailure = const LedgerUnavailable('down');

      await expectLater(
        indexer(registry, events, index).pass(),
        throwsA(isA<LedgerUnavailable>()),
      );
      expect(index.rows, isEmpty);
      expect(index.checkpoint, isNull);
    },
  );

  test(
    'a retention gap re-hydrates every indexed agent, not just missing ones',
    () async {
      final registry = _FakeRegistry({0: _metadata(1), 1: _metadata(2)});
      final index = _InMemoryIndex()
        ..rows[0] = _stale(0, 'Stale name')
        ..checkpoint = 1;
      final events = _FakeEvents(latest: 900)
        ..eventsFailure = const RpcRequestRejected(
          -32602,
          'bad',
          'out of range',
        );

      final summary = await indexer(registry, events, index).pass();

      expect(summary.recoveredAll, isTrue);
      expect(summary.hydrated, 2);
      expect(index.rows[0]!.name, 'Agent 1', reason: 'refreshed from state');
      expect(index.checkpoint, 900);
    },
  );

  test(
    'rehydrateAll refreshes an indexed agent that has no new event',
    () async {
      // The first pass after a start uses it, so an event the index missed
      // (for example a wallet change) is recovered on the next deploy.
      final registry = _FakeRegistry({0: _metadata(1), 1: _metadata(2)});
      final index = _InMemoryIndex()
        ..rows[0] = _stale(0, 'Stale name')
        ..rows[1] = _stale(1, 'Agent 2')
        ..checkpoint = 500;
      final events = _FakeEvents(latest: 600);

      final summary = await indexer(
        registry,
        events,
        index,
      ).pass(rehydrateAll: true);

      expect(summary.recoveredAll, isTrue);
      expect(summary.hydrated, 2);
      expect(index.rows[0]!.name, 'Agent 1', reason: 'refreshed from state');
      expect(index.checkpoint, 600);
    },
  );

  test('a truncated event batch re-hydrates every indexed agent', () async {
    final registry = _FakeRegistry({0: _metadata(1), 1: _metadata(2)});
    final index = _InMemoryIndex()
      ..rows[0] = _stale(0, 'Stale name')
      ..checkpoint = 500;
    final events = _FakeEvents(latest: 600, truncated: true);

    final summary = await indexer(registry, events, index).pass();

    expect(summary.recoveredAll, isTrue);
    expect(index.rows[0]!.name, 'Agent 1');
    expect(index.rows[1]!.id, 'agt-002');
    expect(index.checkpoint, 600);
  });
}
