import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nextrep/app/app_restart.dart';
import 'package:nextrep/app/arc_refresh.dart';
import 'package:nextrep/app/dependencies.dart';
import 'package:nextrep/core/errors/app_failure.dart';
import 'package:nextrep/core/time/local_date.dart';
import 'package:nextrep/domain/progress/habit_progress_rules.dart';
import 'package:nextrep/domain/reminder/hydration_planner.dart';

import '../support/fakes.dart';
import '../support/guarded_glass.dart';
import '../support/pause_support.dart';

/// Phase 13E3, kept in 13I-B: a second, guarded Water write beside Today's
/// over the app's real providers. The interactive widget that made it is
/// gone; the test-only driver (`test/support/guarded_glass.dart`) stands in,
/// so the shared transaction's guarantees keep their tests.
void main() {
  late TestApp app;
  late ProviderContainer container;
  final day1 = LocalDate(2026, 12, 8);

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

  Future<int> water() async {
    final rows = await app.db
        .customSelect(
          "SELECT current_value FROM daily_habit_progress_entries "
          "WHERE habit_id = 'water'",
        )
        .get();
    return rows.isEmpty ? 0 : rows.single.read<int>('current_value');
  }

  Future<Map<Object?, Object?>> renderOf(int sessionId) async {
    final at = await app.progress.progressUpdatedAt(
      sessionId,
      builtInWaterHabitId,
      day1,
    );
    return {
      'sessionId': sessionId,
      'date': day1.toIsoString(),
      'value': await water(),
      'stamp': at == null ? 0 : at.millisecondsSinceEpoch ~/ 1000,
    };
  }

  group('runCommand', () {
    test('a current render commits one glass', () async {
      final arc = await startRolling(app, day1);
      final result = await runWidgetCommand(container, await renderOf(arc.id));
      expect(result.outcome, CommandOutcome.committed);
      expect(await water(), 1);
    });

    test('the same render again is stale: refused, nothing written', () async {
      final arc = await startRolling(app, day1);
      final render = await renderOf(arc.id);
      await runWidgetCommand(container, render);
      app.clock.advance(const Duration(minutes: 1));
      final again = await runWidgetCommand(container, render);
      expect(again.outcome, CommandOutcome.refused);
      expect(again.reason, DomainRule.staleRender.name);
      expect(await water(), 1);
    });

    test('a render of another arc is refused before any write', () async {
      final arc = await startRolling(app, day1);
      final render = {...await renderOf(arc.id), 'sessionId': arc.id + 1};
      final result = await runWidgetCommand(container, render);
      expect(result.outcome, CommandOutcome.refused);
      expect(await water(), 0);
    });

    test('a render of another day is refused (staleDay)', () async {
      final arc = await startRolling(app, day1);
      final render = await renderOf(arc.id);
      app.clock.current = DateTime(2026, 12, 9, 0, 0, 5);
      final result = await runWidgetCommand(container, render);
      expect(result.outcome, CommandOutcome.refused);
      expect(result.reason, DomainRule.staleDay.name);
      expect(await water(), 0);
    });

    for (final (name, bad) in <(String, Map<Object?, Object?>)>[
      ('no fields', {}),
      ('a string id', {'sessionId': '1'}),
      ('a short date', {'date': '2026-12-8'}),
      ('an impossible date', {'date': '2026-13-40'}),
      ('a negative value', {'value': -1}),
      ('a negative stamp', {'stamp': -1}),
      ('a double value', {'value': 1.0}),
      ('id 0', {'sessionId': 0}),
    ]) {
      test(
        'malformed arguments ($name) are refused before any write',
        () async {
          final arc = await startRolling(app, day1);
          final render = {...await renderOf(arc.id), ...bad};
          if (bad.isEmpty) render.clear();
          final result = await runWidgetCommand(container, render);
          expect(result.outcome, CommandOutcome.refused);
          expect(result.reason, 'badArguments');
          expect(await water(), 0);
        },
      );
    }

    test(
      'the goal reached elsewhere: refused (goalReached), no write',
      () async {
        final arc = await startRolling(app, day1);
        await app.tracking.activateMinimumDay(date: day1, sessionId: arc.id);
        for (var i = 0; i < 3; i++) {
          app.clock.advance(const Duration(minutes: 1));
          await app.tracking.perform(
            habitId: builtInWaterHabitId,
            action: HabitAction.increment,
            date: day1,
          );
        }
        final result = await runWidgetCommand(
          container,
          await renderOf(arc.id),
        );
        expect(result.outcome, CommandOutcome.refused);
        expect(result.reason, 'goalReached');
        expect(await water(), 3);
      },
    );

    test(
      'a database error before the transaction: failedBeforeWrite',
      () async {
        final arc = await startRolling(app, day1);
        final render = await renderOf(arc.id);
        await app.db.customStatement('DROP TABLE xp_transactions');
        final result = await runWidgetCommand(container, render);
        // The XP read inside the transaction fails, before the first write.
        expect(result.outcome, CommandOutcome.failedBeforeWrite);
        expect(result.reason, 'persistence');
        expect(await water(), 0);
      },
    );
  });

  group('afterCommand', () {
    int calls() => app.scheduler.scheduleCalls + app.scheduler.cancelCalls;

    for (final outcome in CommandOutcome.values) {
      final reconciles =
          outcome == CommandOutcome.committed ||
          outcome == CommandOutcome.unknown;
      test(
        'after ${outcome.name}: Today re-reads'
        '${reconciles ? ' and reminders are re-planned' : ', reminders untouched'}',
        () async {
          await startRolling(app, day1);
          final refresh = container.read(arcRefreshProvider);
          final before = calls();
          await afterWidgetCommand(container, outcome);
          expect(container.read(arcRefreshProvider), refresh + 1);
          expect(calls() > before, reconciles);
        },
      );
    }
  });

  group('a relaunch on the same engine', () {
    test('carries its own payload; a restore restart carries none', () {
      final epoch = container.read(appEpochProvider.notifier);
      expect(epoch.launchPayloadFor(0), isNull);
      epoch.relaunch(payload: 'journal');
      expect(container.read(appEpochProvider), 1);
      expect(epoch.launchPayloadFor(1), 'journal');
      epoch.restart();
      expect(container.read(appEpochProvider), 2);
      expect(epoch.launchPayloadFor(2), isNull);
      epoch.relaunch();
      expect(epoch.launchPayloadFor(3), isNull);
    });
  });
}
