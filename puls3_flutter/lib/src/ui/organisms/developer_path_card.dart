import 'package:flutter/material.dart';

import '../../theme/puls3_theme.dart';
import '../molecules/code_snippet.dart';
import '../molecules/command_snippet.dart';
import '../molecules/developer_link_row.dart';

export '../molecules/developer_link_row.dart' show DeveloperLink;

/// One way to build on puls3 (Studio, SDK, CLI): what it is, how to start
/// and where to read more. Presentational: actions come in as callbacks.
class DeveloperPathCard extends StatelessWidget {
  const DeveloperPathCard({
    super.key,
    required this.icon,
    required this.title,
    this.body,
    this.note,
    required this.links,
    required this.copyLabel,
    required this.onCopy,
    this.start,
    this.commands = const [],
    this.sample,
    this.sampleCopyKey,
  });

  final IconData icon;
  final String title;
  final String? body;

  /// A line above the commands, such as the network they use.
  final String? note;

  /// A one-line start when there is no command to run.
  final String? start;

  /// Commands to run in order, each copyable.
  final List<String> commands;

  /// A multi-line code sample after the commands, copyable.
  final String? sample;

  /// Key of the sample's copy button, for tests.
  final Key? sampleCopyKey;
  final List<DeveloperLink> links;
  final String copyLabel;
  final ValueChanged<String> onCopy;

  @override
  Widget build(BuildContext context) {
    final start = this.start;
    final body = this.body;
    final note = this.note;
    final sample = this.sample;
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
          Semantics(header: true, child: Text(title, style: Puls3Text.h3)),
          const SizedBox(height: Puls3Spacing.xs),
          if (body != null) Text(body, style: Puls3Text.bodyMuted),
          const SizedBox(height: Puls3Spacing.md),
          if (note != null) ...[
            Text(note, style: Puls3Text.caption),
            const SizedBox(height: Puls3Spacing.xs),
          ],
          if (start != null) Text(start, style: Puls3Text.body),
          for (final command in commands) ...[
            CommandSnippet(
              command: command,
              copyLabel: copyLabel,
              onCopy: () => onCopy(command),
            ),
            const SizedBox(height: Puls3Spacing.xs),
          ],
          if (sample != null) ...[
            CodeSnippet(
              code: sample,
              copyLabel: copyLabel,
              onCopy: () => onCopy(sample),
              copyKey: sampleCopyKey,
            ),
            const SizedBox(height: Puls3Spacing.xs),
          ],
          const SizedBox(height: Puls3Spacing.xs),
          DeveloperLinkRow(links: links),
        ],
      ),
    );
  }
}
