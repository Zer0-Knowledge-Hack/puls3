import 'package:puls3_domain/puls3_domain.dart';
import 'package:puls3_server/src/chain/submission_values.dart';
import 'package:puls3_server/src/generated/protocol.dart' show ChainSubmission;
import 'package:puls3_server/src/hire/serverpod_hire_repository.dart';
import 'package:serverpod/serverpod.dart' show Session;
import 'package:test/test.dart';

import 'test_tools/serverpod_test_tools.dart';

const _alice = 'GABKNX5HWXUYTWF6ORIKYO2NHTAPJ67OIF46TPP2IEMVGWXGBQXIHF5H';
const _bob = 'GAFUYV5G3SBKIPAFDVAKZVGYNJY3YCMO2KD6OXTU2KYCIEMTM3SMIFKY';

void main() {
  withServerpod('ServerpodHireRepository client reputation', (
    sessionBuilder,
    _,
  ) {
    var serial = 0;

    /// A hire of [consumer], paid when [funded], with [confirmed] escrow
    /// submissions.
    Future<void> hire(
      Session session,
      String consumer, {
      bool funded = true,
      List<SubmissionPurpose> confirmed = const [],
    }) async {
      final repo = ServerpodHireRepository(session);
      final open = await repo.create(
        agentId: AgentId(7),
        consumer: StellarAddress.parse(consumer),
        price: UsdcAmount.stroops(5000000),
        manifestVersion: 1,
        expiredAt: 1700000000,
      );
      final number = ++serial;
      if (funded) {
        await repo.recordPayment(
          open,
          Payment(
            transaction: TransactionHash.parse(
              number.toRadixString(16).padLeft(64, '0'),
            ),
            hireId: open.id,
            payer: StellarAddress.parse(consumer),
            payee: StellarAddress.parse(_bob),
            amount: UsdcAmount.stroops(5000000),
          ),
          number,
        );
      }
      for (final purpose in confirmed) {
        await ChainSubmission.db.insertRow(
          session,
          ChainSubmission(
            purpose: purpose.wireName,
            transaction: '${purpose.wireName}-$number',
            state: SubmissionState.confirmed.wireName,
            updatedAt: DateTime.utc(2026),
            hireId: open.id.value,
          ),
        );
      }
    }

    test('counts only rejects from submitted, per client', () async {
      final session = sessionBuilder.build();
      const submit = SubmissionPurpose.submit;
      const reject = SubmissionPurpose.reject;

      await hire(session, _alice, confirmed: [submit, reject]);
      await hire(session, _alice, confirmed: [reject]);
      await hire(session, _alice, funded: false, confirmed: [reject]);
      await hire(session, _alice, confirmed: [submit]);
      await hire(
        session,
        _alice,
        confirmed: [submit, SubmissionPurpose.complete],
      );
      await hire(session, _bob, confirmed: [submit, reject]);

      final reputation = await ServerpodHireRepository(
        session,
      ).clientReputation(StellarAddress.parse(_alice));

      expect(reputation.rejectedAfterSubmit, 1);
      expect(reputation.completed, 1);
      expect(reputation.rejectRate, 0.5);
    });
  });
}
