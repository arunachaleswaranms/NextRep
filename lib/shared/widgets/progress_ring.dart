import 'package:flutter/material.dart';

import '../../app/theme/winter_text.dart';
import '../../app/theme/winter_tokens.dart';
import 'reduced_motion.dart';

/// Circular completion indicator with a centred percentage label.
class ProgressRing extends StatelessWidget {
  const ProgressRing({
    super.key,
    required this.ratio,
    required this.label,
    required this.semanticsLabel,
    this.size = 84,
    this.color,
  });

  /// `0.0..1.0`.
  final double ratio;
  final String label;

  /// What the ring measures, for screen readers (DS6).
  final String semanticsLabel;
  final double size;

  /// Arc colour. Defaults to the progress accent, and success once full.
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final colors = context.winter;
    return SizedBox.square(
      dimension: size,
      child: Stack(
        fit: StackFit.expand,
        children: [
          SettlingTweenBuilder<double>(
            tween: Tween(end: ratio),
            duration: context.motion.standard,
            curve: WinterCurves.enter,
            builder: (context, value, _) => CircularProgressIndicator(
              value: value,
              semanticsLabel: semanticsLabel,
              strokeWidth: 8,
              strokeCap: StrokeCap.round,
              color:
                  color ??
                  (ratio >= 1 ? colors.success : colors.accentSecondary),
            ),
          ),
          // Inside the stroke, and scaled down rather than wrapped or
          // clipped at large text sizes.
          Padding(
            padding: const EdgeInsets.all(WinterSpacing.smd),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                label,
                maxLines: 1,
                style: context.winterText.statValue,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
