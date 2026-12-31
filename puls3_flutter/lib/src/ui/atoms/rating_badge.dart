import 'package:flutter/material.dart';

import '../../l10n/l10n.dart';
import '../../theme/puls3_theme.dart';

/// Star icon with a one-decimal rating.
///
/// With [unrated], it says that there are no ratings yet instead: the server
/// sends the starting value of the reputation formula, not a client's opinion.
///
/// Renders nothing for a rating of 0 or less: the Studio preview and the agent
/// being published are not in the catalog yet, and `0.0` would read as a bad
/// score.
class RatingBadge extends StatelessWidget {
  const RatingBadge({super.key, required this.rating, this.unrated = false});

  final double rating;
  final bool unrated;

  @override
  Widget build(BuildContext context) {
    if (unrated) {
      return Text(
        context.l10n.agentNoRatings,
        style: Puls3Text.caption.copyWith(color: Puls3Colors.muted),
      );
    }
    if (rating <= 0) return const SizedBox.shrink();
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(Icons.star_rounded, size: 16, color: Puls3Colors.accent),
        const SizedBox(width: 2),
        Text(rating.toStringAsFixed(1), style: Puls3Text.caption),
      ],
    );
  }
}
