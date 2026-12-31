import 'package:puls3_domain/puls3_domain.dart'
    show AgentCandidate, SubcontractOptIn;
import 'package:puls3_server/src/runtime/agent_runner.dart';
import 'package:puls3_server/src/runtime/run_manifest.dart';
import 'package:puls3_server/src/runtime/subcontract_port.dart';
import 'package:puls3_server/src/runtime/subcontract_tools.dart';
import 'package:puls3_server/src/runtime/tool_loop.dart';
import 'package:test/test.dart';

import '../../e2e/support/subcontract_world.dart';

/// The scripted parent of the E2E suites, on the production tool loop. No
/// sandbox: only the marketplace search and the port are faked.
void main() {
  const worker = 'Worker';
  final now = DateTime.utc(2026, 12, 24, 12);

  /// Runs the parent with the first [failures] searches failing. The port
  /// refuses every child, so the loop never pauses.
  Future<({LoopOutcome outcome, int searches, int children})> run({
    required int failures,
    List<String> wanted = const [worker],
  }) async {
    var searches = 0;
    final port = _RefusingPort();
    final loop = ToolLoop(
      runner: AgentRunner(
        runtime: ScriptedModel({
          'parent': Delegator(
            skill: 'research',
            wanted: wanted,
            searchRetryDelay: Duration.zero,
          ),
        }),
        timeout: const Duration(seconds: 30),
      ),
      tools: SubcontractTools(
        search:
            ({
              required hireId,
              required remainingReserveStroops,
              required query,
              skills = const [],
            }) async {
              searches++;
              if (searches <= failures) throw Exception('node down');
              return const [
                AgentCandidate(
                  id: 'agt-7',
                  registryId: 7,
                  name: worker,
                  skills: ['research'],
                  priceStroops: 400,
                  rating: 4.5,
                  paidHireCount: 3,
                  skillMatch: 1,
                  score: 1,
                  rank: 1,
                  isRelatedParty: false,
                  ownershipKnown: true,
                ),
              ];
            },
        port: port,
      ),
      clock: () => now,
    );
    final outcome = await loop.start(
      ToolLoopRun(
        hireId: 1,
        agentId: 1,
        manifest: RunManifest(
          provider: ScriptedManifests.provider,
          modelId: 'scripted',
          systemPrompt: 'parent',
          inputMaxChars: 200,
          outputMaxChars: 500,
          subcontract: SubcontractOptIn(
            maxChildren: subcontractMaxChildrenCap,
            suggestedReserve: 1000,
          ),
        ),
        input: 'Write the report.',
        expiresAt: now.add(const Duration(hours: 1)),
        reserveStroops: 1000,
      ),
    );
    return (outcome: outcome, searches: searches, children: port.requests);
  }

  Matcher answers(Matcher text) =>
      isA<LoopCompleted>().having((o) => o.text, 'text', text);

  test('a search that works is made once', () async {
    final result = await run(failures: 0);

    expect(result.searches, 1);
    expect(result.children, 1);
    expect(result.outcome, answers(contains('refused subcontract_refused')));
  });

  test('a failed search is made again, then it subcontracts', () async {
    final result = await run(failures: 1);

    expect(result.searches, 2);
    expect(result.children, 1);
    expect(result.outcome, answers(contains('refused subcontract_refused')));
  });

  test('a search that keeps failing ends with its error', () async {
    final result = await run(failures: 99);

    expect(result.searches, Delegator.maxSearches);
    expect(result.children, 0);
    expect(
      result.outcome,
      answers(
        allOf(
          contains('failed ${Delegator.maxSearches} times'),
          contains('search_unavailable'),
        ),
      ),
    );
  });

  test('the last search still leaves turns for every subcontract', () async {
    final result = await run(
      failures: Delegator.maxSearches - 1,
      wanted: List.filled(subcontractMaxChildrenCap + 1, worker),
    );

    expect(result.children, subcontractMaxChildrenCap + 1);
    expect(result.outcome, isA<LoopCompleted>());
  });
}

final class _RefusingPort implements SubcontractPort {
  var requests = 0;

  @override
  Future<int> requestChild(ChildRequest request) async {
    requests++;
    throw const SubcontractRefused('chain_busy');
  }
}
