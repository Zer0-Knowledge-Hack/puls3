import 'package:puls3_server/src/health/app_version.dart';
import 'package:test/test.dart';

import '../../../tool/deploy_sha.dart';

void main() {
  final now = DateTime.utc(2026, 1, 5, 23, 59);

  group('deployVersion', () {
    test('is the UTC date without leading zeros and the short sha', () {
      expect(
        deployVersion(sha: '63fbad2\n', dirty: false, now: now),
        '2026.1.5+63fbad2',
      );
      expect(
        deployVersion(sha: '63fbad2', dirty: false, now: now.toLocal()),
        '2026.1.5+63fbad2',
      );
    });

    test('marks a dirty tree with -dirty', () {
      expect(
        deployVersion(sha: '63fbad2', dirty: true, now: now),
        '2026.1.5+63fbad2-dirty',
      );
    });

    test('rejects an empty sha', () {
      expect(
        () => deployVersion(sha: ' \n', dirty: false, now: now),
        throwsStateError,
      );
    });

    test('is the version health.check reports', () {
      for (final dirty in [false, true]) {
        final value = deployVersion(sha: '63fbad2', dirty: dirty, now: now);
        expect(appVersionFromEnvironment({appVersionName: value}), value);
      }
    });
  });

  test('scloudSetVersionArguments sets PULS3_APP_VERSION, no prompt', () {
    expect(scloudSetVersionArguments('2026.1.5+63fbad2'), [
      '--non-interactive',
      'variable',
      'set',
      'PULS3_APP_VERSION',
      '2026.1.5+63fbad2',
    ]);
  });
}
