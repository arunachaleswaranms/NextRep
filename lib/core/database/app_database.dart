import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:sqlite3/common.dart' show CommonDatabase;

import '../../domain/feedback/feedback_preferences.dart';
import '../../domain/focus_guard/focus_guard_settings.dart';
import '../../domain/habit/habit.dart';
import '../../domain/progress/day_mode.dart';
import '../../domain/reminder/reminder_preferences.dart';
import '../../domain/winter_arc/winter_arc_session.dart';
import '../../domain/xp/xp.dart';
import '../time/local_date.dart';
import 'converters.dart';
import 'schema_gate.dart' show SchemaGate;
import 'schema_versions.dart';
import 'tables.dart';

part 'app_database.g.dart';

/// The app's single local SQLite database.
///
/// Schema changes must bump [schemaVersion], add a step to [migration], and
/// add a schema snapshot (see docs/PHASE_2.md, "Schema evolution").
@DriftDatabase(
  tables: [
    WinterArcSessions,
    Habits,
    DailyHabitProgressEntries,
    XpTransactions,
    HabitRevisions,
    DayModes,
    AchievementUnlocks,
    DailyReflections,
    ReminderPrefs,
    FocusGuardPrefs,
    FocusGuardSelectedApps,
    ArcFreezes,
    FeedbackPrefs,
    WeeklyFocuses,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.executor, {this.allowMigration = true});

  /// Opens the on-device database file, `nextrep.sqlite` in the app's
  /// documents directory. Focus Guard's native background check reads the
  /// same file from another process (`FocusGuardDatabase.kt`), holding it
  /// for milliseconds; [busyTimeout] lets a write here wait that out
  /// instead of failing.
  ///
  /// [allowMigration] was false only for the headless start of a widget
  /// command (ANDROID_WIDGET_SPEC H9), which opened the file only after
  /// [SchemaGate] found it current. The app has no headless start since
  /// Phase 13I-B: it always migrates. The guard stays, with its tests.
  factory AppDatabase.open({bool allowMigration = true}) => AppDatabase(
    driftDatabase(
      name: fileName,
      native: const DriftNativeOptions(setup: configureConnection),
    ),
    allowMigration: allowMigration,
  );

  /// Whether opening may create or migrate the schema. Only the app's
  /// normal launch migrates (H9). When false, a file that would need it
  /// fails to open with [MigrationRefused] **before** any schema statement
  /// runs, and drift leaves its `user_version` as it was. This backs up
  /// [SchemaGate], which already keeps such a file closed.
  final bool allowMigration;

  /// The database's name: the file is `$fileName.sqlite`.
  static const fileName = 'nextrep';

  /// How long a statement waits for another process's lock.
  static const busyTimeout = Duration(seconds: 3);

  /// Applied to every native connection. Connection settings only: the
  /// schema and the file's journal mode are unchanged.
  static void configureConnection(CommonDatabase db) =>
      db.execute('PRAGMA busy_timeout = ${busyTimeout.inMilliseconds}');

  /// The schema this build writes. H9's gate compares a file's
  /// `user_version` with it before a headless open.
  static const currentSchemaVersion = 8;

  @override
  int get schemaVersion => currentSchemaVersion;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) async {
      if (!allowMigration) throw const MigrationRefused('create');
      await m.createAll();
    },
    // Each step runs against the frozen shape of its target version (see
    // schema_versions.dart), so old steps keep working as the schema grows.
    onUpgrade: (m, from, to) async {
      if (!allowMigration) throw MigrationRefused('upgrade $from to $to');
      await _upgrade(m, from, to);
    },
    beforeOpen: (details) async {
      await customStatement('PRAGMA foreign_keys = ON');
    },
  );

  static final _upgrade = stepByStep(
    from1To2: _from1To2,
    from2To3: _from2To3,
    from3To4: _from3To4,
    from4To5: _from4To5,
    from5To6: _from5To6,
    from6To7: _from6To7,
    from7To8: _from7To8,
  );

  /// v1 → v2: Minimum Day targets, habit revisions, day modes.
  ///
  /// Additive only: no existing row is rewritten except to fill the new
  /// `minimum_target` column, so sessions, habits, progress and the XP ledger
  /// survive unchanged. Values below are frozen as of schema v2 and must not
  /// follow later changes to the domain constants.
  static Future<void> _from1To2(Migrator m, Schema2 schema) async {
    await m.addColumn(schema.habits, schema.habits.minimumTarget);
    // Starter catalogue minimums. Unknown habits keep their full target.
    await m.database.customStatement('''
      UPDATE habits SET minimum_target = MIN(target, CASE id
        WHEN 'workout' THEN 10
        WHEN 'water' THEN 3
        WHEN 'learning' THEN 5
        WHEN 'english' THEN 5
        WHEN 'meditation' THEN 5
        ELSE target END)
    ''');
    await m.createTable(schema.habitRevisions);
    await m.createTable(schema.dayModes);

    // v1 had no revisions and no Minimum Days, so a stored date was perfect
    // iff every habit enabled in the session has a completed row for it.
    // Credit those dates the Perfect Day bonus introduced in v2, keyed like
    // XpRules.perfectDayKey, so every qualifying date has exactly one bonus.
    const perfectDayBonus = 30;
    await m.database.customStatement('''
      INSERT OR IGNORE INTO xp_transactions
        (session_id, source_key, reason, amount, habit_id, date, created_at)
      SELECT p.session_id, 'perfect_day:' || p.date, 'perfectDay',
             $perfectDayBonus, NULL, p.date,
             COALESCE(MAX(p.completed_at), MAX(p.updated_at))
      FROM daily_habit_progress_entries p
      JOIN habits h ON h.session_id = p.session_id AND h.id = p.habit_id
      JOIN winter_arc_sessions s ON s.id = p.session_id
      WHERE h.enabled = 1 AND p.completed = 1
        AND p.date BETWEEN s.start_date AND s.end_date
      GROUP BY p.session_id, p.date
      HAVING COUNT(*) = (
        SELECT COUNT(*) FROM habits e
        WHERE e.session_id = p.session_id AND e.enabled = 1)
    ''');
  }

  /// v2 → v3: achievement unlocks.
  ///
  /// Additive only: one new, empty table. Nothing is backfilled here; the
  /// app's achievement reconciliation derives what the existing history has
  /// earned and stores it on the next launch.
  static Future<void> _from2To3(Migrator m, Schema3 schema) async {
    await m.createTable(schema.achievementUnlocks);
  }

  /// v3 → v4: reflections, reminder preferences, one unfinished arc.
  ///
  /// Additive only: two new, empty tables and an index. No row is
  /// rewritten. Reminder preferences have no row until the user changes
  /// one, which reads as "both reminders off". Phase 1–3 only ever created a
  /// single session, so the unique index on unfinished sessions can't
  /// conflict with existing data.
  static Future<void> _from3To4(Migrator m, Schema4 schema) async {
    await m.createTable(schema.dailyReflections);
    await m.createTable(schema.reminderPreferences);
    await m.createIndex(schema.singleOpenSession);
  }

  /// v4 → v5: arc kind and participation start.
  ///
  /// Additive only: two new columns on `winter_arc_sessions`; no other
  /// table is touched. Every session before v5 was a rolling 92-day arc, so
  /// the kind defaults to `rolling92`, and a rolling arc is joined on its
  /// start date, so started sessions (active or completed) get
  /// `participation_start_date = start_date`. Sessions in setup keep it
  /// null until they start. `started_at` is deliberately not used: it's an
  /// instant, and its local date can differ after a time-zone change.
  static Future<void> _from4To5(Migrator m, Schema5 schema) async {
    await m.addColumn(
      schema.winterArcSessions,
      schema.winterArcSessions.arcKind,
    );
    await m.addColumn(
      schema.winterArcSessions,
      schema.winterArcSessions.participationStartDate,
    );
    await m.database.customStatement('''
      UPDATE winter_arc_sessions SET participation_start_date = start_date
      WHERE status IN ('active', 'completed')
    ''');
  }

  /// v5 → v6: Hydration Coach preferences and Focus Guard's tables (the
  /// one schema change of v1.2).
  ///
  /// Additive only: six new columns on `reminder_preferences` and two new,
  /// empty tables; no row is rewritten. An existing preferences row gets
  /// the column defaults (Hydration Coach off, 08:00 – 20:00, balanced) and
  /// keeps every v5 value. Focus Guard stays empty until Phase 11C.
  static Future<void> _from5To6(Migrator m, Schema6 schema) async {
    final prefs = schema.reminderPreferences;
    // In this order: the end-minute check reads the other window columns.
    for (final column in [
      prefs.hydrationEnabled,
      prefs.hydrationStartHour,
      prefs.hydrationStartMinute,
      prefs.hydrationEndHour,
      prefs.hydrationEndMinute,
      prefs.hydrationMode,
    ]) {
      await m.addColumn(prefs, column);
    }
    await m.createTable(schema.focusGuardPreferences);
    await m.createTable(schema.focusGuardSelectedApps);
  }

  /// v6 → v7: the lifecycle foundation of v1.3 (Phase 12E1): Freeze
  /// intervals, the last counted date of an ended Arc, and the feedback
  /// settings.
  ///
  /// Additive only: one nullable column on `winter_arc_sessions` (every
  /// existing Arc reads `closed_on = NULL`), and two new, empty tables with
  /// their index. No existing row is read, rewritten or deleted, and
  /// nothing is backfilled: no freeze, no `ended` status, no feedback row,
  /// no progress or XP. `single_open_session` is unchanged.
  ///
  /// Atomic: drift records `user_version` after each step but doesn't run a
  /// step in a transaction, so a failure halfway (e.g. after the column was
  /// added) would leave a schema that a retry can't upgrade. The step's
  /// statements and its version marker commit together or not at all; a
  /// failed upgrade leaves the v6 database exactly as it was, and the next
  /// launch retries it.
  static Future<void> _from6To7(Migrator m, Schema7 schema) =>
      m.database.transaction(() async {
        await m.addColumn(
          schema.winterArcSessions,
          schema.winterArcSessions.closedOn,
        );
        await m.createTable(schema.arcFreezes);
        await m.createIndex(schema.oneOpenFreeze);
        await m.createTable(schema.feedbackPreferences);
        await m.database.customStatement('PRAGMA user_version = 7');
      });

  /// v7 → v8: Weekly Focus (Phase 13F, WEEKLY_FOCUS_SPEC § 6.3).
  ///
  /// Additive only: one new, empty table. No existing row is read,
  /// rewritten or deleted, and nothing is backfilled: every Arc starts
  /// without a focus. Atomic like [_from6To7]: the table and the version
  /// marker commit together or not at all, so a failed upgrade leaves the
  /// v7 database exactly as it was and the next launch retries it.
  static Future<void> _from7To8(Migrator m, Schema8 schema) =>
      m.database.transaction(() async {
        await m.createTable(schema.weeklyFocus);
        await m.database.customStatement('PRAGMA user_version = 8');
      });
}

/// A headless open found a file that needs creating or migrating
/// (ANDROID_WIDGET_SPEC H9): nothing was run.
final class MigrationRefused implements Exception {
  const MigrationRefused(this.step);

  final String step;

  @override
  String toString() => 'MigrationRefused($step)';
}
