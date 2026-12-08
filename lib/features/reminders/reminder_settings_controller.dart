import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/arc_status.dart';
import '../../app/dependencies.dart';
import '../../core/errors/action_result.dart';
import '../../core/errors/app_failure.dart';
import '../../core/errors/error_reporter.dart';
import '../../core/utils/serial_queue.dart';
import '../../domain/reminder/reminder_preferences.dart';
import '../../domain/reminder/reminder_service.dart';
import '../../domain/settings/system_settings.dart';
import 'notification_rationale.dart';

/// What the reminder settings show.
final class ReminderSettingsView {
  const ReminderSettingsView({
    required this.preferences,
    required this.permissionGranted,
    required this.arcActive,
    this.hydration = HydrationAvailability.available,
    this.promptAvailable = true,
  });

  final ReminderPreferences preferences;

  /// Whether the OS currently lets the app show notifications.
  final bool permissionGranted;

  /// Reminders only arrive while an arc is running.
  final bool arcActive;

  /// Whether Hydration Coach can run for the active arc.
  final HydrationAvailability hydration;

  /// Whether the platform can show a notification prompt at all (Android
  /// 13+, iOS), or that couldn't be determined: "may ask", never "will
  /// ask" (Phase 13D, F1).
  final bool promptAvailable;
}

final reminderSettingsProvider =
    AsyncNotifierProvider.autoDispose<
      ReminderSettingsController,
      ReminderSettingsView
    >(ReminderSettingsController.new);

/// Reminder preferences. Every change is saved and the pending reminders
/// are reconciled straight away; the state is re-read afterwards.
class ReminderSettingsController extends AsyncNotifier<ReminderSettingsView> {
  final _queue = SerialQueue();

  @override
  Future<ReminderSettingsView> build() async {
    final service = ref.watch(reminderServiceProvider);
    final active = ref.watch(arcResolutionProvider)?.active != null;
    return ReminderSettingsView(
      preferences: await service.preferences(),
      permissionGranted: await _permissionGranted(service),
      arcActive: active,
      hydration: await _hydrationAvailability(service),
      promptAvailable: await _promptAvailable(
        ref.watch(systemSettingsProvider),
      ),
    );
  }

  /// A failing prompt check doesn't take the screen down either: unknown
  /// reads as "may ask", whose wording promises nothing and names system
  /// settings (F1).
  static Future<bool> _promptAvailable(SystemSettings settings) async {
    try {
      return await settings.notificationPromptAvailable();
    } catch (error, stackTrace) {
      ErrorReporter.report(
        toAppFailure(error, stackTrace),
        context: 'reminders',
      );
      return true;
    }
  }

  /// Like [_permissionGranted], a failing check doesn't take the screen
  /// down: it reads as available, so no explanation is shown wrongly.
  static Future<HydrationAvailability> _hydrationAvailability(
    ReminderService service,
  ) async {
    try {
      return await service.hydrationAvailability();
    } catch (error, stackTrace) {
      ErrorReporter.report(
        toAppFailure(error, stackTrace),
        context: 'reminders',
      );
      return HydrationAvailability.available;
    }
  }

  /// A failing permission check must not take the whole screen down (the
  /// user could then not turn reminders off): it reads as "not allowed",
  /// which only shows the system-settings notice.
  static Future<bool> _permissionGranted(ReminderService service) async {
    try {
      return await service.permissionGranted();
    } catch (error, stackTrace) {
      ErrorReporter.report(
        toAppFailure(error, stackTrace),
        context: 'reminders',
      );
      return false;
    }
  }

  /// Applies [change] to the stored preferences (not to what is on screen,
  /// which may be a save behind).
  Future<ActionResult<ReminderUpdate>> save(
    ReminderPreferences Function(ReminderPreferences current) change,
  ) {
    final service = ref.read(reminderServiceProvider);
    final prompt = ref.read(notificationPromptRefusedProvider.notifier);
    return _queue.run(() async {
      final result = await runAction('reminders', () => service.update(change));
      // Remembered for this app session only: after a refusal the
      // rationale stops promising a prompt (Phase 13D).
      switch (result) {
        case ActionSuccess(value: ReminderUpdate.permissionDenied):
          prompt.refused();
        case ActionSuccess() when await _permissionGranted(service):
          prompt.allowed();
        case ActionSuccess() || ActionFailure():
          break;
      }
      if (ref.mounted) ref.invalidateSelf();
      return result;
    });
  }

  /// Re-reads, e.g. after returning from system settings.
  void refresh() => ref.invalidateSelf();
}
