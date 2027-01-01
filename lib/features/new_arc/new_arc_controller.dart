import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/arc_status.dart';
import '../../app/dependencies.dart';
import '../../app/draft_guard.dart';
import '../../core/errors/action_result.dart';
import '../../core/errors/app_failure.dart';
import '../../domain/habit/habit.dart';
import '../../domain/winter_arc/winter_arc_service.dart';
import '../../domain/winter_arc/winter_arc_session.dart';

/// The habits "Reuse last setup" would start with (the last completed
/// arc's final configuration), or null without a completed arc.
final reusableHabitsProvider = FutureProvider.autoDispose<List<Habit>?>(
  (ref) => ref.watch(winterArcServiceProvider).reusableHabits(),
);

/// The Seasonal Winter Arc of today's local year: closed, preseason or in
/// season.
final seasonAvailabilityProvider = Provider.autoDispose<SeasonAvailability>(
  (ref) => ref.watch(winterArcServiceProvider).seasonAvailability(),
);

final newArcControllerProvider =
    NotifierProvider.autoDispose<NewArcController, NewArcBaseline?>(
      NewArcController.new,
    );

/// Creates the next arc's setup session. State is the choice in flight, so
/// a second tap can't create a second arc while the first is saving (the
/// domain rejects it anyway).
class NewArcController extends Notifier<NewArcBaseline?> {
  @override
  NewArcBaseline? build() => null;

  /// Creates a setup of [kind] from [baseline]. The arc kind and the habit
  /// baseline are independent choices.
  Future<ActionResult<WinterArcSession>> start(
    NewArcBaseline baseline, {
    required ArcKind kind,
  }) async {
    if (state != null) {
      return const ActionFailure(
        DomainFailure(DomainRule.arcInProgress, 'A new arc is being created'),
      );
    }
    state = baseline;
    final status = ref.read(arcResolutionProvider.notifier);
    final creating = runAction('new_arc', () async {
      final session = await ref
          .read(winterArcServiceProvider)
          .startNewArc(baseline, kind: kind);
      // Publish the new setup arc so the router moves on to Habit Setup.
      await status.reconcile();
      return session;
    });
    final result = await ref.read(draftGuardProvider).during(creating);
    if (ref.mounted) state = null;
    return result;
  }
}
