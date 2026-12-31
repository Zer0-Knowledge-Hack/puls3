import '../runtime/run_usage.dart';

/// The model and tokens of one Studio test run. No text.
typedef TestRunUsage = ({
  int draftId,
  String provider,
  String model,
  RunUsage usage,
  DateTime at,
});

/// Keeps one [TestRunUsage] per test run (#663).
abstract interface class TestRunUsageStore {
  /// Never throws: accounting does not fail a test run.
  Future<void> record(TestRunUsage run);
}

/// [TestRunUsageStore] in memory, for tests.
final class MemoryTestRunUsageStore implements TestRunUsageStore {
  final records = <TestRunUsage>[];

  @override
  Future<void> record(TestRunUsage run) async => records.add(run);
}
