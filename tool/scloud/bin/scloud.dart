// Runs the Serverpod Cloud CLI with the package versions locked in this
// package's pubspec.lock (#478).
//
// `dart pub global activate serverpod_cloud_cli` resolves the CLI's
// dependencies fresh every time, so a new dependency release can stop the CLI
// from compiling with nothing changed here (ground_control_client 1.5.0 did on
// 2026-12-01). The CLI's entry point is in its `bin/`, which cannot be
// imported, so this starts it in an isolate that uses this package's own
// resolution. The working directory and the arguments are passed through
// unchanged, so `scloud` behaves as the upstream executable does.
import 'dart:isolate';

Future<void> main(List<String> args) async {
  final lib = await Isolate.resolvePackageUri(
    Uri.parse('package:serverpod_cloud_cli/'),
  );
  if (lib == null) {
    throw StateError(
      'serverpod_cloud_cli is not resolved. Run `dart pub get '
      '--enforce-lockfile` in tool/scloud first.',
    );
  }
  final exited = ReceivePort();
  final failed = ReceivePort();
  await Isolate.spawnUri(
    lib.resolve('../bin/serverpod_cloud_cli.dart'),
    args,
    null,
    packageConfig: await Isolate.packageConfig,
    onExit: exited.sendPort,
    onError: failed.sendPort,
  );
  failed.listen((error) {
    final [message, stack] = error as List;
    throw StateError('The Serverpod Cloud CLI failed: $message\n$stack');
  });
  await exited.first;
  failed.close();
}
