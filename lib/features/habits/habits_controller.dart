import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/arc_refresh.dart';
import '../../app/dependencies.dart';
import '../../app/draft_guard.dart';
import '../../core/errors/action_result.dart';
import '../../core/errors/app_failure.dart';
import '../../core/errors/error_reporter.dart';
import '../../core/utils/serial_queue.dart';
import '../../domain/habit/habit_edit.dart';
import '../../domain/progress/habit_tracking_service.dart';

final habitsControllerProvider =
    AsyncNotifierProvider.autoDispose<HabitsController, HabitSettings>(
      HabitsController.new,
    );

/// Habit configuration after the arc has started. Renames apply now; goal
/// and on/off edits apply from the next challenge day. Re-read from storage
/// after each save.
class HabitsController extends AsyncNotifier<HabitSettings> {
  final _queue = SerialQueue();

  @override
  Future<HabitSettings> build() =>
      ref.watch(habitTrackingServiceProvider).habitSettings();

  Future<ActionResult<HabitEditOutcome>> edit(String habitId, HabitEdit edit) {
    final shownDate = state.value?.date;
    final shownSession = state.value?.sessionId;
    // Read dependencies up front: the screen may be closed (and this
    // controller disposed) while the commit is still running.
    final service = ref.read(habitTrackingServiceProvider);
    final arcRefresh = ref.read(arcRefreshProvider.notifier);
    final saved = _queue.run(() async {
      final ActionResult<HabitEditOutcome> result = shownDate == null
          ? const ActionFailure<HabitEditOutcome>(
              DomainFailure(DomainRule.noActiveSession, 'Habits not loaded'),
            )
          : await runAction('habits', () async {
              final commit = await service.editHabit(
                habitId: habitId,
                edit: edit,
                date: shownDate,
                sessionId: shownSession,
              );
              return commit.value;
            });
      // Other screens re-read persisted changes even if this one is gone.
      if (result is ActionSuccess) arcRefresh.changed();

      final next = await AsyncValue.guard(service.habitSettings);
      if (next case AsyncError(:final error, :final stackTrace)) {
        ErrorReporter.report(
          toAppFailure(error, stackTrace),
          context: 'habits',
        );
      }
      if (ref.mounted) state = next;
      return result;
    });
    return ref.read(draftGuardProvider).during(saved);
  }
}
