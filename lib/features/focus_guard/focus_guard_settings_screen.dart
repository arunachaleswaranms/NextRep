import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/dependencies.dart';
import '../../app/draft_guard.dart';
import '../../app/router/app_router.dart';
import '../../app/theme/winter_text.dart';
import '../../app/theme/winter_tokens.dart';
import '../../core/errors/action_result.dart';
import '../../core/errors/app_failure.dart';
import '../../domain/focus_guard/focus_guard_platform.dart';
import '../../domain/focus_guard/focus_guard_service.dart';
import '../../domain/focus_guard/focus_guard_settings.dart';
import '../../shared/formatting/failure_messages.dart';
import '../../shared/help/help_topics.dart';
import '../../shared/widgets/contextual_help.dart';
import '../../shared/widgets/failure_view.dart';
import '../../shared/widgets/inline_notice.dart';
import '../../shared/widgets/loading_view.dart';
import '../../shared/widgets/section_header.dart';
import '../../shared/widgets/settings_rows.dart';
import '../../shared/widgets/status_chip.dart';
import '../../shared/widgets/winter_card.dart';
import '../../shared/widgets/winter_page_scaffold.dart';
import '../../shared/widgets/winter_snack.dart';
import '../reminders/notification_rationale.dart';
import 'focus_guard_controller.dart';

/// "45 min", "1 h", "1 h 30 min".
String formatBudget(int minutes) {
  final hours = minutes ~/ 60;
  final rest = minutes % 60;
  if (hours == 0) return '$minutes min';
  if (rest == 0) return '$hours h';
  return '$hours h $rest min';
}

/// Focus Guard's wording (Phase 13D; owner sign-off D12). The E-numbers
/// are spec § 5.2's.
abstract final class FocusGuardCopy {
  static const title = 'Focus Guard';
  static const lead = 'Stay aware of time spent in selected apps.';
  static const intro =
      'Focus Guard sends a gentle reminder when your selected apps reach '
      'their combined daily budget.';
  static const notBlocking = 'It does not block apps.';

  /// J1 (approved): no exact timing, no guarantee.
  static const reliability =
      'Checks run when Android allows; they can be delayed.';

  /// E63 line 4, kept visible in the Usage Access step (spec § 21).
  static const privacy =
      "Today's usage is read from Android when needed. It is not stored as "
      'usage history or sent anywhere.';

  static const accessGranted =
      "Focus Guard can measure today's time in your chosen apps.";
  static const accessNeeded =
      'Focus Guard needs Usage Access to measure time in your chosen apps. '
      'Android shows it as a switch in system settings.';
  static const noApps =
      'No apps chosen yet. Only the apps you choose are measured.';
  static const notificationsOn = 'Focus Guard can send its one reminder a day.';
  static const notificationsOff =
      "Focus Guard can still measure, but can't send its reminder. You can "
      'turn notifications on for NextRep in system settings.';
  static const separate =
      'Usage Access lets Focus Guard measure; notifications let it remind '
      'you. They are separate.';

  /// J4.
  static const background =
      'Some phones limit apps in the background, which can delay checks. '
      "You can review NextRep's battery and background use in its app "
      'settings.';
  static const openAppSettings = "Open NextRep's app settings";
  static const appSettingsUnavailable =
      "Couldn't open system settings. Open your phone's Settings, then Apps, "
      'NextRep.';

  static const unsupported = 'Focus Guard is available on Android.';

  /// The master switch's state line: what it is doing, or exactly what is
  /// missing before it can be turned on.
  static String state(FocusGuardStatus status) {
    final enabled = status.settings.enabled;
    final access = status.access == UsageAccess.granted;
    return switch (status) {
      _ when enabled && status.monitoring => 'On. Checking in the background.',
      _ when enabled && !access => 'On, but paused: Usage Access is off.',
      _ when enabled => 'On, but paused: no apps are chosen.',
      _ when status.canEnable => 'Off.',
      _ when !access && !status.hasApps =>
        'Allow Usage Access and choose at least one app to turn Focus Guard '
            'on.',
      _ when !access => 'Allow Usage Access to turn Focus Guard on.',
      _ => 'Choose at least one app to turn Focus Guard on.',
    };
  }

  static String apps(int count) => switch (count) {
    0 => 'None chosen',
    1 => '1 app chosen',
    _ => '$count apps chosen',
  };
}

/// Whether Android can show its notification prompt (Android 13+; "may
/// ask", never "will ask"), read once per screen; nothing is asked for by
/// reading it. A failed check reads as true (see its use).
final notificationPromptAvailableProvider = FutureProvider.autoDispose<bool>(
  (ref) => ref.watch(systemSettingsProvider).notificationPromptAvailable(),
);

/// Focus Guard's settings (spec § 2.24; J1–J5): its prerequisites in the
/// order they are needed (Usage Access, apps, daily budget, notifications),
/// each with its state in words, then the master switch, which names what
/// is still missing. "About Focus Guard" holds the explanation that was
/// the "How it works" card.
///
/// Off by default; nothing here asks for a permission or opens system
/// settings except on the user's tap, and opening a settings page is never
/// taken as a permission granted: the screen re-reads on resume.
class FocusGuardSettingsScreen extends ConsumerStatefulWidget {
  const FocusGuardSettingsScreen({super.key});

  @override
  ConsumerState<FocusGuardSettingsScreen> createState() =>
      _FocusGuardSettingsScreenState();
}

class _FocusGuardSettingsScreenState
    extends ConsumerState<FocusGuardSettingsScreen> {
  late final AppLifecycleListener _lifecycle;

  FocusGuardSettingsController get _controller =>
      ref.read(focusGuardSettingsProvider.notifier);

  @override
  void initState() {
    super.initState();
    // Usage Access or notifications may have changed in system settings.
    _lifecycle = AppLifecycleListener(onResume: () => _controller.refresh());
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  void _snack(String message) {
    showWinterSnack(context, message);
  }

  Future<void> _toggle(bool on) async {
    final result = await _controller.setEnabled(on);
    if (!mounted) return;
    final refusal = ref.read(notificationPromptRefusedProvider.notifier);
    switch (result) {
      case ActionSuccess(value: FocusGuardToggle.onWithoutNudges):
        refusal.refused();
      case ActionSuccess(value: FocusGuardToggle.on):
        refusal.allowed();
      default:
    }
    final message = switch (result) {
      ActionSuccess(value: FocusGuardToggle.onWithoutNudges) =>
        "Focus Guard is on. Notifications are off, so it can measure but "
            "can't send its reminder.",
      ActionSuccess(value: FocusGuardToggle.needsUsageAccess) =>
        'Allow Usage Access first, so Focus Guard can measure.',
      ActionSuccess(value: FocusGuardToggle.needsApps) =>
        'Choose at least one app first.',
      ActionSuccess(value: FocusGuardToggle.unsupported) =>
        "Focus Guard isn't available on this device.",
      ActionSuccess() => null,
      ActionFailure(:final failure) => userMessageFor(failure),
    };
    if (message != null) _snack(message);
  }

  Future<void> _editBudget(int current) async {
    final minutes = await showDialog<int>(
      context: context,
      builder: (context) => _BudgetDialog(initial: current),
    );
    if (minutes == null || minutes == current || !mounted) return;
    final result = await _controller.setDailyBudget(minutes);
    if (!mounted) return;
    if (result case ActionFailure(:final failure)) {
      _snack(userMessageFor(failure));
    }
  }

  Future<void> _openAppSettings() async {
    final opened = await ref.read(systemSettingsProvider).openAppSettings();
    if (!opened && mounted) _snack(FocusGuardCopy.appSettingsUnavailable);
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(focusGuardSettingsProvider);
    // Keep showing the last state while a save re-reads.
    final value = settings.hasError ? null : settings.value;
    const help = [ContextualHelpButton(topic: HelpTopics.focusGuard)];
    if (value == null) {
      return WinterPageScaffold.state(
        title: FocusGuardCopy.title,
        actions: help,
        body: switch (settings) {
          AsyncError(:final error, :final stackTrace) => FailureView(
            failure: toAppFailure(error, stackTrace),
            onRetry: () => ref.invalidate(focusGuardSettingsProvider),
          ),
          _ => const LoadingView(),
        },
      );
    }
    final status = value.status;
    if (!status.supported) {
      return const WinterPageScaffold(
        title: FocusGuardCopy.title,
        actions: help,
        children: [
          _Intro(),
          SizedBox(height: WinterSpacing.md),
          InlineNotice(
            icon: Icons.info_outline_rounded,
            message: FocusGuardCopy.unsupported,
          ),
        ],
      );
    }
    final settings0 = status.settings;
    final granted = status.access == UsageAccess.granted;
    // Loading or failed reads as "may ask", whose wording promises nothing.
    final promptAvailable =
        ref.watch(notificationPromptAvailableProvider).value ?? true;
    return WinterPageScaffold(
      title: FocusGuardCopy.title,
      actions: help,
      children: [
        const _Intro(),
        const SizedBox(height: WinterSpacing.lg),
        _Step(
          key: const ValueKey('focus-guard-step-usage-access'),
          number: 1,
          title: 'Usage Access',
          state: granted ? 'Allowed' : 'Not allowed',
          done: granted,
          children: [
            _Line(
              granted
                  ? FocusGuardCopy.accessGranted
                  : FocusGuardCopy.accessNeeded,
            ),
            const _Line(
              FocusGuardCopy.privacy,
              icon: Icons.lock_outline_rounded,
            ),
            _Action(
              label: granted ? 'Manage Usage Access' : 'Allow Usage Access',
              icon: Icons.open_in_new_rounded,
              onPressed: _controller.openUsageAccessSettings,
            ),
          ],
        ),
        _Step(
          key: const ValueKey('focus-guard-step-apps'),
          number: 2,
          title: 'Apps',
          state: FocusGuardCopy.apps(settings0.selectedPackages.length),
          done: status.hasApps,
          children: [
            if (!status.hasApps) const _Line(FocusGuardCopy.noApps),
            for (final package in settings0.selectedPackages)
              _ChosenApp(package: package, labels: value.labels),
            _Action(
              label: status.hasApps ? 'Edit apps' : 'Choose apps',
              icon: Icons.checklist_rounded,
              onPressed: () => context.push(AppRoutes.focusGuardApps),
            ),
          ],
        ),
        _Step(
          key: const ValueKey('focus-guard-step-budget'),
          number: 3,
          title: 'Daily budget',
          // Always set (there is a default); the row shows the value.
          state: 'Set',
          done: true,
          children: [
            _BudgetRow(
              minutes: settings0.dailyBudgetMinutes,
              onEdit: () => _editBudget(settings0.dailyBudgetMinutes),
            ),
          ],
        ),
        _Step(
          key: const ValueKey('focus-guard-step-notifications'),
          number: 4,
          title: 'Notifications',
          state: status.nudgesAllowed ? 'On' : 'Off',
          done: status.nudgesAllowed,
          // Optional: without them Focus Guard still measures.
          optional: true,
          children: [
            _Line(
              status.nudgesAllowed
                  ? FocusGuardCopy.notificationsOn
                  : FocusGuardCopy.notificationsOff,
            ),
            const _Line(FocusGuardCopy.separate, small: true),
            if (!status.nudgesAllowed &&
                ref.watch(systemSettingsProvider).supported)
              _Action(
                label: NotificationCopy.openSettings,
                icon: Icons.open_in_new_rounded,
                onPressed: () => openNotificationSettings(context, ref),
              ),
          ],
        ),
        const SizedBox(height: WinterSpacing.sm),
        WinterCard(
          key: const ValueKey('focus-guard-switch-card'),
          padding: const EdgeInsets.symmetric(vertical: WinterSpacing.xs),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SettingsSwitchRow(
                title: FocusGuardCopy.title,
                description: FocusGuardCopy.state(status),
                value: settings0.enabled,
                // It can always be turned off; on needs what it measures
                // with.
                onChanged: settings0.enabled || status.canEnable
                    ? _toggle
                    : null,
              ),
              const NotificationNote(
                message: FocusGuardCopy.reliability,
                icon: Icons.schedule_rounded,
              ),
              if (!settings0.enabled &&
                  status.canEnable &&
                  !status.nudgesAllowed &&
                  promptAvailable &&
                  !ref.watch(notificationPromptRefusedProvider))
                // Step 4 already offers "Open notification settings" for
                // this state, so the note doesn't repeat the button.
                NotificationRationale(
                  promptAvailable: promptAvailable,
                  settingsAction: false,
                ),
            ],
          ),
        ),
        if (ref.watch(systemSettingsProvider).supported) ...[
          const SizedBox(height: WinterSpacing.lg),
          const SectionHeader(title: 'BACKGROUND USE'),
          const SizedBox(height: WinterSpacing.xs),
          WinterCard(
            key: const ValueKey('focus-guard-background'),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const _Line(FocusGuardCopy.background, padded: false),
                _Action(
                  label: FocusGuardCopy.openAppSettings,
                  icon: Icons.open_in_new_rounded,
                  onPressed: _openAppSettings,
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _Intro extends StatelessWidget {
  const _Intro();

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: WinterSpacing.xs),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(FocusGuardCopy.lead, style: text.titleMedium),
          const SizedBox(height: WinterSpacing.sm),
          Text(FocusGuardCopy.intro, style: text.bodyMedium),
          const SizedBox(height: WinterSpacing.xs),
          Text(FocusGuardCopy.notBlocking, style: text.bodyMedium),
        ],
      ),
    );
  }
}

/// One prerequisite: "1 · Usage Access", its state in words (with an icon,
/// never colour alone), then what it needs and its action.
class _Step extends StatelessWidget {
  const _Step({
    super.key,
    required this.number,
    required this.title,
    required this.state,
    required this.done,
    required this.children,
    this.optional = false,
  });

  final int number;
  final String title;
  final String state;
  final bool done;
  final bool optional;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final colors = context.winter;
    final text = Theme.of(context).textTheme;
    final color = done
        ? colors.success
        : optional
        ? colors.textSecondary
        : colors.warning;
    // Rows ([SettingsNavRow]) run the card's full width with their own
    // padding, so at 2× text on a 360 dp phone a title such as "Combined
    // daily budget" keeps whole words; text and actions are inset.
    const inset = EdgeInsets.symmetric(horizontal: WinterSpacing.md);
    return Padding(
      padding: const EdgeInsets.only(bottom: WinterSpacing.md),
      child: WinterCard(
        padding: const EdgeInsets.fromLTRB(
          0,
          WinterSpacing.md,
          0,
          WinterSpacing.xs,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Read as one heading: "Step 1, Usage Access: Not allowed".
            Padding(
              padding: inset,
              child: Semantics(
                header: true,
                container: true,
                label: 'Step $number, $title: $state',
                excludeSemantics: true,
                child: Wrap(
                  spacing: WinterSpacing.sm,
                  runSpacing: WinterSpacing.xs,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text('$number · $title', style: text.titleMedium),
                    StatusChip(
                      label: state,
                      color: color,
                      icon: done
                          ? Icons.check_circle_outline_rounded
                          : optional
                          ? Icons.remove_circle_outline_rounded
                          : Icons.error_outline_rounded,
                      labelStyle: text.labelMedium?.copyWith(
                        color: colors.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: WinterSpacing.sm),
            for (final child in children)
              child is _BudgetRow
                  ? child
                  : Padding(padding: inset, child: child),
          ],
        ),
      ),
    );
  }
}

/// A sentence inside a step, optionally led by an icon.
class _Line extends StatelessWidget {
  const _Line(this.text, {this.icon, this.small = false, this.padded = true});

  final String text;
  final IconData? icon;
  final bool small;
  final bool padded;

  @override
  Widget build(BuildContext context) {
    final styles = Theme.of(context).textTheme;
    final line = Text(
      text,
      style: small ? styles.bodySmall : styles.bodyMedium,
    );
    return Padding(
      padding: EdgeInsets.only(bottom: padded ? WinterSpacing.sm : 0),
      child: icon == null
          ? line
          : Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(icon, size: 20, color: context.winter.accentSecondary),
                const SizedBox(width: WinterSpacing.sm),
                Expanded(child: line),
              ],
            ),
    );
  }
}

class _Action extends StatelessWidget {
  const _Action({
    required this.label,
    required this.icon,
    required this.onPressed,
  });

  final String label;
  final IconData icon;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Align(
    alignment: AlignmentDirectional.centerEnd,
    child: TextButton.icon(
      onPressed: onPressed,
      icon: Icon(icon),
      label: Text(label),
    ),
  );
}

class _ChosenApp extends StatelessWidget {
  const _ChosenApp({required this.package, required this.labels});

  final String package;
  final Map<String, String>? labels;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final missing = labels != null && !labels!.containsKey(package);
    return Padding(
      padding: const EdgeInsets.only(bottom: WinterSpacing.sm),
      child: MergeSemantics(
        child: Row(
          children: [
            const Icon(Icons.apps_rounded),
            const SizedBox(width: WinterSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(labels?[package] ?? package, style: text.bodyLarge),
                  if (missing)
                    Text(
                      'Not installed',
                      style: text.bodySmall?.copyWith(
                        color: context.winter.textSecondary,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The combined daily budget as one row: "Combined daily budget, 1 h".
/// The title says it is shared by all chosen apps (E62's card line was
/// removed, class A); the editor repeats it.
class _BudgetRow extends StatelessWidget {
  const _BudgetRow({required this.minutes, required this.onEdit});

  final int minutes;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final shown = formatBudget(minutes);
    return Semantics(
      container: true,
      button: true,
      label: 'Combined daily budget, $shown',
      onTap: onEdit,
      excludeSemantics: true,
      child: SettingsNavRow(
        title: 'Combined daily budget',
        status: shown,
        onTap: onEdit,
      ),
    );
  }
}

/// Picks the combined daily budget: common choices, or any whole number of
/// minutes from 1 to 1440. Returns null if cancelled.
class _BudgetDialog extends StatefulWidget {
  const _BudgetDialog({required this.initial});

  final int initial;

  @override
  State<_BudgetDialog> createState() => _BudgetDialogState();
}

class _BudgetDialogState extends State<_BudgetDialog> with KeepsDraft {
  @override
  bool get unsaved => _field.text != '${widget.initial}';

  static const _presets = [15, 30, 45, 60, 90, 120, 180, 240];

  late final _field = TextEditingController(text: '${widget.initial}');
  String? _error;

  @override
  void dispose() {
    _field.dispose();
    super.dispose();
  }

  int? get _value => int.tryParse(_field.text.trim());

  void _submit() {
    final value = _value;
    if (value == null || !FocusGuardRules.isValidBudget(value)) {
      setState(
        () => _error =
            'Enter 1 to ${FocusGuardRules.maxDailyBudgetMinutes} '
            'minutes.',
      );
      return;
    }
    Navigator.of(context).pop(value);
  }

  @override
  Widget build(BuildContext context) {
    final current = _value;
    return AlertDialog(
      title: const Text('Combined daily budget'),
      scrollable: true,
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('One budget, shared by all chosen apps.'),
          const SizedBox(height: WinterSpacing.md),
          Wrap(
            spacing: WinterSpacing.sm,
            runSpacing: WinterSpacing.sm,
            children: [
              for (final minutes in _presets)
                ChoiceChip(
                  label: Text(formatBudget(minutes)),
                  selected: current == minutes,
                  onSelected: (_) => setState(() {
                    _field.text = '$minutes';
                    _error = null;
                  }),
                ),
            ],
          ),
          const SizedBox(height: WinterSpacing.md),
          TextField(
            controller: _field,
            keyboardType: TextInputType.number,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(4),
            ],
            decoration: InputDecoration(
              labelText: 'Minutes per day',
              errorText: _error,
            ),
            onChanged: (_) => setState(() => _error = null),
            onSubmitted: (_) => _submit(),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          style: context.buttons.compact,
          onPressed: _submit,
          child: const Text('Save'),
        ),
      ],
    );
  }
}
