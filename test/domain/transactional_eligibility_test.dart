import 'dart:async';

import 'package:drift/drift.dart' show Variable;
import 'package:flutter_test/flutter_test.dart';
import 'package:nextrep/core/errors/app_failure.dart';
import 'package:nextrep/core/time/local_date.dart';
import 'package:nextrep/domain/habit/habit_edit.dart';
import 'package:nextrep/domain/progress/arc_history.dart';
import 'package:nextrep/domain/progress/commit_stage.dart';
import 'package:nextrep/domain/progress/daily_habit_progress.dart';
import 'package:nextrep/domain/progress/habit_progress_rules.dart';
import 'package:nextrep/domain/progress/habit_tracking_service.dart';
import 'package:nextrep/domain/progress/progress_repository.dart';
import 'package:nextrep/domain/reminder/hydration_planner.dart';
import 'package:nextrep/domain/winter_arc/winter_arc_session.dart';

import '../support/fakes.dart';
import '../support/pause_support.dart';
import '../support/restart_support.dart';
import '../support/review_db.dart';

/// Holds a commit at one of two points so a test can interleave another
/// operation deterministically:
///
/// * [beforeBegin]: after the service's own pre-check, before the commit's
///   transaction begins (the window H8 closes);
/// * [afterGuard]: inside the transaction, after the in-transaction checks
///   and before the first write (case D4 of ANDROID_WIDGET_SPEC § 6.4.1).
final class _HeldProgress implements ProgressRepository {
  _HeldProgress(this._inner);

  final ProgressRepository _inner;
  Completer<void>? beforeBegin;
  Completer<void>? afterGuard;
  final reachedBegin = Completer<void>();
  final reachedGuard = Completer<void>();

  @override
  Future<DayCommit<T>> commitDay<T>({
    required int sessionId,
    required LocalDate date,
    required DayCommitBuilder<T> build,
    DayCommitGuard? guard,
    CommitStage? stage,
  }) async {
    final hold = beforeBegin;
    if (hold != null) {
      reachedBegin.complete();
      await hold.future;
    }
    return _inner.commitDay(
      sessionId: sessionId,
      date: date,
      build: build,
      stage: stage,
      guard: () async {
        if (guard != null) await guard();
        final held = afterGuard;
        if (held != null) {
          reachedGuard.complete();
          await held.future;
        }
      },
    );
  }

  @override
  Future<ArcRecords> loadArc(int sessionId) => _inner.loadArc(sessionId);

  @override
  Future<List<DailyHabitProgress>> progressOn(int sessionId, LocalDate date) =>
      _inner.progressOn(sessionId, date);

  @override
  Future<DateTime?> progressUpdatedAt(
    int sessionId,
    String habitId,
    LocalDate date,
  ) => _inner.progressUpdatedAt(sessionId, habitId, date);

  @override
  Future<int> totalXp(int sessionId) => _inner.totalXp(sessionId);
}

/// ANDROID_WIDGET_SPEC H7 and H8 (Phase 13E3): the arc, the date, Water
/// and the widget's render version are established **inside** the commit
/// transaction, so nothing another path commits between an earlier check
/// and the commit can let a stale command write. Each test interleaves a
/// real operation at a held point on a real (in-memory) database.
void main() {
  late TestApp app;
  late _HeldProgress held;
  late HabitTrackingService widgetPath;
  final day1 = LocalDate(2026, 12, 8);

  setUp(() {
    app = TestApp(memoryDatabase(), FakeClock(DateTime(2026)));
    held = _HeldProgress(app.progress);
    widgetPath = HabitTrackingService(
      sessions: app.sessions,
      progress: held,
      clock: app.clock,
    );
  });
  tearDown(() => app.db.close());

  Future<WinterArcSession> started() => startRolling(app, day1);

  Future<void> today(HabitAction action) async {
    app.clock.advance(const Duration(minutes: 3));
    await app.tracking.perform(
      habitId: builtInWaterHabitId,
      action: action,
      date: app.clock.today(),
    );
  }

  /// The stored Water row of [date] as a render version (no row: 0 / 0).
  Future<RenderVersion> stored(int sessionId, LocalDate date) async {
    final rows = await app.progress.progressOn(sessionId, date);
    final row = rows.where((p) => p.habitId == builtInWaterHabitId);
    if (row.isEmpty) return const RenderVersion(value: 0, stamp: 0);
    final at = await app.progress.progressUpdatedAt(
      sessionId,
      builtInWaterHabitId,
      date,
    );
    return RenderVersion(
      value: row.single.currentValue,
      stamp: at!.millisecondsSinceEpoch ~/ 1000,
    );
  }

  Future<List<Map<String, Object?>>> waterRows() async => [
    for (final r
        in await app.db
            .customSelect(
              'SELECT session_id, date, current_value, updated_at FROM '
              "daily_habit_progress_entries WHERE habit_id = 'water' "
              'ORDER BY session_id, date',
            )
            .get())
      r.data,
  ];

  Future<List<Map<String, Object?>>> ledger() async => [
    for (final r
        in await app.db
            .customSelect(
              'SELECT session_id, source_key, amount, date FROM xp_transactions '
              'ORDER BY id',
            )
            .get())
      r.data,
  ];

  /// A widget "+1" with [version], held before its transaction begins
  /// while [between] runs, then released.
  Future<Object?> heldCommand({
    required int sessionId,
    required LocalDate date,
    required RenderVersion version,
    required Future<void> Function() between,
    CommitStage? stage,
  }) async {
    held.beforeBegin = Completer<void>();
    final command = widgetPath
        .perform(
          habitId: builtInWaterHabitId,
          action: HabitAction.increment,
          date: date,
          sessionId: sessionId,
          renderVersion: version,
          stage: stage,
        )
        .then<Object?>((c) => c, onError: (Object e) => e);
    await held.reachedBegin.future;
    await between();
    held.beforeBegin!.complete();
    return command;
  }

  Matcher refusedWith(DomainRule rule) =>
      isA<DomainFailure>().having((f) => f.rule, 'rule', rule);

  group('the render version (H7), inside the transaction', () {
    test('a matching version commits one glass through the same '
        'settlement as Today', () async {
      final arc = await started();
      await today(HabitAction.increment);
      final version = await stored(arc.id, day1);
      app.clock.advance(const Duration(minutes: 1));
      final commit = await widgetPath.perform(
        habitId: builtInWaterHabitId,
        action: HabitAction.increment,
        date: day1,
        sessionId: arc.id,
        renderVersion: version,
      );
      expect(commit.value.changed, isTrue);
      expect((await stored(arc.id, day1)).value, 2);
    });

    test('no row yet is 0 / 0, and commits', () async {
      final arc = await started();
      expect(
        await stored(arc.id, day1),
        const RenderVersion(value: 0, stamp: 0),
      );
      final commit = await widgetPath.perform(
        habitId: builtInWaterHabitId,
        action: HabitAction.increment,
        date: day1,
        sessionId: arc.id,
        renderVersion: const RenderVersion(value: 0, stamp: 0),
      );
      expect(commit.value.changed, isTrue);
    });

    test('a Today increment between the check and the commit refuses the '
        'widget command: nothing written', () async {
      final arc = await started();
      await today(HabitAction.increment);
      final version = await stored(arc.id, day1);
      final result = await heldCommand(
        sessionId: arc.id,
        date: day1,
        version: version,
        between: () => today(HabitAction.increment),
      );
      expect(result, refusedWith(DomainRule.staleRender));
      expect((await stored(arc.id, day1)).value, 2, reason: "Today's two");
    });

    test('a Today decrement between refuses it', () async {
      final arc = await started();
      await today(HabitAction.increment);
      await today(HabitAction.increment);
      final version = await stored(arc.id, day1);
      final before = await ledger();
      final result = await heldCommand(
        sessionId: arc.id,
        date: day1,
        version: version,
        between: () => today(HabitAction.decrement),
      );
      expect(result, refusedWith(DomainRule.staleRender));
      expect((await stored(arc.id, day1)).value, 1);
      expect(await ledger(), before);
    });

    test('a value matching with another stamp is still stale', () async {
      final arc = await started();
      await today(HabitAction.increment);
      final version = await stored(arc.id, day1);
      final result = await widgetPath
          .perform(
            habitId: builtInWaterHabitId,
            action: HabitAction.increment,
            date: day1,
            sessionId: arc.id,
            renderVersion: RenderVersion(
              value: version.value,
              stamp: version.stamp - 1,
            ),
          )
          .then<Object?>((c) => c, onError: (Object e) => e);
      expect(result, refusedWith(DomainRule.staleRender));
    });

    test(
      '0 / 0 against an existing row (even one at value 0) is stale',
      () async {
        final arc = await started();
        await today(HabitAction.increment);
        await today(HabitAction.decrement);
        final version = await stored(arc.id, day1);
        expect(version.value, 0);
        expect(version.stamp, isNot(0));
        final result = await widgetPath
            .perform(
              habitId: builtInWaterHabitId,
              action: HabitAction.increment,
              date: day1,
              sessionId: arc.id,
              renderVersion: const RenderVersion(value: 0, stamp: 0),
            )
            .then<Object?>((c) => c, onError: (Object e) => e);
        expect(result, refusedWith(DomainRule.staleRender));
      },
    );

    test('Today carries no version and counts every tap', () async {
      await started();
      for (var i = 0; i < 3; i++) {
        await today(HabitAction.increment);
      }
      expect((await waterRows()).single['current_value'], 3);
    });
  });

  group('eligibility (H8), inside the transaction', () {
    test('a Restart between refuses the widget command: nothing reaches the '
        'replaced arc', () async {
      final arc = await started();
      at(app, day1.addDays(2));
      await app.lifecycle.reconcile();
      final version = await stored(arc.id, day1.addDays(2));
      final before = await waterRows();
      final result = await heldCommand(
        sessionId: arc.id,
        date: day1.addDays(2),
        version: version,
        between: () async => restartNow(app, arc.id),
      );
      expect(result, refusedWith(DomainRule.arcCompleted));
      expect(await waterRows(), before);
    });

    test('a Restart between refuses even a Today tap (Today gains the '
        'in-transaction check)', () async {
      final arc = await started();
      at(app, day1.addDays(2));
      held.beforeBegin = Completer<void>();
      final tap = widgetPath
          .perform(
            habitId: builtInWaterHabitId,
            action: HabitAction.increment,
            date: day1.addDays(2),
            sessionId: arc.id,
          )
          .then<Object?>((c) => c, onError: (Object e) => e);
      await held.reachedBegin.future;
      await restartNow(app, arc.id);
      held.beforeBegin!.complete();
      expect(await tap, refusedWith(DomainRule.arcCompleted));
      expect(await waterRows(), isEmpty);
    });

    test(
      'deleting the replaced arc afterwards leaves its id unusable',
      () async {
        final arc = await started();
        at(app, day1.addDays(2));
        final result = await heldCommand(
          sessionId: arc.id,
          date: day1.addDays(2),
          version: const RenderVersion(value: 0, stamp: 0),
          between: () async {
            await restartNow(app, arc.id);
            await app.winterArc.deleteFinishedArc(arc.id);
          },
        );
        expect(result, isA<DomainFailure>());
        expect(await waterRows(), isEmpty);
      },
    );

    test(
      'a restore between refuses it (the restored arc has another id)',
      () async {
        final arc = await started();
        await today(HabitAction.increment);
        final export = await app.backup.export();
        final version = await stored(arc.id, day1);
        final result = await heldCommand(
          sessionId: arc.id,
          date: day1,
          version: version,
          between: () async =>
              app.backup.restore(await app.backup.inspect(export.bytes)),
        );
        expect(result, isA<DomainFailure>());
        final rows = await waterRows();
        expect(rows, hasLength(1));
        expect(rows.single['current_value'], 1, reason: 'the restored value');
        expect(rows.single['session_id'], isNot(arc.id));
      },
    );

    test('the date changing between (D3) refuses with staleDay: nothing for '
        'either date', () async {
      final arc = await started();
      at(app, day1, hour: 23);
      final result = await heldCommand(
        sessionId: arc.id,
        date: day1,
        version: const RenderVersion(value: 0, stamp: 0),
        between: () async => at(app, day1.addDays(1), hour: 0),
      );
      expect(result, refusedWith(DomainRule.staleDay));
      expect(await waterRows(), isEmpty);
    });

    test('the date changing after the in-transaction check (D4) commits for '
        "the command's validated date only", () async {
      final arc = await started();
      at(app, day1, hour: 23);
      held.afterGuard = Completer<void>();
      final command = widgetPath.perform(
        habitId: builtInWaterHabitId,
        action: HabitAction.increment,
        date: day1,
        sessionId: arc.id,
        renderVersion: const RenderVersion(value: 0, stamp: 0),
      );
      await held.reachedGuard.future;
      // Midnight passes inside the transaction, after its checks.
      at(app, day1.addDays(1), hour: 0);
      held.afterGuard!.complete();
      final commit = await command;
      expect(commit.value.changed, isTrue);
      final rows = await waterRows();
      expect(rows, hasLength(1));
      expect(rows.single['date'], day1.toIsoString());
      // updated_at is the clock's reading at the write (the D+1 second):
      // timestamp semantics are unchanged.
      expect(
        rows.single['updated_at'],
        DateTime(2026, 12, 9).millisecondsSinceEpoch ~/ 1000,
      );
    });

    test('a pause scheduled from tomorrow between leaves today a challenge '
        'day: the glass commits', () async {
      final arc = await started();
      final result = await heldCommand(
        sessionId: arc.id,
        date: day1,
        version: const RenderVersion(value: 0, stamp: 0),
        between: () async =>
            pauseServiceOf(app)
                .pause(sessionId: arc.id, frozenFrom: day1.addDays(1)),
      );
      expect(result, isA<DayCommit<ProgressTransition>>());
      expect((await stored(arc.id, day1)).value, 1);
    });

    test('a held command reaching a paused date is refused', () async {
      final arc = await started();
      await pauseServiceOf(app)
          .pause(sessionId: arc.id, frozenFrom: day1.addDays(1));
      at(app, day1, hour: 23);
      final result = await heldCommand(
        sessionId: arc.id,
        date: day1,
        version: const RenderVersion(value: 0, stamp: 0),
        // Midnight into the pause: the day check refuses first.
        between: () async => at(app, day1.addDays(1), hour: 0),
      );
      expect(result, isA<DomainFailure>());
      expect(await waterRows(), isEmpty);
    });

    test('a Water revision between (from tomorrow) leaves today as it was: '
        'the glass commits against today\'s target', () async {
      final arc = await started();
      final result = await heldCommand(
        sessionId: arc.id,
        date: day1,
        version: const RenderVersion(value: 0, stamp: 0),
        between: () => app.tracking.editHabit(
          habitId: builtInWaterHabitId,
          edit: const HabitEdit(enabled: false),
          date: day1,
          sessionId: arc.id,
        ),
      );
      expect(result, isA<DayCommit<ProgressTransition>>());
      expect((await stored(arc.id, day1)).value, 1);
    });

    test('Minimum Day turned on between: the glass commits against the '
        'Minimum target, with the same completion XP as Today', () async {
      final arc = await started();
      for (var i = 0; i < 2; i++) {
        await today(HabitAction.increment);
      }
      final version = await stored(arc.id, day1);
      final result = await heldCommand(
        sessionId: arc.id,
        date: day1,
        version: version,
        between: () async {
          app.clock.advance(const Duration(minutes: 1));
          await app.tracking.activateMinimumDay(date: day1, sessionId: arc.id);
        },
      );
      // Minimum Day doesn't rewrite a Water row it leaves incomplete (2 of
      // 3), so the rendered version is still current.
      expect(result, isA<DayCommit<ProgressTransition>>());
      expect((await stored(arc.id, day1)).value, 3);
      expect(
        (await ledger()).map((r) => r['source_key']),
        contains('habit_completed:water:${day1.toIsoString()}'),
      );
    });

    test('at the effective target the increment writes nothing (refused by '
        'the existing cap, not a new rule)', () async {
      final arc = await started();
      await app.tracking.activateMinimumDay(date: day1, sessionId: arc.id);
      for (var i = 0; i < 3; i++) {
        await today(HabitAction.increment);
      }
      final version = await stored(arc.id, day1);
      final before = await ledger();
      final commit = await widgetPath.perform(
        habitId: builtInWaterHabitId,
        action: HabitAction.increment,
        date: day1,
        sessionId: arc.id,
        renderVersion: version,
      );
      expect(commit.value.changed, isFalse);
      expect(await stored(arc.id, day1), version);
      expect(await ledger(), before);
    });

    test(
      'an arc closed out between (its last day passed) refuses it',
      () async {
        final arc = await started();
        final last = day1.addDays(91);
        at(app, last, hour: 23);
        await app.lifecycle.reconcile();
        final result = await heldCommand(
          sessionId: arc.id,
          date: last,
          version: const RenderVersion(value: 0, stamp: 0),
          between: () async {
            at(app, last.addDays(1), hour: 0);
            await app.lifecycle.reconcile();
          },
        );
        expect(result, isA<DomainFailure>());
        expect(await waterRows(), isEmpty);
      },
    );
  });

  group('the commit stage (H11)', () {
    test(
      'a refusal inside the transaction is before the first write',
      () async {
        final arc = await started();
        await today(HabitAction.increment);
        final stage = CommitStage();
        final result = await heldCommand(
          sessionId: arc.id,
          date: day1,
          version: await stored(arc.id, day1),
          between: () => today(HabitAction.increment),
          stage: stage,
        );
        expect(result, isA<DomainFailure>());
        expect(stage.beforeFirstWrite, isTrue);
      },
    );

    test('a commit marks the first write and the end of its body', () async {
      final arc = await started();
      final stage = CommitStage();
      await widgetPath.perform(
        habitId: builtInWaterHabitId,
        action: HabitAction.increment,
        date: day1,
        sessionId: arc.id,
        renderVersion: const RenderVersion(value: 0, stamp: 0),
        stage: stage,
      );
      expect(stage.firstWriteIssued, isTrue);
      expect(stage.bodyCompleted, isTrue);
      expect(stage.beforeFirstWrite, isFalse);
    });

    test('a no-op at the goal completes its body without a write', () async {
      final arc = await started();
      await app.tracking.activateMinimumDay(date: day1, sessionId: arc.id);
      for (var i = 0; i < 3; i++) {
        await today(HabitAction.increment);
      }
      final stage = CommitStage();
      await widgetPath.perform(
        habitId: builtInWaterHabitId,
        action: HabitAction.increment,
        date: day1,
        sessionId: arc.id,
        renderVersion: await stored(arc.id, day1),
        stage: stage,
      );
      expect(stage.firstWriteIssued, isFalse);
      expect(stage.bodyCompleted, isTrue);
      expect(stage.beforeFirstWrite, isFalse);
    });

    test('an error at the first write statement is after it: never '
        'classified as before the first write', () async {
      final arc = await started();
      await app.db.customStatement(
        'CREATE TEMP TRIGGER fail_water BEFORE INSERT ON '
        'daily_habit_progress_entries BEGIN '
        "SELECT RAISE(ABORT, 'injected'); END",
      );
      final stage = CommitStage();
      final result = await widgetPath
          .perform(
            habitId: builtInWaterHabitId,
            action: HabitAction.increment,
            date: day1,
            sessionId: arc.id,
            renderVersion: const RenderVersion(value: 0, stamp: 0),
            stage: stage,
          )
          .then<Object?>((c) => c, onError: (Object e) => e);
      expect(result, isA<PersistenceFailure>());
      expect(stage.firstWriteIssued, isTrue);
      expect(stage.beforeFirstWrite, isFalse);
      // SQLite rolled this one back; the stage alone couldn't prove it.
      expect(await waterRows(), isEmpty);
    });

    test(
      'a read error inside the transaction is before the first write',
      () async {
        final arc = await started();
        final stage = CommitStage();
        final failing = HabitTrackingService(
          sessions: app.sessions,
          progress: _ReadFails(app.progress),
          clock: app.clock,
        );
        final result = await failing
            .perform(
              habitId: builtInWaterHabitId,
              action: HabitAction.increment,
              date: day1,
              sessionId: arc.id,
              renderVersion: const RenderVersion(value: 0, stamp: 0),
              stage: stage,
            )
            .then<Object?>((c) => c, onError: (Object e) => e);
        expect(result, isA<PersistenceFailure>());
        expect(stage.beforeFirstWrite, isTrue);
        expect(
          await app.db
              .customSelect(
                'SELECT COUNT(*) AS n FROM daily_habit_progress_entries '
                'WHERE session_id = ?',
                variables: [Variable.withInt(arc.id)],
              )
              .map((r) => r.read<int>('n'))
              .getSingle(),
          0,
        );
      },
    );
  });
}

/// The version read inside the transaction fails (an I/O error before any
/// write).
final class _ReadFails implements ProgressRepository {
  _ReadFails(this._inner);

  final ProgressRepository _inner;

  @override
  Future<DayCommit<T>> commitDay<T>({
    required int sessionId,
    required LocalDate date,
    required DayCommitBuilder<T> build,
    DayCommitGuard? guard,
    CommitStage? stage,
  }) => _inner.commitDay(
    sessionId: sessionId,
    date: date,
    build: build,
    guard: guard,
    stage: stage,
  );

  @override
  Future<List<DailyHabitProgress>> progressOn(int sessionId, LocalDate date) =>
      throw const PersistenceFailure('disk I/O error (simulated)');

  @override
  Future<ArcRecords> loadArc(int sessionId) => _inner.loadArc(sessionId);

  @override
  Future<DateTime?> progressUpdatedAt(
    int sessionId,
    String habitId,
    LocalDate date,
  ) => _inner.progressUpdatedAt(sessionId, habitId, date);

  @override
  Future<int> totalXp(int sessionId) => _inner.totalXp(sessionId);
}
