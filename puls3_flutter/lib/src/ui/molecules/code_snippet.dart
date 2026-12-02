import 'package:flutter/material.dart';

import '../../theme/puls3_theme.dart';

/// A multi-line block of code in the data font, with a copy button.
/// Scrolls sideways instead of wrapping, so every line keeps its shape.
class CodeSnippet extends StatelessWidget {
  const CodeSnippet({
    super.key,
    required this.code,
    required this.copyLabel,
    required this.onCopy,
    this.copyKey,
  });

  final String code;

  /// Accessible name of the copy button, e.g. "Copy code".
  final String copyLabel;

  final VoidCallback onCopy;

  /// Key of the copy button, for tests.
  final Key? copyKey;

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
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(vertical: Puls3Spacing.sm),
              child: SelectableText(code, style: Puls3Text.data),
            ),
          ),
          SizedBox.square(
            dimension: 44,
            child: IconButton(
              key: copyKey,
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
