import 'package:puls3_domain/puls3_domain.dart' show AgentPageText;
import 'package:puls3_server/src/agent/agent_page_store.dart';
import 'package:puls3_server/src/agent/serverpod_agent_page_store.dart';
import 'package:puls3_server/src/generated/protocol.dart'
    show AgentPageRevisionRecord;
import 'package:test/test.dart';

import 'test_tools/serverpod_test_tools.dart';

void main() {
  withServerpod('Given the Serverpod AgentPageStore', (sessionBuilder, _) {
    final at = DateTime.utc(2026, 12, 31, 12);

    AgentPageRevision change(int agent, int revision, {DateTime? createdAt}) =>
        AgentPageRevision(
          registryAgentId: agent,
          revision: revision,
          owner: 'GOWNER',
          text: AgentPageText(
            longDescription: 'Text $revision\n\n- **One**',
            exampleInput: "Robert'); DROP TABLE agent_page_revision;--",
            exampleOutput: 'Sent back',
            authorName: 'Ana María',
          ),
          createdAt: createdAt ?? at,
        );

    test('reads back the newest change of each agent', () async {
      final store = ServerpodAgentPageStore(sessionBuilder.build());
      await store.insert(change(7, 1));
      await store.insert(change(7, 2));
      await store.insert(change(8, 1));

      final latest = (await store.latest(7))!;
      expect(latest.revision, 2);
      expect(latest.owner, 'GOWNER');
      expect(latest.text, change(7, 2).text);
      expect(latest.createdAt, at);
      expect((await store.latest(8))!.revision, 1);
      expect(await store.latest(9), isNull);
    });

    test('reads back a page that breaks a rule added later', () async {
      final session = sessionBuilder.build();
      await AgentPageRevisionRecord.db.insertRow(
        session,
        AgentPageRevisionRecord(
          registryAgentId: 7,
          revision: 1,
          owner: 'GOWNER',
          longDescription: 'See [a][1]\n\n[1]: example.com',
          authorName: 'Al',
          createdAt: at,
        ),
      );

      final store = ServerpodAgentPageStore(session);
      final latest = (await store.latest(7))!;
      expect(latest.text.longDescription, 'See [a][1]\n\n[1]: example.com');
      expect(latest.text.authorName, 'Al');
      await store.insert(change(7, 2));
      expect((await store.latest(7))!.text, change(7, 2).text);
    });

    test('keeps an empty page', () async {
      final store = ServerpodAgentPageStore(sessionBuilder.build());
      await store.insert(
        AgentPageRevision(
          registryAgentId: 7,
          revision: 1,
          owner: 'GOWNER',
          text: AgentPageText(),
          createdAt: at,
        ),
      );

      expect((await store.latest(7))!.text.isEmpty, isTrue);
    });

    test('counts the changes of one agent from a time on', () async {
      final store = ServerpodAgentPageStore(sessionBuilder.build());
      final before = at.subtract(const Duration(seconds: 1));
      await store.insert(change(7, 1, createdAt: before));
      await store.insert(change(7, 2));
      await store.insert(change(8, 1));

      expect(await store.countSince(7, at), 1);
      expect(await store.countSince(7, before), 2);
    });
  });

  withServerpod(
    'Given two changes with the same number',
    rollbackDatabase: RollbackDatabase.disabled,
    (sessionBuilder, _) {
      test('the second one is a conflict and changes nothing', () async {
        final session = sessionBuilder.build();
        final store = ServerpodAgentPageStore(session);
        addTearDown(
          () => AgentPageRevisionRecord.db.deleteWhere(
            session,
            where: (t) => t.registryAgentId.equals(4000000001),
          ),
        );
        await store.insert(change(1));

        await expectLater(
          store.insert(change(2)),
          throwsA(isA<AgentPageRevisionConflict>()),
        );
        expect((await store.latest(4000000001))!.text, change(1).text);
      });
    },
  );
}

AgentPageRevision change(int n) => AgentPageRevision(
  registryAgentId: 4000000001,
  revision: 1,
  owner: 'GOWNER',
  text: AgentPageText(longDescription: 'Text $n'),
  createdAt: DateTime.utc(2026, 12, 31, 12),
);
