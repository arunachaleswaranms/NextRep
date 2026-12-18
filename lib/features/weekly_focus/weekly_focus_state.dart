import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/arc_refresh.dart';
import '../../app/dependencies.dart';
import '../../core/errors/action_result.dart';
import '../../core/errors/app_failure.dart';
import '../../core/time/local_date.dart';
import '../../domain/habit/habit.dart';
import '../../domain/journey/arc_weeks.dart';
import '../../domain/weekly_focus/weekly_focus.dart';
import '../../domain/weekly_focus/weekly_focus_service.dart';
import '../../domain/weekly_focus/weekly_focus_suggestion.dart';
import '../review/weekly_review_controller.dart';

/// Bumped after a focus change was stored, so every screen that shows a
/// focus (Today, the Weekly Review) re-reads it (Phase 13G). Only the focus
/// read model listens: a focus change never re-runs Today's entry-point
/// checks (close-out, achievement sync), so it writes nothing else.
final weeklyFocusChangedProvider = NotifierProvider<WeeklyFocusChanged, int>(
  WeeklyFocusChanged.new,
);

class WeeklyFocusChanged extends Notifier<int> {
  @override
  int build() => 0;

  void changed() => state++;
}

/// The stored focus rows of one Arc, as read once.
final class ArcFocus {
  const ArcFocus({required this.sessionId, required this.rows});

  /// The Arc these rows belong to; a screen showing another Arc ignores
  /// them.
  final int sessionId;

  /// Every row, chosen and cleared, by week.
  final List<WeeklyFocus> rows;

  /// The habit in focus in [week], or null for no focus or a cleared one
  /// (WF-8: a cleared row reads as "no focus" everywhere).
  String? habitIn(int week) {
    for (final row in rows) {
      if (row.week == week) return row.habitId;
    }
    return null;
  }
}

/// The focus rows of Arc [sessionId]: **read-only** (WF-A6), one
/// `WeeklyFocusService.focusOf` per load. Re-reads when the Arc changes
/// ([arcRefreshProvider]: Restart, Resume, Pause, an edit), at midnight
/// ([dayChangedProvider]) and after a focus change
/// ([weeklyFocusChangedProvider]). Keyed by the Arc, so a replaced or
/// deleted Arc's rows are never shown for another.
final weeklyFocusRowsProvider = FutureProvider.autoDispose
    .family<ArcFocus, int>((ref, sessionId) async {
      ref
        ..watch(arcRefreshProvider)
        ..watch(dayChangedProvider)
        ..watch(weeklyFocusChangedProvider);
      final rows = await ref
          .watch(weeklyFocusServiceProvider)
          .focusOf(sessionId);
      return ArcFocus(sessionId: sessionId, rows: List.unmodifiable(rows));
    });

/// What the focus picker shows for the current week (spec § 7.2): built
/// from the Weekly Review's read model and the stored focus, in memory.
final class WeeklyFocusPickerModel {
  const WeeklyFocusPickerModel({
    required this.sessionId,
    required this.today,
    required this.week,
    required this.habits,
    required this.stored,
    required this.storedOff,
    required this.suggestion,
  });

  /// The picker for the week containing [source]'s date, or null when no
  /// focus can be chosen on it ([WeeklyFocusRules.currentWeek]: not an
  /// active Arc's challenge date, or a paused one). [focus] must be the
  /// rows of [source]'s Arc.
  static WeeklyFocusPickerModel? of(WeeklyReviewSource source, ArcFocus focus) {
    final history = source.history;
    final session = history.session;
    if (focus.sessionId != session.id) return null;
    if (session.participationStartDate == null) return null;
    final (:week, :blocker) = WeeklyFocusRules.currentWeek(
      session,
      history.today,
    );
    if (week == null || blocker != null) return null;
    final habits = history.records.habits;
    final storedId = focus.habitIn(week);
    final stored = storedId == null ? null : habits.habit(storedId);
    return WeeklyFocusPickerModel(
      sessionId: session.id,
      today: history.today,
      week: source.weeks.week(week),
      // WF-4: only habits on today, in their display order.
      habits: List.unmodifiable([
        for (final habit in habits.habits)
          if (habits.configOn(habit, history.today).enabled) habit,
      ]),
      stored: stored,
      storedOff:
          stored != null && !habits.configOn(stored, history.today).enabled,
      suggestion: WeeklyFocusSuggestion.of(
        history,
        currentWeek: week,
        weeks: source.weeks,
      ),
    );
  }

  /// The Arc the picker was opened for: every request names it.
  final int sessionId;

  /// The date the picker describes.
  final LocalDate today;

  /// The week shown: every request names its number (WF-7 a).
  final ArcWeek week;

  /// The habits on today, in display order: the only choices.
  final List<Habit> habits;

  /// The stored focus of [week], or null (none, or cleared).
  final Habit? stored;

  /// [stored] is turned off today: shown, never offered, never cleared by
  /// itself.
  final bool storedOff;

  /// Room to grow of the last complete week, if any; a label only.
  final WeeklyFocusSuggestion? suggestion;

  int get weekNumber => week.number;

  /// The draft the picker starts with: the stored focus when it can be
  /// chosen today, else nothing. Never the suggestion.
  String? get initialDraft => stored == null || storedOff ? null : stored!.id;
}

/// The outcome of one Save or Clear in the picker.
sealed class WeeklyFocusOutcome {
  const WeeklyFocusOutcome();
}

/// Stored (or already in effect: nothing written, nothing to write).
final class WeeklyFocusDone extends WeeklyFocusOutcome {
  const WeeklyFocusDone(this.change);

  final WeeklyFocusChange change;
}

/// Refused by the rules inside the transaction: nothing written.
final class WeeklyFocusBlocked extends WeeklyFocusOutcome {
  const WeeklyFocusBlocked(this.refused);

  final WeeklyFocusRefused refused;
}

/// A storage error or a missing Arc: nothing written; the draft stays.
final class WeeklyFocusFailed extends WeeklyFocusOutcome {
  const WeeklyFocusFailed(this.failure);

  final AppFailure failure;
}

/// Save and Clear through the canonical [WeeklyFocusService] only (no UI
/// writes to the database). Each request names the Arc and the week the
/// picker showed, so a stale request is refused by the service, never
/// redirected to another Arc or week. Nothing is retried by itself.
///
/// Created from a [WidgetRef] when the picker opens, so a request still
/// completes if the screen that opened it goes away.
final class WeeklyFocusActions {
  WeeklyFocusActions(WidgetRef ref)
    : _service = ref.read(weeklyFocusServiceProvider),
      _changed = ref.read(weeklyFocusChangedProvider.notifier);

  final WeeklyFocusService _service;
  final WeeklyFocusChanged _changed;

  Future<WeeklyFocusOutcome> choose({
    required int sessionId,
    required int week,
    required String habitId,
  }) => _run(
    () => _service.choose(
      sessionId: sessionId,
      shownWeek: week,
      habitId: habitId,
    ),
  );

  Future<WeeklyFocusOutcome> clear({
    required int sessionId,
    required int week,
  }) => _run(() => _service.clear(sessionId: sessionId, shownWeek: week));

  Future<WeeklyFocusOutcome> _run(
    Future<WeeklyFocusChange> Function() body,
  ) async {
    final result = await runAction('weekly_focus', body);
    switch (result) {
      case ActionFailure(:final failure):
        return WeeklyFocusFailed(failure);
      case ActionSuccess(value: final WeeklyFocusRefused refused):
        return WeeklyFocusBlocked(refused);
      case ActionSuccess(:final value):
        // Today and the Weekly Review re-read the stored focus: no other
        // data is read for it, and nothing else is written.
        _changed.changed();
        return WeeklyFocusDone(value);
    }
  }
}
