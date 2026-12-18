import 'package:intl/intl.dart';

import '../../core/errors/app_failure.dart';
import '../../core/time/local_date.dart';
import '../../domain/journey/arc_weeks.dart';
import '../../domain/weekly_focus/weekly_focus.dart';
import '../arc_pause/pause_labels.dart';
import '../review/review_labels.dart';

/// Every word Weekly Focus shows or speaks (WEEKLY_FOCUS_SPEC § 7; Phase
/// 13G, for owner sign-off at Gate 13G). Nothing here calls a past week's
/// focus locked, final, permanent or irreversible (WF-5, WF-A21): the
/// guarantee is only that NextRep never offers to change it.
abstract final class WeeklyFocusCopy {
  // Today's focus row (spec § 7.1).

  /// The row before a focus is chosen.
  static const chooseRow = 'Choose a focus for this week (optional)';

  /// Its accessibility label (spec § 7.1).
  static String chooseRowSpoken(int week) =>
      'Choose a focus habit for Week $week, optional';

  /// "This week's focus: Reading", "… Reading (off)".
  static String chosenRow(String habit, {required bool off}) =>
      "This week's focus: ${withOff(habit, off: off)}";

  /// "Week 3 focus: Reading, turned off today".
  static String chosenRowSpoken(int week, String habit, {required bool off}) =>
      'Week $week focus: $habit${off ? ', turned off today' : ''}';

  static const change = 'Change';
  static const changeHint = "change this week's focus";
  static const chooseHint = "choose this week's focus";

  /// On the paused card, read-only (spec § 7.1): "Week 3 focus: Reading".
  static String pausedRow(int week, String habit, {required bool off}) =>
      'Week $week focus: ${withOff(habit, off: off)}';

  /// "Reading (off)" when the habit is off today (spec § 5).
  static String withOff(String habit, {required bool off}) =>
      off ? '$habit (off)' : habit;

  // The Focus chip on the habit's card.

  static const chip = 'FOCUS';

  /// Added to the habit card's spoken label.
  static const chipSpoken = "this week's focus";

  // The picker (spec § 7.2).

  static String pickerTitle(int week) => 'Focus for Week $week';

  /// "Days 15–21 · Thu 15 Oct – Wed 21 Oct" (the review's own date range).
  static String pickerRange(ArcWeek week) =>
      'Days ${week.firstDay}–${week.lastDay} · ${weekDateRange(week)}';

  /// "Days 15 to 21. Thursday 15 October to Wednesday 21 October."
  static String pickerRangeSpoken(ArcWeek week) {
    final first = week.firstDate;
    final last = week.lastDate;
    final dates = switch ((first, last)) {
      (final f?, final l?) => ' ${_long(f)} to ${_long(l)}.',
      _ => '',
    };
    return 'Days ${week.firstDay} to ${week.lastDay}.$dates';
  }

  /// Always visible (class C: it prevents reading a focus as a goal or a
  /// reward; spec § 7.2).
  static const explanation =
      'No reward, no goal change: it just stays at the top of your mind.';

  /// The suggestion's label: "Suggested from Week 2".
  static String suggestedFrom(int week) => 'Suggested from Week $week';

  /// The saved focus is off today: it stays, never cleared or replaced by
  /// itself (spec § 5).
  static String currentOff(String habit) =>
      '$habit is your focus this week but is turned off today. It stays '
      'your focus unless you choose another habit or clear it.';

  static const noHabitOn =
      'No habit is on today, so there is nothing to choose.';

  static const habitsHeading = 'Habits on today';
  static const close = 'Close';
  static const clear = 'Clear focus';
  static const save = 'Save focus';
  static const saving = 'Saving…';
  static const clearing = 'Clearing…';

  /// Confirmation after a save: "Week 3 focus: Reading".
  static String saved(int week, String habit) => 'Week $week focus: $habit';

  /// Confirmation after a clear.
  static String cleared(int week) => 'Week $week focus cleared';

  /// Why a change was refused, and from when it can work again where a
  /// date is known (WF-7, spec § 7.2). Every refusal wrote nothing.
  static String refusal(
    WeeklyFocusRefused refused, {
    required int shownWeek,
    required LocalDate today,
    String? habit,
    bool use24HourTime = false,
  }) => switch (refused.blocker) {
    WeeklyFocusBlocker.notActive =>
      "This Arc isn't running any more, so its focus can't be changed. "
          '$_nothing',
    WeeklyFocusBlocker.paused =>
      'Your Arc is paused today. You can change the focus again after you '
          'resume. $_nothing',
    WeeklyFocusBlocker.notChallengeDay =>
      "Today isn't one of your Arc's challenge days, so the focus can't be "
          'changed. $_nothing',
    WeeklyFocusBlocker.weekChanged =>
      'The date changed while this was open, so Week $shownWeek is no '
          "longer this week. Close this to see this week's focus. $_nothing",
    WeeklyFocusBlocker.clockBehindHistory => switch (refused.availableOn) {
      final on? =>
        "Your phone's date is earlier than a day already recorded in this "
            'Arc (${pauseDate(on, today: today)}). You can change the focus '
            'again from then. $_nothing',
      null =>
        "Your phone's date is earlier than a day already recorded in this "
            'Arc. $_nothing',
    },
    WeeklyFocusBlocker.clockBehindLatestWrite => switch (refused.notBefore) {
      final at? =>
        "Your phone's clock is earlier than the last change saved in this "
            'Arc (${_instant(at, today, use24HourTime)}). You can change the '
            'focus again from then. $_nothing',
      null =>
        "Your phone's clock is earlier than the last change saved in this "
            'Arc. $_nothing',
    },
    WeeklyFocusBlocker.laterWeekRecorded => switch (refused.availableOn) {
      final on? =>
        'A focus is already recorded for a later week, which starts '
            "${pauseDate(on, today: today)}, so your phone's date may be set "
            'back. You can change the focus again from then. $_nothing',
      null =>
        'A focus is already recorded for a later week, so your phone\'s '
            'date may be set back. $_nothing',
    },
    WeeklyFocusBlocker.habitNotFound =>
      'That habit is no longer in this Arc. Choose another. $_nothing',
    WeeklyFocusBlocker.habitOff =>
      "${habit ?? 'That habit'} is turned off today, so it can't be chosen. "
          'Choose another habit. $_nothing',
  };

  /// A storage error, or the Arc gone (deleted or replaced by a restore).
  static String failure(AppFailure failure) => switch (failure) {
    DomainFailure(rule: DomainRule.sessionNotFound) =>
      'This Arc is no longer on this device. $_nothing',
    _ => "Couldn't save the focus. $_nothing Please try again.",
  };

  // The Weekly Review's focus row (spec § 7.3).

  /// "Focus this week: Reading", "… Reading (off)".
  static String reviewHeading(String habit, {required bool off}) =>
      'Focus this week: ${withOff(habit, off: off)}';

  /// The Review row's accessibility label (spec § 8: the week and the
  /// habit), then its visible second line: "Week 3 focus: Reading, turned
  /// off today. 5 of 7 days, today not counted yet." [detail] is
  /// [ReviewFocusRow.spokenDetail]'s, said with commas.
  static String reviewRowSpoken(
    int week,
    String habit, {
    required bool off,
    required String detail,
  }) => '${chosenRowSpoken(week, habit, off: off)}. $detail.';

  /// The review's own per-habit tally: "5 of 7 days".
  static String tally(int completed, int applicable) =>
      '$completed of $applicable ${applicable == 1 ? 'day' : 'days'}';

  /// Added while today is open in the week (it counts once it ends).
  static const todayNotCounted = 'today not counted yet';
  static const todayNotCountedAlone = 'Today not counted yet';
  static const noFinishedDays = 'No finished days yet';
  static const offOnFinishedDays = 'Not on for any finished day this week';

  static const _nothing = 'Nothing was changed.';

  static String _long(LocalDate date) =>
      DateFormat('EEEE d MMMM').format(date.toLocalDateTime());

  /// "Thu 22 Oct, 2:05 PM" (or "14:05"), in the device's time zone.
  static String _instant(DateTime at, LocalDate today, bool use24HourTime) {
    final local = at.toLocal();
    final time = DateFormat(use24HourTime ? 'HH:mm' : 'h:mm a').format(local);
    return '${pauseDate(LocalDate.fromDateTime(local), today: today)}, $time';
  }
}
