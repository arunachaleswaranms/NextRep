import 'package:flutter/material.dart';

import '../../app/theme/winter_text.dart';
import '../../app/theme/winter_tokens.dart';
import '../../core/errors/action_result.dart';
import '../../core/errors/app_failure.dart';
import '../../domain/reminder/reminder_preferences.dart';
import '../../shared/formatting/failure_messages.dart';
import '../../shared/widgets/settings_rows.dart';
import '../../shared/widgets/winter_focus_ring.dart';

/// Hydration Coach's active hours, edited as one change (spec § 2.23,
/// § 7.6; D6): Start and End are a local draft, Save checks the whole
/// window against [HydrationWindow]'s existing rule (same day, 8 to 18
/// hours) and stores it once; Cancel, back, Esc, a drag down or a tap
/// outside store nothing. Nothing is saved after only one of the two
/// times is chosen.
class ActiveHoursSheet extends StatefulWidget {
  const ActiveHoursSheet({
    super.key,
    required this.initial,
    required this.save,
  });

  /// The stored window the draft starts from.
  final HydrationWindow initial;

  /// Stores the window through the existing settings operation. Called at
  /// most once per Save; never while one is in flight.
  final Future<ActionResult<Object?>> Function(HydrationWindow window) save;

  /// Opens the sheet. Completes with the saved window, or null when it
  /// closed without saving.
  static Future<HydrationWindow?> show(
    BuildContext context, {
    required HydrationWindow initial,
    required Future<ActionResult<Object?>> Function(HydrationWindow) save,
  }) => showModalBottomSheet<HydrationWindow>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    backgroundColor: context.winter.surface,
    constraints: BoxConstraints(
      maxHeight: MediaQuery.sizeOf(context).height * 0.9,
    ),
    sheetAnimationStyle: context.motion.reduced
        ? AnimationStyle.noAnimation
        : null,
    builder: (_) => ActiveHoursSheet(initial: initial, save: save),
  );

  @override
  State<ActiveHoursSheet> createState() => _ActiveHoursSheetState();
}

class _ActiveHoursSheetState extends State<ActiveHoursSheet> {
  late ReminderTime _start = widget.initial.start;
  late ReminderTime _end = widget.initial.end;
  String? _error;
  bool _saving = false;

  String _format(ReminderTime time) =>
      TimeOfDay(hour: time.hour, minute: time.minute).format(context);

  Future<ReminderTime?> _pick(ReminderTime current, String helpText) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: current.hour, minute: current.minute),
      helpText: helpText,
    );
    if (picked == null || !mounted) return null;
    return ReminderTime(picked.hour, picked.minute);
  }

  Future<void> _pickStart() async {
    final time = await _pick(_start, ActiveHoursCopy.startPicker);
    if (time != null) {
      setState(() {
        _start = time;
        _error = null;
      });
    }
  }

  Future<void> _pickEnd() async {
    final time = await _pick(_end, ActiveHoursCopy.endPicker);
    if (time != null) {
      setState(() {
        _end = time;
        _error = null;
      });
    }
  }

  Future<void> _save() async {
    if (_saving) return; // a second tap while the first is saving
    final window = HydrationWindow.tryCreate(_start, _end);
    if (window == null) {
      setState(
        () => _error = userMessageFor(
          const DomainFailure(DomainRule.invalidHydrationWindow, ''),
        ),
      );
      return;
    }
    if (window == widget.initial) {
      Navigator.of(context).pop(); // nothing changed: nothing to store
      return;
    }
    setState(() => _saving = true);
    final result = await widget.save(window);
    if (!mounted) return;
    switch (result) {
      case ActionSuccess():
        Navigator.of(context).pop(window);
      case ActionFailure(:final failure):
        setState(() {
          _saving = false;
          _error = userMessageFor(failure);
        });
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final colors = context.winter;
    return PopScope(
      // While the one save is in flight the sheet stays, so its outcome is
      // shown where it was asked for.
      canPop: !_saving,
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            WinterSpacing.gutterComfortable - WinterSpacing.md,
            0,
            WinterSpacing.gutterComfortable - WinterSpacing.md,
            WinterSpacing.md,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: WinterSpacing.md,
                ),
                child: _Heading(ActiveHoursCopy.title, style: text.titleLarge),
              ),
              const SizedBox(height: WinterSpacing.xs),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: WinterSpacing.md,
                ),
                child: Text(ActiveHoursCopy.rule, style: text.bodyMedium),
              ),
              const SizedBox(height: WinterSpacing.sm),
              SettingsNavRow(
                key: const ValueKey('active-hours-start'),
                title: ActiveHoursCopy.start,
                status: _format(_start),
                leading: const Icon(Icons.wb_twilight_rounded),
                onTap: _saving ? null : _pickStart,
              ),
              SettingsNavRow(
                key: const ValueKey('active-hours-end'),
                title: ActiveHoursCopy.end,
                status: _format(_end),
                leading: const Icon(Icons.nights_stay_outlined),
                onTap: _saving ? null : _pickEnd,
              ),
              if (_error case final error?)
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    WinterSpacing.md,
                    WinterSpacing.sm,
                    WinterSpacing.md,
                    0,
                  ),
                  child: Semantics(
                    liveRegion: true,
                    container: true,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.error_outline_rounded,
                          color: colors.warning,
                        ),
                        const SizedBox(width: WinterSpacing.sm),
                        Expanded(child: Text(error, style: text.bodyMedium)),
                      ],
                    ),
                  ),
                ),
              const SizedBox(height: WinterSpacing.md),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: WinterSpacing.md,
                ),
                child: OverflowBar(
                  alignment: MainAxisAlignment.end,
                  spacing: WinterSpacing.sm,
                  overflowSpacing: WinterSpacing.sm,
                  overflowAlignment: OverflowBarAlignment.end,
                  children: [
                    TextButton(
                      onPressed: _saving
                          ? null
                          : () => Navigator.of(context).pop(),
                      child: const Text('Cancel'),
                    ),
                    FilledButton(
                      style: context.buttons.compact,
                      onPressed: _saving ? null : _save,
                      child: Text(_saving ? 'Saving…' : 'Save'),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The sheet's copy (Phase 13D, new; owner sign-off D12).
abstract final class ActiveHoursCopy {
  static const title = 'Active hours';
  static const rule =
      'Hydration Coach only nudges between these times, on the same day.';
  static const start = 'Start';
  static const end = 'End';
  static const startPicker = 'Active from';
  static const endPicker = 'Active until';
}

/// The sheet's heading: a header that takes focus when the sheet opens, so
/// a screen reader and a keyboard start on it (as in the help sheet).
class _Heading extends StatelessWidget {
  const _Heading(this.title, {required this.style});

  final String title;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    header: true,
    child: WinterFocusRing(
      builder: (context, focusNode, ring) => DecoratedBox(
        position: DecorationPosition.foreground,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(WinterRadii.xs),
          border: ring == null ? null : Border.fromBorderSide(ring),
        ),
        child: Focus(
          focusNode: focusNode,
          autofocus: true,
          child: Text(title, style: style),
        ),
      ),
    ),
  );
}
