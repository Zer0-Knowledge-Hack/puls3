import 'dart:io';

import 'package:serverpod/serverpod.dart';

import '../generated/protocol.dart';
import '../ledger/stellar_config.dart';
import 'app_version.dart';

/// Reports whether the backend is reachable, which app version it runs and
/// which Stellar network it works on.
class HealthEndpoint extends Endpoint {
  /// The running version: `YYYY.M.D+<short_sha>` on a deployed server, the
  /// package version on a local run (see [appVersionFromEnvironment]).
  static final appVersion = appVersionFromEnvironment(Platform.environment);

  /// The network every transaction of this server is for
  /// (`PULS3_STELLAR_NETWORK_PASSPHRASE`, testnet by default).
  static final networkPassphrase = StellarConfig.fromEnvironment(
    Platform.environment,
  ).networkPassphrase;

  /// Returns basic health information without requiring authentication.
  Future<BackendHealth> check(Session session) async {
    return BackendHealth(
      version: appVersion,
      networkPassphrase: networkPassphrase,
    );
  }
}
