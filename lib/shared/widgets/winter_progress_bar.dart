import 'package:flutter/material.dart';

import '../../app/theme/winter_tokens.dart';
import 'reduced_motion.dart';

/// How a [WinterProgressBar] moves to a new value.
enum WinterProgressMotion {
  /// No animation: the bar shows the value at once.
  none,

  /// The standard state-change duration.
  standard,

  /// The slower celebration duration (levels, collections).
  celebration,
}

/// The app's linear progress bar: a rounded pill of fixed height that
/// tweens between persisted values. It never decides anything.
///
/// It always has a spoken [semanticsLabel] (spec § 10 X6, DS6). Under
/// reduced motion the value changes at once and no frame is scheduled.
class WinterProgressBar extends StatelessWidget {
  const WinterProgressBar({
    super.key,
    required this.value,
    required this.semanticsLabel,
    this.semanticsValue,
    this.color,
    this.backgroundColor,
    this.motion = WinterProgressMotion.standard,
  });

  /// Progress from 0 to 1. Values outside are clamped; a value that isn't
  /// a number shows as empty.
  final double value;

  /// What the bar measures, e.g. "Water progress".
  final String semanticsLabel;

  /// The spoken value. Defaults to the percentage.
  final String? semanticsValue;

  /// Defaults to the theme's progress colour.
  final Color? color;

  /// Defaults to the theme's track colour.
  final Color? backgroundColor;
  final WinterProgressMotion motion;

  /// [value] made safe to draw: within 0..1, and 0 when not a number.
  double get clampedValue => value.isNaN ? 0 : value.clamp(0.0, 1.0);

  @override
  Widget build(BuildContext context) {
    final duration = switch (motion) {
      WinterProgressMotion.none => Duration.zero,
      WinterProgressMotion.standard => context.motion.standard,
      WinterProgressMotion.celebration => context.motion.celebration,
    };
    return ClipRRect(
      borderRadius: BorderRadius.circular(WinterRadii.pill),
      child: SettlingTweenBuilder<double>(
        tween: Tween(end: clampedValue),
        duration: duration,
        curve: WinterCurves.enter,
        builder: (context, shown, _) => LinearProgressIndicator(
          value: shown,
          minHeight: WinterSizes.progressBar,
          color: color,
          backgroundColor: backgroundColor,
          semanticsLabel: semanticsLabel,
          semanticsValue: semanticsValue,
        ),
      ),
    );
  }
}
