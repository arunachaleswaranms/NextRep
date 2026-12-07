import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:nextrep/app/router/app_router.dart';
import 'package:nextrep/core/time/local_date.dart';
import 'package:nextrep/domain/progress/habit_progress_rules.dart';
import 'package:nextrep/features/celebration/celebration_cards.dart';

import '../test/support/fakes.dart';
import '../test/support/pause_support.dart';
import '../test/support/review_app.dart';
import '../test/support/review_db.dart';
import '../test/support/ui.dart';

/// Phase 13C motion addendum (M9): frame timings of the screens the motion
/// layer touches, recorded on a device in **profile** mode. Informational,
/// not a gate: nothing here fails on a time. Each flow collects the
/// engine's own frame timings (`FrameTiming`: build and raster time per
/// frame, frames over the 16.7 ms budget), summarised by flutter_test's
/// `FrameTimingSummarizer` into `reportData`, and prints a
/// `FRAMES <flow>: …` line. (`watchPerformance` would also count garbage
/// collections, but it needs the app to connect to its own VM service for
/// the timeline, and on the API 36 emulator used that connection was
/// refused; frame timings need no connection.) Frames are
/// produced as in the app (`fullyLive`), at the device's own vsync.
///
/// The flows are the same on any tree since Phase 13C, so the file can be
/// run before and after the motion layer and compared:
///
/// * `open_today`: three fresh app sessions opening Today on Day 4.
/// * `log_habits`: Water to its target, a step back and forward, Workout
///   and Learning to their targets and No Junk Food, ending in a Perfect
///   Day card, which is tapped away; three times.
/// * `journey`: Journey's Path / Calendar switch three times and a fling
///   along the path.
/// * `scroll_today`: Today flung down and up three times.
///
/// The history is synthetic, built through the app's own services on an
/// in-memory database; the ambient snow and aurora are off (as in every
/// widget test), the same before and after.
///
/// Run on a disposable emulator only (it installs `com.nextrep.nextrep`):
/// `flutter drive --profile --driver=test_driver/integration_test.dart
///  --target=integration_test/phase13c_motion_performance_test.dart
///  -d DEVICE`. Never on a device holding the official app.

const _rounds = 3;
final _day1 = LocalDate(2028, 1, 5);

Future<TestApp> _seed() async {
  final app = TestApp(memoryDatabase(), FakeClock(DateTime(2028, 1, 5, 9)));
  await startRolling(app, _day1);
  await liveDays(app, _day1, _day1.addDays(2));
  at(app, _day1.addDays(3));
  for (var i = 0; i < 3; i++) {
    await app.tracking.perform(
      habitId: 'water',
      action: HabitAction.increment,
      date: _day1.addDays(3),
    );
  }
  await app.achievements.reconcile();
  return app;
}

/// Runs [action] and records the frames it renders under [key], as
/// `watchPerformance` does, without the garbage-collection counts.
Future<void> _watchFrames(
  IntegrationTestWidgetsFlutterBinding binding,
  Future<void> Function() action,
  String key,
) async {
  // The engine may batch frame timings once a second: let old ones flush
  // first, and wait for the new ones after.
  await Future<void>.delayed(const Duration(seconds: 2));
  final timings = <FrameTiming>[];
  void watcher(List<FrameTiming> batch) => timings.addAll(batch);
  binding.addTimingsCallback(watcher);
  await action();
  await Future<void>.delayed(const Duration(seconds: 2));
  binding.removeTimingsCallback(watcher);
  (binding.reportData ??= <String, dynamic>{})[key] = FrameTimingSummarizer(
    timings,
  ).summary;
}

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  binding.framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;

  testWidgets('profile frame timings of the motion layer', (tester) async {
    Future<void> mount(TestApp app, String route) async {
      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();
      await tester.pumpWidget(reviewApp(app.db, app.clock, route));
      await tester.pumpAndSettle();
    }

    Future<void> dismissCelebrations() async {
      for (var i = 0; i < 4; i++) {
        final card = find.byType(CelebrationCard);
        if (card.evaluate().isEmpty) return;
        await tester.tap(card.first);
        await tester.pumpAndSettle();
      }
    }

    Future<void> tapTimes(String tooltip, int times) async {
      await reveal(tester, find.byTooltip(tooltip));
      for (var i = 0; i < times; i++) {
        await tester.tap(find.byTooltip(tooltip));
        await tester.pumpAndSettle();
      }
    }

    Finder tab(String label) => find.descendant(
      of: find.byType(NavigationBar),
      matching: find.text(label),
    );

    final opens = [for (var i = 0; i < _rounds; i++) await _seed()];
    await _watchFrames(binding, () async {
      for (final app in opens) {
        await mount(app, AppRoutes.today);
      }
    }, 'open_today');

    final logs = [for (var i = 0; i < _rounds; i++) await _seed()];
    await _watchFrames(binding, () async {
      for (final app in logs) {
        await mount(app, AppRoutes.today);
        await dismissCelebrations();
        await tapTimes('Add to Water Intake', 4);
        await tapTimes('Decrease Water Intake', 1);
        await tapTimes('Add to Water Intake', 2);
        await tapTimes('Add to Workout', 6);
        await tapTimes('Add to Learning / Skills', 4);
        await tapTimes('Complete No Junk Food', 1);
        await dismissCelebrations();
      }
    }, 'log_habits');

    final journey = await _seed();
    await mount(journey, AppRoutes.today);
    await _watchFrames(binding, () async {
      await tester.tap(tab('Journey'));
      await tester.pumpAndSettle();
      for (var i = 0; i < _rounds; i++) {
        await tester.tap(find.text('Calendar'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Path'));
        await tester.pumpAndSettle();
      }
      final path = find.byType(Scrollable).last;
      await tester.fling(path, const Offset(0, 600), 1500);
      await tester.pumpAndSettle();
      await tester.fling(path, const Offset(0, -600), 1500);
      await tester.pumpAndSettle();
    }, 'journey');

    await tester.tap(tab('Today'));
    await tester.pumpAndSettle();
    await _watchFrames(binding, () async {
      final today = find.byType(Scrollable).first;
      for (var i = 0; i < _rounds; i++) {
        await tester.fling(today, const Offset(0, -500), 1500);
        await tester.pumpAndSettle();
        await tester.fling(today, const Offset(0, 500), 1500);
        await tester.pumpAndSettle();
      }
    }, 'scroll_today');

    for (final MapEntry(:key, :value) in binding.reportData!.entries) {
      final s = value as Map<String, dynamic>;
      // ignore: avoid_print
      print(
        'FRAMES $key: frames ${s['frame_count']}, '
        'build avg ${s['average_frame_build_time_millis']} ms '
        'p90 ${s['90th_percentile_frame_build_time_millis']} '
        'p99 ${s['99th_percentile_frame_build_time_millis']} '
        'worst ${s['worst_frame_build_time_millis']}, '
        'raster avg ${s['average_frame_rasterizer_time_millis']} ms '
        'p90 ${s['90th_percentile_frame_rasterizer_time_millis']} '
        'p99 ${s['99th_percentile_frame_rasterizer_time_millis']} '
        'worst ${s['worst_frame_rasterizer_time_millis']}, '
        'over budget: build ${s['missed_frame_build_budget_count']} '
        'raster ${s['missed_frame_rasterizer_budget_count']}',
      );
    }
    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
    for (final app in [...opens, ...logs, journey]) {
      await app.db.close();
    }
  });
}
