import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/theme/winter_tokens.dart';
import '../../domain/progress/day_rules.dart';
import '../../domain/xp/xp.dart';
import '../../shared/widgets/reduced_motion.dart';

/// The habit-completion XP that one saved change granted or revoked (Phase
/// 13C motion addendum; revocations since F1): read from the commit's
/// ledger, never from UI timing, so it exists only when XP was actually
/// awarded or taken back.
@immutable
final class XpGain {
  const XpGain(this.serial, this.amounts, {this.revoked = const {}});

  /// Increases with every change, so two equal gains in a row both play.
  final int serial;

  /// XP granted per habit id by that change.
  final Map<String, int> amounts;

  /// Habits whose completion XP that change revoked (an Undo, a decrement
  /// below the target, a return to full targets). Their "+XP" stops.
  final Set<String> revoked;
}

final xpGainProvider = NotifierProvider<XpGainNotifier, XpGain?>(
  XpGainNotifier.new,
);

/// The latest [XpGain], memory only. Listeners react to a new one; nothing
/// replays it on a rebuild, a navigation or a new Today.
class XpGainNotifier extends Notifier<XpGain?> {
  @override
  XpGain? build() => null;

  /// Records the habit-completion awards granted and revoked in [ledger],
  /// the ledger change of a commit that was saved. Called only for a
  /// successful commit: a failed save changes no XP, so it cancels nothing.
  void settled(LedgerChange ledger) {
    final amounts = <String, int>{
      for (final award in ledger.granted)
        if (award.reason == XpReason.habitCompleted && award.habitId != null)
          award.habitId!: award.amount,
    };
    final revoked = <String>{
      for (final entry in ledger.revoked)
        if (entry.reason == XpReason.habitCompleted && entry.habitId != null)
          entry.habitId!,
    }..removeAll(amounts.keys);
    if (amounts.isEmpty && revoked.isEmpty) return;
    state = XpGain((state?.serial ?? 0) + 1, amounts, revoked: revoked);
  }
}

/// Shows "+N XP" rising from the trailing edge of [child] (a habit's card)
/// when a new [XpGain] grants [habitId] XP, and removes it at once when a
/// later saved change revokes that XP (F1). Other habits' changes leave it
/// alone.
///
/// Decorative: the same amount is already in the snack bar and the hero's
/// XP total, so it is hidden from screen readers, takes no touches and
/// doesn't play under reduced motion (turned on mid-rise, it disappears).
class XpGainFloat extends ConsumerStatefulWidget {
  const XpGainFloat({super.key, required this.habitId, required this.child});

  final String habitId;
  final Widget child;

  /// How far above the card's top edge the chip ends: less than the
  /// [WinterSpacing.sm] gap to the content above.
  static const double maxRiseAbove = WinterSpacing.xs;

  @override
  ConsumerState<XpGainFloat> createState() => _XpGainFloatState();
}

class _XpGainFloatState extends ConsumerState<XpGainFloat>
    with SingleTickerProviderStateMixin, ReducedMotionSettle {
  late final AnimationController _rise = AnimationController(
    vsync: this,
    duration: WinterDurations.reward,
  );
  int? _amount;

  @override
  void initState() {
    super.initState();
    ref.listenManual(xpGainProvider, (_, gain) {
      if (gain == null || !mounted) return;
      final amount = gain.amounts[widget.habitId];
      if (amount != null) {
        if (!context.motion.decorative) return;
        setState(() => _amount = amount);
        _rise.forward(from: 0);
      } else if (gain.revoked.contains(widget.habitId)) {
        _clear();
      }
    });
  }

  /// Stops and removes the chip, if one is showing.
  void _clear() {
    _rise.reset();
    if (_amount != null) setState(() => _amount = null);
  }

  @override
  void settleForReducedMotion() => _clear();

  @override
  void dispose() {
    _rise.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final amount = _amount;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        widget.child,
        if (amount != null)
          PositionedDirectional(
            end: WinterSpacing.md,
            top: 0,
            child: IgnorePointer(
              child: ExcludeSemantics(
                child: AnimatedBuilder(
                  animation: _rise,
                  builder: (context, child) {
                    final t = _rise.value;
                    if (_rise.isDismissed || t >= 1) {
                      return const SizedBox.shrink();
                    }
                    final rise = WinterCurves.enter.transform(t);
                    final fade = t < 0.15
                        ? t / 0.15
                        : 1 - const Interval(0.55, 1).transform(t);
                    // A short rise, from just inside the card to across
                    // its top edge: it ends [maxRiseAbove] above the
                    // card, short of the header or the card above it.
                    return Transform.translate(
                      offset: Offset(
                        0,
                        WinterSpacing.sm -
                            (WinterSpacing.sm + XpGainFloat.maxRiseAbove) *
                                rise,
                      ),
                      child: Opacity(opacity: fade, child: child),
                    );
                  },
                  child: _XpChip(amount: amount),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _XpChip extends StatelessWidget {
  const _XpChip({required this.amount});

  final int amount;

  @override
  Widget build(BuildContext context) {
    final colors = context.winter;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.surfaceElevated,
        borderRadius: BorderRadius.circular(WinterRadii.pill),
        border: Border.all(
          color: colors.warmLight.withValues(alpha: WinterOpacity.accentBorder),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: WinterSpacing.sm,
          vertical: WinterSpacing.xxs,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.bolt_rounded, size: 14, color: colors.warmLight),
            const SizedBox(width: WinterSpacing.xxs),
            Text(
              '+$amount XP',
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                color: colors.textPrimary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
