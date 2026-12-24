@Tags(['live'])
library;

import 'package:http/http.dart' as http;
import 'package:puls3_server/src/ledger/stellar_config.dart';
import 'package:puls3_server/src/payment/listed_integrations.dart';
import 'package:puls3_server/src/payment/listing_check.dart';
import 'package:test/test.dart';

/// The curated check of ADR-0006 D8 against TIA's real testnet API. Nothing
/// is paid: it reads each operation's 402 and the free mock. It reaches the
/// network, so the `live` tag skips it unless run with
/// `dart test -t live --run-skipped`.
void main() {
  test(
    'TIA testnet still matches its listing',
    () async {
      final client = http.Client();
      addTearDown(client.close);
      final problems = await checkListing(
        tiaTestnet,
        usdcSac: StellarConfig.testnet.usdcSac.value,
        client: client,
        timeout: const Duration(seconds: 60),
      );
      expect(problems, isEmpty, reason: '$problems');
    },
    timeout: const Timeout(Duration(minutes: 5)),
  );
}
