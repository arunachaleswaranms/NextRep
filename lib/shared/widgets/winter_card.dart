import 'package:flutter/material.dart';

import '../../app/theme/winter_tokens.dart';
import 'winter_focus_ring.dart';
import 'reduced_motion.dart';

/// Rounded glass surface used for list rows and panels over the scene.
///
/// Translucency (no blur) keeps it cheap to composite over the animated
/// world while staying readable.
class WinterCard extends StatelessWidget {
  const WinterCard({
    super.key,
    required this.child,
    this.highlighted = false,
    this.accent,
    this.onTap,
    this.padding = const EdgeInsets.all(WinterSpacing.md),
  });

  final Widget child;

  /// Draws the accent border and a soft glow, e.g. for a completed habit.
  final bool highlighted;

  /// Accent for the highlighted state. Defaults to the progress accent.
  final Color? accent;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final colors = context.winter;
    final radius = BorderRadius.circular(WinterRadii.card);
    final glow = accent ?? colors.accentSecondary;
    return AnimatedContainer(
      duration: context.motion.standard,
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: [
          if (highlighted)
            BoxShadow(
              color: glow.withValues(alpha: 0.16),
              blurRadius: 18,
              spreadRadius: -4,
            ),
        ],
      ),
      // A tappable card shows keyboard focus as the ring, in place of its
      // edge (F2); Material's focus tint alone is about 1.4:1 on the glass.
      // A completed card also takes a faint wash of its accent (Phase 13C
      // motion addendum), easing in and out with the edge. It starts as it
      // is, so a day that is already done doesn't replay it.
      child: SettlingTweenBuilder<double>(
        tween: Tween(end: highlighted ? 1 : 0),
        duration: context.motion.standard,
        curve: WinterCurves.enter,
        builder: (context, wash, child) => WinterFocusRing(
          builder: (context, focusNode, ring) => Material(
            color: Color.alphaBlend(
              glow.withValues(alpha: WinterOpacity.completionWash * wash),
              colors.glass,
            ),
            // The edge eases with the same motion setting (the default
            // would animate even under reduced motion).
            animationDuration: context.motion.standard,
            shape: RoundedRectangleBorder(
              borderRadius: radius,
              side:
                  ring ??
                  BorderSide(
                    color: highlighted
                        ? glow.withValues(alpha: 0.75)
                        : colors.glassBorder,
                    width: highlighted ? 1.4 : 1,
                  ),
            ),
            clipBehavior: Clip.antiAlias,
            child: InkWell(focusNode: focusNode, onTap: onTap, child: child),
          ),
        ),
        child: Padding(padding: padding, child: child),
      ),
    );
  }
}
