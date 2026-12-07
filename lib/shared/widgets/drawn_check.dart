import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';

import '../../app/theme/winter_tokens.dart';
import 'reduced_motion.dart';

/// A completion check that draws itself (Phase 13C motion addendum): an
/// open ring when not done; when [checked] turns true the ring fills with
/// [color] and the tick is drawn across it. Turning it off again (Undo)
/// clears it quickly.
///
/// It shows [checked] as given and never decides anything: the caller
/// passes the saved state, so nothing is drawn before a completion is
/// stored. It starts in its final state, so opening a day that is already
/// done draws nothing again. Under reduced motion it changes at once; turned
/// on mid-draw, it shows the saved state at once.
///
/// At rest it looks like the icons it replaces (an open ring, a filled
/// circle with a tick); it has no semantics of its own: the control around
/// it carries the label and the checked state.
class DrawnCheck extends StatefulWidget {
  const DrawnCheck({
    super.key,
    required this.checked,
    required this.color,
    required this.ringColor,
    required this.tickColor,
    this.size = 32,
  });

  final bool checked;

  /// The fill once checked.
  final Color color;

  /// The open ring while unchecked.
  final Color ringColor;

  /// The tick, drawn over [color].
  final Color tickColor;
  final double size;

  @override
  State<DrawnCheck> createState() => DrawnCheckState();
}

class DrawnCheckState extends State<DrawnCheck>
    with SingleTickerProviderStateMixin, ReducedMotionSettle {
  late final AnimationController _progress = AnimationController(
    vsync: this,
    value: widget.checked ? 1 : 0,
  );

  /// How far the check is drawn, from 0 (open ring) to 1 (done).
  @visibleForTesting
  double get progress => _progress.value;

  /// Whether the check is drawing or clearing now.
  @visibleForTesting
  bool get animating => _progress.isAnimating;

  @override
  void didUpdateWidget(DrawnCheck oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.checked == oldWidget.checked) return;
    final motion = context.motion;
    if (widget.checked) {
      _progress.animateTo(
        1,
        duration: motion.standard,
        curve: WinterCurves.enter,
      );
    } else {
      _progress.animateBack(
        0,
        duration: motion.micro,
        curve: WinterCurves.exit,
      );
    }
  }

  @override
  void settleForReducedMotion() => _progress.value = widget.checked ? 1 : 0;

  @override
  void dispose() {
    _progress.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: widget.size,
    child: CustomPaint(
      painter: _CheckPainter(
        progress: _progress,
        color: widget.color,
        ringColor: widget.ringColor,
        tickColor: widget.tickColor,
      ),
    ),
  );
}

class _CheckPainter extends CustomPainter {
  _CheckPainter({
    required this.progress,
    required this.color,
    required this.ringColor,
    required this.tickColor,
  }) : super(repaint: progress);

  final Animation<double> progress;
  final Color color;
  final Color ringColor;
  final Color tickColor;

  // The geometry of Material's 24 dp check icons, scaled to the size.
  static const _box = 24.0;
  static const _radius = 10.0;
  static const _ring = 2.0;
  static const _tick = [Offset(7.2, 12.3), Offset(10.4, 15.5), Offset(16.8, 9)];

  @override
  void paint(Canvas canvas, Size size) {
    final t = progress.value.clamp(0.0, 1.0);
    final unit = size.shortestSide / _box;
    final center = size.center(Offset.zero);
    final fill = const Interval(0, 0.55).transform(t);
    final tick = const Interval(0.3, 1).transform(t);

    // The ring takes the fill colour as it fills.
    canvas.drawCircle(
      center,
      (_radius - _ring / 2) * unit,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = _ring * unit
        ..color = Color.lerp(ringColor, color, fill)!,
    );
    if (fill > 0) {
      canvas.drawCircle(
        center,
        _radius * unit * lerpDouble(0.6, 1, fill)!,
        Paint()..color = color.withValues(alpha: color.a * fill),
      );
    }
    if (tick > 0) {
      final origin = center - const Offset(_box / 2, _box / 2) * unit;
      final path = Path()
        ..moveTo(
          origin.dx + _tick[0].dx * unit,
          origin.dy + _tick[0].dy * unit,
        );
      for (final point in _tick.skip(1)) {
        path.lineTo(origin.dx + point.dx * unit, origin.dy + point.dy * unit);
      }
      final metric = path.computeMetrics().first;
      canvas.drawPath(
        metric.extractPath(0, metric.length * tick),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.4 * unit
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round
          ..color = tickColor,
      );
    }
  }

  @override
  bool shouldRepaint(_CheckPainter old) =>
      old.progress != progress ||
      old.color != color ||
      old.ringColor != ringColor ||
      old.tickColor != tickColor;
}
