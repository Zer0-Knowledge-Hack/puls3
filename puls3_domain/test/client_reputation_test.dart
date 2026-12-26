import 'package:puls3_domain/puls3_domain.dart';
import 'package:test/test.dart';

final _client = StellarAddress.parse(
  'GABKNX5HWXUYTWF6ORIKYO2NHTAPJ67OIF46TPP2IEMVGWXGBQXIHF5H',
);
final _wallet = StellarAddress.parse(
  'GAFUYV5G3SBKIPAFDVAKZVGYNJY3YCMO2KD6OXTU2KYCIEMTM3SMIFKY',
);

Hire _open() => Hire(
  id: HireId(1),
  agentId: AgentId(7),
  consumer: _client,
  price: UsdcAmount.stroops(5000000),
  manifestVersion: 1,
);

Hire _funded() => _open().fund(
  Payment(
    transaction: TransactionHash.parse('ab' * 32),
    hireId: HireId(1),
    payer: _client,
    payee: _wallet,
    amount: UsdcAmount.stroops(5000000),
  ),
  agentWallet: _wallet,
);

void main() {
  group('ClientReputation', () {
    test('a reject from submitted counts against the client', () {
      final reputation = ClientReputation.from([_funded().submit().reject()]);

      expect(reputation.rejectedAfterSubmit, 1);
      expect(reputation.completed, 0);
      expect(reputation.rejectRate, 1.0);
    });

    test('a reject from open or funded does not count', () {
      final reputation = ClientReputation.from([
        _open().reject(),
        _funded().reject(),
      ]);

      expect(reputation.rejectedAfterSubmit, 0);
      expect(reputation.rejectRate, isNull);
    });

    test('a completed job does not count against the client', () {
      final reputation = ClientReputation.from([_funded().submit().complete()]);

      expect(reputation.rejectedAfterSubmit, 0);
      expect(reputation.completed, 1);
      expect(reputation.rejectRate, 0.0);
    });

    test('a mixed history rates rejects over settled deliveries', () {
      final reputation = ClientReputation.from([
        _open(),
        _open().reject(),
        _funded(),
        _funded().reject(),
        _funded().expire(),
        _funded().submit(),
        _funded().submit().reject(),
        _funded().submit().complete(),
        _funded().submit().complete(),
        _funded().submit().complete(),
      ]);

      expect(reputation.rejectedAfterSubmit, 1);
      expect(reputation.completed, 3);
      expect(reputation.rejectRate, 0.25);
    });

    test('an empty history has no rate', () {
      final reputation = ClientReputation.from(const []);

      expect(reputation.completed, 0);
      expect(reputation.rejectedAfterSubmit, 0);
      expect(reputation.rejectRate, isNull);
    });
  });
}
