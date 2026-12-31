import 'package:puls3_server/src/generated/protocol.dart'
    show TestRunUsageRecord;
import 'package:puls3_server/src/runtime/run_usage.dart';
import 'package:puls3_server/src/studio/serverpod_test_run_usage_store.dart';
import 'package:test/test.dart';

import 'test_tools/serverpod_test_tools.dart';

void main() {
  withServerpod('Given the Serverpod TestRunUsageStore', (sessionBuilder, _) {
    test('stores the model and tokens, or that none were reported', () async {
      final session = sessionBuilder.build();
      final store = ServerpodTestRunUsageStore(session);
      final at = DateTime.utc(2026, 10, 14, 15);

      await store.record((
        draftId: 4,
        provider: 'anthropic',
        model: 'claude-haiku-5-5',
        usage: const RunUsage(inputTokens: 21, outputTokens: 6),
        at: at,
      ));
      await store.record((
        draftId: 5,
        provider: 'workers-ai',
        model: '@cf/meta/llama-3.3-70b-instruct-fp8-fast',
        usage: const RunUsage.unreported(),
        at: at,
      ));

      final rows = await TestRunUsageRecord.db.find(
        session,
        orderBy: (t) => t.id,
      );
      expect(
        [
          for (final r in rows)
            (
              r.draftId,
              r.modelProvider,
              r.modelId,
              r.inputTokens,
              r.outputTokens,
              r.createdAt,
            ),
        ],
        [
          (4, 'anthropic', 'claude-haiku-5-5', 21, 6, at),
          (
            5,
            'workers-ai',
            '@cf/meta/llama-3.3-70b-instruct-fp8-fast',
            null,
            null,
            at,
          ),
        ],
      );
    });
  });
}
