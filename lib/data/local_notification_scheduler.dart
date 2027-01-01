import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

import '../domain/reminder/reminder_plan.dart';
import '../domain/reminder/reminder_scheduler.dart';

/// [ReminderScheduler] backed by `flutter_local_notifications`: local,
/// on-device notifications only, with no server or push service.
///
/// Reminders are scheduled with Android's inexact "allow while idle" mode,
/// so no exact-alarm permission is needed; the OS may deliver a reminder a
/// few minutes late to save battery, which is fine for a habit nudge.
final class LocalNotificationScheduler implements ReminderScheduler {
  LocalNotificationScheduler([FlutterLocalNotificationsPlugin? plugin])
    : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  final FlutterLocalNotificationsPlugin _plugin;

  /// What this process last scheduled, by id. Null until the first complete
  /// [schedule], and after any failure: the next [schedule] then trusts
  /// nothing that is pending and schedules the whole plan again. Only kept
  /// in memory.
  Map<int, PlannedReminder>? _scheduled;

  /// Sets up the plugin and returns the payload of the notification that
  /// launched the app, if the app was cold-started from one. [onTap]
  /// receives the payload of a notification tapped while the app is
  /// running (in the foreground or background).
  Future<String?> initialize({
    required void Function(String? payload) onTap,
  }) async {
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('ic_stat_reminder'),
        // Permission is asked for when the user turns a reminder on, never
        // at launch.
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
      ),
      onDidReceiveNotificationResponse: (response) => onTap(response.payload),
    );
    return launchPayload();
  }

  /// The payload of the notification that launched the current activity,
  /// if it was launched from one. Asked again when a new activity attaches
  /// to the running engine (13E3).
  Future<String?> launchPayload() async {
    final launch = await _plugin.getNotificationAppLaunchDetails();
    if (launch == null || !launch.didNotificationLaunchApp) return null;
    return launch.notificationResponse?.payload;
  }

  @override
  Future<bool> permissionGranted() async {
    if (_android case final android?) {
      return await android.areNotificationsEnabled() ?? false;
    }
    if (_ios case final ios?) {
      return (await ios.checkPermissions())?.isEnabled ?? false;
    }
    return false;
  }

  @override
  Future<bool> requestPermission() async {
    if (_android case final android?) {
      // Android 13+ shows the runtime prompt (the OS stops showing it after
      // repeated denials); older versions grant at install and return true.
      return await android.requestNotificationsPermission() ?? false;
    }
    if (_ios case final ios?) {
      return await ios.requestPermissions(alert: true, sound: true) ?? false;
    }
    return false;
  }

  /// Makes the pending notifications exactly [reminders].
  ///
  /// Reminders that are new or changed are scheduled first, each replacing
  /// what its id held; only then are pending ids that left the plan
  /// cancelled, one by one (Phase 13I-B, R-W6). So a process killed part
  /// way leaves reminders pending, never none because of this: each id
  /// holds its new reminder or its old one, and an id that left the plan
  /// may still be pending. It isn't atomic: that mix of two plans can
  /// repeat or miss a reminder when the day, time zone or times changed.
  /// The next call puts it right.
  ///
  /// The first call in a process, and the first after a failure, doesn't
  /// know what the pending ids hold, so it schedules the whole plan. Later
  /// calls leave unchanged reminders alone, so logging Water doesn't
  /// reschedule every daily and reflection reminder.
  ///
  /// The ids are a fixed set of at most [ReminderPlanner.maxPending], so an
  /// old and a new plan together never pass iOS's limit of 64.
  @override
  Future<void> schedule(List<PlannedReminder> reminders) async {
    final known = _scheduled;
    _scheduled = null;
    final changes = ReminderChanges.between(
      pending: {
        for (final request in await _plugin.pendingNotificationRequests())
          request.id,
      },
      known: known ?? const {},
      next: reminders,
    );
    for (final reminder in changes.schedule) {
      await _zonedSchedule(reminder);
    }
    for (final id in changes.cancel) {
      await _cancelPending(id);
    }
    _scheduled = {for (final reminder in reminders) reminder.id: reminder};
  }

  /// Cancels what is pending under [id], and leaves a notification already
  /// shown under it (an earlier day's) in the shade: Android's `cancel`
  /// also removes a shown notification with the same id **and tag**, and
  /// NextRep's reminders carry no tag. iOS ignores the tag and removes a
  /// delivered notification with that id; the plugin has no call that
  /// doesn't.
  Future<void> _cancelPending(int id) =>
      _plugin.cancel(id: id, tag: _pendingOnly);

  /// A tag no notification is ever shown with.
  static const _pendingOnly = 'pending_only';

  Future<void> _zonedSchedule(PlannedReminder reminder) =>
      _plugin.zonedSchedule(
        id: reminder.id,
        title: reminder.title,
        body: reminder.body,
        // The instant was computed from the local wall clock; UTC carries
        // it exactly without needing the device's time-zone name.
        scheduledDate: tz.TZDateTime.from(reminder.at, tz.UTC),
        notificationDetails: _details(reminder.kind),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        payload: reminder.payload,
      );

  @override
  Future<void> cancelAll() async {
    _scheduled = null;
    await _plugin.cancelAllPendingNotifications();
    _scheduled = const {};
  }

  static NotificationDetails _details(ReminderKind kind) => NotificationDetails(
    // One channel per kind, so either can be silenced in system settings.
    android: switch (kind) {
      ReminderKind.daily => const AndroidNotificationDetails(
        'daily_reminder',
        'Daily reminder',
        channelDescription: 'A daily nudge while a Winter Arc is running.',
        category: AndroidNotificationCategory.reminder,
      ),
      ReminderKind.reflection => const AndroidNotificationDetails(
        'reflection_reminder',
        'Evening reflection',
        channelDescription: 'An evening prompt to reflect on the day.',
        category: AndroidNotificationCategory.reminder,
      ),
      ReminderKind.hydration => const AndroidNotificationDetails(
        'hydration_coach',
        'Hydration Coach',
        channelDescription:
            "A nudge when today's Water is behind pace, during your active "
            'hours.',
        category: AndroidNotificationCategory.reminder,
      ),
    },
    iOS: const DarwinNotificationDetails(),
  );

  AndroidFlutterLocalNotificationsPlugin? get _android =>
      defaultTargetPlatform == TargetPlatform.android
      ? _plugin
            .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin
            >()
      : null;

  IOSFlutterLocalNotificationsPlugin? get _ios =>
      defaultTargetPlatform == TargetPlatform.iOS
      ? _plugin
            .resolvePlatformSpecificImplementation<
              IOSFlutterLocalNotificationsPlugin
            >()
      : null;
}
