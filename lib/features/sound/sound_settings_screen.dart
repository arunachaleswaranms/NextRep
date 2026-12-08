import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/dependencies.dart';
import '../../app/router/app_router.dart';
import '../../app/theme/winter_tokens.dart';
import '../../core/errors/action_result.dart';
import '../../core/errors/app_failure.dart';
import '../../domain/feedback/feedback_preferences.dart';
import '../../domain/feedback/sound_origin.dart';
import '../../shared/widgets/failure_view.dart';
import '../../shared/widgets/loading_view.dart';
import '../../shared/widgets/section_header.dart';
import '../../shared/widgets/settings_rows.dart';
import '../../shared/widgets/winter_card.dart';
import '../../shared/widgets/winter_page_scaffold.dart';
import 'sound_origin_scope.dart';
import 'sound_settings_controller.dart';
import '../../shared/widgets/winter_snack.dart';

/// The wording of Sound & Feedback (ARC_CONTROL_SPEC § 8.4, § 9.12). The
/// set names are pending the owner's Gate G decision.
abstract final class SoundCopy {
  static const title = 'Sound & Feedback';
  static const switchTitle = 'Completion sounds';
  static const switchSubtitle = 'A short sound when you complete a habit.';
  static const heading = 'Sound';
  static const turnOn = 'Turn on sounds to choose one.';
  static const help =
      "Sounds follow your phone's sound settings. They stay quiet on silent "
      'and Do Not Disturb.';
  static const saveFailed = "Couldn't save.";

  static String name(SoundTheme theme) => switch (theme) {
    SoundTheme.iceCrystal => 'Ice Crystal',
    SoundTheme.summitSpark => 'Summit Spark',
    SoundTheme.warmEmber => 'Warm Ember',
  };

  /// The preview's spoken label, e.g. "Play Ice Crystal".
  static String play(SoundTheme theme) => 'Play ${name(theme)}';
}

/// Sound & Feedback (`/settings/sound`): completion sounds on or off, and
/// which of the three sets plays. App-level, reachable in every state.
///
/// Every change is stored at once and read back; a failed write shows
/// "Couldn't save." and the stored value. A preview plays through the same
/// engine as a completion (so never while sounds are off) and a preview
/// that can't play is simply silent. Haptics have no switch here.
class SoundSettingsScreen extends ConsumerStatefulWidget {
  const SoundSettingsScreen({super.key});

  @override
  ConsumerState<SoundSettingsScreen> createState() =>
      _SoundSettingsScreenState();
}

class _SoundSettingsScreenState extends ConsumerState<SoundSettingsScreen>
    with SoundOriginScope {
  @override
  String get soundLocation => AppRoutes.soundSettings;

  @override
  void initState() {
    super.initState();
    // Loads the sounds (if on) so a preview can play straight away.
    unawaited(ref.read(completionFeedbackProvider).warmUp());
  }

  /// Stores [change]; true when it was stored.
  Future<bool> _save(
    FeedbackPreferences Function(FeedbackPreferences current) change,
  ) async {
    final result = await ref.read(soundSettingsProvider.notifier).save(change);
    if (!mounted) return false;
    if (result is ActionFailure) {
      showWinterSnack(context, SoundCopy.saveFailed);
      return false;
    }
    return true;
  }

  Future<void> _setEnabled(bool on) async {
    // Turning sounds off also drops a preview still waiting to start.
    if (!on) renewSoundOrigin();
    final saved = await _save(
      (p) => FeedbackPreferences(soundsEnabled: on, soundTheme: p.soundTheme),
    );
    if (saved && on) {
      unawaited(ref.read(completionFeedbackProvider).warmUp());
    }
  }

  /// Selecting a set stores it, then plays it once, unless the user has
  /// left this screen by the time it is stored.
  Future<void> _choose(SoundTheme theme) async {
    final origin = soundOrigin;
    final saved = await _save(
      (p) => FeedbackPreferences(
        soundsEnabled: p.soundsEnabled,
        soundTheme: theme,
      ),
    );
    if (saved) _preview(theme, origin);
  }

  /// Plays [theme] once, if this screen (as it was when the user asked,
  /// [origin]) is still the one shown when the sound would start.
  void _preview(SoundTheme theme, SoundOrigin origin) => unawaited(
    ref.read(completionFeedbackProvider).preview(theme, origin: origin),
  );

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(soundSettingsProvider);
    // Keep showing the stored state while a save re-reads it.
    final value = settings.hasError ? null : settings.value;
    if (value == null) {
      return WinterPageScaffold.state(
        title: SoundCopy.title,
        body: switch (settings) {
          AsyncError(:final error, :final stackTrace) => FailureView(
            failure: toAppFailure(error, stackTrace),
            onRetry: () => ref.invalidate(soundSettingsProvider),
          ),
          _ => const LoadingView(),
        },
      );
    }
    final colors = context.winter;
    final text = Theme.of(context).textTheme;
    final on = value.soundsEnabled;
    // Phase 13D: the shared settings rows and section header; the words,
    // keys, sets and behaviour are unchanged.
    return WinterPageScaffold(
      title: SoundCopy.title,
      children: [
        WinterCard(
          padding: const EdgeInsets.symmetric(vertical: WinterSpacing.xs),
          child: SettingsSwitchRow(
            tileKey: const ValueKey('sound-switch'),
            title: SoundCopy.switchTitle,
            description: SoundCopy.switchSubtitle,
            value: on,
            onChanged: _setEnabled,
          ),
        ),
        const SizedBox(height: WinterSpacing.lg),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: WinterSpacing.xs),
          child: SectionHeader(title: SoundCopy.heading.toUpperCase()),
        ),
        if (!on)
          Padding(
            padding: const EdgeInsets.fromLTRB(
              WinterSpacing.xs,
              WinterSpacing.xs,
              WinterSpacing.xs,
              0,
            ),
            child: Text(SoundCopy.turnOn, style: text.bodyMedium),
          ),
        const SizedBox(height: WinterSpacing.sm),
        WinterCard(
          padding: const EdgeInsets.symmetric(vertical: WinterSpacing.xs),
          child: Semantics(
            label: SoundCopy.heading,
            child: RadioGroup<SoundTheme>(
              groupValue: value.soundTheme,
              onChanged: (theme) {
                if (on && theme != null) unawaited(_choose(theme));
              },
              child: Column(
                children: [
                  for (final theme in SoundTheme.values)
                    _ThemeRow(
                      theme: theme,
                      enabled: on,
                      onPreview: () => _preview(theme, soundOrigin),
                    ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: WinterSpacing.md),
        // E65 (class C): why a sound may not be heard.
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: WinterSpacing.xs),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                Icons.do_not_disturb_on_outlined,
                size: 20,
                color: colors.textSecondary,
              ),
              const SizedBox(width: WinterSpacing.sm),
              Expanded(child: Text(SoundCopy.help, style: text.bodyMedium)),
            ],
          ),
        ),
      ],
    );
  }
}

/// One set: its radio and its preview. The preview is a separate control
/// (never merged into the radio), beside the name, or under it above 1.3×
/// text so the name keeps its width.
class _ThemeRow extends StatelessWidget {
  const _ThemeRow({
    required this.theme,
    required this.enabled,
    required this.onPreview,
  });

  final SoundTheme theme;
  final bool enabled;
  final VoidCallback onPreview;

  @override
  Widget build(BuildContext context) {
    final stacked = WinterLayout.isLargeText(context);
    final name = SoundCopy.name(theme);
    final radio = SettingsRadioRow<SoundTheme>(
      tileKey: ValueKey('sound-${theme.name}'),
      value: theme,
      enabled: enabled,
      title: name,
    );
    // One node, "Play Ice Crystal", enabled or not: never merged into the
    // radio, and announced the same in both layouts.
    Widget announced(Widget button) => Semantics(
      container: true,
      button: true,
      enabled: enabled,
      label: SoundCopy.play(theme),
      onTap: enabled ? onPreview : null,
      excludeSemantics: true,
      child: button,
    );
    if (!stacked) {
      return Row(
        children: [
          Expanded(child: radio),
          announced(
            IconButton(
              key: ValueKey('preview-${theme.name}'),
              tooltip: SoundCopy.play(theme),
              onPressed: enabled ? onPreview : null,
              icon: const Icon(Icons.play_arrow_rounded),
            ),
          ),
          const SizedBox(width: WinterSpacing.xs),
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        radio,
        Padding(
          padding: const EdgeInsetsDirectional.only(
            start: 56,
            bottom: WinterSpacing.xs,
          ),
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: announced(
              TextButton.icon(
                key: ValueKey('preview-${theme.name}'),
                onPressed: enabled ? onPreview : null,
                icon: const Icon(Icons.play_arrow_rounded),
                label: const Text('Play'),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
