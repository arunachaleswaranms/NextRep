import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/app_restart.dart';
import '../../app/arc_refresh.dart';
import '../../app/arc_status.dart';
import '../../app/dependencies.dart';
import '../../app/draft_guard.dart';
import '../../app/router/app_router.dart';
import '../../core/errors/action_result.dart';
import '../../core/errors/app_failure.dart';
import '../../core/errors/error_reporter.dart';
import '../arc_widget/arc_widget_platform.dart';
import '../celebration/celebration_queue.dart';

final arcRemovalProvider = Provider<ArcRemoval>(ArcRemoval.new);

/// Deleting a finished arc and cancelling a setup, for the UI. Each
/// returns where the app should go next, resolved from storage after the
/// deletion, so the router never keeps pointing at a deleted arc.
///
/// The Arc Progress widget's snapshot is deleted before either deletion
/// starts ([withArcWidgetInvalidated]); if it can't be, nothing is
/// deleted.
final class ArcRemoval {
  ArcRemoval(this._ref);

  final Ref _ref;

  /// Deletes the finished (completed or ended) arc [sessionId] and
  /// nothing else. The value is the location to go to: Arc History while an
  /// arc runs, otherwise the app's home (the latest remaining finished arc,
  /// or onboarding when none is left).
  Future<ActionResult<String>> deleteFinishedArc(int sessionId) async {
    final service = _ref.read(winterArcServiceProvider);
    final widgets = _ref.read(arcWidgetPlatformProvider);
    final deleted = await runAction(
      'delete_arc',
      () => withArcWidgetInvalidated(
        widgets,
        'deleteArc',
        () => service.deleteFinishedArc(sessionId),
      ),
    );
    return switch (deleted) {
      ActionFailure(:final failure) => ActionFailure(failure),
      ActionSuccess() => ActionSuccess(await _next(toHistory: true)),
    };
  }

  /// Cancels the arc in setup. The value is the location to go to: the
  /// latest completed arc's summary, or onboarding on a first install.
  Future<ActionResult<String>> cancelSetup() =>
      _ref.read(draftGuardProvider).during(_cancelSetup());

  Future<ActionResult<String>> _cancelSetup() async {
    final service = _ref.read(winterArcServiceProvider);
    final widgets = _ref.read(arcWidgetPlatformProvider);
    final cancelled = await runAction(
      'cancel_setup',
      () =>
          withArcWidgetInvalidated(widgets, 'cancelSetup', service.cancelSetup),
    );
    return switch (cancelled) {
      ActionFailure(:final failure) => ActionFailure(failure),
      ActionSuccess() => ActionSuccess(await _next(toHistory: false)),
    };
  }

  Future<String> _next({required bool toHistory}) async {
    _ref.read(arcsChangedProvider.notifier).changed();
    // Anything still queued may celebrate the arc that is gone.
    _ref.read(celebrationQueueProvider.notifier).clear();
    try {
      final resolution = await _ref
          .read(arcResolutionProvider.notifier)
          .reconcile();
      if (toHistory && resolution.active != null) return AppRoutes.history;
      return AppRoutes.home(resolution);
    } catch (error, stackTrace) {
      // The deletion is committed; only re-reading failed. Reload the app
      // from storage, as at launch (with a retry if that fails too).
      ErrorReporter.report(toAppFailure(error, stackTrace), context: 'arcs');
      _ref.read(appEpochProvider.notifier).restart();
      return AppRoutes.onboarding;
    }
  }
}
