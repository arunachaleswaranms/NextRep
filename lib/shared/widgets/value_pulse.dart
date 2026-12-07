import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../app/theme/winter_tokens.dart';
import 'reduced_motion.dart';

/// A short pulse when [value] changes (Phase 13C motion addendum): [child]
/// swells slightly when the value grows and dips when it shrinks, then
/// settles, so a + and a − (or an Undo) feel different.
///
/// [child] is updated in place at once (Phase 10B: an ordinary step never
/// replays the target transition); the pulse only scales what is already
/// there, from its start edge, and changes no layout. A rebuild with the
/// same value does nothing; under reduced motion nothing moves, and reduced
/// motion turned on mid-pulse returns [child] to its normal size at once.
class ValuePulse extends StatefulWidget {
  const ValuePulse({super.key, required this.value, required this.child});

  final int value;
  final Widget child;

  /// How much larger (or smaller) [child] is at the pulse's peak.
  static const double depth = 0.06;

  @override
  State<ValuePulse> createState() => ValuePulseState();
}

class ValuePulseState extends State<ValuePulse>
    with SingleTickerProviderStateMixin, ReducedMotionSettle {
  late final AnimationController _pulse = AnimationController(vsync: this);

  /// +1 after a rise, -1 after a fall.
  double _direction = 1;

  /// The scale shown now.
  @visibleForTesting
  double get scale =>
      1 + _direction * ValuePulse.depth * math.sin(math.pi * _pulse.value);

  /// Whether a pulse is playing now.
  @visibleForTesting
  bool get animating => _pulse.isAnimating;

  @override
  void didUpdateWidget(ValuePulse oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.value == oldWidget.value) return;
    _direction = widget.value > oldWidget.value ? 1 : -1;
    final duration = context.motion.standard;
    if (duration == Duration.zero) return;
    _pulse
      ..duration = duration
      ..forward(from: 0);
  }

  @override
  void settleForReducedMotion() => _pulse.reset();

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _pulse,
    builder: (context, child) => _pulse.isAnimating
        ? Transform.scale(
            scale: scale,
            alignment: AlignmentDirectional.centerStart,
            child: child,
          )
        : child!,
    child: widget.child,
  );
}
