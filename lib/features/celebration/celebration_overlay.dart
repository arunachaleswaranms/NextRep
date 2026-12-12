import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/app_restart.dart';
import '../../app/theme/winter_tokens.dart';
import '../../shared/feedback/haptics.dart';
import 'celebration_cards.dart';
import 'celebration_queue.dart';

/// Shows queued celebrations over the whole app, one at a time.
///
/// Each card stays for [WinterDurations.celebrationHold] or until tapped,
/// then the next one appears. With a screen reader or switch access on it
/// stays until dismissed, so there is time to hear and act on it. It never blocks the screen below: only the
/// card itself takes touches. Its haptic plays when it appears.
///
/// A card appears only while the app is on screen (13E3 review F1). Under
/// the shared engine the UI can keep running with no activity showing it
/// (after Back or Home), and a widget glass can then store an achievement
/// through Today's background refresh. Its card waits, with no hold timer
/// and no haptic, until the app is visible again, so it is never
/// "celebrated" unseen.
class CelebrationOverlay extends ConsumerStatefulWidget {
  const CelebrationOverlay({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<CelebrationOverlay> createState() => _CelebrationOverlayState();
}

class _CelebrationOverlayState extends ConsumerState<CelebrationOverlay> {
  CelebrationEvent? _shown;
  Timer? _timer;
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onStateChange: (state) {
        if (!mounted) return;
        if (state == AppLifecycleState.detached) {
          // The activity finished (Back): what it showed was seen.
          ref.read(celebrationQueueProvider.notifier).activityFinished();
        }
        _present(ref.read(celebrationQueueProvider).firstOrNull);
      },
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _present(ref.read(celebrationQueueProvider).firstOrNull);
    });
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _timer?.cancel();
    super.dispose();
  }

  /// Whether a card shown now is on a screen the user can see: the app is
  /// in front (unknown, before any lifecycle report, counts as in front),
  /// and this UI isn't about to be replaced by a new launch.
  bool get _visible =>
      switch (WidgetsBinding.instance.lifecycleState) {
        null || AppLifecycleState.resumed => true,
        _ => false,
      } &&
      !ref.read(appEpochProvider.notifier).relaunching;

  void _present(CelebrationEvent? head) {
    if (identical(head, _shown)) return;
    if (head != null && !_visible) return; // Waits until the app is seen.
    _shown = head;
    _timer?.cancel();
    if (head == null) return;
    final queue = ref.read(celebrationQueueProvider.notifier);
    // A card already seen (the UI was rebuilt under it) keeps its place
    // and gets a new hold, but its haptic doesn't play again.
    if (!queue.wasShown(head)) {
      unawaited(switch (head) {
        DayCelebration(:final perfectStreak) when perfectStreak != null =>
          Haptics.perfectDay(),
        DayCelebration() => Haptics.levelUp(),
        AchievementCelebration() => Haptics.achievementUnlocked(),
      });
    }
    queue.markShown(head);
    if (MediaQuery.maybeAccessibleNavigationOf(context) ?? false) return;
    _timer = Timer(WinterDurations.celebrationHold, () => _dismiss(head));
  }

  void _dismiss(CelebrationEvent event) {
    if (mounted) ref.read(celebrationQueueProvider.notifier).dismiss(event);
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(
      celebrationQueueProvider,
      (_, queue) => _present(queue.firstOrNull),
    );
    final head = ref.watch(celebrationQueueProvider).firstOrNull;
    return Stack(
      children: [
        widget.child,
        Positioned(
          left: 0,
          right: 0,
          top: 0,
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: WinterSpacing.lg,
                vertical: WinterSpacing.md,
              ),
              child: AnimatedSwitcher(
                duration: context.motion.standard,
                // A major moment arrives with a small overshoot (Phase 13C
                // motion addendum); immediate under reduced motion.
                transitionBuilder: (child, animation) => FadeTransition(
                  opacity: animation,
                  child: ScaleTransition(
                    scale: animation.drive(
                      Tween(
                        begin: 0.92,
                        end: 1.0,
                      ).chain(CurveTween(curve: WinterCurves.emphasized)),
                    ),
                    child: child,
                  ),
                ),
                child: head == null
                    ? const SizedBox.shrink()
                    : ConstrainedBox(
                        key: ObjectKey(head),
                        constraints: const BoxConstraints(maxWidth: 480),
                        child: SizedBox(
                          width: double.infinity,
                          child: CelebrationCard(
                            event: head,
                            onDismiss: () => _dismiss(head),
                          ),
                        ),
                      ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
