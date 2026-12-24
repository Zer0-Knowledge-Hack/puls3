// Serverpod Cloud pre-deploy script (see scloud.yaml and README "Deploy to
// Serverpod Cloud"). `scloud deploy` runs it on the deploying machine, in
// puls3_server/, before it uploads the project. It sets PULS3_APP_VERSION in
// the linked project to today's date and the current commit (ADR-0015), so
// health.check reports it. A non-zero exit stops the deploy.
import 'dart:io';

import 'deploy_sha.dart';

Future<void> main() async {
  final sha = await _git(['rev-parse', '--short', 'HEAD']);
  final changes = await _git(['status', '--porcelain', '--untracked-files=no']);
  final value = deployVersion(
    sha: sha,
    dirty: changes.trim().isNotEmpty,
    now: DateTime.now(),
  );

  stdout.writeln('Setting PULS3_APP_VERSION=$value');
  final result = await Process.run(
    'scloud',
    scloudSetVersionArguments(value),
    runInShell: Platform.isWindows,
  );
  stdout.write(result.stdout);
  stderr.write(result.stderr);
  exitCode = result.exitCode;
}

Future<String> _git(List<String> arguments) async {
  final result = await Process.run('git', arguments);
  if (result.exitCode != 0) {
    stderr.write(result.stderr);
    throw ProcessException('git', arguments, 'git failed', result.exitCode);
  }
  return result.stdout as String;
}
