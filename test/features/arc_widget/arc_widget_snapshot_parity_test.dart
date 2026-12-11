import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:nextrep/core/time/local_date.dart';
import 'package:nextrep/domain/habit/habit_edit.dart';
import 'package:nextrep/domain/progress/day_mode.dart';
import 'package:nextrep/domain/reminder/hydration_planner.dart';
import 'package:nextrep/domain/winter_arc/arc_pause.dart';
import 'package:nextrep/domain/winter_arc/winter_arc_session.dart';
import 'package:nextrep/features/arc_widget/arc_widget_snapshot.dart';
import 'package:nextrep/shared/formatting/arc_labels.dart';

import '../../support/arcs.dart';
import '../../support/fakes.dart';
import '../../support/pause_support.dart';
import '../../support/review_db.dart';

/// Phase 13E2, A1 and A2: every value of the Arc Progress snapshot equals
/// what Today's read model shows for that date. The snapshot is built once
/// (as of the generation date); then the clock moves to each horizon date,
/// nothing else changes, and Today's [DaySummary] for that date is the
/// expected entry. All data is synthetic, written through the app's own
/// services.
void main() {
  late TestApp app;

  setUp(() => app = TestApp(memoryDatabase(), FakeClock(DateTime(2026))));
  tearDown(() => app.db.close());

  Future<Map<String, Object?>> snapshot() => serviceOf(app).build();

  /// Checks every entry of [snap] against Today on that date, then puts
  /// the clock back on the generation date.
  Future<void> expectTodayParity(Map<String, Object?> snap) async {
    final generated = LocalDate.parse(snap['generatedOn']! as String);
    final days = (snap['days']! as List).cast<Map<String, Object?>>();
    expect(days, hasLength(ArcWidgetSnapshot.horizonDays));
    for (var k = 0; k < days.length; k++) {
      final date = generated.addDays(k);
      at(app, date);
      final today = await app.tracking.today();
      final day = days[k];
      final reason = 'entry $k ($date)';
      expect(day['date'], date.toIsoString(), reason: reason);
      expect(day['title'], dayTitle(today.position), reason: reason);
      expect(day['totalDays'], today.position.totalDays, reason: reason);
      expect(day['state'], stateWord(today.position), reason: reason);
      final counted = today.isTrackable && today.position is ArcInProgress;
      if (counted) {
        expect(day['habitsDone'], today.completion.completed, reason: reason);
        expect(day['habitsTotal'], today.completion.total, reason: reason);
        expect(
          day['minimumDay'],
          today.mode == DayMode.minimum,
          reason: reason,
        );
        expect(day['perfect'], today.isPerfect, reason: reason);
      } else {
        for (final key in [
          'habitsDone',
          'habitsTotal',
          'minimumDay',
          'perfect',
          'water',
        ]) {
          expect(day[key], isNull, reason: '$reason $key');
        }
      }
      final water = today.entries
          .where((e) => e.habit.id == builtInWaterHabitId)
          .firstOrNull;
      if (counted && water != null) {
        final w = day['water']! as Map<String, Object?>;
        expect(w['value'], water.progress.currentValue, reason: reason);
        expect(w['target'], water.target, reason: reason);
        expect(w['reached'], water.progress.completed, reason: reason);
        expect(w['unit'], water.habit.unit ?? 'glasses', reason: reason);
        expect(w['stamp'], k == 0 ? isA<int>() : isNull, reason: reason);
      } else {
        expect(day['water'], isNull, reason: reason);
      }
      expect(
        day['pauseScheduled'],
        counted &&
            today.session.scheduledPauseOn(date)?.frozenFrom == date.addDays(1),
        reason: reason,
      );
    }
    at(app, generated);
  }

  group('active arc', () {
    test('Day 1, nothing done yet', () async {
      final day1 = LocalDate(2026, 12, 8);
      final arc = await startRolling(app, day1);
      final snap = await snapshot();
      expect(snap['home'], 'active');
      expect(snap['sessionId'], arc.id);
      final first = (snap['days']! as List).first as Map;
      expect(first['habitsDone'], 0);
      expect(first['title'], 'Day 1 of ${arc.lengthInDays}');
      expect((first['water'] as Map)['stamp'], 0, reason: 'no Water row yet');
      await expectTodayParity(snap);
    });

    test('partial progress, then a Perfect Day', () async {
      final day1 = LocalDate(2026, 12, 8);
      await startRolling(app, day1);
      await completeHabit(app, builtInWaterHabitId);
      final partial = await snapshot();
      final water = ((partial['days']! as List).first as Map)['water'] as Map;
      expect(water['reached'], isTrue);
      expect(water['stamp'], greaterThan(0));
      await expectTodayParity(partial);
      await completeAll(app);
      final perfect = await snapshot();
      expect(((perfect['days']! as List).first as Map)['perfect'], isTrue);
      await expectTodayParity(perfect);
    });

    test('a Minimum Day', () async {
      final day1 = LocalDate(2026, 12, 8);
      await startRolling(app, day1);
      await app.tracking.activateMinimumDay(date: day1);
      await completeHabit(app, builtInWaterHabitId);
      final snap = await snapshot();
      expect(((snap['days']! as List).first as Map)['minimumDay'], isTrue);
      await expectTodayParity(snap);
    });

    test('goal revisions effective tomorrow show on later dates', () async {
      final day1 = LocalDate(2026, 12, 8);
      await startRolling(app, day1);
      at(app, day1.addDays(1));
      for (final (id, edit) in const [
        (builtInWaterHabitId, HabitEdit(target: 10, minimumTarget: 4)),
        ('learning', HabitEdit(enabled: false)),
      ]) {
        await app.tracking.editHabit(
          habitId: id,
          edit: edit,
          date: day1.addDays(1),
        );
      }
      final snap = await snapshot();
      final days = (snap['days']! as List).cast<Map<String, Object?>>();
      expect((days[0]['water']! as Map)['target'], isNot(10));
      expect((days[1]['water']! as Map)['target'], 10);
      expect(days[1]['habitsTotal'], (days[0]['habitsTotal']! as int) - 1);
      await expectTodayParity(snap);
    });

    test('Water turned off from tomorrow has no Water later', () async {
      final day1 = LocalDate(2026, 12, 8);
      await startRolling(app, day1);
      await app.tracking.editHabit(
        habitId: builtInWaterHabitId,
        edit: const HabitEdit(enabled: false),
        date: day1,
      );
      final snap = await snapshot();
      final days = (snap['days']! as List).cast<Map<String, Object?>>();
      expect(days[0]['water'], isNotNull);
      expect(days[1]['water'], isNull);
      await expectTodayParity(snap);
    });

    test('a pause scheduled from tomorrow, then paused dates', () async {
      final day1 = LocalDate(2026, 12, 1);
      final arc = await startRolling(app, day1);
      final today = day1.addDays(7);
      at(app, today);
      await completeAll(app);
      await pauseServiceOf(app)
          .pause(sessionId: arc.id, frozenFrom: today.addDays(1));
      final snap = await snapshot();
      final days = (snap['days']! as List).cast<Map<String, Object?>>();
      expect(days[0]['pauseScheduled'], isTrue);
      expect(days[1]['state'], 'paused');
      expect(days[1]['pauseScheduled'], isFalse);
      await expectTodayParity(snap);
    });

    test('a pause in effect', () async {
      final day1 = LocalDate(2026, 12, 1);
      final arc = await startRolling(app, day1);
      await addFreeze(app.db, arc.id, day1.addDays(3));
      at(app, day1.addDays(5));
      final snap = await snapshot();
      expect(
        (snap['days']! as List).every((d) => (d as Map)['state'] == 'paused'),
        isTrue,
      );
      await expectTodayParity(snap);
    });

    test('a resumed pause moves the later day numbers', () async {
      final day1 = LocalDate(2026, 12, 1);
      final arc = await startRolling(app, day1);
      await addFreeze(app.db, arc.id, day1.addDays(2));
      await resume(app, arc.id, day1.addDays(2), day1.addDays(4));
      at(app, day1.addDays(4));
      final snap = await snapshot();
      expect(((snap['days']! as List).first as Map)['dayNumber'], 3);
      await expectTodayParity(snap);
    });

    test('the horizon crossing the last challenge day', () async {
      final day1 = LocalDate(2026, 9, 1);
      final arc = await startRolling(app, day1);
      at(app, arc.endDate.addDays(-2));
      final snap = await snapshot();
      final states = [
        for (final d in snap['days']! as List) (d as Map)['state'],
      ];
      expect(states.take(3), everyElement('inProgress'));
      expect(states.skip(3), everyElement('finished'));
      await expectTodayParity(snap);
    });

    test('a season joined before it starts', () async {
      // Seasonal Winter Arc: joined in October, before the season begins.
      final arc = await joinSeason(app, DateTime(2026, 10, 20));
      final start = arc.startDate;
      at(app, start.addDays(-3));
      final snap = await snapshot();
      final states = [
        for (final d in snap['days']! as List) (d as Map)['state'],
      ];
      expect(states.first, 'notStarted');
      expect(states.last, 'inProgress');
      await expectTodayParity(snap);
    });
  });

  group('other homes', () {
    test('no arc', () async {
      final snap = await snapshot();
      expect(snap['home'], 'none');
      expect(snap['sessionId'], isNull);
      expect(snap['days'], isEmpty);
    });

    test('setup', () async {
      at(app, LocalDate(2026, 12, 8));
      await app.winterArc.beginSetup();
      final snap = await snapshot();
      expect(snap['home'], 'setup');
      expect(snap['sessionId'], isNull);
      expect(snap['days'], isEmpty);
    });

    test('a completed arc shows its finished days, without counts', () async {
      final arc = await runFirstArc(app);
      final snap = await snapshot();
      expect(snap['home'], 'completed');
      expect(snap['sessionId'], arc.id);
      for (final d in snap['days']! as List) {
        final day = d as Map;
        expect(day['state'], 'finished');
        expect(
          day['title'],
          dayTitle(arc.positionOn(LocalDate.parse(day['date'] as String))),
        );
        expect(day['habitsDone'], isNull);
        expect(day['water'], isNull);
      }
    });

    test('an ended arc', () async {
      final day1 = LocalDate(2026, 12, 1);
      final arc = await startRolling(app, day1);
      at(app, day1.addDays(4));
      await endArc(app, arc.id, day1.addDays(4));
      final snap = await snapshot();
      expect(snap['home'], 'ended');
      final days = (snap['days']! as List).cast<Map<String, Object?>>();
      // The closing date is still the arc's last challenge day (Day 5);
      // every later date reads "Ended early · Day 5 of N". No counts.
      expect(days.first['state'], 'inProgress');
      expect(days.first['title'], 'Day 5 of ${arc.lengthInDays}');
      for (final day in days.skip(1)) {
        expect(day['state'], 'ended');
        expect(day['title'], 'Ended early · Day 5 of ${arc.lengthInDays}');
      }
      for (final day in days) {
        expect(day['habitsDone'], isNull);
        expect(day['water'], isNull);
      }
    });
  });

  group('determinism and size', () {
    test('the same storage and date give the same bytes', () async {
      await startRolling(app, LocalDate(2026, 12, 8));
      await completeHabit(app, builtInWaterHabitId);
      final a = ArcWidgetSnapshot.encode(await snapshot());
      final b = ArcWidgetSnapshot.encode(await snapshot());
      expect(a, b);
      expect(utf8.encode(a).length, lessThan(ArcWidgetSnapshot.maxBytes));
    });

    test('building reads only: storage is unchanged', () async {
      await startRolling(app, LocalDate(2026, 12, 8));
      await completeHabit(app, builtInWaterHabitId);
      final before = await dumpOf(app.db);
      await snapshot();
      expect(await dumpOf(app.db), before);
    });

    test('a snapshot over the size limit is refused', () {
      expect(
        () =>
            ArcWidgetSnapshot.encode({'pad': 'x' * ArcWidgetSnapshot.maxBytes}),
        throwsStateError,
      );
    });
  });

  // Golden files shared with the JVM tests (ArcSnapshotContractTest): the
  // Kotlin parser must accept exactly what this builder writes. The Water
  // stamp is an instant (zone-dependent), so it is fixed here.
  group('contract fixtures', () {
    final dir = Directory('test/fixtures/widget');
    final update = Platform.environment['UPDATE_WIDGET_FIXTURES'] == '1';

    Future<void> golden(String name, Map<String, Object?> snap) async {
      final days = (snap['days']! as List).cast<Map<String, Object?>>();
      if (days.isNotEmpty) {
        if (days.first['water'] case final Map<String, Object?> w) {
          w['stamp'] = 1765180800;
        }
      }
      final json = ArcWidgetSnapshot.encode(snap);
      final file = File('${dir.path}/$name.json');
      if (update) {
        dir.createSync(recursive: true);
        file.writeAsStringSync(json);
      }
      expect(file.readAsStringSync(), json, reason: name);
    }

    test('active, none, setup, completed', () async {
      final none = await snapshot();
      await golden('none', none);
      at(app, LocalDate(2026, 12, 8));
      await app.winterArc.beginSetup();
      await golden('setup', await snapshot());
      await app.winterArc.startWinterArc();
      await completeHabit(app, builtInWaterHabitId);
      await app.tracking.activateMinimumDay(date: LocalDate(2026, 12, 8));
      await golden('active', await snapshot());
    });

    test('completed', () async {
      await runFirstArc(app);
      await golden('completed', await snapshot());
    });
  });
}

String stateWord(ArcDayPosition position) => switch (position) {
  ArcNotStarted() => 'notStarted',
  ArcInProgress() => 'inProgress',
  ArcPaused() => 'paused',
  ArcFinished() => 'finished',
  ArcEnded() => 'ended',
};

ArcWidgetSnapshotService serviceOf(TestApp app) => ArcWidgetSnapshotService(
  sessions: app.sessions,
  progress: app.progress,
  clock: app.clock,
);
