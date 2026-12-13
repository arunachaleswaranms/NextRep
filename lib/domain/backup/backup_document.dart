import '../../core/time/local_date.dart';
import '../achievement/achievement.dart';
import '../feedback/feedback_preferences.dart';
import '../habit/habit.dart';
import '../habit/habit_config.dart';
import '../progress/daily_habit_progress.dart';
import '../progress/day_mode.dart';
import '../reflection/daily_reflection.dart';
import '../reminder/reminder_preferences.dart';
import '../weekly_focus/weekly_focus.dart';
import '../winter_arc/winter_arc_session.dart';
import '../xp/xp.dart';

/// Constants of the NextRep backup format.
///
/// The backup format is versioned on its own: [formatVersion] says how a
/// file is laid out and is unrelated to the database schema version.
///
/// * Format 1 (Phase 5): every arc is a rolling 92-day arc.
/// * Format 2 (Phase 6): each arc also states its kind (`rolling92` or
///   `seasonalWinter`) and its participation start; habits may be
///   clock-time (`timeBefore`) habits.
/// * Format 3 (v1.2, Phase 11B): the reminder settings also hold Hydration
///   Coach's active hours and mode, and the data holds Focus Guard's
///   configuration (daily budget and selected app package names). Arcs
///   are laid out as in format 2.
/// * Format 4 (v1.3, Phase 12E1): an arc may be `ended` with its
///   `closedOn` date, and holds its freeze intervals (`freezes`); the data
///   holds the feedback settings (`feedback`: sounds on / off and the
///   sound set, or null when never changed).
/// * Format 5 (v1.4, Phase 13F): every arc also holds its Weekly Focus
///   rows (`focus`, possibly empty; a cleared focus has no habit).
///
/// The app writes format 5 only, whatever the content, and reads all five.
/// An older file keeps its meaning: its checksum and structure are checked
/// by its own format's rules (an older format can't hold an `ended` arc, a
/// freeze, feedback settings or a focus), and only then is it read into the
/// current model (a format-1 arc as a rolling arc joined on its start date;
/// Hydration Coach and Focus Guard at their defaults; no freeze, no closing
/// date; the device's feedback settings kept; no focus). NextRep 1.2 and
/// earlier read only formats 1 to 3, and NextRep 1.3 only formats 1 to 4,
/// so they reject a newer file as made by a newer version, changing
/// nothing.
abstract final class BackupFormat {
  /// The `product` field of every NextRep backup.
  static const product = 'NextRep';

  /// The format this app writes.
  static const formatVersion = 5;

  /// The formats this app reads. Anything else, including a newer format,
  /// is rejected before any of it is interpreted.
  static const readableVersions = {1, 2, 3, 4, 5};

  /// The checksum algorithm of formats 1 to 5.
  static const checksumAlgorithm = 'sha256';

  /// File extension, without the dot.
  static const extension = 'nextrep';

  /// Largest file accepted for restore: 16 MiB. A real backup is far
  /// smaller (an arc of 92 days with every habit tracked and a reflection
  /// each night is roughly 300 KB), so anything larger is rejected before
  /// it is read into memory.
  static const maxBytes = 16 * 1024 * 1024;

  /// A file name for a backup exported on [date]. It never contains user
  /// data.
  static String fileNameFor(LocalDate date) =>
      'nextrep-backup-${date.toIsoString()}.$extension';
}

/// A Minimum (or normal) day mode as stored.
final class BackupDayMode {
  const BackupDayMode({
    required this.date,
    required this.mode,
    required this.changedAt,
  });

  final LocalDate date;
  final DayMode mode;
  final DateTime changedAt;
}

/// A progress row as stored: the domain progress plus when it last changed.
final class BackupProgress {
  const BackupProgress({required this.progress, required this.updatedAt});

  final DailyHabitProgress progress;
  final DateTime updatedAt;
}

/// One arc with everything stored for it.
///
/// Only authoritative records are kept. Streaks, levels, Perfect Days,
/// consistency, Journey states and summaries are derived from these and are
/// recomputed after a restore, never stored in a backup.
final class BackupArc {
  const BackupArc({
    required this.session,
    required this.habits,
    this.revisions = const [],
    this.dayModes = const [],
    this.progress = const [],
    this.xp = const [],
    this.achievements = const [],
    this.reflections = const [],
    this.focus = const [],
  });

  final WinterArcSession session;

  /// Baseline habit configuration, as chosen in setup.
  final List<Habit> habits;

  /// Dated configuration changes.
  final List<HabitRevision> revisions;
  final List<BackupDayMode> dayModes;
  final List<BackupProgress> progress;

  /// The XP ledger. [XpAward.awardedAt] is the row's creation time.
  final List<XpAward> xp;

  /// Permanent unlocks.
  final List<AchievementUnlock> achievements;

  /// Private Journal entries. Never logged.
  final List<DailyReflection> reflections;

  /// Weekly Focus rows (format 5), chosen and cleared, by week. Empty for
  /// formats 1–4.
  final List<WeeklyFocus> focus;
}

/// The reminder settings: times, and Hydration Coach's active hours and
/// mode. Whether any reminder is on is deliberately not part of a backup:
/// after a restore the daily reminder, the evening reflection and
/// Hydration Coach are all off until the user turns them on again, so
/// restoring never starts notifications by surprise.
///
/// Formats 1 and 2 have no hydration settings; they read as the defaults.
final class BackupReminderTimes {
  const BackupReminderTimes({
    required this.daily,
    required this.reflection,
    this.hydrationWindow = HydrationWindow.defaults,
    this.hydrationMode = HydrationMode.balanced,
  });

  final ReminderTime daily;
  final ReminderTime reflection;
  final HydrationWindow hydrationWindow;
  final HydrationMode hydrationMode;
}

/// Focus Guard's configuration as a backup keeps it (format 3): the daily
/// budget and the selected apps' package names, in the user's order.
///
/// Never whether it is on, when it last nudged, or any app usage: after a
/// restore Focus Guard is off until the user turns it on again.
final class BackupFocusGuard {
  const BackupFocusGuard({
    required this.dailyBudgetMinutes,
    required this.selectedPackages,
  });

  final int dailyBudgetMinutes;
  final List<String> selectedPackages;
}

/// Everything a backup restores: every arc, and the reminder settings,
/// Focus Guard configuration and feedback settings if they were ever
/// saved.
final class BackupData {
  const BackupData({
    required this.arcs,
    this.reminders,
    this.focusGuard,
    this.feedback,
    this.includesFeedback = false,
  }) : assert(
         feedback == null || includesFeedback,
         'feedback settings come from a format that includes them',
       );

  static const empty = BackupData(arcs: []);

  /// Every arc, oldest first.
  final List<BackupArc> arcs;
  final BackupReminderTimes? reminders;
  final BackupFocusGuard? focusGuard;

  /// The feedback settings as stored (format 4), or null when they were
  /// never changed (the defaults). Only meaningful when [includesFeedback].
  final FeedbackPreferences? feedback;

  /// Whether this data states the feedback settings at all: true for the
  /// app's own snapshot and for a format-4 file, false for formats 1–3,
  /// which predate them. A restore replaces the device's feedback settings
  /// with [feedback] (null: back to the defaults) only when this is true;
  /// otherwise it keeps them.
  final bool includesFeedback;

  bool get isEmpty => arcs.isEmpty;
}

/// A whole backup: format metadata plus the data.
final class BackupDocument {
  const BackupDocument({
    required this.exportedAt,
    required this.appVersion,
    required this.data,
  });

  final DateTime exportedAt;

  /// Version of the app that exported it, for information only.
  final String appVersion;
  final BackupData data;
}

/// Counts shown before a restore. No reflection text, ever.
final class BackupSummary {
  const BackupSummary({
    required this.arcCount,
    required this.completedArcs,
    required this.unfinishedArc,
    required this.reflectionCount,
    required this.achievementCount,
  });

  factory BackupSummary.of(BackupData data) {
    WinterArcSession? unfinished;
    var completed = 0;
    var reflections = 0;
    var achievements = 0;
    for (final arc in data.arcs) {
      // An ended arc (format 4) is neither completed nor unfinished.
      final status = arc.session.status;
      if (status == WinterArcStatus.completed) {
        completed++;
      } else if (status.isUnfinished) {
        unfinished = arc.session;
      }
      reflections += arc.reflections.length;
      achievements += arc.achievements.length;
    }
    return BackupSummary(
      arcCount: data.arcs.length,
      completedArcs: completed,
      unfinishedArc: unfinished,
      reflectionCount: reflections,
      achievementCount: achievements,
    );
  }

  final int arcCount;

  /// Completed arcs only: an ended arc is not counted.
  final int completedArcs;

  /// The arc in setup or running, if any.
  final WinterArcSession? unfinishedArc;
  final int reflectionCount;
  final int achievementCount;

  bool get isEmpty => arcCount == 0;
}
