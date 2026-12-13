import 'dart:async';
import 'dart:typed_data';

import 'package:drift/drift.dart' show Variable;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nextrep/app/app_restart.dart';
import 'package:nextrep/app/dependencies.dart';
import 'package:nextrep/app/runtime.dart';
import 'package:nextrep/core/errors/app_failure.dart';
import 'package:nextrep/core/time/local_date.dart';
import 'package:nextrep/data/drift_achievement_repository.dart';
import 'package:nextrep/data/drift_backup_store.dart';
import 'package:nextrep/domain/achievement/achievement.dart';
import 'package:nextrep/domain/achievement/achievement_repository.dart';
import 'package:nextrep/domain/backup/backup_document.dart';
import 'package:nextrep/domain/backup/backup_store.dart';
import 'package:nextrep/domain/backup/backup_validator.dart';
import 'package:nextrep/domain/progress/habit_progress_rules.dart';
import 'package:nextrep/domain/reminder/hydration_planner.dart';
import 'package:nextrep/domain/winter_arc/winter_arc_session.dart';
import 'package:nextrep/features/achievements/achievements_controller.dart';
import 'package:nextrep/features/arc_widget/arc_widget_platform.dart';
import 'package:nextrep/features/arc_widget/quick_hydration_command.dart';
import 'package:nextrep/features/backup/backup_controller.dart';
import 'package:nextrep/features/celebration/celebration_queue.dart';

import '../support/fakes.dart';
import '../support/pause_support.dart';
import '../support/review_db.dart' show at, endArc;

/// Phase 13E3 final review, F1-R: can achievement work that began on the
/// data a restore replaces write into the restored data?
///
/// Every scenario runs the app's own providers over a real drift database
/// (foreign keys on, as the app opens it), the real backup store, backup
/// service and achievement service. An older sync is held after it read
/// the history and resolved its arc, just before `reconcileUnlocks`
/// writes; a restore then replaces everything; the sync is released, and
/// the stored unlocks are read **at once**, with no healing sync between.
///
/// Synthetic data only.

/// Holds the next `reconcileUnlocks` (its earned list already derived from
/// the history it read) until released.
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

  /// What each `reconcileUnlocks` was asked: the arc id and earned keys.
  final asked = <String>[];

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
    asked.add('$sessionId: ${[for (final e in earned) e.key.id].join(',')}');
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

/// A store whose next restore fails before anything is replaced.
final class _FailingRestoreStore implements BackupStore {
  _FailingRestoreStore(this._inner);

  final BackupStore _inner;
  var failNext = false;

  @override
  Future<BackupData> read() => _inner.read();

  @override
  Future<void> replaceAll(ValidatedBackup backup) {
    if (failNext) {
      failNext = false;
      return Future.error(const PersistenceFailure('restore backup'));
    }
    return _inner.replaceAll(backup);
  }
}

/// Holds the Arc widget's invalidation until released (a coordinator slow
/// to confirm the snapshot is gone).
final class _HeldWidgets implements ArcWidgetPlatform {
  final gate = Completer<void>();
  var released = 0;

  @override
  Future<String> Function()? builder;

  @override
  void requestPublish(String reason) {}

  @override
  Future<ArcWidgetHold> invalidate(String reason) async {
    await gate.future;
    return ArcWidgetHold(1, reason);
  }

  @override
  void release(ArcWidgetHold hold) => released++;
}

void main() {
  final day1 = LocalDate(2026, 12, 8);
  final day2 = day1.addDays(1);
  late TestApp app;
  late _Gate gate;
  late _GatedAchievements gated;
  late _FailingRestoreStore store;

  setUp(() {
    app = TestApp(memoryDatabase(), FakeClock(DateTime(2026, 12, 8, 9)));
    gate = _Gate();
    gated = _GatedAchievements(DriftAchievementRepository(app.db), gate);
    store = _FailingRestoreStore(DriftBackupStore(app.db));
  });
  tearDown(() => app.db.close());

  ProviderContainer containerFor({ArcWidgetPlatform? widgets}) {
    final container = ProviderContainer(
      overrides: [
        appDatabaseProvider.overrideWithValue(app.db),
        clockProvider.overrideWithValue(app.clock),
        reminderSchedulerProvider.overrideWithValue(app.scheduler),
        achievementRepositoryProvider.overrideWithValue(gated),
        backupStoreProvider.overrideWithValue(store),
        if (widgets != null)
          arcWidgetPlatformProvider.overrideWithValue(widgets),
      ],
      retry: (_, _) => null,
    );
    addTearDown(container.dispose);
    return container;
  }

  /// Every stored unlock, exactly: arc id, key, date and time.
  Future<List<String>> rows() async => [
    for (final row
        in await app.db
            .customSelect(
              'SELECT session_id, achievement_key, unlocked_on, unlocked_at '
              'FROM achievement_unlocks ORDER BY session_id, achievement_key',
            )
            .get())
      [
        row.read<int>('session_id'),
        row.read<String>('achievement_key'),
        row.data['unlocked_on'],
        row.data['unlocked_at'],
      ].join('|'),
  ];

  /// The same, without the arc id (a restore shifts it).
  Future<List<String>> unlocksOf(int sessionId) async => [
    for (final r in await rows())
      if (r.startsWith('$sessionId|')) r.substring('$sessionId|'.length),
  ];

  Future<int> water(int sessionId, LocalDate date) async {
    final rows = await app.db
        .customSelect(
          'SELECT current_value FROM daily_habit_progress_entries '
          "WHERE habit_id = 'water' AND session_id = ? AND date = ?",
          variables: [
            Variable.withInt(sessionId),
            Variable.withString(date.toIsoString()),
          ],
        )
        .get();
    return rows.isEmpty ? 0 : rows.single.read<int>('current_value');
  }

  Future<void> glasses(ProviderContainer c, HabitAction action, int n) async {
    for (var i = 0; i < n; i++) {
      app.clock.advance(const Duration(minutes: 1));
      await c
          .read(habitTrackingServiceProvider)
          .perform(
            habitId: builtInWaterHabitId,
            action: action,
            date: app.clock.today(),
          );
    }
  }

  Future<Uint8List> exportNow(ProviderContainer c) async =>
      (await c.read(backupServiceProvider).export()).bytes;

  /// The restore as the Data & Backup screen runs it: the service, then the
  /// epoch restart on success.
  Future<void> restore(ProviderContainer c, Uint8List backup) async {
    final service = c.read(backupServiceProvider);
    await service.restore(await service.inspect(backup));
    c.read(appEpochProvider.notifier).restart();
  }

  /// Starts an older sync (the current epoch's service) and waits until it
  /// derived its earned list and is about to write.
  Future<Future<String>> heldSync(ProviderContainer c) async {
    gate.arm();
    final service = c.read(achievementServiceProvider);
    final run = service.sync().then(
      (changes) =>
          'completed ${changes.unlocked.map((u) => u.key.id)}'
          ' revoked ${changes.revoked.map((u) => u.key.id)}',
      onError: (Object e) => 'refused ${e.runtimeType}',
    );
    await gate.reached!.future;
    return run;
  }

  Future<int> restoredArcId() async =>
      (await app.sessions.listSessions()).last.id;

  group('F1-R: a held older sync, then a restore, then the sync released', () {
    test(
      '1-4. a provisional unlock (dated today) the old history earns, '
      'the restored history does not: nothing reaches the restored arc',
      () async {
        final c = containerFor();
        final arc = await startRolling(app, day1);
        await glasses(c, HabitAction.increment, 7);
        final backup = await exportNow(c); // At 7: First Rep not earned.
        await glasses(c, HabitAction.increment, 1); // 8 of 8: earned today.
        final older = await heldSync(c);
        expect(gated.asked.last, '${arc.id}: first_rep');

        await restore(c, backup);
        final restored = await restoredArcId();
        expect(restored, greaterThan(arc.id), reason: 'ids are never reused');
        final atRestore = await rows();
        expect(atRestore, isEmpty, reason: 'the backup has no unlock');

        gate.release();
        final outcome = await older;
        // Read at once: no sync has run since.
        expect(await rows(), atRestore);
        expect(
          outcome,
          'refused PersistenceFailure',
          reason: 'its write names the replaced arc, which no longer exists',
        );
        expect(await water(restored, day1), 7);
      },
    );

    test('5. a historical unlock (dated before today): never inserted into '
        'the restored arc, where no later sync could ever revoke it', () async {
      final c = containerFor();
      final arc = await startRolling(app, day1);
      await glasses(c, HabitAction.increment, 7);
      final backup = await exportNow(c);
      await glasses(c, HabitAction.increment, 1); // Day 1 earns First Rep.
      at(app, day2); // Nothing synced on day 1: it would be dated day 1.
      final older = await heldSync(c);
      expect(gated.asked.last, '${arc.id}: first_rep');

      await restore(c, backup);
      gate.release();
      expect(await older, 'refused PersistenceFailure');
      expect(await rows(), isEmpty, reason: 'immediately after the release');

      // And the app's own syncs of the restored data agree.
      await c.read(achievementSyncProvider).run();
      expect(await rows(), isEmpty);
    });

    test('7-8. a restored unlock is neither revoked nor re-dated by a sync '
        'of the old history that no longer earned it', () async {
      final c = containerFor();
      final arc = await startRolling(app, day1);
      await glasses(c, HabitAction.increment, 8);
      await c.read(achievementServiceProvider).sync(); // Stored today.
      final supplied = await unlocksOf(arc.id);
      expect(supplied, hasLength(1));
      final backup = await exportNow(c); // With First Rep, as stored.
      app.clock.advance(const Duration(hours: 1));
      await glasses(c, HabitAction.decrement, 1); // 7: no longer earned.
      final older = await heldSync(c); // Would revoke today's First Rep.
      expect(gated.asked.last, '${arc.id}: ');

      await restore(c, backup);
      final restored = await restoredArcId();
      expect(await unlocksOf(restored), supplied);
      gate.release();
      expect(
        await older,
        'completed () revoked ()',
        reason: 'it reconciled the replaced arc, which has no rows now',
      );
      expect(await unlocksOf(restored), supplied, reason: 'same date and time');
      expect(await rows(), hasLength(1));
    });

    test('8. a restored historical unlock stays exactly as supplied', () async {
      final c = containerFor();
      final arc = await startRolling(app, day1);
      await glasses(c, HabitAction.increment, 8);
      await c.read(achievementServiceProvider).sync();
      final supplied = await unlocksOf(arc.id); // Dated day 1.
      at(app, day2);
      final backup = await exportNow(c);
      final older = await heldSync(c); // Day 2: nothing new, nothing revoked.

      await restore(c, backup);
      gate.release();
      await older;
      expect(await unlocksOf(await restoredArcId()), supplied);
      await c.read(achievementSyncProvider).run();
      expect(await unlocksOf(await restoredArcId()), supplied);
    });

    test('6. a restored ended arc stays exactly as stored', () async {
      final c = containerFor();
      final arc = await startRolling(app, day1);
      await glasses(c, HabitAction.increment, 7);
      final active = await exportNow(c);
      await endArc(app, arc.id, day1);
      final ended = await exportNow(c); // Ended at 7, no unlock.
      await restore(c, active);
      final live = await restoredArcId();
      await glasses(c, HabitAction.increment, 1); // The live copy earns it.
      final older = await heldSync(c);
      expect(gated.asked.last, '$live: first_rep');

      await restore(c, ended);
      final restored = await restoredArcId();
      gate.release();
      expect(await older, 'refused PersistenceFailure');
      expect(await rows(), isEmpty);
      final session = (await app.sessions.sessionById(restored))!;
      expect(session.status, WinterArcStatus.ended);
      await c.read(achievementSyncProvider).run();
      expect(await rows(), isEmpty, reason: 'ended arcs are never reconciled');
    });

    test(
      'a sync queued behind the held one reads the restored data only',
      () async {
        final c = containerFor();
        final arc = await startRolling(app, day1);
        await glasses(c, HabitAction.increment, 7);
        final backup = await exportNow(c);
        await glasses(c, HabitAction.increment, 1);
        final older = await heldSync(c);
        final queued = c.read(achievementServiceProvider).sync();
        await restore(c, backup);
        gate.release();
        await older;
        final changes = await queued;
        expect(changes.isEmpty, isTrue);
        final restored = await restoredArcId();
        expect(gated.asked.last, '$restored: ');
        expect(arc.id, isNot(await restoredArcId()));
        expect(await rows(), isEmpty);
      },
    );
  });

  group('what keeps stale work out (13E3 final review, F1-R)', () {
    test('foreign keys are on, and a restore never reuses an arc id, so a '
        'write naming a replaced arc is refused and changes nothing', () async {
      final c = containerFor();
      expect(
        (await app.db.customSelect('PRAGMA foreign_keys').getSingle())
            .data
            .values
            .single,
        1,
      );
      final arc = await startRolling(app, day1);
      await glasses(c, HabitAction.increment, 7);
      final backup = await exportNow(c);
      await restore(c, backup);
      final restored = await restoredArcId();
      expect(restored, greaterThan(arc.id));
      expect(await app.sessions.sessionById(arc.id), isNull);
      final before = await rows();
      await expectLater(
        DriftAchievementRepository(app.db).reconcileUnlocks(
          arc.id,
          [EarnedAchievement(key: AchievementKey.firstRep, earnedOn: day1)],
          today: day1,
          at: app.clock.now(),
        ),
        throwsA(isA<PersistenceFailure>()),
      );
      expect(await rows(), before);
      // Restoring the same file again shifts again.
      await restore(c, backup);
      expect(await restoredArcId(), greaterThan(restored));
    });
  });

  group('around a restore', () {
    test('9. a same-engine relaunch still serializes: one unlock, one '
        'celebration', () async {
      final c = containerFor();
      final celebrated = <String>[];
      c.listen(celebrationQueueProvider, (_, next) {
        for (final e in next.whereType<AchievementCelebration>()) {
          celebrated.addAll(e.unlocks.map((u) => u.key.id));
        }
      });
      await startRolling(app, day1);
      await glasses(c, HabitAction.increment, 8);
      gate.arm();
      final older = c.read(achievementSyncProvider).run();
      await gate.reached!.future;
      c.read(appEpochProvider.notifier).relaunch();
      final newer = c.read(achievementSyncProvider).run();
      await pumpEventQueue(times: 20);
      gate.release();
      await Future.wait([older, newer]);
      expect((await rows()).map((r) => r.split('|')[1]), ['first_rep']);
      expect(celebrated.toSet(), {'first_rep'});
    });

    test('10. after a restore, a legitimate new unlock is stored and '
        'celebrated once', () async {
      final c = containerFor();
      final celebrated = <String>[];
      c.listen(celebrationQueueProvider, (_, next) {
        for (final e in next.whereType<AchievementCelebration>()) {
          celebrated.addAll(e.unlocks.map((u) => u.key.id));
        }
      });
      final arc = await startRolling(app, day1);
      await glasses(c, HabitAction.increment, 7);
      final backup = await exportNow(c);
      await glasses(c, HabitAction.increment, 1);
      final older = await heldSync(c);
      await restore(c, backup);
      gate.release();
      await older;
      await c.read(achievementSyncProvider).run();
      expect(celebrated, isEmpty);

      final restored = await restoredArcId();
      expect(restored, isNot(arc.id));
      app.clock.advance(const Duration(minutes: 1));
      final stamp = await app.progress.progressUpdatedAt(
        restored,
        builtInWaterHabitId,
        day1,
      );
      final result = await runWidgetCommand(c, {
        'sessionId': restored,
        'date': day1.toIsoString(),
        'value': 7,
        'stamp': stamp!.millisecondsSinceEpoch ~/ 1000,
      });
      expect(result.outcome, CommandOutcome.committed);
      final sync = c.read(achievementSyncProvider);
      await Future.wait([sync.run(), sync.run()]);
      expect(await unlocksOf(restored), hasLength(1));
      expect(celebrated, ['first_rep']);
    });

    test('11. failures release everything: a refused stale write, then a '
        'failed restore; the queues go on', () async {
      final c = containerFor();
      final arc = await startRolling(app, day1);
      await glasses(c, HabitAction.increment, 7);
      final backup = await exportNow(c);
      await glasses(c, HabitAction.increment, 1);

      // A failed restore (nothing replaced) while a sync is held: the
      // data and the held sync are unaffected.
      final older = await heldSync(c);
      store.failNext = true;
      final service = c.read(backupServiceProvider);
      await expectLater(
        service.restore(await service.inspect(backup)),
        throwsA(isA<PersistenceFailure>()),
      );
      gate.release();
      expect(await older, startsWith('completed (first_rep)'));
      expect(await unlocksOf(arc.id), hasLength(1));

      // A refused stale write leaves the shared queue free.
      await glasses(c, HabitAction.decrement, 1);
      final stale = await heldSync(c);
      await restore(c, backup);
      gate.release();
      expect(
        await stale,
        'completed () revoked ()',
        reason: 'its revocation names the replaced arc: no row is left',
      );
      final next = await c
          .read(achievementServiceProvider)
          .sync()
          .timeout(const Duration(seconds: 5));
      expect(next.isEmpty, isTrue);
      final reminders = await c
          .read(reminderServiceProvider)
          .reconcile()
          .timeout(const Duration(seconds: 5));
      expect(reminders, isEmpty);

      // An ended epoch's sync starts nothing and holds nothing.
      final ended = c.read(achievementSyncProvider);
      c.read(appEpochProvider.notifier).relaunch();
      expect(await ended.run(), isEmpty);
      await c
          .read(achievementSyncProvider)
          .run()
          .timeout(const Duration(seconds: 5));
    });

    test('12. no deadlock: a restore through the Data & Backup controller '
        'while the widget invalidation, a reminder reconciliation, an '
        'achievement sync and a widget command are all in flight', () async {
      final widgets = _HeldWidgets();
      final c = containerFor(widgets: widgets);
      final keep = c.listen(backupControllerProvider, (_, _) {});
      addTearDown(keep.close);
      final arc = await startRolling(app, day1);
      await glasses(c, HabitAction.increment, 6);
      final backup = await exportNow(c);
      final service = c.read(backupServiceProvider);
      final validated = await service.inspect(backup);
      await glasses(c, HabitAction.increment, 1);

      final reminderHold = Completer<void>();
      final reminderHeld = c
          .read(reminderWorkQueueProvider)
          .run(() => reminderHold.future);
      final reconcile = c.read(reminderServiceProvider).reconcile();
      final older = await heldSync(c);
      final stamp = await app.progress.progressUpdatedAt(
        arc.id,
        builtInWaterHabitId,
        day1,
      );
      final command = runWidgetCommand(c, {
        'sessionId': arc.id,
        'date': day1.toIsoString(),
        'value': 7,
        'stamp': stamp!.millisecondsSinceEpoch ~/ 1000,
      });
      final restoring = c
          .read(backupControllerProvider.notifier)
          .restore(validated);

      await pumpEventQueue(times: 50);
      widgets.gate.complete();
      await pumpEventQueue(times: 50);
      gate.release();
      await pumpEventQueue(times: 50);
      reminderHold.complete();

      await Future.wait<Object?>([
        reminderHeld,
        reconcile,
        older,
        command,
        restoring,
      ]).timeout(const Duration(seconds: 10));
      expect(widgets.released, 1);
      final restored = await restoredArcId();
      expect(restored, greaterThan(arc.id));
      expect(await water(restored, day1), 6, reason: 'the backup, as supplied');
      expect(await rows(), isEmpty);
      // Everything still runs afterwards.
      await c
          .read(achievementSyncProvider)
          .run()
          .timeout(const Duration(seconds: 5));
      await c
          .read(reminderServiceProvider)
          .reconcile()
          .timeout(const Duration(seconds: 5));
    });
  });
}
