import 'package:flutter/material.dart';

import '../../theme/puls3_theme.dart';

/// One shell command in the data font, with a copy button.
class CommandSnippet extends StatelessWidget {
  const CommandSnippet({
    super.key,
    required this.command,
    required this.copyLabel,
    required this.onCopy,
  });

  final String command;

  /// Accessible name of the copy button, e.g. "Copy command".
  final String copyLabel;

  final VoidCallback onCopy;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Puls3Colors.background,
        borderRadius: Puls3Radius.smAll,
        border: Border.fromBorderSide(BorderSide(color: Puls3Colors.hairline)),
      ),
      padding: const EdgeInsets.only(left: Puls3Spacing.sm),
      child: Row(
        children: [
          Expanded(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: SelectableText(command, style: Puls3Text.data),
            ),
          ),
          SizedBox.square(
            dimension: 44,
            child: IconButton(
              tooltip: copyLabel,
              onPressed: onCopy,
              icon: const Icon(
                Icons.copy_rounded,
                size: 18,
                color: Puls3Colors.muted,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
