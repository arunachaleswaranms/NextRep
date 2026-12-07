import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';

import '../../../app/theme/winter_tokens.dart';
import '../../../domain/habit/habit.dart';
import '../../../shared/formatting/habit_labels.dart';
import '../../../shared/widgets/habit_icon.dart';
import '../../../shared/widgets/winter_card.dart';
import '../../../shared/widgets/winter_menu.dart';
import '../setup_labels.dart';

/// A habit of an arc in setup: switch it on or off, move it, change it, or
/// remove it.
///
/// In Habit Setup's list ([movable]) the options menu offers Move up and
/// Move down and the card exposes them as screen-reader actions, so no
/// move needs a drag. With two or more habits the card can also be dragged
/// ([reorderable]): the leading handle starts a drag at once, a long press
/// anywhere else on the card after the usual delay. A short tap still
/// switches the habit.
class HabitToggleTile extends StatelessWidget {
  const HabitToggleTile({
    super.key,
    required this.habit,
    required this.onChanged,
    this.onEdit,
    this.onDelete,
    this.index = 0,
    this.count = 1,
    this.movable = false,
    this.onMoveUp,
    this.onMoveDown,
    this.reorderable = false,
    this.dragging = false,
  });

  final Habit habit;
  final ValueChanged<bool> onChanged;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  /// This card's place in the list (0-based) and the list's length.
  final int index;
  final int count;

  /// Whether the menu shows Move up / Move down (disabled where the move
  /// isn't possible).
  final bool movable;

  /// Null when the move isn't possible (first or last card).
  final VoidCallback? onMoveUp;
  final VoidCallback? onMoveDown;

  /// Whether the card can be dragged: it is in a [SliverReorderableList]
  /// of two or more habits.
  final bool reorderable;

  /// A drag is in progress somewhere in the list: switching, the menu and
  /// the moves wait until it ends.
  final bool dragging;

  /// Above this text scale the switch and menu move under the title.
  static const stackedTextScale = WinterLayout.largeTextScale;

  /// The width the options menu and the switch take beside the name in the
  /// one-row arrangement: a 48 dp menu button and Material 3's 60 dp
  /// switch (pinned by a test).
  static const double rowControlsWidth = WinterSizes.minTarget + 60;

  /// The width of the widest word of [title] in [style], as laid out with
  /// [scaler]: the least width the name needs to wrap only between words.
  static double widestWordWidth(
    String title,
    TextStyle? style,
    TextScaler scaler,
    TextDirection direction,
  ) {
    var widest = 0.0;
    for (final word in title.split(RegExp(r'\s+'))) {
      if (word.isEmpty) continue;
      final painter = TextPainter(
        text: TextSpan(text: word, style: style),
        textDirection: direction,
        textScaler: scaler,
        maxLines: 1,
      )..layout();
      if (painter.width > widest) widest = painter.width;
      painter.dispose();
    }
    // Sub-pixel rounding must never push the last letter onto a new line.
    return widest.ceilToDouble() + 1;
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final colors = context.winter;
    final scaler = MediaQuery.textScalerOf(context);
    final largeText = scaler.scale(1) > stackedTextScale;
    final titleStyle = DefaultTextStyle.of(context).style
        .merge(text.titleMedium);
    // F3: the name gets at least its widest word's width, so a one-word name
    // such as "Meditation" never breaks inside the word.
    final nameWidth = widestWordWidth(
      habit.title,
      // As `Text` draws it: in bold when the platform asks for bold text.
      MediaQuery.boldTextOf(context)
          ? titleStyle.merge(const TextStyle(fontWeight: FontWeight.bold))
          : titleStyle,
      scaler,
      Directionality.of(context),
    );
    final goals = switch (habit.type) {
      HabitType.count || HabitType.duration =>
        '${targetLabel(habit, habit.target)} · Minimum '
            '${targetLabel(habit, habit.minimumTarget)}',
      _ => targetLabel(habit, habit.target),
    };
    final moveUp = dragging ? null : onMoveUp;
    final moveDown = dragging ? null : onMoveDown;

    final details = ExcludeSemantics(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(habit.title, style: titleStyle),
          const SizedBox(height: WinterSpacing.xxs),
          Text(goals, style: text.bodyMedium),
          if (isBedtimeCheckIn(habit))
            Text(
              "Morning check-in · counts toward the day you wake up",
              style: text.bodySmall?.copyWith(color: colors.textSecondary),
            ),
        ],
      ),
    );
    final hasMenu = onEdit != null || onDelete != null || movable;
    final controls = [
      if (hasMenu)
        _OptionsMenu(
          habit: habit,
          enabled: !dragging,
          showMoves: movable,
          onMoveUp: moveUp,
          onMoveDown: moveDown,
          onEdit: onEdit,
          onDelete: onDelete,
        ),
      Semantics(
        container: true,
        label: habit.title,
        child: Switch(
          value: habit.enabled,
          onChanged: dragging ? null : onChanged,
        ),
      ),
    ];

    final icon = HabitIcon(iconKey: habit.iconKey);
    // One row (icon, name, menu, switch) when the name has room for its
    // widest word there and the text is not large; otherwise the menu and
    // switch move under the name. If even that leaves the name too narrow
    // beside the icon, the name goes under the icon as well.
    final Widget body = LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final rowRoom =
            width -
            HabitIcon.extent -
            WinterSpacing.md -
            (hasMenu
                ? rowControlsWidth
                : rowControlsWidth - WinterSizes.minTarget);
        if (!largeText && nameWidth <= rowRoom) {
          return Row(
            children: [
              icon,
              const SizedBox(width: WinterSpacing.md),
              Expanded(child: details),
              ...controls,
            ],
          );
        }
        final besideIcon =
            nameWidth <= width - HabitIcon.extent - WinterSpacing.sm;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (besideIcon)
              Row(
                children: [
                  icon,
                  const SizedBox(width: WinterSpacing.sm),
                  Expanded(child: details),
                ],
              )
            else ...[
              icon,
              const SizedBox(height: WinterSpacing.sm),
              details,
            ],
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: Row(mainAxisSize: MainAxisSize.min, children: controls),
            ),
          ],
        );
      },
    );

    final card = Semantics(
      container: true,
      label: movable
          ? SetupLabels.habitCard(habit, index: index, of: count)
          : '${habit.title}, $goals, ${habit.enabled ? 'on' : 'off'}',
      customSemanticsActions: {
        const CustomSemanticsAction(label: SetupLabels.moveUp): ?moveUp,
        const CustomSemanticsAction(label: SetupLabels.moveDown): ?moveDown,
      },
      child: WinterCard(
        highlighted: habit.enabled,
        onTap: dragging ? null : () => onChanged(!habit.enabled),
        padding: reorderable
            ? const EdgeInsetsDirectional.fromSTEB(
                WinterSpacing.xs,
                WinterSpacing.md,
                WinterSpacing.md,
                WinterSpacing.md,
              )
            : const EdgeInsets.all(WinterSpacing.md),
        child: Row(
          children: [
            if (reorderable) _DragHandle(habit: habit, index: index),
            Expanded(child: body),
          ],
        ),
      ),
    );
    if (!reorderable) return card;
    // A long press on the rest of the card starts a drag too; a short tap
    // never does, so it keeps switching the habit.
    return ReorderableDelayedDragStartListener(index: index, child: card);
  }
}

/// The leading grip: pressing it starts a drag at once. 48 × 48 dp at any
/// text size.
class _DragHandle extends StatelessWidget {
  const _DragHandle({required this.habit, required this.index});

  final Habit habit;
  final int index;

  @override
  Widget build(BuildContext context) => ReorderableDragStartListener(
    index: index,
    // A tap on the grip is not a tap on the card: it never switches the
    // habit. (A drag still wins once it moves past the touch slop.)
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      excludeFromSemantics: true,
      onTap: () {},
      child: Semantics(
        container: true,
        label: SetupLabels.reorderHandle(habit),
        child: SizedBox.square(
          dimension: WinterSizes.minTarget,
          child: Icon(
            Icons.drag_indicator_rounded,
            color: context.winter.textSecondary,
          ),
        ),
      ),
    ),
  );
}

/// Move up · Move down · Edit · Remove.
class _OptionsMenu extends StatelessWidget {
  const _OptionsMenu({
    required this.habit,
    required this.enabled,
    required this.showMoves,
    required this.onMoveUp,
    required this.onMoveDown,
    required this.onEdit,
    required this.onDelete,
  });

  final Habit habit;
  final bool enabled;
  final bool showMoves;
  final VoidCallback? onMoveUp;
  final VoidCallback? onMoveDown;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) => PopupMenuButton<VoidCallback>(
    tooltip: 'Options for ${habit.title}',
    enabled: enabled,
    icon: Icon(Icons.more_vert_rounded, color: context.winter.textSecondary),
    onSelected: (action) => action(),
    itemBuilder: (context) => [
      if (showMoves) ...[
        _item(SetupLabels.moveUp, Icons.arrow_upward_rounded, onMoveUp),
        _item(SetupLabels.moveDown, Icons.arrow_downward_rounded, onMoveDown),
      ],
      if (onEdit case final edit?) _item('Edit', Icons.edit_outlined, edit),
      if (onDelete case final delete?)
        _item('Remove', Icons.delete_outline_rounded, delete, remove: true),
    ],
  );

  // Rows show keyboard focus as a ring (R1); Remove is drawn as a removal
  // and asks for confirmation (Phase 13C, C8).
  static PopupMenuItem<VoidCallback> _item(
    String label,
    IconData icon,
    VoidCallback? action, {
    bool remove = false,
  }) => winterMenuItem(
    icon: icon,
    label: label,
    value: action,
    enabled: action != null,
    destructive: remove,
  );
}
