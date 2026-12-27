import 'package:puls3_server/src/agent/agent_catalog_wiring.dart';
import 'package:puls3_server/src/agent/reputation_catalog_reader.dart';
import 'package:serverpod/serverpod.dart';
import 'package:test/test.dart';

/// The wiring never touches the session while building, so a stand-in is
/// enough.
final class _UnusedSession implements Session {
  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('The wiring must not use the session');
}

void main() {
  tearDown(resetChainCatalog);

  test('the on-chain fallback is built once per process', () {
    resetChainCatalog();
    final session = _UnusedSession();

    buildAgentCatalogReader(session);
    buildAgentCatalogReader(session);

    expect(chainCatalogBuilds, 1);
  });

  test('an injected environment builds an isolated fallback', () {
    resetChainCatalog();
    final session = _UnusedSession();
    const environment = {'PULS3_STELLAR_RPC_URL': 'https://rpc.example.test'};

    buildAgentCatalogReader(session, environment: environment);
    buildAgentCatalogReader(session, environment: environment);

    expect(chainCatalogBuilds, 0, reason: 'the process singleton is untouched');
  });

  test('the reader adds reputation to the catalog', () {
    final reader = buildAgentCatalogReader(_UnusedSession());

    expect(reader, isA<ReputationCatalogReader>());
  });

  test('the reputation cache is built once per process', () {
    resetChainCatalog();
    final session = _UnusedSession();

    buildAgentCatalogReader(session);
    buildAgentCatalogReader(session);

    expect(reputationCacheBuilds, 1);
  });

  test('an injected environment still shares the reputation cache', () {
    resetChainCatalog();
    const environment = {'PULS3_STELLAR_RPC_URL': 'https://rpc.example.test'};

    buildAgentCatalogReader(_UnusedSession(), environment: environment);
    buildAgentCatalogReader(_UnusedSession(), environment: environment);

    expect(reputationCacheBuilds, 1);
  });

  test('the hide list is read from the same environment', () {
    // A malformed list throws while building, so the reader honors the
    // injected environment's PULS3_HIDDEN_AGENT_IDS.
    expect(
      () => buildAgentCatalogReader(
        _UnusedSession(),
        environment: const {'PULS3_HIDDEN_AGENT_IDS': '15,oops'},
      ),
      throwsA(isA<ArgumentError>()),
    );
  });

  test('the launch allowlist is read from the same environment', () {
    expect(
      () => buildAgentCatalogReader(
        _UnusedSession(),
        environment: const {
          'PULS3_CATALOG_ALLOWLIST_ENABLED': 'true',
          'PULS3_REVIEWED_AGENT_IDS': '15,oops',
        },
      ),
      throwsA(isA<ArgumentError>()),
    );
  });
}
