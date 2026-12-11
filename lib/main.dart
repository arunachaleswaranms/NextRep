import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app/app.dart';
import 'app/dependencies.dart';
import 'core/database/app_database.dart';
import 'core/errors/app_failure.dart';
import 'core/errors/error_reporter.dart';
import 'data/android_arc_widget.dart';
import 'data/android_focus_guard.dart';
import 'data/android_system_settings.dart';
import 'data/github_release_feed.dart';
import 'data/local_notification_scheduler.dart';
import 'data/native_sound_player.dart';
import 'domain/focus_guard/focus_guard_service.dart';
import 'domain/reminder/reminder_scheduler.dart';
import 'features/arc_widget/arc_widget_platform.dart';
import 'shared/widgets/release_error_panel.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  FlutterError.onError = (details) {
    // In release, presentError would print the exception text to the
    // system log; the report below is enough.
    if (!kReleaseMode) FlutterError.presentError(details);
    ErrorReporter.report(
      UnexpectedFailure(
        'Flutter framework error',
        cause: details.exception,
        stackTrace: details.stack,
      ),
      context: 'flutter',
    );
  };
  // A widget that fails to build shows a calm, empty panel in release (not
  // Flutter's grey error box with exception text); the screen around it
  // keeps working.
  if (kReleaseMode) ErrorWidget.builder = (_) => const ReleaseErrorPanel();
  PlatformDispatcher.instance.onError = (error, stackTrace) {
    ErrorReporter.report(toAppFailure(error, stackTrace), context: 'platform');
    return true;
  };

  // Local reminders. If the notification plugin can't start, the app runs
  // without reminders rather than not at all.
  final taps = StreamController<String?>.broadcast();
  ReminderScheduler scheduler = const DisabledReminderScheduler();
  String? launchPayload;
  try {
    final local = LocalNotificationScheduler();
    launchPayload = await local.initialize(onTap: taps.add);
    scheduler = local;
  } catch (error, stackTrace) {
    ErrorReporter.report(toAppFailure(error, stackTrace), context: 'reminders');
  }

  // Focus Guard is Android only. Its nudge is posted natively; a tap on it
  // opens Today through the same routing as a reminder.
  final android = defaultTargetPlatform == TargetPlatform.android;
  if (android) {
    try {
      final focusGuardTaps = AndroidFocusGuardTaps();
      focusGuardTaps.taps.listen((_) => taps.add(focusGuardTapPayload));
      if (launchPayload == null && await focusGuardTaps.takeLaunchTap()) {
        launchPayload = focusGuardTapPayload;
      }
    } catch (error, stackTrace) {
      ErrorReporter.report(
        toAppFailure(error, stackTrace),
        context: 'focus_guard',
      );
    }
  }

  runApp(
    ProviderScope(
      overrides: [
        appDatabaseProvider.overrideWithValue(AppDatabase.open()),
        reminderSchedulerProvider.overrideWithValue(scheduler),
        reminderLaunchPayloadProvider.overrideWithValue(launchPayload),
        reminderTapsProvider.overrideWithValue(taps.stream),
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
          // The read-only Arc Progress widget's coordinator (Phase 13E2):
          // requests only; the native side owns the snapshot file.
          arcWidgetPlatformProvider.overrideWithValue(
            AndroidArcWidgetPlatform(),
          ),
        ],
      ],
      // Failures are surfaced to the user with an explicit retry instead of
      // being retried silently in the background.
      retry: (retryCount, error) => null,
      child: const NextRepApp(),
    ),
  );
}
