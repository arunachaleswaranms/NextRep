import '../../core/errors/app_failure.dart';
import '../../core/time/local_date.dart';
import '../../domain/progress/commit_stage.dart';
import '../../domain/progress/habit_progress_rules.dart';
import '../../domain/progress/habit_tracking_service.dart';
import '../../domain/reminder/hydration_planner.dart';

/// How a Quick Hydration command ended (ANDROID_WIDGET_SPEC § 6.6).
enum CommandOutcome {
  /// One glass committed (O3, or O4/O5 if what follows fails).
  committed,

  /// Refused before any write: a rule, the render version, the goal (O1).
  refused,

  /// An error established as happening before the transaction's first
  /// write (O2): nothing was written.
  failedBeforeWrite,

  /// Anything else (O6): a write may have been issued. Never shown as a
  /// failure or a success.
  unknown,
}

/// A command's outcome, with [reason]: a short code for the trace and the
/// coordinator's notice choice (a rule name, `goalReached`, an error's
/// class). Never data.
final class CommandResult {
  const CommandResult(this.outcome, this.reason);

  final CommandOutcome outcome;
  final String reason;

  Map<String, Object?> toMap() => {'outcome': outcome.name, 'reason': reason};

  @override
  String toString() => '${outcome.name}($reason)';
}

/// The Dart side of one Quick Hydration "+1" (13E3): exactly one call of
/// the canonical tracking path, `HabitTrackingService.perform(water,
/// increment, date, sessionId)` with the render's version as a guard (H7,
/// H8). Nothing else writes; XP, Perfect Day and Minimum Day come from
/// that commit as on Today (H12). It is never retried (H4).
///
/// The outcome is classified only from what the [CommitStage] establishes
/// (H11): an exception alone never proves a rollback, so an error after
/// the first write statement was issued is [CommandOutcome.unknown].
final class QuickHydrationCommand {
  const QuickHydrationCommand(this._tracking);

  final HabitTrackingService _tracking;

  /// Runs the command for the render `(sessionId, date, value, stamp)`.
  /// Never throws.
  Future<CommandResult> run({
    required int sessionId,
    required LocalDate date,
    required int value,
    required int stamp,
  }) async {
    final stage = CommitStage();
    try {
      final commit = await _tracking.perform(
        habitId: builtInWaterHabitId,
        action: HabitAction.increment,
        date: date,
        sessionId: sessionId,
        renderVersion: RenderVersion(value: value, stamp: stamp),
        stage: stage,
      );
      if (commit.value.changed) {
        return const CommandResult(CommandOutcome.committed, 'committed');
      }
      // At the effective target the increment writes nothing (the
      // existing cap): the goal was reached by another path.
      return const CommandResult(CommandOutcome.refused, 'goalReached');
    } on DomainFailure catch (failure) {
      return stage.beforeFirstWrite
          ? CommandResult(CommandOutcome.refused, failure.rule.name)
          : CommandResult(CommandOutcome.unknown, failure.rule.name);
    } catch (error) {
      final kind = error is AppFailure ? 'persistence' : 'error';
      return stage.beforeFirstWrite
          ? CommandResult(CommandOutcome.failedBeforeWrite, kind)
          : CommandResult(CommandOutcome.unknown, kind);
    }
  }
}
