import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nextrep/app/dependencies.dart';
import 'package:nextrep/app/runtime.dart';
import 'package:nextrep/core/time/clock.dart';
import 'package:nextrep/core/time/local_date.dart';
import 'package:nextrep/core/time/local_time_zone.dart';
import 'package:nextrep/domain/progress/habit_progress_rules.dart';
import 'package:nextrep/domain/progress/habit_tracking_service.dart';
import 'package:nextrep/features/arc_widget/quick_hydration_command.dart';

import '../support/fakes.dart';
import '../support/pause_support.dart';
import '../support/review_db.dart';

/// Phase 13H final corrections, F6: the clock's fallback policy when the
/// C library's `tzset` can't be used (docs/PHASE_13H.md § 25).
///
/// The policy, unchanged from H3 and now qualified:
///
/// * `tzset` not found ([ArgumentError]) or no dynamic lookups
///   ([UnsupportedError]): the clock behaves exactly as before H3 (Dart's
///   own local time). This is permissive, not fail-closed. It is kept
///   because the platform contract puts `tzset` in every supported C
///   library (bionic's base `LIBC` symbols at every API level NextRep
///   supports, on every packaged ABI; Apple's libSystem), so this path
///   is not reached on a conforming device; and where it would be, the
///   result is the behaviour v1.3.0 already shipped, not a new one.
///   (`test/core/local_time_zone_test.dart` checks the lookup itself.)
/// * Any other lookup failure is not hidden: it reaches every read of the
///   clock. These tests show what that does to the two kinds of dated
///   write: the headless Quick Hydration command fails before its first
///   write (and says so, as the existing protocol does for any error),
///   and a foreground action writes nothing and reports the failure.
///   Neither writes a date computed without the clock.
///
/// All data synthetic.

/// A clock whose reads fail while [failing] is set, as every
/// [SystemClock] read would if the `tzset` lookup failed unexpectedly.
final class _FailingClock implements Clock {
  _FailingClock(this._inner);

  final Clock _inner;
  bool failing = false;

  @override
  DateTime now() {
    if (failing) {
      throw StateError('tzset lookup failed (simulated)');
    }
    return _inner.now();
  }
}

void main() {
  final day1 = LocalDate(2026, 12, 8);
  late TestApp app;
  late _FailingClock clock;

  setUp(() {
    app = TestApp(memoryDatabase(), FakeClock(DateTime(2026)));
    clock = _FailingClock(app.clock);
  });
  tearDown(() => app.db.close());

  test(
    'headless Quick Hydration: a clock read that fails refuses before '
    'the first write, writes nothing and leaves the database as it was',
    () async {
      final arc = await startRolling(app, day1);
      final container = ProviderContainer(
        overrides: [
          appDatabaseProvider.overrideWithValue(app.db),
          clockProvider.overrideWithValue(clock),
          reminderSchedulerProvider.overrideWithValue(app.scheduler),
        ],
        retry: (_, _) => null,
      );
      addTearDown(container.dispose);
      final render = {
        'sessionId': arc.id,
        'date': day1.toIsoString(),
        'value': 0,
        'stamp': 0,
      };
      final before = await snapshotAll(app.db);
      clock.failing = true;
      final result = await runWidgetCommand(container, render);
      expect(result.outcome, CommandOutcome.failedBeforeWrite);
      expect(result.reason, 'error');
      expect(await snapshotAll(app.db), before, reason: 'nothing written');

      // With the clock working again the same command commits once.
      clock.failing = false;
      final retry = await runWidgetCommand(container, render);
      expect(retry.outcome, CommandOutcome.committed);
    },
  );

  test('foreground: a habit action whose clock read fails throws to its '
      'caller and writes nothing', () async {
    await startRolling(app, day1);
    final tracking = HabitTrackingService(
      sessions: app.sessions,
      progress: app.progress,
      clock: clock,
    );
    final before = await snapshotAll(app.db);
    clock.failing = true;
    await expectLater(
      tracking.perform(
        habitId: 'water',
        action: HabitAction.increment,
        date: day1,
      ),
      throwsStateError,
    );
    expect(await snapshotAll(app.db), before, reason: 'nothing written');
  });

  test('the refresh is safe to repeat: 100 000 calls keep the zone and its '
      'offset, and the lookup result is stable', () {
    expect(LocalTimeZone.isAvailable, isTrue, reason: 'this host has tzset');
    const system = SystemClock();
    final first = system.now();
    for (var i = 0; i < 100000; i++) {
      LocalTimeZone.refresh();
    }
    final after = system.now();
    expect(after.timeZoneOffset, first.timeZoneOffset);
    expect(after.timeZoneName, first.timeZoneName);
    expect(LocalTimeZone.isAvailable, isTrue);
  });
}
