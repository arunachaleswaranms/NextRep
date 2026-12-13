/// How far one [ProgressRepository.commitDay] got, recorded by the code
/// that ran each step (ANDROID_WIDGET_SPEC § 6.6, H11).
///
/// The Quick Hydration widget's command classifies its outcome from it:
/// an error raised before [firstWriteIssued] is established as happening
/// before the transaction's first write, so nothing was written. Anything
/// later (an error at or after the first write statement, or at `COMMIT`
/// after the body returned) leaves the outcome **unknown**: an exception
/// alone never establishes a rollback.
///
/// Today's own actions pass none; nothing about them changes.
final class CommitStage {
  bool _firstWriteIssued = false;
  bool _bodyCompleted = false;

  /// Set immediately before the first write statement of the commit is
  /// issued. Once true, an error can no longer prove that nothing was
  /// written.
  bool get firstWriteIssued => _firstWriteIssued;

  /// The transaction's body returned: only `COMMIT` remains. An error
  /// from here on is at or after `COMMIT`, never "before the first write".
  bool get bodyCompleted => _bodyCompleted;

  /// Called by the repository just before it issues its first write.
  void markFirstWrite() => _firstWriteIssued = true;

  /// Called by the repository when the transaction's body has returned.
  void markBodyCompleted() => _bodyCompleted = true;

  /// Whether an error, if one is raised now, is established to have
  /// happened before any write was issued.
  bool get beforeFirstWrite => !_firstWriteIssued && !_bodyCompleted;
}

/// The **render version** a Quick Hydration "+1" carries (spec § 5.2, H7):
/// the Water row's value and its `updated_at` second as the widget showed
/// them, or `0` / `0` when there was no row.
///
/// A staleness precondition only, checked inside the commit transaction
/// (H8). It is **not** a command identity: the same pair can recur (§ 6.5,
/// V1–V3), so nothing relies on it to bound repeated deliveries; the
/// render token does that, in the widget coordinator.
final class RenderVersion {
  const RenderVersion({required this.value, required this.stamp});

  final int value;

  /// Unix seconds; `0` for "no row".
  final int stamp;

  @override
  bool operator ==(Object other) =>
      other is RenderVersion && other.value == value && other.stamp == stamp;

  @override
  int get hashCode => Object.hash(value, stamp);

  @override
  String toString() => 'RenderVersion($value, $stamp)';
}
