import 'package:flutter/material.dart';

import '../../app/theme/winter_tokens.dart';
import 'winter_focus_ring.dart';

/// One row of a popup menu: an icon and a label, at least 48 dp tall, that
/// shows keyboard focus as the [WinterFocus] ring (spec § 10 X2; Phase 13C,
/// R1). Material shows a focused menu row only as a faint tint.
///
/// Give [value] for a menu that reports a selection, or [onTap] for one
/// that acts directly; [enabled] false shows the row disabled. A
/// [destructive] row (a removal or a deletion) is drawn in the danger
/// colour, so it can't be mistaken for an ordinary action.
PopupMenuItem<T> winterMenuItem<T>({
  Key? key,
  required IconData icon,
  required String label,
  T? value,
  VoidCallback? onTap,
  bool enabled = true,
  bool destructive = false,
}) => PopupMenuItem<T>(
  key: key,
  value: value,
  onTap: onTap,
  enabled: enabled,
  // The row draws its own padding, so the ring spans the whole row.
  padding: EdgeInsets.zero,
  child: _WinterMenuRow(
    icon: icon,
    label: label,
    destructive: destructive && enabled,
  ),
);

class _WinterMenuRow extends StatelessWidget {
  const _WinterMenuRow({
    required this.icon,
    required this.label,
    required this.destructive,
  });

  final IconData icon;
  final String label;
  final bool destructive;

  @override
  Widget build(BuildContext context) {
    final danger = destructive ? context.winter.danger : null;
    return WinterEnclosingFocusRing(
      builder: (context, ring) => Container(
        constraints: const BoxConstraints(minHeight: WinterSizes.minTarget),
        padding: const EdgeInsets.symmetric(
          horizontal: WinterSpacing.md,
          vertical: WinterSpacing.xs,
        ),
        // A transparent edge of the ring's width when unfocused, so the
        // row's content does not move when the ring appears.
        decoration: BoxDecoration(
          border: Border.fromBorderSide(
            ring ??
                const BorderSide(
                  color: Colors.transparent,
                  width: WinterSizes.focusRing,
                ),
          ),
          borderRadius: BorderRadius.circular(WinterRadii.xs),
        ),
        child: Row(
          children: [
            Icon(icon, color: danger),
            const SizedBox(width: WinterSpacing.md),
            Flexible(
              child: Text(
                label,
                style: danger == null ? null : TextStyle(color: danger),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
