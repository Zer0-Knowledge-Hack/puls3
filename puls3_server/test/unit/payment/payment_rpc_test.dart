import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:puls3_server/src/payment/x402/payment_rpc.dart';
import 'package:test/test.dart';

void main() {
  test('a Soroban RPC that does not answer in time fails the call', () async {
    final rpc = HttpPaymentRpc(
      Uri.parse('https://rpc.test'),
      timeout: const Duration(milliseconds: 50),
      client: MockClient((request) async {
        await Future<void>.delayed(const Duration(seconds: 2));
        return http.Response('{"result":{"sequence":1}}', 200);
      }),
    );

    await expectLater(
      rpc.latestLedger(),
      throwsA(
        isA<SimulationFailed>().having(
          (e) => e.message,
          'message',
          contains('getLatestLedger timed out'),
        ),
      ),
    );
  });
}
