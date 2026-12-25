/// Reads a comma-separated list of registry ids from [raw], for the setting
/// named [variable].
///
/// Whitespace around entries is tolerated and empty entries are ignored. A
/// malformed entry is an [ArgumentError] that names only that entry and
/// [variable], so a typo fails loudly instead of silently dropping an id.
Set<int> parseRegistryIdList(String raw, String variable) {
  final ids = <int>{};
  for (final entry in raw.split(',')) {
    final token = entry.trim();
    if (token.isEmpty) continue;
    // Digits only: int.tryParse would also accept "+3" and "-0".
    final id = RegExp(r'^\d+$').hasMatch(token) ? int.tryParse(token) : null;
    if (id == null) {
      throw ArgumentError.value(
        token,
        variable,
        'must be comma-separated non-negative registry ids',
      );
    }
    ids.add(id);
  }
  return ids;
}
