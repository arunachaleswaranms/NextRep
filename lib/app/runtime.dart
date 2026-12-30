import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/database/app_database.dart';
import '../core/errors/app_failure.dart';
import '../core/errors/error_reporter.dart';
import '../data/android_arc_widget.dart';
import '../data/android_focus_guard.dart';
import '../data/android_system_settings.dart';
import '../data/github_release_feed.dart';
import '../data/local_notification_scheduler.dart';
import '../data/native_sound_player.dart';
import '../domain/focus_guard/focus_guard_service.dart';
import '../domain/reminder/reminder_scheduler.dart';
import '../features/arc_widget/arc_widget_platform.dart';
import '../features/arc_widget/arc_widget_snapshot.dart';
import 'app.dart';
import 'app_restart.dart';
import 'dependencies.dart';
import 'draft_guard.dart';
import 'open_water.dart';

/// The app's one run in its engine (13E3, architecture A2,
/// ANDROID_WIDGET_SPEC § 6.3): one database connection and one
/// [ProviderContainer] for the engine's life.
///
/// * **Start** (an activity created the engine): the database opens
///   (migrating if an update needs it), and the UI runs at once. Only an
///   activity starts it.
/// * **An activity attaches later** (`attachUi`): after the previous one
///   finished it relaunches the UI ([AppEpoch.relaunch]), as a new engine
///   used to; a re-creation after a configuration change keeps it.
/// * **"Open Water"** on the widget (Phase 13I-B): Kotlin holds the
///   request until it is taken here, once: by the start or relaunch it
///   opened the app with, or, in a running app, as a tap routed like a
///   reminder's. It only navigates, and never away from unsaved input
///   ([DraftGuard]): that UI stays, and the request is dropped.
///
/// Every step runs in order on one chain, so an attach that arrives
/// during the start waits for it.
final class NextRepRuntime {
  NextRepRuntime({required this.android});

  /// Engine messages between Kotlin's `NextRepEngine` and this runtime.
  static const engineChannel = MethodChannel('com.nextrep.nextrep/engine');

  final bool android;

  /// Taps that arrive while the app runs. When a routed app starts
  /// listening, an "Open Water" tapped before it could is taken.
  late final _taps = StreamController<String?>.broadcast(
    onListen: _takeOpenWaterTap,
  );
  ReminderScheduler _scheduler = const DisabledReminderScheduler();
  LocalNotificationScheduler? _notifications;
  AndroidFocusGuardTaps? _focusGuardTaps;
  AndroidArcWidgetPlatform? _widgets;
  ProviderContainer? _container;
  String? _firstPayload;
  Future<void> _chain = Future.value();

  /// The container, once the app started (tests and the trace).
  ProviderContainer? get container => _container;

  Future<void> start() => _serial(() async {
    String? payload;
    // Local reminders. If the notification plugin can't start, the app
    // runs without reminders rather than not at all.
    try {
      final local = LocalNotificationScheduler();
      payload = await local.initialize(onTap: _taps.add);
      _notifications = local;
      _scheduler = local;
    } catch (error, stackTrace) {
      ErrorReporter.report(
        toAppFailure(error, stackTrace),
        context: 'reminders',
      );
    }

    if (android) {
      // Focus Guard is Android only. Its nudge is posted natively; a tap
      // on it opens Today through the same routing as a reminder.
      try {
        final focusGuardTaps = AndroidFocusGuardTaps();
        focusGuardTaps.taps.listen((_) => _taps.add(focusGuardTapPayload));
        _focusGuardTaps = focusGuardTaps;
      } catch (error, stackTrace) {
        ErrorReporter.report(
          toAppFailure(error, stackTrace),
          context: 'focus_guard',
        );
      }
      _widgets = AndroidArcWidgetPlatform();
      engineChannel.setMethodCallHandler(_onEngineCall);
    }

    // An activity launched this engine.
    payload = await _launchTap(payload);
    _openContainer();
    _runUi(payload);
    if (android) _announceReady();
  });

  /// Tells Kotlin that the UI runs: later attachments and taps are pushed.
  void _announceReady() => unawaited(
    engineChannel.invokeMethod<void>('ready').catchError((
      Object error,
      StackTrace stackTrace,
    ) {
      ErrorReporter.report(toAppFailure(error, stackTrace), context: 'engine');
    }),
  );

  Future<Object?> _onEngineCall(MethodCall call) async {
    if (call.method == 'openWater') {
      _takeOpenWaterTap();
      return null;
    }
    if (call.method != 'attachUi') throw MissingPluginException(call.method);
    final args = call.arguments;
    final launch = args is Map && args['launch'] == true;
    // At once, before the activity's lifecycle reaches the running UI: a
    // new launch will replace it, so it shows no celebration meanwhile.
    if (launch) {
      _container?.read(appEpochProvider.notifier).beginRelaunch();
    }
    await _serial(() => _attachUi(launch: launch));
    return null;
  }

  Future<void> _attachUi({required bool launch}) async {
    if (!launch) return; // A configuration change: the UI stays.
    final epoch = _container!.read(appEpochProvider.notifier);
    try {
      final payload = await _launchPayload();
      // Android can deliver "Open Water" to a new activity while the UI
      // still holds an unfinished edit (another app can ask for one): the
      // UI moves to it as it is, as after a configuration change.
      if (payload == openWaterTapPayload &&
          _container!.read(draftGuardProvider).isHeld) {
        return;
      }
      epoch.relaunch(payload: payload);
    } finally {
      epoch.cancelRelaunch(); // No-op after a relaunch.
    }
  }

  /// What launched the attaching activity: the widget's "Open Water", else
  /// a reminder's notification, else a Focus Guard nudge, else nothing.
  Future<String?> _launchPayload() async {
    String? payload;
    try {
      payload = await _notifications?.launchPayload();
    } catch (error, stackTrace) {
      ErrorReporter.report(
        toAppFailure(error, stackTrace),
        context: 'reminders',
      );
    }
    return _launchTap(payload);
  }

  /// [_launchPayload], given the reminder's [payload].
  Future<String?> _launchTap(String? payload) async {
    if (!android) return payload;
    if (await _takeOpenWater()) return openWaterTapPayload;
    return payload ?? await _focusGuardLaunchTap();
  }

  /// "Open Water" was tapped in the running app: opened like a tapped
  /// reminder. Left with Kotlin while nothing listens; the next routed app
  /// takes it.
  void _takeOpenWaterTap() {
    if (!android) return;
    unawaited(
      _serial(() async {
        if (_taps.hasListener && await _takeOpenWater()) {
          _taps.add(openWaterTapPayload);
        }
      }),
    );
  }

  Future<bool> _takeOpenWater() async {
    try {
      return await engineChannel.invokeMethod<bool>('takeOpenWater') ?? false;
    } catch (error, stackTrace) {
      ErrorReporter.report(toAppFailure(error, stackTrace), context: 'engine');
      return false;
    }
  }

  Future<String?> _focusGuardLaunchTap() async {
    try {
      if (await _focusGuardTaps?.takeLaunchTap() ?? false) {
        return focusGuardTapPayload;
      }
    } catch (error, stackTrace) {
      ErrorReporter.report(
        toAppFailure(error, stackTrace),
        context: 'focus_guard',
      );
    }
    return null;
  }

  void _openContainer() {
    final widgets = _widgets;
    final container = ProviderContainer(
      overrides: [
        appDatabaseProvider.overrideWithValue(AppDatabase.open()),
        reminderSchedulerProvider.overrideWithValue(_scheduler),
        // The launch that started the UI first; a relaunch carries its
        // own (AppEpoch.relaunch).
        reminderLaunchPayloadProvider.overrideWith((ref) => _firstPayload),
        reminderTapsProvider.overrideWithValue(_taps.stream),
        // Completion sounds: bundled files, played natively (Android
        // SoundPool, iOS AVAudioPlayer). Elsewhere nothing plays.
        if (android || defaultTargetPlatform == TargetPlatform.iOS)
          soundPlayerProvider.overrideWithValue(const NativeSoundPlayer()),
        if (android) ...[
          focusGuardPlatformProvider.overrideWithValue(
            const AndroidFocusGuardPlatform(),
          ),
          focusGuardSchedulerProvider.overrideWithValue(
            const AndroidFocusGuardBackgroundScheduler(),
          ),
          // Opens only NextRep's own settings pages, on a tap (13D J3/J4).
          systemSettingsProvider.overrideWithValue(
            const AndroidSystemSettings(),
          ),
          // Manual update checks (About). Constructing it sends nothing;
          // only "Check for updates" does.
          releaseFeedProvider.overrideWithValue(GitHubReleaseFeed()),
          // The widgets' coordinator (13E2): requests only; the native
          // side owns the snapshot file.
          if (widgets != null)
            arcWidgetPlatformProvider.overrideWithValue(widgets),
        ],
      ],
      // Failures are surfaced to the user with an explicit retry instead
      // of being retried silently in the background.
      retry: (retryCount, error) => null,
    );
    _container = container;
    if (widgets != null) {
      widgets.engineBuilder = () async => ArcWidgetSnapshot.encode(
        await container.read(arcWidgetSnapshotServiceProvider).build(),
      );
    }
  }

  void _runUi(String? payload) {
    _firstPayload = payload;
    runApp(
      UncontrolledProviderScope(
        container: _container!,
        child: const NextRepApp(),
      ),
    );
  }

  Future<void> _serial(Future<void> Function() step) {
    final next = _chain.then((_) => step());
    // A failed step is reported and never blocks the ones after it.
    _chain = next.catchError((Object error, StackTrace stackTrace) {
      ErrorReporter.report(toAppFailure(error, stackTrace), context: 'engine');
    });
    return _chain;
  }
}
