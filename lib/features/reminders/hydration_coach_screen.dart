import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/theme/winter_tokens.dart';
import '../../core/errors/action_result.dart';
import '../../core/errors/app_failure.dart';
import '../../domain/reminder/reminder_preferences.dart';
import '../../domain/reminder/reminder_service.dart';
import '../../shared/formatting/failure_messages.dart';
import '../../shared/help/help_topics.dart';
import '../../shared/widgets/contextual_help.dart';
import '../../shared/widgets/failure_view.dart';
import '../../shared/widgets/loading_view.dart';
import '../../shared/widgets/section_header.dart';
import '../../shared/widgets/settings_rows.dart';
import '../../shared/widgets/winter_card.dart';
import '../../shared/widgets/winter_page_scaffold.dart';
import '../../shared/widgets/winter_snack.dart';
import 'active_hours_sheet.dart';
import 'notification_rationale.dart';
import 'reminder_settings_controller.dart';

/// The copy shared by Hydration Coach's screen and the Reminders row that
/// leads to it.
abstract final class HydrationCopy {
  static const title = 'Hydration Coach';

  /// E56 (class C: the setting's description).
  static const description =
      "NextRep checks your Water progress and only nudges you when you're "
      "behind the day's pace.";

  /// E57 (class C: state).
  static const needsWater =
      'Hydration Coach works with the built-in Water habit in your active '
      'Arc.';

  /// E55 (class C: state).
  static const needsArc =
      'Reminders only arrive while a Winter Arc is running.';

  static String modeLabel(HydrationMode mode) => switch (mode) {
    HydrationMode.gentle => 'Gentle',
    HydrationMode.balanced => 'Balanced',
    HydrationMode.supportive => 'Supportive',
  };

  static String hours(BuildContext context, HydrationWindow window) {
    String format(ReminderTime t) =>
        TimeOfDay(hour: t.hour, minute: t.minute).format(context);
    return '${format(window.start)} – ${format(window.end)}';
  }
}

/// Hydration Coach (`/settings/hydration`, spec § 2.23, § 7.6; D6): on /
/// off, the reminder style, the active hours and the notification state,
/// with "About Hydration Coach" for the pace logic.
///
/// It uses the same settings, controller and scheduler as before: no other
/// Water goal, tracker or calculation. Opening it changes nothing and asks
/// for nothing; turning the coach on asks for notifications exactly as the
/// Reminders switch always did.
class HydrationCoachScreen extends ConsumerStatefulWidget {
  const HydrationCoachScreen({super.key});

  @override
  ConsumerState<HydrationCoachScreen> createState() =>
      _HydrationCoachScreenState();
}

class _HydrationCoachScreenState extends ConsumerState<HydrationCoachScreen> {
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    // Notifications may have been allowed in system settings meanwhile.
    _lifecycle = AppLifecycleListener(
      onResume: () => ref.read(reminderSettingsProvider.notifier).refresh(),
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  Future<ActionResult<ReminderUpdate>> _store(
    ReminderPreferences Function(ReminderPreferences current) change,
  ) => ref.read(reminderSettingsProvider.notifier).save(change);

  /// Saves [change] and says what happened, as the Reminders screen does.
  Future<void> _save(
    ReminderPreferences Function(ReminderPreferences current) change,
  ) async {
    final result = await _store(change);
    if (!mounted) return;
    final message = ReminderMessages.forResult(result);
    if (message != null) showWinterSnack(context, message);
  }

  Future<void> _editHours(HydrationWindow current) async {
    ActionResult<ReminderUpdate>? outcome;
    await ActiveHoursSheet.show(
      context,
      initial: current,
      save: (window) async =>
          outcome = await _store((p) => p.copyWith(hydrationWindow: window)),
    );
    if (!mounted) return;
    // A stored window whose reminders couldn't be scheduled just now.
    if (outcome case final ActionSuccess<ReminderUpdate> success?) {
      final message = ReminderMessages.forResult(success);
      if (message != null) showWinterSnack(context, message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(reminderSettingsProvider);
    // Keep showing the last state while a save re-reads.
    final value = settings.hasError ? null : settings.value;
    const help = [ContextualHelpButton(topic: HelpTopics.hydrationCoach)];
    if (value == null) {
      return WinterPageScaffold.state(
        title: HydrationCopy.title,
        actions: help,
        body: switch (settings) {
          AsyncError(:final error, :final stackTrace) => FailureView(
            failure: toAppFailure(error, stackTrace),
            onRetry: () => ref.invalidate(reminderSettingsProvider),
          ),
          _ => const LoadingView(),
        },
      );
    }
    final prefs = value.preferences;
    final enabled = prefs.hydrationEnabled;
    final noWater = value.hydration == HydrationAvailability.noBuiltInWater;
    final noArc = value.hydration == HydrationAvailability.noActiveArc;
    return WinterPageScaffold(
      title: HydrationCopy.title,
      actions: help,
      children: [
        WinterCard(
          padding: const EdgeInsets.symmetric(vertical: WinterSpacing.xs),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SettingsSwitchRow(
                title: HydrationCopy.title,
                description: HydrationCopy.description,
                value: enabled,
                // Without the built-in Water habit it can only be switched
                // off.
                onChanged: noWater && !enabled
                    ? null
                    : (on) => _save((p) => p.copyWith(hydrationEnabled: on)),
              ),
              if (!value.permissionGranted && !enabled && !noWater)
                NotificationRationale(promptAvailable: value.promptAvailable),
              if (!value.permissionGranted && enabled)
                const NotificationNote(
                  message: NotificationCopy.offWhileOn,
                  icon: Icons.notifications_off_outlined,
                  offerSettings: true,
                  warning: true,
                ),
              if (noWater)
                const NotificationNote(
                  message: HydrationCopy.needsWater,
                  icon: Icons.water_drop_outlined,
                ),
              if (noArc)
                const NotificationNote(
                  message: HydrationCopy.needsArc,
                  icon: Icons.info_outline_rounded,
                ),
            ],
          ),
        ),
        const SizedBox(height: WinterSpacing.lg),
        const SectionHeader(title: 'REMINDER STYLE'),
        const SizedBox(height: WinterSpacing.xs),
        WinterCard(
          padding: const EdgeInsets.symmetric(vertical: WinterSpacing.xs),
          child: RadioGroup<HydrationMode>(
            groupValue: prefs.hydrationMode,
            onChanged: (mode) {
              if (mode != null && mode != prefs.hydrationMode) {
                _save((p) => p.copyWith(hydrationMode: mode));
              }
            },
            child: Column(
              children: [
                for (final mode in HydrationMode.values)
                  SettingsRadioRow<HydrationMode>(
                    value: mode,
                    title: HydrationCopy.modeLabel(mode),
                    description: 'Up to ${mode.maxNudges} nudges a day',
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: WinterSpacing.md),
        WinterCard(
          padding: const EdgeInsets.symmetric(vertical: WinterSpacing.xs),
          child: SettingsNavRow(
            title: 'Active hours',
            status: HydrationCopy.hours(context, prefs.hydrationWindow),
            leading: const Icon(Icons.schedule_rounded),
            onTap: () => _editHours(prefs.hydrationWindow),
          ),
        ),
      ],
    );
  }
}

/// What a reminder save tells the user (unchanged wording, Phase 11B / 4).
abstract final class ReminderMessages {
  static String? forResult(ActionResult<ReminderUpdate> result) =>
      switch (result) {
        ActionSuccess(value: ReminderUpdate.permissionDenied) =>
          "Notifications weren't allowed, so the reminder stays off. "
              'You can allow them in system settings at any time.',
        ActionSuccess(value: ReminderUpdate.savedNotScheduled) =>
          "Saved. Reminders couldn't be scheduled just now; NextRep will try "
              'again the next time it opens.',
        ActionSuccess() => null,
        ActionFailure(:final failure) => userMessageFor(failure),
      };
}
