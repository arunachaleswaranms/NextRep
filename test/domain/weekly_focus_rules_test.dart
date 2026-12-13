import 'package:flutter_test/flutter_test.dart';
import 'package:nextrep/core/time/local_date.dart';
import 'package:nextrep/domain/habit/habit.dart';
import 'package:nextrep/domain/habit/habit_config.dart';
import 'package:nextrep/domain/weekly_focus/weekly_focus.dart';
import 'package:nextrep/domain/winter_arc/winter_arc_session.dart';

/// Phase 13F: the pure Weekly Focus rules (WEEKLY_FOCUS_SPEC §§ 3–5), on
/// in-memory Arcs. The real-database scenarios are in
/// test/data/weekly_focus_test.dart. All data is synthetic.

final _start = LocalDate(2026, 9, 7);

WinterArcSession _rolling({
  WinterArcStatus status = WinterArcStatus.active,
  List<ArcFreeze> freezes = const [],
  LocalDate? closedOn,
}) => WinterArcSession(
  id: 1,
  kind: ArcKind.rolling92,
  startDate: _start,
  endDate: WinterArcRules.endDateFor(_start)
      .addDays(ArcFreezeRules.closedPausedDays(freezes)),
  status: status,
  createdAt: DateTime(2026, 9, 6),
  startedAt: DateTime(2026, 9, 7, 8),
  participationStartDate: status == WinterArcStatus.setup ? null : _start,
  freezes: freezes,
  closedOn: closedOn,
);

final _habits = HabitHistory(
  habits: [
    Habit(
      id: 'water',
      title: 'Water Intake',
      type: HabitType.count,
      target: 8,
      minimumTarget: 3,
      unit: 'glasses',
      iconKey: 'water',
      enabled: true,
      sortOrder: 0,
      createdAt: DateTime(2026, 9, 6),
    ),
    Habit(
      id: 'reading',
      title: 'Reading',
      type: HabitType.duration,
      target: 20,
      minimumTarget: 5,
      unit: 'min',
      iconKey: 'learning',
      enabled: false,
      sortOrder: 1,
      createdAt: DateTime(2026, 9, 6),
    ),
  ],
  revisions: const [],
);

WeeklyFocusChange _decide(
  WinterArcSession session,
  LocalDate today, {
  required int shownWeek,
  String? habitId = 'water',
  List<WeeklyFocus> focus = const [],
  LocalDate? lastActivityDate,
  DateTime? latestRecordedAt,
}) => WeeklyFocusRules.decide(
  WeeklyFocusFacts(
    session: session,
    habits: _habits,
    focus: focus,
    lastActivityDate: lastActivityDate,
    latestRecordedAt: latestRecordedAt,
  ),
  shownWeek: shownWeek,
  habitId: habitId,
  today: today,
  now: DateTime(today.year, today.month, today.day, 12),
);

Matcher _refused(WeeklyFocusBlocker blocker) =>
    isA<WeeklyFocusRefused>().having((r) => r.blocker, 'blocker', blocker);

LocalDate _dayN(int n) => _start.addDays(n - 1);

void main() {
  test('the week of each challenge day, Week 13 with its eighth day', () {
    final arc = _rolling();
    for (final (day, week) in [
      (1, 1),
      (7, 1),
      (8, 2),
      (84, 12),
      (85, 13),
      (92, 13),
    ]) {
      expect(WeeklyFocusRules.currentWeek(arc, _dayN(day)), (
        week: week,
        blocker: null,
      ), reason: 'Day $day');
      expect(
        _decide(arc, _dayN(day), shownWeek: week),
        isA<WriteWeeklyFocus>(),
      );
    }
  });

  test('setup, completed and ended Arcs: never, on any date', () {
    for (final arc in [
      _rolling(status: WinterArcStatus.setup),
      _rolling(status: WinterArcStatus.completed),
      _rolling(status: WinterArcStatus.ended, closedOn: _dayN(10)),
    ]) {
      for (final day in [1, 10, 50]) {
        expect(
          _decide(arc, _dayN(day), shownWeek: (day - 1) ~/ 7 + 1),
          _refused(WeeklyFocusBlocker.notActive),
        );
      }
    }
  });

  test('before the start (a clock moved back) names the start; after the '
      'last day is no challenge day', () {
    final arc = _rolling();
    final before = _decide(arc, _start.addDays(-1), shownWeek: 1);
    expect(before, _refused(WeeklyFocusBlocker.clockBehindHistory));
    expect((before as WeeklyFocusRefused).availableOn, _start);
    expect(
      _decide(arc, _dayN(93), shownWeek: 13),
      _refused(WeeklyFocusBlocker.notChallengeDay),
    );
  });

  test('a seasonal late join: the join week is writable, nothing before the '
      'join date', () {
    final season = WinterArcSession(
      id: 2,
      kind: ArcKind.seasonalWinter,
      startDate: LocalDate(2026, 10, 1),
      endDate: LocalDate(2026, 12, 31),
      status: WinterArcStatus.active,
      createdAt: DateTime(2026, 10, 19),
      startedAt: DateTime(2026, 10, 20, 9),
      participationStartDate: LocalDate(2026, 10, 20),
    );
    expect(
      WeeklyFocusRules.currentWeek(season, LocalDate(2026, 10, 20)).week,
      3,
    );
    expect(
      _decide(season, LocalDate(2026, 10, 20), shownWeek: 3),
      isA<WriteWeeklyFocus>(),
    );
    final early = _decide(season, LocalDate(2026, 10, 16), shownWeek: 3);
    expect(early, _refused(WeeklyFocusBlocker.clockBehindHistory));
    expect((early as WeeklyFocusRefused).availableOn, LocalDate(2026, 10, 20));
  });

  test('a scheduled pause allows; an open pause refuses; after a resume the '
      'week number continues', () {
    final scheduled = _rolling(
      freezes: [ArcFreeze(frozenFrom: _dayN(6), requestedAt: DateTime(2026))],
    );
    expect(_decide(scheduled, _dayN(5), shownWeek: 1), isA<WriteWeeklyFocus>());
    expect(
      _decide(scheduled, _dayN(6), shownWeek: 1),
      _refused(WeeklyFocusBlocker.paused),
    );
    final resumed = _rolling(
      freezes: [
        ArcFreeze(
          frozenFrom: _dayN(6),
          resumedOn: _dayN(9),
          requestedAt: DateTime(2026),
          resumedAt: DateTime(2026, 9, 15),
        ),
      ],
    );
    // 15 Sep is now Day 6, still Week 1.
    expect(WeeklyFocusRules.currentWeek(resumed, _dayN(9)).week, 1);
  });

  test('the evidence guard, in order, each naming its date where known', () {
    final arc = _rolling();
    final today = _dayN(7);
    final behind = _decide(
      arc,
      today,
      shownWeek: 1,
      lastActivityDate: _dayN(8),
    );
    expect(behind, _refused(WeeklyFocusBlocker.clockBehindHistory));
    expect((behind as WeeklyFocusRefused).availableOn, _dayN(8));

    final latest = DateTime(2026, 9, 13, 12, 0, 1);
    final instant = _decide(arc, today, shownWeek: 1, latestRecordedAt: latest);
    expect(instant, _refused(WeeklyFocusBlocker.clockBehindLatestWrite));
    expect((instant as WeeklyFocusRefused).notBefore, latest);
    // The same second is not earlier.
    expect(
      _decide(
        arc,
        today,
        shownWeek: 1,
        latestRecordedAt: DateTime(2026, 9, 13, 12, 0, 0, 900),
      ),
      isA<WriteWeeklyFocus>(),
    );

    for (final habit in ['water', null]) {
      final later = _decide(
        arc,
        today,
        shownWeek: 1,
        focus: [
          WeeklyFocus(week: 4, habitId: habit, changedAt: DateTime(2026)),
        ],
      );
      expect(later, _refused(WeeklyFocusBlocker.laterWeekRecorded));
      expect((later as WeeklyFocusRefused).availableOn, _dayN(22));
    }
  });

  test('a later week whose dates are not known yet names no date', () {
    // Paused from Day 6 with no end: Week 3's first date is unknown. (A
    // later row with an open pause can only come from a restore.)
    final arc = _rolling(
      freezes: [ArcFreeze(frozenFrom: _dayN(6), requestedAt: DateTime(2026))],
    );
    final later = _decide(
      arc,
      _dayN(5),
      shownWeek: 1,
      focus: [WeeklyFocus(week: 3, habitId: null, changedAt: DateTime(2026))],
    );
    expect(later, _refused(WeeklyFocusBlocker.laterWeekRecorded));
    expect((later as WeeklyFocusRefused).availableOn, isNull);
  });

  test('habits: unknown or off today are refused; unchanged requests', () {
    final arc = _rolling();
    expect(
      _decide(arc, _dayN(2), shownWeek: 1, habitId: 'custom_x'),
      _refused(WeeklyFocusBlocker.habitNotFound),
    );
    expect(
      _decide(arc, _dayN(2), shownWeek: 1, habitId: 'reading'),
      _refused(WeeklyFocusBlocker.habitOff),
    );
    final stored = [
      WeeklyFocus(week: 1, habitId: 'water', changedAt: DateTime(2026, 9, 7)),
    ];
    expect(
      _decide(arc, _dayN(2), shownWeek: 1, focus: stored),
      isA<WeeklyFocusUnchanged>(),
    );
    expect(
      _decide(arc, _dayN(2), shownWeek: 1, habitId: null),
      isA<WeeklyFocusUnchanged>(),
      reason: 'nothing to clear',
    );
    final clear = _decide(
      arc,
      _dayN(2),
      shownWeek: 1,
      habitId: null,
      focus: stored,
    );
    expect(
      (clear as WriteWeeklyFocus).focus,
      WeeklyFocus(week: 1, habitId: null, changedAt: DateTime(2026, 9, 8, 12)),
    );
  });
}
