import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nextrep/core/database/app_database.dart';
import 'package:nextrep/core/errors/app_failure.dart';
import 'package:nextrep/core/time/local_date.dart';
import 'package:nextrep/domain/progress/habit_progress_rules.dart';
import 'package:nextrep/domain/reminder/hydration_planner.dart';
import 'package:nextrep/domain/weekly_focus/weekly_focus.dart';
import 'package:nextrep/domain/winter_arc/winter_arc_session.dart';
import 'package:nextrep/features/arc_widget/arc_widget_snapshot.dart';
import 'package:nextrep/features/arc_widget/quick_hydration_command.dart';

import '../support/arcs.dart';
import '../support/fakes.dart';
import '../support/pause_support.dart';
import '../support/reconciliation.dart';
import '../support/restart_support.dart';
import '../support/review_db.dart';

/// Phase 13H (brief § 6, § 7, § 8): the v1.4.0 features used **together**
/// on one real SQLite **file**, through the app's own services and Drift
/// transactions, with an injected clock. Earlier phases qualified each
/// feature on its own (13E2 the Arc Progress snapshot, 13E3 the one-glass
/// command, 13F/13G Weekly Focus); this suite checks how they interact:
///
/// * a widget glass reaches Today, the Arc Progress snapshot, the Weekly
///   Review and the XP ledger exactly as a Today glass does;
/// * a Weekly Focus change writes `weekly_focus` and nothing else, and
///   changes no XP, progress, goal, reminder or activity date;
/// * pause refuses widget, Today and focus writes alike;
/// * Restart carries no focus and no widget command authority into the
///   replacement Arc;
/// * a restore lets no pre-restore request (a widget render, a focus
///   request) write into the restored data, also when they race;
/// * a process reconstruction (connection closed and reopened on the same
///   file) loses and duplicates nothing.
///
/// Integrity is asserted with whole-table snapshots (`snapshotAll`) and the
/// cross-screen reconciliation checker (`expectAllArcsReconcile`). All data
/// synthetic.

/// A real database file and the app's services over it; [reopen] is a
/// process reconstruction.
final class _Device {
  _Device(this.file, this.clock) : app = _open(file, clock);

  final File file;
  final FakeClock clock;
  TestApp app;

  static TestApp _open(File file, FakeClock clock) => TestApp(
    AppDatabase(NativeDatabase(file, setup: AppDatabase.configureConnection)),
    clock,
  );

  Future<void> reopen() async {
    await app.db.close();
    app = _open(file, clock);
  }
}

/// The render the Quick Hydration widget would carry for [date]: the
/// snapshot's session, date, Water value and stamp, built by the same
/// snapshot service the app publishes from.
typedef _Render = ({int sessionId, LocalDate date, int value, int stamp});

ArcWidgetSnapshotService _snapshots(TestApp app) => ArcWidgetSnapshotService(
  sessions: app.sessions,
  progress: app.progress,
  clock: app.clock,
  together: app.db.transaction,
);

Future<Map<String, Object?>?> _todayEntry(TestApp app) async {
  final snapshot = await _snapshots(app).build();
  final today = app.clock.today().toIsoString();
  final days = snapshot['days'] as List<Object?>? ?? const [];
  for (final day in days.cast<Map<String, Object?>>()) {
    if (day['date'] == today) return day;
  }
  return null;
}

Future<_Render> _render(TestApp app) async {
  final snapshot = await _snapshots(app).build();
  final entry = (await _todayEntry(app))!;
  final water = entry['water']! as Map<String, Object?>;
  return (
    sessionId: snapshot['sessionId']! as int,
    date: LocalDate.parse(snapshot['generatedOn']! as String),
    value: water['value']! as int,
    stamp: water['stamp']! as int,
  );
}

Future<CommandResult> _widgetGlass(TestApp app, _Render r) =>
    QuickHydrationCommand(
      app.tracking,
    ).run(sessionId: r.sessionId, date: r.date, value: r.value, stamp: r.stamp);

Future<void> _todayGlass(TestApp app) async {
  final today = await app.tracking.today();
  await app.tracking.perform(
    habitId: builtInWaterHabitId,
    action: HabitAction.increment,
    date: today.date,
  );
}

Future<int> _todayWater(TestApp app) async {
  final today = await app.tracking.today();
  return today.entries
      .firstWhere((e) => e.habit.id == builtInWaterHabitId)
      .progress
      .currentValue;
}

/// Every table except [except] is identical between [a] and [b].
void _onlyChanged(DbSnapshot a, DbSnapshot b, Set<String> except) {
  for (final table in a.keys) {
    if (except.contains(table)) continue;
    expect(b[table], a[table], reason: '$table must not change');
  }
}

LocalDate _d(LocalDate day1, int n) => day1.addDays(n - 1);

/// Every user-data row of every table, without the row ids a restore
/// renumbers (a restore never reuses Arc ids), sorted: equal fingerprints
/// mean the same stored data.
Future<Map<String, List<String>>> _fingerprint(AppDatabase db) async {
  final tables = await db
      .customSelect(
        "SELECT name FROM sqlite_master WHERE type = 'table' "
        "AND name NOT LIKE 'sqlite_%' ORDER BY name",
      )
      .get();
  final result = <String, List<String>>{};
  for (final t in tables) {
    final name = t.read<String>('name');
    final rows = await db.customSelect('SELECT * FROM "$name"').get();
    result[name] = [
      for (final r in rows)
        (Map.of(
          r.data,
        )..removeWhere((k, _) => k == 'id' || k == 'session_id')).toString(),
    ]..sort();
  }
  return result;
}

void main() {
  late Directory dir;

  setUp(() => dir = Directory.systemTemp.createTempSync('nextrep_13h_'));
  tearDown(() => dir.deleteSync(recursive: true));

  _Device device(String name, DateTime start) =>
      _Device(File('${dir.path}/$name.sqlite'), FakeClock(start));

  test('a widget glass reaches Today, the Arc Progress snapshot, the '
      'Weekly Review and the XP ledger like a Today glass; the same render '
      'twice writes once; a reopen loses and duplicates nothing', () async {
    final day1 = LocalDate(2027, 1, 4); // Monday
    final dev = device('flow', DateTime(2027, 1, 4, 9));
    addTearDown(() => dev.app.db.close());
    var app = dev.app;
    final arc = await startRolling(app, day1);

    await _todayGlass(app);
    await _todayGlass(app);
    final render = await _render(app);
    expect(render.value, 2);
    expect(render.sessionId, arc.id);

    app.clock.advance(const Duration(minutes: 1));
    final first = await _widgetGlass(app, render);
    expect(first.outcome, CommandOutcome.committed);
    expect(await _todayWater(app), 3, reason: 'Today reads the widget glass');
    final entry = (await _todayEntry(app))!;
    expect(
      (entry['water']! as Map<String, Object?>)['value'],
      3,
      reason: 'the Arc Progress snapshot equals Today',
    );
    await expectAllArcsReconcile(app, context: 'after a widget glass');

    // The same render again: refused before any write (the render version
    // moved), whatever the delay.
    final before = await snapshotAll(app.db);
    app.clock.advance(const Duration(minutes: 1));
    final again = await _widgetGlass(app, render);
    expect(again.outcome, CommandOutcome.refused);
    expect(again.reason, DomainRule.staleRender.name);
    expect(await snapshotAll(app.db), before, reason: 'nothing written');

    // Process reconstruction: identical, and the next render still works.
    await dev.reopen();
    app = dev.app;
    expect(await snapshotAll(app.db), before, reason: 'nothing lost');
    app.clock.advance(const Duration(minutes: 1));
    expect(
      (await _widgetGlass(app, await _render(app))).outcome,
      CommandOutcome.committed,
    );
    expect(await _todayWater(app), 4);
    await expectAllArcsReconcile(app, context: 'after reopen');
  });

  test('a widget-logged day earns exactly what the same day logged on '
      'Today earns: progress, XP ledger, Perfect Day bonus and achievements '
      'are identical row for row', () async {
    final day1 = LocalDate(2027, 2, 1);
    final viaToday = device('today', DateTime(2027, 2, 1, 9));
    final viaWidget = device('widget', DateTime(2027, 2, 1, 9));
    addTearDown(() => viaToday.app.db.close());
    addTearDown(() => viaWidget.app.db.close());
    await startRolling(viaToday.app, day1);
    await startRolling(viaWidget.app, day1);

    for (final dev in [viaToday, viaWidget]) {
      final app = dev.app;
      // The same clock steps on both devices, so every stored instant
      // matches.
      app.clock.current = DateTime(2027, 2, 1, 10);
      while (true) {
        final today = await app.tracking.today();
        final water = today.entries.firstWhere(
          (e) => e.habit.id == builtInWaterHabitId,
        );
        if (water.progress.completed) break;
        app.clock.advance(const Duration(seconds: 30));
        if (identical(dev, viaToday)) {
          await _todayGlass(app);
        } else {
          final result = await _widgetGlass(app, await _render(app));
          expect(result.outcome, CommandOutcome.committed);
        }
      }
      app.clock.advance(const Duration(minutes: 1));
      await completeAll(app); // the other habits on Today: a Perfect Day
      await app.achievements.reconcile();
    }

    final a = await snapshotAll(viaToday.app.db);
    final b = await snapshotAll(viaWidget.app.db);
    for (final table in a.keys) {
      expect(b[table], a[table], reason: '$table identical');
    }
    final xp = await xpRows(viaWidget.app.db);
    expect(
      xp.where((r) => r.sourceKey.startsWith('habit_completed:water:')),
      hasLength(1),
      reason: 'Water XP once',
    );
    expect(
      xp.where((r) => r.reason.name == 'perfectDay'),
      hasLength(1),
      reason: 'Perfect Day bonus once',
    );
  });

  test('Weekly Focus is configuration only: choose, replace and clear '
      'change weekly_focus and nothing else, around widget and Today '
      'glasses; the widget path ignores the focus', () async {
    final day1 = LocalDate(2027, 3, 1);
    final dev = device('focus', DateTime(2027, 3, 1, 9));
    addTearDown(() => dev.app.db.close());
    final app = dev.app;
    final arc = await startRolling(app, day1);
    await liveDays(app, _d(day1, 1), _d(day1, 2));
    at(app, _d(day1, 3), hour: 8);
    await _todayGlass(app);

    var before = await snapshotAll(app.db);
    final chosen = await app.weeklyFocus.choose(
      sessionId: arc.id,
      shownWeek: 1,
      habitId: builtInWaterHabitId,
    );
    expect(chosen, isA<WriteWeeklyFocus>());
    var after = await snapshotAll(app.db);
    _onlyChanged(before, after, {'weekly_focus'});

    app.clock.advance(const Duration(minutes: 1));
    expect(
      (await _widgetGlass(app, await _render(app))).outcome,
      CommandOutcome.committed,
      reason: 'a focus does not change the render version',
    );
    expect(await app.weeklyFocus.habitInFocus(arc.id, 1), 'water');

    before = await snapshotAll(app.db);
    app.clock.advance(const Duration(minutes: 1));
    await app.weeklyFocus.choose(
      sessionId: arc.id,
      shownWeek: 1,
      habitId: 'workout',
    );
    app.clock.advance(const Duration(minutes: 1));
    await app.weeklyFocus.clear(sessionId: arc.id, shownWeek: 1);
    after = await snapshotAll(app.db);
    _onlyChanged(before, after, {'weekly_focus'});
    expect(await app.weeklyFocus.habitInFocus(arc.id, 1), isNull);
    final rows = await app.weeklyFocus.focusOf(arc.id);
    expect(rows, hasLength(1), reason: 'one row per week, the cleared row');
    expect(rows.single.habitId, isNull);
    await expectAllArcsReconcile(app, context: 'focus changes');
  });

  test('pause refuses widget, Today and focus writes alike; Resume brings '
      'the same week focus back; nothing written while paused', () async {
    final day1 = LocalDate(2027, 4, 5); // Monday
    final dev = device('pause', DateTime(2027, 4, 5, 9));
    addTearDown(() => dev.app.db.close());
    var app = dev.app;
    final arc = await startRolling(app, day1);
    await liveDays(app, _d(day1, 1), _d(day1, 8));
    // Day 8 (Week 2): choose a focus.
    at(app, _d(day1, 8), hour: 20);
    await app.weeklyFocus.choose(
      sessionId: arc.id,
      shownWeek: 2,
      habitId: 'workout',
    );

    // Day 9: schedule a pause from tomorrow (Day 10). The scheduled pause
    // hasn't started: a render still logs, the focus can still change.
    at(app, _d(day1, 9), hour: 9);
    await app.lifecycle.reconcile();
    await pauseServiceOf(app)
        .pause(sessionId: arc.id, frozenFrom: _d(day1, 10));
    final staleRender = await _render(app);
    expect(
      (await _widgetGlass(app, staleRender)).outcome,
      CommandOutcome.committed,
    );
    app.clock.advance(const Duration(minutes: 1));
    expect(
      await app.weeklyFocus.choose(
        sessionId: arc.id,
        shownWeek: 2,
        habitId: builtInWaterHabitId,
      ),
      isA<WriteWeeklyFocus>(),
      reason: 'a scheduled pause allows focus changes until it starts',
    );

    // Day 10: paused. The snapshot offers no "+1"; a render held from
    // Day 9, a Today "+" and a focus change all write nothing.
    at(app, _d(day1, 10), hour: 9);
    await app.lifecycle.reconcile();
    final before = await snapshotAll(app.db);
    final pausedDay = await _todayEntry(app);
    expect(
      pausedDay?['water'],
      isNull,
      reason: 'a paused day has no Water entry, so the widget offers no +1',
    );
    expect(
      (await _widgetGlass(app, staleRender)).outcome,
      CommandOutcome.refused,
    );
    await expectLater(
      app.tracking.perform(
        habitId: builtInWaterHabitId,
        action: HabitAction.increment,
        date: _d(day1, 10),
      ),
      throwsA(isA<DomainFailure>()),
    );
    final focus = await app.weeklyFocus.choose(
      sessionId: arc.id,
      shownWeek: 2,
      habitId: 'workout',
    );
    expect(
      focus,
      isA<WeeklyFocusRefused>().having(
        (r) => r.blocker,
        'blocker',
        WeeklyFocusBlocker.paused,
      ),
    );
    expect(await snapshotAll(app.db), before, reason: 'nothing written');

    // Process reconstruction during the pause.
    await dev.reopen();
    app = dev.app;
    expect(await snapshotAll(app.db), before);

    // Resume on Day 12: Week 2's focus is still the one chosen on Day 9.
    at(app, _d(day1, 12), hour: 9);
    await pauseServiceOf(app).resume(sessionId: arc.id, on: _d(day1, 12));
    await app.lifecycle.reconcile();
    expect(await app.weeklyFocus.habitInFocus(arc.id, 2), 'water');
    app.clock.advance(const Duration(minutes: 1));
    expect(
      (await _widgetGlass(app, await _render(app))).outcome,
      CommandOutcome.committed,
    );
    await expectAllArcsReconcile(app, context: 'after resume');
  });

  test('Restart carries no focus and no widget authority into the '
      'replacement Arc: a render and a focus request for the old Arc write '
      'nothing; the new Arc starts with no focus', () async {
    final day1 = LocalDate(2027, 5, 3);
    final dev = device('restart', DateTime(2027, 5, 3, 9));
    addTearDown(() => dev.app.db.close());
    final app = dev.app;
    final old = await startRolling(app, day1);
    await liveDays(app, _d(day1, 1), _d(day1, 4));
    at(app, _d(day1, 5), hour: 9);
    await app.weeklyFocus.choose(
      sessionId: old.id,
      shownWeek: 1,
      habitId: 'workout',
    );
    await _todayGlass(app);
    final heldRender = await _render(app);
    expect(heldRender.sessionId, old.id);

    app.clock.advance(const Duration(hours: 2));
    final outcome = await restartNow(app, old.id);
    final fresh = outcome.started;
    expect(fresh.id, isNot(old.id));
    await app.lifecycle.reconcile();

    final before = await snapshotAll(app.db);
    final stale = await _widgetGlass(app, heldRender);
    expect(stale.outcome, CommandOutcome.refused, reason: stale.toString());
    final oldFocus = await app.weeklyFocus.choose(
      sessionId: old.id,
      shownWeek: 1,
      habitId: builtInWaterHabitId,
    );
    expect(oldFocus, isNot(isA<WriteWeeklyFocus>()));
    expect(await snapshotAll(app.db), before, reason: 'nothing written');

    expect(await app.weeklyFocus.focusOf(fresh.id), isEmpty);
    expect(
      await app.weeklyFocus.habitInFocus(old.id, 1),
      'workout',
      reason: 'the ended Arc keeps its own rows',
    );
    final ended = (await app.sessions.sessionById(old.id))!;
    expect(ended.status, WinterArcStatus.ended);
    await expectAllArcsReconcile(app, context: 'after restart');
  });

  test('a restore lets no pre-restore request write into the restored '
      'data: a held widget render and a focus request for the replaced Arc '
      'are refused; the restored rows equal the backup', () async {
    final day1 = LocalDate(2027, 6, 7);
    final dev = device('restore', DateTime(2027, 6, 7, 9));
    addTearDown(() => dev.app.db.close());
    final app = dev.app;
    final arc = await startRolling(app, day1);
    await liveDays(app, _d(day1, 1), _d(day1, 3));
    at(app, _d(day1, 4), hour: 9);
    await app.weeklyFocus.choose(
      sessionId: arc.id,
      shownWeek: 1,
      habitId: 'workout',
    );
    await _todayGlass(app);
    final backup = await app.backup.export();
    final exported = await _fingerprint(app.db);

    // More activity after the export, then a render held from it.
    app.clock.advance(const Duration(minutes: 5));
    await _todayGlass(app);
    final heldRender = await _render(app);

    app.clock.advance(const Duration(minutes: 5));
    final validated = await app.backup.inspect(backup.bytes);
    await app.backup.restore(validated);
    final restored = await snapshotAll(app.db);
    expect(
      await _fingerprint(app.db),
      exported,
      reason: 'the restored rows equal the exported ones',
    );

    final stale = await _widgetGlass(app, heldRender);
    expect(stale.outcome, CommandOutcome.refused, reason: stale.toString());
    // The restore renumbered the Arc (ids are never reused), so a focus
    // request naming the replaced Arc finds no session: refused, never
    // redirected to the restored Arc.
    expect(
      (await app.sessions.sessionById(arc.id)),
      isNull,
      reason: 'the replaced Arc id is gone',
    );
    await expectLater(
      app.weeklyFocus.choose(
        sessionId: arc.id,
        shownWeek: 1,
        habitId: builtInWaterHabitId,
      ),
      throwsA(
        isA<DomainFailure>().having(
          (f) => f.rule,
          'rule',
          DomainRule.sessionNotFound,
        ),
      ),
    );
    expect(await snapshotAll(app.db), restored, reason: 'nothing written');
    await expectAllArcsReconcile(app, context: 'after restore');
  });

  test('a widget command racing a restore: whichever runs first, the '
      'restored data equals the backup and the command never writes into '
      'it', () async {
    final day1 = LocalDate(2027, 7, 5);
    for (final commandFirst in [true, false]) {
      final dev = device('race_$commandFirst', DateTime(2027, 7, 5, 9));
      final app = dev.app;
      await startRolling(app, day1);
      await _todayGlass(app);
      final backup = await app.backup.export();
      final exported = await _fingerprint(app.db);
      app.clock.advance(const Duration(minutes: 1));
      final render = await _render(app);
      final validated = await app.backup.inspect(backup.bytes);

      final Future<CommandResult> command;
      final Future<void> restore;
      if (commandFirst) {
        command = _widgetGlass(app, render);
        restore = app.backup.restore(validated);
      } else {
        restore = app.backup.restore(validated);
        command = _widgetGlass(app, render);
      }
      await restore;
      final result = await command;

      expect(
        await _fingerprint(app.db),
        exported,
        reason: 'commandFirst=$commandFirst: $result',
      );
      expect(await _todayWater(app), 1, reason: 'the backup had one glass');
      expect(
        result.outcome,
        isIn([CommandOutcome.committed, CommandOutcome.refused]),
      );
      await dev.app.db.close();
    }
  });

  test('a widget glass, a Today glass and a focus change sent together: '
      'serialised, no lost update, the focus write touches nothing else, '
      'and a stale render is refused', () async {
    final day1 = LocalDate(2027, 8, 2);
    final dev = device('together', DateTime(2027, 8, 2, 9));
    addTearDown(() => dev.app.db.close());
    final app = dev.app;
    final arc = await startRolling(app, day1);
    final render = await _render(app);
    app.clock.advance(const Duration(minutes: 1));

    final results = await Future.wait<Object?>([
      _widgetGlass(app, render),
      _todayGlass(app),
      app.weeklyFocus.choose(
        sessionId: arc.id,
        shownWeek: 1,
        habitId: builtInWaterHabitId,
      ),
    ]);
    final widget = results[0]! as CommandResult;
    final accepted = widget.outcome == CommandOutcome.committed ? 1 : 0;
    expect(await _todayWater(app), 1 + accepted, reason: '$widget');
    if (accepted == 0) expect(widget.reason, DomainRule.staleRender.name);
    expect(results[2], isA<WriteWeeklyFocus>());
    expect(await app.weeklyFocus.habitInFocus(arc.id, 1), 'water');
    await expectAllArcsReconcile(app, context: 'concurrent writes');
  });

  test('midnight at an Arc week boundary: a render and a focus request '
      'from Sunday are refused on Monday, nothing written; Monday\'s own '
      'render logs and Week 2 starts with no focus', () async {
    final day1 = LocalDate(2027, 9, 6); // Monday
    final dev = device('midnight', DateTime(2027, 9, 6, 9));
    addTearDown(() => dev.app.db.close());
    final app = dev.app;
    final arc = await startRolling(app, day1);
    await liveDays(app, _d(day1, 1), _d(day1, 6));
    app.clock.current = DateTime(2027, 9, 12, 23, 59, 30); // Day 7, Sunday
    await app.weeklyFocus.choose(
      sessionId: arc.id,
      shownWeek: 1,
      habitId: 'workout',
    );
    final sunday = await _render(app);

    app.clock.current = DateTime(2027, 9, 13, 0, 0, 2); // Day 8, Week 2
    final before = await snapshotAll(app.db);
    final stale = await _widgetGlass(app, sunday);
    expect(stale.outcome, CommandOutcome.refused);
    expect(stale.reason, DomainRule.staleDay.name);
    final focus = await app.weeklyFocus.choose(
      sessionId: arc.id,
      shownWeek: 1,
      habitId: builtInWaterHabitId,
    );
    expect(
      focus,
      isA<WeeklyFocusRefused>().having(
        (r) => r.blocker,
        'blocker',
        WeeklyFocusBlocker.weekChanged,
      ),
    );
    expect(await snapshotAll(app.db), before, reason: 'nothing written');

    await app.lifecycle.reconcile();
    expect(
      (await _widgetGlass(app, await _render(app))).outcome,
      CommandOutcome.committed,
    );
    expect(await app.weeklyFocus.habitInFocus(arc.id, 2), isNull);
    expect(await app.weeklyFocus.habitInFocus(arc.id, 1), 'workout');
    await expectAllArcsReconcile(app, context: 'after the week boundary');
  });

  test('Minimum Day: a widget glass counts against the minimum target, '
      'completes Water there once, and the snapshot shows the effective '
      'target', () async {
    final day1 = LocalDate(2027, 10, 4);
    final dev = device('minimum', DateTime(2027, 10, 4, 9));
    addTearDown(() => dev.app.db.close());
    final app = dev.app;
    await startRolling(app, day1);
    await app.tracking.activateMinimumDay(date: day1);
    final today = await app.tracking.today();
    final water = today.entries.firstWhere(
      (e) => e.habit.id == builtInWaterHabitId,
    );
    final minimum = water.target;
    expect(minimum, lessThan(water.habit.target));

    for (var i = 0; i < minimum; i++) {
      app.clock.advance(const Duration(seconds: 30));
      expect(
        (await _widgetGlass(app, await _render(app))).outcome,
        CommandOutcome.committed,
      );
    }
    final entry = (await _todayEntry(app))!;
    final snapshotWater = entry['water']! as Map<String, Object?>;
    expect(snapshotWater['target'], minimum);
    expect(snapshotWater['reached'], isTrue);
    expect(entry['minimumDay'], isTrue);

    app.clock.advance(const Duration(seconds: 30));
    final capped = await _widgetGlass(app, await _render(app));
    expect(capped.outcome, CommandOutcome.refused);
    expect(capped.reason, 'goalReached');
    final xp = await xpRows(app.db);
    expect(
      xp.where((r) => r.sourceKey.startsWith('habit_completed:water:')),
      hasLength(1),
    );
    await expectAllArcsReconcile(app, context: 'minimum day');
  });

  test('Seasonal late join: the widget logs from the join date, and the '
      'focus can only be chosen for the week that contains today', () async {
    final dev = device('seasonal', DateTime(2027, 11, 18, 9));
    addTearDown(() => dev.app.db.close());
    final app = dev.app;
    final arc = await joinSeason(app, DateTime(2027, 11, 18));
    expect(arc.kind.name, contains('seasonal'));
    expect(
      (await _widgetGlass(app, await _render(app))).outcome,
      CommandOutcome.committed,
    );
    final week = (await app.tracking.today()).date;
    expect(week, LocalDate(2027, 11, 18));
    // 18 Nov is in Arc week 7 of a season starting 1 Oct (days 43–49).
    final early = await app.weeklyFocus.choose(
      sessionId: arc.id,
      shownWeek: 6,
      habitId: builtInWaterHabitId,
    );
    expect(early, isNot(isA<WriteWeeklyFocus>()));
    final current = await app.weeklyFocus.choose(
      sessionId: arc.id,
      shownWeek: 7,
      habitId: builtInWaterHabitId,
    );
    expect(current, isA<WriteWeeklyFocus>());
    await expectAllArcsReconcile(app, context: 'seasonal late join');
  });
}
