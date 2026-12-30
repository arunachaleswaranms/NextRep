import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/draft_guard.dart';
import '../../app/theme/winter_text.dart';
import '../../app/theme/winter_tokens.dart';
import '../../core/errors/app_failure.dart';
import '../../domain/habit/habit.dart';
import '../../domain/weekly_focus/weekly_focus.dart';
import '../../shared/widgets/settings_rows.dart';
import '../../shared/widgets/winter_focus_ring.dart';
import '../../shared/widgets/winter_snack.dart';
import 'weekly_focus_copy.dart';
import 'weekly_focus_state.dart';

/// What the picker did when it closed.
sealed class WeeklyFocusSheetResult {
  const WeeklyFocusSheetResult();
}

/// [habit] is now the week's focus (stored, or already stored).
final class WeeklyFocusSaved extends WeeklyFocusSheetResult {
  const WeeklyFocusSaved(this.habit);

  final Habit habit;
}

/// The week's focus is cleared (a cleared row, or there was none).
final class WeeklyFocusCleared extends WeeklyFocusSheetResult {
  const WeeklyFocusCleared();
}

/// Opens the picker for [model] from Today or the Weekly Review, and
/// confirms a stored change with a short message. Save and Clear go
/// through [WeeklyFocusActions] (the canonical service) only.
Future<void> openWeeklyFocusPicker(
  BuildContext context,
  WidgetRef ref,
  WeeklyFocusPickerModel model,
) async {
  final actions = WeeklyFocusActions(ref);
  final result = await WeeklyFocusSheet.show(
    context,
    model: model,
    choose: (habitId) => actions.choose(
      sessionId: model.sessionId,
      week: model.weekNumber,
      habitId: habitId,
    ),
    clear: () =>
        actions.clear(sessionId: model.sessionId, week: model.weekNumber),
  );
  if (!context.mounted) return;
  switch (result) {
    case WeeklyFocusSaved(:final habit):
      showWinterSnack(
        context,
        WeeklyFocusCopy.saved(model.weekNumber, habit.title),
      );
    case WeeklyFocusCleared():
      showWinterSnack(context, WeeklyFocusCopy.cleared(model.weekNumber));
    case null:
      break; // closed without a change: nothing was written
  }
}

/// The Weekly Focus picker (WEEKLY_FOCUS_SPEC § 7.2; Phase 13G): one
/// sheet for Today and the current Weekly Review.
///
/// The selection is a **draft**: opening, selecting, Close, Back, Esc, a
/// drag down, a tap outside or the handle's "Dismiss" write nothing. Only
/// Save focus or Clear focus write, once per tap, for the Arc and week
/// the sheet showed ([WeeklyFocusPickerModel.sessionId],
/// [WeeklyFocusPickerModel.weekNumber]); the service decides inside its
/// transaction and refuses a stale request.
///
/// While a request is in flight the sheet can't be dismissed by any route
/// (the Phase 13D save-sheet protections): both actions and Close are
/// disabled, [PopScope] holds Back, Esc and a tap outside, vertical drags
/// are absorbed, and the sheet draws its own handle, whose "Dismiss"
/// action asks the route. Success closes the sheet; a refusal says why and
/// writes nothing; a storage error keeps the draft for a deliberate retry.
class WeeklyFocusSheet extends StatefulWidget {
  const WeeklyFocusSheet({
    super.key,
    required this.model,
    required this.choose,
    required this.clear,
  });

  final WeeklyFocusPickerModel model;

  /// Stores habit `habitId` as the week's focus. Called at most once per
  /// Save tap; never while a request is in flight.
  final Future<WeeklyFocusOutcome> Function(String habitId) choose;

  /// Clears the week's focus. Called at most once per Clear tap.
  final Future<WeeklyFocusOutcome> Function() clear;

  static Future<WeeklyFocusSheetResult?> show(
    BuildContext context, {
    required WeeklyFocusPickerModel model,
    required Future<WeeklyFocusOutcome> Function(String habitId) choose,
    required Future<WeeklyFocusOutcome> Function() clear,
  }) => showModalBottomSheet<WeeklyFocusSheetResult>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    // The sheet draws its own handle (see the class comment).
    showDragHandle: false,
    backgroundColor: context.winter.surface,
    constraints: BoxConstraints(
      maxHeight: MediaQuery.sizeOf(context).height * 0.9,
    ),
    sheetAnimationStyle: context.motion.reduced
        ? AnimationStyle.noAnimation
        : null,
    builder: (_) =>
        WeeklyFocusSheet(model: model, choose: choose, clear: clear),
  );

  @override
  State<WeeklyFocusSheet> createState() => _WeeklyFocusSheetState();
}

enum _Busy { none, saving, clearing }

class _WeeklyFocusSheetState extends State<WeeklyFocusSheet> with KeepsDraft {
  @override
  bool get unsaved => _inFlight || _draft != _model.initialDraft;

  late String? _draft = widget.model.initialDraft;
  _Busy _busy = _Busy.none;
  String? _message;

  /// After a refusal that no retry from this sheet can fix (the week or
  /// the Arc changed, a pause began): only Close remains.
  bool _closedForChanges = false;

  bool get _inFlight => _busy != _Busy.none;

  WeeklyFocusPickerModel get _model => widget.model;

  Habit? _habit(String? id) {
    for (final habit in _model.habits) {
      if (habit.id == id) return habit;
    }
    return null;
  }

  Future<void> _save() async {
    final habit = _habit(_draft);
    if (_inFlight || habit == null) return; // a second tap while saving
    await _run(_Busy.saving, () => widget.choose(habit.id), (_) {
      return WeeklyFocusSaved(habit);
    });
  }

  Future<void> _clear() async {
    if (_inFlight) return;
    await _run(_Busy.clearing, widget.clear, (_) => const WeeklyFocusCleared());
  }

  Future<void> _run(
    _Busy busy,
    Future<WeeklyFocusOutcome> Function() request,
    WeeklyFocusSheetResult Function(WeeklyFocusChange) done,
  ) async {
    setState(() {
      _busy = busy;
      _message = null;
    });
    final outcome = await request();
    if (!mounted) return;
    switch (outcome) {
      case WeeklyFocusDone(:final change):
        Navigator.of(context).pop(done(change));
      case WeeklyFocusBlocked(:final refused):
        setState(() {
          _busy = _Busy.none;
          _closedForChanges = switch (refused.blocker) {
            WeeklyFocusBlocker.notActive ||
            WeeklyFocusBlocker.paused ||
            WeeklyFocusBlocker.notChallengeDay ||
            WeeklyFocusBlocker.weekChanged => true,
            _ => false,
          };
          _message = WeeklyFocusCopy.refusal(
            refused,
            shownWeek: _model.weekNumber,
            today: _model.today,
            habit: _habit(_draft)?.title,
            use24HourTime: MediaQuery.alwaysUse24HourFormatOf(context),
          );
        });
      case WeeklyFocusFailed(:final failure):
        setState(() {
          _busy = _Busy.none;
          // A missing Arc (deleted, or replaced by a restore) can't come
          // back; any other failure keeps the draft for a retry.
          _closedForChanges =
              failure is DomainFailure &&
              failure.rule == DomainRule.sessionNotFound;
          _message = WeeklyFocusCopy.failure(failure);
        });
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    // While a request is in flight the sheet stays, so its outcome is
    // shown where it was asked for.
    canPop: !_inFlight,
    child: GestureDetector(
      // While busy, a vertical drag anywhere on the sheet ends here, so the
      // modal sheet's drag-to-dismiss never starts. Otherwise the callbacks
      // are null and dragging down dismisses as usual.
      behavior: HitTestBehavior.opaque,
      onVerticalDragStart: _inFlight ? (_) {} : null,
      onVerticalDragUpdate: _inFlight ? (_) {} : null,
      onVerticalDragEnd: _inFlight ? (_) {} : null,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const _DragHandle(),
          Flexible(child: _content(context)),
        ],
      ),
    ),
  );

  Widget _content(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final colors = context.winter;
    final model = _model;
    final stored = model.stored;
    final suggestion = model.suggestion;
    final canChange = !_inFlight && !_closedForChanges;
    final draft = _habit(_draft);
    const inset = EdgeInsets.symmetric(horizontal: WinterSpacing.md);
    return SafeArea(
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
              padding: const EdgeInsetsDirectional.only(
                start: WinterSpacing.md,
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(top: WinterSpacing.sm),
                      child: _Heading(
                        WeeklyFocusCopy.pickerTitle(model.weekNumber),
                        style: text.titleLarge,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: WeeklyFocusCopy.close,
                    onPressed: _inFlight
                        ? null
                        : () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
            ),
            Padding(
              padding: inset,
              child: Text(
                WeeklyFocusCopy.pickerRange(model.week),
                semanticsLabel: WeeklyFocusCopy.pickerRangeSpoken(model.week),
                style: text.bodyMedium?.copyWith(color: colors.textPrimary),
              ),
            ),
            if (stored != null && model.storedOff)
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  WinterSpacing.md,
                  WinterSpacing.sm,
                  WinterSpacing.md,
                  0,
                ),
                child: Text(
                  WeeklyFocusCopy.currentOff(stored.title),
                  style: text.bodyMedium,
                ),
              ),
            const SizedBox(height: WinterSpacing.sm),
            if (model.habits.isEmpty)
              Padding(
                padding: inset,
                child: Text(WeeklyFocusCopy.noHabitOn, style: text.bodyMedium),
              )
            else
              Semantics(
                label: WeeklyFocusCopy.habitsHeading,
                container: true,
                child: RadioGroup<String>(
                  groupValue: _draft,
                  onChanged: (id) {
                    if (canChange && id != null) {
                      setState(() {
                        _draft = id;
                        _message = null;
                      });
                    }
                  },
                  child: Column(
                    children: [
                      for (final habit in model.habits)
                        SettingsRadioRow<String>(
                          tileKey: ValueKey('weekly-focus-${habit.id}'),
                          value: habit.id,
                          title: habit.title,
                          description: suggestion?.habitId == habit.id
                              ? WeeklyFocusCopy.suggestedFrom(
                                  suggestion!.fromWeek,
                                )
                              : null,
                          enabled: canChange,
                        ),
                    ],
                  ),
                ),
              ),
            const SizedBox(height: WinterSpacing.sm),
            // Class C: always visible, never only in help.
            Padding(
              padding: inset,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ExcludeSemantics(
                    child: Icon(
                      Icons.info_outline_rounded,
                      size: 20,
                      color: colors.textSecondary,
                    ),
                  ),
                  const SizedBox(width: WinterSpacing.sm),
                  Expanded(
                    child: Text(
                      WeeklyFocusCopy.explanation,
                      style: text.bodyMedium,
                    ),
                  ),
                ],
              ),
            ),
            if (_message case final message?)
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  WinterSpacing.md,
                  WinterSpacing.md,
                  WinterSpacing.md,
                  0,
                ),
                child: Semantics(
                  liveRegion: true,
                  container: true,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ExcludeSemantics(
                        child: Icon(
                          Icons.error_outline_rounded,
                          color: colors.warning,
                        ),
                      ),
                      const SizedBox(width: WinterSpacing.sm),
                      Expanded(
                        child: Text(
                          message,
                          style: text.bodyMedium?.copyWith(
                            color: colors.textPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            const SizedBox(height: WinterSpacing.md),
            Padding(
              padding: inset,
              child: OverflowBar(
                alignment: MainAxisAlignment.end,
                spacing: WinterSpacing.sm,
                overflowSpacing: WinterSpacing.sm,
                overflowAlignment: OverflowBarAlignment.end,
                children: [
                  TextButton(
                    // A clear needs a stored focus (an off one included).
                    onPressed: canChange && stored != null ? _clear : null,
                    child: Text(
                      _busy == _Busy.clearing
                          ? WeeklyFocusCopy.clearing
                          : WeeklyFocusCopy.clear,
                    ),
                  ),
                  FilledButton(
                    style: context.buttons.compact,
                    // A draft that differs from the stored focus.
                    onPressed:
                        canChange && draft != null && draft.id != stored?.id
                        ? _save
                        : null,
                    child: Text(
                      _busy == _Busy.saving
                          ? WeeklyFocusCopy.saving
                          : WeeklyFocusCopy.save,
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

/// The sheet's drag handle, drawn as the stock Material 3 one (a 32 × 4
/// pill in a 48 dp box, the theme's colour, "Dismiss" for screen readers),
/// whose action asks the route ([Navigator.maybePop]) so the sheet's
/// [PopScope] holds it while a request is in flight (as Phase 13D's active
/// hours sheet, F2).
class _DragHandle extends StatelessWidget {
  const _DragHandle();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).bottomSheetTheme;
    final size = theme.dragHandleSize ?? const Size(32, 4);
    return Center(
      child: Semantics(
        label: MaterialLocalizations.of(context).modalBarrierDismissLabel,
        container: true,
        button: true,
        onTap: () => Navigator.maybePop(context),
        child: SizedBox(
          key: const ValueKey('weekly-focus-drag-handle'),
          width: kMinInteractiveDimension,
          height: kMinInteractiveDimension,
          child: Center(
            child: Container(
              width: size.width,
              height: size.height,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(size.height / 2),
                color:
                    theme.dragHandleColor ??
                    Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The sheet's heading: a header that takes focus when the sheet opens, so
/// a screen reader and a keyboard start on it.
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
