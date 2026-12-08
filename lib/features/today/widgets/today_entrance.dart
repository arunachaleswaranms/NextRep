import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme/winter_tokens.dart';
import '../../../shared/widgets/reduced_motion.dart';

/// Whether Today's opening reveal has played in this app session. Memory
/// only: a fresh launch plays it once more.
final class TodayEntranceMemory {
  bool played = false;
}

final todayEntranceMemoryProvider = Provider<TodayEntranceMemory>(
  (ref) => TodayEntranceMemory(),
);

/// Today's opening reveal (Phase 13C motion addendum): the hero rises into
/// place, its walked trail draws up to today, and the habits follow a beat
/// later.
///
/// It plays once per app session, the first time the day is shown
/// ([ready]); a tab change, a refresh, a provider update or a rebuild never
/// restarts it. It plays no sound and never blocks a tap: the content is
/// laid out, hit-testable and in the semantics tree from the first frame.
/// Under reduced motion it doesn't play, and reduced motion turned on while
/// it plays shows the content in full at once.
class TodayEntrance extends ConsumerStatefulWidget {
  const TodayEntrance({super.key, required this.ready, required this.child});

  /// The day's content is on screen (not loading or failed).
  final bool ready;
  final Widget child;

  /// The trail's reveal, `0..1`, for the hero's scene: 1 when no reveal is
  /// playing.
  static Widget trail(
    BuildContext context,
    Widget Function(double reveal) builder,
  ) {
    final animation = context
        .dependOnInheritedWidgetOfExactType<_EntranceScope>()
        ?.animation;
    if (animation == null) return builder(1);
    final reveal = animation.drive(CurveTween(curve: _trail));
    return AnimatedBuilder(
      animation: reveal,
      builder: (context, _) => builder(reveal.value),
    );
  }

  static final _total =
      WinterDurations.entrance + WinterDurations.entranceStagger;
  static final double _stagger =
      WinterDurations.entranceStagger.inMilliseconds / _total.inMilliseconds;
  static final Curve _hero = Interval(
    0,
    1 - _stagger,
    curve: WinterCurves.enter,
  );
  static final Curve _content = Interval(
    _stagger,
    1,
    curve: WinterCurves.enter,
  );
  static final Curve _trail = Interval(
    _stagger / 2,
    1,
    curve: WinterCurves.move,
  );

  @override
  ConsumerState<TodayEntrance> createState() => _TodayEntranceState();
}

class _TodayEntranceState extends ConsumerState<TodayEntrance>
    with SingleTickerProviderStateMixin, ReducedMotionSettle {
  late final AnimationController _reveal = AnimationController(
    vsync: this,
    duration: TodayEntrance._total,
    value: 1,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _maybePlay();
  }

  @override
  void didUpdateWidget(TodayEntrance oldWidget) {
    super.didUpdateWidget(oldWidget);
    _maybePlay();
  }

  /// Plays the reveal the first time the day is shown in this session.
  void _maybePlay() {
    if (!widget.ready) return;
    final memory = ref.read(todayEntranceMemoryProvider);
    if (memory.played) return;
    memory.played = true;
    if (context.motion.decorative) _reveal.forward(from: 0);
  }

  @override
  void settleForReducedMotion() => _reveal.value = 1;

  @override
  void dispose() {
    _reveal.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      _EntranceScope(animation: _reveal, child: widget.child);
}

class _EntranceScope extends InheritedWidget {
  const _EntranceScope({required this.animation, required super.child});

  final Animation<double> animation;

  @override
  bool updateShouldNotify(_EntranceScope old) => old.animation != animation;
}

/// Which part of Today's reveal a widget belongs to.
enum EntrancePart {
  /// The hero (or the paused card): first.
  hero,

  /// Everything below it, a beat later.
  content,
}

/// Fades [child] in with a short rise, as [part] of Today's reveal. Shows
/// [child] as it is when no reveal is playing (and outside Today).
class EntranceReveal extends StatelessWidget {
  const EntranceReveal({
    super.key,
    this.part = EntrancePart.content,
    required this.child,
  });

  final EntrancePart part;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final animation = context
        .dependOnInheritedWidgetOfExactType<_EntranceScope>()
        ?.animation;
    if (animation == null) return child;
    final shown = animation.drive(
      CurveTween(
        curve: switch (part) {
          EntrancePart.hero => TodayEntrance._hero,
          EntrancePart.content => TodayEntrance._content,
        },
      ),
    );
    return FadeTransition(
      opacity: shown,
      // Present to screen readers and touch throughout.
      alwaysIncludeSemantics: true,
      child: AnimatedBuilder(
        animation: shown,
        builder: (context, child) => Transform.translate(
          offset: Offset(0, WinterSpacing.smd * (1 - shown.value)),
          child: child,
        ),
        child: child,
      ),
    );
  }
}
