import 'dart:io';

import 'package:test/test.dart';

/// `stellar_dart` signs with private keys, so only the ledger adapter may use
/// it (ADR-0001 section 4, ADR-0003 decision 5, #533).
///
/// Covered: every `.dart` file under `puls3_server/lib/`, except the adapter,
/// `lib/src/ledger/`. Tests and `tool/` scripts are not covered: they act as
/// the wallets and sign with throwaway keys.
const _adapter = 'lib/src/ledger/';

/// An `import` or `export` directive that names the package, also in the
/// branches of a conditional import that spans several lines.
final _directive = RegExp(
  r'''^\s*(?:import|export)\s[^;]*['"]package:stellar_dart/''',
  multiLine: true,
);

/// The paths in [sources] (path to content, with `/`) that break the rule.
List<String> forbiddenStellarImports(Map<String, String> sources) => [
  for (final MapEntry(key: path, value: source) in sources.entries)
    if (!path.startsWith(_adapter) && _directive.hasMatch(source)) path,
]..sort();

void main() {
  test('only lib/src/ledger/ imports stellar_dart', () {
    final sources = {
      for (final file in Directory('lib').listSync(recursive: true))
        if (file is File && file.path.endsWith('.dart'))
          file.path.replaceAll(r'\', '/'): file.readAsStringSync(),
    };

    // The scan saw the adapter, so an empty result is not a wrong directory.
    expect(sources.keys, contains('${_adapter}stellar_envelope_codec.dart'));
    expect(
      forbiddenStellarImports(sources),
      isEmpty,
      reason:
          'Move the use of stellar_dart behind lib/src/ledger/ '
          '(CONTRIBUTING.md, Architecture)',
    );
  });

  test('a forbidden import or export is reported', () {
    const uri = 'package:stellar_dart/stellar_dart.dart';
    expect(
      forbiddenStellarImports({
        'lib/src/hire/a.dart': "import '$uri' as stellar;\n",
        'lib/src/hire/b.dart': 'export "$uri";\n',
        'lib/src/hire/c.dart':
            "import 'stub.dart'\n    if (dart.library.io) '$uri';\n",
        'lib/src/ledger/d.dart': "import '$uri' as stellar;\n",
        'lib/src/hire/e.dart': "// import '$uri';\nimport 'dart:io';\n",
        'lib/src/ledger_tools/f.dart': "import '$uri';\n",
      }),
      [
        'lib/src/hire/a.dart',
        'lib/src/hire/b.dart',
        'lib/src/hire/c.dart',
        'lib/src/ledger_tools/f.dart',
      ],
    );
  });
}
