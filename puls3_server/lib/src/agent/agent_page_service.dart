import 'package:puls3_domain/puls3_domain.dart'
    show AgentId, AgentOwnerReader, AgentPageText;

import 'agent_page_store.dart';

/// How many changes one agent's page takes in 24 hours. Each one asks a
/// maintainer for a review.
const maxAgentPageChangesPerDay = 10;

/// The caller does not own the agent, or there is no such agent. It does not
/// say which.
final class AgentPageNotOwned implements Exception {
  const AgentPageNotOwned();

  @override
  String toString() => 'AgentPageNotOwned';
}

/// The page took [maxAgentPageChangesPerDay] changes in the last 24 hours.
final class AgentPageChangeLimitReached implements Exception {
  const AgentPageChangeLimitReached();

  @override
  String toString() => 'AgentPageChangeLimitReached';
}

/// The builder's side of an agent's marketplace page (ADR-0022 D2). Nothing
/// it stores is public: a maintainer approves a change first (D5, #638).
final class AgentPageService {
  AgentPageService({
    required AgentPageStore store,
    required AgentOwnerReader owners,
    DateTime Function()? clock,
  }) : _store = store,
       _owners = owners,
       _clock = clock ?? DateTime.now;

  final AgentPageStore _store;
  final AgentOwnerReader _owners;
  final DateTime Function() _clock;

  /// Saves [text] as the next change of the page of [agent] for [wallet], the
  /// wallet of the session. The same text again saves nothing and returns the
  /// change that is there.
  ///
  /// Throws [AgentPageNotOwned], [AgentPageChangeLimitReached] or, when
  /// another change was saved at the same time, [AgentPageRevisionConflict].
  /// A registry that cannot be read throws a `LedgerException`.
  Future<AgentPageRevision> save({
    required String wallet,
    required AgentId agent,
    required AgentPageText text,
  }) async {
    await _requireOwner(wallet, agent);
    final last = await _store.latest(agent.value);
    if (last != null && last.owner == wallet && last.text == text) return last;
    final now = _clock().toUtc();
    final recent = await _store.countSince(
      agent.value,
      now.subtract(const Duration(days: 1)),
    );
    if (recent >= maxAgentPageChangesPerDay) {
      throw const AgentPageChangeLimitReached();
    }
    final next = AgentPageRevision(
      registryAgentId: agent.value,
      revision: (last?.revision ?? 0) + 1,
      owner: wallet,
      text: text,
      createdAt: now,
    );
    await _store.insert(next);
    return next;
  }

  /// The last change [wallet] saved for [agent], or `null`. The text of a
  /// previous owner is not shown to the new one.
  Future<AgentPageRevision?> find({
    required String wallet,
    required AgentId agent,
  }) async {
    await _requireOwner(wallet, agent);
    final last = await _store.latest(agent.value);
    return last?.owner == wallet ? last : null;
  }

  /// Reads the owner on chain every time: an agent can change hands.
  Future<void> _requireOwner(String wallet, AgentId agent) async {
    final owner = await _owners.ownerOf(agent);
    if (owner?.value != wallet) throw const AgentPageNotOwned();
  }
}
