import 'package:flutter/material.dart';

import '../../../app/draft_guard.dart';
import '../../../app/theme/winter_tokens.dart';
import '../../../domain/habit/habit.dart';
import '../../../domain/habit/habit_edit.dart';
import '../../../domain/progress/habit_tracking_service.dart';
import '../../../shared/help/help_topics.dart';
import '../../../shared/widgets/clock_time_picker.dart';
import '../../../shared/widgets/contextual_help.dart';
import '../../../shared/formatting/habit_labels.dart';
import '../../../shared/widgets/winter_focus_ring.dart';
import '../../../shared/widgets/winter_snack.dart';

/// Edits a habit's name and goals. Pops the [HabitEdit] to save, or null.
///
/// Goals start from the configuration that applies next (including an edit
/// already made today). Without [configEditable] (the arc's last day) only
/// the name can change.
class HabitEditSheet extends StatefulWidget {
  const HabitEditSheet({
    super.key,
    required this.setting,
    this.configEditable = true,
  });

  final HabitSetting setting;
  final bool configEditable;

  static Future<HabitEdit?> show(
    BuildContext context,
    HabitSetting setting, {
    bool configEditable = true,
  }) => showModalBottomSheet<HabitEdit>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    backgroundColor: context.winter.surface,
    builder: (_) =>
        HabitEditSheet(setting: setting, configEditable: configEditable),
  );

  @override
  State<HabitEditSheet> createState() => _HabitEditSheetState();
}

class _HabitEditSheetState extends State<HabitEditSheet> with KeepsDraft {
  @override
  bool get unsaved =>
      _title.text != widget.setting.habit.title ||
      _target != widget.setting.editable.target ||
      _minimum != widget.setting.editable.minimumTarget;

  late final _title = TextEditingController(text: widget.setting.habit.title);
  late int _target = widget.setting.editable.target;
  late int _minimum = widget.setting.editable.minimumTarget;
  bool get _goalsEditable => widget.configEditable;

  int get _step => widget.setting.habit.type.step;
  int get _max => HabitEditRules.maxTargetFor(widget.setting.habit.type);

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  void _setTarget(int value) => setState(() {
    _target = value.clamp(_step, _max);
    if (_minimum > _target) _minimum = _target;
  });

  void _setMinimum(int value) =>
      setState(() => _minimum = value.clamp(_step, _target));

  Future<void> _pickGoalTime() async {
    final current = NightTime.fromValue(_target);
    final picked = await showClockTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: current.hour, minute: current.minute),
      heading: 'Goal: before',
    );
    if (picked == null || !mounted) return;
    final time = NightTime.tryClock(picked.hour, picked.minute);
    if (time == null) {
      showWinterSnack(context, 'Pick a time between 18:00 and 05:59.');
      return;
    }
    setState(() => _target = _minimum = time.value);
  }

  void _save() {
    final habit = widget.setting.habit;
    final goals = habit.type != HabitType.binary && _goalsEditable;
    Navigator.of(context).pop(
      HabitEdit(
        title: _title.text,
        target: goals ? _target : null,
        // A clock-time habit keeps one target on Minimum Days too.
        minimumTarget: goals
            ? (habit.type.isClockTime ? _target : _minimum)
            : null,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.winter;
    final text = Theme.of(context).textTheme;
    final habit = widget.setting.habit;
    final unit = habit.unit ?? '';
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            WinterSpacing.lg,
            0,
            WinterSpacing.lg,
            WinterSpacing.lg,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text('Edit habit', style: text.headlineSmall),
                  ),
                  // E13 and E32 (Phase 13D, class B; PHASE_13C.md § 14.1).
                  const ContextualHelpButton(topic: HelpTopics.editingHabits),
                ],
              ),
              const SizedBox(height: WinterSpacing.md),
              TextField(
                controller: _title,
                maxLength: HabitEditRules.maxTitleLength,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(labelText: 'Name'),
              ),
              if (habit.type.isClockTime) ...[
                const SizedBox(height: WinterSpacing.sm),
                Semantics(
                  button: _goalsEditable,
                  label: 'Goal time, before ${clockLabel(_target)}',
                  onTap: _goalsEditable ? _pickGoalTime : null,
                  excludeSemantics: true,
                  // Keyboard focus as the ring (R1), just outside the
                  // tile's text, which reaches its edges.
                  child: WinterFocusRing(
                    builder: (context, focusNode, ring) => WinterRingOverlay(
                      ring: ring,
                      borderRadius: BorderRadius.circular(WinterRadii.xs),
                      outset: const EdgeInsets.symmetric(
                        horizontal: WinterSpacing.xs,
                      ),
                      child: ListTile(
                        focusNode: focusNode,
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Goal: before'),
                        trailing: Text(
                          clockLabel(_target),
                          style: text.titleMedium,
                        ),
                        onTap: _goalsEditable ? _pickGoalTime : null,
                      ),
                    ),
                  ),
                ),
                // E32 is in "About editing habits" (Phase 13D, as PHASE_13C.md
                // § 14 handed over).
              ] else if (habit.type.isNumeric) ...[
                const SizedBox(height: WinterSpacing.sm),
                _Stepper(
                  label: 'Daily goal',
                  value: '$_target $unit'.trimRight(),
                  onMinus: _goalsEditable && _target > _step
                      ? () => _setTarget(_target - _step)
                      : null,
                  onPlus: _goalsEditable && _target < _max
                      ? () => _setTarget(_target + _step)
                      : null,
                ),
                const SizedBox(height: WinterSpacing.sm),
                _Stepper(
                  label: 'Minimum Day goal',
                  value: '$_minimum $unit'.trimRight(),
                  accent: colors.recovery,
                  onMinus: _goalsEditable && _minimum > _step
                      ? () => _setMinimum(_minimum - _step)
                      : null,
                  onPlus: _goalsEditable && _minimum < _target
                      ? () => _setMinimum(_minimum + _step)
                      : null,
                ),
              ],
              // E13 is in "About editing habits" (Phase 13D, class B). E33
              // stays here, at the decision (class C).
              const SizedBox(height: WinterSpacing.md),
              Text(
                _goalsEditable
                    ? 'A new name applies now. Goal changes start tomorrow; '
                          'today and past days keep the goals they had.'
                    : 'Today is the last day, so goals can no longer change. '
                          'You can still rename this habit.',
                style: text.bodySmall?.copyWith(color: colors.textSecondary),
              ),
              const SizedBox(height: WinterSpacing.lg),
              FilledButton(onPressed: _save, child: const Text('Save')),
            ],
          ),
        ),
      ),
    );
  }
}

class _Stepper extends StatelessWidget {
  const _Stepper({
    required this.label,
    required this.value,
    required this.onMinus,
    required this.onPlus,
    this.accent,
  });

  final String label;
  final String value;
  final VoidCallback? onMinus;
  final VoidCallback? onPlus;
  final Color? accent;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    // One node reads "Daily goal, 8 glasses", like the setup form's (Phase
    // 13C, C6); the visible texts aren't read twice. The buttons stay their
    // own nodes, so each step remains an accessibility action.
    return Semantics(
      container: true,
      label: '$label, $value',
      child: Row(
        children: [
          Expanded(
            child: ExcludeSemantics(child: Text(label, style: text.bodyLarge)),
          ),
          IconButton.filledTonal(
            tooltip: 'Decrease $label',
            onPressed: onMinus,
            icon: const Icon(Icons.remove_rounded),
          ),
          SizedBox(
            width: 96,
            child: ExcludeSemantics(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  value,
                  textAlign: TextAlign.center,
                  style: text.titleMedium?.copyWith(color: accent),
                ),
              ),
            ),
          ),
          IconButton.filledTonal(
            tooltip: 'Increase $label',
            onPressed: onPlus,
            icon: const Icon(Icons.add_rounded),
          ),
        ],
      ),
    );
  }
}
