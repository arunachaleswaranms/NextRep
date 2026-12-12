import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nextrep/app/app_info.dart';
import 'package:nextrep/app/app_restart.dart';
import 'package:nextrep/app/dependencies.dart';
import 'package:nextrep/app/runtime.dart';
import 'package:nextrep/core/time/local_date.dart';
import 'package:nextrep/core/utils/serial_queue.dart';
import 'package:nextrep/data/local_notification_scheduler.dart';
import 'package:nextrep/domain/backup/backup_service.dart';
import 'package:nextrep/domain/progress/habit_progress_rules.dart';
import 'package:nextrep/domain/reminder/hydration_planner.dart';
import 'package:nextrep/domain/reminder/reminder_preferences.dart';
import 'package:nextrep/domain/reminder/reminder_service.dart';
import 'package:nextrep/features/arc_widget/quick_hydration_command.dart';
import 'package:timezone/timezone.dart' as tz;

import '../support/fakes.dart';
import '../support/pause_support.dart';

/// Phase 13E3 review F2: reminder reconciliation across UI epochs.
///
/// The engine keeps one notification scheduler (and its memory of what it
/// scheduled) for its whole run, while a relaunch or a restore rebuilds
/// [reminderServiceProvider]. Each scenario holds an older service's
/// reconciliation inside the real [LocalNotificationScheduler], over the
/// plugin's mocked Android channel, lets a newer one run, releases the
/// older one, and compares what the plugin holds (every id, title, body
/// and scheduled instant) with a clean reconciliation of storage.
///
/// Each scenario runs twice: once with a queue per epoch, which is what an
/// instance-local queue amounts to (the reviewed head), and once as the app
/// composes it now (one queue for the engine's run). The first must
/// reproduce a wrong final state; the second must end clean.
const _channel = MethodChannel('dexterous.com/flutter/local_notifications');

final class _Hold {
  _Hold(this.method, {this.fail = false});

  final String method;
  final bool fail;
  final reached = Completer<void>();
  final _release = Completer<void>();

  void release() => _release.complete();
}

/// The Android plugin as the platform side would see it: what is pending,
/// by id, with every argument of its `zonedSchedule`.
final class _Plugin {
  _Plugin() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_channel, _handle);
  }

  final pending = <int, Map<Object?, Object?>>{};
  _Hold? _hold;

  /// Holds the next call of [method] until released (and then fails it if
  /// [fail]).
  _Hold holdNext(String method, {bool fail = false}) =>
      _hold = _Hold(method, fail: fail);

  Future<Object?> _handle(MethodCall call) async {
    if (_hold case final hold? when hold.method == call.method) {
      _hold = null;
      hold.reached.complete();
      await hold._release.future;
      if (hold.fail) throw PlatformException(code: 'error');
    }
    switch (call.method) {
      case 'initialize':
        return true;
      case 'getNotificationAppLaunchDetails':
        return null;
      case 'areNotificationsEnabled' || 'requestNotificationsPermission':
        return true;
      case 'zonedSchedule':
        final args = call.arguments as Map<Object?, Object?>;
        pending[args['id']! as int] = args;
        return null;
      case 'cancel':
        pending.remove((call.arguments as Map<Object?, Object?>)['id']);
        return null;
      case 'cancelAllPendingNotifications' || 'cancelAll':
        pending.clear();
        return null;
      case 'pendingNotificationRequests':
        return [
          for (final MapEntry(:key, :value) in pending.entries)
            {
              'id': key,
              'title': value['title'],
              'body': value['body'],
              'payload': value['payload'],
            },
        ];
    }
    throw MissingPluginException(call.method);
  }

  /// id → "title | body | instant": what would fire, and when.
  Map<int, String> get inventory => {
    for (final MapEntry(:key, :value) in pending.entries)
      key:
          '${value['title']} | ${value['body']} | '
          '${value['scheduledDateTimeISO8601']}',
  };
}

enum _Queues {
  /// One queue per epoch: the reviewed head (an instance-local queue).
  perEpoch,

  /// The app's composition: one queue for the engine's run.
  engineWide,
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  // The plugin refuses instants in the real past: Day 1 is two days ahead.
  final today = DateTime.now();
  final day1 = LocalDate(today.year, today.month, today.day).addDays(2);
  late _Plugin plugin;
  late TestApp app;
  late LocalNotificationScheduler scheduler;

  setUp(() async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    AndroidFlutterLocalNotificationsPlugin.registerWith();
    plugin = _Plugin();
    app = TestApp(memoryDatabase(), FakeClock(DateTime(2026)));
    scheduler = LocalNotificationScheduler(FlutterLocalNotificationsPlugin());
    await scheduler.initialize(onTap: (_) {});
  });

  tearDown(() async {
    debugDefaultTargetPlatformOverride = null;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_channel, null);
    await app.db.close();
  });

  ProviderContainer containerWith(_Queues queues) {
    final container = ProviderContainer(
      overrides: [
        appDatabaseProvider.overrideWithValue(app.db),
        clockProvider.overrideWithValue(app.clock),
        reminderSchedulerProvider.overrideWithValue(scheduler),
        if (queues == _Queues.perEpoch) ...[
          reminderWorkQueueProvider.overrideWith((ref) {
            ref.watch(appEpochProvider);
            return SerialQueue();
          }),
          // The reviewed head's restore cancelled outside any reminder queue.
          backupServiceProvider.overrideWith(
            (ref) => BackupService(
              store: ref.watch(backupStoreProvider),
              scheduler: ref.watch(reminderSchedulerProvider),
              clock: ref.watch(clockProvider),
              appVersion: appVersion,
            ),
          ),
        ],
      ],
      retry: (_, _) => null,
    );
    addTearDown(container.dispose);
    return container;
  }

  /// What a clean reconciliation of storage, right now, would leave.
  Future<Map<int, String>> clean() async {
    final plan = await ReminderService(
      sessions: app.sessions,
      progress: app.progress,
      preferences: app.reminderStore,
      scheduler: FakeReminderScheduler(),
      clock: app.clock,
    ).reconcile();
    return {
      for (final r in plan)
        r.id:
            '${r.title} | ${r.body} | '
            '${tz.TZDateTime.from(r.at, tz.UTC).toIso8601String()}',
    };
  }

  Future<int> water() async {
    final rows = await app.db
        .customSelect(
          'SELECT current_value FROM daily_habit_progress_entries '
          "WHERE habit_id = 'water'",
        )
        .get();
    return rows.isEmpty ? 0 : rows.single.read<int>('current_value');
  }

  Future<void> todayGlasses(ProviderContainer container, int n) async {
    for (var i = 0; i < n; i++) {
      await container
          .read(habitTrackingServiceProvider)
          .perform(
            habitId: builtInWaterHabitId,
            action: HabitAction.increment,
            date: day1,
          );
    }
  }

  Future<Map<Object?, Object?>> render(int sessionId) async {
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

  /// An Arc on Day 1 at 10:00 with every reminder on, two glasses logged
  /// through Today and the reminders reconciled.
  Future<int> arcWithReminders(ProviderContainer container) async {
    final arc = await startRolling(app, day1);
    app.clock.current = DateTime(day1.year, day1.month, day1.day, 10);
    final saved = await container
        .read(reminderServiceProvider)
        .update(
          (p) => p.copyWith(
            dailyEnabled: true,
            reflectionEnabled: true,
            hydrationEnabled: true,
          ),
        );
    expect(saved, ReminderUpdate.saved);
    await todayGlasses(container, 2);
    await container.read(reminderServiceProvider).reconcile();
    expect(plugin.inventory, await clean());
    return arc.id;
  }

  /// A widget command that commits, and its `afterCommand` (not awaited, as
  /// Kotlin posts it), held in the scheduler at [method].
  Future<(Future<void>, _Hold)> heldWidgetReconcile(
    ProviderContainer container,
    int sessionId, {
    String method = 'pendingNotificationRequests',
    bool fail = false,
    CommandOutcome outcome = CommandOutcome.committed,
  }) async {
    final result = await runWidgetCommand(container, await render(sessionId));
    expect(result.outcome, CommandOutcome.committed);
    final hold = plugin.holdNext(method, fail: fail);
    final after = afterWidgetCommand(container, outcome);
    await hold.reached.future;
    return (after, hold);
  }

  /// Runs [newer] while the older reconciliation is held, then releases it,
  /// and returns whether [newer] could finish before the release.
  Future<bool> raceAgainst(_Hold older, Future<void> Function() newer) async {
    var done = false;
    final run = newer().then((_) => done = true);
    await pumpEventQueue(times: 200);
    final before = done;
    older.release();
    await run;
    return before;
  }

  for (final queues in _Queues.values) {
    final serial = queues == _Queues.engineWide;
    final expectation = serial
        ? 'the final state is a clean reconciliation'
        : 'reproduced: the older plan lands last';

    group('${queues.name} queue', () {
      test('relaunch on the same engine while a widget reconciliation is '
          'held before scheduling; Today then reaches the goal: '
          '$expectation', () async {
        final container = containerWith(queues);
        final arc = await arcWithReminders(container);
        final older = container.read(reminderServiceProvider);
        final (after, hold) = await heldWidgetReconcile(container, arc);

        container.read(appEpochProvider.notifier).relaunch();
        final newer = container.read(reminderServiceProvider);
        expect(identical(newer, older), isFalse, reason: 'a new instance');
        app.clock.advance(const Duration(minutes: 10));
        await todayGlasses(container, 5);
        expect(await water(), 8);

        final overtook = await raceAgainst(hold, newer.reconcile);
        await after;
        expect(overtook, !serial, reason: 'the newer one waits only if shared');
        final expected = await clean();
        if (serial) {
          expect(plugin.inventory, expected);
        } else {
          expect(plugin.inventory, isNot(expected));
          // Today's nudges of the 3-glass plan are back after the goal.
          expect(
            plugin.inventory.keys.where((id) => id >= 300 && id < 310),
            isNotEmpty,
          );
          expect(expected.keys.where((id) => id >= 300 && id < 310), isEmpty);
        }
        expect(await water(), 8, reason: 'no glass is ever repeated');
      });

      test(
        'a cold widget command is the first reconciliation of its '
        'process, held in the middle of scheduling; after a relaunch the '
        'reminder times change in Settings: the same ids, $expectation',
        () async {
          final container = containerWith(queues);
          final arc = await startRolling(app, day1);
          app.clock.current = DateTime(day1.year, day1.month, day1.day, 10);
          // Stored before this process: nothing scheduled by it yet.
          await app.reminderStore.save(
            ReminderPreferences.defaults.copyWith(
              dailyEnabled: true,
              reflectionEnabled: true,
              hydrationEnabled: true,
            ),
            at: app.clock.now(),
          );
          final (after, hold) = await heldWidgetReconcile(
            container,
            arc.id,
            method: 'zonedSchedule',
          );
          container.read(appEpochProvider.notifier).relaunch();
          final overtook = await raceAgainst(
            hold,
            () => container
                .read(reminderServiceProvider)
                .update(
                  (p) => p.copyWith(
                    dailyTime: const ReminderTime(7, 15),
                    reflectionTime: const ReminderTime(22, 45),
                  ),
                ),
          );
          await after;
          expect(overtook, !serial);
          final expected = await clean();
          expect(plugin.inventory.keys.toSet(), expected.keys.toSet());
          if (serial) {
            expect(plugin.inventory, expected);
          } else {
            // The ids alone agree; what differs is when they fire.
            expect(plugin.inventory, isNot(expected));
          }
          expect(await water(), 1);
        },
      );

      test('a restore (epoch restart) while a widget reconciliation is held: '
          '$expectation', () async {
        final container = containerWith(queues);
        final arc = await arcWithReminders(container);
        // A backup with reminders on, of this Arc at two glasses.
        final backup = container.read(backupServiceProvider);
        final file = await backup.export();
        final (after, hold) = await heldWidgetReconcile(container, arc);

        Future<void> restore() async {
          final checked = await container
              .read(backupServiceProvider)
              .inspect(file.bytes);
          await container.read(backupServiceProvider).restore(checked);
          container.read(appEpochProvider.notifier).restart();
          await container.read(reminderServiceProvider).reconcile();
        }

        final overtook = await raceAgainst(hold, restore);
        await after;
        expect(overtook, !serial);
        final expected = await clean();
        // A restore leaves reminders off: nothing pending.
        expect(expected, isEmpty);
        if (serial) {
          expect(plugin.inventory, isEmpty);
        } else {
          expect(plugin.inventory, isNotEmpty);
        }
      });

      test('reminders turned off in Settings after a relaunch, while a '
          'widget reconciliation is held: $expectation', () async {
        final container = containerWith(queues);
        final arc = await arcWithReminders(container);
        final (after, hold) = await heldWidgetReconcile(container, arc);
        container.read(appEpochProvider.notifier).relaunch();
        final overtook = await raceAgainst(
          hold,
          () => container
              .read(reminderServiceProvider)
              .update(
                (p) => p.copyWith(
                  dailyEnabled: false,
                  reflectionEnabled: false,
                  hydrationEnabled: false,
                ),
              ),
        );
        await after;
        expect(overtook, !serial);
        expect(await clean(), isEmpty);
        expect(plugin.inventory, serial ? isEmpty : isNotEmpty);
      });

      test(
        'an unknown outcome reconciles the same way: $expectation',
        () async {
          final container = containerWith(queues);
          final arc = await arcWithReminders(container);
          final (after, hold) = await heldWidgetReconcile(
            container,
            arc,
            outcome: CommandOutcome.unknown,
          );
          container.read(appEpochProvider.notifier).relaunch();
          app.clock.advance(const Duration(minutes: 5));
          await todayGlasses(container, 5);
          final overtook = await raceAgainst(
            hold,
            container.read(reminderServiceProvider).reconcile,
          );
          await after;
          expect(overtook, !serial);
          final expected = await clean();
          expect(plugin.inventory, serial ? expected : isNot(expected));
        },
      );
    });
  }

  group('engine-wide queue', () {
    test('a scheduler failure in the held reconciliation: the newer one '
        'still ends clean, and the glass stands, never repeated', () async {
      final container = containerWith(_Queues.engineWide);
      final arc = await arcWithReminders(container);
      final (after, hold) = await heldWidgetReconcile(
        container,
        arc,
        fail: true,
      );
      container.read(appEpochProvider.notifier).relaunch();
      app.clock.advance(const Duration(minutes: 10));
      await todayGlasses(container, 5);
      await raceAgainst(
        hold,
        container.read(reminderServiceProvider).reconcile,
      );
      await after; // Reported, never thrown at the command.
      expect(plugin.inventory, await clean());
      expect(await water(), 8);
    });

    test(
      'several widget commands, a resume on the same epoch and a '
      'relaunch, all while the first is held: one clean final state',
      () async {
        final container = containerWith(_Queues.engineWide);
        final arc = await arcWithReminders(container);
        final (first, hold) = await heldWidgetReconcile(container, arc);
        final pending = <Future<void>>[first];
        for (var i = 0; i < 3; i++) {
          app.clock.advance(const Duration(minutes: 7));
          expect(
            (await runWidgetCommand(container, await render(arc))).outcome,
            CommandOutcome.committed,
          );
          pending.add(afterWidgetCommand(container, CommandOutcome.committed));
        }
        // The app's resume on the same epoch, then a relaunch's launch.
        pending.add(container.read(reminderServiceProvider).reconcile());
        container.read(appEpochProvider.notifier).relaunch();
        pending.add(container.read(reminderServiceProvider).reconcile());
        await pumpEventQueue(times: 200);
        hold.release();
        await Future.wait(pending);
        expect(await water(), 6);
        expect(plugin.inventory, await clean());
      },
    );

    test('a resume on the same epoch was already serialised before the '
        'review (one instance): still clean', () async {
      final container = containerWith(_Queues.perEpoch);
      final arc = await arcWithReminders(container);
      final (after, hold) = await heldWidgetReconcile(container, arc);
      app.clock.advance(const Duration(minutes: 10));
      await todayGlasses(container, 5);
      final overtook = await raceAgainst(
        hold,
        container.read(reminderServiceProvider).reconcile,
      );
      await after;
      expect(overtook, isFalse);
      expect(plugin.inventory, await clean());
    });
  });
}
