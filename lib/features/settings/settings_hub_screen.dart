import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/dependencies.dart';
import '../../app/router/app_router.dart';
import '../../app/theme/winter_tokens.dart';
import '../../domain/feedback/feedback_preferences.dart';
import '../../domain/focus_guard/focus_guard_platform.dart';
import '../../domain/focus_guard/focus_guard_service.dart';
import '../../domain/reminder/reminder_service.dart';
import '../../domain/update/installed_app.dart';
import '../../shared/widgets/section_header.dart';
import '../../shared/widgets/settings_rows.dart';
import '../../shared/widgets/winter_card.dart';
import '../../shared/widgets/winter_page_scaffold.dart';
import '../about/about_controller.dart';
import '../focus_guard/focus_guard_controller.dart';
import '../reminders/hydration_coach_screen.dart';
import '../reminders/reminder_settings_controller.dart';
import '../sound/sound_settings_screen.dart';

/// Opens the Settings hub from a header: Today (active and paused), Arc
/// History and Summary (Phase 13D, spec § 8). Opening it changes nothing.
class SettingsButton extends StatelessWidget {
  const SettingsButton({super.key});

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: 'Settings',
    icon: const Icon(Icons.settings_outlined),
    onPressed: () => context.push(AppRoutes.settings),
  );
}

/// Focus Guard's settings as the hub shows them. Android only: elsewhere
/// the row is left out, never shown as broken.
final settingsFocusGuardProvider = FutureProvider.autoDispose<FocusGuardStatus>(
  (ref) {
    ref.watch(focusGuardChangedProvider);
    return ref.watch(focusGuardServiceProvider).status();
  },
);

/// The stored sound settings, read without warming up or playing anything.
final settingsSoundProvider = FutureProvider.autoDispose<FeedbackPreferences>(
  (ref) => ref.watch(feedbackPreferencesRepositoryProvider).load(),
);

/// The Settings hub (`/settings`, spec § 7.2; D1): every setting in one
/// place, reachable in every state, grouped as Reminders, Focus, Feedback,
/// Your data and NextRep.
///
/// Each row opens its existing screen on its existing route. The status
/// beside a row is read-only, read from the stored settings and the
/// platform's current permission state; while it loads nothing is claimed,
/// and a failed read says so. Opening the hub asks for nothing, turns
/// nothing on, writes nothing, plays nothing and contacts nothing.
class SettingsHubScreen extends ConsumerStatefulWidget {
  const SettingsHubScreen({super.key});

  @override
  ConsumerState<SettingsHubScreen> createState() => _SettingsHubScreenState();
}

class _SettingsHubScreenState extends ConsumerState<SettingsHubScreen> {
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    // Permissions may have changed in system settings meanwhile.
    _lifecycle = AppLifecycleListener(onResume: _refresh);
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  void _refresh() {
    ref
      ..invalidate(reminderSettingsProvider)
      ..invalidate(settingsFocusGuardProvider)
      ..invalidate(settingsSoundProvider);
  }

  /// Opens [route] and re-reads every status on the way back.
  Future<void> _open(String route) async {
    await context.push(route);
    if (mounted) _refresh();
  }

  @override
  Widget build(BuildContext context) {
    // Hidden where Focus Guard can't work: no platform for it, or one that
    // reports usage access as unsupported. A status that failed to load
    // keeps the row (it says so) rather than hiding the way in.
    final focusGuardSupported =
        ref.watch(focusGuardPlatformProvider)
            is! UnsupportedFocusGuardPlatform &&
        ref.watch(settingsFocusGuardProvider).value?.supported != false;
    final reminders = ref.watch(reminderSettingsProvider);
    final sound = ref.watch(settingsSoundProvider);
    final installed = ref.watch(installedAppProvider);

    Widget group(String title, List<Widget> rows) => Padding(
      padding: const EdgeInsets.only(bottom: WinterSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: WinterSpacing.xs),
            child: SectionHeader(title: title),
          ),
          const SizedBox(height: WinterSpacing.xs),
          WinterCard(
            padding: const EdgeInsets.symmetric(vertical: WinterSpacing.xs),
            child: Column(children: rows),
          ),
        ],
      ),
    );

    return WinterPageScaffold(
      title: 'Settings',
      children: [
        group('REMINDERS', [
          SettingsNavRow(
            title: 'Reminders',
            leading: const Icon(Icons.notifications_none_rounded),
            status: SettingsStatus.reminders(context, reminders),
            onTap: () => _open(AppRoutes.reminders),
          ),
          SettingsNavRow(
            title: HydrationCopy.title,
            leading: const Icon(Icons.water_drop_outlined),
            status: SettingsStatus.hydration(reminders),
            onTap: () => _open(AppRoutes.hydrationCoach),
          ),
        ]),
        if (focusGuardSupported)
          group('FOCUS', [_FocusGuardRow(onOpen: _open)]),
        group('FEEDBACK', [
          SettingsNavRow(
            title: SoundCopy.title,
            leading: const Icon(Icons.volume_up_outlined),
            status: SettingsStatus.sound(sound),
            onTap: () => _open(AppRoutes.soundSettings),
          ),
        ]),
        group('YOUR DATA', [
          SettingsNavRow(
            title: 'Data & Backup',
            leading: const Icon(Icons.save_alt_rounded),
            onTap: () => _open(AppRoutes.dataBackup),
          ),
        ]),
        group('NEXTREP', [
          SettingsNavRow(
            title: 'About NextRep',
            leading: const Icon(Icons.info_outline_rounded),
            status: SettingsStatus.version(installed),
            onTap: () => _open(AppRoutes.about),
          ),
        ]),
      ],
    );
  }
}

class _FocusGuardRow extends ConsumerWidget {
  const _FocusGuardRow({required this.onOpen});

  final Future<void> Function(String route) onOpen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final status = ref.watch(settingsFocusGuardProvider);
    final value = status.value;
    return SettingsNavRow(
      title: 'Focus Guard',
      leading: const Icon(Icons.shield_outlined),
      // The promotion that left Today (spec § 7.2): only until it is set
      // up.
      description: value != null && !value.settings.enabled && !value.hasApps
          ? SettingsStatus.focusGuardPromo
          : null,
      status: SettingsStatus.focusGuard(status),
      onTap: () => onOpen(AppRoutes.focusGuard),
    );
  }
}

/// The hub's read-only status lines (Phase 13D; owner sign-off D12). Null
/// while loading: nothing is claimed before it is known.
abstract final class SettingsStatus {
  static const unavailable = 'Status unavailable';
  static const notificationsOff = 'Notifications off';
  static const focusGuardPromo = 'Stay aware of time in chosen apps';

  static String? reminders(
    BuildContext context,
    AsyncValue<ReminderSettingsView> view,
  ) {
    if (view.hasError) return unavailable;
    final value = view.value;
    if (value == null) return null;
    final p = value.preferences;
    String time(int hour, int minute) =>
        TimeOfDay(hour: hour, minute: minute).format(context);
    final parts = [
      if (p.dailyEnabled) 'Daily ${time(p.dailyTime.hour, p.dailyTime.minute)}',
      if (p.reflectionEnabled)
        'Reflection ${time(p.reflectionTime.hour, p.reflectionTime.minute)}',
    ];
    if (parts.isEmpty) return 'Off';
    if (!value.permissionGranted) parts.add(notificationsOff);
    return parts.join(' · ');
  }

  static String? hydration(AsyncValue<ReminderSettingsView> view) {
    if (view.hasError) return unavailable;
    final value = view.value;
    if (value == null) return null;
    final p = value.preferences;
    if (!p.hydrationEnabled) return 'Off';
    return [
      HydrationCopy.modeLabel(p.hydrationMode),
      'On',
      if (value.hydration == HydrationAvailability.noBuiltInWater)
        'Needs the Water habit',
      if (!value.permissionGranted) notificationsOff,
    ].join(' · ');
  }

  static String? focusGuard(AsyncValue<FocusGuardStatus> status) {
    if (status.hasError) return unavailable;
    final value = status.value;
    if (value == null) return null;
    if (!value.settings.enabled) return 'Off';
    if (value.access != UsageAccess.granted) return 'On · Needs Usage Access';
    if (!value.hasApps) return 'On · No apps chosen';
    return value.nudgesAllowed ? 'On' : 'On · $notificationsOff';
  }

  static String? sound(AsyncValue<FeedbackPreferences> preferences) {
    if (preferences.hasError) return unavailable;
    final value = preferences.value;
    if (value == null) return null;
    return value.soundsEnabled
        ? '${SoundCopy.name(value.soundTheme)} · On'
        : 'Off';
  }

  /// The installed version as the platform reports it (never a planned
  /// one).
  static String? version(AsyncValue<InstalledApp> installed) {
    if (installed.hasError) return 'Version unavailable';
    final value = installed.value;
    if (value == null) return null;
    return 'Version ${value.version}';
  }
}
