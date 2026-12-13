import 'weekly_focus.dart';

/// Stores Weekly Focus (schema v8, `weekly_focus`).
///
/// Implementations throw `PersistenceFailure` on storage errors and
/// `DomainFailure(DomainRule.sessionNotFound)` for an unknown Arc.
abstract interface class WeeklyFocusRepository {
  /// Every focus row of Arc [sessionId], chosen and cleared, by week.
  /// Read-only.
  Future<List<WeeklyFocus>> focusOf(int sessionId);

  /// Changes the focus of Arc [sessionId] in one transaction:
  ///
  /// 1. the Arc, its habits and revisions, its focus rows, its last
  ///    activity date and its latest recorded instant are read inside the
  ///    transaction;
  /// 2. [decide] is called inside the transaction, after step 1, and
  ///    chooses the change from them. It is where the caller reads the
  ///    clock, so the decision uses the time at which the transaction runs,
  ///    not the time at which the request was made;
  /// 3. a [WriteWeeklyFocus] inserts or updates that one row of
  ///    `weekly_focus`, and nothing else; a refusal or
  ///    [WeeklyFocusUnchanged] writes nothing;
  /// 4. the stored row is read back and must equal the decision, or the
  ///    whole transaction rolls back.
  ///
  /// Returns the decision.
  Future<WeeklyFocusChange> change(
    int sessionId,
    WeeklyFocusChange Function(WeeklyFocusFacts facts) decide,
  );
}
