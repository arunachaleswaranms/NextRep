import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../app/theme/winter_tokens.dart';
import '../../shared/widgets/reduced_motion.dart';

/// A celebration card's one-off burst (Phase 13C motion addendum): a soft
/// glow and a ring of snow-crystal sparkles that spread from behind the
/// heading and fade. It marks the major moments (a Perfect Day, a level, an
/// achievement), so they read differently from a habit's own check.
///
/// It plays once, when the card appears; a rebuild doesn't replay it. It
/// is decorative: no semantics, no touches, and nothing under reduced
/// motion (turned on mid-burst, it disappears at once and never comes back).
/// The pattern is fixed, not random.
class CelebrationBurst extends StatefulWidget {
  const CelebrationBurst({super.key, required this.color});

  final Color color;

  @override
  State<CelebrationBurst> createState() => CelebrationBurstState();
}

class CelebrationBurstState extends State<CelebrationBurst>
    with SingleTickerProviderStateMixin, ReducedMotionSettle {
  late final AnimationController _burst = AnimationController(
    vsync: this,
    duration: WinterDurations.reward,
  );
  bool _started = false;

  /// Whether the burst is on screen now.
  @visibleForTesting
  bool get playing => _burst.isAnimating;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (context.motion.decorative) _burst.forward();
  }

  // Setting the value stops the burst and repaints: the painter draws
  // nothing once it isn't animating.
  @override
  void settleForReducedMotion() => _burst.value = _burst.upperBound;

  @override
  void dispose() {
    _burst.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: ExcludeSemantics(
      child: RepaintBoundary(
        child: CustomPaint(
          painter: _BurstPainter(progress: _burst, color: widget.color),
        ),
      ),
    ),
  );
}

class _BurstPainter extends CustomPainter {
  _BurstPainter({required this.progress, required this.color})
    : super(repaint: progress);

  final AnimationController progress;
  final Color color;

  static const _sparkles = 14;

  @override
  void paint(Canvas canvas, Size size) {
    if (!progress.isAnimating) return;
    final t = progress.value;
    // Spreads from the heading, near the top of the card.
    final origin = Offset(size.width / 2, size.height * 0.22);
    final reach = size.shortestSide * 0.55;
    final spread = WinterCurves.enter.transform(t);
    final fade = 1 - const Interval(0.45, 1).transform(t);

    final glow = Paint()
      ..shader = RadialGradient(
        colors: [
          color.withValues(alpha: 0.28 * fade),
          color.withValues(alpha: 0),
        ],
      ).createShader(Rect.fromCircle(center: origin, radius: reach * spread));
    canvas.drawCircle(origin, reach * spread, glow);

    final stroke = Paint()
      ..color = color.withValues(alpha: 0.9 * fade)
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < _sparkles; i++) {
      final angle = 2 * math.pi * i / _sparkles + (i.isEven ? 0 : 0.18);
      final distance = reach * spread * (i.isEven ? 1 : 0.72);
      final center =
          origin + Offset(math.cos(angle), math.sin(angle)) * distance;
      final arm = (i.isEven ? 4.5 : 3) * (1 - 0.4 * spread);
      // A six-armed snow crystal.
      for (var k = 0; k < 3; k++) {
        final a = angle + k * math.pi / 3;
        final d = Offset(math.cos(a), math.sin(a)) * arm;
        canvas.drawLine(center - d, center + d, stroke);
      }
    }
  }

  @override
  bool shouldRepaint(_BurstPainter old) =>
      old.progress != progress || old.color != color;
}
