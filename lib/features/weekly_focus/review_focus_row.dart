import 'package:flutter/material.dart';

import '../../domain/habit/habit_config.dart';
import '../../domain/review/weekly_review.dart';
import 'weekly_focus_copy.dart';
import 'weekly_focus_tile.dart';

/// The Weekly Review's focus row (WEEKLY_FOCUS_SPEC § 7.3; Phase 13G),
/// under the week's statistics: "Focus this week: Reading" and the
/// review's **own** per-habit tally for it ("5 of 7 days · today not
/// counted yet"), so it always agrees with the habit list below (WF-A16).
/// Nothing is recomputed here and the summary is unchanged.
///
/// [onChange] is set only for the active Arc's current week (the picker's
/// week); every other week, a paused week and a finished Arc's weeks are
/// read-only. A week without a focus shows nothing, except the current
/// week, which offers to choose one. Reading it writes nothing.
class ReviewFocusRow extends StatelessWidget {
  const ReviewFocusRow({
    super.key,
    required this.review,
    required this.habits,
    required this.habitId,
    this.onChange,
  });

  final WeeklyReview review;

  /// The Arc's habits (names, and on / off on the review's date).
  final HabitHistory habits;

  /// The week's focus, or null (none, or a cleared row).
  final String? habitId;

  /// Opens the picker; null for a read-only week.
  final VoidCallback? onChange;

  /// The second line: the review's tally for [habitId]'s habit, and
  /// whether today is still open (spec § 7.3).
  static String detail(WeeklyReview review, String habitId) =>
      _detail(review, habitId, ' · ');

  /// [detail] as the screen reader says it: commas, not the "·".
  static String spokenDetail(WeeklyReview review, String habitId) =>
      _detail(review, habitId, ', ');

  static String _detail(WeeklyReview review, String habitId, String joiner) {
    final open = review.today != null;
    HabitWeekTally? tally;
    for (final t in review.habits) {
      if (t.habit.id == habitId) tally = t;
    }
    final suffix = open ? '$joiner${WeeklyFocusCopy.todayNotCounted}' : '';
    if (tally != null) {
      return '${WeeklyFocusCopy.tally(tally.completedDays, tally.applicableDays)}'
          '$suffix';
    }
    if (review.countedDays == 0) {
      return open
          ? WeeklyFocusCopy.todayNotCountedAlone
          : WeeklyFocusCopy.noFinishedDays;
    }
    return '${WeeklyFocusCopy.offOnFinishedDays}$suffix';
  }

  @override
  Widget build(BuildContext context) {
    final id = habitId;
    final habit = id == null ? null : habits.habit(id);
    final week = review.number;
    if (habit == null) {
      final choose = onChange;
      if (choose == null) return const SizedBox.shrink();
      return WeeklyFocusTile(
        key: const ValueKey('review-weekly-focus'),
        focusKey: null,
        title: WeeklyFocusCopy.chooseRow,
        spoken: WeeklyFocusCopy.chooseRowSpoken(week),
        tapHint: WeeklyFocusCopy.chooseHint,
        onTap: choose,
      );
    }
    final off = !habits.configOn(habit, review.date).enabled;
    final title = WeeklyFocusCopy.reviewHeading(habit.title, off: off);
    final line = detail(review, habit.id);
    return WeeklyFocusTile(
      key: const ValueKey('review-weekly-focus'),
      focusKey: habit.id,
      title: title,
      detail: line,
      // The week, the habit, off today, the tally and whether today is
      // counted (spec § 8), as one node.
      spoken: WeeklyFocusCopy.reviewRowSpoken(
        week,
        habit.title,
        off: off,
        detail: spokenDetail(review, habit.id),
      ),
      actionLabel: onChange == null ? null : WeeklyFocusCopy.change,
      tapHint: WeeklyFocusCopy.changeHint,
      onTap: onChange,
    );
  }
}
