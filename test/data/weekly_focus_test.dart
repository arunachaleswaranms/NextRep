import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:flutter_test/flutter_test.dart';
import 'package:nextrep/core/database/app_database.dart';
import 'package:nextrep/core/errors/app_failure.dart';
import 'package:nextrep/core/time/local_date.dart';
import 'package:nextrep/data/drift_arc_activity_repository.dart';
import 'package:nextrep/domain/habit/habit_edit.dart';
import 'package:nextrep/domain/progress/habit_progress_rules.dart';
import 'package:nextrep/domain/weekly_focus/weekly_focus.dart';
import 'package:nextrep/domain/winter_arc/arc_pause_service.dart';

import '../support/arcs.dart';
import '../support/fakes.dart';
import '../support/restart_support.dart';
import '../support/review_db.dart';

/// Phase 13F: Weekly Focus storage and its evidence guard against the
/// real Drift database, through the real service (WEEKLY_FOCUS_SPEC §§ 3,
/// 5, 9). All data is synthetic.
///
/// The Arc starts on Monday 7 September 2026 (Day 1). Week 1 is Days 1–7
/// (7–13 Sep), Week 2 Days 8–14.

/// Day [n] of the Arc at [hour]:[minute] (without a pause).
DateTime _day(int n, [int hour = 9, int minute = 0]) =>
    DateTime(2026, 9, 6 + n, hour, minute);

LocalDate _date(int n) => LocalDate.fromDateTime(_day(n));

typedef _Ctx = ({TestApp app, int arc});

Future<_Ctx> _started() async {
  final app = TestApp(memoryDatabase(), FakeClock(_day(1, 8)));
  addTearDown(app.db.close);
  await app.winterArc.beginSetup();
  final arc = await app.winterArc.startWinterArc();
  return (app: app, arc: arc.id);
}

ArcPauseService _pauses(TestApp app) => ArcPauseService(
  sessions: app.sessions,
  activity: DriftArcActivityRepository(app.db),
  clock: app.clock,
);

Future<List<WeeklyFocusRow>> _rows(AppDatabase db) =>
    (db.select(db.weeklyFocuses)..orderBy([
          (f) => OrderingTerm.asc(f.sessionId),
          (f) => OrderingTerm.asc(f.weekNumber),
        ]))
        .get();

/// Every table but `weekly_focus`, for "nothing else changed" checks.
Future<DbSnapshot> _others(AppDatabase db) async =>
    (await snapshotAll(db))..remove('weekly_focus');

Matcher _refused(WeeklyFocusBlocker blocker) =>
    isA<WeeklyFocusRefused>().having((r) => r.blocker, 'blocker', blocker);

Future<WeeklyFocusChange> _choose(_Ctx c, int week, String habit) =>
    c.app.weeklyFocus.choose(sessionId: c.arc, shownWeek: week, habitId: habit);

Future<WeeklyFocusChange> _clear(_Ctx c, int week) =>
    c.app.weeklyFocus.clear(sessionId: c.arc, shownWeek: week);

/// Logs one glass of water today, through the real tracking service.
Future<void> _glass(TestApp app) => app.tracking.perform(
  habitId: 'water',
  action: HabitAction.increment,
  date: app.clock.today(),
);

/// Asserts [request] is refused with [blocker] and writes nothing at all.
Future<WeeklyFocusRefused> _expectRefused(
  TestApp app,
  Future<WeeklyFocusChange> Function() request,
  WeeklyFocusBlocker blocker,
) async {
  final before = await snapshotAll(app.db);
  final result = await request();
  expect(result, _refused(blocker));
  expect(await snapshotAll(app.db), before, reason: 'nothing written');
  return result as WeeklyFocusRefused;
}

void main() {
  group('choose, replace and clear the current week (WF-A1, WF-8)', () {
    test('choose inserts one row for the week, keyed by week number', () async {
      final c = await _started();
      c.app.clock.current = _day(3, 10);
      final result = await _choose(c, 1, 'water');
      expect(result, isA<WriteWeeklyFocus>());
      final rows = await _rows(c.app.db);
      expect(rows, hasLength(1));
      expect(rows.single.sessionId, c.arc);
      expect(rows.single.weekNumber, 1);
      expect(rows.single.habitId, 'water');
      expect(rows.single.changedAt, _day(3, 10));
      expect(await c.app.weeklyFocus.habitInFocus(c.arc, 1), 'water');
    });

    test('replace updates the same row in place', () async {
      final c = await _started();
      c.app.clock.current = _day(3, 10);
      await _choose(c, 1, 'water');
      c.app.clock.current = _day(4, 11);
      expect(await _choose(c, 1, 'workout'), isA<WriteWeeklyFocus>());
      final rows = await _rows(c.app.db);
      expect(rows, hasLength(1));
      expect(rows.single.habitId, 'workout');
      expect(rows.single.changedAt, _day(4, 11));
    });

    test('clear keeps a cleared row with a new changedAt; every read shows '
        'no focus', () async {
      final c = await _started();
      c.app.clock.current = _day(3, 10);
      await _choose(c, 1, 'water');
      c.app.clock.current = _day(5, 12);
      expect(await _clear(c, 1), isA<WriteWeeklyFocus>());
      final rows = await _rows(c.app.db);
      expect(rows, hasLength(1), reason: 'a clear does not delete the row');
      expect(rows.single.habitId, isNull);
      expect(rows.single.changedAt, _day(5, 12));
      expect(await c.app.weeklyFocus.habitInFocus(c.arc, 1), isNull);
      final focus = await c.app.weeklyFocus.focusOf(c.arc);
      expect(focus.single.isCleared, isTrue);
      // A cleared week can be chosen again.
      c.app.clock.current = _day(6, 9);
      await _choose(c, 1, 'workout');
      expect(await c.app.weeklyFocus.habitInFocus(c.arc, 1), 'workout');
    });

    test('a repeated request changes nothing, not even changedAt', () async {
      final c = await _started();
      c.app.clock.current = _day(3, 10);
      await _choose(c, 1, 'water');
      c.app.clock.current = _day(3, 11);
      final before = await snapshotAll(c.app.db);
      expect(await _choose(c, 1, 'water'), isA<WeeklyFocusUnchanged>());
      expect(await snapshotAll(c.app.db), before);
      await _clear(c, 1);
      final cleared = await snapshotAll(c.app.db);
      c.app.clock.current = _day(3, 12);
      expect(await _clear(c, 1), isA<WeeklyFocusUnchanged>());
      expect(await snapshotAll(c.app.db), cleared);
    });

    test('clearing a week with no focus writes nothing', () async {
      final c = await _started();
      c.app.clock.current = _day(2, 10);
      final before = await snapshotAll(c.app.db);
      expect(await _clear(c, 1), isA<WeeklyFocusUnchanged>());
      expect(await snapshotAll(c.app.db), before);
      expect(await _rows(c.app.db), isEmpty);
    });

    test('concurrent requests run one at a time; the last one wins', () async {
      final c = await _started();
      c.app.clock.current = _day(3, 10);
      final results = await Future.wait([
        _choose(c, 1, 'water'),
        _choose(c, 1, 'workout'),
        _clear(c, 1),
        _choose(c, 1, 'learning'),
      ]);
      expect(results.whereType<WeeklyFocusRefused>(), isEmpty);
      final rows = await _rows(c.app.db);
      expect(rows.single.habitId, 'learning');
    });

    test('reading writes nothing (WF-A6)', () async {
      final c = await _started();
      c.app.clock.current = _day(3, 10);
      await _choose(c, 1, 'water');
      final before = await snapshotAll(c.app.db);
      await c.app.weeklyFocus.focusOf(c.arc);
      await c.app.weeklyFocus.habitInFocus(c.arc, 1);
      await c.app.weeklyFocus.habitInFocus(c.arc, 2);
      expect(await snapshotAll(c.app.db), before);
    });
  });

  group('only the week containing today is written (WF-3, WF-A2)', () {
    test('a week the screen showed that is no longer current', () async {
      final c = await _started();
      c.app.clock.current = _day(3, 10);
      for (final week in [2, 3, 13]) {
        await _expectRefused(
          c.app,
          () => _choose(c, week, 'water'),
          WeeklyFocusBlocker.weekChanged,
        );
      }
      // Midnight passed while the screen still showed Week 1.
      c.app.clock.current = _day(8, 0, 1);
      await _expectRefused(
        c.app,
        () => _choose(c, 1, 'water'),
        WeeklyFocusBlocker.weekChanged,
      );
      await _expectRefused(
        c.app,
        () => _clear(c, 1),
        WeeklyFocusBlocker.weekChanged,
      );
      expect(await _choose(c, 2, 'water'), isA<WriteWeeklyFocus>());
    });

    test('a completed Arc is never written, whatever the clock (S9)', () async {
      final app = TestApp(memoryDatabase(), FakeClock(_day(1)));
      addTearDown(app.db.close);
      final arc = await runFirstArc(app);
      final c = (app: app, arc: arc.id);
      for (final when in [
        DateTime(2026, 10, 1, 9),
        DateTime(2026, 9, 30, 9), // Day 92, by the clock
        DateTime(2026, 7, 3, 9), // Day 3, by the clock
      ]) {
        app.clock.current = when;
        for (final week in [1, 13]) {
          await _expectRefused(
            app,
            () => _choose(c, week, 'water'),
            WeeklyFocusBlocker.notActive,
          );
          await _expectRefused(
            app,
            () => _clear(c, week),
            WeeklyFocusBlocker.notActive,
          );
        }
      }
    });

    test('an ended Arc is never written; Restart copies no focus and the '
        'ended Arc keeps its rows (S9, WF-9, WF-A9)', () async {
      final c = await _started();
      c.app.clock.current = _day(3, 10);
      await _glass(c.app);
      await _choose(c, 1, 'water');
      c.app.clock.current = _day(10, 9);
      await _glass(c.app);
      await _choose(c, 2, 'workout');
      final outcome = await restartNow(c.app, c.arc);
      final rows = await _rows(c.app.db);
      expect(rows.map((r) => (r.sessionId, r.weekNumber, r.habitId)), [
        (c.arc, 1, 'water'),
        (c.arc, 2, 'workout'),
      ]);
      expect(await c.app.weeklyFocus.focusOf(outcome.started.id), isEmpty);
      for (final when in [_day(10, 12), _day(3, 12)]) {
        c.app.clock.current = when;
        await _expectRefused(
          c.app,
          () => _choose(c, 2, 'water'),
          WeeklyFocusBlocker.notActive,
        );
      }
      // The new Arc starts without a focus, in its own Week 1.
      c.app.clock.current = _day(10, 13);
      final fresh = (app: c.app, arc: outcome.started.id);
      expect(await _choose(fresh, 1, 'water'), isA<WriteWeeklyFocus>());
    });

    test('deleting an Arc deletes its focus rows, chosen and cleared, and '
        'nothing else (WF-10, WF-A9)', () async {
      final c = await _started();
      c.app.clock.current = _day(3, 10);
      await _glass(c.app);
      await _choose(c, 1, 'water');
      c.app.clock.current = _day(9, 10);
      await _glass(c.app);
      await _choose(c, 2, 'water');
      await _clear(c, 2);
      final outcome = await restartNow(c.app, c.arc);
      c.app.clock.current = _day(9, 11);
      final fresh = (app: c.app, arc: outcome.started.id);
      await _choose(fresh, 1, 'workout');
      expect(await _rows(c.app.db), hasLength(3));
      await c.app.winterArc.deleteFinishedArc(c.arc);
      final rows = await _rows(c.app.db);
      expect(rows.single.sessionId, outcome.started.id);
      expect(
        await c.app.db.customSelect('PRAGMA foreign_key_check').get(),
        isEmpty,
      );
    });

    test('an Arc in setup is never written', () async {
      final app = TestApp(memoryDatabase(), FakeClock(_day(1, 8)));
      addTearDown(app.db.close);
      final setup = await app.winterArc.beginSetup();
      await _expectRefused(
        app,
        () => app.weeklyFocus.choose(
          sessionId: setup.id,
          shownWeek: 1,
          habitId: 'water',
        ),
        WeeklyFocusBlocker.notActive,
      );
    });

    test('an unknown Arc is refused as not found', () async {
      final c = await _started();
      await expectLater(
        c.app.weeklyFocus.choose(sessionId: 999, shownWeek: 1, habitId: 'x'),
        throwsA(
          isA<DomainFailure>().having(
            (f) => f.rule,
            'rule',
            DomainRule.sessionNotFound,
          ),
        ),
      );
    });

    test('after the last day, before the Arc is closed out', () async {
      final app = TestApp(memoryDatabase(), FakeClock(_day(1)));
      addTearDown(app.db.close);
      await app.winterArc.beginSetup();
      final arc = await app.winterArc.startWinterArc();
      // Day 93 by the clock: no challenge date, whatever the stored status.
      app.clock.current = DateTime(2026, 12, 8, 9);
      await _expectRefused(
        app,
        () => app.weeklyFocus.choose(
          sessionId: arc.id,
          shownWeek: 13,
          habitId: 'water',
        ),
        WeeklyFocusBlocker.notChallengeDay,
      );
    });
  });

  group('pauses (F6, WF-A3, WF-A8)', () {
    test('a scheduled pause allows changes until it starts; a paused Arc '
        'refuses them; after Resume the same week keeps its focus', () async {
      final c = await _started();
      final pauses = _pauses(c.app);
      c.app.clock.current = _day(5, 9);
      await pauses.pause(sessionId: c.arc, frozenFrom: _date(6));
      // Scheduled, not started: still Day 5 of Week 1.
      expect(await _choose(c, 1, 'water'), isA<WriteWeeklyFocus>());
      for (final paused in [_date(6), _date(7)]) {
        c.app.clock.current = DateTime(
          paused.year,
          paused.month,
          paused.day,
          10,
        );
        await _expectRefused(
          c.app,
          () => _choose(c, 1, 'workout'),
          WeeklyFocusBlocker.paused,
        );
        await _expectRefused(
          c.app,
          () => _clear(c, 1),
          WeeklyFocusBlocker.paused,
        );
        expect(await c.app.weeklyFocus.habitInFocus(c.arc, 1), 'water');
      }
      // Resumed on 14 Sep: Day 6 now falls on that date, still Week 1.
      c.app.clock.current = DateTime(2026, 9, 14, 9);
      await pauses.resume(sessionId: c.arc, on: LocalDate(2026, 9, 14));
      final session = (await c.app.sessions.sessionById(c.arc))!;
      expect(session.dayNumberOf(LocalDate(2026, 9, 14)), 6);
      expect(await c.app.weeklyFocus.habitInFocus(c.arc, 1), 'water');
      expect(await _choose(c, 1, 'workout'), isA<WriteWeeklyFocus>());
      expect((await _rows(c.app.db)).single.weekNumber, 1);
    });
  });

  group('habits (WF-4, WF-A4, WF-A7)', () {
    test('only habits of the Arc that are on today', () async {
      final c = await _started();
      c.app.clock.current = _day(2, 9);
      await _expectRefused(
        c.app,
        () => _choose(c, 1, 'custom_unknown'),
        WeeklyFocusBlocker.habitNotFound,
      );
      // Turned off from tomorrow: still on today.
      await c.app.tracking.editHabit(
        habitId: 'learning',
        edit: const HabitEdit(enabled: false),
        date: _date(2),
      );
      expect(await _choose(c, 1, 'learning'), isA<WriteWeeklyFocus>());
      c.app.clock.current = _day(3, 9);
      await _choose(c, 1, 'workout');
      await _expectRefused(
        c.app,
        () => _choose(c, 1, 'learning'),
        WeeklyFocusBlocker.habitOff,
      );
    });

    test('a focus turned off later stays the focus; a rename changes no '
        'row', () async {
      final c = await _started();
      c.app.clock.current = _day(2, 9);
      await _choose(c, 1, 'workout');
      final before = await _rows(c.app.db);
      await c.app.tracking.editHabit(
        habitId: 'workout',
        edit: const HabitEdit(title: 'Strength', enabled: false),
        date: _date(2),
      );
      c.app.clock.current = _day(4, 9);
      expect(await _rows(c.app.db), before);
      expect(await c.app.weeklyFocus.habitInFocus(c.arc, 1), 'workout');
    });

    test('the composite reference: a chosen row needs a habit of its Arc; '
        'a cleared row needs none; deleting the habit cascades', () async {
      final c = await _started();
      final db = c.app.db;
      Future<void> insert(int week, String? habit) => db
          .into(db.weeklyFocuses)
          .insert(
            WeeklyFocusesCompanion.insert(
              sessionId: c.arc,
              weekNumber: week,
              habitId: Value(habit),
              changedAt: _day(1),
            ),
          );
      await expectLater(insert(1, 'custom_unknown'), throwsA(anything));
      await insert(1, null);
      await insert(2, 'water');
      await expectLater(insert(14, null), throwsA(anything));
      await expectLater(insert(0, null), throwsA(anything));
      await db.customStatement(
        "DELETE FROM habits WHERE session_id = ? AND id = 'water'",
        [c.arc],
      );
      final rows = await _rows(db);
      expect(rows.map((r) => r.weekNumber), [1]);
    });
  });

  group('a focus is configuration only (WF-2, WF-6, WF-A5, WF-A11)', () {
    test('choose, replace and clear change no other table, and never the '
        'last activity date', () async {
      final c = await _started();
      c.app.clock.current = _day(3, 9);
      await _glass(c.app);
      await completeHabit(c.app, 'workout');
      final activity = DriftArcActivityRepository(c.app.db);
      final lastActivity = await activity.lastActivityDate(c.arc);
      final others = await _others(c.app.db);
      for (final (minute, request) in [
        (10, () => _choose(c, 1, 'water')),
        (20, () => _choose(c, 1, 'workout')),
        (30, () => _clear(c, 1)),
        (40, () => _choose(c, 1, 'learning')),
      ]) {
        c.app.clock.current = _day(3, 10, minute);
        expect(await request(), isA<WriteWeeklyFocus>());
        expect(await _others(c.app.db), others);
        expect(await activity.lastActivityDate(c.arc), lastActivity);
      }
      // Writing a focus on a later day doesn't make that day "lived".
      c.app.clock.current = _day(5, 9);
      await _choose(c, 1, 'water');
      expect(await activity.lastActivityDate(c.arc), _date(3));
    });

    test('the latest recorded instant sees chosen and cleared rows', () async {
      final c = await _started();
      c.app.clock.current = _day(3, 10);
      await _choose(c, 1, 'water');
      expect(await queryLatestRecordedInstant(c.app.db, c.arc), _day(3, 10));
      c.app.clock.current = _day(4, 18, 30);
      await _clear(c, 1);
      expect(
        await queryLatestRecordedInstant(c.app.db, c.arc),
        _day(4, 18, 30),
      );
    });
  });

  group('clock rollback (§ 5.1, WF-A10, WF-A19, WF-A20)', () {
    test('S1 (documented limitation): back into Week 1 after the latest '
        'write, with nothing stored in Week 2, is Week 1 again and is '
        'accepted as a change to Week 1', () async {
      final c = await _started();
      c.app.clock.current = _day(3, 10);
      await _choose(c, 1, 'water');
      c.app.clock.current = _day(8, 9); // Week 2 begins; nothing stored.
      c.app.clock.current = _day(7, 12);
      expect(await _choose(c, 1, 'workout'), isA<WriteWeeklyFocus>());
      final rows = await _rows(c.app.db);
      expect(rows.single.weekNumber, 1);
      expect(rows.single.habitId, 'workout');
    });

    test('S2: any activity in Week 2 refuses, naming its date', () async {
      final c = await _started();
      c.app.clock.current = _day(3, 10);
      await _choose(c, 1, 'water');
      c.app.clock.current = _day(8, 9);
      await _glass(c.app);
      c.app.clock.current = _day(7, 23);
      final refusal = await _expectRefused(
        c.app,
        () => _choose(c, 1, 'workout'),
        WeeklyFocusBlocker.clockBehindHistory,
      );
      expect(refusal.availableOn, _date(8));
    });

    test('S3: a Week 2 focus refuses a change to Week 1', () async {
      final c = await _started();
      c.app.clock.current = _day(3, 10);
      await _choose(c, 1, 'water');
      c.app.clock.current = _day(8, 9);
      await _choose(c, 2, 'water');
      c.app.clock.current = _day(7, 23);
      final refusal = await _expectRefused(
        c.app,
        () => _choose(c, 1, 'workout'),
        WeeklyFocusBlocker.clockBehindLatestWrite,
      );
      expect(refusal.notBefore, _day(8, 9));
    });

    test('S4 and WF-A20: a cleared Week 2 focus still refuses', () async {
      final c = await _started();
      c.app.clock.current = _day(3, 10);
      await _choose(c, 1, 'water');
      c.app.clock.current = _day(8, 9);
      await _choose(c, 2, 'water');
      c.app.clock.current = _day(8, 10);
      await _clear(c, 2);
      c.app.clock.current = _day(7, 23);
      final refusal = await _expectRefused(
        c.app,
        () => _clear(c, 1),
        WeeklyFocusBlocker.clockBehindLatestWrite,
      );
      expect(refusal.notBefore, _day(8, 10));
    });

    test('WF-7 (d) on its own: a row of a later week, chosen or cleared, '
        'refuses even when its changedAt contradicts nothing (as after a '
        'time-zone change or a restore)', () async {
      for (final habit in ['water', null]) {
        final c = await _started();
        c.app.clock.current = _day(3, 10);
        await _choose(c, 1, 'water');
        await c.app.db
            .into(c.app.db.weeklyFocuses)
            .insert(
              WeeklyFocusesCompanion.insert(
                sessionId: c.arc,
                weekNumber: 3,
                habitId: Value(habit),
                changedAt: _day(2, 8),
              ),
            );
        c.app.clock.current = _day(4, 9);
        final refusal = await _expectRefused(
          c.app,
          () => _choose(c, 1, 'workout'),
          WeeklyFocusBlocker.laterWeekRecorded,
        );
        expect(refusal.availableOn, _date(15), reason: 'Week 3 starts Day 15');
      }
    });

    test('S5: back to Day 7 before the time of the latest write', () async {
      final c = await _started();
      c.app.clock.current = _day(7, 20);
      await _choose(c, 1, 'water');
      c.app.clock.current = _day(8, 9);
      c.app.clock.current = _day(7, 10);
      final refusal = await _expectRefused(
        c.app,
        () => _choose(c, 1, 'workout'),
        WeeklyFocusBlocker.clockBehindLatestWrite,
      );
      expect(refusal.notBefore, _day(7, 20));
    });

    test('S6 (documented limitation): back to the day a pause was '
        'requested, after the request, is that day again and is '
        'accepted', () async {
      final c = await _started();
      final pauses = _pauses(c.app);
      c.app.clock.current = _day(7, 9);
      await pauses.pause(sessionId: c.arc, frozenFrom: _date(8));
      c.app.clock.current = _day(10, 9); // three dates paused
      c.app.clock.current = _day(7, 12);
      expect(await _choose(c, 1, 'water'), isA<WriteWeeklyFocus>());
    });

    test('S7: back to before the pause request', () async {
      final c = await _started();
      final pauses = _pauses(c.app);
      c.app.clock.current = _day(7, 9);
      await pauses.pause(sessionId: c.arc, frozenFrom: _date(8));
      c.app.clock.current = _day(7, 8);
      final refusal = await _expectRefused(
        c.app,
        () => _choose(c, 1, 'water'),
        WeeklyFocusBlocker.clockBehindLatestWrite,
      );
      expect(refusal.notBefore, _day(7, 9));
    });

    test('S8: back to before the latest resume, naming its date', () async {
      final c = await _started();
      final pauses = _pauses(c.app);
      c.app.clock.current = _day(6, 9);
      await pauses.pause(sessionId: c.arc, frozenFrom: _date(7));
      // Resumed on 15 Sep, which becomes Day 7.
      c.app.clock.current = DateTime(2026, 9, 15, 9);
      await pauses.resume(sessionId: c.arc, on: LocalDate(2026, 9, 15));
      c.app.clock.current = _day(6, 23);
      final refusal = await _expectRefused(
        c.app,
        () => _choose(c, 1, 'water'),
        WeeklyFocusBlocker.clockBehindHistory,
      );
      expect(refusal.availableOn, LocalDate(2026, 9, 15));
    });

    test('before the participation start, naming it', () async {
      final c = await _started();
      c.app.clock.current = DateTime(2026, 9, 6, 23);
      final refusal = await _expectRefused(
        c.app,
        () => _choose(c, 1, 'water'),
        WeeklyFocusBlocker.clockBehindHistory,
      );
      expect(refusal.availableOn, _date(1));
    });

    test('S10: a rollback within the current week that contradicts nothing '
        'is allowed', () async {
      final c = await _started();
      c.app.clock.current = _day(3, 10);
      await _choose(c, 1, 'water');
      c.app.clock.current = _day(5, 9);
      c.app.clock.current = _day(4, 9);
      expect(await _choose(c, 1, 'workout'), isA<WriteWeeklyFocus>());
    });
  });
}
