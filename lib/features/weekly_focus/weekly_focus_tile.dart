import 'package:flutter/material.dart';

import '../../app/theme/winter_tokens.dart';
import '../../shared/widgets/reduced_motion.dart';
import '../../shared/widgets/status_chip.dart';
import '../../shared/widgets/winter_card.dart';
import 'weekly_focus_copy.dart';

/// The ◎ mark of Weekly Focus, everywhere it appears.
const IconData weeklyFocusIcon = Icons.adjust_rounded;

/// One compact Weekly Focus row (WEEKLY_FOCUS_SPEC § 7.1, § 7.3): Today's
/// focus line, the paused card's read-only line and the Weekly Review's
/// focus row. Never a separate promotional card.
///
/// One screen-reader node: [spoken], and, when [onTap] is set, the tap
/// that opens the picker ([tapHint]); otherwise read-only. At least 48 dp
/// high; the text wraps (a long habit name is never cut).
///
/// When [focusKey] changes (a focus was saved or cleared), the text fades
/// in once with the standard motion token: the saved-state feedback. It
/// doesn't play on first show, settles at once when reduced motion is
/// turned on mid-way, and never loops.
class WeeklyFocusTile extends StatelessWidget {
  const WeeklyFocusTile({
    super.key,
    required this.title,
    required this.spoken,
    required this.focusKey,
    this.detail,
    this.onTap,
    this.tapHint,
    this.actionLabel,
    this.card = true,
  });

  final String title;
  final String spoken;

  /// The stored focus this row shows (a habit id, or null for none).
  final String? focusKey;

  /// A second line (the review's tally).
  final String? detail;

  /// Opens the picker; null makes the row read-only.
  final VoidCallback? onTap;
  final String? tapHint;

  /// "Change" beside the text, when the row is tappable.
  final String? actionLabel;

  /// False inside another card (the paused card): no surface of its own.
  final bool card;

  @override
  Widget build(BuildContext context) {
    final colors = context.winter;
    final text = Theme.of(context).textTheme;
    final tap = onTap;
    final body = ConstrainedBox(
      constraints: BoxConstraints(
        minHeight: WinterSizes.minTarget - (card ? 2 * WinterSpacing.smd : 0),
      ),
      child: Row(
        children: [
          Icon(weeklyFocusIcon, size: 20, color: colors.accentSecondary),
          const SizedBox(width: WinterSpacing.smd),
          Expanded(
            child: _SavedFade(
              focusKey: focusKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    title,
                    style: text.bodyMedium?.copyWith(color: colors.textPrimary),
                  ),
                  if (detail case final detail?)
                    Text(
                      detail,
                      style: text.bodySmall?.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                ],
              ),
            ),
          ),
          if (tap != null) ...[
            const SizedBox(width: WinterSpacing.sm),
            if (actionLabel case final action?)
              Text(
                action,
                style: text.labelLarge?.copyWith(color: colors.accent),
              ),
            Icon(Icons.chevron_right_rounded, color: colors.textSecondary),
          ],
        ],
      ),
    );
    return Semantics(
      // One node: the label and, when offered, the tap (for TalkBack,
      // Switch Access and Voice Access), as Today's This week line.
      container: true,
      button: tap != null,
      label: spoken,
      onTap: tap,
      onTapHint: tap == null ? null : tapHint,
      excludeSemantics: true,
      child: card
          ? WinterCard(
              padding: const EdgeInsets.symmetric(
                horizontal: WinterSpacing.md,
                vertical: WinterSpacing.smd,
              ),
              onTap: tap,
              child: body,
            )
          : body,
    );
  }
}

/// The small text "FOCUS" chip on the focus habit's card on Today (spec
/// § 7.1): words, not colour only; restrained, never animated. The card's
/// own spoken label says it ([WeeklyFocusCopy.chipSpoken]).
class WeeklyFocusChip extends StatelessWidget {
  const WeeklyFocusChip({super.key});

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: StatusChip(
      key: const ValueKey('weekly-focus-chip'),
      label: WeeklyFocusCopy.chip,
      color: context.winter.accentSecondary,
      icon: weeklyFocusIcon,
      iconSize: 12,
      emphasis: StatusChipEmphasis.quiet,
    ),
  );
}

/// Fades [child] in once whenever [focusKey] changes after the first
/// build (see [WeeklyFocusTile]).
class _SavedFade extends StatefulWidget {
  const _SavedFade({required this.focusKey, required this.child});

  final String? focusKey;
  final Widget child;

  @override
  State<_SavedFade> createState() => _SavedFadeState();
}

class _SavedFadeState extends State<_SavedFade> {
  int _changes = 0;

  @override
  void didUpdateWidget(_SavedFade old) {
    super.didUpdateWidget(old);
    if (old.focusKey != widget.focusKey) _changes++;
  }

  @override
  Widget build(BuildContext context) => SettlingTweenBuilder<double>(
    // A new key starts a new fade from 0; the first build starts at rest.
    key: ValueKey(_changes),
    tween: Tween(begin: _changes == 0 ? null : 0, end: 1),
    duration: context.motion.standard,
    curve: WinterCurves.enter,
    builder: (context, opacity, child) =>
        Opacity(opacity: opacity, child: child),
    child: widget.child,
  );
}
