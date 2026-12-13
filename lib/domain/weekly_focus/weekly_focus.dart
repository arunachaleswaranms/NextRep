import '../../core/time/local_date.dart';
import '../habit/habit_config.dart';
import '../journey/arc_weeks.dart';
import '../winter_arc/arc_clock_guard.dart';
import '../winter_arc/winter_arc_session.dart';

/// The focus of one Arc week (WEEKLY_FOCUS_SPEC, schema v8): the habit
/// the user chose to give extra attention that week, or a **cleared**
/// focus ([habitId] null), which every screen shows as "no focus" (WF-8).
///
/// Keyed by the Arc week number, never by a date: the week's dates always
/// come from the Arc ([ArcWeeks]), so a pause never moves a focus to other
/// days. A focus earns nothing and changes no rule (WF-2).
final class WeeklyFocus {
  const WeeklyFocus({
    required this.week,
    required this.habitId,
    required this.changedAt,
  });

  /// The Arc week, `1..13`.
  final int week;

  /// The habit in focus, or null for a cleared focus.
  final String? habitId;

  /// The last choose, replace or clear. Evidence for the rollback guard
  /// (WF-7 c), and never compared with the week's dates.
  final DateTime changedAt;

  bool get isCleared => habitId == null;

  @override
  bool operator ==(Object other) =>
      other is WeeklyFocus &&
      other.week == week &&
      other.habitId == habitId &&
      other.changedAt.millisecondsSinceEpoch ~/ 1000 ==
          changedAt.millisecondsSinceEpoch ~/ 1000;

  @override
  int get hashCode =>
      Object.hash(week, habitId, changedAt.millisecondsSinceEpoch ~/ 1000);

  @override
  String toString() => 'WeeklyFocus(week $week, ${habitId ?? 'cleared'})';
}

/// Why a focus change was refused. Nothing was written.
enum WeeklyFocusBlocker {
  /// The Arc is in setup, completed or ended (WF-3, WF-A2, § 5.1 S9).
  /// A completed or ended Arc is history for good, whatever the clock.
  notActive,

  /// Today is a paused date: a paused Arc is read-only (F6, WF-A3).
  paused,

  /// Today is not a participating date of the Arc (before it starts,
  /// before a seasonal join, or after its last day).
  notChallengeDay,

  /// The week the screen showed is no longer the week containing today
  /// (midnight passed into another week, or the clock moved): WF-7 (a).
  weekChanged,

  /// Today is before a recorded date of the Arc (its participation
  /// start, its latest activity or its latest resume): WF-7 (b).
  /// [WeeklyFocusRefused.availableOn] is that date.
  clockBehindHistory,

  /// The device's clock is earlier, to the second, than the latest
  /// instant anything of the Arc was written (including the `changedAt` of
  /// chosen and cleared focus rows): WF-7 (c).
  /// [WeeklyFocusRefused.notBefore] is that instant.
  clockBehindLatestWrite,

  /// A focus row, chosen or cleared, exists for a later week: WF-7 (d).
  /// [WeeklyFocusRefused.availableOn] is that week's first date, when
  /// known.
  laterWeekRecorded,

  /// The habit is not one of the Arc's habits.
  habitNotFound,

  /// The habit is not on today (WF-4, WF-A4).
  habitOff,
}

/// The outcome of a focus request, decided by [WeeklyFocusRules] inside
/// the repository's transaction.
sealed class WeeklyFocusChange {
  const WeeklyFocusChange();
}

/// Writes [focus]: an insert (choose), or an update in place of the
/// week's row (replace or clear). The only write a focus ever makes.
final class WriteWeeklyFocus extends WeeklyFocusChange {
  const WriteWeeklyFocus(this.focus);

  final WeeklyFocus focus;
}

/// Nothing to write: the request is already in effect (the same habit is
/// already the week's focus, or a clear of a week with no focus).
final class WeeklyFocusUnchanged extends WeeklyFocusChange {
  const WeeklyFocusUnchanged();
}

/// Refused: nothing is written. [availableOn] or [notBefore] say from
/// when a change can work again, where a date is known.
final class WeeklyFocusRefused extends WeeklyFocusChange {
  const WeeklyFocusRefused(this.blocker, {this.availableOn, this.notBefore});

  final WeeklyFocusBlocker blocker;

  /// The first local date on which the refused change could work again
  /// ([WeeklyFocusBlocker.clockBehindHistory], and
  /// [WeeklyFocusBlocker.laterWeekRecorded] when that week is dated).
  final LocalDate? availableOn;

  /// The latest recorded instant the clock is behind
  /// ([WeeklyFocusBlocker.clockBehindLatestWrite]).
  final DateTime? notBefore;

  @override
  String toString() => 'WeeklyFocusRefused(${blocker.name})';
}

/// What `WeeklyFocusRepository.change` reads about an Arc inside its
/// transaction.
final class WeeklyFocusFacts {
  const WeeklyFocusFacts({
    required this.session,
    required this.habits,
    required this.focus,
    this.lastActivityDate,
    this.latestRecordedAt,
  });

  final WinterArcSession session;

  /// The Arc's habits with their dated revisions.
  final HabitHistory habits;

  /// Every focus row of the Arc, chosen and cleared.
  final List<WeeklyFocus> focus;

  /// The latest date of any activity row (never a goal revision, never a
  /// focus: WF-6).
  final LocalDate? lastActivityDate;

  /// The latest instant anything of the Arc was written, focus rows
  /// included, or null.
  final DateTime? latestRecordedAt;
}

/// The pure rules of Weekly Focus (WEEKLY_FOCUS_SPEC §§ 3–5): which week
/// can be written, and the evidence guard against a clock moved back.
/// They read only their arguments.
///
/// **What they promise** (WF-5, Gate 13A G10b): only the week containing
/// today, of an active Arc on one of its challenge dates, is ever written;
/// a completed or ended Arc never is; and a write is refused whenever
/// stored evidence shows the clock moved back (WF-7 b–d). They can't
/// detect a rollback that contradicts nothing stored: a clock set back
/// into the previous week, after the latest stored write, with nothing
/// stored since that week ended, makes that week current again (§ 5.1 S1,
/// S6). Offline, no week can be finalized irreversibly.
abstract final class WeeklyFocusRules {
  /// The week a focus can be written in on [today], or the reason none
  /// can. Checks the Arc and the date only (WF-3), not the evidence guard.
  static ({int? week, WeeklyFocusBlocker? blocker}) currentWeek(
    WinterArcSession session,
    LocalDate today,
  ) {
    if (session.status != WinterArcStatus.active ||
        session.participationStartDate == null) {
      return (week: null, blocker: WeeklyFocusBlocker.notActive);
    }
    if (session.isFrozenOn(today)) {
      return (week: null, blocker: WeeklyFocusBlocker.paused);
    }
    if (!session.isParticipatingOn(today)) {
      return (week: null, blocker: WeeklyFocusBlocker.notChallengeDay);
    }
    final week = ArcWeeks.weekOf(session.dayNumberOf(today)!);
    // An active Arc on one of its participating dates is always in progress
    // in that week; checked anyway, so that no other status is ever written.
    if (ArcWeeks.of(session, today).week(week).status !=
        ArcWeekStatus.inProgress) {
      return (week: null, blocker: WeeklyFocusBlocker.notChallengeDay);
    }
    return (week: week, blocker: null);
  }

  /// Choose, replace ([habitId] set) or clear ([habitId] null) the focus
  /// of the week the screen showed ([shownWeek]), on [today] at [now].
  ///
  /// In order, refused (nothing written) when:
  /// 1. today is before an active Arc's participation start
  ///    ([WeeklyFocusBlocker.clockBehindHistory], naming that date), or
  ///    today's week can't be written ([currentWeek]: WF-3);
  /// 2. [shownWeek] is not today's week (WF-7 a);
  /// 3. the clock guard refuses ([ArcClockGuard]: WF-7 b);
  /// 4. [now] is in an earlier second than the latest recorded instant
  ///    (WF-7 c);
  /// 5. a focus row, chosen or cleared, exists for a later week (WF-7 d);
  /// 6. the habit isn't one of the Arc's, or isn't on today (WF-4).
  ///
  /// Then [WeeklyFocusUnchanged] when nothing would change (the same habit
  /// again; a clear of a week with no focus or an already cleared one),
  /// else [WriteWeeklyFocus] for today's week with [now].
  static WeeklyFocusChange decide(
    WeeklyFocusFacts facts, {
    required int shownWeek,
    required String? habitId,
    required LocalDate today,
    required DateTime now,
  }) {
    final session = facts.session;
    // An active Arc was started (or joined) on its participation start, so
    // a date before it proves the clock moved back.
    if (session.status == WinterArcStatus.active &&
        session.participationStartDate != null &&
        today.isBefore(session.participationStart)) {
      return WeeklyFocusRefused(
        WeeklyFocusBlocker.clockBehindHistory,
        availableOn: session.participationStart,
      );
    }
    final (:week, :blocker) = currentWeek(session, today);
    if (blocker != null) return WeeklyFocusRefused(blocker);
    if (week != shownWeek) {
      return const WeeklyFocusRefused(WeeklyFocusBlocker.weekChanged);
    }

    final guard = ArcClockGuard.check(
      session: session,
      lastActivityDate: facts.lastActivityDate,
      today: today,
    );
    if (guard is ClockGuardBehind) {
      return WeeklyFocusRefused(
        WeeklyFocusBlocker.clockBehindHistory,
        availableOn: guard.earliestSafe,
      );
    }
    if (facts.latestRecordedAt case final latest?
        when _beforeSecond(now, latest)) {
      return WeeklyFocusRefused(
        WeeklyFocusBlocker.clockBehindLatestWrite,
        notBefore: latest,
      );
    }
    int? laterWeek;
    for (final row in facts.focus) {
      if (row.week > week! && (laterWeek == null || row.week < laterWeek)) {
        laterWeek = row.week;
      }
    }
    if (laterWeek != null) {
      return WeeklyFocusRefused(
        WeeklyFocusBlocker.laterWeekRecorded,
        availableOn: session.dateOfDay(ArcWeeks.firstDayOf(laterWeek)),
      );
    }

    if (habitId != null) {
      final habit = facts.habits.habit(habitId);
      if (habit == null) {
        return const WeeklyFocusRefused(WeeklyFocusBlocker.habitNotFound);
      }
      if (!facts.habits.configOn(habit, today).enabled) {
        return const WeeklyFocusRefused(WeeklyFocusBlocker.habitOff);
      }
    }

    WeeklyFocus? stored;
    for (final row in facts.focus) {
      if (row.week == week) stored = row;
    }
    if (stored?.habitId == habitId) return const WeeklyFocusUnchanged();
    return WriteWeeklyFocus(
      WeeklyFocus(week: week!, habitId: habitId, changedAt: now),
    );
  }

  /// Whether instant [a] is in an earlier second than [b] (instants are
  /// stored with one-second precision).
  static bool _beforeSecond(DateTime a, DateTime b) =>
      a.millisecondsSinceEpoch ~/ 1000 < b.millisecondsSinceEpoch ~/ 1000;
}
