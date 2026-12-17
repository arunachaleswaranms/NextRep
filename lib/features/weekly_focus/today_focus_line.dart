import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/theme/winter_tokens.dart';
import '../../domain/journey/arc_weeks.dart';
import '../../domain/progress/day_summary.dart';
import '../../domain/winter_arc/winter_arc_session.dart';
import '../review/weekly_review_controller.dart';
import 'weekly_focus_copy.dart';
import 'weekly_focus_sheet.dart';
import 'weekly_focus_state.dart';
import 'weekly_focus_tile.dart';

/// Today's Weekly Focus line (WEEKLY_FOCUS_SPEC § 7.1; Phase 13G), in the
/// place Phase 13C reserved below the hero and the This week line.
///
/// "Choose a focus for this week (optional)", or "This week's focus:
/// Reading" with Change; tapping it opens the picker. Shown only while a
/// focus can be chosen today (an active Arc's challenge date that isn't
/// paused, a scheduled pause included): never before the Arc starts, in
/// setup or on a finished Arc. Nothing is shown while its data loads, if
/// it fails, or while it still describes another date or Arc (just after
/// midnight, after a Restart). Reading it writes nothing.
class TodayFocusLine extends ConsumerWidget {
  const TodayFocusLine({super.key, required this.summary});

  /// Today as Today shows it.
  final DaySummary summary;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final model = _model(ref, summary);
    if (model == null) return const SizedBox.shrink();
    final week = model.weekNumber;
    final stored = model.stored;
    return Padding(
      padding: const EdgeInsets.only(top: WinterSpacing.sm),
      child: WeeklyFocusTile(
        key: const ValueKey('today-weekly-focus'),
        focusKey: stored?.id,
        title: stored == null
            ? WeeklyFocusCopy.chooseRow
            : WeeklyFocusCopy.chosenRow(stored.title, off: model.storedOff),
        spoken: stored == null
            ? WeeklyFocusCopy.chooseRowSpoken(week)
            : WeeklyFocusCopy.chosenRowSpoken(
                week,
                stored.title,
                off: model.storedOff,
              ),
        actionLabel: stored == null ? null : WeeklyFocusCopy.change,
        tapHint: stored == null
            ? WeeklyFocusCopy.chooseHint
            : WeeklyFocusCopy.changeHint,
        onTap: () => openWeeklyFocusPicker(context, ref, model),
      ),
    );
  }

  static WeeklyFocusPickerModel? _model(WidgetRef ref, DaySummary summary) {
    final session = summary.session;
    if (session.status != WinterArcStatus.active ||
        summary.position is! ArcInProgress) {
      return null;
    }
    final source = ref.watch(weeklyReviewSourceProvider(null)).value;
    final focus = ref.watch(weeklyFocusRowsProvider(session.id)).value;
    if (source == null || focus == null) return null;
    if (source.history.today != summary.date ||
        source.history.session.id != session.id) {
      return null;
    }
    return WeeklyFocusPickerModel.of(source, focus);
  }
}

/// The current week's focus on Today's paused card (spec § 7.1, § 5
/// "Paused"): "Week 3 focus: Reading", read-only, no action. Nothing when
/// the paused week has no focus.
class PausedFocusLine extends ConsumerWidget {
  const PausedFocusLine({super.key, required this.summary});

  final DaySummary summary;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = summary.session;
    if (session.status != WinterArcStatus.active ||
        session.participationStartDate == null) {
      return const SizedBox.shrink();
    }
    final source = ref.watch(weeklyReviewSourceProvider(null)).value;
    final focus = ref.watch(weeklyFocusRowsProvider(session.id)).value;
    if (source == null ||
        focus == null ||
        source.history.today != summary.date ||
        source.history.session.id != session.id ||
        focus.sessionId != session.id) {
      return const SizedBox.shrink();
    }
    // The current week while paused: the week of the next challenge day.
    final week = source.weeks.defaultWeek;
    if (week == null ||
        source.weeks.week(week).status != ArcWeekStatus.paused) {
      return const SizedBox.shrink();
    }
    final habits = source.history.records.habits;
    final id = focus.habitIn(week);
    final habit = id == null ? null : habits.habit(id);
    if (habit == null) return const SizedBox.shrink();
    final off = !habits.configOn(habit, summary.date).enabled;
    return Padding(
      padding: const EdgeInsets.only(top: WinterSpacing.sm),
      child: WeeklyFocusTile(
        key: const ValueKey('paused-weekly-focus'),
        card: false,
        focusKey: habit.id,
        title: WeeklyFocusCopy.pausedRow(week, habit.title, off: off),
        spoken: WeeklyFocusCopy.chosenRowSpoken(week, habit.title, off: off),
      ),
    );
  }
}

/// The habit in focus in today's week, for the Focus chip on its card;
/// null when there is none or Today isn't an active challenge date.
String? todayFocusHabitId(WidgetRef ref, DaySummary summary) {
  final session = summary.session;
  if (session.status != WinterArcStatus.active ||
      summary.position is! ArcInProgress) {
    return null;
  }
  final day = session.dayNumberOf(summary.date);
  if (day == null) return null;
  final focus = ref.watch(weeklyFocusRowsProvider(session.id)).value;
  if (focus == null || focus.sessionId != session.id) return null;
  return focus.habitIn(ArcWeeks.weekOf(day));
}
