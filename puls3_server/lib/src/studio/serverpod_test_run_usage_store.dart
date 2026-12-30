import 'package:serverpod/serverpod.dart';

import '../generated/protocol.dart';
import 'test_run_usage_store.dart';

/// PostgreSQL-backed [TestRunUsageStore].
final class ServerpodTestRunUsageStore implements TestRunUsageStore {
  ServerpodTestRunUsageStore(this.session);

  final Session session;

  @override
  Future<void> record(TestRunUsage run) async {
    try {
      await TestRunUsageRecord.db.insertRow(
        session,
        TestRunUsageRecord(
          draftId: run.draftId,
          modelProvider: run.provider,
          modelId: run.model,
          inputTokens: run.usage.inputTokens,
          outputTokens: run.usage.outputTokens,
          createdAt: run.at.toUtc(),
        ),
      );
    } on Object catch (e) {
      // Only the type: a database error can carry SQL and row values.
      session.log(
        'Test run usage not stored: ${e.runtimeType}',
        level: LogLevel.error,
      );
    }
  }
}
