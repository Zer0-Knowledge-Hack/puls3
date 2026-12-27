import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:puls3_flutter/src/domain/project_links.dart';

import '../helpers.dart';

void main() {
  group('/developers', () {
    testWidgets('shows the three paths with their install commands', (
      tester,
    ) async {
      await pumpApp(tester, location: '/developers');

      expect(
        find.text('Build on puls3 without training: pick a path.'),
        findsOneWidget,
      );
      expect(find.text('Agent Studio (web)'), findsOneWidget);
      expect(find.text('SDK (npm)'), findsOneWidget);
      expect(find.text('CLI'), findsOneWidget);
      expect(find.text('npm install @puls3_org/sdk'), findsOneWidget);
      expect(find.text('npm install -g @puls3_org/cli'), findsOneWidget);
      expect(
        find.text('puls3 keys create --testnet --name my-key'),
        findsOneWidget,
      );
      expect(find.text('MCP server'), findsOneWidget);
      expect(find.text('All documentation on GitHub'), findsOneWidget);
      expect(find.text('Evidence on testnet'), findsOneWidget);
    });

    testWidgets('opens without a wallet and links to the Studio', (
      tester,
    ) async {
      await pumpApp(tester, location: '/developers');

      final open = find.byKey(const Key('developers-open-studio'));
      await tester.ensureVisible(open);
      await tester.tap(open);
      await advance(tester, const Duration(milliseconds: 400));
      expect(find.text('Agent Studio'), findsOneWidget);
    });

    testWidgets('fits a 320 px phone', (tester) async {
      await pumpApp(
        tester,
        location: '/developers',
        size: const Size(320, 568),
      );
      await advance(tester, const Duration(milliseconds: 300));
      expect(tester.takeException(), isNull);
      expect(find.text('npm install -g @puls3_org/cli'), findsOneWidget);
    });
  });

  group('SDK sample and MCP card', () {
    late List<String> clipboard;
    late List<String> launched;
    const launcher = MethodChannel('plugins.flutter.io/url_launcher');

    setUp(() {
      clipboard = [];
      launched = [];
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
        if (call.method == 'Clipboard.setData') {
          clipboard.add((call.arguments as Map)['text'] as String);
        }
        return null;
      });
      messenger.setMockMethodCallHandler(launcher, (call) async {
        if (call.method == 'launch') {
          launched.add((call.arguments as Map)['url'] as String);
        }
        return true;
      });
    });
    tearDown(() {
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(SystemChannels.platform, null);
      messenger.setMockMethodCallHandler(launcher, null);
    });

    for (final size in [const Size(1440, 1400), const Size(390, 844)]) {
      testWidgets('English at ${size.width.toInt()} px', (tester) async {
        await pumpApp(tester, location: '/developers', size: size);
        await advance(tester, const Duration(milliseconds: 300));
        expect(tester.takeException(), isNull);

        expect(find.byKey(const Key('developers-mcp')), findsOneWidget);
        expect(find.text('Experimental 0.x'), findsOneWidget);
        expect(
          find.textContaining('It cannot sign or send transactions'),
          findsOneWidget,
        );
        expect(find.text(mcpConfigSnippet), findsOneWidget);
        expect(find.text(sdkCatalogSample), findsOneWidget);
        expect(find.textContaining('.cursor/mcp.json'), findsOneWidget);
        expect(
          find.textContaining('claude_desktop_config.json'),
          findsOneWidget,
        );
        expect(find.text('SDK quickstart'), findsOneWidget);
        expect(find.text('Full setup guide'), findsOneWidget);
        expect(find.text('Tools'), findsOneWidget);
        // The MCP link left "More resources"; its other links stay.
        expect(find.text('MCP server setup'), findsNothing);
        expect(find.text('All documentation on GitHub'), findsOneWidget);
        expect(find.text('Evidence on testnet'), findsOneWidget);
      });
    }

    testWidgets('Spanish', (tester) async {
      await pumpApp(
        tester,
        location: '/developers',
        size: const Size(1440, 1400),
        locale: const Locale('es'),
      );
      await advance(tester, const Duration(milliseconds: 300));
      expect(find.text('Experimental 0.x'), findsOneWidget);
      expect(
        find.textContaining('No puede firmar ni enviar transacciones'),
        findsOneWidget,
      );
      expect(find.text('Inicio rápido del SDK'), findsOneWidget);
      expect(find.text('Guía de configuración completa'), findsOneWidget);
      expect(find.text('Herramientas'), findsOneWidget);
      expect(find.text('Configurar el servidor MCP'), findsNothing);
    });

    testWidgets('the copy buttons copy exactly the shown text', (
      tester,
    ) async {
      await pumpApp(
        tester,
        location: '/developers',
        size: const Size(1440, 1400),
      );
      for (final key in ['developers-sdk-sample-copy', 'developers-mcp-copy']) {
        final button = find.byKey(Key(key));
        await tester.ensureVisible(button);
        await tester.tap(button);
        await tester.pump();
      }
      expect(clipboard, [sdkCatalogSample, mcpConfigSnippet]);
      expect(find.text('Command copied'), findsOneWidget);
    });

    testWidgets('every published doc link opens the docs site', (tester) async {
      await pumpApp(
        tester,
        location: '/developers',
        size: const Size(1440, 1400),
      );
      const expected = [
        ('Builder guide', 'https://puls3-docs.pages.dev/studio/builder-guide'),
        ('SDK quickstart', 'https://puls3-docs.pages.dev/sdk/quickstart'),
        ('Quickstart', 'https://puls3-docs.pages.dev/cli/quickstart'),
        ('Command reference', 'https://puls3-docs.pages.dev/cli/reference'),
        ('Full setup guide', 'https://puls3-docs.pages.dev/mcp/setup'),
        ('Tools', 'https://puls3-docs.pages.dev/mcp/setup#tools'),
      ];
      for (final (label, _) in expected) {
        final link = find.text(label);
        await tester.ensureVisible(link);
        await tester.tap(link);
        await tester.pump();
      }
      expect(launched, [for (final (_, url) in expected) url]);
      for (final url in launched) {
        expect(url, startsWith(docsSiteUrl));
        expect(url, isNot(contains('github.com')));
        expect(url, isNot(contains('blob/main')));
      }
      expect(mcpSetupUrl, 'https://puls3-docs.pages.dev/mcp/setup');
      expect(mcpToolsUrl, 'https://puls3-docs.pages.dev/mcp/setup#tools');
    });

    testWidgets('the docs site link opens the published site', (tester) async {
      await pumpApp(
        tester,
        location: '/developers',
        size: const Size(1440, 1400),
      );
      final link = find.text('Documentation site');
      await tester.ensureVisible(link);
      await tester.tap(link);
      await tester.pump();
      expect(launched, ['https://puls3-docs.pages.dev/']);
    });

    test('the snippets hold no secret and use placeholder paths', () {
      for (final text in [mcpConfigSnippet, sdkCatalogSample]) {
        expect(text, isNot(contains('PULS3_REFRESH_TOKEN')));
        expect(text, isNot(contains('PULS3_SECRET_KEY')));
        expect(text, isNot(matches(RegExp(r'S[A-Z2-7]{55}'))));
      }
      expect(mcpConfigSnippet, contains('"command": "/path/to/node"'));
      expect(
        mcpConfigSnippet,
        contains('/path/to/puls3/puls3_mcp_ts/dist/bin/puls3-mcp.js'),
      );
    });
  });

  testWidgets('the top navigation leads to /developers', (tester) async {
    await pumpApp(tester, location: '/market');

    await tester.tap(find.text('Developers'));
    await advance(tester, const Duration(milliseconds: 400));
    expect(find.text('npm install @puls3_org/sdk'), findsOneWidget);
  });

  testWidgets('the phone bottom bar leads to /developers', (tester) async {
    await pumpApp(tester, location: '/market', size: const Size(390, 844));

    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('Developers'),
      ),
    );
    await advance(tester, const Duration(milliseconds: 400));
    expect(find.text('npm install @puls3_org/sdk'), findsOneWidget);
  });

  testWidgets('the footer Docs link leads to /developers', (tester) async {
    await pumpApp(tester, location: '/market');

    final docs = find.byKey(const Key('footer-docs'));
    await tester.ensureVisible(docs);
    await tester.tap(docs);
    await advance(tester, const Duration(milliseconds: 400));
    expect(find.text('npm install @puls3_org/sdk'), findsOneWidget);
  });
}
