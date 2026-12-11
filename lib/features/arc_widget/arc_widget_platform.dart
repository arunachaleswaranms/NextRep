import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/dependencies.dart';
import '../../core/errors/app_failure.dart';
import 'arc_widget_snapshot.dart';

/// What the app asks of the Arc Progress widget's native coordinator
/// (ANDROID_WIDGET_SPEC § 5.3, § 6.6.1).
///
/// The coordinator owns `snapshot.json`: Dart never writes it. Dart only
/// **requests** jobs, and builds the snapshot's content when a job asks
/// for it ([builder]), in the engine already doing NextRep's work.
///
/// On iOS, and wherever no widget exists, [DisabledArcWidgetPlatform]
/// accepts every request and does nothing.
abstract interface class ArcWidgetPlatform {
  /// Asks for a publish job. Never waits for it and never throws: the
  /// widget is secondary, and the next trigger asks again.
  void requestPublish(String reason);

  /// Deletes the snapshot, so no widget can show the data a destructive
  /// operation is about to replace, and holds every publication until
  /// [release] of the returned hold. Completes once the file is gone;
  /// throws a [PersistenceFailure] if that can't be established, in which
  /// case the caller must not go on (and has no hold to release: a hold
  /// the coordinator may still take after a timeout is released here).
  Future<ArcWidgetHold> invalidate(String reason);

  /// Ends [hold] and asks for a publish of whatever storage now holds (the
  /// operation's result, or the unchanged data if it failed). Releasing
  /// one hold never ends another.
  void release(ArcWidgetHold hold);

  /// The function a publish job calls to build the snapshot, or null when
  /// no routed app is attached (the job then writes nothing).
  set builder(Future<String> Function()? builder);

  Future<String> Function()? get builder;
}

/// One invalidation's hold on publications, ended by
/// [ArcWidgetPlatform.release]. [id] is unique within the app's run.
final class ArcWidgetHold {
  const ArcWidgetHold(this.id, this.reason);

  final int id;
  final String reason;
}

/// No widget on this platform: every request is accepted and ignored.
final class DisabledArcWidgetPlatform implements ArcWidgetPlatform {
  DisabledArcWidgetPlatform();

  @override
  Future<String> Function()? builder;

  @override
  void requestPublish(String reason) {}

  @override
  Future<ArcWidgetHold> invalidate(String reason) async =>
      ArcWidgetHold(0, reason);

  @override
  void release(ArcWidgetHold hold) {}
}

/// The platform bridge. Android overrides it in `main.dart`.
final arcWidgetPlatformProvider = Provider<ArcWidgetPlatform>(
  (ref) => DisabledArcWidgetPlatform(),
);

/// Builds the snapshot from storage (read only), its reads in one
/// transaction.
final arcWidgetSnapshotServiceProvider = Provider<ArcWidgetSnapshotService>(
  (ref) => ArcWidgetSnapshotService(
    sessions: ref.watch(winterArcRepositoryProvider),
    progress: ref.watch(progressRepositoryProvider),
    clock: ref.watch(clockProvider),
    together: (reads) => ref.read(appDatabaseProvider).transaction(reads),
  ),
);

/// Runs [operation], which replaces or removes Arc data (restore, Restart,
/// Arc deletion, Cancel Setup), with the widget snapshot deleted **first**
/// (spec § 5.3, A6).
///
/// * The snapshot is gone before [operation] starts: if the process dies
///   in between, the widget shows "Open NextRep", never the old Arc.
/// * If it can't be deleted, [operation] doesn't run and the failure is
///   thrown: nothing was changed, and nothing claims otherwise.
/// * Publications requested meanwhile are held, so none can put the old
///   Arc back while [operation] runs. Afterwards, whether [operation]
///   succeeded or failed, the hold ends and a publish job republishes
///   storage as it now is.
Future<T> withArcWidgetInvalidated<T>(
  ArcWidgetPlatform widgets,
  String reason,
  Future<T> Function() operation,
) async {
  final hold = await widgets.invalidate(reason);
  try {
    return await operation();
  } finally {
    widgets.release(hold);
  }
}
