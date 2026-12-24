/// Helpers for `tool/set_deploy_sha.dart`, the Serverpod Cloud pre-deploy
/// script that records the deployed version in `PULS3_APP_VERSION`.
library;

/// The `PULS3_APP_VERSION` value, `YYYY.M.D+<short_sha>` (ADR-0015), for a
/// deploy at [now] of the commit [sha] (from `git rev-parse --short HEAD`).
/// The date is in UTC. A [dirty] working tree is uploaded as is but is not
/// that commit, so the value gets a `-dirty` suffix.
String deployVersion({
  required String sha,
  required bool dirty,
  required DateTime now,
}) {
  final trimmed = sha.trim();
  if (trimmed.isEmpty) {
    throw StateError('git rev-parse --short HEAD returned no commit');
  }
  final date = now.toUtc();
  final version = '${date.year}.${date.month}.${date.day}+$trimmed';
  return dirty ? '$version-dirty' : version;
}

/// The `scloud` arguments that set `PULS3_APP_VERSION` to [value] in the linked
/// project. `--non-interactive` makes it fail instead of prompting, for
/// example when the CLI is not logged in.
List<String> scloudSetVersionArguments(String value) => [
  '--non-interactive',
  'variable',
  'set',
  'PULS3_APP_VERSION',
  value,
];
