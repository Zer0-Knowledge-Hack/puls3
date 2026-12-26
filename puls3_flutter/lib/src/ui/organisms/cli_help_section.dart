import 'package:flutter/material.dart';

import '../../theme/puls3_theme.dart';

/// "Connect the CLI or the MCP" in the wallet sheet (#469): what a session
/// is, what a key is, and which one each tool needs. Presentational: the
/// container opens the links.
class CliHelpSection extends StatelessWidget {
  const CliHelpSection({
    super.key,
    required this.onOpenCliQuickstart,
    required this.onOpenMcpSetup,
  });

  final VoidCallback onOpenCliQuickstart;
  final VoidCallback onOpenMcpSetup;

  static const _steps = [
    '1. A session lets a program act for this wallet in puls3 for 72 hours. '
        'It signs nothing. Copy one with the button above.',
    '2. A key (S…) signs transactions. puls3 never asks for it here: this '
        'app does not hold keys.',
    '3. The MCP server needs only a session, and nothing to read the '
        'catalog. The CLI needs a session to act for this wallet, and a key '
        'to deploy an agent.',
  ];

  @override
  Widget build(BuildContext context) {
    final style = Puls3Text.bodyMuted.copyWith(fontSize: 12, height: 1.4);
    return Material(
      type: MaterialType.transparency,
      child: ExpansionTile(
        key: const ValueKey('cli-help'),
        title: Text(
          'Connect the CLI or the MCP',
          style: Puls3Text.title.copyWith(fontSize: 14),
        ),
        tilePadding: EdgeInsets.zero,
        childrenPadding: const EdgeInsets.only(bottom: Puls3Spacing.sm),
        expandedCrossAxisAlignment: CrossAxisAlignment.start,
        shape: const Border(),
        children: [
          for (final step in _steps) ...[
            Text(step, style: style),
            const SizedBox(height: Puls3Spacing.xs),
          ],
          Wrap(
            children: [
              TextButton(
                key: const ValueKey('cli-help-quickstart'),
                onPressed: onOpenCliQuickstart,
                child: const Text('CLI quickstart'),
              ),
              TextButton(
                key: const ValueKey('cli-help-mcp'),
                onPressed: onOpenMcpSetup,
                child: const Text('MCP setup'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
