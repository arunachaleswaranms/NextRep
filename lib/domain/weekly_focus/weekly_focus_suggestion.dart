import '../journey/arc_weeks.dart';
import '../progress/arc_history.dart';
import '../review/weekly_review.dart';

/// The Weekly Focus picker's suggestion (WEEKLY_FOCUS_SPEC § 7.2, WF-11):
/// the **Room to grow** habit of the last complete Arc week before the
/// current one, exactly as that week's Weekly Review shows it.
///
/// Nothing new is computed or scored: the review's own read model
/// ([WeeklyReview.roomToGrow], with its own rules of at least 3 settled
/// days, 3 applicable days, one completion and a strictly better habit)
/// decides. No AI, no randomness, nothing stored. A suggestion is a label
/// in the picker; it is never selected for the user.
final class WeeklyFocusSuggestion {
  const WeeklyFocusSuggestion({required this.habitId, required this.fromWeek});

  /// The habit Room to grow named.
  final String habitId;

  /// The complete week whose review named it.
  final int fromWeek;

  /// The suggestion for [currentWeek] on [history]'s date, or null when:
  ///
  /// * no week before [currentWeek] is complete (Week 1; a Seasonal join
  ///   week, whose earlier weeks are before joining);
  /// * the last complete week has no Room to grow (fewer than 3 settled
  ///   days, a quiet week with no completion, no clearly better habit);
  /// * that habit isn't on today (WF-4), or is no longer in the Arc.
  ///
  /// Only the **last** complete week is consulted: an older week's Room to
  /// grow is not carried forward.
  ///
  /// [weeks], when given, must be `ArcWeeks.of(history.session,
  /// history.today)`.
  static WeeklyFocusSuggestion? of(
    ArcHistory history, {
    required int currentWeek,
    ArcWeeks? weeks,
  }) {
    final arcWeeks = weeks ?? ArcWeeks.of(history.session, history.today);
    int? last;
    for (final week in arcWeeks.weeks) {
      if (week.number < currentWeek && week.status == ArcWeekStatus.complete) {
        last = week.number;
      }
    }
    if (last == null) return null;
    final grow = WeeklyReview.fromHistory(
      history,
      last,
      weeks: arcWeeks,
    ).roomToGrow;
    if (grow == null) return null;
    final habits = history.records.habits;
    final habit = habits.habit(grow.habit.id);
    if (habit == null || !habits.configOn(habit, history.today).enabled) {
      return null;
    }
    return WeeklyFocusSuggestion(habitId: habit.id, fromWeek: last);
  }
}
