import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/dependencies.dart';
import '../../app/theme/winter_tokens.dart';
import '../../shared/widgets/winter_snack.dart';

/// Whether a reminder was turned on and notifications still weren't
/// allowed during this app session (Phase 13D). Android stops showing its
/// prompt after repeated refusals, and doesn't say in advance whether it
/// will, so after one refusal the rationale leads with system settings
/// instead of a possible prompt. Kept in memory only: a fresh launch
/// starts from the conditional "may ask" wording again, which never
/// promises a prompt either (F1).
final notificationPromptRefusedProvider =
    NotifierProvider<NotificationPromptRefused, bool>(
      NotificationPromptRefused.new,
    );

class NotificationPromptRefused extends Notifier<bool> {
  @override
  bool build() => false;

  void refused() => state = true;

  void allowed() => state = false;
}

/// Copy for the notification permission (spec § 2.22, § 5.3; D7).
abstract final class NotificationCopy {
  /// Before a reminder is turned on, where the platform has a runtime
  /// prompt (Android 13+, iOS) or where that couldn't be determined. It
  /// never promises a prompt: the system may not show one (it stops after
  /// earlier refusals, and NextRep can't tell in advance), so it also
  /// names the settings route (Phase 13D, F1).
  static String rationale(TargetPlatform platform) =>
      platform == TargetPlatform.iOS ? rationaleIOS : rationaleAndroid;

  static const rationaleAndroid =
      'NextRep needs notification permission to show this reminder. '
      'Android may ask you to allow it. You can also enable notifications '
      'in system settings.';

  static const rationaleIOS =
      'NextRep needs notification permission to show this reminder. '
      'iOS may ask you to allow it. You can also enable notifications in '
      'the Settings app.';

  /// Where no prompt can be expected (Android 7–12, or a refusal this
  /// session): the setting to change, with no mention of a prompt.
  static const settingsRequired =
      'Notifications are off for NextRep. You can turn them on in system '
      'settings.';

  /// E54, unchanged: a reminder is on but notifications aren't allowed.
  static const offWhileOn =
      'Notifications are turned off for NextRep in system settings, so '
      "reminders can't appear.";

  static const openSettings = 'Open notification settings';

  /// When the settings page couldn't be opened.
  static const settingsUnavailable =
      "Couldn't open system settings. Open your phone's Settings, then "
      'Apps, NextRep, Notifications.';
}

/// The notification rationale beside one reminder switch while
/// notifications aren't allowed and that reminder is off (D7): either the
/// conditional "may ask you … you can also enable notifications in system
/// settings" sentence, or, where no prompt can be expected, where to turn
/// notifications on. Wherever the platform can open NextRep's notification
/// settings, the button to do so is offered in both cases (F1), so the
/// settings route is there even if the system shows no prompt. It never
/// asks for anything by itself; the switch does that, as before.
class NotificationRationale extends ConsumerWidget {
  const NotificationRationale({
    super.key,
    required this.promptAvailable,
    this.settingsAction = true,
  });

  /// The platform can show a prompt (Android 13+, iOS), or it couldn't be
  /// determined. Even then the system may not show one.
  final bool promptAvailable;

  /// Whether this note offers "Open notification settings". False only
  /// where the same screen already offers it for the same state (Focus
  /// Guard's Notifications step).
  final bool settingsAction;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final refused = ref.watch(notificationPromptRefusedProvider);
    final mayAsk = promptAvailable && !refused;
    return NotificationNote(
      message: mayAsk
          ? NotificationCopy.rationale(defaultTargetPlatform)
          : NotificationCopy.settingsRequired,
      icon: Icons.notifications_none_rounded,
      offerSettings: settingsAction,
    );
  }
}

/// A short notification note inside a settings card: an icon and the text
/// (read together), and optionally "Open notification settings" where the
/// platform can open it. The note is always shown in full.
class NotificationNote extends ConsumerWidget {
  const NotificationNote({
    super.key,
    required this.message,
    required this.icon,
    this.offerSettings = false,
    this.warning = false,
  });

  final String message;
  final IconData icon;
  final bool offerSettings;
  final bool warning;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.winter;
    final text = Theme.of(context).textTheme;
    final settings = ref.watch(systemSettingsProvider);
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        WinterSpacing.md,
        0,
        WinterSpacing.md,
        WinterSpacing.sm,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            container: true,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  icon,
                  size: 20,
                  color: warning ? colors.warning : colors.accentSecondary,
                ),
                const SizedBox(width: WinterSpacing.sm),
                Expanded(child: Text(message, style: text.bodyMedium)),
              ],
            ),
          ),
          if (offerSettings && settings.supported)
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: TextButton.icon(
                onPressed: () => openNotificationSettings(context, ref),
                icon: const Icon(Icons.open_in_new_rounded),
                label: const Text(NotificationCopy.openSettings),
              ),
            ),
        ],
      ),
    );
  }
}

/// Opens NextRep's notification settings on the user's tap (J3). Opening
/// it proves nothing: the screen re-reads the permission when the app
/// resumes. If no page opens, says where to find it.
Future<void> openNotificationSettings(
  BuildContext context,
  WidgetRef ref,
) async {
  final opened = await ref
      .read(systemSettingsProvider)
      .openNotificationSettings();
  if (opened || !context.mounted) return;
  showWinterSnack(context, NotificationCopy.settingsUnavailable);
}
