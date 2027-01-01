import 'package:puls3_domain/puls3_domain.dart' show AgentPageText;

/// One saved change of an agent's marketplace page (ADR-0022). A change is
/// never edited: the next one is a new revision, so a review decides about an
/// exact text (D5).
final class AgentPageRevision {
  const AgentPageRevision({
    required this.registryAgentId,
    required this.revision,
    required this.owner,
    required this.text,
    required this.createdAt,
  });

  final int registryAgentId;

  /// From 1, one more for each change of the agent's page.
  final int revision;

  /// The wallet that owned the agent on chain when it saved this change.
  final String owner;
  final AgentPageText text;
  final DateTime createdAt;
}

/// Another change took the same revision first.
final class AgentPageRevisionConflict implements Exception {
  const AgentPageRevisionConflict();

  @override
  String toString() => 'AgentPageRevisionConflict';
}

/// Persistence for [AgentPageRevision], keyed by registry agent and revision.
abstract interface class AgentPageStore {
  /// Adds [revision], or throws [AgentPageRevisionConflict] when the agent
  /// already has that number.
  Future<void> insert(AgentPageRevision revision);

  /// The newest revision of the agent's page, or `null`. It is read as it was
  /// saved, even if it breaks a rule added later.
  Future<AgentPageRevision?> latest(int registryAgentId);

  /// How many revisions the agent's page got at [since] or later.
  Future<int> countSince(int registryAgentId, DateTime since);
}

/// In-memory [AgentPageStore] for tests.
final class MemoryAgentPageStore implements AgentPageStore {
  final _rows = <AgentPageRevision>[];

  @override
  Future<void> insert(AgentPageRevision revision) async {
    if (_of(
      revision.registryAgentId,
    ).any((row) => row.revision == revision.revision)) {
      throw const AgentPageRevisionConflict();
    }
    _rows.add(revision);
  }

  @override
  Future<AgentPageRevision?> latest(int registryAgentId) async {
    AgentPageRevision? best;
    for (final row in _of(registryAgentId)) {
      if (best == null || row.revision > best.revision) best = row;
    }
    return best;
  }

  @override
  Future<int> countSince(int registryAgentId, DateTime since) async => _of(
    registryAgentId,
  ).where((row) => !row.createdAt.isBefore(since)).length;

  Iterable<AgentPageRevision> _of(int registryAgentId) =>
      _rows.where((row) => row.registryAgentId == registryAgentId);
}
