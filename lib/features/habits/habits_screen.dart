import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/router/app_router.dart';
import '../../app/theme/winter_tokens.dart';
import '../../core/errors/action_result.dart';
import '../../core/errors/app_failure.dart';
import '../../domain/habit/habit.dart';
import '../../domain/habit/habit_config.dart';
import '../../domain/habit/habit_edit.dart';
import '../../domain/progress/habit_tracking_service.dart';
import '../../shared/formatting/failure_messages.dart';
import '../../shared/formatting/habit_labels.dart';
import '../../shared/help/help_topics.dart';
import '../../shared/widgets/contextual_help.dart';
import '../../shared/widgets/failure_view.dart';
import '../../shared/widgets/habit_icon.dart';
import '../../shared/widgets/loading_view.dart';
import '../../shared/widgets/winter_background.dart';
import '../../shared/widgets/winter_card.dart';
import '../arc_pause/pause_actions.dart';
import '../arc_pause/pause_labels.dart';
import '../arc_pause/pause_sheet.dart';
import '../arc_restart/restart_actions.dart';
import '../arc_restart/restart_labels.dart';
import 'habits_controller.dart';
import 'widgets/habit_edit_sheet.dart';
import '../../shared/widgets/winter_snack.dart';

/// Edit habits after the arc has started. Renames apply now; goals and
/// on/off apply from tomorrow, so today keeps the setup it started with.
class HabitsScreen extends ConsumerWidget {
  const HabitsScreen({super.key});

  Future<void> _apply(
    BuildContext context,
    WidgetRef ref,
    String habitId,
    HabitEdit edit,
  ) async {
    final result = await ref
        .read(habitsControllerProvider.notifier)
        .edit(habitId, edit);
    if (!context.mounted) return;
    final waits =
        ref.read(habitsControllerProvider).value?.waitsForResume ?? false;
    final message = switch (result) {
      ActionSuccess(:final value) when value.configFrom != null =>
        waits
            ? 'Saved. Applies on your next challenge day.'
            : 'Saved. Applies from tomorrow.',
      ActionSuccess(:final value) when value.renamed => 'Renamed.',
      ActionSuccess() => 'No changes.',
      ActionFailure(:final failure) => userMessageFor(failure),
    };
    showWinterSnack(context, message);
  }

  Future<void> _openEditor(
    BuildContext context,
    WidgetRef ref,
    HabitSetting setting,
    bool configEditable,
  ) async {
    final edit = await HabitEditSheet.show(
      context,
      setting,
      configEditable: configEditable,
    );
    if (edit != null && context.mounted) {
      await _apply(context, ref, setting.habit.id, edit);
    }
  }

  /// "Pause Arc" from the Habits screen (spec § 9.6 entry points).
  Future<void> _openPause(
    BuildContext context,
    WidgetRef ref,
    int sessionId,
  ) async {
    final result = await PauseArcSheet.show(context, sessionId);
    if (result == PauseSheetResult.openFocusGuard && context.mounted) {
      await context.push(AppRoutes.focusGuard);
    }
    // A pause scheduled from here changes what an edit waits for. The screen
    // may have closed with the sheet ("Open Water", a tapped reminder).
    if (context.mounted) ref.invalidate(habitsControllerProvider);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(habitsControllerProvider);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Your habits'),
        actions: const [ContextualHelpButton(topic: HelpTopics.editingHabits)],
      ),
      body: WinterBackground(
        // Keeps the last card clear of the system gesture bar.
        child: SafeArea(
          top: false,
          child: switch (settings) {
            AsyncData(:final value) => _content(context, ref, value),
            AsyncError(:final error, :final stackTrace) => FailureView(
              failure: toAppFailure(error, stackTrace),
              onRetry: () => ref.invalidate(habitsControllerProvider),
            ),
            _ => const LoadingView(),
          },
        ),
      ),
    );
  }

  Widget _content(BuildContext context, WidgetRef ref, HabitSettings value) {
    final colors = context.winter;
    final text = Theme.of(context).textTheme;
    // E31: the paused, last-day and read-only variants are restrictions
    // and stay (class C); the default one is in "About editing habits"
    // (Phase 13D, class B).
    final restriction = value.pausedToday
        ? PausedCopy.habitsReadOnly
        : value.configEditable && value.waitsForResume
        ? 'Your Arc is paused from tomorrow. Goal and on/off changes '
              'apply when you resume, so today stays as it began. '
              'Renames apply now. Past days keep the goals they had.'
        : value.configEditable
        ? null
        : value.editable
        ? 'Today is the last day of your Winter Arc, so goals can no '
              'longer change. You can still rename habits.'
        : 'Habits can no longer be edited.';
    return ListView(
      padding: const EdgeInsets.all(WinterSpacing.lg),
      children: [
        if (restriction != null) ...[
          Text(restriction, style: text.bodyMedium),
          const SizedBox(height: WinterSpacing.md),
        ],
        for (final setting in value.habits) ...[
          WinterCard(
            key: ValueKey(setting.habit.id),
            highlighted: setting.config.enabled,
            accent: WinterHabitAccents.of(setting.habit.iconKey),
            onTap: value.editable
                ? () => _openEditor(context, ref, setting, value.configEditable)
                : null,
            child: Row(
              children: [
                HabitIcon(iconKey: setting.habit.iconKey),
                const SizedBox(width: WinterSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(setting.habit.title, style: text.titleMedium),
                      const SizedBox(height: WinterSpacing.xxs),
                      Text(
                        setting.config.enabled
                            ? _goals(setting.habit, setting.config)
                            : 'Off today',
                        style: text.bodyMedium,
                      ),
                      if (setting.hasPendingChange)
                        Text(
                          _pending(
                            setting.habit,
                            setting.upcoming!,
                            waitsForResume: value.waitsForResume,
                          ),
                          style: text.bodySmall?.copyWith(
                            color: colors.accentSecondary,
                          ),
                        ),
                    ],
                  ),
                ),
                Semantics(
                  label: value.waitsForResume
                      ? '${setting.habit.title} when you resume'
                      : '${setting.habit.title} from tomorrow',
                  child: Switch(
                    value: setting.editable.enabled,
                    onChanged: value.configEditable
                        ? (enabled) => _apply(
                            context,
                            ref,
                            setting.habit.id,
                            HabitEdit(enabled: enabled),
                          )
                        : null,
                  ),
                ),
                Icon(
                  Icons.edit_outlined,
                  size: 18,
                  color: colors.textSecondary,
                ),
              ],
            ),
          ),
          const SizedBox(height: WinterSpacing.sm),
        ],
        if (ref.watch(pauseEntryProvider).value case final sessionId?
            when sessionId == value.sessionId) ...[
          const SizedBox(height: WinterSpacing.sm),
          Center(
            child: TextButton.icon(
              onPressed: () => _openPause(context, ref, sessionId),
              icon: const Icon(Icons.ac_unit_rounded),
              label: const Text(PauseCopy.menuItem),
            ),
          ),
        ],
        // Restart with this setup (spec § 9.9): the active arc, running,
        // scheduled to pause or paused. Seasonal: "Start a Rolling Arc".
        if (ref.watch(restartEntryProvider).value case final session?
            when session.id == value.sessionId) ...[
          const SizedBox(height: WinterSpacing.xs),
          Center(
            child: TextButton.icon(
              onPressed: () => context.push(AppRoutes.restartArc(session.id)),
              icon: const Icon(Icons.restart_alt_rounded),
              label: Text(RestartCopy.entry(session)),
            ),
          ),
        ],
      ],
    );
  }

  static String _goals(Habit habit, HabitConfig config) => switch (habit.type) {
    HabitType.count || HabitType.duration =>
      '${targetLabel(habit, config.target)} · Minimum '
          '${targetLabel(habit, config.minimumTarget)}',
    HabitType.timeBefore => '${targetLabel(habit, config.target)} · every day',
    HabitType.binary => 'Daily goal',
  };

  /// What waits for the next challenge day: tomorrow, or the day the Arc
  /// resumes when a pause starts tomorrow (spec § 5.2 F7a).
  static String _pending(
    Habit habit,
    HabitConfig upcoming, {
    required bool waitsForResume,
  }) => switch ((upcoming.enabled, waitsForResume)) {
    (false, false) => 'Off from tomorrow',
    (false, true) => 'Off when you resume',
    (true, false) => 'From tomorrow: ${_goals(habit, upcoming)}',
    (true, true) => 'When you resume: ${_goals(habit, upcoming)}',
  };
}
