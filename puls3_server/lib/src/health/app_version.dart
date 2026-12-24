/// The server package version, reported by a local run. A unit test keeps it
/// equal to the `version` in `pubspec.yaml`.
const packageVersion = '1.0.0';

/// The variable that carries the version of a deployed build.
const appVersionName = 'PULS3_APP_VERSION';

/// `YYYY.M.D+<short_sha>` without leading zeros (ADR-0015, decision 1), with
/// an optional `-dirty` for a build with uncommitted changes.
final _calVer = RegExp(
  r'^[1-9]\d{3}\.([1-9]|1[0-2])\.([1-9]|[12]\d|3[01])'
  r'\+[0-9a-f]{7,40}(-dirty)?$',
);

/// The version `health.check` reports, built from [env] (normally
/// `Platform.environment`).
///
/// It is the CalVer version in `PULS3_APP_VERSION`, set when the server is
/// built or deployed (for example `2026.12.23+63fbad2`). Without it, or with
/// `unknown` (an image built without `APP_VERSION`), it is [packageVersion].
/// Any other value throws an [ArgumentError].
String appVersionFromEnvironment(Map<String, String> env) {
  final version = env[appVersionName];
  if (version == null || version.isEmpty || version == 'unknown') {
    return packageVersion;
  }
  // `$` also matches before a final line break, so compare the whole match.
  if (_calVer.stringMatch(version) != version) {
    throw ArgumentError.value(
      version,
      appVersionName,
      'must be YYYY.M.D+<short_sha>, without leading zeros',
    );
  }
  return version;
}
