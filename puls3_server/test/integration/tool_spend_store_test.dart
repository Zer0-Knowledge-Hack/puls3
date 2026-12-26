import 'package:puls3_server/src/payment/serverpod_tool_spend_store.dart';
import 'package:puls3_server/src/payment/tool_spend_store.dart';
import 'package:test/test.dart';

import 'test_tools/serverpod_test_tools.dart';

const _agent = 'GDVEU3DD4KOFECV66VIHWEZOYX4ZKR3WV27L464SIIPOU2IUI3JCZA57';
const _other = 'GBXHIBZLBY52TEKDSIVNNOK6XEVEEKXKVNPQXBYTH6SFX6ETG5KBWDC3';
const _payTo = 'GB6GCGWLKAMGQI2D7VIO2VLZFREBJBGCAP7E7ZGXHWWNZIXWLPX5YO7Q';

void main() {
  withServerpod('Given the Serverpod ToolSpendStore', (sessionBuilder, _) {
    late ServerpodToolSpendStore store;
    final noon = DateTime.utc(2026, 12, 1, 12);

    setUp(() => store = ServerpodToolSpendStore(sessionBuilder.build()));

    Future<ToolSpend> reserve({
      String agent = _agent,
      int hireId = 21,
      int amount = 6000000,
      int perHire = 10000000,
      int perDay = 10000000,
      DateTime? now,
    }) => store.reserve(
      agentWallet: agent,
      hireId: hireId,
      integrationId: 'tia',
      operationId: 'quote',
      amount: amount,
      perHireCap: perHire,
      perDayCap: perDay,
      now: now ?? noon,
    );

    test('a reservation within both caps is stored', () async {
      final spend = await reserve();
      expect(spend.status, ToolSpendStatus.reserved);
      expect(spend.amount, 6000000);
      expect(spend.agentWallet, _agent);
    });

    test('the per-hire cap counts the hire across restarts', () async {
      await reserve();
      // A new store over a new session: the counter is in the table.
      store = ServerpodToolSpendStore(sessionBuilder.build());
      await expectLater(
        reserve(),
        throwsA(
          isA<ToolSpendCapReached>()
              .having((e) => e.which, 'which', ToolSpendCap.perHire)
              .having((e) => e.spent, 'spent', 6000000),
        ),
      );
    });

    test('the per-day cap counts the agent across hires', () async {
      await reserve(hireId: 1);
      await expectLater(
        reserve(hireId: 2),
        throwsA(
          isA<ToolSpendCapReached>().having(
            (e) => e.which,
            'which',
            ToolSpendCap.perDay,
          ),
        ),
      );
      // Another agent has its own counter.
      await reserve(agent: _other, hireId: 3);
    });

    test('spend older than 24 hours leaves the per-day cap', () async {
      await reserve(hireId: 1);
      await reserve(
        hireId: 2,
        now: noon.add(const Duration(hours: 24, minutes: 1)),
      );
    });

    test('a released reservation no longer counts', () async {
      final spend = await reserve();
      await store.release(spend.id);
      await reserve();
    });

    test(
      'a settled payment counts what was paid and cannot be released',
      () async {
        final spend = await reserve();
        final settled = await store.settle(
          spend.id,
          amount: 4000000,
          status: ToolSpendStatus.unconfirmed,
          payTo: _payTo,
          ledgerAtSigning: 1000,
          expirationLedger: 1050,
          authNonce: '0a' * 8,
        );
        expect(settled.amount, 4000000);
        expect(settled.status, ToolSpendStatus.unconfirmed);
        expect(settled.expirationLedger, 1050);

        await store.release(spend.id);
        // 4 counted: 6.0000001 more is over the 10 cap, 6 is exactly at it.
        await expectLater(
          reserve(amount: 6000001),
          throwsA(isA<ToolSpendCapReached>()),
        );
        await reserve(amount: 6000000);
      },
    );

    test('settling above the reservation is refused', () async {
      final spend = await reserve();
      await expectLater(
        store.settle(
          spend.id,
          amount: 6000001,
          status: ToolSpendStatus.settled,
          payTo: _payTo,
          ledgerAtSigning: 1000,
          expirationLedger: 1050,
          authNonce: '0a' * 8,
        ),
        throwsArgumentError,
      );
    });
    test('an unconfirmed payment is listed until it is resolved', () async {
      final spend = await reserve();
      await store.settle(
        spend.id,
        amount: 6000000,
        status: ToolSpendStatus.unconfirmed,
        payTo: _payTo,
        ledgerAtSigning: 1000,
        expirationLedger: 1050,
        authNonce: '0a' * 8,
      );
      final pending = await store.unconfirmed();
      expect(pending.map((s) => s.id), [spend.id]);
      expect(pending.single.ledgerAtSigning, 1000);

      await store.resolve(
        spend.id,
        status: ToolSpendStatus.settled,
        transaction: 'cd' * 32,
      );
      expect(await store.unconfirmed(), isEmpty);
      expect(await store.transactionsOf(_agent), {'cd' * 32});
      expect(await store.transactionsOf(_other), isEmpty);
    });

    Future<ToolSpend> paid(ToolSpend spend) => store.settle(
      spend.id,
      amount: 1000000,
      status: ToolSpendStatus.unconfirmed,
      payTo: _payTo,
      ledgerAtSigning: 1000,
      expirationLedger: 1050,
      authNonce: '0a' * 8,
    );

    test('one transaction is recorded on one row only', () async {
      final first = await paid(await reserve(hireId: 1, amount: 1000000));
      final second = await paid(await reserve(hireId: 2, amount: 1000000));
      Future<bool> claim(int id) => store.resolve(
        id,
        status: ToolSpendStatus.settled,
        transaction: 'cd' * 32,
      );

      expect(await claim(first.id), isTrue);
      expect(await claim(second.id), isFalse);
      expect((await store.unconfirmed()).map((s) => s.id), [second.id]);
    });

    test('a call is unanswered until it is marked or lapses', () async {
      Future<List<int>> unanswered() async => [
        for (final s in await store.unanswered(
          hireId: 21,
          integrationId: 'tia',
          operationId: 'quote',
        ))
          s.id,
      ];
      final first = await reserve(amount: 1000000);
      final second = await paid(await reserve(amount: 1000000));
      expect(await unanswered(), [first.id, second.id]);

      await store.markAnswered(first.id);
      await store.resolve(second.id, status: ToolSpendStatus.lapsed);
      expect(await unanswered(), isEmpty);
    });

    test('the least recently checked payment is listed first', () async {
      final first = await paid(await reserve(hireId: 1, amount: 1000000));
      final second = await paid(await reserve(hireId: 2, amount: 1000000));
      Future<List<int>> listed() async => [
        for (final s in await store.unconfirmed()) s.id,
      ];
      expect(await listed(), [first.id, second.id]);
      expect((await store.unconfirmed()).first.authNonce, '0a' * 8);

      await store.markChecked(first.id, noon.add(const Duration(minutes: 1)));
      expect(await listed(), [second.id, first.id]);
    });

    test('resolve leaves a row that is not unconfirmed', () async {
      final spend = await reserve();
      await store.resolve(spend.id, status: ToolSpendStatus.lapsed);
      // Still a reservation, so release drops it.
      await store.release(spend.id);
      await reserve();
    });
  });
}
