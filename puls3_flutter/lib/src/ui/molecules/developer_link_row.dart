import 'package:flutter/material.dart';

import '../../theme/puls3_theme.dart';

/// A link shown under a developer card.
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

/// The row of text links at the foot of a developer card.
class DeveloperLinkRow extends StatelessWidget {
  const DeveloperLinkRow({super.key, required this.links});

  final List<DeveloperLink> links;

  @override
  Widget build(BuildContext context) {
    return Wrap(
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
    );
  }
}
