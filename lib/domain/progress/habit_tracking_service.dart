import '../../core/errors/app_failure.dart';
import '../../core/time/clock.dart';
import '../../core/time/local_date.dart';
import '../habit/habit.dart';
import '../habit/habit_config.dart';
import '../habit/habit_edit.dart';
import '../journey/journey_overview.dart';
import '../winter_arc/current_arc_service.dart';
import '../winter_arc/winter_arc_repository.dart';
import '../winter_arc/winter_arc_session.dart';
import 'arc_history.dart';
import 'commit_stage.dart';
import 'day_mode.dart';
import 'day_rules.dart';
import 'day_summary.dart';
import 'habit_progress_rules.dart';
import 'progress_repository.dart';

/// A habit with its configuration today and from the next challenge day.
final class HabitSetting {
  const HabitSetting({
    required this.habit,
    required this.config,
    required this.upcoming,
  });

  final Habit habit;

  /// In effect today. Fixed for the rest of the day.
  final HabitConfig config;

  /// In effect from the next challenge day, where edits land. Null on the
  /// arc's last day.
  final HabitConfig? upcoming;

  /// An edit is waiting to take effect tomorrow.
  bool get hasPendingChange => upcoming != null && upcoming != config;

  /// The configuration an edit starts from.
  HabitConfig get editable => upcoming ?? config;
}

/// Habit configuration for editing, as of [date] (today).
final class HabitSettings {
  const HabitSettings({
    required this.sessionId,
    required this.date,
    required this.habits,
    required this.editable,
    required this.configEditable,
    this.pausedToday = false,
    this.waitsForResume = false,
  });

  /// The arc these settings belong to.
  final int sessionId;
  final LocalDate date;
  final List<HabitSetting> habits;

  /// False when the arc is not running today or is complete.
  final bool editable;

  /// Goals and on/off can change (from tomorrow). False on the last day,
  /// when only names can still be edited.
  final bool configEditable;

  /// Today is a paused date of the running arc: habits are read-only until
  /// it is resumed (spec § 5.2 F6).
  final bool pausedToday;

  /// A pause is scheduled from tomorrow, so a goal or on/off change made
  /// today waits and applies on the day the arc resumes (F7a).
  final bool waitsForResume;
}

/// What a habit edit changed.
final class HabitEditOutcome {
  const HabitEditOutcome({required this.renamed, required this.configFrom});

  final bool renamed;

  /// The date the new configuration applies from, if it changed.
  final LocalDate? configFrom;
}

/// Use cases of a Winter Arc: tracking the current day, Minimum Day (and
/// returning to full targets), habit editing, and the derived history
/// (Today, Journey, summary). Writes need an active arc; a completed arc
/// stays readable.
///
/// Reads come in two kinds. [today], [journey], [history] and
/// [habitSettings] show the arc the home is on ([ArcResolution.home]).
/// [historyFor] and [journeyFor] show one arc by id, for history screens.
/// Writes only ever reach the active arc.
///
/// Every mutation goes through [ProgressRepository.commitDay]: the day's
/// state is read inside a transaction, [DayRules.settle] computes the exact
/// writes (progress, completion, XP), and they are applied atomically.
final class HabitTrackingService {
  HabitTrackingService({
    required WinterArcRepository sessions,
    required this._progress,
    required this._clock,
  }) : _arcs = CurrentArcService(sessions);

  final CurrentArcService _arcs;
  final ProgressRepository _progress;
  final Clock _clock;

  /// Builds the summary of today's progress for the home arc. A completed
  /// arc is read-only ([DaySummary.isTrackable] is false).
  Future<DaySummary> today() async => DaySummary.fromHistory(await history());

  /// Builds the Journey of the home arc (active, or just completed).
  Future<JourneyOverview> journey() async =>
      JourneyOverview.fromHistory(await history());

  /// The derived history of the home arc (active, or just completed).
  Future<ArcHistory> history() async => _historyOf(await _arcs.requireHome());

  /// The derived history of the started arc [sessionId].
  Future<ArcHistory> historyFor(int sessionId) async =>
      _historyOf(await _arcs.requireStarted(sessionId));

  /// The Journey of the started arc [sessionId].
  Future<JourneyOverview> journeyFor(int sessionId) async =>
      JourneyOverview.fromHistory(await historyFor(sessionId));

  Future<ArcHistory> _historyOf(WinterArcSession session) async => ArcHistory(
    session: session,
    records: await _progress.loadArc(session.id),
    today: _clock.today(),
  );

  /// Validates and applies [action] to [habitId] for [date].
  ///
  /// [date] is the day the user is looking at. If the calendar day has rolled
  /// over since, the action is rejected with [DomainRule.staleDay] rather than
  /// silently applied to a different day. [sessionId], when given, is the
  /// arc the user is looking at: if it is no longer the active arc the
  /// action is rejected (see [CurrentArcService.requireWritable]).
  ///
  /// [time] is the time to record with [HabitAction.setTime] on a
  /// clock-time habit (only today's record can change). Any action that
  /// doesn't suit the habit's type is rejected with
  /// [DomainRule.actionNotSupportedForHabitType].
  ///
  /// The arc and date checks run twice: before the commit, and again
  /// inside its transaction (ANDROID_WIDGET_SPEC H8), so an arc closed,
  /// restarted, restored or paused by another path in between, or a day
  /// that changed in between, refuses the action with nothing written.
  ///
  /// [renderVersion] is given only by the Quick Hydration widget's "+1":
  /// inside the transaction, [habitId]'s stored row for [date] must still
  /// have that value and that `updated_at` second (no row ⇔ `0` / `0`),
  /// or the action is refused with [DomainRule.staleRender] (H7). Today's
  /// own taps carry none and count every tap, as before. [stage] records
  /// how far the commit got (see [CommitStage]).
  Future<DayCommit<ProgressTransition>> perform({
    required String habitId,
    required HabitAction action,
    required LocalDate date,
    int? sessionId,
    NightTime? time,
    RenderVersion? renderVersion,
    CommitStage? stage,
  }) async {
    final session = await _trackableSession(date, sessionId: sessionId);
    final now = _clock.now();
    return _progress.commitDay(
      sessionId: session.id,
      date: date,
      stage: stage,
      guard: () async {
        await _stillTrackable(session.id, date);
        if (renderVersion != null) {
          await _checkRenderVersion(session.id, habitId, date, renderVersion);
        }
      },
      build: (day) {
        if (day.habits.habit(habitId) == null) {
          throw DomainFailure(DomainRule.habitNotFound, 'No habit "$habitId"');
        }
        final entry = day.record.entryFor(habitId);
        if (entry == null) {
          throw DomainFailure(
            DomainRule.habitDisabled,
            '"$habitId" is disabled',
          );
        }
        if ((action == HabitAction.setTime) != (time != null)) {
          throw DomainFailure(
            DomainRule.actionNotSupportedForHabitType,
            'A time goes with setTime only, not ${action.name}',
          );
        }
        final transition = HabitProgressRules.apply(
          habit: entry.habit,
          target: entry.target,
          current: entry.progress,
          action: action,
          now: now,
          time: time,
        );
        final change = DayChange(
          progress: [if (transition.changed) transition.after],
        );
        return (DayRules.settle(day, change, now: now), transition);
      },
    );
  }

  /// Switches [date] (which must be today) to a Minimum Day.
  ///
  /// Effective targets drop to each habit's minimum target. Progress is kept;
  /// habits whose progress already meets the minimum become complete and earn
  /// their XP. [returnToFullTargets] switches back while the day is today.
  /// Idempotent: the value is false if the day already was a Minimum Day.
  /// Rejected if the day is already a Perfect Day.
  Future<DayCommit<bool>> activateMinimumDay({
    required LocalDate date,
    int? sessionId,
  }) async {
    final session = await _trackableSession(date, sessionId: sessionId);
    final now = _clock.now();
    return _progress.commitDay(
      sessionId: session.id,
      date: date,
      guard: () => _stillTrackable(session.id, date),
      build: (day) {
        if (day.mode == DayMode.minimum) {
          return (DayRules.settle(day, const DayChange(), now: now), false);
        }
        if (day.record.isPerfect) {
          throw const DomainFailure(
            DomainRule.dayAlreadyPerfect,
            'Today is already a Perfect Day',
          );
        }
        const change = DayChange(mode: DayMode.minimum);
        return (DayRules.settle(day, change, now: now), true);
      },
    );
  }

  /// Switches [date] (which must be today) from a Minimum Day back to a
  /// normal day with full targets.
  ///
  /// Progress values are kept exactly; completion is re-evaluated against
  /// the full targets, so habit XP that is no longer earned is revoked and XP
  /// still earned stays. If every full target is already met the day becomes
  /// a Perfect Day and earns its bonus. Past dates can't be changed: a day
  /// that has rolled over is rejected with [DomainRule.staleDay].
  /// Idempotent: the value is false if the day already was a normal day.
  Future<DayCommit<bool>> returnToFullTargets({
    required LocalDate date,
    int? sessionId,
  }) async {
    final session = await _trackableSession(date, sessionId: sessionId);
    final now = _clock.now();
    return _progress.commitDay(
      sessionId: session.id,
      date: date,
      guard: () => _stillTrackable(session.id, date),
      build: (day) {
        if (day.mode != DayMode.minimum) {
          return (DayRules.settle(day, const DayChange(), now: now), false);
        }
        const change = DayChange(mode: DayMode.normal);
        return (DayRules.settle(day, change, now: now), true);
      },
    );
  }

  /// The home arc's habits with today's and the next day's configuration.
  Future<HabitSettings> habitSettings() async {
    final session = await _arcs.requireHome();
    final today = _clock.today();
    final next = _nextChallengeDay(session, today);
    final records = await _progress.loadArc(session.id);
    final editable =
        session.status == WinterArcStatus.active &&
        session.isParticipatingOn(today);
    return HabitSettings(
      sessionId: session.id,
      date: today,
      editable: editable,
      configEditable: editable && next != null,
      pausedToday:
          session.status == WinterArcStatus.active && session.isFrozenOn(today),
      waitsForResume: editable && next != null && session.isFrozenOn(next),
      habits: [
        for (final habit in records.habits.habits)
          HabitSetting(
            habit: habit,
            config: records.habits.configOn(habit, today),
            upcoming: next == null
                ? null
                : records.habits.configOn(habit, next),
          ),
      ],
    );
  }

  /// Applies [edit] to [habitId]. [date] must be today.
  ///
  /// * A new title applies immediately and everywhere (it is cosmetic).
  /// * Target, minimum target and enabled are stored as a revision effective
  ///   from the **next** challenge day. Today keeps the configuration it
  ///   started with, so an edit can never change today's completion, XP or
  ///   Perfect Day, and past days are never touched. A second edit on the
  ///   same day replaces that pending revision.
  /// * On the arc's last day there is no next day: configuration changes are
  ///   rejected with [DomainRule.noNextChallengeDay]; renaming still works.
  Future<DayCommit<HabitEditOutcome>> editHabit({
    required String habitId,
    required HabitEdit edit,
    required LocalDate date,
    int? sessionId,
  }) async {
    final session = await _trackableSession(date, sessionId: sessionId);
    final next = _nextChallengeDay(session, date);
    final now = _clock.now();
    return _progress.commitDay(
      sessionId: session.id,
      date: date,
      guard: () => _stillTrackable(session.id, date),
      build: (day) {
        final habits = day.habits;
        final habit = habits.habit(habitId);
        if (habit == null) {
          throw DomainFailure(DomainRule.habitNotFound, 'No habit "$habitId"');
        }
        // Edits build on the configuration that will apply next, including
        // an edit already made today.
        final configDate = next ?? date;
        final current = habits.configOn(habit, configDate);
        final edited = HabitEditRules.apply(
          habit: habit,
          current: current,
          edit: edit,
          otherEnabledCount: habits.habits
              .where(
                (h) =>
                    h.id != habitId && habits.configOn(h, configDate).enabled,
              )
              .length,
        );
        final configChanged = edited.config != current;
        if (configChanged && next == null) {
          throw const DomainFailure(
            DomainRule.noNextChallengeDay,
            'No challenge day left for a configuration change',
          );
        }
        final change = DayChange(
          revision: configChanged
              ? HabitRevision(
                  habitId: habitId,
                  effectiveFrom: next!,
                  config: edited.config,
                  createdAt: now,
                )
              : null,
          rename: edited.title == null
              ? null
              : HabitRename(habitId, edited.title!),
        );
        return (
          DayRules.settle(day, change, now: now),
          HabitEditOutcome(
            renamed: edited.title != null,
            configFrom: configChanged ? next : null,
          ),
        );
      },
    );
  }

  /// The date a configuration change made on [date] takes effect from: the
  /// next calendar date, provided a challenge day is still to come on or
  /// after it; null on the arc's last day, and on a paused date (habits
  /// are read-only while paused).
  ///
  /// Without a freeze this is exactly "tomorrow, if tomorrow is a day of
  /// the arc". With a freeze scheduled for tomorrow it is still tomorrow:
  /// the revision waits on that paused date and applies from the first
  /// challenge day after it (addendum AD6, `HabitHistory.configOn`).
  LocalDate? _nextChallengeDay(WinterArcSession session, LocalDate date) {
    if (session.isFrozenOn(date)) return null;
    final next = date.addDays(1);
    return session.hasChallengeDayOnOrAfter(next) ? next : null;
  }

  /// H8: [_trackableSession]'s checks again, run by [ProgressRepository.commitDay]
  /// inside its transaction, so they see the state the commit builds on:
  /// arc [sessionId] is still the active arc, [date] is still the clock's
  /// local date (read now, before any write) and a participating date.
  /// Throws the same [DomainFailure]s; nothing has been written when it
  /// does.
  Future<void> _stillTrackable(int sessionId, LocalDate date) async {
    await _trackableSession(date, sessionId: sessionId);
  }

  /// H7, inside the transaction: [habitId]'s stored row for [date] must
  /// still have [expected]'s value and `updated_at` second. No row reads
  /// as `0` / `0`. A staleness check only, never a command identity.
  Future<void> _checkRenderVersion(
    int sessionId,
    String habitId,
    LocalDate date,
    RenderVersion expected,
  ) async {
    final rows = await _progress.progressOn(sessionId, date);
    final row = rows.where((p) => p.habitId == habitId).firstOrNull;
    final updatedAt = row == null
        ? null
        : await _progress.progressUpdatedAt(sessionId, habitId, date);
    final stored = RenderVersion(
      value: row?.currentValue ?? 0,
      stamp: updatedAt == null ? 0 : updatedAt.millisecondsSinceEpoch ~/ 1000,
    );
    if (stored != expected) {
      throw const DomainFailure(
        DomainRule.staleRender,
        'The stored value changed after the render',
      );
    }
  }

  /// The active session, provided [date] is today and one of its
  /// participating days.
  Future<WinterArcSession> _trackableSession(
    LocalDate date, {
    int? sessionId,
  }) async {
    final session = await _arcs.requireWritable(sessionId: sessionId);
    if (date != _clock.today()) {
      throw const DomainFailure(
        DomainRule.staleDay,
        'The day changed; refresh before tracking',
      );
    }
    if (!session.isParticipatingOn(date)) {
      throw const DomainFailure(
        DomainRule.arcNotRunningToday,
        'Winter Arc is not running today',
      );
    }
    return session;
  }
}
