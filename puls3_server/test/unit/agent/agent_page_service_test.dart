import 'package:puls3_domain/puls3_domain.dart';
import 'package:puls3_server/src/agent/agent_page_service.dart';
import 'package:puls3_server/src/agent/agent_page_store.dart';
import 'package:puls3_server/src/ledger/ledger_errors.dart';
import 'package:test/test.dart';

const _alice = 'GABKNX5HWXUYTWF6ORIKYO2NHTAPJ67OIF46TPP2IEMVGWXGBQXIHF5H';
const _bob = 'GAFUYV5G3SBKIPAFDVAKZVGYNJY3YCMO2KD6OXTU2KYCIEMTM3SMIFKY';

final class _FakeOwners implements AgentOwnerReader {
  final owners = <int, String>{7: _alice};
  Object? failure;

  @override
  Future<StellarAddress?> ownerOf(AgentId agent) async {
    final failure = this.failure;
    if (failure != null) throw failure;
    final owner = owners[agent.value];
    return owner == null ? null : StellarAddress.parse(owner);
  }
}

/// Another change lands between the read and the write.
final class _RacingStore implements AgentPageStore {
  @override
  Future<void> insert(AgentPageRevision revision) =>
      throw const AgentPageRevisionConflict();

  @override
  Future<AgentPageRevision?> latest(int registryAgentId) async => null;

  @override
  Future<int> countSince(int registryAgentId, DateTime since) async => 0;
}

void main() {
  final agent = AgentId(7);
  late _FakeOwners owners;
  late MemoryAgentPageStore store;
  late DateTime now;
  late AgentPageService service;

  setUp(() {
    owners = _FakeOwners();
    store = MemoryAgentPageStore();
    now = DateTime.utc(2026, 12, 31, 12);
    service = AgentPageService(store: store, owners: owners, clock: () => now);
  });

  AgentPageText text(String value) => AgentPageText(longDescription: value);

  test('each change of the owner is a new revision', () async {
    final first = await service.save(
      wallet: _alice,
      agent: agent,
      text: text('One'),
    );
    final second = await service.save(
      wallet: _alice,
      agent: agent,
      text: text('Two'),
    );

    expect(first.revision, 1);
    expect(first.owner, _alice);
    expect(first.createdAt, now);
    expect(second.revision, 2);
    final found = await service.find(wallet: _alice, agent: agent);
    expect(found!.text.longDescription, 'Two');
  });

  test('the same text again saves nothing', () async {
    await service.save(wallet: _alice, agent: agent, text: text('One'));
    final again = await service.save(
      wallet: _alice,
      agent: agent,
      text: text(' One '),
    );

    expect(again.revision, 1);
    expect(await store.countSince(7, DateTime.utc(2026)), 1);
  });

  test(
    'the owner can read and correct a page that breaks a new rule',
    () async {
      await store.insert(
        AgentPageRevision(
          registryAgentId: 7,
          revision: 1,
          owner: _alice,
          text: const AgentPageText.stored(longDescription: '[1]: example.com'),
          createdAt: now,
        ),
      );

      final found = await service.find(wallet: _alice, agent: agent);
      expect(found!.text.longDescription, '[1]: example.com');
      final saved = await service.save(
        wallet: _alice,
        agent: agent,
        text: text('Corrected'),
      );
      expect(saved.revision, 2);
    },
  );

  test('another wallet can neither edit nor read it', () async {
    await service.save(wallet: _alice, agent: agent, text: text('One'));

    await expectLater(
      service.save(wallet: _bob, agent: agent, text: text('Two')),
      throwsA(isA<AgentPageNotOwned>()),
    );
    await expectLater(
      service.find(wallet: _bob, agent: agent),
      throwsA(isA<AgentPageNotOwned>()),
    );
    expect((await store.latest(7))!.text, text('One'));
  });

  test('an unknown agent answers like one of another wallet', () async {
    await expectLater(
      service.save(wallet: _alice, agent: AgentId(8), text: text('One')),
      throwsA(isA<AgentPageNotOwned>()),
    );
  });

  test('a new owner does not get the text of the previous one', () async {
    await service.save(wallet: _alice, agent: agent, text: text('One'));
    owners.owners[7] = _bob;

    await expectLater(
      service.save(wallet: _alice, agent: agent, text: text('Two')),
      throwsA(isA<AgentPageNotOwned>()),
    );
    expect(await service.find(wallet: _bob, agent: agent), isNull);
    final saved = await service.save(
      wallet: _bob,
      agent: agent,
      text: text('One'),
    );
    expect(saved.revision, 2);
    expect(saved.owner, _bob);
  });

  test('a registry that cannot be read saves nothing', () async {
    owners.failure = const LedgerUnavailable('down');

    await expectLater(
      service.save(wallet: _alice, agent: agent, text: text('One')),
      throwsA(isA<LedgerUnavailable>()),
    );
    expect(await store.latest(7), isNull);
  });

  test('a page takes a limited number of changes in 24 hours', () async {
    for (var i = 0; i < maxAgentPageChangesPerDay; i++) {
      await service.save(wallet: _alice, agent: agent, text: text('Text $i'));
    }

    await expectLater(
      service.save(wallet: _alice, agent: agent, text: text('One more')),
      throwsA(isA<AgentPageChangeLimitReached>()),
    );
    now = now.add(const Duration(days: 1, seconds: 1));
    final next = await service.save(
      wallet: _alice,
      agent: agent,
      text: text('One more'),
    );
    expect(next.revision, maxAgentPageChangesPerDay + 1);
  });

  test('two changes at the same time do not overwrite each other', () async {
    final racing = AgentPageService(store: _RacingStore(), owners: owners);

    await expectLater(
      racing.save(wallet: _alice, agent: agent, text: text('One')),
      throwsA(isA<AgentPageRevisionConflict>()),
    );
    await store.insert(
      AgentPageRevision(
        registryAgentId: 7,
        revision: 1,
        owner: _alice,
        text: text('One'),
        createdAt: now,
      ),
    );
    await expectLater(
      store.insert((await store.latest(7))!),
      throwsA(isA<AgentPageRevisionConflict>()),
    );
  });
}
