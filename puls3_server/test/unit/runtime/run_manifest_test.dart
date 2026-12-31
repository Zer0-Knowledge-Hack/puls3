import 'dart:convert';

import 'package:puls3_domain/puls3_domain.dart';
import 'package:puls3_server/src/ledger/ledger_errors.dart';
import 'package:puls3_server/src/runtime/demo_manifests.dart';
import 'package:puls3_server/src/runtime/run_manifest.dart';
import 'package:puls3_server/src/runtime/studio_run_manifest_source.dart';
import 'package:test/test.dart';

import '../hire/hire_test_fakes.dart';

const _manifest = RunManifest(
  provider: 'anthropic',
  modelId: 'claude-opus-5-5',
  systemPrompt: 'You triage one customer message.',
  inputMaxChars: 4000,
  outputMaxChars: 4000,
);

/// The `id` metadata of every agent of the demo seed,
/// `contracts/deployments/demo-agents.json`.
const _demoSeedAgentIds = [
  'agt-001',
  'agt-002',
  'agt-003',
  'agt-004',
  'agt-005',
  'agt-006',
  'agt-007',
  'agt-008',
];

void main() {
  late FakeLedger registry;
  late SeededRunManifestSource source;

  setUp(() {
    registry = FakeLedger();
    source = SeededRunManifestSource(
      registry: registry,
      manifests: {
        'agt-007': {1: _manifest},
      },
    );
  });

  test(
    'finds the manifest by the agent id metadata, not the registry id',
    () async {
      registry.metadata[13] = {'id': utf8.encode('agt-007')};

      expect(await source.find(13, 1), same(_manifest));
    },
  );

  test(
    'an unknown version, agent or missing id metadata has no manifest',
    () async {
      registry.metadata[13] = {'id': utf8.encode('agt-007')};
      registry.metadata[14] = {'id': utf8.encode('agt-999')};
      registry.metadata[15] = {};

      expect(await source.find(13, 2), isNull);
      expect(await source.find(14, 1), isNull);
      expect(await source.find(15, 1), isNull);
    },
  );

  test('an unreadable registry throws, so the run can be retried', () {
    registry.metadataError = const LedgerUnavailable('rpc down');

    expect(source.find(13, 1), throwsA(isA<LedgerUnavailable>()));
  });

  test('the task carries the manifest fields and the hire input', () {
    final task = _manifest.task('Where is my refund?');

    expect(task.provider, 'anthropic');
    expect(task.modelId, 'claude-opus-5-5');
    expect(task.systemPrompt, 'You triage one customer message.');
    expect(task.input, 'Where is my refund?');
    expect(task.maxInputChars, 4000);
    expect(task.maxOutputChars, 4000);
  });

  group('subcontract opt-in (ADR-0011 D8)', () {
    RunManifest opted(int maxChildren) => RunManifest(
      provider: 'anthropic',
      modelId: 'claude-opus-5-5',
      systemPrompt: 'You triage one customer message.',
      inputMaxChars: 4000,
      outputMaxChars: 4000,
      subcontract: SubcontractOptIn(
        maxChildren: maxChildren,
        suggestedReserve: 1000000,
      ),
    );

    test('a manifest without it never subcontracts', () {
      expect(_manifest.subcontract, isNull);
      expect(_manifest.effectiveMaxChildren, 0);
    });

    test('the platform cap bounds the manifest child count', () {
      expect(subcontractMaxChildrenCap, 2);
      expect(opted(1).effectiveMaxChildren, 1);
      expect(opted(2).effectiveMaxChildren, 2);
      expect(opted(5).effectiveMaxChildren, subcontractMaxChildrenCap);
    });

    test('demo manifests never opt in', () {
      for (final versions in demoManifests.values) {
        for (final manifest in versions.values) {
          expect(manifest.subcontract, isNull);
        }
      }
    });

    Future<RunManifest?> studio(Map<String, Object?> doc) =>
        StudioRunManifestSource(
          lookup: (_, _) async =>
              (manifestJson: jsonEncode(doc), owner: 'G-OWNER'),
          fallback: source,
        ).find(42, 1);

    Map<String, Object?> studioDoc() => {
      'name': 'Copy Forge',
      'description': 'Rewrites marketing copy.',
      'skills': [
        {'id': 'rewrite', 'name': 'Rewrite', 'description': '', 'tags': []},
      ],
      'model': {
        'provider': 'workers-ai',
        'id': '@cf/meta/llama-3.3-70b-instruct-fp8-fast',
      },
      'system_prompt': 'You rewrite copy in a clear voice.',
      'input': {'type': 'text', 'max_chars': 4000},
      'output': {'type': 'markdown', 'max_chars': 8000},
      'price': {'asset': 'USDC', 'amount': 3000000},
    };

    test('a Studio version carries its opt-in to the run manifest', () async {
      final manifest = await studio({
        ...studioDoc(),
        'subcontract': {'max_children': 3, 'suggested_reserve': 500},
      });

      expect(
        manifest?.subcontract,
        SubcontractOptIn(maxChildren: 3, suggestedReserve: 500),
      );
      expect(manifest?.effectiveMaxChildren, subcontractMaxChildrenCap);
      expect(manifest, isA<OwnedRunManifest>());
    });

    test('a version published below the minimum price still runs', () async {
      // ADR-0019 D3 applies to publishing. A funded hire of an older agent
      // must still be delivered.
      final manifest = await studio({
        ...studioDoc(),
        'price': {'asset': 'USDC', 'amount': 900000},
      });

      expect(manifest, isA<OwnedRunManifest>());
    });

    test('a Studio version without it has no opt-in', () async {
      final manifest = await studio(studioDoc());

      expect(manifest, isA<OwnedRunManifest>());
      expect(manifest?.subcontract, isNull);
    });

    group('paid tools (ADR-0006 D2, D6)', () {
      final route = ToolRef(integration: 'tia', operation: 'getRoute');

      test(
        'a Studio version carries its tools and its declared budget',
        () async {
          final manifest = await studio({
            ...studioDoc(),
            'tools': [
              {'integration': 'tia', 'operation': 'getRoute'},
            ],
            'tools_budget': {
              'max_spend_per_hire': 2000000,
              'max_spend_per_day': 30000000,
            },
          });

          expect(manifest?.tools, [route]);
          expect(manifest?.toolBudget?.perHire, 2000000);
          expect(manifest?.toolBudget?.perDay, 30000000);
        },
      );

      test(
        'without a budget it runs under the defaults for its price',
        () async {
          final manifest = await studio({
            ...studioDoc(),
            'tools': [
              {'integration': 'tia', 'operation': 'getRoute'},
            ],
          });

          expect(manifest?.toolBudget?.perHire, 3000000);
          expect(manifest?.toolBudget?.perDay, 50000000);
        },
      );

      test('a budget above the ceilings keeps the tools with no budget, so '
          'every paid call is refused', () async {
        final manifest = await studio({
          ...studioDoc(),
          'tools': [
            {'integration': 'tia', 'operation': 'getRoute'},
          ],
          'tools_budget': {
            'max_spend_per_hire': 20000000,
            'max_spend_per_day': 30000000,
          },
        });

        expect(manifest?.tools, [route]);
        expect(manifest?.toolBudget, isNull);
      });

      test('a version without tools has none and no budget', () async {
        final manifest = await studio(studioDoc());

        expect(manifest?.tools, isEmpty);
        expect(manifest?.toolBudget, isNull);
      });
    });
  });

  group('demo manifests', () {
    test('seed every demo agent at version 1', () {
      expect(demoManifests.length, _demoSeedAgentIds.length);
      for (final MapEntry(key: id, value: versions) in demoManifests.entries) {
        expect(versions.keys, contains(1), reason: id);
      }
    });

    test('follow the ADR-0004 field rules', () {
      for (final versions in demoManifests.values) {
        for (final manifest in versions.values) {
          // The same rules the domain draft validation enforces (#34).
          // The free provider of the #34 model policy.
          expect(manifest.provider, 'workers-ai');
          expect(manifest.modelId, demoWorkersAiModel);
          expect(manifest.modelId, isNotEmpty);
          expect(manifest.modelId, isNot(contains(' ')));
          expect(
            manifest.systemPrompt.runes.length,
            inInclusiveRange(20, 8000),
          );
          expect(manifest.inputMaxChars, inInclusiveRange(1, 8000));
          expect(manifest.outputMaxChars, inInclusiveRange(1, 16000));
        }
      }
    });

    test('cover every agent of the demo seed, so no paid hire fails', () {
      // A hire of an agent with no manifest fails with `manifest_unavailable`
      // and leaves the USDC in the escrow until its deadline (#20).
      expect(demoManifests.keys, containsAll(_demoSeedAgentIds));
    });

    test('the agents that would need chain data work only on pasted data', () {
      // `docs/spikes/agent-definition.md`: the runtime has no tools, so these
      // three take the data as input text and never invent it.
      for (final id in ['agt-001', 'agt-002', 'agt-005']) {
        final prompt = demoManifests[id]![1]!.systemPrompt;

        expect(prompt, contains('the user pastes'), reason: id);
        expect(prompt, contains('Never invent'), reason: id);
      }
    });
  });
}
