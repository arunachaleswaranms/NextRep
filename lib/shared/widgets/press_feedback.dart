import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import '../../app/theme/winter_tokens.dart';
import 'reduced_motion.dart';

/// Press feedback (Phase 13C motion addendum): [child] settles slightly
/// under a finger and comes back when it lifts.
///
/// Visual only. It listens to raw pointers and never takes part in the
/// gesture arena, so the tap, the ink ripple and scrolling behave exactly
/// as without it, and it never says that anything succeeded: that is shown
/// only once the change is saved. A finger that starts to scroll releases
/// it at once. It doesn't play when [enabled] is false or under reduced
/// motion, and it changes no layout (the scale is painted, not laid out).
/// If reduced motion is turned on while it is pressed or springing back,
/// it is at its normal size in the next frame (Phase 13C, F2).
class PressFeedback extends StatefulWidget {
  const PressFeedback({
    super.key,
    required this.child,
    this.enabled = true,
    this.scale = 0.97,
  });

  final Widget child;

  /// False for a control that can't be used right now.
  final bool enabled;

  /// The size while pressed, as a share of the normal size.
  final double scale;

  @override
  State<PressFeedback> createState() => _PressFeedbackState();
}

class _PressFeedbackState extends State<PressFeedback> {
  int? _pointer;
  Offset _origin = Offset.zero;
  bool _pressed = false;

  void _down(PointerDownEvent event) {
    if (!widget.enabled || _pointer != null) return;
    _pointer = event.pointer;
    _origin = event.position;
    setState(() => _pressed = true);
  }

  void _move(PointerMoveEvent event) {
    if (event.pointer != _pointer) return;
    // A scroll or a drag, not a press.
    if ((event.position - _origin).distance > kTouchSlop) _release();
  }

  void _up(PointerEvent event) {
    if (event.pointer == _pointer) _release();
  }

  void _release() {
    _pointer = null;
    if (_pressed) setState(() => _pressed = false);
  }

  @override
  void didUpdateWidget(PressFeedback oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!widget.enabled) {
      _pointer = null;
      _pressed = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final motion = context.motion;
    return Listener(
      onPointerDown: _down,
      onPointerMove: _move,
      onPointerUp: _up,
      onPointerCancel: _up,
      child: SettlingTweenBuilder<double>(
        tween: Tween(end: _pressed && motion.decorative ? widget.scale : 1),
        duration: motion.press,
        curve: WinterCurves.gentle,
        builder: (context, scale, child) =>
            Transform.scale(scale: scale, child: child),
        child: widget.child,
      ),
    );
  }
}
