import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:drift_dev/api/migrations_native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nextrep/core/database/app_database.dart';
import 'package:nextrep/core/time/local_date.dart';
import 'package:nextrep/data/drift_feedback_preferences_repository.dart';
import 'package:nextrep/domain/feedback/feedback_preferences.dart';
import 'package:nextrep/domain/weekly_focus/weekly_focus.dart';
import 'package:nextrep/domain/winter_arc/winter_arc_session.dart';
import 'package:sqlite3/sqlite3.dart';

import '../generated_migrations/schema.dart';
import '../generated_migrations/schema_v7.dart' as v7;
import '../support/fakes.dart';

/// Unix seconds, the way drift stores DateTime columns.
int _ts(DateTime t) => t.millisecondsSinceEpoch ~/ 1000;

/// Every table of schema v7, each of which must survive v7 → v8 unchanged.
const _v7Tables = [
  'winter_arc_sessions',
  'arc_freezes',
  'habits',
  'habit_revisions',
  'daily_habit_progress_entries',
  'day_modes',
  'xp_transactions',
  'achievement_unlocks',
  'daily_reflections',
  'reminder_preferences',
  'focus_guard_preferences',
  'focus_guard_selected_apps',
  'feedback_preferences',
];

/// A realistic v1.3 (schema v7) database, all synthetic:
///
/// * arc 1: a completed rolling arc (5 Jan – 6 Apr 2026) with a goal
///   revision, a Minimum Day, progress, XP, unlocks and a reflection
/// * arc 2: a rolling arc paused for two dates (7–8 Sep) and ended early
///   by Restart (`closed_on` 10 Sep)
/// * arc 3: the current arc: active from 11 Sep 2026 with built-in,
///   custom, clock-time and disabled habits in a chosen order, a pending
///   revision, progress, XP and a pause scheduled for tomorrow
/// * reminder, Focus Guard and feedback settings
void _seedV7(dynamic raw) {
  void session(
    int id,
    String start,
    String end,
    String status, {
    String? closedOn,
  }) => raw.execute(
    'INSERT INTO winter_arc_sessions (id, start_date, end_date, status, '
    'created_at, started_at, arc_kind, participation_start_date, closed_on) '
    "VALUES (?, ?, ?, ?, ?, ?, 'rolling92', ?, ?)",
    [
      id,
      start,
      end,
      status,
      _ts(DateTime(2026, 1, 4, 8)),
      _ts(DateTime(2026, 1, 5, 9)),
      start,
      closedOn,
    ],
  );
  void habit(
    int s,
    String id,
    String title,
    String type,
    int target,
    int min,
    int order, {
    bool enabled = true,
  }) => raw.execute(
    'INSERT INTO habits (session_id, id, title, type, target, unit, '
    'icon_key, enabled, sort_order, created_at, minimum_target) '
    'VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
    [
      s,
      id,
      title,
      type,
      target,
      type == 'binary' || type == 'timeBefore' ? null : 'u',
      id,
      enabled ? 1 : 0,
      order,
      _ts(DateTime(2026, 1, 4, 8)),
      min,
    ],
  );
  void progress(int s, String habit, String date, int value, bool done) {
    raw.execute(
      'INSERT INTO daily_habit_progress_entries (session_id, habit_id, date, '
      'current_value, completed, completed_at, updated_at) '
      'VALUES (?, ?, ?, ?, ?, ?, ?)',
      [
        s,
        habit,
        date,
        value,
        done ? 1 : 0,
        done ? _ts(DateTime(2026, 1, 5, 18)) : null,
        _ts(DateTime(2026, 1, 5, 18)),
      ],
    );
    if (done) {
      raw.execute(
        'INSERT INTO xp_transactions (session_id, source_key, reason, amount, '
        "habit_id, date, created_at) VALUES (?, ?, 'habitCompleted', 15, ?, "
        '?, ?)',
        [s, 'habit_completed:$habit:$date', habit, date, 7],
      );
    }
  }

  // Arc 1: completed rolling.
  session(1, '2026-01-05', '2026-04-06', 'completed');
  habit(1, 'water', 'Water Intake', 'count', 8, 3, 0);
  habit(1, 'workout', 'Workout', 'duration', 30, 10, 1);
  raw.execute(
    'INSERT INTO habit_revisions (session_id, habit_id, effective_from, '
    "target, minimum_target, enabled, created_at) VALUES (1, 'water', "
    "'2026-01-07', 10, 4, 1, ?)",
    [_ts(DateTime(2026, 1, 6, 19))],
  );
  raw.execute(
    'INSERT INTO day_modes (session_id, date, mode, changed_at) '
    "VALUES (1, '2026-01-07', 'minimum', ?)",
    [_ts(DateTime(2026, 1, 7, 12))],
  );
  progress(1, 'water', '2026-01-05', 8, true);
  progress(1, 'workout', '2026-01-05', 30, true);
  raw.execute(
    'INSERT INTO achievement_unlocks (session_id, achievement_key, '
    "unlocked_on, unlocked_at) VALUES (1, 'first_rep', '2026-01-05', ?)",
    [_ts(DateTime(2026, 1, 5, 18))],
  );
  raw.execute(
    'INSERT INTO daily_reflections (session_id, date, mood, win, '
    'improvement, created_at, updated_at) '
    "VALUES (1, '2026-01-05', 'good', 'Synthetic win', 'Synthetic next', ?, ?)",
    [_ts(DateTime(2026, 1, 5, 21)), _ts(DateTime(2026, 1, 5, 22))],
  );

  // Arc 2: paused for 7–8 Sep (end date + 2), ended by Restart on 11 Sep.
  session(2, '2026-09-01', '2026-12-03', 'ended', closedOn: '2026-09-10');
  raw.execute(
    'INSERT INTO arc_freezes (session_id, frozen_from, resumed_on, '
    "requested_at, resumed_at) VALUES (2, '2026-09-07', '2026-09-09', ?, ?)",
    [_ts(DateTime(2026, 9, 6, 20)), _ts(DateTime(2026, 9, 9, 8))],
  );
  habit(2, 'water', 'Water Intake', 'count', 8, 3, 0);
  progress(2, 'water', '2026-09-01', 8, true);
  progress(2, 'water', '2026-09-10', 2, false);

  // Arc 3: the current arc, with a pause scheduled from tomorrow.
  session(3, '2026-09-11', '2026-12-11', 'active');
  raw.execute(
    'INSERT INTO arc_freezes (session_id, frozen_from, resumed_on, '
    "requested_at, resumed_at) VALUES (3, '2026-09-21', NULL, ?, NULL)",
    [_ts(DateTime(2026, 9, 20, 8))],
  );
  habit(3, 'custom_violin', 'Violin practice', 'duration', 20, 5, 0);
  habit(3, 'water', 'Water Intake', 'count', 8, 3, 1);
  habit(3, 'sleep_before', 'Sleep Before Target', 'timeBefore', 1380, 1380, 2);
  habit(3, 'custom_journal', 'Paper journal', 'binary', 1, 1, 3);
  habit(3, 'workout', 'Workout', 'duration', 30, 10, 4, enabled: false);
  raw.execute(
    'INSERT INTO habit_revisions (session_id, habit_id, effective_from, '
    "target, minimum_target, enabled, created_at) VALUES (3, 'water', "
    "'2026-09-21', 10, 4, 1, ?)",
    [_ts(DateTime(2026, 9, 20, 7))],
  );
  progress(3, 'custom_violin', '2026-09-11', 20, true);
  progress(3, 'water', '2026-09-20', 5, false);

  raw.execute(
    'INSERT INTO reminder_preferences (id, daily_enabled, daily_hour, '
    'daily_minute, reflection_enabled, reflection_hour, reflection_minute, '
    'updated_at, hydration_enabled, hydration_start_hour, '
    'hydration_start_minute, hydration_end_hour, hydration_end_minute, '
    "hydration_mode) VALUES (1, 1, 7, 30, 1, 21, 15, ?, 1, 7, 0, 21, 0, "
    "'supportive')",
    [_ts(DateTime(2026, 9, 1))],
  );
  raw.execute(
    'INSERT INTO focus_guard_preferences (id, enabled, daily_budget_minutes, '
    "last_nudged_on, updated_at) VALUES (1, 1, 45, '2026-09-19', ?)",
    [_ts(DateTime(2026, 9, 2))],
  );
  raw.execute(
    'INSERT INTO focus_guard_selected_apps (package_name, sort_order, '
    "selected_at) VALUES ('org.example.video', 0, ?)",
    [_ts(DateTime(2026, 9, 2))],
  );
  raw.execute(
    'INSERT INTO feedback_preferences (id, sounds_enabled, sound_theme, '
    "updated_at) VALUES (1, 0, 'summitSpark', ?)",
    [_ts(DateTime(2026, 9, 3))],
  );
}

List<Map<String, Object?>> _rows(dynamic raw, String table) => [
  for (final row in raw.select('SELECT * FROM $table ORDER BY rowid'))
    {for (final key in row.keys) key as String: row[key]},
];

Future<List<Map<String, Object?>>> _rowsAfter(
  AppDatabase db,
  String table,
) async => [
  for (final row
      in await db.customSelect('SELECT * FROM $table ORDER BY rowid').get())
    row.data,
];

/// The schema objects of a database, by name: their SQL as SQLite stores it.
Map<String, String?> _objects(dynamic raw) => {
  for (final row in raw.select(
    "SELECT name, sql FROM sqlite_master WHERE name NOT LIKE 'sqlite_%'",
  ))
    row['name'] as String: row['sql'] as String?,
};

Future<Map<String, String?>> _objectsAfter(AppDatabase db) async => {
  for (final row
      in await db
          .customSelect(
            "SELECT name, sql FROM sqlite_master WHERE name NOT LIKE 'sqlite_%'",
          )
          .get())
    row.read<String>('name'): row.readNullable<String>('sql'),
};

/// The table exactly as WEEKLY_FOCUS_SPEC § 6.2 designs it, as a fresh
/// install creates it (from `tables.dart`).
const _freshSql =
    'CREATE TABLE "weekly_focus" ("session_id" INTEGER NOT NULL '
    'REFERENCES winter_arc_sessions (id) ON DELETE CASCADE, '
    '"week_number" INTEGER NOT NULL CHECK("week_number" BETWEEN 1 AND 13), '
    '"habit_id" TEXT NULL, "changed_at" INTEGER NOT NULL, '
    'PRIMARY KEY ("session_id", "week_number"), '
    'FOREIGN KEY (session_id, habit_id) REFERENCES habits (session_id, id) '
    'ON DELETE CASCADE)';

/// The same table as the v7 → v8 step creates it (from the frozen v8 shape
/// in `schema_versions.dart`): the same columns, constraints and keys, as
/// [AppDatabase.validateDatabaseSchema] confirms; only the spacing of the
/// stored SQL differs.
const _migratedSql =
    'CREATE TABLE "weekly_focus" ("session_id" INTEGER NOT NULL '
    'REFERENCES winter_arc_sessions(id)ON DELETE CASCADE, '
    '"week_number" INTEGER NOT NULL CHECK (week_number BETWEEN 1 AND 13), '
    '"habit_id" TEXT NULL, "changed_at" INTEGER NOT NULL, '
    'PRIMARY KEY(session_id, week_number), '
    'FOREIGN KEY(session_id, habit_id)REFERENCES habits(session_id, id)'
    'ON DELETE CASCADE)';

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late SchemaVerifier verifier;

  setUpAll(() => verifier = SchemaVerifier(GeneratedHelper()));

  test('schema v8 is the current schema', () {
    final db = memoryDatabase();
    addTearDown(db.close);
    expect(db.schemaVersion, 8);
    expect(AppDatabase.currentSchemaVersion, 8);
  });

  test('a fresh install creates exactly the v8 schema', () async {
    final db = memoryDatabase();
    addTearDown(db.close);
    await db.validateDatabaseSchema();
    final version = await db.customSelect('PRAGMA user_version').getSingle();
    expect(version.data.values.single, 8);
    final objects = await _objectsAfter(db);
    expect(objects['weekly_focus'], _freshSql);
    // No index or trigger of its own: the primary key is the only key.
    expect(
      objects.keys.where(
        (name) => name.contains('focus') && name != 'weekly_focus',
      ),
      ['focus_guard_preferences', 'focus_guard_selected_apps'],
    );
  });

  test('an empty v7 database upgrades to exactly the v8 schema', () async {
    final db = AppDatabase(await verifier.startAt(7));
    addTearDown(db.close);
    await verifier.migrateAndValidate(db, 8);
    expect(await db.select(db.weeklyFocuses).get(), isEmpty);
  });

  for (final version in [1, 2, 3, 4, 5, 6]) {
    test('an empty v$version database upgrades through every step to '
        'exactly v8', () async {
      final db = AppDatabase(await verifier.startAt(version));
      addTearDown(db.close);
      await verifier.migrateAndValidate(db, 8);
    });
  }

  group('v7 → v8 with v1.3 data', () {
    late AppDatabase db;
    late TestApp app;
    late Map<String, List<Map<String, Object?>>> before;
    late Map<String, String?> objectsBefore;

    setUp(() async {
      final schema = await verifier.schemaAt(7);
      final raw = schema.rawDatabase;
      _seedV7(raw);
      before = {for (final t in _v7Tables) t: _rows(raw, t)};
      objectsBefore = _objects(raw);
      db = AppDatabase(schema.newConnection());
      await verifier.migrateAndValidate(db, 8);
      app = TestApp(db, FakeClock(DateTime(2026, 9, 20, 9)));
    });
    tearDown(() => db.close());

    test('every v7 row survives with every value unchanged', () async {
      for (final table in _v7Tables) {
        expect(await _rowsAfter(db, table), before[table], reason: table);
        expect(before[table], isNotEmpty, reason: '$table was seeded');
      }
    });

    test('no table, column or index changes but the new table', () async {
      final after = await _objectsAfter(db);
      for (final MapEntry(key: name, value: sql) in objectsBefore.entries) {
        expect(after[name], sql, reason: name);
      }
      expect(after.keys.toSet().difference(objectsBefore.keys.toSet()), {
        'weekly_focus',
      });
      expect(after['weekly_focus'], _migratedSql);
      await db.validateDatabaseSchema();
    });

    test('nothing is backfilled: no Arc has a focus', () async {
      expect(await db.select(db.weeklyFocuses).get(), isEmpty);
      for (final id in [1, 2, 3]) {
        expect(await app.weeklyFocus.focusOf(id), isEmpty);
      }
      final version = await db.customSelect('PRAGMA user_version').get();
      expect(version.single.data.values.single, 8);
    });

    test('foreign keys hold and SQLite reports a healthy file', () async {
      expect(await db.customSelect('PRAGMA foreign_key_check').get(), isEmpty);
      final integrity = await db.customSelect('PRAGMA integrity_check').get();
      expect(integrity.single.data.values.single, 'ok');
    });

    test('the v1.3 data reads as before', () async {
      final ended = await app.tracking.historyFor(2);
      expect(ended.session.status, WinterArcStatus.ended);
      expect(ended.session.closedOn, LocalDate(2026, 9, 10));
      expect(ended.session.freezes, hasLength(1));
      final today = await app.tracking.today();
      expect(today.session.id, 3);
      expect(today.session.freezes.last.frozenFrom, LocalDate(2026, 9, 21));
      expect(today.session.hasOpenFreeze, isTrue);
      expect(
        await DriftFeedbackPreferencesRepository(db).load(),
        const FeedbackPreferences(
          soundsEnabled: false,
          soundTheme: SoundTheme.summitSpark,
        ),
      );
    });

    test('after the upgrade, a focus can be chosen in the current week and '
        'nothing else changes', () async {
      // 20 Sep is Day 10 of arc 3: Week 2.
      final result = await app.weeklyFocus.choose(
        sessionId: 3,
        shownWeek: 2,
        habitId: 'custom_violin',
      );
      expect(result, isA<WriteWeeklyFocus>());
      expect(await app.weeklyFocus.habitInFocus(3, 2), 'custom_violin');
      for (final table in _v7Tables) {
        expect(await _rowsAfter(db, table), before[table], reason: table);
      }
    });
  });

  group('a v7 file on disk', () {
    late Directory dir;
    late File file;

    setUp(() async {
      dir = await Directory.systemTemp.createTemp('nextrep_v8_');
      file = File('${dir.path}/nextrep.sqlite');
      // A schema-v7 database exactly as v1.3.0 would leave it.
      final old = v7.DatabaseAtV7(NativeDatabase(file));
      await old.customSelect('SELECT 1').get(); // creates the v7 schema
      await old.close();
      final raw = sqlite3.open(file.path);
      _seedV7(raw);
      raw.close();
    });
    tearDown(() => dir.delete(recursive: true));

    test('upgrades once and reopens without migrating again', () async {
      final first = AppDatabase(NativeDatabase(file));
      expect(await first.select(first.winterArcSessions).get(), hasLength(3));
      await first.close();
      // A second open: user_version is 8, so no step runs (creating the
      // table again would fail).
      final second = AppDatabase(NativeDatabase(file));
      final version = await second.customSelect('PRAGMA user_version').get();
      expect(version.single.data.values.single, 8);
      expect(await second.select(second.weeklyFocuses).get(), isEmpty);
      await second.close();
    });

    test('a failed upgrade leaves the v7 database exactly as it was, and a '
        'retry succeeds', () async {
      // Sabotage: an index with the table's name makes the step's CREATE
      // TABLE fail (drift creates tables IF NOT EXISTS, so a table of that
      // name would not).
      var raw = sqlite3.open(file.path);
      raw.execute('CREATE INDEX weekly_focus ON habits (title)');
      final rowsBefore = {for (final t in _v7Tables) t: _rows(raw, t)};
      final objectsBefore = _objects(raw);
      raw.close();

      final failing = AppDatabase(NativeDatabase(file));
      await expectLater(
        failing.customSelect('SELECT 1').get(),
        throwsA(anything),
      );
      await failing.close();

      raw = sqlite3.open(file.path);
      expect(raw.select('PRAGMA user_version').single.values.single, 7);
      expect(_objects(raw), objectsBefore, reason: 'no partial schema');
      for (final t in _v7Tables) {
        expect(_rows(raw, t), rowsBefore[t], reason: t);
      }
      raw.execute('DROP INDEX weekly_focus');
      raw.close();

      final retry = AppDatabase(NativeDatabase(file));
      addTearDown(retry.close);
      final version = await retry.customSelect('PRAGMA user_version').get();
      expect(version.single.data.values.single, 8);
      await retry.validateDatabaseSchema();
      for (final t in _v7Tables) {
        expect(await _rowsAfter(retry, t), rowsBefore[t], reason: t);
      }
    });

    test('a headless open (widget command, H9) refuses the v7 file and '
        'leaves it at v7', () async {
      final headless = AppDatabase(NativeDatabase(file), allowMigration: false);
      await expectLater(
        headless.customSelect('SELECT 1').get(),
        throwsA(anything),
      );
      await headless.close();
      final raw = sqlite3.open(file.path);
      addTearDown(raw.close);
      expect(raw.select('PRAGMA user_version').single.values.single, 7);
      expect(_objects(raw).containsKey('weekly_focus'), isFalse);
    });
  });
}
