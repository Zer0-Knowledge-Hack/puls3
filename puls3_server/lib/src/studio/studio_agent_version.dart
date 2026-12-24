import 'dart:convert';

/// One published snapshot of a Studio agent.
///
/// A hire keeps the version it paid for. A later deploy adds the next row
/// and does not replace this one. The prompt stays in [manifestJson].
final class AgentVersion {
  const AgentVersion({
    required this.registryAgentId,
    required this.version,
    required this.owner,
    required this.manifestJson,
    this.manifestSalt,
    required this.updatedAt,
  });

  final int registryAgentId;
  final int version;
  final String owner;
  final String manifestJson;

  /// 64-character lowercase hex of the 32-byte salt hashed with the canonical
  /// manifest into `puls3.manifestHash`. Never sent on-chain or publicly.
  final String? manifestSalt;
  final DateTime updatedAt;
}

/// Persistence for [AgentVersion], keyed by registry agent and version.
abstract interface class AgentVersionStore {
  Future<void> save(AgentVersion version);

  Future<AgentVersion?> find(int registryAgentId, int version);

  /// The highest stored version of [registryAgentId], or null.
  Future<AgentVersion?> latest(int registryAgentId);
}

/// Process-local [AgentVersionStore].
final class MemoryAgentVersionStore implements AgentVersionStore {
  final _rows = <String, AgentVersion>{};

  @override
  Future<void> save(AgentVersion version) async {
    _rows['${version.registryAgentId}:${version.version}'] = version;
  }

  @override
  Future<AgentVersion?> find(int registryAgentId, int version) async =>
      _rows['$registryAgentId:$version'];

  @override
  Future<AgentVersion?> latest(int registryAgentId) async {
    AgentVersion? best;
    for (final row in _rows.values) {
      if (row.registryAgentId != registryAgentId) continue;
      if (best == null || row.version > best.version) best = row;
    }
    return best;
  }
}

/// The pending version carried on a deploy row while `set_metadata` is
/// in flight. Null when [raw] is a wallet-auth draft or empty.
final class VersionUpdate {
  const VersionUpdate({
    required this.version,
    required this.manifestJson,
    this.manifestSalt,
    this.onChain,
  });

  final int version;
  final String manifestJson;
  final String? manifestSalt;

  /// Preimage of the last `puls3.manifestHash` of a version update that was
  /// confirmed on chain. Kept until a newer hash confirms.
  final HashPreimage? onChain;
}

/// A manifest and the salt that was hashed with it.
typedef HashPreimage = ({String manifestJson, String manifestSalt});

VersionUpdate? versionUpdateOf(String? raw) {
  if (raw == null || raw.isEmpty) return null;
  final Object? decoded;
  try {
    decoded = jsonDecode(raw);
  } on FormatException {
    return null;
  }
  if (decoded is! Map) return null;
  final version = decoded['versionUpdate'];
  final manifestJson = decoded['manifestJson'];
  final manifestSalt = decoded['manifestSalt'];
  if (version is! int || manifestJson is! String || manifestJson.isEmpty) {
    return null;
  }
  if (manifestSalt != null && manifestSalt is! String) return null;
  return VersionUpdate(
    version: version,
    manifestJson: manifestJson,
    manifestSalt: manifestSalt,
    onChain: _preimageOf(decoded['onChain']),
  );
}

HashPreimage? _preimageOf(Object? raw) {
  if (raw is! Map) return null;
  final manifestJson = raw['manifestJson'];
  final manifestSalt = raw['manifestSalt'];
  if (manifestJson is! String || manifestSalt is! String) return null;
  return (manifestJson: manifestJson, manifestSalt: manifestSalt);
}

String versionUpdateJson({
  required int version,
  required String manifestJson,
  String? manifestSalt,
  HashPreimage? onChain,
}) => jsonEncode({
  'versionUpdate': version,
  'manifestJson': manifestJson,
  'manifestSalt': ?manifestSalt,
  if (onChain != null)
    'onChain': {
      'manifestJson': onChain.manifestJson,
      'manifestSalt': onChain.manifestSalt,
    },
});
