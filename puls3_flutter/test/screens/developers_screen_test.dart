import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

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
      expect(find.text('MCP server setup'), findsOneWidget);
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
