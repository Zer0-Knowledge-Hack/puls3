import 'package:flutter/material.dart';

import '../../theme/puls3_theme.dart';
import '../atoms/skill_chip.dart';
import '../molecules/code_snippet.dart';
import '../molecules/developer_link_row.dart';

/// The MCP server path of the Developers page: what it is, its status, the
/// config to paste into a client and where to read more. Full width.
/// Presentational: text, snippet and actions come in through the constructor.
class DeveloperMcpCard extends StatelessWidget {
  const DeveloperMcpCard({
    super.key,
    required this.icon,
    required this.title,
    required this.chipLabel,
    required this.body,
    this.note,
    required this.config,
    required this.caption,
    required this.copyLabel,
    required this.onCopy,
    required this.links,
  });

  final IconData icon;
  final String title;

  /// The status chip beside the title, e.g. "Experimental 0.x".
  final String chipLabel;
  final String body;

  /// A line above the config, such as the network it uses.
  final String? note;

  /// The config block the copy button copies.
  final String config;

  /// Which file each client reads the block from.
  final String caption;
  final String copyLabel;
  final VoidCallback onCopy;
  final List<DeveloperLink> links;

  @override
  Widget build(BuildContext context) {
    final note = this.note;
    return Container(
      decoration: const BoxDecoration(
        color: Puls3Colors.surface,
        borderRadius: Puls3Radius.mdAll,
        border: Border.fromBorderSide(BorderSide(color: Puls3Colors.hairline)),
      ),
      padding: const EdgeInsets.all(Puls3Spacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: Puls3Colors.accent),
          const SizedBox(height: Puls3Spacing.sm),
          // The chip wraps under the title on a narrow screen.
          Wrap(
            spacing: Puls3Spacing.sm,
            runSpacing: Puls3Spacing.xs,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Semantics(header: true, child: Text(title, style: Puls3Text.h3)),
              SkillChip(label: chipLabel),
            ],
          ),
          const SizedBox(height: Puls3Spacing.xs),
          Text(body, style: Puls3Text.bodyMuted),
          const SizedBox(height: Puls3Spacing.md),
          if (note != null) ...[
            Text(note, style: Puls3Text.caption),
            const SizedBox(height: Puls3Spacing.xs),
          ],
          CodeSnippet(
            code: config,
            copyLabel: copyLabel,
            onCopy: onCopy,
            copyKey: const Key('developers-mcp-copy'),
          ),
          const SizedBox(height: Puls3Spacing.xs),
          Text(caption, style: Puls3Text.caption),
          const SizedBox(height: Puls3Spacing.xs),
          DeveloperLinkRow(links: links),
        ],
      ),
    );
  }
}
