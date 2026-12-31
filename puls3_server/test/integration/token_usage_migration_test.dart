import 'dart:io';

import 'package:serverpod/serverpod.dart' show Session;
import 'package:test/test.dart';

import 'test_tools/serverpod_test_tools.dart';

const _previous = 'migrations/20261226215402607-tool-spend/definition.sql';

/// The statements of [sql], without comments, the transaction and the
/// version bookkeeping.
Iterable<String> _statements(String sql) => sql
    .split('\n')
    .where((line) => !line.startsWith('--'))
    .join('\n')
    .split(';')
    .map((s) => s.trim())
    .where(
      (s) =>
          s.isNotEmpty &&
          s != 'BEGIN' &&
          s != 'COMMIT' &&
          !s.startsWith('INSERT INTO "serverpod_migrations"'),
    );

Future<void> _run(Session session, Iterable<String> statements) async {
  for (final statement in statements) {
    await session.db.unsafeExecute(statement);
  }
}

void main() {
  withServerpod('Given the token usage migration', (sessionBuilder, _) {
    test('keeps existing runs, with no usage, and adds the test run '
        'table', () async {
      final session = sessionBuilder.build();
      final migration = Directory('migrations')
          .listSync()
          .whereType<Directory>()
          .singleWhere((d) => d.path.endsWith('-token-usage'));
      // An isolated schema with the table as it was; the test rolls back.
      await _run(session, [
        'CREATE SCHEMA token_usage_migration',
        'SET LOCAL search_path TO token_usage_migration',
        ..._statements(File(_previous).readAsStringSync()).where(
          (s) =>
              s.startsWith('CREATE TABLE "hire_run" ') ||
              s.contains(' ON "hire_run" '),
        ),
        'INSERT INTO "hire_run" ("hireId", "state", "queuedAt", "attempts") '
            "VALUES (1, 'succeeded', '2026-10-01', 0)",
      ]);

      await _run(
        session,
        _statements(File('${migration.path}/migration.sql').readAsStringSync()),
      );

      final runs = await session.db.unsafeQuery(
        'SELECT "state", "modelProvider", "modelId", "inputTokens", '
        '"outputTokens" FROM "hire_run"',
      );
      expect(runs.single.toList(), ['succeeded', null, null, null, null]);
      await _run(session, [
        'INSERT INTO "test_run_usage" ("draftId", "modelProvider", "modelId", '
            '"createdAt") VALUES (1, \'anthropic\', \'m\', now())',
      ]);
    });
  });
}
