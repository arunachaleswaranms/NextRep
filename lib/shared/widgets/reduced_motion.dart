import 'package:flutter/widgets.dart';

import '../../app/theme/winter_tokens.dart';

/// Settles a widget's own animations when reduced motion is turned on
/// while they run (Phase 13C, F2).
///
/// A controller that is already running keeps its old duration when the
/// platform asks for reduced motion, so a reveal, a check or a burst would
/// finish at its own pace. A state with this mixin depends on the motion
/// setting and calls [settleForReducedMotion] once each time it changes to
/// reduced: the state shows its final, saved appearance at once and stops
/// its tickers. Turning motion back on calls nothing, so no finished or
/// cancelled effect is played again.
mixin ReducedMotionSettle<T extends StatefulWidget> on State<T> {
  bool? _reduced;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduced = context.motion.reduced;
    final turnedOn = reduced && _reduced == false;
    _reduced = reduced;
    if (turnedOn) settleForReducedMotion();
  }

  /// Jumps every animation of this state to the state it shows at rest
  /// and stops it. Called during a dependency change, so it may call
  /// `setState`.
  @protected
  void settleForReducedMotion();
}

/// [TweenAnimationBuilder] that also settles (Phase 13C, F2): when its
/// [duration] becomes zero (reduced motion turned on) while a change is
/// still animating, it shows the change's end value at once and stops.
///
/// Like [TweenAnimationBuilder], it starts at [tween]'s end unless a begin
/// is given, and animates from the value shown to each new end.
class SettlingTweenBuilder<T extends Object?> extends ImplicitlyAnimatedWidget {
  const SettlingTweenBuilder({
    super.key,
    required this.tween,
    required super.duration,
    super.curve,
    required this.builder,
    this.child,
  });

  final Tween<T> tween;
  final ValueWidgetBuilder<T> builder;
  final Widget? child;

  @override
  ImplicitlyAnimatedWidgetState<SettlingTweenBuilder<T>> createState() =>
      _SettlingTweenBuilderState<T>();
}

class _SettlingTweenBuilderState<T extends Object?>
    extends AnimatedWidgetBaseState<SettlingTweenBuilder<T>> {
  Tween<T>? _currentTween;

  @override
  void initState() {
    _currentTween = widget.tween;
    _currentTween!.begin ??= _currentTween!.end;
    super.initState();
    if (_currentTween!.begin != _currentTween!.end) controller.forward();
  }

  @override
  void didUpdateWidget(SettlingTweenBuilder<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Setting the value stops the controller and notifies, so the end value
    // is drawn in this frame and no ticker stays scheduled.
    if (widget.duration == Duration.zero && controller.isAnimating) {
      controller.value = controller.upperBound;
    }
  }

  @override
  void forEachTween(TweenVisitor<dynamic> visitor) {
    _currentTween = visitor(
      _currentTween,
      widget.tween.end,
      (dynamic value) => throw StateError('the tween is never null'),
    ) as Tween<T>?;
  }

  @override
  Widget build(BuildContext context) =>
      widget.builder(context, _currentTween!.evaluate(animation), widget.child);
}
