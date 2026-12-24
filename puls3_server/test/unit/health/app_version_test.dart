import 'dart:io';

import 'package:puls3_server/src/health/app_version.dart';
import 'package:test/test.dart';

void main() {
  group('appVersionFromEnvironment', () {
    test('is the package version when PULS3_APP_VERSION is not set', () {
      expect(appVersionFromEnvironment(const {}), packageVersion);
      // `unknown` is the Dockerfile default, for an image built locally.
      for (final value in ['', 'unknown']) {
        expect(
          appVersionFromEnvironment({'PULS3_APP_VERSION': value}),
          packageVersion,
          reason: value,
        );
      }
    });

    test('is the CalVer version of the build', () {
      for (final value in [
        '2026.12.23+63fbad2',
        '2026.1.5+63fbad2',
        '2026.12.23+63fbad2-dirty',
        '2026.12.23+63fbad2c11cca1661abd75b2f10cccf9bb8ccb92',
      ]) {
        expect(appVersionFromEnvironment({'PULS3_APP_VERSION': value}), value);
      }
    });

    test('rejects a value that is not CalVer with a commit', () {
      for (final value in [
        '1.0.0+63fbad2',
        '2026.12.23',
        '2026.12.23+',
        '2026.01.05+63fbad2',
        '2026.13.1+63fbad2',
        '2026.12.32+63fbad2',
        '2026.12.23+feat/31',
        ' 2026.12.23+63fbad2',
        '2026.12.23+63fbad2\n',
      ]) {
        expect(
          () => appVersionFromEnvironment({'PULS3_APP_VERSION': value}),
          throwsArgumentError,
          reason: value,
        );
      }
    });
  });

  test('packageVersion equals the version in pubspec.yaml', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    final match = RegExp(
      r'^version:\s*(\S+)\s*$',
      multiLine: true,
    ).firstMatch(pubspec);

    expect(match, isNotNull);
    expect(packageVersion, match!.group(1));
  });
}
