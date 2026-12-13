import 'package:drift/drift.dart';

import '../core/database/app_database.dart';
import '../domain/achievement/achievement.dart';
import '../domain/backup/backup_document.dart';
import '../domain/backup/backup_store.dart';
import '../domain/backup/backup_validator.dart';
import '../domain/feedback/feedback_preferences.dart';
import '../domain/focus_guard/focus_guard_settings.dart';
import '../domain/habit/habit_config.dart';
import '../domain/progress/daily_habit_progress.dart';
import '../domain/reflection/daily_reflection.dart';
import '../domain/reminder/reminder_preferences.dart';
import '../domain/winter_arc/winter_arc_session.dart';
import '../domain/xp/xp.dart';
import 'drift_weekly_focus_repository.dart' show weeklyFocusFromRow;
import 'drift_winter_arc_repository.dart' show freezeFromRow;
import 'habit_mapping.dart';
import 'persistence_guard.dart';

/// [BackupStore] over the app's database.
///
/// Both operations touch reflections, so failures go through
/// [guardPrivatePersistence]: a database error can quote bound values, and
/// those must never reach an error report.
final class DriftBackupStore implements BackupStore {
  const DriftBackupStore(this._db);

  final AppDatabase _db;

  static const _reminderId = 1;
  static const _focusGuardId = 1;
  static const _feedbackId = 1;

  @override
  Future<BackupData> read() => guardPrivatePersistence(
    'read backup snapshot',
    () => _db.transaction(() async {
      final sessions = await (_db.select(
        _db.winterArcSessions,
      )..orderBy([(s) => OrderingTerm.asc(s.id)])).get();
      final freezes = _bySession(
        await (_db.select(
          _db.arcFreezes,
        )..orderBy([(f) => OrderingTerm.asc(f.frozenFrom)])).get(),
        (r) => r.sessionId,
      );
      final habits = _bySession(
        await (_db.select(_db.habits)..orderBy([
              (h) => OrderingTerm.asc(h.sortOrder),
              (h) => OrderingTerm.asc(h.id),
            ]))
            .get(),
        (r) => r.sessionId,
      );
      final revisions = _bySession(
        await (_db.select(_db.habitRevisions)..orderBy([
              (r) => OrderingTerm.asc(r.habitId),
              (r) => OrderingTerm.asc(r.effectiveFrom),
            ]))
            .get(),
        (r) => r.sessionId,
      );
      final modes = _bySession(
        await (_db.select(
          _db.dayModes,
        )..orderBy([(m) => OrderingTerm.asc(m.date)])).get(),
        (r) => r.sessionId,
      );
      final progress = _bySession(
        await (_db.select(_db.dailyHabitProgressEntries)..orderBy([
              (p) => OrderingTerm.asc(p.date),
              (p) => OrderingTerm.asc(p.habitId),
            ]))
            .get(),
        (r) => r.sessionId,
      );
      final xp = _bySession(
        await (_db.select(_db.xpTransactions)..orderBy([
              (x) => OrderingTerm.asc(x.date),
              (x) => OrderingTerm.asc(x.sourceKey),
            ]))
            .get(),
        (r) => r.sessionId,
      );
      final unlocks = _bySession(
        await (_db.select(_db.achievementUnlocks)..orderBy([
              (a) => OrderingTerm.asc(a.unlockedOn),
              (a) => OrderingTerm.asc(a.achievementKey),
            ]))
            .get(),
        (r) => r.sessionId,
      );
      final reflections = _bySession(
        await (_db.select(
          _db.dailyReflections,
        )..orderBy([(r) => OrderingTerm.asc(r.date)])).get(),
        (r) => r.sessionId,
      );
      final focus = _bySession(
        await (_db.select(
          _db.weeklyFocuses,
        )..orderBy([(f) => OrderingTerm.asc(f.weekNumber)])).get(),
        (r) => r.sessionId,
      );
      final reminders = await (_db.select(
        _db.reminderPrefs,
      )..where((r) => r.id.equals(_reminderId))).getSingleOrNull();
      final focusGuard = await (_db.select(
        _db.focusGuardPrefs,
      )..where((f) => f.id.equals(_focusGuardId))).getSingleOrNull();
      final selectedApps = await (_db.select(
        _db.focusGuardSelectedApps,
      )..orderBy([(a) => OrderingTerm.asc(a.sortOrder)])).get();
      final feedback = await (_db.select(
        _db.feedbackPrefs,
      )..where((f) => f.id.equals(_feedbackId))).getSingleOrNull();

      return BackupData(
        arcs: [
          for (final s in sessions)
            BackupArc(
              session: WinterArcSession(
                id: s.id,
                kind: s.arcKind,
                participationStartDate: s.participationStartDate,
                startDate: s.startDate,
                endDate: s.endDate,
                status: s.status,
                createdAt: s.createdAt,
                startedAt: s.startedAt,
                freezes: [
                  for (final f in freezes[s.id] ?? <ArcFreezeRow>[])
                    freezeFromRow(f),
                ],
                closedOn: s.closedOn,
              ),
              habits: [for (final h in habits[s.id] ?? []) habitFromRow(h)],
              revisions: [
                for (final r in revisions[s.id] ?? <HabitRevisionRow>[])
                  HabitRevision(
                    habitId: r.habitId,
                    effectiveFrom: r.effectiveFrom,
                    config: HabitConfig(
                      target: r.target,
                      minimumTarget: r.minimumTarget,
                      enabled: r.enabled,
                    ),
                    createdAt: r.createdAt,
                  ),
              ],
              dayModes: [
                for (final m in modes[s.id] ?? <DayModeRow>[])
                  BackupDayMode(
                    date: m.date,
                    mode: m.mode,
                    changedAt: m.changedAt,
                  ),
              ],
              progress: [
                for (final p in progress[s.id] ?? <HabitProgressRow>[])
                  BackupProgress(
                    progress: DailyHabitProgress(
                      habitId: p.habitId,
                      date: p.date,
                      currentValue: p.currentValue,
                      completed: p.completed,
                      completedAt: p.completedAt,
                    ),
                    updatedAt: p.updatedAt,
                  ),
              ],
              xp: [
                for (final x in xp[s.id] ?? <XpTransactionRow>[])
                  XpAward(
                    sourceKey: x.sourceKey,
                    reason: x.reason,
                    amount: x.amount,
                    habitId: x.habitId,
                    date: x.date,
                    awardedAt: x.createdAt,
                  ),
              ],
              achievements: [
                for (final a in unlocks[s.id] ?? <AchievementUnlockRow>[])
                  // A key this version doesn't know can't be restored by
                  // format 1, so it isn't exported (the app ignores it too).
                  if (AchievementKey.fromId(a.achievementKey) case final key?)
                    AchievementUnlock(
                      key: key,
                      unlockedOn: a.unlockedOn,
                      unlockedAt: a.unlockedAt,
                    ),
              ],
              reflections: [
                for (final r in reflections[s.id] ?? <ReflectionRow>[])
                  DailyReflection(
                    sessionId: r.sessionId,
                    date: r.date,
                    mood: Mood.fromKey(r.mood),
                    win: r.win,
                    improvement: r.improvement,
                    createdAt: r.createdAt,
                    updatedAt: r.updatedAt,
                  ),
              ],
              focus: [
                for (final f in focus[s.id] ?? <WeeklyFocusRow>[])
                  weeklyFocusFromRow(f),
              ],
            ),
        ],
        reminders: reminders == null
            ? null
            : BackupReminderTimes(
                daily: ReminderTime(reminders.dailyHour, reminders.dailyMinute),
                reflection: ReminderTime(
                  reminders.reflectionHour,
                  reminders.reflectionMinute,
                ),
                // The table's CHECK only admits valid windows.
                hydrationWindow: HydrationWindow(
                  ReminderTime(
                    reminders.hydrationStartHour,
                    reminders.hydrationStartMinute,
                  ),
                  ReminderTime(
                    reminders.hydrationEndHour,
                    reminders.hydrationEndMinute,
                  ),
                ),
                hydrationMode: reminders.hydrationMode,
              ),
        // Configuration only: never the enabled state or the last nudge.
        focusGuard: focusGuard == null && selectedApps.isEmpty
            ? null
            : BackupFocusGuard(
                dailyBudgetMinutes:
                    focusGuard?.dailyBudgetMinutes ??
                    FocusGuardRules.defaultDailyBudgetMinutes,
                selectedPackages: [
                  for (final app in selectedApps) app.packageName,
                ],
              ),
        // No row means the settings were never changed: the defaults.
        includesFeedback: true,
        feedback: feedback == null
            ? null
            : FeedbackPreferences(
                soundsEnabled: feedback.soundsEnabled,
                soundTheme: feedback.soundTheme,
              ),
      );
    }),
  );

  @override
  Future<void> replaceAll(ValidatedBackup backup) => guardPrivatePersistence(
    'restore backup',
    () => _db.transaction(() async {
      final data = backup.data;
      final offset = await _idOffset();

      // Children first, so the order is safe even without cascades. Every
      // restore replaces Weekly Focus too: a format 1–4 backup leaves none.
      await _db.delete(_db.weeklyFocuses).go();
      await _db.delete(_db.arcFreezes).go();
      await _db.delete(_db.dailyReflections).go();
      await _db.delete(_db.achievementUnlocks).go();
      await _db.delete(_db.xpTransactions).go();
      await _db.delete(_db.dayModes).go();
      await _db.delete(_db.dailyHabitProgressEntries).go();
      await _db.delete(_db.habitRevisions).go();
      await _db.delete(_db.habits).go();
      await _db.delete(_db.winterArcSessions).go();
      await _db.delete(_db.reminderPrefs).go();
      await _db.delete(_db.focusGuardSelectedApps).go();
      await _db.delete(_db.focusGuardPrefs).go();
      // Formats 1–3 predate the feedback settings: the device keeps its
      // own. A format-4 backup restores them as stored (no row: defaults).
      if (data.includesFeedback) await _db.delete(_db.feedbackPrefs).go();

      await _db.batch((batch) {
        for (final arc in data.arcs) {
          final s = arc.session;
          final id = s.id + offset;
          batch
            ..insert(
              _db.winterArcSessions,
              WinterArcSessionsCompanion.insert(
                id: Value(id),
                arcKind: Value(s.kind),
                startDate: s.startDate,
                endDate: s.endDate,
                status: s.status,
                createdAt: s.createdAt,
                startedAt: Value(s.startedAt),
                participationStartDate: Value(s.participationStartDate),
                closedOn: Value(s.closedOn),
              ),
            )
            ..insertAll(_db.arcFreezes, [
              for (final f in s.freezes)
                ArcFreezesCompanion.insert(
                  sessionId: id,
                  frozenFrom: f.frozenFrom,
                  resumedOn: Value(f.resumedOn),
                  requestedAt: f.requestedAt,
                  resumedAt: Value(f.resumedAt),
                ),
            ])
            ..insertAll(_db.habits, [
              for (final h in arc.habits) habitToCompanion(id, h),
            ])
            ..insertAll(_db.habitRevisions, [
              for (final r in arc.revisions)
                HabitRevisionsCompanion.insert(
                  sessionId: id,
                  habitId: r.habitId,
                  effectiveFrom: r.effectiveFrom,
                  target: r.config.target,
                  minimumTarget: r.config.minimumTarget,
                  enabled: r.config.enabled,
                  createdAt: r.createdAt,
                ),
            ])
            ..insertAll(_db.dayModes, [
              for (final m in arc.dayModes)
                DayModesCompanion.insert(
                  sessionId: id,
                  date: m.date,
                  mode: m.mode,
                  changedAt: m.changedAt,
                ),
            ])
            ..insertAll(_db.dailyHabitProgressEntries, [
              for (final row in arc.progress)
                DailyHabitProgressEntriesCompanion.insert(
                  sessionId: id,
                  habitId: row.progress.habitId,
                  date: row.progress.date,
                  currentValue: row.progress.currentValue,
                  completed: row.progress.completed,
                  completedAt: Value(row.progress.completedAt),
                  updatedAt: row.updatedAt,
                ),
            ])
            ..insertAll(_db.xpTransactions, [
              for (final x in arc.xp)
                XpTransactionsCompanion.insert(
                  sessionId: id,
                  sourceKey: x.sourceKey,
                  reason: x.reason,
                  amount: x.amount,
                  habitId: Value(x.habitId),
                  date: x.date,
                  createdAt: x.awardedAt,
                ),
            ])
            ..insertAll(_db.achievementUnlocks, [
              for (final a in arc.achievements)
                AchievementUnlocksCompanion.insert(
                  sessionId: id,
                  achievementKey: a.key.id,
                  unlockedOn: a.unlockedOn,
                  unlockedAt: a.unlockedAt,
                ),
            ])
            ..insertAll(_db.dailyReflections, [
              for (final r in arc.reflections)
                DailyReflectionsCompanion.insert(
                  sessionId: id,
                  date: r.date,
                  mood: Value(r.mood?.key),
                  win: Value(r.win),
                  improvement: Value(r.improvement),
                  createdAt: r.createdAt,
                  updatedAt: r.updatedAt,
                ),
            ])
            ..insertAll(_db.weeklyFocuses, [
              for (final f in arc.focus)
                WeeklyFocusesCompanion.insert(
                  sessionId: id,
                  weekNumber: f.week,
                  habitId: Value(f.habitId),
                  changedAt: f.changedAt,
                ),
            ]);
        }
        if (data.reminders case final times?) {
          // Settings only: the daily reminder, the evening reflection and
          // Hydration Coach all stay off until the user turns them on
          // again.
          final window = times.hydrationWindow;
          batch.insert(
            _db.reminderPrefs,
            ReminderPrefsCompanion.insert(
              id: const Value(_reminderId),
              dailyEnabled: false,
              dailyHour: times.daily.hour,
              dailyMinute: times.daily.minute,
              reflectionEnabled: false,
              reflectionHour: times.reflection.hour,
              reflectionMinute: times.reflection.minute,
              updatedAt: backup.document.exportedAt,
              hydrationEnabled: const Value(false),
              hydrationStartHour: Value(window.start.hour),
              hydrationStartMinute: Value(window.start.minute),
              hydrationEndHour: Value(window.end.hour),
              hydrationEndMinute: Value(window.end.minute),
              hydrationMode: Value(times.hydrationMode),
            ),
          );
        }
        if (data.focusGuard case final focusGuard?) {
          // Budget and apps only: Focus Guard stays off, with no nudge on
          // record, until the user turns it on again.
          batch
            ..insert(
              _db.focusGuardPrefs,
              FocusGuardPrefsCompanion.insert(
                id: const Value(_focusGuardId),
                enabled: false,
                dailyBudgetMinutes: focusGuard.dailyBudgetMinutes,
                lastNudgedOn: const Value(null),
                updatedAt: backup.document.exportedAt,
              ),
            )
            ..insertAll(_db.focusGuardSelectedApps, [
              for (final (i, packageName)
                  in focusGuard.selectedPackages.indexed)
                FocusGuardSelectedAppsCompanion.insert(
                  packageName: packageName,
                  sortOrder: i,
                  selectedAt: backup.document.exportedAt,
                ),
            ]);
        }
        if (data.feedback case final feedback? when data.includesFeedback) {
          // A setting only: a restore never plays a sound.
          batch.insert(
            _db.feedbackPrefs,
            FeedbackPrefsCompanion.insert(
              id: const Value(_feedbackId),
              soundsEnabled: feedback.soundsEnabled,
              soundTheme: feedback.soundTheme,
              updatedAt: backup.document.exportedAt,
            ),
          );
        }
      });

      await _verify(data);
    }),
  );

  /// How far restored arc ids are shifted: past every id this database has
  /// ever used (0 for a database that never had an arc, so a restore into
  /// a fresh install keeps the backup's ids).
  ///
  /// A backup's arc ids only link its own records. Never reusing an id
  /// means nothing still holding an old id (a screen, a reconcile in
  /// flight, a stale route) can read or write a restored arc by mistake: it
  /// finds no arc instead. The order of arcs (newest = highest id) is kept.
  Future<int> _idOffset() async {
    final seq = await _db
        .customSelect(
          'SELECT COALESCE(MAX(seq), 0) AS s FROM sqlite_sequence '
          "WHERE name = 'winter_arc_sessions'",
        )
        .getSingle();
    final max = await _db
        .customSelect(
          'SELECT COALESCE(MAX(id), 0) AS m FROM winter_arc_sessions',
        )
        .getSingle();
    final used = seq.read<int>('s');
    final highest = max.read<int>('m');
    return used > highest ? used : highest;
  }

  /// Checks the restored state inside the transaction; throwing rolls the
  /// whole restore back.
  Future<void> _verify(BackupData data) async {
    int total(int Function(BackupArc) count) =>
        data.arcs.fold(0, (sum, arc) => sum + count(arc));
    final expected = <TableInfo, int>{
      _db.winterArcSessions: data.arcs.length,
      _db.arcFreezes: total((a) => a.session.freezes.length),
      _db.habits: total((a) => a.habits.length),
      _db.habitRevisions: total((a) => a.revisions.length),
      _db.dayModes: total((a) => a.dayModes.length),
      _db.dailyHabitProgressEntries: total((a) => a.progress.length),
      _db.xpTransactions: total((a) => a.xp.length),
      _db.achievementUnlocks: total((a) => a.achievements.length),
      _db.dailyReflections: total((a) => a.reflections.length),
      _db.weeklyFocuses: total((a) => a.focus.length),
      _db.reminderPrefs: data.reminders == null ? 0 : 1,
      _db.focusGuardPrefs: data.focusGuard == null ? 0 : 1,
      _db.focusGuardSelectedApps: data.focusGuard?.selectedPackages.length ?? 0,
      if (data.includesFeedback)
        _db.feedbackPrefs: data.feedback == null ? 0 : 1,
    };
    for (final MapEntry(key: table, value: count) in expected.entries) {
      final stored = await _db
          .customSelect('SELECT COUNT(*) AS c FROM ${table.actualTableName}')
          .getSingle();
      if (stored.read<int>('c') != count) {
        throw StateError('Restore count mismatch in ${table.actualTableName}');
      }
    }
    final open =
        await (_db.select(_db.winterArcSessions)..where(
              (s) => s.status.isIn([
                WinterArcStatus.setup.name,
                WinterArcStatus.active.name,
              ]),
            ))
            .get();
    if (open.length > 1) throw StateError('More than one unfinished arc');
    final dangling = await _db.customSelect('PRAGMA foreign_key_check').get();
    if (dangling.isNotEmpty) throw StateError('Restore left broken references');
  }

  static Map<int, List<R>> _bySession<R>(
    List<R> rows,
    int Function(R) sessionOf,
  ) {
    final map = <int, List<R>>{};
    for (final row in rows) {
      (map[sessionOf(row)] ??= []).add(row);
    }
    return map;
  }
}
