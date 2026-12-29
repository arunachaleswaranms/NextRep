import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nextrep/app/arc_refresh.dart';
import 'package:nextrep/app/dependencies.dart';
import 'package:nextrep/core/errors/app_failure.dart';
import 'package:nextrep/core/errors/error_reporter.dart';
import 'package:nextrep/core/time/local_date.dart';
import 'package:nextrep/domain/progress/commit_stage.dart';
import 'package:nextrep/domain/progress/habit_progress_rules.dart';
import 'package:nextrep/domain/progress/habit_tracking_service.dart';
import 'package:nextrep/domain/reminder/hydration_planner.dart';

// TEST ONLY. The Dart side of the interactive widget's "+1" as it was at
// cf379c3 (Phase 13E3), removed from the app in Phase 13I-B: no production
// code can run it (test/app/interactive_widget_exclusion_test.dart). It
// stays here unchanged as a driver, because tests of shared behaviour (the
// guarded transaction in HabitTrackingService and the progress repository,
// reminder epochs, achievements, restore, the clock policy) used it to
// produce a second, concurrent, guarded Water write, and their assertions
// are kept as they were.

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

/// One Quick Hydration "+1" from the coordinator (13E3). Kotlin checked
/// the arguments (H2); they are checked again here, and anything
/// malformed is refused before the transaction.
Future<CommandResult> runWidgetCommand(
  ProviderContainer container,
  Map<Object?, Object?> args,
) async {
  final sessionId = args['sessionId'];
  final date = args['date'];
  final value = args['value'];
  final stamp = args['stamp'];
  LocalDate? day;
  if (date is String && date.length == 10) {
    try {
      day = LocalDate.parse(date);
    } catch (_) {
      // Not a calendar date (a FormatException or an out-of-range part).
      day = null;
    }
  }
  if (sessionId is! int ||
      day == null ||
      value is! int ||
      stamp is! int ||
      sessionId < 1 ||
      value < 0 ||
      stamp < 0) {
    return const CommandResult(CommandOutcome.refused, 'badArguments');
  }
  return QuickHydrationCommand(container.read(habitTrackingServiceProvider))
      .run(sessionId: sessionId, date: day, value: value, stamp: stamp);
}

/// After a command's transaction (H10 steps 6–7): reminders reconciled as
/// after a Today change (Hydration Coach parity, best effort) when it
/// committed or its outcome is unknown, and Today told to re-read after
/// any outcome (C6). Achievements aren't synced here (H12): the next
/// launch or Today load does that.
Future<void> afterWidgetCommand(
  ProviderContainer container,
  CommandOutcome outcome,
) async {
  if (outcome == CommandOutcome.committed ||
      outcome == CommandOutcome.unknown) {
    try {
      await container.read(reminderServiceProvider).reconcile();
    } catch (error, stackTrace) {
      ErrorReporter.report(
        toAppFailure(error, stackTrace),
        context: 'reminders',
      );
    }
  }
  container.read(arcRefreshProvider.notifier).changed();
}
