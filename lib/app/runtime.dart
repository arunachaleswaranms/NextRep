import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';

import '../core/database/app_database.dart';
import '../core/database/schema_gate.dart';
import '../core/errors/app_failure.dart';
import '../core/errors/error_reporter.dart';
import '../core/time/local_date.dart';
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
import '../features/arc_widget/quick_hydration_command.dart';
import 'app.dart';
import 'app_restart.dart';
import 'arc_refresh.dart';
import 'dependencies.dart';

/// The argument a widget command's headless start passes to `main`
/// (`NextRepEngine.HEADLESS_ARG` in Kotlin).
const headlessEntryArg = 'nextrep-headless';

/// The app's one run in its engine (13E3, architecture A2,
/// ANDROID_WIDGET_SPEC § 6.3): one database connection and one
/// [ProviderContainer] for the engine's life, shared by the UI and by
/// widget commands.
///
/// * **UI start** (an activity created the engine): as before. The
///   database opens normally (migrating if an update needs it), and the
///   UI runs at once.
/// * **Headless start** (a widget command created the engine, no
///   activity): only what commands need, nothing UI-only. No `runApp`, no
///   router, no launch reconciles, no achievement sync. H9 first: the
///   database file is opened only if its `user_version` is current
///   ([SchemaGate]); otherwise nothing opens it, the coordinator hears
///   `needsUpdate`, and the UI's later start migrates as usual.
/// * **An activity attaches later** (`attachUi`): the first attach runs
///   the UI. An attach after the previous activity finished relaunches it
///   ([AppEpoch.relaunch]), as a new engine used to; a re-creation after a
///   configuration change keeps it.
///
/// Every step runs in order on one chain, so an attach that arrives
/// during the start waits for it.
final class NextRepRuntime {
  NextRepRuntime({required this.android, required this.headless});

  /// Engine messages between Kotlin's `NextRepEngine` and this runtime.
  static const engineChannel = MethodChannel('com.nextrep.nextrep/engine');

  final bool android;
  final bool headless;

  final _taps = StreamController<String?>.broadcast();
  ReminderScheduler _scheduler = const DisabledReminderScheduler();
  LocalNotificationScheduler? _notifications;
  AndroidFocusGuardTaps? _focusGuardTaps;
  AndroidArcWidgetPlatform? _widgets;
  ProviderContainer? _container;
  String? _firstPayload;
  bool _uiStarted = false;
  Future<void> _chain = Future.value();

  /// The container, once the database may be opened (tests and the trace).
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

    if (!headless) {
      // An activity launched this engine: as before 13E3.
      if (android) payload ??= await _focusGuardLaunchTap();
      _openContainer(allowMigration: true);
      _runUi(payload);
      _announceReady();
      return;
    }

    final state = await _schemaState();
    if (state.openable) {
      _openContainer(allowMigration: false);
    } else {
      // H9: nothing opens the file; the coordinator withdraws the
      // snapshot's token (`needsUpdate`) and refuses commands.
      _widgets?.hostReady(needsUpdate: true);
    }
    _announceReady();
  });

  /// Asks Kotlin whether an activity attached before Dart was ready, and
  /// tells it to push later attachments.
  void _announceReady() => unawaited(
    engineChannel
        .invokeMapMethod<String, Object?>('ready')
        .then((reply) {
          if (headless && reply?['attached'] == true) {
            unawaited(_serial(() => _attachUi(launch: true)));
          }
        })
        .catchError((Object error, StackTrace stackTrace) {
          ErrorReporter.report(
            toAppFailure(error, stackTrace),
            context: 'engine',
          );
        }),
  );

  Future<Object?> _onEngineCall(MethodCall call) async {
    if (call.method != 'attachUi') throw MissingPluginException(call.method);
    final args = call.arguments;
    final launch = args is Map && args['launch'] == true;
    // At once, before the activity's lifecycle reaches the running UI: a
    // new launch will replace it, so it shows no celebration meanwhile.
    if (launch && _uiStarted) {
      _container?.read(appEpochProvider.notifier).beginRelaunch();
    }
    await _serial(() => _attachUi(launch: launch));
    return null;
  }

  Future<void> _attachUi({required bool launch}) async {
    if (!_uiStarted) {
      if (_container == null) {
        // The headless start kept the database closed (H9): the app's
        // normal launch migrates, then publishes normally.
        _openContainer(allowMigration: true);
      }
      _runUi(await _launchPayload());
      return;
    }
    if (!launch) return; // A configuration change: the UI stays.
    final epoch = _container!.read(appEpochProvider.notifier);
    try {
      epoch.relaunch(payload: await _launchPayload());
    } finally {
      epoch.cancelRelaunch(); // No-op after the relaunch.
    }
  }

  /// What launched the attaching activity: a reminder's notification,
  /// else a Focus Guard nudge, else nothing.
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
    return payload ?? await _focusGuardLaunchTap();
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

  Future<SchemaFileState> _schemaState() async {
    try {
      final dir = await getApplicationDocumentsDirectory();
      return await SchemaGate.check(
        File('${dir.path}/${AppDatabase.fileName}.sqlite'),
        AppDatabase.currentSchemaVersion,
      );
    } catch (error, stackTrace) {
      ErrorReporter.report(toAppFailure(error, stackTrace), context: 'engine');
      return SchemaFileState.invalid;
    }
  }

  void _openContainer({required bool allowMigration}) {
    final widgets = _widgets;
    final container = ProviderContainer(
      overrides: [
        appDatabaseProvider.overrideWithValue(
          AppDatabase.open(allowMigration: allowMigration),
        ),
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
          // The widgets' coordinator (13E2, 13E3): requests only; the
          // native side owns the snapshot and marker files.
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
      widgets.commands = (args) => runWidgetCommand(container, args);
      widgets.afterCommand = (outcome) =>
          afterWidgetCommand(container, outcome);
      widgets.hostReady(needsUpdate: false);
    }
  }

  void _runUi(String? payload) {
    _firstPayload = payload;
    _uiStarted = true;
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

/// One Quick Hydration "+1" from the coordinator (13E3). Kotlin checked
/// the arguments (H2); they are checked again here, and anything
/// malformed is refused before the transaction.
@visibleForTesting
Future<CommandResult> runWidgetCommand(
  ProviderContainer container,
  Map<Object?, Object?> args,
) async {
  final sessionId = args['sessionId'];
  final date = args['date'];
  final value = args['value'];
  final stamp = args['stamp'];
  LocalDate? day;
  if (date is String && date.length == 10) {
    try {
      day = LocalDate.parse(date);
    } catch (_) {
      // Not a calendar date (a FormatException or an out-of-range part).
      day = null;
    }
  }
  if (sessionId is! int ||
      day == null ||
      value is! int ||
      stamp is! int ||
      sessionId < 1 ||
      value < 0 ||
      stamp < 0) {
    return const CommandResult(CommandOutcome.refused, 'badArguments');
  }
  return QuickHydrationCommand(container.read(habitTrackingServiceProvider))
      .run(sessionId: sessionId, date: day, value: value, stamp: stamp);
}

/// After a command's transaction (H10 steps 6–7): reminders reconciled as
/// after a Today change (Hydration Coach parity, best effort) when it
/// committed or its outcome is unknown, and Today told to re-read after
/// any outcome (C6). Achievements aren't synced here (H12): the next
/// launch or Today load does that.
@visibleForTesting
Future<void> afterWidgetCommand(
  ProviderContainer container,
  CommandOutcome outcome,
) async {
  if (outcome == CommandOutcome.committed ||
      outcome == CommandOutcome.unknown) {
    try {
      await container.read(reminderServiceProvider).reconcile();
    } catch (error, stackTrace) {
      ErrorReporter.report(
        toAppFailure(error, stackTrace),
        context: 'reminders',
      );
    }
  }
  container.read(arcRefreshProvider.notifier).changed();
}
