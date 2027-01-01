import 'package:puls3_domain/puls3_domain.dart' show AgentPageText;
import 'package:serverpod/serverpod.dart';

import '../generated/protocol.dart';
import 'agent_page_store.dart';

/// PostgreSQL unique-violation SQLSTATE.
const _uniqueViolation = '23505';

/// PostgreSQL-backed [AgentPageStore].
final class ServerpodAgentPageStore implements AgentPageStore {
  ServerpodAgentPageStore(this.session);

  final Session session;

  @override
  Future<void> insert(AgentPageRevision revision) async {
    final text = revision.text;
    try {
      await AgentPageRevisionRecord.db.insertRow(
        session,
        AgentPageRevisionRecord(
          registryAgentId: revision.registryAgentId,
          revision: revision.revision,
          owner: revision.owner,
          longDescription: text.longDescription,
          exampleInput: text.exampleInput,
          exampleOutput: text.exampleOutput,
          authorName: text.authorName,
          createdAt: revision.createdAt.toUtc(),
        ),
      );
    } on DatabaseQueryException catch (e) {
      if (e.code == _uniqueViolation) throw const AgentPageRevisionConflict();
      rethrow;
    }
  }

  @override
  Future<AgentPageRevision?> latest(int registryAgentId) async {
    final row = await AgentPageRevisionRecord.db.findFirstRow(
      session,
      where: (t) => t.registryAgentId.equals(registryAgentId),
      orderBy: (t) => t.revision.desc(),
    );
    if (row == null) return null;
    return AgentPageRevision(
      registryAgentId: row.registryAgentId,
      revision: row.revision,
      owner: row.owner,
      // Not checked again: a rule added later must not hide a saved page.
      text: AgentPageText.stored(
        longDescription: row.longDescription,
        exampleInput: row.exampleInput,
        exampleOutput: row.exampleOutput,
        authorName: row.authorName,
      ),
      createdAt: row.createdAt,
    );
  }

  @override
  Future<int> countSince(int registryAgentId, DateTime since) =>
      AgentPageRevisionRecord.db.count(
        session,
        where: (t) =>
            t.registryAgentId.equals(registryAgentId) &
            (t.createdAt >= since.toUtc()),
      );
}
