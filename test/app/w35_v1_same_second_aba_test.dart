import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nextrep/app/dependencies.dart';
import 'package:nextrep/core/time/local_date.dart';
import 'package:nextrep/domain/progress/habit_progress_rules.dart';
import 'package:nextrep/domain/reminder/hydration_planner.dart';
import 'package:nextrep/features/arc_widget/arc_widget_platform.dart';
import 'package:nextrep/features/arc_widget/arc_widget_snapshot.dart';

import '../support/fakes.dart';
import '../support/guarded_glass.dart';
import '../support/pause_support.dart';

/// Phase 13E3 review, F5A: W35 V1, the same-second ABA, on the production
/// path with a fixed clock.
///
/// Today sets Water to v at second s; the snapshot the coordinator gets
/// then carries (v, s), and its render token T names it. The widget commits
/// at s (v + 1, s), and Today decrements at s: the stored pair is again
/// exactly (v, s). The Dart command's own guard is the version (value and
/// stamp), so it would accept T's extras again: the replay is refused only
/// by the coordinator's token check (S3), before any marker. That check, and
/// its JVM half of this test, left with the interactive widget in Phase
/// 13I-B. The guard's own behaviour is shared, so it stays tested here.
void main() {
  late TestApp app;
  late ProviderContainer container;
  final day1 = LocalDate(2026, 12, 8);
  // s: every write below happens in this one second.
  final s = DateTime(2026, 12, 8, 9, 30, 15, 250);

  setUp(() {
    app = TestApp(memoryDatabase(), FakeClock(DateTime(2026)));
    container = ProviderContainer(
      overrides: [
        appDatabaseProvider.overrideWithValue(app.db),
        clockProvider.overrideWithValue(app.clock),
        reminderSchedulerProvider.overrideWithValue(app.scheduler),
      ],
      retry: (_, _) => null,
    );
  });
  tearDown(() async {
    container.dispose();
    await app.db.close();
  });

  /// The Water pair of today's first day in the snapshot the coordinator
  /// would publish now (the production builder and encoder).
  Future<(int, int)> published() async {
    final json = jsonDecode(
      ArcWidgetSnapshot.encode(
        await container.read(arcWidgetSnapshotServiceProvider).build(),
      ),
    ) as Map<String, Object?>;
    final water =
        ((json['days']! as List).first as Map<String, Object?>)['water']!
            as Map<String, Object?>;
    return (water['value']! as int, water['stamp']! as int);
  }

  Future<int> count(String table) async =>
      (await app.db
              .customSelect('SELECT COUNT(*) AS n FROM $table')
              .getSingle())
          .read<int>('n');

  Future<int> xp() async =>
      (await app.db
              .customSelect(
                'SELECT COALESCE(SUM(amount), 0) AS n FROM xp_transactions',
              )
              .getSingle())
          .read<int>('n');

  Future<void> today(HabitAction action) => app.tracking.perform(
    habitId: builtInWaterHabitId,
    action: action,
    date: day1,
  );

  test('the pair returns exactly to (v, s), and a version-only guard would '
      'accept the consumed render again', () async {
    final arc = await startRolling(app, day1);
    app.clock.current = s;
    await today(HabitAction.increment);
    await today(HabitAction.increment);
    await today(HabitAction.increment); // v = 3 at s
    final second = s.millisecondsSinceEpoch ~/ 1000;
    final t = await published(); // the render token T names this pair
    expect(t, (3, second));
    final render = {
      'sessionId': arc.id,
      'date': day1.toIsoString(),
      'value': t.$1,
      'stamp': t.$2,
    };

    // The widget commits T at s.
    final first = await runWidgetCommand(container, render);
    expect(first.outcome, CommandOutcome.committed);
    expect(await published(), (4, second));

    // Today's "−" at s.
    await today(HabitAction.decrement);
    expect(app.clock.now(), s, reason: 'the clock never moved');
    expect(await published(), t, reason: 'A → B → A in one second');

    // The Dart guard alone (value and stamp) accepts the consumed render:
    // were it not for S3, the replay would write again.
    final progressRows = await count('daily_habit_progress_entries');
    final xpBefore = await xp();
    final replay = await runWidgetCommand(container, render);
    expect(replay.outcome, CommandOutcome.committed);
    expect(await published(), (4, second));
    expect(await count('daily_habit_progress_entries'), progressRows);
    expect(await xp(), greaterThanOrEqualTo(xpBefore));
  });

  test('a stamp one second later is a new version: the guard refuses it '
      '(V1 needs all three writes in one second)', () async {
    final arc = await startRolling(app, day1);
    app.clock.current = s;
    await today(HabitAction.increment);
    final t = await published();
    final render = {
      'sessionId': arc.id,
      'date': day1.toIsoString(),
      'value': t.$1,
      'stamp': t.$2,
    };
    expect(
      (await runWidgetCommand(container, render)).outcome,
      CommandOutcome.committed,
    );
    app.clock.current = s.add(const Duration(seconds: 1));
    await today(HabitAction.decrement);
    expect((await published()).$1, t.$1);
    expect((await published()).$2, t.$2 + 1);
    final replay = await runWidgetCommand(container, render);
    expect(replay.outcome, CommandOutcome.refused);
    expect(replay.reason, 'staleRender');
  });
}
