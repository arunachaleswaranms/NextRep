import 'package:flutter_test/flutter_test.dart';
import 'package:nextrep/core/time/local_date.dart';
import 'package:nextrep/domain/habit/habit_edit.dart';
import 'package:nextrep/domain/journey/arc_weeks.dart';
import 'package:nextrep/domain/review/weekly_review.dart';
import 'package:nextrep/domain/weekly_focus/weekly_focus.dart';
import 'package:nextrep/domain/weekly_focus/weekly_focus_suggestion.dart';
import 'package:nextrep/domain/winter_arc/winter_arc_session.dart';
import 'package:nextrep/features/review/weekly_review_controller.dart';
import 'package:nextrep/features/weekly_focus/weekly_focus_state.dart';

import '../support/arcs.dart';
import '../support/fakes.dart';
import '../support/pause_support.dart';
import '../support/review_db.dart';

/// Phase 13G (WEEKLY_FOCUS_SPEC § 7.2, WF-4, WF-11): the picker's
/// suggestion, Room to grow of the last complete week, and the picker's
/// read model, over Arcs lived through the real services and Drift. Every
/// boundary of the suggestion has a test. All data is synthetic.

final _day1 = LocalDate(2028, 1, 5);
LocalDate _d(int n) => _day1.addDays(n - 1);

const _all = {'workout', 'water', 'learning', 'no_junk_food'};

TestApp _newApp() {
  final db = memoryDatabase();
  addTearDown(db.close);
  return TestApp(db, FakeClock(DateTime(2028, 1, 5, 9)));
}

/// Lives [date] with only [done] completed.
Future<void> _live(TestApp app, LocalDate date, Set<String> done) async {
  at(app, date);
  await app.lifecycle.reconcile();
  for (final id in done) {
    await completeHabit(app, id);
  }
}

/// Days [from]..[to] with [done] completed each day.
Future<void> _liveRange(TestApp app, int from, int to, Set<String> done) async {
  for (var n = from; n <= to; n++) {
    await _live(app, _d(n), done);
  }
}

Future<WeeklyReviewSource> _source(TestApp app) async =>
    WeeklyReviewSource(await app.tracking.history());

Future<WeeklyFocusSuggestion?> _suggestion(TestApp app) async {
  final source = await _source(app);
  final day = source.history.session.dayNumberOf(source.history.today)!;
  return WeeklyFocusSuggestion.of(
    source.history,
    currentWeek: ArcWeeks.weekOf(day),
    weeks: source.weeks,
  );
}

void main() {
  group('suggestion: Room to grow of the last complete week', () {
    test('Week 1 has no complete week before it: no suggestion', () async {
      final app = _newApp();
      await startRolling(app, _day1);
      await _liveRange(app, 1, 5, {'workout', 'water', 'no_junk_food'});
      at(app, _d(6));
      expect(await _suggestion(app), isNull);
    });

    test('Week 2: the habit Week 1\'s review names as Room to grow', () async {
      final app = _newApp();
      await startRolling(app, _day1);
      // Learning never done; the others every day.
      await _liveRange(app, 1, 7, {'workout', 'water', 'no_junk_food'});
      at(app, _d(8));
      final suggestion = await _suggestion(app);
      expect(suggestion?.habitId, 'learning');
      expect(suggestion?.fromWeek, 1);
      // Exactly the review's own result for that week (no new scoring).
      final source = await _source(app);
      expect(source.review(1).roomToGrow?.habit.id, suggestion?.habitId);
    });

    test('the last day of the current week still points at the previous '
        'week', () async {
      final app = _newApp();
      await startRolling(app, _day1);
      await _liveRange(app, 1, 7, {'workout', 'water', 'no_junk_food'});
      await _liveRange(app, 8, 13, _all);
      at(app, _d(14));
      expect((await _suggestion(app))?.fromWeek, 1);
    });

    test('the suggested habit is off today: no suggestion (WF-4)', () async {
      final app = _newApp();
      await startRolling(app, _day1);
      await _liveRange(app, 1, 7, {'workout', 'water', 'no_junk_food'});
      // Turned off on Day 7: effective from Day 8.
      await app.tracking.editHabit(
        habitId: 'learning',
        edit: const HabitEdit(enabled: false),
        date: _d(7),
      );
      at(app, _d(8));
      final source = await _source(app);
      expect(source.review(1).roomToGrow?.habit.id, 'learning');
      expect(await _suggestion(app), isNull);
    });

    test('a quiet week (nothing completed) has no Room to grow: no '
        'suggestion', () async {
      final app = _newApp();
      await startRolling(app, _day1);
      await _liveRange(app, 1, 7, const {});
      at(app, _d(8));
      expect(await _suggestion(app), isNull);
    });

    test('every habit equally done: no strictly better habit, no '
        'suggestion', () async {
      final app = _newApp();
      await startRolling(app, _day1);
      await _liveRange(app, 1, 7, _all);
      at(app, _d(8));
      expect(await _suggestion(app), isNull);
    });

    test(
      'a habit done on at least half its days is never Room to grow',
      () async {
        final app = _newApp();
        await startRolling(app, _day1);
        // Learning on 4 of 7 days (4/7 >= 1/2).
        await _liveRange(app, 1, 4, _all);
        await _liveRange(app, 5, 7, {'workout', 'water', 'no_junk_food'});
        at(app, _d(8));
        expect(await _suggestion(app), isNull);
      },
    );

    test('only the last complete week counts: an older Room to grow is not '
        'carried forward', () async {
      final app = _newApp();
      await startRolling(app, _day1);
      await _liveRange(app, 1, 7, {'workout', 'water', 'no_junk_food'});
      await _liveRange(app, 8, 14, _all); // Week 2: no Room to grow
      at(app, _d(15));
      final source = await _source(app);
      expect(source.review(1).roomToGrow, isNotNull);
      expect(source.review(2).roomToGrow, isNull);
      expect(await _suggestion(app), isNull);
    });

    test('a later week replaces it: Week 3 suggests from Week 2', () async {
      final app = _newApp();
      await startRolling(app, _day1);
      await _liveRange(app, 1, 7, {'workout', 'water', 'no_junk_food'});
      await _liveRange(app, 8, 14, {'workout', 'learning', 'no_junk_food'});
      at(app, _d(15));
      final suggestion = await _suggestion(app);
      expect(suggestion?.habitId, 'water');
      expect(suggestion?.fromWeek, 2);
    });

    test('a week with a closed pause inside is complete once its last date '
        'passes and can suggest', () async {
      final app = _newApp();
      final arc = await startRolling(app, _day1);
      await _liveRange(app, 1, 9, {'workout', 'water', 'no_junk_food'});
      // Paused from Day 10's date for 3 dates, resumed on the 4th.
      final frozenFrom = _d(10);
      await addFreeze(app.db, arc.id, frozenFrom);
      await resume(app, arc.id, frozenFrom, frozenFrom.addDays(3));
      final session = await stored(app, arc.id);
      for (var n = 10; n <= 14; n++) {
        await _live(app, session.dateOfDay(n)!, {
          'workout',
          'water',
          'no_junk_food',
        });
      }
      at(app, session.dateOfDay(15)!);
      final source = await _source(app);
      expect(source.weeks.week(2).status, ArcWeekStatus.complete);
      expect(source.weeks.week(2).pausedDaysWithin, 3);
      final suggestion = await _suggestion(app);
      expect(suggestion?.habitId, 'learning');
      expect(suggestion?.fromWeek, 2);
    });

    test('Week 13 (8 days) suggests from Week 12', () async {
      final app = _newApp();
      await startRolling(app, _day1);
      await _liveRange(app, 78, 84, {'workout', 'water', 'no_junk_food'});
      at(app, _d(85));
      final source = await _source(app);
      expect(source.weeks.week(13).length, 8);
      expect(source.weeks.week(13).status, ArcWeekStatus.inProgress);
      final suggestion = await _suggestion(app);
      expect(suggestion?.fromWeek, 12);
      expect(suggestion?.habitId, 'learning');
    });

    group('seasonal late join (the existing Arc week model)', () {
      test(
        'a join week with fewer than 3 settled days has no Room to grow',
        () async {
          final app = _newApp();
          // Season Day 1 is 1 Oct; joining on 6 Oct is Day 6 (Week 1).
          final arc = await joinSeason(app, DateTime(2027, 10, 6));
          expect(arc.joinDayNumber, 6);
          for (final date in [LocalDate(2027, 10, 6), LocalDate(2027, 10, 7)]) {
            await _live(app, date, {'workout', 'water', 'no_junk_food'});
          }
          at(app, LocalDate(2027, 10, 8)); // Day 8, Week 2
          final source = await _source(app);
          expect(source.review(1).countedDays, 2);
          expect(await _suggestion(app), isNull);
        },
      );

      test(
        'weeks before the join week never suggest; the join week can',
        () async {
          final app = _newApp();
          // Joining on 9 Oct is Day 9: Week 1 is before joining.
          await joinSeason(app, DateTime(2027, 10, 9));
          at(app, LocalDate(2027, 10, 10));
          var source = await _source(app);
          expect(source.weeks.week(1).status, ArcWeekStatus.beforeJoining);
          expect(await _suggestion(app), isNull);

          for (var day = 9; day <= 14; day++) {
            await _live(app, LocalDate(2027, 10, day), {
              'workout',
              'water',
              'no_junk_food',
            });
          }
          at(app, LocalDate(2027, 10, 15)); // Day 15, Week 3
          source = await _source(app);
          expect(source.weeks.joinWeek, 2);
          final suggestion = await _suggestion(app);
          expect(suggestion?.fromWeek, 2);
          expect(suggestion?.habitId, 'learning');
        },
      );
    });
  });

  group('picker model (spec § 7.2)', () {
    test('only habits on today, in display order; the suggestion is a label, '
        'never the draft', () async {
      final app = _newApp();
      final arc = await startRolling(app, _day1);
      await _liveRange(app, 1, 7, {'workout', 'water', 'no_junk_food'});
      await app.tracking.editHabit(
        habitId: 'no_junk_food',
        edit: const HabitEdit(enabled: false),
        date: _d(7),
      );
      at(app, _d(8));
      final model = WeeklyFocusPickerModel.of(
        await _source(app),
        ArcFocus(sessionId: arc.id, rows: const []),
      )!;
      expect(model.weekNumber, 2);
      expect(
        [for (final h in model.habits) h.id],
        ['workout', 'water', 'learning'],
      );
      expect(model.suggestion?.habitId, 'learning');
      expect(model.stored, isNull);
      expect(model.initialDraft, isNull);
    });

    test('the stored focus is the draft when it is on today', () async {
      final app = _newApp();
      final arc = await startRolling(app, _day1);
      at(app, _d(2));
      await app.weeklyFocus.choose(
        sessionId: arc.id,
        shownWeek: 1,
        habitId: 'water',
      );
      final model = WeeklyFocusPickerModel.of(
        await _source(app),
        ArcFocus(
          sessionId: arc.id,
          rows: await app.weeklyFocus.focusOf(arc.id),
        ),
      )!;
      expect(model.stored?.id, 'water');
      expect(model.storedOff, isFalse);
      expect(model.initialDraft, 'water');
    });

    test('a stored focus turned off stays, shown as off, never the draft and '
        'never offered', () async {
      final app = _newApp();
      final arc = await startRolling(app, _day1);
      at(app, _d(2));
      await app.weeklyFocus.choose(
        sessionId: arc.id,
        shownWeek: 1,
        habitId: 'learning',
      );
      await app.tracking.editHabit(
        habitId: 'learning',
        edit: const HabitEdit(enabled: false),
        date: _d(2),
      );
      at(app, _d(3));
      final rows = await app.weeklyFocus.focusOf(arc.id);
      final model = WeeklyFocusPickerModel.of(
        await _source(app),
        ArcFocus(sessionId: arc.id, rows: rows),
      )!;
      expect(model.stored?.id, 'learning');
      expect(model.storedOff, isTrue);
      expect(model.initialDraft, isNull);
      expect(model.habits.map((h) => h.id), isNot(contains('learning')));
      // Reading the model wrote nothing: the row is still there, unchanged.
      expect(await app.weeklyFocus.focusOf(arc.id), rows);
    });

    test('a cleared row reads as no focus', () async {
      final app = _newApp();
      final arc = await startRolling(app, _day1);
      at(app, _d(2));
      await app.weeklyFocus.choose(
        sessionId: arc.id,
        shownWeek: 1,
        habitId: 'water',
      );
      await app.weeklyFocus.clear(sessionId: arc.id, shownWeek: 1);
      final rows = await app.weeklyFocus.focusOf(arc.id);
      expect(rows.single.isCleared, isTrue);
      final model = WeeklyFocusPickerModel.of(
        await _source(app),
        ArcFocus(sessionId: arc.id, rows: rows),
      )!;
      expect(model.stored, isNull);
      expect(model.initialDraft, isNull);
    });

    test('no picker on a paused date, a finished Arc, or before a seasonal '
        'join; another Arc\'s rows are ignored', () async {
      final app = _newApp();
      final arc = await startRolling(app, _day1);
      at(app, _d(2));
      final focus = ArcFocus(sessionId: arc.id, rows: const []);
      expect(WeeklyFocusPickerModel.of(await _source(app), focus), isNotNull);
      expect(
        WeeklyFocusPickerModel.of(
          await _source(app),
          ArcFocus(sessionId: arc.id + 1, rows: const []),
        ),
        isNull,
      );

      // Paused today.
      await addFreeze(app.db, arc.id, _d(3));
      at(app, _d(4));
      expect(WeeklyFocusPickerModel.of(await _source(app), focus), isNull);

      // Ended by a Restart-like close.
      final ended = await endArc(app, arc.id, _d(2));
      expect(ended.status, WinterArcStatus.ended);
      final history = await app.tracking.historyFor(arc.id);
      expect(
        WeeklyFocusPickerModel.of(WeeklyReviewSource(history), focus),
        isNull,
      );
    });

    test('a completed Arc has no picker, whatever the clock', () async {
      final app = _newApp();
      final arc = await runFirstArc(app);
      final focus = ArcFocus(sessionId: arc.id, rows: const []);
      expect(arc.status, WinterArcStatus.completed);
      for (final day in [1, 50, 92]) {
        at(app, arc.dateOfDay(day)!);
        final source = WeeklyReviewSource(
          await app.tracking.historyFor(arc.id),
        );
        expect(WeeklyFocusPickerModel.of(source, focus), isNull);
      }
    });

    test('Week 13\'s eighth day is still Week 13', () async {
      final app = _newApp();
      final arc = await startRolling(app, _day1);
      at(app, _d(92));
      final model = WeeklyFocusPickerModel.of(
        await _source(app),
        ArcFocus(sessionId: arc.id, rows: const []),
      )!;
      expect(model.weekNumber, 13);
      expect(model.week.firstDay, 85);
      expect(model.week.lastDay, 92);
    });

    test('the review read model is unchanged by focus: Room to grow and the '
        'tallies are the same with and without a focus', () async {
      final app = _newApp();
      final arc = await startRolling(app, _day1);
      await _liveRange(app, 1, 7, {'workout', 'water', 'no_junk_food'});
      at(app, _d(8));
      final before = (await _source(app)).review(1);
      await app.weeklyFocus.choose(
        sessionId: arc.id,
        shownWeek: 2,
        habitId: 'learning',
      );
      final after = (await _source(app)).review(1);
      expect(after.roomToGrow?.habit.id, before.roomToGrow?.habit.id);
      expect(
        [for (final t in after.habits) (t.completedDays, t.applicableDays)],
        [for (final t in before.habits) (t.completedDays, t.applicableDays)],
      );
      expect(WeeklyReview.minimumSample, 3);
      expect(
        (await app.weeklyFocus.focusOf(arc.id)).single,
        isA<WeeklyFocus>().having((f) => f.week, 'week', 2),
      );
    });
  });
}
