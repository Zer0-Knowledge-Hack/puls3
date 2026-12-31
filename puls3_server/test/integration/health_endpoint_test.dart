import 'dart:io';

import 'package:test/test.dart';

import 'package:puls3_server/src/health/health_endpoint.dart';
import 'package:puls3_server/src/ledger/stellar_config.dart';
import 'test_tools/serverpod_test_tools.dart';

void main() {
  withServerpod('Given Health endpoint', (sessionBuilder, endpoints) {
    test('when checking health then it returns the app version', () async {
      final health = await endpoints.health.check(sessionBuilder);

      expect(health.version, HealthEndpoint.appVersion);
    });

    test(
      'when checking health then it states the network the server works on (#620)',
      () async {
        final health = await endpoints.health.check(sessionBuilder);

        expect(
          health.networkPassphrase,
          StellarConfig.fromEnvironment(Platform.environment).networkPassphrase,
        );
        expect(health.networkPassphrase, isNotEmpty);
      },
    );
  });
}
