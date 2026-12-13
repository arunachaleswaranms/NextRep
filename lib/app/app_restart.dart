import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../features/celebration/celebration_queue.dart';

/// Generation of the app's routed UI. Bumping it rebuilds the router and
/// every screen from storage, as a relaunch would, so nothing on screen or
/// in a screen's state can outlive a restore.
final appEpochProvider = NotifierProvider<AppEpoch, int>(AppEpoch.new);

class AppEpoch extends Notifier<int> {
  @override
  int build() => 0;

  /// Reloads the app's state from storage after all of it was replaced:
  /// re-resolves the arcs, recomputes the boot location, rebuilds the
  /// router and every screen, and drops queued celebrations (they belong
  /// to the replaced data). [notice] is shown once the app is back.
  void restart({String? notice}) {
    _dataGeneration++;
    ref.read(celebrationQueueProvider.notifier).clear();
    ref.read(appNoticeProvider.notifier).post(notice);
    state++;
  }

  int _dataGeneration = 0;

  /// Counts the [restart]s, each after all data was replaced (a restore).
  /// Work that began before one must not show anything it derived from the
  /// replaced data afterwards (13E3 review F1). A [relaunch] keeps the data
  /// and doesn't count.
  int get dataGeneration => _dataGeneration;

  String? _launchPayload;
  int? _launchEpoch;

  /// A new launch of the app's UI on the same engine (13E3, A2): an
  /// activity attached after the previous one finished. Rebuilds the
  /// routed UI from storage, as a new engine used to, landing where
  /// [payload] (the reminder or Focus Guard tap that launched it) leads.
  ///
  /// Celebrations shown in an activity that has since finished are
  /// dropped, so one left on screen at Back never comes back. One queued
  /// while no activity was showing the app (a widget glass's achievement,
  /// synced by the previous UI in the background) was never seen: it stays
  /// and is shown once by this launch (13E3 review F1).
  void relaunch({String? payload}) {
    _relaunching = false;
    ref.read(celebrationQueueProvider.notifier).dropFinished();
    _launchPayload = payload;
    _launchEpoch = state + 1;
    state++;
  }

  bool _relaunching = false;

  /// An activity attached for a new launch and [relaunch] will follow
  /// (13E3 review F1): until then the previous UI, briefly back on screen,
  /// shows no celebration, so a card it never showed is first shown by the
  /// new launch.
  bool get relaunching => _relaunching;

  /// Called as soon as a new launch's activity attaches (see [relaunching]).
  void beginRelaunch() => _relaunching = true;

  /// The new launch didn't happen (its start failed): back to normal.
  void cancelRelaunch() => _relaunching = false;

  /// The payload of the launch that started [epoch], if [relaunch] started
  /// it (a restore's [restart] has none).
  String? launchPayloadFor(int epoch) =>
      epoch == _launchEpoch ? _launchPayload : null;
}

/// A one-off message for the user, shown by the app shell as a snack bar
/// and then cleared.
final appNoticeProvider = NotifierProvider<AppNotice, String?>(AppNotice.new);

class AppNotice extends Notifier<String?> {
  @override
  String? build() => null;

  void post(String? message) => state = message;

  /// Returns the pending message, if any, and clears it.
  String? take() {
    final message = state;
    state = null;
    return message;
  }
}
