import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/theme/winter_tokens.dart';
import '../../core/errors/app_failure.dart';
import '../../domain/reminder/reminder_preferences.dart';
import '../../shared/widgets/clock_time_picker.dart';
import '../../shared/widgets/failure_view.dart';
import '../../shared/widgets/loading_view.dart';

import 'package:go_router/go_router.dart';

import '../../app/router/app_router.dart';
import '../../shared/widgets/settings_rows.dart';
import '../../shared/widgets/winter_card.dart';
import '../../shared/widgets/winter_page_scaffold.dart';
import '../../shared/widgets/winter_snack.dart';
import 'hydration_coach_screen.dart';
import 'notification_rationale.dart';
import 'reminder_settings_controller.dart';

/// Optional local reminders: a daily nudge and an evening reflection
/// prompt, and the way to Hydration Coach (its own screen since Phase
/// 13D). All are off until turned on; permission is asked for only then,
/// and while notifications aren't allowed each switch says so first (D7).
class ReminderSettingsScreen extends ConsumerStatefulWidget {
  const ReminderSettingsScreen({super.key});

  @override
  ConsumerState<ReminderSettingsScreen> createState() =>
      _ReminderSettingsScreenState();
}

class _ReminderSettingsScreenState
    extends ConsumerState<ReminderSettingsScreen> {
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    // Permission may have been changed in system settings meanwhile.
    _lifecycle = AppLifecycleListener(
      onResume: () => ref.read(reminderSettingsProvider.notifier).refresh(),
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  /// Saves [change], applied to the stored preferences rather than the ones
  /// on screen, so quick successive taps don't undo each other.
  Future<void> _save(
    ReminderPreferences Function(ReminderPreferences current) change,
  ) async {
    final result = await ref
        .read(reminderSettingsProvider.notifier)
        .save(change);
    if (!mounted) return;
    final message = ReminderMessages.forResult(result);
    if (message != null) {
      showWinterSnack(context, message);
    }
  }

  Future<ReminderTime?> _pickTime(ReminderTime current) async {
    // No heading of its own: Material's (see [showClockTimePicker]).
    final picked = await showClockTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: current.hour, minute: current.minute),
    );
    // The screen may have closed while the picker was open.
    if (picked == null || !mounted) return null;
    return ReminderTime(picked.hour, picked.minute);
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(reminderSettingsProvider);
    // Keep showing the last state while a save re-reads.
    final value = settings.hasError ? null : settings.value;
    if (value == null) {
      return WinterPageScaffold.state(
        title: 'Reminders',
        body: switch (settings) {
          AsyncError(:final error, :final stackTrace) => FailureView(
            failure: toAppFailure(error, stackTrace),
            onRetry: () => ref.invalidate(reminderSettingsProvider),
          ),
          _ => const LoadingView(),
        },
      );
    }
    return _content(context, value);
  }

  Widget _content(BuildContext context, ReminderSettingsView view) {
    final text = Theme.of(context).textTheme;
    final prefs = view.preferences;
    final denied = !view.permissionGranted;
    return WinterPageScaffold(
      title: 'Reminders',
      children: [
        // E52 (class C: privacy).
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: WinterSpacing.xs),
          child: Text(
            'Optional nudges, scheduled on this device only. Nothing is '
            'sent anywhere.',
            style: text.bodyMedium,
          ),
        ),
        const SizedBox(height: WinterSpacing.md),
        _ReminderCard(
          title: 'Daily reminder',
          description: '"Your Winter Arc is waiting." Opens Today.',
          enabled: prefs.dailyEnabled,
          time: prefs.dailyTime,
          rationale: denied && !prefs.dailyEnabled
              ? NotificationRationale(promptAvailable: view.promptAvailable)
              : null,
          onToggle: (on) => _save((p) => p.copyWith(dailyEnabled: on)),
          onPickTime: () async {
            final time = await _pickTime(prefs.dailyTime);
            if (time != null) await _save((p) => p.copyWith(dailyTime: time));
          },
        ),
        const SizedBox(height: WinterSpacing.sm),
        _ReminderCard(
          title: 'Evening reflection',
          description: '"How did today go?" Opens today\'s reflection.',
          enabled: prefs.reflectionEnabled,
          time: prefs.reflectionTime,
          rationale: denied && !prefs.reflectionEnabled
              ? NotificationRationale(promptAvailable: view.promptAvailable)
              : null,
          onToggle: (on) => _save((p) => p.copyWith(reflectionEnabled: on)),
          onPickTime: () async {
            final time = await _pickTime(prefs.reflectionTime);
            if (time != null) {
              await _save((p) => p.copyWith(reflectionTime: time));
            }
          },
        ),
        const SizedBox(height: WinterSpacing.md),
        // E54 (class C: permission state), with the way to fix it.
        if (prefs.anyEnabled && denied)
          const NotificationNote(
            message: NotificationCopy.offWhileOn,
            icon: Icons.notifications_off_outlined,
            offerSettings: true,
            warning: true,
          ),
        // E55 (class C: state).
        if (!view.arcActive)
          const NotificationNote(
            message: HydrationCopy.needsArc,
            icon: Icons.info_outline_rounded,
          ),
        const SizedBox(height: WinterSpacing.sm),
        // Hydration Coach has its own screen (spec § 2.23); this row keeps
        // it one tap from here.
        WinterCard(
          padding: const EdgeInsets.symmetric(vertical: WinterSpacing.xs),
          child: SettingsNavRow(
            title: HydrationCopy.title,
            leading: const Icon(Icons.water_drop_outlined),
            status: prefs.hydrationEnabled
                ? '${HydrationCopy.modeLabel(prefs.hydrationMode)} · On'
                : 'Off',
            onTap: () => context.push(AppRoutes.hydrationCoach),
          ),
        ),
      ],
    );
  }
}

class _ReminderCard extends StatelessWidget {
  const _ReminderCard({
    required this.title,
    required this.description,
    required this.enabled,
    required this.time,
    required this.onToggle,
    required this.onPickTime,
    this.rationale,
  });

  final String title;
  final String description;
  final bool enabled;
  final ReminderTime time;
  final ValueChanged<bool> onToggle;
  final VoidCallback onPickTime;

  /// The notification rationale, shown beside the switch before Android's
  /// prompt (D7).
  final Widget? rationale;

  @override
  Widget build(BuildContext context) {
    final shown = TimeOfDay(
      hour: time.hour,
      minute: time.minute,
    ).format(context);
    return WinterCard(
      padding: const EdgeInsets.symmetric(vertical: WinterSpacing.xs),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SettingsSwitchRow(
            title: title,
            description: description,
            value: enabled,
            onChanged: onToggle,
          ),
          ?rationale,
          // Read as one control: "Daily reminder time, 8:00 AM".
          Semantics(
            // Its own node, so it never absorbs the switch above it.
            container: true,
            button: true,
            enabled: enabled,
            label: '$title time, $shown',
            onTap: enabled ? onPickTime : null,
            excludeSemantics: true,
            child: SettingsRow(
              enabled: enabled,
              onTap: onPickTime,
              leading: const Icon(Icons.schedule_rounded),
              title: 'Time',
              trailing: Text(
                shown,
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
