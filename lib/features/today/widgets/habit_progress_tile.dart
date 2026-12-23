import 'package:flutter/material.dart';

import '../../../app/theme/winter_tokens.dart';
import '../../../domain/habit/habit.dart';
import '../../../domain/progress/day_record.dart';
import '../../../domain/progress/habit_progress_rules.dart';
import '../../../shared/formatting/habit_labels.dart';
import '../../../shared/widgets/drawn_check.dart';
import '../../../shared/widgets/habit_icon.dart';
import '../../../shared/widgets/press_feedback.dart';
import '../../../shared/widgets/value_pulse.dart';
import '../../../shared/widgets/winter_progress_bar.dart';
import '../../../shared/widgets/winter_card.dart';
import '../../weekly_focus/weekly_focus_copy.dart';
import '../../weekly_focus/weekly_focus_tile.dart';

/// One habit on the Today screen: icon, name, progress against today's
/// effective target, completion, Minimum Day marker and streak.
///
/// Binary habits: tap the row (or the check) to complete; tap again to undo.
/// Numeric habits: use the − / + buttons; reaching the target completes it.
class HabitProgressTile extends StatelessWidget {
  const HabitProgressTile({
    super.key,
    required this.entry,
    required this.onAction,
    this.streak = 0,
    this.minimum = false,
    this.enabled = true,
    this.focus = false,
  });

  final HabitDayEntry entry;
  final ValueChanged<HabitAction> onAction;

  /// Current streak in days; shown when positive.
  final int streak;

  /// Today is a Minimum Day, so [HabitDayEntry.target] is the minimum.
  final bool minimum;

  /// False when the arc is not running today; the row is read-only.
  final bool enabled;

  /// This week's Weekly Focus habit: a small "Focus" chip by the name,
  /// said in the card's label (Phase 13G). Changes nothing else.
  final bool focus;

  Habit get _habit => entry.habit;

  @override
  Widget build(BuildContext context) {
    final colors = context.winter;
    final text = Theme.of(context).textTheme;
    final progress = entry.progress;
    final completed = progress.completed;
    final numeric = _habit.type.isNumeric;
    final accent = minimum
        ? colors.recovery
        : WinterHabitAccents.of(_habit.iconKey);
    // Above 1.3× text the name and progress get the full width and the
    // controls move below them (spec § 2.7, P6): never a squeezed title.
    final stacked = WinterLayout.isLargeText(context);

    // The facts, read as one node that starts with the habit's name
    // ("Water, 3 of 8 glasses"; C-4 / C5). The flame is decoration.
    final spoken = spokenProgressLabel(
      _habit,
      progress.currentValue,
      target: entry.target,
      completed: completed,
      minimum: minimum,
      streak: streak,
    );
    final details = Semantics(
      label: focus ? '$spoken, ${WeeklyFocusCopy.chipSpoken}' : spoken,
      excludeSemantics: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (focus)
            _TitleWithFocus(title: _habit.title, style: text.titleMedium)
          else
            Text(_habit.title, style: text.titleMedium),
          const SizedBox(height: WinterSpacing.xxs),
          // Switching between Normal and Minimum changes the target (8
          // glasses → 3): the label eases over to the new target instead
          // of snapping. Keyed to the target and mode only, so an ordinary
          // + / − updates it in place without replaying the transition.
          AnimatedSwitcher(
            duration: context.motion.standard,
            switchInCurve: WinterCurves.enter,
            switchOutCurve: WinterCurves.exit,
            transitionBuilder: _targetTransition,
            layoutBuilder: (current, previous) => Stack(
              alignment: AlignmentDirectional.centerStart,
              children: [...previous, ?current],
            ),
            child: Wrap(
              key: ValueKey((entry.target, minimum)),
              spacing: WinterSpacing.sm,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                // Updated in place; a + swells it briefly, a − or an Undo
                // dips it (Phase 13C motion addendum).
                ValuePulse(
                  value: progress.currentValue,
                  child: Text(
                    progressLabel(
                      _habit,
                      progress.currentValue,
                      target: entry.target,
                      completed: completed,
                    ),
                    style: text.bodyMedium?.copyWith(
                      color: completed ? colors.textPrimary : null,
                      fontWeight: completed ? FontWeight.w600 : null,
                    ),
                  ),
                ),
                if (minimum) const _MinimumChip(),
              ],
            ),
          ),
          if (streak > 0) ...[
            const SizedBox(height: WinterSpacing.xs),
            Text(
              streakLabel(streak),
              style: text.bodySmall?.copyWith(color: colors.textSecondary),
            ),
          ],
        ],
      ),
    );
    final controls = numeric
        ? _stepper(context, accent)
        : [_check(context, accent)];
    final icon = HabitIcon(
      iconKey: _habit.iconKey,
      active: completed,
      accent: accent,
      // A count or minutes habit's badge fills towards today's target; once
      // complete, the badge's own completed fill takes over.
      fill: numeric && !completed ? progress.currentValue / entry.target : null,
    );

    // Binary habits expose done / not done as a checked state, not only
    // through the icon.
    return Semantics(
      checked: numeric ? null : completed,
      child: PressFeedback(
        enabled: enabled && !numeric,
        child: WinterCard(
          highlighted: completed,
          accent: accent,
          onTap: enabled && !numeric
              ? () => onAction(
                  completed ? HabitAction.undoCompletion : HabitAction.complete,
                )
              : null,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (stacked) ...[
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    icon,
                    const SizedBox(width: WinterSpacing.md),
                    Expanded(child: details),
                  ],
                ),
                const SizedBox(height: WinterSpacing.sm),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: controls,
                ),
              ] else
                Row(
                  children: [
                    icon,
                    const SizedBox(width: WinterSpacing.md),
                    Expanded(child: details),
                    ...controls,
                  ],
                ),
              if (numeric) ...[
                const SizedBox(height: WinterSpacing.smd),
                // Its value is already in the card's label above.
                ExcludeSemantics(
                  child: WinterProgressBar(
                    value: progress.currentValue / entry.target,
                    semanticsLabel: '${_habit.title} progress',
                    color: accent,
                    backgroundColor: colors.surfaceElevated.withValues(
                      alpha: 0.7,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  /// A short fade with a slight rise, for a change of target.
  static Widget _targetTransition(Widget child, Animation<double> animation) =>
      FadeTransition(
        opacity: animation,
        child: SlideTransition(
          position: Tween(
            begin: const Offset(0, 0.25),
            end: Offset.zero,
          ).animate(animation),
          child: child,
        ),
      );

  Widget _check(BuildContext context, Color accent) {
    final colors = context.winter;
    final completed = entry.progress.completed;
    return IconButton(
      tooltip: completed ? 'Undo ${_habit.title}' : 'Complete ${_habit.title}',
      onPressed: enabled
          ? () => onAction(
              completed ? HabitAction.undoCompletion : HabitAction.complete,
            )
          : null,
      iconSize: 32,
      // The ring fills and the tick draws itself once the completion is
      // saved; Undo clears it (Phase 13C motion addendum).
      icon: DrawnCheck(
        checked: completed,
        color: accent,
        ringColor: colors.textSecondary,
        tickColor: colors.background,
      ),
    );
  }

  List<Widget> _stepper(BuildContext context, Color accent) {
    final colors = context.winter;
    final value = entry.progress.currentValue;
    final canDecrease = enabled && value > 0;
    final canIncrease = enabled && value < entry.target;
    return [
      PressFeedback(
        enabled: canDecrease,
        scale: 0.9,
        child: IconButton.filledTonal(
          tooltip: 'Decrease ${_habit.title}',
          style: IconButton.styleFrom(
            backgroundColor: colors.surfaceElevated,
            foregroundColor: colors.textPrimary,
          ),
          onPressed: canDecrease ? () => onAction(HabitAction.decrement) : null,
          icon: const Icon(Icons.remove_rounded),
        ),
      ),
      const SizedBox(width: WinterSpacing.xs),
      PressFeedback(
        enabled: canIncrease,
        scale: 0.9,
        child: IconButton.filled(
          tooltip: 'Add to ${_habit.title}',
          style: IconButton.styleFrom(
            backgroundColor: accent.withValues(alpha: 0.85),
            foregroundColor: colors.background,
            // At the target the button rests as a "done" mark.
            disabledBackgroundColor: accent.withValues(alpha: 0.18),
            disabledForegroundColor: accent,
          ),
          onPressed: canIncrease ? () => onAction(HabitAction.increment) : null,
          icon: entry.progress.completed
              ? const Icon(Icons.check_rounded)
              : const Icon(Icons.add_rounded),
        ),
      ),
    ];
  }
}

class _MinimumChip extends StatelessWidget {
  const _MinimumChip();

  @override
  Widget build(BuildContext context) {
    final color = context.winter.recovery;
    return Text(
      'MINIMUM',
      style: Theme.of(context).textTheme.labelSmall?.copyWith(
        color: color,
        fontWeight: FontWeight.w800,
        letterSpacing: 1.2,
      ),
    );
  }
}

/// A habit's name and, after it, the Weekly Focus chip; the chip moves to
/// the next line rather than squeezing a long name (Phase 13G).
class _TitleWithFocus extends StatelessWidget {
  const _TitleWithFocus({required this.title, required this.style});

  final String title;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: WinterSpacing.sm,
    runSpacing: WinterSpacing.xxs,
    crossAxisAlignment: WrapCrossAlignment.center,
    children: [
      Text(title, style: style),
      const WeeklyFocusChip(),
    ],
  );
}
