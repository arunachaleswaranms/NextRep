import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../app/theme/winter_tokens.dart';
import '../../../domain/journey/journey_day.dart';
import '../../../shared/widgets/press_feedback.dart';
import '../../../shared/widgets/winter_focus_ring.dart';
import 'journey_day_style.dart';

/// One day on the Journey path. Tappable (read-only detail) unless future.
/// A season day before the user joined is a small, hollow, dashed marker:
/// neutral, never a failure.
class JourneyMarker extends StatelessWidget {
  const JourneyMarker({super.key, required this.day, this.onTap});

  final JourneyDay day;
  final VoidCallback? onTap;

  /// Width and height reserved for any marker (a 52 dp target).
  static const double extent = 56;

  @override
  Widget build(BuildContext context) {
    final colors = context.winter;
    final state = day.state;
    final color = state.color(colors);
    final size = state.size;
    final radius = state.square
        ? BorderRadius.circular(size * 0.3)
        : BorderRadius.circular(size);
    // R5 (Phase 13C): the neutral days (upcoming, not reached, before
    // joining) were drawn in the decorative `outline` and dimmed as a
    // whole, 1.00–1.67:1 against the sky. Like the Calendar's glyphs (A12),
    // their edge is now `controlOutline` at full opacity on a near-opaque
    // dark disc (at least 3:1 against the disc on any part of the scene),
    // and their number `textSecondary`. They stay recessive, and still
    // differ by size, fill and dash as well as by their words.
    final neutral = state.isNeutral;
    final foreground = state.fill == MarkerFill.full
        ? colors.background
        : day.isFuture || neutral
        ? colors.textSecondary
        : colors.textPrimary;
    final textStyle = Theme.of(context).textTheme.labelMedium
        ?.copyWith(color: foreground, fontWeight: FontWeight.w800);

    return Semantics(
      container: true,
      button: onTap != null,
      label: journeyDayLabel(day),
      // The tap is repeated here: the excluded child's own action is not
      // exposed to assistive technologies.
      onTap: onTap,
      excludeSemantics: true,
      // The whole reserved square is the touch target, not just the drawn
      // marker (as small as 26 dp before joining). It settles under a
      // finger (Phase 13C motion addendum).
      child: PressFeedback(
        enabled: onTap != null,
        scale: 0.92,
        child: Material(
          type: MaterialType.transparency,
          // Keyboard focus as a ring around the whole target (R2).
          child: WinterFocusRing(
            builder: (context, focusNode, ring) => InkWell(
              focusNode: focusNode,
              customBorder: const CircleBorder(),
              onTap: onTap,
              child: DecoratedBox(
                decoration: ShapeDecoration(
                  shape: CircleBorder(side: ring ?? BorderSide.none),
                ),
                child: SizedBox.square(
                  dimension: extent,
                  child: Center(
                    child: AnimatedOpacity(
                      duration: context.motion.standard,
                      opacity: neutral ? 1 : state.opacity,
                      child: AnimatedContainer(
                        duration: context.motion.standard,
                        curve: WinterCurves.enter,
                        width: size,
                        height: size,
                        decoration: BoxDecoration(
                          borderRadius: radius,
                          color: switch (state.fill) {
                            MarkerFill.full => color,
                            MarkerFill.half => null,
                            MarkerFill.none =>
                              day.isToday
                                  ? colors.accent.withValues(alpha: 0.35)
                                  : colors.skyTop.withValues(
                                      alpha: neutral ? 0.85 : 0.6,
                                    ),
                          },
                          gradient: state.fill == MarkerFill.half
                              ? LinearGradient(
                                  begin: Alignment.bottomCenter,
                                  end: Alignment.topCenter,
                                  colors: [
                                    color.withValues(alpha: 0.55),
                                    color.withValues(alpha: 0.55),
                                    colors.skyTop.withValues(alpha: 0.7),
                                    colors.skyTop.withValues(alpha: 0.7),
                                  ],
                                  stops: const [0, 0.5, 0.5, 1],
                                )
                              : null,
                          // A dashed outline is painted instead (below).
                          border: state.dashed
                              ? null
                              : Border.all(
                                  color: day.isToday
                                      ? colors.snow
                                      : neutral
                                      ? colors.controlOutline
                                      : color.withValues(
                                          alpha: day.isFuture ? 0.6 : 0.9,
                                        ),
                                  width: day.isToday ? 3 : 1.4,
                                ),
                          boxShadow: [
                            if (state.glows || day.isToday)
                              BoxShadow(
                                color:
                                    (day.isToday
                                            ? colors.accentSecondary
                                            : color)
                                        .withValues(alpha: 0.5),
                                blurRadius: day.isToday ? 18 : 12,
                              ),
                          ],
                        ),
                        child: CustomPaint(
                          painter: state.dashed
                              ? _DashedCirclePainter(
                                  neutral
                                      ? colors.controlOutline
                                      : color.withValues(alpha: 0.9),
                                )
                              : null,
                          child: Center(
                            child: state.icon == null
                                ? FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: Padding(
                                      padding: const EdgeInsets.all(
                                        WinterSpacing.xxs,
                                      ),
                                      child: Text(
                                        '${day.dayNumber}',
                                        style: textStyle,
                                      ),
                                    ),
                                  )
                                : Icon(
                                    state.icon,
                                    size: size * 0.5,
                                    color: foreground,
                                  ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A dashed circle outline, for days outside the user's participation.
class _DashedCirclePainter extends CustomPainter {
  const _DashedCirclePainter(this.color);

  final Color color;

  static const _dashes = 12;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4;
    final rect = Offset.zero & size;
    const sweep = 2 * math.pi / _dashes;
    for (var i = 0; i < _dashes; i++) {
      canvas.drawArc(rect.deflate(0.7), i * sweep, sweep * 0.55, false, paint);
    }
  }

  @override
  bool shouldRepaint(_DashedCirclePainter old) => old.color != color;
}
