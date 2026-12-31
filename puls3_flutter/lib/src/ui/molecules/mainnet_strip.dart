import 'package:flutter/material.dart';

import '../../l10n/l10n.dart';
import '../../theme/puls3_theme.dart';

/// The line that says that payments use real USDC. Only a mainnet app shows it.
class MainnetStrip extends StatelessWidget {
  const MainnetStrip({super.key});

  static const double height = 28;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      width: double.infinity,
      color: Puls3Colors.accent,
      alignment: Alignment.center,
      padding: const EdgeInsets.symmetric(horizontal: Puls3Spacing.sm),
      // Shrinks instead of being cut, with large text or a narrow screen.
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          context.l10n.networkMainnetStrip,
          maxLines: 1,
          style: Puls3Text.caption.copyWith(
            color: Puls3Colors.onAccent,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

/// Puts the [MainnetStrip] above [child], the whole app. The child sees the
/// height that is left, so its sheets and dialogs fit under the strip. The strip
/// sits below the status bar, so the child has no top inset.
class MainnetFrame extends StatelessWidget {
  const MainnetFrame({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    return Column(
      children: [
        // The strip is outside every Scaffold, which gives text its style.
        const Material(
          color: Puls3Colors.background,
          child: SafeArea(bottom: false, child: MainnetStrip()),
        ),
        Expanded(
          child: MediaQuery(
            data: media
                .removePadding(removeTop: true)
                .copyWith(
                  size: Size(
                    media.size.width,
                    media.size.height - media.padding.top - MainnetStrip.height,
                  ),
                ),
            child: child,
          ),
        ),
      ],
    );
  }
}
