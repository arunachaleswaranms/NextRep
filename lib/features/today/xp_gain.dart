import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/theme/winter_tokens.dart';
import '../../domain/progress/day_rules.dart';
import '../../domain/xp/xp.dart';

/// The habit-completion XP that one saved change granted (Phase 13C motion
/// addendum): read from the commit's ledger, never from UI timing, so it
/// exists only when XP was actually awarded.
@immutable
final class XpGain {
  const XpGain(this.serial, this.amounts);

  /// Increases with every gain, so two equal gains in a row both play.
  final int serial;

  /// XP granted per habit id by that change.
  final Map<String, int> amounts;
}

final xpGainProvider = NotifierProvider<XpGainNotifier, XpGain?>(
  XpGainNotifier.new,
);

/// The latest [XpGain], memory only. Listeners react to a new one; nothing
/// replays it on a rebuild, a navigation or a new Today.
class XpGainNotifier extends Notifier<XpGain?> {
  @override
  XpGain? build() => null;

  /// Records the habit-completion awards in [ledger], if there are any.
  void granted(LedgerChange ledger) {
    final amounts = <String, int>{
      for (final award in ledger.granted)
        if (award.reason == XpReason.habitCompleted && award.habitId != null)
          award.habitId!: award.amount,
    };
    if (amounts.isEmpty) return;
    state = XpGain((state?.serial ?? 0) + 1, amounts);
  }
}

/// Shows "+N XP" rising from the trailing edge of [child] (a habit's card)
/// when a new [XpGain] includes [habitId].
///
/// Decorative: the same amount is already in the snack bar and the hero's
/// XP total, so it is hidden from screen readers, takes no touches and
/// doesn't play under reduced motion.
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
    with SingleTickerProviderStateMixin {
  late final AnimationController _rise = AnimationController(
    vsync: this,
    duration: WinterDurations.reward,
  );
  int? _amount;

  @override
  void initState() {
    super.initState();
    ref.listenManual(xpGainProvider, (_, gain) {
      final amount = gain?.amounts[widget.habitId];
      if (amount == null || !mounted || !context.motion.decorative) return;
      setState(() => _amount = amount);
      _rise.forward(from: 0);
    });
  }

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
