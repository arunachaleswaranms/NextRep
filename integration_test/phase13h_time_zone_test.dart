// Phase 13H H3 (finding 13H-TZ-1), on a device: a time-zone change made
// while NextRep runs dates the next writes by the new zone, refuses a
// screen's stale date or week by the existing rules, and leaves what was
// already written as it was. Real Drift databases; the app's own clock
// (SystemClock) and services.
//
// The change is made to the process's `TZ` through the C library, which
// bionic reads before the device's zone setting: the same path that, on
// Android 7.0 / 7.1 (API 24 / 25), kept the first zone for the life of
// the process. Without the correction these tests fail there (the
// writes keep the first zone's date). Expected dates come from the
// `timezone` package's own zone database, not from the C library.
//
// The two zones, Pacific/Kiritimati (UTC+14) and Pacific/Pago_Pago
// (UTC−11), are 25 hours apart, so their dates differ at every instant:
// the device's real clock is used, and the dates are worked out from it.
//
// Run on a device: flutter test integration_test/phase13h_time_zone_test.dart -d <device>
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:nextrep/app/day_change.dart';
import 'package:nextrep/core/errors/app_failure.dart';
import 'package:nextrep/core/time/clock.dart';
import 'package:nextrep/core/time/local_date.dart';
import 'package:nextrep/core/time/local_time_zone.dart';
import 'package:nextrep/data/drift_progress_repository.dart';
import 'package:nextrep/data/drift_weekly_focus_repository.dart';
import 'package:nextrep/data/drift_winter_arc_repository.dart';
import 'package:nextrep/domain/journey/arc_weeks.dart';
import 'package:nextrep/domain/progress/habit_progress_rules.dart';
import 'package:nextrep/domain/progress/habit_tracking_service.dart';
import 'package:nextrep/domain/reminder/reminder_plan.dart';
import 'package:nextrep/domain/reminder/reminder_preferences.dart';
import 'package:nextrep/domain/weekly_focus/weekly_focus.dart';
import 'package:nextrep/domain/weekly_focus/weekly_focus_service.dart';
import 'package:nextrep/domain/winter_arc/winter_arc_session.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../test/support/fakes.dart';
import '../test/support/review_db.dart';
import '../test/support/time_zone_env.dart';

const _ahead = 'Pacific/Kiritimati';
const _behind = 'Pacific/Pago_Pago';
const _clock = SystemClock();

/// Today in [zone] by the zone database, independent of the C library.
LocalDate _todayIn(String zone) {
  final now = tz.TZDateTime.now(tz.getLocation(zone));
  return LocalDate(now.year, now.month, now.day);
}

Matcher _refused(DomainRule rule) =>
    throwsA(isA<DomainFailure>().having((f) => f.rule, 'rule', rule));

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  tzdata.initializeTimeZones();
  late final String? original;

  setUpAll(() => original = processTimeZone());
  tearDownAll(() => restoreTimeZone(original));

  test('the correction is active on this device (tzset found)', () {
    expect(LocalTimeZone.isAvailable, isTrue);
  });

  test("the clock's date follows each change, back and forth, in one "
      'process', () {
    startInTimeZone(_ahead);
    for (final zone in [_ahead, _behind, _ahead, 'Etc/UTC', _behind, _ahead]) {
      switchTimeZone(zone);
      expect(_clock.today(), _todayIn(zone), reason: zone);
    }
    // A half-hour zone and a daylight-saving zone, by offset.
    switchTimeZone('Asia/Kolkata');
    expect(_clock.now().timeZoneOffset.inMinutes, 330);
    switchTimeZone('Australia/Sydney');
    expect(
      _clock.now().timeZoneOffset.inMinutes,
      tz.TZDateTime.now(tz.getLocation('Australia/Sydney'))
          .timeZoneOffset
          .inMinutes,
    );
  });

  test('the next local midnight (the day-change timer) is the new '
      "zone's", () {
    startInTimeZone(_ahead);
    switchTimeZone(_behind);
    final now = _clock.now();
    final wait = DayChangeTicker.untilNextDay(now);
    final zone = tz.getLocation(_behind);
    final local = tz.TZDateTime.from(now, zone);
    final midnight = tz.TZDateTime(
      zone,
      local.year,
      local.month,
      local.day + 1,
      0,
      0,
      1,
    );
    expect(
      now.add(wait).difference(midnight).inSeconds.abs(),
      lessThanOrEqualTo(1),
    );
  });

  group('writes after a change (real database)', () {
    late TestAppHandles handles;

    setUp(() async {
      startInTimeZone(_ahead);
      final ahead = _todayIn(_ahead);
      final behind = _todayIn(_behind);
      expect(behind.daysUntil(ahead), inInclusiveRange(1, 2));
      // Week 1 ends on the behind zone's date; the ahead zone's date is in
      // week 2.
      final start = behind.addDays(-6);
      handles = await TestAppHandles.start(start);
    });

    tearDown(() => handles.close());

    test('a habit log is dated by the new zone; a tap carrying the date the '
        'screen showed before the change is refused (staleDay), nothing '
        'written; the earlier row is unchanged', () async {
      final h = handles;
      final ahead = _todayIn(_ahead);
      final behind = _todayIn(_behind);
      expect(_clock.today(), ahead);
      await h.tracking.perform(
        habitId: 'water',
        action: HabitAction.increment,
        date: _clock.today(),
      );
      expect(await h.water(ahead), 1);

      // The zone moves back to the earlier date while the screen still
      // shows the ahead date.
      final shown = _clock.today();
      switchTimeZone(_behind);
      await expectLater(
        h.tracking.perform(
          habitId: 'water',
          action: HabitAction.increment,
          date: shown,
        ),
        _refused(DomainRule.staleDay),
      );
      expect(await h.water(ahead), 1, reason: 'the refused tap wrote nothing');
      expect(_clock.today(), behind, reason: 'the screen refreshes to this');

      // And forward again: the behind date is now the stale one.
      switchTimeZone(_ahead);
      await expectLater(
        h.tracking.perform(
          habitId: 'water',
          action: HabitAction.increment,
          date: behind,
        ),
        _refused(DomainRule.staleDay),
      );
      await h.tracking.perform(
        habitId: 'water',
        action: HabitAction.increment,
        date: _clock.today(),
      );
      expect(await h.water(ahead), 2);
      expect(await h.water(behind), 0, reason: 'no write to another date');
    });

    test("reminders planned after a change fall at the new zone's local "
        'time (daily reminder 20:00)', () {
      final h = handles;
      switchTimeZone(_behind);
      final plan = ReminderPlanner.plan(
        preferences: const ReminderPreferences(
          dailyEnabled: true,
          dailyTime: ReminderTime(20, 0),
          reflectionEnabled: false,
          reflectionTime: ReminderTime(21, 0),
        ),
        active: h.session,
        now: _clock.now(),
      );
      final daily = [
        for (final r in plan)
          if (r.kind == ReminderKind.daily) r,
      ];
      expect(daily, isNotEmpty);
      final zone = tz.getLocation(_behind);
      for (final r in daily) {
        final local = tz.TZDateTime.from(r.at, zone);
        expect((local.hour, local.minute), (20, 0), reason: '${r.at}');
      }
    });

    test('Weekly Focus: a week shown before a change into another week is '
        'refused (weekChanged), nothing written; the new current week can '
        'be chosen', () async {
      final h = handles;
      final ahead = _todayIn(_ahead);
      final shownWeek = ArcWeeks.weekOf(h.session.dayNumberOf(ahead)!);
      expect(shownWeek, 2);

      switchTimeZone(_behind);
      final refused = await h.focus.choose(
        sessionId: h.session.id,
        shownWeek: shownWeek,
        habitId: 'water',
      );
      expect(refused, isA<WeeklyFocusRefused>());
      expect(
        (refused as WeeklyFocusRefused).blocker,
        WeeklyFocusBlocker.weekChanged,
      );
      expect(await h.focus.focusOf(h.session.id), isEmpty);

      final chosen = await h.focus.choose(
        sessionId: h.session.id,
        shownWeek: 1,
        habitId: 'water',
      );
      expect(chosen, isA<WriteWeeklyFocus>());
      final rows = await h.focus.focusOf(h.session.id);
      expect([for (final r in rows) (r.week, r.habitId)], [(1, 'water')]);
    });
  });
}

/// An Arc started on [start] with a fixed clock, then the app's own clock
/// (SystemClock) and services on the same database.
final class TestAppHandles {
  TestAppHandles._(this._setup, this.session, this.tracking, this.focus);

  final TestApp _setup;
  final WinterArcSession session;
  final HabitTrackingService tracking;
  final WeeklyFocusService focus;

  static Future<TestAppHandles> start(LocalDate start) async {
    final db = memoryDatabase();
    final setup = TestApp(db, FakeClock(DateTime(2027)));
    at(setup, start);
    await setup.winterArc.beginSetup();
    final session = await setup.winterArc.startWinterArc();
    final sessions = DriftWinterArcRepository(db);
    return TestAppHandles._(
      setup,
      session,
      HabitTrackingService(
        sessions: sessions,
        progress: DriftProgressRepository(db, _clock),
        clock: _clock,
      ),
      WeeklyFocusService(focus: DriftWeeklyFocusRepository(db), clock: _clock),
    );
  }

  Future<int> water(LocalDate date) async {
    final rows = await _setup.progress.progressOn(session.id, date);
    for (final row in rows) {
      if (row.habitId == 'water') return row.currentValue;
    }
    return 0;
  }

  Future<void> close() => _setup.db.close();
}
