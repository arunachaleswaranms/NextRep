import 'package:drift/drift.dart';

import '../../domain/feedback/feedback_preferences.dart';
import '../../domain/focus_guard/focus_guard_settings.dart';
import '../../domain/habit/habit.dart';
import '../../domain/progress/day_mode.dart';
import '../../domain/reminder/reminder_preferences.dart';
import '../../domain/winter_arc/winter_arc_session.dart';
import '../../domain/xp/xp.dart';
import 'converters.dart';

// Enum columns are stored by name (textEnum), so enum values must never be
// renamed without a migration.

/// Winter Arc sessions. Any number may be completed, but the partial unique
/// index (schema v4) allows at most one unfinished (setup or active)
/// session, so two arcs can never run side by side.
@DataClassName('SessionRow')
@TableIndex.sql(
  'CREATE UNIQUE INDEX single_open_session ON winter_arc_sessions '
  "((status IN ('setup', 'active'))) WHERE status IN ('setup', 'active')",
)
class WinterArcSessions extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get startDate => text().map(const LocalDateConverter())();
  TextColumn get endDate => text().map(const LocalDateConverter())();
  TextColumn get status => textEnum<WinterArcStatus>()();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get startedAt => dateTime().nullable()();

  /// Rolling or seasonal (schema v5). The default only exists so the
  /// column can be added to existing rows: every session before v5 was a
  /// rolling 92-day arc.
  TextColumn get arcKind =>
      textEnum<ArcKind>().withDefault(Constant(ArcKind.rolling92.name))();

  /// The first participating calendar date (schema v5): the start date of
  /// a rolling arc, the join date of a seasonal one. Null while in setup.
  /// A calendar fact, deliberately not derived from [startedAt].
  TextColumn get participationStartDate =>
      text().map(const LocalDateConverter()).nullable()();

  /// The last counted date of an `ended` Arc (schema v7), null for every
  /// other status. Appended, as `ALTER TABLE ADD COLUMN` does; existing
  /// rows read null.
  TextColumn get closedOn =>
      text().map(const LocalDateConverter()).nullable()();
}

/// Freeze intervals of a Rolling Arc (schema v7). The calendar dates
/// `[frozen_from, resumed_on)` are paused: not days of the Arc. An open
/// interval (`resumed_on` null) has no known end. At most one interval of
/// a session is open.
///
/// Written only by `WinterArcRepository.changeFreezes` (Freeze, Cancel
/// pause and Resume, Phase 12E2), one row per transaction, and by restore
/// from a format-4 backup.
@DataClassName('ArcFreezeRow')
@TableIndex.sql(
  'CREATE UNIQUE INDEX one_open_freeze ON arc_freezes (session_id) '
  'WHERE resumed_on IS NULL',
)
class ArcFreezes extends Table {
  IntColumn get sessionId => integer().references(
    WinterArcSessions,
    #id,
    onDelete: KeyAction.cascade,
  )();

  /// The first paused local date.
  TextColumn get frozenFrom => text().map(const LocalDateConverter())();

  /// The first challenge date after the pause; null while it is open.
  TextColumn get resumedOn =>
      text().map(const LocalDateConverter()).nullable()();
  DateTimeColumn get requestedAt => dateTime()();
  DateTimeColumn get resumedAt => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {sessionId, frozenFrom};

  // ISO dates compare chronologically as text.
  @override
  List<String> get customConstraints => [
    'CHECK (resumed_on IS NULL OR resumed_on > frozen_from)',
  ];
}

/// Weekly Focus (schema v8, WEEKLY_FOCUS_SPEC § 6.2): the habit the user
/// chose to give extra attention in one Arc week. One row per Arc and week
/// number, never per date: a week's dates are always derived from the Arc,
/// so a pause can't move a focus to other days.
///
/// A null [habitId] is a **cleared** focus (WF-8): a clear keeps the row
/// with a new [changedAt], so the clear stays evidence for the rollback
/// guard. SQLite doesn't enforce the composite habit reference while
/// [habitId] is null, so a cleared row needs no habit; a chosen one must
/// name a habit of its Arc.
///
/// Configuration, never activity (WF-6): it is not in `lastActivityDate`,
/// but [changedAt] is one of the Arc's recorded instants. Written only by
/// `WeeklyFocusRepository.change` and by restore from a format-5 backup.
@DataClassName('WeeklyFocusRow')
class WeeklyFocuses extends Table {
  @override
  String get tableName => 'weekly_focus';

  IntColumn get sessionId => integer().references(
    WinterArcSessions,
    #id,
    onDelete: KeyAction.cascade,
  )();

  /// The Arc week, `1..13` (frozen: an Arc always has 13 weeks).
  IntColumn get weekNumber =>
      // ignore: recursive_getters
      integer().check(weekNumber.isBetweenValues(1, 13))();

  /// The habit in focus, or null for a cleared focus.
  TextColumn get habitId => text().nullable()();

  /// The last choose, replace or clear.
  DateTimeColumn get changedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {sessionId, weekNumber};

  @override
  List<String> get customConstraints => [
    'FOREIGN KEY (session_id, habit_id) REFERENCES habits (session_id, id) '
        'ON DELETE CASCADE',
  ];
}

/// The app's feedback settings (schema v7): a single row with id 1, absent
/// until the settings are first changed (no row reads as the defaults:
/// sounds on, Ice Crystal). App-level, not Arc-owned.
@DataClassName('FeedbackPreferencesRow')
class FeedbackPrefs extends Table {
  @override
  String get tableName => 'feedback_preferences';

  // ignore: recursive_getters
  IntColumn get id => integer().check(id.equals(1))();
  BoolColumn get soundsEnabled => boolean()();
  TextColumn get soundTheme =>
      textEnum<SoundTheme>()
      // ignore: recursive_getters
      .check(soundTheme.isIn(['iceCrystal', 'summitSpark', 'warmEmber']))();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

/// A session's habits. [target], [minimumTarget] and [enabled] hold the
/// baseline configuration chosen in setup (effective from Day 1). Changes
/// after the arc starts go to [HabitRevisions] and never rewrite these.
@DataClassName('HabitRow')
class Habits extends Table {
  IntColumn get sessionId => integer().references(
    WinterArcSessions,
    #id,
    onDelete: KeyAction.cascade,
  )();
  TextColumn get id => text()();
  TextColumn get title => text()();
  TextColumn get type => textEnum<HabitType>()();
  // Drift's DSL references the column inside its own definition.
  // ignore: recursive_getters
  IntColumn get target => integer().check(target.isBiggerThanValue(0))();
  TextColumn get unit => text().nullable()();
  TextColumn get iconKey => text()();
  BoolColumn get enabled => boolean()();
  IntColumn get sortOrder => integer()();
  DateTimeColumn get createdAt => dateTime()();

  /// Baseline Minimum Day target. Added in schema v2 (so it is the last
  /// column, as `ALTER TABLE ADD COLUMN` appends). The default only exists so
  /// the column can be added to existing rows; the v1 → v2 migration
  /// backfills real values.
  IntColumn get minimumTarget => integer()
      .withDefault(const Constant(1))
      // ignore: recursive_getters
      .check(minimumTarget.isBetween(const Constant(1), target))();

  @override
  Set<Column> get primaryKey => {sessionId, id};
}

@DataClassName('HabitProgressRow')
class DailyHabitProgressEntries extends Table {
  IntColumn get sessionId => integer()();
  TextColumn get habitId => text()();
  TextColumn get date => text().map(const LocalDateConverter())();
  IntColumn get currentValue =>
      // ignore: recursive_getters
      integer().check(currentValue.isBiggerOrEqualValue(0))();
  BoolColumn get completed => boolean()();
  DateTimeColumn get completedAt => dateTime().nullable()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {sessionId, habitId, date};

  @override
  List<String> get customConstraints => [
    'FOREIGN KEY (session_id, habit_id) REFERENCES habits (session_id, id) '
        'ON DELETE CASCADE',
  ];
}

@DataClassName('XpTransactionRow')
class XpTransactions extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get sessionId => integer().references(
    WinterArcSessions,
    #id,
    onDelete: KeyAction.cascade,
  )();

  /// Idempotency key, see `XpRules.habitCompletionKey`.
  TextColumn get sourceKey => text()();
  TextColumn get reason => textEnum<XpReason>()();
  IntColumn get amount => integer()();
  TextColumn get habitId => text().nullable()();
  TextColumn get date => text().map(const LocalDateConverter())();
  DateTimeColumn get createdAt => dateTime()();

  @override
  List<Set<Column>> get uniqueKeys => [
    {sessionId, sourceKey},
  ];
}

/// A habit configuration change effective from [effectiveFrom] until the
/// next revision of the same habit (schema v2). Never written for a past
/// date (Phase 3 writes them for the next challenge day), so past days keep
/// their configuration.
@DataClassName('HabitRevisionRow')
class HabitRevisions extends Table {
  IntColumn get sessionId => integer()();
  TextColumn get habitId => text()();
  TextColumn get effectiveFrom => text().map(const LocalDateConverter())();
  // ignore: recursive_getters
  IntColumn get target => integer().check(target.isBiggerThanValue(0))();
  IntColumn get minimumTarget =>
      // ignore: recursive_getters
      integer().check(minimumTarget.isBetween(const Constant(1), target))();
  BoolColumn get enabled => boolean()();
  DateTimeColumn get createdAt => dateTime()();

  @override
  Set<Column> get primaryKey => {sessionId, habitId, effectiveFrom};

  @override
  List<String> get customConstraints => [
    'FOREIGN KEY (session_id, habit_id) REFERENCES habits (session_id, id) '
        'ON DELETE CASCADE',
  ];
}

/// The mode of a challenge date (schema v2). Dates without a row are
/// [DayMode.normal].
@DataClassName('DayModeRow')
class DayModes extends Table {
  IntColumn get sessionId => integer().references(
    WinterArcSessions,
    #id,
    onDelete: KeyAction.cascade,
  )();
  TextColumn get date => text().map(const LocalDateConverter())();
  TextColumn get mode => textEnum<DayMode>()();
  DateTimeColumn get changedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {sessionId, date};
}

/// An achievement unlocked in a session (schema v3). Written once per
/// session and key, never updated. The catalog itself lives in code
/// (`AchievementCatalog`); only the unlock is stored.
@DataClassName('AchievementUnlockRow')
class AchievementUnlocks extends Table {
  IntColumn get sessionId => integer().references(
    WinterArcSessions,
    #id,
    onDelete: KeyAction.cascade,
  )();

  /// Stable `AchievementKey.id`, e.g. `first_rep`.
  TextColumn get achievementKey => text()();

  /// The challenge date on which it was earned.
  TextColumn get unlockedOn => text().map(const LocalDateConverter())();

  /// When the unlock was first persisted.
  DateTimeColumn get unlockedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {sessionId, achievementKey};
}

/// A nightly reflection (schema v4): one per session and challenge date.
/// The challenge day number isn't stored; it follows from the session's
/// start date. Private, local-only text.
@DataClassName('ReflectionRow')
class DailyReflections extends Table {
  IntColumn get sessionId => integer().references(
    WinterArcSessions,
    #id,
    onDelete: KeyAction.cascade,
  )();
  TextColumn get date => text().map(const LocalDateConverter())();

  /// Stable `Mood.key`, or null when only text was given.
  TextColumn get mood => text().nullable()();
  TextColumn get win => text().nullable()();
  TextColumn get improvement => text().nullable()();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {sessionId, date};
}

/// The app's reminder preferences (schema v4): a single row with id 1,
/// absent until the user first changes a reminder. They belong to the app,
/// not to an arc. Every reminder is off unless stored as on.
///
/// Schema v6 adds Hydration Coach: on / off, the active hours and the mode.
/// Its target is never stored here; it is always the arc's Water target.
@DataClassName('ReminderPreferencesRow')
class ReminderPrefs extends Table {
  @override
  String get tableName => 'reminder_preferences';

  // ignore: recursive_getters
  IntColumn get id => integer().check(id.equals(1))();
  BoolColumn get dailyEnabled => boolean()();
  IntColumn get dailyHour =>
      // ignore: recursive_getters
      integer().check(dailyHour.isBetweenValues(0, 23))();
  IntColumn get dailyMinute =>
      // ignore: recursive_getters
      integer().check(dailyMinute.isBetweenValues(0, 59))();
  BoolColumn get reflectionEnabled => boolean()();
  IntColumn get reflectionHour =>
      // ignore: recursive_getters
      integer().check(reflectionHour.isBetweenValues(0, 23))();
  IntColumn get reflectionMinute =>
      // ignore: recursive_getters
      integer().check(reflectionMinute.isBetweenValues(0, 59))();
  DateTimeColumn get updatedAt => dateTime()();

  // Schema v6 (appended, as `ALTER TABLE ADD COLUMN` does). The defaults
  // let the columns be added to an existing row: off, 08:00 – 20:00,
  // balanced.
  BoolColumn get hydrationEnabled =>
      boolean().withDefault(const Constant(false))();
  IntColumn get hydrationStartHour => integer()
      .withDefault(const Constant(8))
      // ignore: recursive_getters
      .check(hydrationStartHour.isBetweenValues(0, 23))();
  IntColumn get hydrationStartMinute => integer()
      .withDefault(const Constant(0))
      // ignore: recursive_getters
      .check(hydrationStartMinute.isBetweenValues(0, 59))();
  IntColumn get hydrationEndHour => integer()
      .withDefault(const Constant(20))
      // ignore: recursive_getters
      .check(hydrationEndHour.isBetweenValues(0, 23))();

  /// Also checks the whole window, as `HydrationWindow` does: a same-day
  /// window of 8 to 18 hours (480 to 1080 minutes).
  IntColumn get hydrationEndMinute => integer()
      .withDefault(const Constant(0))
      .check(
        // ignore: recursive_getters
        hydrationEndMinute.isBetweenValues(0, 59) &
            (hydrationEndHour * const Constant(60) +
                    // ignore: recursive_getters
                    hydrationEndMinute -
                    hydrationStartHour * const Constant(60) -
                    hydrationStartMinute)
                .isBetweenValues(
                  HydrationWindow.minMinutes,
                  HydrationWindow.maxMinutes,
                ),
      )();
  TextColumn get hydrationMode => textEnum<HydrationMode>()
      .withDefault(Constant(HydrationMode.balanced.name))
      // ignore: recursive_getters
      .check(hydrationMode.isIn(['gentle', 'balanced', 'supportive']))();

  @override
  Set<Column> get primaryKey => {id};
}

/// Focus Guard's settings (schema v6): a single row with id 1, absent
/// until the user first changes one. App-level, not Arc-owned.
///
/// Reserved for Phase 11C; nothing reads or writes it in the app yet
/// except backup and restore. It holds configuration the user chose and
/// the date of the last nudge, never an amount of app usage.
@DataClassName('FocusGuardPreferencesRow')
class FocusGuardPrefs extends Table {
  @override
  String get tableName => 'focus_guard_preferences';

  // ignore: recursive_getters
  IntColumn get id => integer().check(id.equals(1))();
  BoolColumn get enabled => boolean()();

  /// One combined budget across the selected apps.
  IntColumn get dailyBudgetMinutes => integer().check(
    // ignore: recursive_getters
    dailyBudgetMinutes.isBetweenValues(
      FocusGuardRules.minDailyBudgetMinutes,
      FocusGuardRules.maxDailyBudgetMinutes,
    ),
  )();

  /// The local date of the day's one nudge, if one was sent: a date, never
  /// an amount.
  TextColumn get lastNudgedOn =>
      text().map(const LocalDateConverter()).nullable()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

/// The apps the user picked for Focus Guard (schema v6), in the user's
/// order. Package names only: no labels, icons or usage.
@DataClassName('FocusGuardSelectedAppRow')
class FocusGuardSelectedApps extends Table {
  TextColumn get packageName => text().check(
    // ignore: recursive_getters
    packageName.length.isBetweenValues(3, FocusGuardRules.maxPackageNameLength),
  )();
  IntColumn get sortOrder =>
      // ignore: recursive_getters
      integer().check(sortOrder.isBiggerOrEqualValue(0))();
  DateTimeColumn get selectedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {packageName};

  @override
  List<Set<Column>> get uniqueKeys => [
    {sortOrder},
  ];
}
