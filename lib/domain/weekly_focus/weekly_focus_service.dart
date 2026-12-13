import '../../core/time/clock.dart';
import '../../core/time/local_date.dart';
import '../../core/utils/serial_queue.dart';
import 'weekly_focus.dart';
import 'weekly_focus_repository.dart';

/// Weekly Focus without UI (Phase 13F, WEEKLY_FOCUS_SPEC): choose, replace
/// and clear the focus of the current Arc week, and read an Arc's focus.
///
/// Every write is one `WeeklyFocusRepository.change` transaction: the
/// stored Arc and its evidence are re-read inside it, the clock is read
/// once, inside it and after the evidence, and the pure [WeeklyFocusRules]
/// decide from that reading; at most one `weekly_focus` row is written. A refusal or a storage error writes
/// nothing. No XP, progress, day mode, reflection, unlock, goal, pause or
/// reminder is ever touched (WF-2), and a focus is never activity (WF-6).
///
/// Each write takes the Arc the user was looking at ([sessionId]) and the
/// week the screen showed, so a screen left open over the end of a week
/// is refused rather than applied to a week the user wasn't shown.
///
/// Writes run one at a time ([SerialQueue]); a repeated request finds its
/// own result already stored and changes nothing. Reading never writes
/// (WF-A6).
final class WeeklyFocusService {
  WeeklyFocusService({required this._focus, required this._clock});

  final WeeklyFocusRepository _focus;
  final Clock _clock;
  final _queue = SerialQueue();

  /// Every focus row of Arc [sessionId], chosen and cleared, by week.
  /// Read-only.
  Future<List<WeeklyFocus>> focusOf(int sessionId) => _focus.focusOf(sessionId);

  /// The habit in focus in [week] of Arc [sessionId], or null when the
  /// week has no focus or a cleared one. Read-only.
  Future<String?> habitInFocus(int sessionId, int week) async {
    for (final row in await _focus.focusOf(sessionId)) {
      if (row.week == week) return row.habitId;
    }
    return null;
  }

  /// Chooses (or replaces with) habit [habitId] as the focus of
  /// [shownWeek], which must be today's week. See [WeeklyFocusRules.decide]
  /// for the refusals.
  Future<WeeklyFocusChange> choose({
    required int sessionId,
    required int shownWeek,
    required String habitId,
  }) => _write(sessionId, shownWeek, habitId);

  /// Clears the focus of [shownWeek], which must be today's week. Keeps a
  /// cleared row as evidence (WF-8); a week without a focus is unchanged.
  Future<WeeklyFocusChange> clear({
    required int sessionId,
    required int shownWeek,
  }) => _write(sessionId, shownWeek, null);

  Future<WeeklyFocusChange> _write(
    int sessionId,
    int shownWeek,
    String? habitId,
  ) => _queue.run(
    () => _focus.change(sessionId, (facts) {
      // The one clock read of this write, taken inside the transaction
      // after the evidence was read (independent review F1): a request that
      // waited behind another transaction, across midnight, a week boundary
      // or a clock change, is judged by the time at which it runs. Today
      // and `changedAt` both come from this reading.
      final now = _clock.now();
      return WeeklyFocusRules.decide(
        facts,
        shownWeek: shownWeek,
        habitId: habitId,
        today: LocalDate.fromDateTime(now),
        now: now,
      );
    }),
  );
}
