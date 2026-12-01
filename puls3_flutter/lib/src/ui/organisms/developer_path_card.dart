import 'package:flutter/material.dart';

import '../../theme/puls3_theme.dart';
import '../molecules/command_snippet.dart';

/// A link shown under a developer path.
class DeveloperLink {
  const DeveloperLink({
    required this.label,
    required this.onTap,
    this.external = true,
    this.key,
  });

  final String label;
  final VoidCallback onTap;

  /// Opens outside the app (shows the north-east arrow).
  final bool external;
  final Key? key;
}

/// One way to build on puls3 (Studio, SDK, CLI): what it is, how to start
/// and where to read more. Presentational: actions come in as callbacks.
class DeveloperPathCard extends StatelessWidget {
  const DeveloperPathCard({
    super.key,
    required this.icon,
    required this.title,
    this.body,
    required this.links,
    required this.copyLabel,
    required this.onCopy,
    this.start,
    this.commands = const [],
  });

  final IconData icon;
  final String title;
  final String? body;

  /// A one-line start when there is no command to run.
  final String? start;

  /// Commands to run in order, each copyable.
  final List<String> commands;
  final List<DeveloperLink> links;
  final String copyLabel;
  final ValueChanged<String> onCopy;

  @override
  Widget build(BuildContext context) {
    final start = this.start;
    final body = this.body;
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
          if (start != null) Text(start, style: Puls3Text.body),
          for (final command in commands) ...[
            CommandSnippet(
              command: command,
              copyLabel: copyLabel,
              onCopy: () => onCopy(command),
            ),
            const SizedBox(height: Puls3Spacing.xs),
          ],
          const SizedBox(height: Puls3Spacing.xs),
          Wrap(
            spacing: Puls3Spacing.md,
            children: [
              for (final link in links)
                TextButton(
                  key: link.key,
                  onPressed: link.onTap,
                  style: TextButton.styleFrom(
                    foregroundColor: Puls3Colors.accent,
                    padding: EdgeInsets.zero,
                    minimumSize: const Size(0, 44),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Flexible(
                        child: Text(
                          link.label,
                          style: Puls3Text.caption.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      const SizedBox(width: 4),
                      Icon(
                        link.external
                            ? Icons.north_east_rounded
                            : Icons.arrow_forward_rounded,
                        size: 12,
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
