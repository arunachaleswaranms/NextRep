import 'dart:convert';

import '../../core/time/clock.dart';
import '../../core/time/local_date.dart';
import '../../shared/formatting/arc_labels.dart';
import '../../domain/progress/arc_history.dart';
import '../../domain/progress/day_mode.dart';
import '../../domain/progress/progress_repository.dart';
import '../../domain/reminder/hydration_planner.dart';
import '../../domain/winter_arc/arc_pause.dart';
import '../../domain/winter_arc/current_arc_service.dart';
import '../../domain/winter_arc/winter_arc_repository.dart';
import '../../domain/winter_arc/winter_arc_session.dart';

/// The Arc Progress widget's snapshot, format 1 (ANDROID_WIDGET_SPEC § 5).
///
/// Dart computes everything the widget shows; the Android side only stores
/// the file (through its coordinator) and picks the entry whose date is the
/// device's local date. Nothing here is a new rule: every value comes from
/// the read models Today uses ([CurrentArcService.resolve],
/// [WinterArcSession.positionOn], [dayTitle], [ArcHistory.recordOn] (that
/// is, [DayRules.recordFor]), [HydrationDay.of] and the stored Water row's
/// `updated_at`).
///
/// The snapshot is a pure function of the stored data and [generatedOn]
/// ([ArcWidgetSnapshot.build]); [ArcWidgetSnapshotService] reads storage
/// and the clock once and calls it.
///
/// Contract (validated again on the Android side, which treats anything
/// else as unavailable):
///
/// * `format` 1; `generatedOn` the generation date (`YYYY-MM-DD`).
/// * `home`: the router's home resolution (`AppRoutes.home`): `setup`
///   (an arc in setup), `active`, `completed` or `ended` (the latest
///   finished arc), or `none`.
/// * `sessionId`: the home arc's id; null for `none` and `setup`.
/// * `renderToken`: always null here. A token exists only with the
///   interactive Quick Hydration widget (Phase 13E3), which generates it in
///   the native coordinator, never in Dart.
/// * `days`: empty for `none` and `setup` (there are no Arc dates); else
///   exactly [horizonDays] entries, [generatedOn] first, one per
///   consecutive date. Later entries are display-only and come from data
///   already stored (pauses, goal revisions); they never assume a run of
///   challenge days.
/// * Per day: `state` mirrors [ArcDayPosition]; `title` is [dayTitle];
///   `dayNumber` the day the title names (0 before the start, the total
///   once finished). The counts (`habitsDone`, `habitsTotal`,
///   `minimumDay`, `perfect`) and `water` are set only on a challenge
///   date the active arc participates in, and null on every other date
///   (paused, before joining, after the end, any date of a finished arc).
///   `water` is also null when the built-in Water habit (id `water`,
///   never a title) is absent or off that date. `water.stamp` is set on
///   the generation date only: the stored row's `updated_at` in Unix
///   seconds, or 0 with no row; null on later dates.
final class ArcWidgetSnapshot {
  const ArcWidgetSnapshot._();

  static const format = 1;

  /// The generation date and the next six dates (spec § 5.2, G9a).
  static const horizonDays = 7;

  /// The serialized size limit the Android side enforces (spec § 5.2).
  static const maxBytes = 8 * 1024;

  /// The snapshot for [resolution] as of [generatedOn]. [records] are the
  /// home arc's stored records (required when it has one) and
  /// [waterUpdatedAt] the `updated_at` of its Water row on [generatedOn],
  /// if that row exists.
  static Map<String, Object?> build({
    required ArcResolution resolution,
    required LocalDate generatedOn,
    ArcRecords? records,
    DateTime? waterUpdatedAt,
  }) {
    final home = homeOf(resolution);
    final session = switch (home) {
      'active' || 'completed' || 'ended' => resolution.home,
      _ => null,
    };
    final days = <Map<String, Object?>>[];
    if (session != null) {
      if (records == null) {
        throw ArgumentError.notNull('records');
      }
      final history = ArcHistory(
        session: session,
        records: records,
        today: generatedOn,
      );
      for (var offset = 0; offset < horizonDays; offset++) {
        days.add(
          _day(
            history,
            generatedOn.addDays(offset),
            stamp: offset == 0
                ? (waterUpdatedAt == null
                      ? 0
                      : waterUpdatedAt.millisecondsSinceEpoch ~/ 1000)
                : null,
          ),
        );
      }
    }
    return {
      'format': format,
      'generatedOn': generatedOn.toIsoString(),
      'sessionId': session?.id,
      'home': home,
      'renderToken': null,
      'days': days,
    };
  }

  /// The router's home resolution (`AppRoutes.home`), as a snapshot word.
  static String homeOf(ArcResolution resolution) {
    if (resolution.setup != null) return 'setup';
    if (resolution.active != null) return 'active';
    return switch (resolution.latestCompleted?.status) {
      WinterArcStatus.ended => 'ended',
      WinterArcStatus.completed => 'completed',
      _ => 'none',
    };
  }

  static Map<String, Object?> _day(
    ArcHistory history,
    LocalDate date, {
    required int? stamp,
  }) {
    final session = history.session;
    final position = session.positionOn(date);
    final (state, dayNumber) = switch (position) {
      ArcNotStarted() => ('notStarted', 0),
      ArcInProgress(:final dayNumber) => ('inProgress', dayNumber),
      ArcPaused(:final lastDayNumber) => ('paused', lastDayNumber),
      ArcFinished(:final totalDays) => ('finished', totalDays),
      ArcEnded(:final lastDayNumber) => ('ended', lastDayNumber),
    };
    final active = session.status == WinterArcStatus.active;
    // Counts only where Today would offer tracking: a challenge date the
    // active arc participates in (`DaySummary.isTrackable`).
    final counted =
        active && position is ArcInProgress && session.isParticipatingOn(date);
    final record = counted ? history.recordOn(date) : null;
    final water = counted
        ? HydrationDay.of(
            arc: session,
            records: history.records,
            date: date,
          ).water
        : null;
    // Today's "Pause starts tomorrow": a pause scheduled to start on the
    // next date, while this date is still a challenge day.
    final pauseScheduled =
        counted &&
        session.scheduledPauseOn(date)?.frozenFrom == date.addDays(1);
    return {
      'date': date.toIsoString(),
      'state': state,
      'title': dayTitle(position),
      'dayNumber': dayNumber,
      'totalDays': position.totalDays,
      'habitsDone': record?.completion.completed,
      'habitsTotal': record?.completion.total,
      'minimumDay': record == null ? null : record.mode == DayMode.minimum,
      'perfect': record?.isPerfect,
      'pauseScheduled': pauseScheduled,
      'water': water == null
          ? null
          : {
              'value': water.progress.currentValue,
              'target': water.target,
              'unit': water.habit.unit ?? 'glasses',
              'reached': water.progress.completed,
              'stamp': stamp,
            },
    };
  }

  /// [snapshot] as compact JSON, refused when its UTF-8 form is above
  /// [maxBytes].
  static String encode(Map<String, Object?> snapshot) {
    final json = jsonEncode(snapshot);
    final size = utf8.encode(json).length;
    if (size > maxBytes) {
      throw StateError('Widget snapshot is $size bytes (limit $maxBytes)');
    }
    return json;
  }
}

/// Builds the snapshot from storage, as of the clock's local date. Read
/// only: it never closes out an arc or writes anything (the close-out
/// check runs elsewhere and triggers its own publication).
/// Runs a snapshot's reads as one unit (see [ArcWidgetSnapshotService]).
typedef ArcWidgetReads = Future<Map<String, Object?>> Function(
  Future<Map<String, Object?>> Function() reads,
);

Future<Map<String, Object?>> _separately(
  Future<Map<String, Object?>> Function() reads,
) => reads();

final class ArcWidgetSnapshotService {
  /// [together] runs the reads of one [build] as one database transaction
  /// (the app passes `AppDatabase.transaction`). Drift runs transactions on
  /// its one connection one at a time, so no write (a habit, Water, a
  /// restore) can commit between them: the session resolution, the
  /// records and Water's `updated_at` are all from the same state, and
  /// Water's value and its stamp always belong together (13E2 review, § 7).
  /// The repositories' own transactions nest inside it as savepoints. It
  /// writes nothing.
  ArcWidgetSnapshotService({
    required WinterArcRepository sessions,
    required this._progress,
    required this._clock,
    this._together = _separately,
  }) : _arcs = CurrentArcService(sessions);

  final CurrentArcService _arcs;
  final ProgressRepository _progress;
  final Clock _clock;
  final ArcWidgetReads _together;

  /// The snapshot for today ([Clock.today], read once).
  Future<Map<String, Object?>> build() {
    final today = _clock.today();
    return _together(() async {
      final resolution = await _arcs.resolve();
      final home = switch (ArcWidgetSnapshot.homeOf(resolution)) {
        'active' || 'completed' || 'ended' => resolution.home,
        _ => null,
      };
      return ArcWidgetSnapshot.build(
        resolution: resolution,
        generatedOn: today,
        records: home == null ? null : await _progress.loadArc(home.id),
        waterUpdatedAt: home == null
            ? null
            : await _progress.progressUpdatedAt(
                home.id,
                builtInWaterHabitId,
                today,
              ),
      );
    });
  }
}
