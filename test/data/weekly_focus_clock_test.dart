import 'dart:async';

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:flutter_test/flutter_test.dart';
import 'package:nextrep/core/database/app_database.dart';
import 'package:nextrep/core/time/local_date.dart';
import 'package:nextrep/domain/progress/habit_progress_rules.dart';
import 'package:nextrep/domain/weekly_focus/weekly_focus.dart';

import '../support/fakes.dart';
import '../support/review_db.dart';

/// Phase 13F, independent review F1: a Weekly Focus write reads the clock
/// inside its database transaction, after the stored evidence, so a request
/// that waits behind another transaction is judged by the time at which it
/// runs, never by the time at which it was made.
///
/// Each test holds a real Drift transaction, makes a request that queues
/// behind it, moves the fake clock while it waits, and then releases it.
/// All data is synthetic. The Arc starts on Monday 7 September 2026 (Day
/// 1); Week 1 is Days 1–7, Week 2 starts on Day 8 (14 Sep).

DateTime _day(int n, [int hour = 9, int minute = 0, int second = 0]) =>
    DateTime(2026, 9, 6 + n, hour, minute, second);

typedef _Ctx = ({TestApp app, int arc});

Future<_Ctx> _started() async {
  final app = TestApp(memoryDatabase(), FakeClock(_day(1, 8)));
  addTearDown(app.db.close);
  await app.winterArc.beginSetup();
  final arc = await app.winterArc.startWinterArc();
  return (app: app, arc: arc.id);
}

Future<List<WeeklyFocusRow>> _rows(AppDatabase db) => (db.select(
  db.weeklyFocuses,
)..orderBy([(f) => OrderingTerm.asc(f.weekNumber)])).get();

Matcher _refused(WeeklyFocusBlocker blocker) =>
    isA<WeeklyFocusRefused>().having((r) => r.blocker, 'blocker', blocker);

/// Another database operation in progress: a real transaction that has
/// started and holds the database until [release].
final class _Held {
  _Held._(this._release, this._done);

  final Completer<void> _release;
  final Future<void> _done;

  static Future<_Held> start(AppDatabase db) async {
    final entered = Completer<void>();
    final release = Completer<void>();
    final done = db.transaction(() async {
      await db.customSelect('SELECT 1').get();
      entered.complete();
      await release.future;
    });
    await entered.future;
    return _Held._(release, done);
  }

  Future<void> release() async {
    _release.complete();
    await _done;
  }
}

/// Runs [request] while another transaction holds the database. Once the
/// request is proven to be waiting, [whileWaiting] moves the clock; then
/// the hold is released and the request's result returned.
Future<WeeklyFocusChange> _delayed(
  TestApp app,
  Future<WeeklyFocusChange> Function() request,
  void Function() whileWaiting,
) async {
  final held = await _Held.start(app.db);
  var finished = false;
  final result = request()..whenComplete(() => finished = true);
  // Let the request run as far as it can: up to the database lock.
  for (var i = 0; i < 50; i++) {
    await Future<void>.delayed(Duration.zero);
  }
  expect(finished, isFalse, reason: 'the request waits for the database');
  whileWaiting();
  await held.release();
  return result;
}

Future<void> _glass(TestApp app) => app.tracking.perform(
  habitId: 'water',
  action: HabitAction.increment,
  date: app.clock.today(),
);

void main() {
  group('a request delayed across midnight into Week 2 is refused '
      '(weekChanged) and writes nothing', () {
    test('choose', () async {
      final c = await _started();
      c.app.clock.current = _day(7, 23, 59, 30);
      final before = await snapshotAll(c.app.db);
      final result = await _delayed(
        c.app,
        () => c.app.weeklyFocus.choose(
          sessionId: c.arc,
          shownWeek: 1,
          habitId: 'water',
        ),
        () => c.app.clock.current = _day(8, 0, 0, 5),
      );
      expect(result, _refused(WeeklyFocusBlocker.weekChanged));
      expect(await _rows(c.app.db), isEmpty);
      expect(await snapshotAll(c.app.db), before, reason: 'nothing written');
    });

    test('replace', () async {
      final c = await _started();
      c.app.clock.current = _day(3, 10);
      await c.app.weeklyFocus.choose(
        sessionId: c.arc,
        shownWeek: 1,
        habitId: 'water',
      );
      c.app.clock.current = _day(7, 23, 59, 30);
      final before = await snapshotAll(c.app.db);
      final result = await _delayed(
        c.app,
        () => c.app.weeklyFocus.choose(
          sessionId: c.arc,
          shownWeek: 1,
          habitId: 'workout',
        ),
        () => c.app.clock.current = _day(8, 0, 0, 5),
      );
      expect(result, _refused(WeeklyFocusBlocker.weekChanged));
      final row = (await _rows(c.app.db)).single;
      expect((row.weekNumber, row.habitId), (1, 'water'));
      expect(row.changedAt, _day(3, 10));
      expect(await snapshotAll(c.app.db), before, reason: 'nothing written');
    });

    test('clear', () async {
      final c = await _started();
      c.app.clock.current = _day(3, 10);
      await c.app.weeklyFocus.choose(
        sessionId: c.arc,
        shownWeek: 1,
        habitId: 'water',
      );
      c.app.clock.current = _day(7, 23, 59, 30);
      final before = await snapshotAll(c.app.db);
      final result = await _delayed(
        c.app,
        () => c.app.weeklyFocus.clear(sessionId: c.arc, shownWeek: 1),
        () => c.app.clock.current = _day(8, 0, 0, 5),
      );
      expect(result, _refused(WeeklyFocusBlocker.weekChanged));
      final row = (await _rows(c.app.db)).single;
      expect((row.weekNumber, row.habitId), (1, 'water'));
      expect(row.changedAt, _day(3, 10));
      expect(await snapshotAll(c.app.db), before, reason: 'nothing written');
    });
  });

  group('a clock rollback while the request waits is judged against the '
      'stored evidence (WF-7)', () {
    test('back before the latest recorded instant: refused '
        '(clockBehindLatestWrite), naming it; nothing written', () async {
      final c = await _started();
      c.app.clock.current = _day(5, 12);
      await c.app.weeklyFocus.choose(
        sessionId: c.arc,
        shownWeek: 1,
        habitId: 'water',
      );
      c.app.clock.current = _day(5, 13);
      final before = await snapshotAll(c.app.db);
      final result = await _delayed(
        c.app,
        () => c.app.weeklyFocus.choose(
          sessionId: c.arc,
          shownWeek: 1,
          habitId: 'workout',
        ),
        () => c.app.clock.current = _day(5, 11),
      );
      expect(result, _refused(WeeklyFocusBlocker.clockBehindLatestWrite));
      expect((result as WeeklyFocusRefused).notBefore, _day(5, 12));
      expect(await snapshotAll(c.app.db), before, reason: 'nothing written');
    });

    test('back before the latest activity date: refused '
        '(clockBehindHistory), naming it; nothing written', () async {
      final c = await _started();
      c.app.clock.current = _day(5, 9);
      await _glass(c.app);
      c.app.clock.current = _day(5, 13);
      final before = await snapshotAll(c.app.db);
      final result = await _delayed(
        c.app,
        () => c.app.weeklyFocus.choose(
          sessionId: c.arc,
          shownWeek: 1,
          habitId: 'water',
        ),
        () => c.app.clock.current = _day(4, 13),
      );
      expect(result, _refused(WeeklyFocusBlocker.clockBehindHistory));
      expect(
        (result as WeeklyFocusRefused).availableOn,
        LocalDate.fromDateTime(_day(5)),
      );
      expect(await snapshotAll(c.app.db), before, reason: 'nothing written');
    });
  });

  group('a legitimate delayed request within the same week succeeds, '
      'stamped with the time at which it ran', () {
    test('choose', () async {
      final c = await _started();
      c.app.clock.current = _day(3, 10);
      final result = await _delayed(
        c.app,
        () => c.app.weeklyFocus.choose(
          sessionId: c.arc,
          shownWeek: 1,
          habitId: 'water',
        ),
        () => c.app.clock.current = _day(3, 10, 5),
      );
      expect(result, isA<WriteWeeklyFocus>());
      final row = (await _rows(c.app.db)).single;
      expect((row.weekNumber, row.habitId), (1, 'water'));
      expect(row.changedAt, _day(3, 10, 5));
    });

    test('replace and clear, across midnight within Week 1', () async {
      final c = await _started();
      c.app.clock.current = _day(3, 10);
      await c.app.weeklyFocus.choose(
        sessionId: c.arc,
        shownWeek: 1,
        habitId: 'water',
      );
      c.app.clock.current = _day(5, 23, 59, 30);
      final replaced = await _delayed(
        c.app,
        () => c.app.weeklyFocus.choose(
          sessionId: c.arc,
          shownWeek: 1,
          habitId: 'workout',
        ),
        () => c.app.clock.current = _day(6, 0, 0, 5),
      );
      expect(replaced, isA<WriteWeeklyFocus>());
      var row = (await _rows(c.app.db)).single;
      expect((row.habitId, row.changedAt), ('workout', _day(6, 0, 0, 5)));

      c.app.clock.current = _day(6, 9);
      final cleared = await _delayed(
        c.app,
        () => c.app.weeklyFocus.clear(sessionId: c.arc, shownWeek: 1),
        () => c.app.clock.current = _day(6, 9, 1),
      );
      expect(cleared, isA<WriteWeeklyFocus>());
      row = (await _rows(c.app.db)).single;
      expect((row.habitId, row.changedAt), (null, _day(6, 9, 1)));
    });
  });
}
