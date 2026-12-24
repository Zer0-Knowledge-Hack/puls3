import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:puls3_flutter/src/ui/atoms/skill_chip.dart';
import 'package:puls3_flutter/src/ui/organisms/developer_mcp_card.dart';
import 'package:puls3_flutter/src/ui/organisms/developer_path_card.dart';

import '../helpers.dart';

const _config = '{\n  "mcpServers": {}\n}';

Widget _card({VoidCallback? onCopy, void Function(String)? onLink}) {
  return localizedTestApp(
    home: Scaffold(
      body: SingleChildScrollView(
        child: DeveloperMcpCard(
          icon: Icons.hub_outlined,
          title: 'MCP server',
          chipLabel: 'Experimental 0.x',
          body: 'It cannot sign or send transactions.',
          config: _config,
          caption: 'Cursor: .cursor/mcp.json',
          copyLabel: 'Copy code',
          onCopy: onCopy ?? () {},
          links: [
            DeveloperLink(
              label: 'Full setup guide',
              onTap: () => onLink?.call('guide'),
            ),
            DeveloperLink(label: 'Tools', onTap: () => onLink?.call('tools')),
          ],
        ),
      ),
    ),
  );
}

void main() {
  for (final width in [1000.0, 320.0]) {
    testWidgets('shows its content at $width px', (tester) async {
      tester.view.physicalSize = Size(width, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(_card());

      expect(tester.takeException(), isNull);
      expect(find.text('MCP server'), findsOneWidget);
      final chip = tester.widget<SkillChip>(find.byType(SkillChip));
      expect(chip.label, 'Experimental 0.x');
      expect(chip.selected, isFalse);
      expect(chip.onTap, isNull);
      expect(find.text('It cannot sign or send transactions.'), findsOneWidget);
      expect(find.text(_config), findsOneWidget);
      expect(find.text('Cursor: .cursor/mcp.json'), findsOneWidget);
    });
  }

  testWidgets('copy and links go through its callbacks', (tester) async {
    var copied = 0;
    final links = <String>[];
    await tester.pumpWidget(_card(onCopy: () => copied++, onLink: links.add));

    await tester.tap(find.byKey(const Key('developers-mcp-copy')));
    await tester.tap(find.text('Full setup guide'));
    await tester.tap(find.text('Tools'));
    expect(copied, 1);
    expect(links, ['guide', 'tools']);
  });
}
