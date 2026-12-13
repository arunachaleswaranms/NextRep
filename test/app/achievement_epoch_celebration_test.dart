import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nextrep/app/app_restart.dart';
import 'package:nextrep/app/dependencies.dart';
import 'package:nextrep/app/runtime.dart';
import 'package:nextrep/app/theme/winter_theme.dart';
import 'package:nextrep/core/time/local_date.dart';
import 'package:nextrep/core/utils/serial_queue.dart';
import 'package:nextrep/data/drift_achievement_repository.dart';
import 'package:nextrep/domain/achievement/achievement.dart';
import 'package:nextrep/domain/achievement/achievement_repository.dart';
import 'package:nextrep/domain/progress/habit_progress_rules.dart';
import 'package:nextrep/domain/reminder/hydration_planner.dart';
import 'package:nextrep/features/achievements/achievements_controller.dart';
import 'package:nextrep/features/arc_widget/quick_hydration_command.dart';
import 'package:nextrep/features/celebration/celebration_overlay.dart';
import 'package:nextrep/features/celebration/celebration_queue.dart';

import '../support/fakes.dart';
import '../support/pause_support.dart';
import '../support/sound_app.dart' show recordHaptics;

/// Phase 13E3 review F1: achievements earned by a widget glass, and their
/// celebrations, across the shared engine's UI epochs (W9).
///
/// Device evidence behind it (API 31, temporary trace build): with the
/// routed UI still running after Back or Home, a widget glass refreshed
/// Today in the background, whose sync stored First Rep; its card was
/// "presented" and dismissed by its hold timer while no activity showed
/// the app, so it was never seen. And on a relaunch, the previous epoch's
/// UI resumed and ran its own syncs before the new one started.
///
/// Synthetic data only.

/// Holds the next [reconcileUnlocks] (after its history was read) until
/// released, shared by every epoch's repository.
final class _Gate {
  Completer<void>? _release;
  Completer<void>? reached;

  void arm() {
    _release = Completer<void>();
    reached = Completer<void>();
  }

  void release() => _release?.complete();
}

final class _GatedAchievements implements AchievementRepository {
  _GatedAchievements(this._inner, this._gate);

  final AchievementRepository _inner;
  final _Gate _gate;

  @override
  Future<List<AchievementUnlock>> unlocks(int sessionId) =>
      _inner.unlocks(sessionId);

  @override
  Future<UnlockChanges> reconcileUnlocks(
    int sessionId,
    List<EarnedAchievement> earned, {
    required LocalDate today,
    required DateTime at,
  }) async {
    if (_gate._release case final release? when !release.isCompleted) {
      final reached = _gate.reached!;
      if (!reached.isCompleted) {
        reached.complete();
        await release.future;
      }
    }
    return _inner.reconcileUnlocks(sessionId, earned, today: today, at: at);
  }
}

void main() {
  final day1 = LocalDate(2026, 12, 8);
  late TestApp app;
  late _Gate gate;

  setUp(() {
    app = TestApp(memoryDatabase(), FakeClock(DateTime(2026, 12, 8, 9)));
    gate = _Gate();
  });
  tearDown(() => app.db.close());

  /// The app's providers over [app]'s database; [perEpochQueue] gives
  /// each epoch its own achievement queue, as an instance-local queue did
  /// on the reviewed head.
  ProviderContainer containerFor({bool perEpochQueue = false}) {
    final container = ProviderContainer(
      overrides: [
        appDatabaseProvider.overrideWithValue(app.db),
        clockProvider.overrideWithValue(app.clock),
        reminderSchedulerProvider.overrideWithValue(app.scheduler),
        achievementRepositoryProvider.overrideWith((ref) {
          ref.watch(appEpochProvider);
          return _GatedAchievements(DriftAchievementRepository(app.db), gate);
        }),
        if (perEpochQueue)
          achievementWorkQueueProvider.overrideWith((ref) {
            ref.watch(appEpochProvider);
            return SerialQueue();
          }),
      ],
      retry: (_, _) => null,
    );
    addTearDown(container.dispose);
    return container;
  }

  /// Every celebration ever queued, in order (the overlay may have
  /// dismissed some since).
  List<String> recordCelebrations(ProviderContainer container) {
    final seen = <String>[];
    final known = Set<CelebrationEvent>.identity();
    container.listen(celebrationQueueProvider, (_, next) {
      for (final e in next) {
        if (known.add(e) && e is AchievementCelebration) {
          seen.addAll([for (final u in e.unlocks) u.key.id]);
        }
      }
    }, fireImmediately: true);
    return seen;
  }

  Future<List<String>> stored() async => [
    for (final row
        in await app.db
            .customSelect(
              'SELECT achievement_key FROM achievement_unlocks '
              'ORDER BY achievement_key',
            )
            .get())
      row.read<String>('achievement_key'),
  ];

  Future<int> water() async {
    final rows = await app.db
        .customSelect(
          'SELECT current_value FROM daily_habit_progress_entries '
          "WHERE habit_id = 'water'",
        )
        .get();
    return rows.isEmpty ? 0 : rows.single.read<int>('current_value');
  }

  Future<void> today(ProviderContainer c, HabitAction action, int n) async {
    for (var i = 0; i < n; i++) {
      app.clock.advance(const Duration(minutes: 1));
      await c
          .read(habitTrackingServiceProvider)
          .perform(habitId: builtInWaterHabitId, action: action, date: day1);
    }
  }

  /// One "+1" through the command path (H12: no achievement work in it).
  Future<void> widgetGlass(ProviderContainer c, int sessionId) async {
    app.clock.advance(const Duration(minutes: 1));
    final at = await app.progress.progressUpdatedAt(
      sessionId,
      builtInWaterHabitId,
      day1,
    );
    final result = await runWidgetCommand(c, {
      'sessionId': sessionId,
      'date': day1.toIsoString(),
      'value': await water(),
      'stamp': at == null ? 0 : at.millisecondsSinceEpoch ~/ 1000,
    });
    expect(result.outcome, CommandOutcome.committed);
  }

  /// An Arc at 7 of 8 glasses: First Rep not earned, nothing stored.
  Future<int> arcAtSeven(ProviderContainer c) async {
    final arc = await startRolling(app, day1);
    await today(c, HabitAction.increment, 7);
    expect(await stored(), isEmpty);
    return arc.id;
  }

  group('headless command (H12)', () {
    test('1. a widget glass earns First Rep (the history qualifies) but '
        'stores nothing', () async {
      final c = containerFor();
      final arc = await arcAtSeven(c);
      await widgetGlass(c, arc);
      expect(await water(), 8);
      expect(await stored(), isEmpty, reason: 'no sync in the command');
      // The next sync stores it: the glass did earn it.
      await app.achievements.reconcile();
      expect(await stored(), ['first_rep']);
    });

    test(
      '2. the command and its afterCommand neither sync nor celebrate',
      () async {
        final c = containerFor();
        final celebrated = recordCelebrations(c);
        final arc = await arcAtSeven(c);
        await widgetGlass(c, arc);
        await afterWidgetCommand(c, CommandOutcome.committed);
        expect(await stored(), isEmpty);
        expect(celebrated, isEmpty);
      },
    );
  });

  group('the next app sync', () {
    test('3. opening the app (launch sync, then Today) stores it once and '
        'celebrates it once', () async {
      final c = containerFor();
      final celebrated = recordCelebrations(c);
      final arc = await arcAtSeven(c);
      await widgetGlass(c, arc);
      final sync = c.read(achievementSyncProvider);
      await Future.wait([sync.run(), sync.run()]);
      expect(await stored(), ['first_rep']);
      expect(celebrated, ['first_rep']);
    });

    test('5. a fresh process after it was celebrated: stored, nothing '
        'celebrated again', () async {
      final first = containerFor();
      final arc = await arcAtSeven(first);
      await widgetGlass(first, arc);
      await first.read(achievementSyncProvider).run();
      first.dispose();
      final fresh = containerFor();
      final celebrated = recordCelebrations(fresh);
      await fresh.read(achievementSyncProvider).run();
      await fresh.read(achievementSyncProvider).run();
      expect(await stored(), ['first_rep']);
      expect(celebrated, isEmpty);
    });

    for (final perEpoch in [true, false]) {
      test(
        '8. a relaunch while a sync that read the history before the '
        'glass is held: '
        '${perEpoch ? 'a queue per epoch (reviewed head) reproduces a '
                  'second celebration of the one stored unlock' : 'the engine-wide queue celebrates it once'}',
        () async {
          final c = containerFor(perEpochQueue: perEpoch);
          final celebrated = recordCelebrations(c);
          final arc = await arcAtSeven(c);
          await c.read(achievementSyncProvider).run(); // The launch's backfill.
          // The old UI's Today refresh reads the history at 7 and is held
          // before it changes the unlocks.
          gate.arm();
          final older = c.read(achievementSyncProvider).run();
          await gate.reached!.future;
          await widgetGlass(c, arc); // 8: First Rep earned.
          c.read(appEpochProvider.notifier).relaunch();
          final newer = c.read(achievementSyncProvider);
          final launch = newer.run(); // The new launch's sync.
          await pumpEventQueue(times: 100);
          gate.release();
          await Future.wait([older, launch]);
          await newer.run(); // Today's refresh after the glass.
          expect(await stored(), [
            'first_rep',
          ], reason: 'stored once at the end');
          expect(
            celebrated,
            perEpoch ? ['first_rep', 'first_rep'] : ['first_rep'],
          );
        },
      );
    }

    test('9. the app opens while a widget command is finishing (its '
        'reminders still in flight): one celebration', () async {
      final c = containerFor();
      final celebrated = recordCelebrations(c);
      final arc = await arcAtSeven(c);
      await c.read(achievementSyncProvider).run();
      final reminders = Completer<void>();
      await c
          .read(reminderServiceProvider)
          .update((p) => p.copyWith(dailyEnabled: true));
      app.scheduler.scheduleGate = reminders.future;
      await widgetGlass(c, arc);
      final after = afterWidgetCommand(c, CommandOutcome.committed);
      c.read(appEpochProvider.notifier).relaunch();
      await c.read(achievementSyncProvider).run(); // The new launch.
      reminders.complete();
      await after;
      // Today's refresh for the command's arcRefresh.
      await c.read(achievementSyncProvider).run();
      expect(await stored(), ['first_rep']);
      expect(celebrated, ['first_rep']);
    });

    test('10. many triggers across two epochs (launch, Today, refresh, '
        'Journey, resume; then a relaunch): one celebration', () async {
      final c = containerFor();
      final celebrated = recordCelebrations(c);
      final arc = await arcAtSeven(c);
      await widgetGlass(c, arc);
      final runs = <Future<void>>[
        for (var i = 0; i < 5; i++) c.read(achievementSyncProvider).run(),
      ];
      c.read(appEpochProvider.notifier).relaunch();
      runs.addAll([
        for (var i = 0; i < 5; i++) c.read(achievementSyncProvider).run(),
      ]);
      await Future.wait(runs);
      expect(await stored(), ['first_rep']);
      expect(celebrated, ['first_rep']);
    });

    test('a sync the previous epoch asks for after a relaunch (its UI '
        'resumed first) and the new launch\'s sync: one celebration, no '
        'error', () async {
      final c = containerFor();
      final celebrated = recordCelebrations(c);
      final arc = await arcAtSeven(c);
      final old = c.read(achievementSyncProvider);
      await widgetGlass(c, arc);
      c.read(appEpochProvider.notifier).relaunch();
      final newer = c.read(achievementSyncProvider);
      await Future.wait([old.run(), newer.run(), old.run()]);
      await newer.run();
      expect(await stored(), ['first_rep']);
      expect(celebrated, ['first_rep']);
    });

    test('11. a restore: what the replaced data earned is never shown, '
        'and a later legitimate unlock is celebrated once', () async {
      final c = containerFor();
      final celebrated = recordCelebrations(c);
      final arc = await arcAtSeven(c);
      await c.read(achievementSyncProvider).run();
      final backup = await c.read(backupServiceProvider).export(); // At 7.
      await widgetGlass(c, arc);
      // A sync of the old data is held while the restore runs.
      gate.arm();
      final older = c.read(achievementSyncProvider).run();
      await gate.reached!.future;
      final restoring = () async {
        final service = c.read(backupServiceProvider);
        await service.restore(await service.inspect(backup.bytes));
        c.read(appEpochProvider.notifier).restart();
      }();
      await pumpEventQueue(times: 50);
      gate.release();
      await Future.wait([older, restoring]);
      // Read at once, before any later sync could heal it (final review,
      // F1-R): the held sync's write named the replaced arc and was refused.
      expect(await stored(), isEmpty);
      expect(celebrated, isEmpty, reason: 'nothing of the replaced data');
      expect(c.read(celebrationQueueProvider), isEmpty);
      // The restored Arc, at 7; then a legitimate glass.
      await c.read(achievementSyncProvider).run();
      final restored = (await app.sessions.listSessions()).last.id;
      await widgetGlass(c, restored);
      await c.read(achievementSyncProvider).run();
      await c.read(achievementSyncProvider).run();
      expect(celebrated, ['first_rep']);
      expect(await stored(), ['first_rep']);
    });

    test('12. undo and re-earn, unchanged: within one launch the re-earned '
        'unlock is stored again and not celebrated again; a new launch is '
        'a new app session, as before 13E3', () async {
      final c = containerFor();
      final celebrated = recordCelebrations(c);
      final arc = await arcAtSeven(c);
      final sync = c.read(achievementSyncProvider);
      await sync.run();
      await widgetGlass(c, arc);
      await sync.run();
      await today(c, HabitAction.decrement, 1);
      await sync.run();
      expect(await stored(), isEmpty);
      await widgetGlass(c, arc);
      await sync.run();
      expect(await stored(), ['first_rep']);
      expect(celebrated, ['first_rep']);
      // As when each launch had its own engine.
      await today(c, HabitAction.decrement, 1);
      await sync.run();
      c.read(appEpochProvider.notifier).relaunch();
      await widgetGlass(c, arc);
      await c.read(achievementSyncProvider).run();
      expect(celebrated, ['first_rep', 'first_rep']);
      expect(await stored(), ['first_rep']);
    });
  });

  group('the overlay under the shared engine', () {
    /// The routed app's shape: the overlay above a screen, rebuilt (as
    /// `_RoutedApp` is) for every epoch.
    Widget host(ProviderContainer c) => UncontrolledProviderScope(
      container: c,
      child: Consumer(
        builder: (context, ref, _) => KeyedSubtree(
          key: ValueKey(ref.watch(appEpochProvider)),
          child: MaterialApp(
            theme: buildWinterTheme(),
            builder: (context, child) => CelebrationOverlay(child: child!),
            home: const SizedBox(),
          ),
        ),
      ),
    );

    /// As the engine reports it: through the lifecycle channel, which
    /// fills in the states in between.
    Future<void> lifecycle(WidgetTester tester, AppLifecycleState s) async {
      await tester.binding.defaultBinaryMessenger.handlePlatformMessage(
        SystemChannels.lifecycle.name,
        SystemChannels.lifecycle.codec.encodeMessage(s.toString()),
        (_) {},
      );
      await tester.pump();
    }

    /// What the runtime does when a new launch's activity attaches.
    Future<void> reopen(
      WidgetTester tester,
      ProviderContainer c, {
      bool resumedFirst = false,
    }) async {
      final epoch = c.read(appEpochProvider.notifier);
      if (resumedFirst) await lifecycle(tester, AppLifecycleState.resumed);
      epoch.beginRelaunch();
      if (!resumedFirst) await lifecycle(tester, AppLifecycleState.resumed);
      await tester.pump(const Duration(milliseconds: 400));
      epoch.relaunch();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
    }

    int achievementHaptics(List<String> haptics) =>
        haptics.where((h) => h == 'HapticFeedbackType.lightImpact').length;

    Future<int> earnInBackground(
      WidgetTester tester,
      ProviderContainer c,
    ) => tester
        .runAsync(() async {
          final arc = await arcAtSeven(c);
          await c.read(achievementSyncProvider).run(); // The launch's sync.
          await widgetGlass(c, arc);
          // Today's refresh for the command's arcRefresh, in the background.
          await c.read(achievementSyncProvider).run();
          return arc;
        })
        .then((arc) => arc!);

    for (final leave in [
      AppLifecycleState.detached,
      AppLifecycleState.paused,
    ]) {
      final how = leave == AppLifecycleState.detached ? 'Back' : 'Home';
      testWidgets('4. cached engine, $how, then a widget glass: the card '
          'waits unseen (no hold, no haptic) and is shown once on return', (
        tester,
      ) async {
        final haptics = recordHaptics(tester);
        final c = containerFor();
        await tester.pumpWidget(host(c));
        await lifecycle(tester, leave);
        await earnInBackground(tester, c);
        await tester.pump(const Duration(seconds: 10));
        final queue = c.read(celebrationQueueProvider);
        expect(queue, hasLength(1), reason: 'not dismissed unseen');
        expect(achievementHaptics(haptics), 0);
        expect(
          c.read(celebrationQueueProvider.notifier).wasShown(queue.single),
          isFalse,
        );
        if (leave == AppLifecycleState.detached) {
          await reopen(tester, c);
        } else {
          await lifecycle(tester, AppLifecycleState.resumed);
          await tester.pump(const Duration(milliseconds: 100));
        }
        expect(find.text('First Rep'), findsOneWidget);
        expect(achievementHaptics(haptics), 1);
        await tester.pump(const Duration(seconds: 4));
        await tester.pumpAndSettle();
        expect(c.read(celebrationQueueProvider), isEmpty);
        expect(find.text('First Rep'), findsNothing);
        expect(await tester.runAsync(stored), ['first_rep']);
      });
    }

    testWidgets('4b. the previous UI resumes before the attach is known: '
        'the same card continues into the new launch, one haptic', (
      tester,
    ) async {
      final haptics = recordHaptics(tester);
      final c = containerFor();
      await tester.pumpWidget(host(c));
      await lifecycle(tester, AppLifecycleState.detached);
      await earnInBackground(tester, c);
      await reopen(tester, c, resumedFirst: true);
      expect(find.text('First Rep'), findsOneWidget);
      expect(achievementHaptics(haptics), 1);
      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();
      expect(c.read(celebrationQueueProvider), isEmpty);
    });

    testWidgets('6. Back before dismissal, then a relaunch on the same '
        'engine: the card never comes back', (tester) async {
      final haptics = recordHaptics(tester);
      final c = containerFor();
      await tester.pumpWidget(host(c));
      await tester.runAsync(() async {
        final arc = await arcAtSeven(c);
        await widgetGlass(c, arc);
        await c.read(achievementSyncProvider).run(); // The app's sync.
      });
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text('First Rep'), findsOneWidget);
      expect(achievementHaptics(haptics), 1);
      await tester.pump(const Duration(seconds: 1));
      await lifecycle(tester, AppLifecycleState.detached); // Back.
      await reopen(tester, c);
      await tester.pumpAndSettle();
      expect(find.text('First Rep'), findsNothing);
      expect(c.read(celebrationQueueProvider), isEmpty);
      expect(achievementHaptics(haptics), 1);
    });

    testWidgets('7. Back after dismissal, then a relaunch: nothing', (
      tester,
    ) async {
      final haptics = recordHaptics(tester);
      final c = containerFor();
      await tester.pumpWidget(host(c));
      await tester.runAsync(() async {
        final arc = await arcAtSeven(c);
        await widgetGlass(c, arc);
        await c.read(achievementSyncProvider).run();
      });
      await tester.pump(const Duration(milliseconds: 100));
      await tester.tap(find.text('First Rep'));
      await tester.pumpAndSettle();
      expect(c.read(celebrationQueueProvider), isEmpty);
      await lifecycle(tester, AppLifecycleState.detached);
      await reopen(tester, c);
      await tester.runAsync(() => c.read(achievementSyncProvider).run());
      await tester.pumpAndSettle();
      expect(find.text('First Rep'), findsNothing);
      expect(achievementHaptics(haptics), 1);
    });

    testWidgets('a restore drops a card that was waiting unseen', (
      tester,
    ) async {
      final c = containerFor();
      await tester.pumpWidget(host(c));
      await lifecycle(tester, AppLifecycleState.paused);
      await earnInBackground(tester, c);
      expect(c.read(celebrationQueueProvider), hasLength(1));
      c.read(appEpochProvider.notifier).restart();
      await lifecycle(tester, AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      expect(c.read(celebrationQueueProvider), isEmpty);
      expect(find.text('First Rep'), findsNothing);
    });
  });
}
