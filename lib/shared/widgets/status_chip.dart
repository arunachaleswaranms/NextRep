import 'package:flutter/material.dart';

import '../../app/theme/winter_text.dart';
import '../../app/theme/winter_tokens.dart';

/// How strongly a [StatusChip] is drawn.
enum StatusChipEmphasis {
  /// A tinted fill and a clear coloured border (most status labels).
  standard,

  /// A tinted fill and a faint border (a running value, e.g. total XP).
  quiet,

  /// A dark scrim fill for a chip drawn over the scene or an image.
  onScene,
}

/// A small rounded pill that states a status in words, with an optional
/// icon: "ACTIVE", "MINIMUM DAY", a mood, a total. Colour only repeats
/// what the words say (spec § 4.4).
///
/// The label is read as text. Pass [semanticLabel] when the words on the
/// chip are abbreviated or decorated and should be read differently.
class StatusChip extends StatelessWidget {
  const StatusChip({
    super.key,
    required this.label,
    required this.color,
    this.icon,
    this.emphasis = StatusChipEmphasis.standard,
    this.labelStyle,
    this.labelChild,
    this.iconSize = 14,
    this.padding = const EdgeInsets.symmetric(
      horizontal: WinterSpacing.sm,
      vertical: WinterSpacing.xxs,
    ),
    this.overflow,
    this.semanticLabel,
  });

  /// The words on the chip.
  final String label;

  /// The chip's tint: the border, the icon, the fill and (unless
  /// [labelStyle] says otherwise) the label.
  final Color color;
  final IconData? icon;
  final StatusChipEmphasis emphasis;

  /// Defaults to `WinterText.capsLabel` in [color].
  final TextStyle? labelStyle;

  /// Shown instead of the plain [label] text, e.g. a number that counts
  /// up. [label] still describes it.
  final Widget? labelChild;
  final double iconSize;
  final EdgeInsetsGeometry padding;
  final TextOverflow? overflow;

  /// Read instead of the chip's text when given.
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final colors = context.winter;
    final (fill, border) = switch (emphasis) {
      StatusChipEmphasis.standard => (
        color.withValues(alpha: WinterOpacity.tintFill),
        color.withValues(alpha: WinterOpacity.accentBorder),
      ),
      StatusChipEmphasis.quiet => (
        color.withValues(alpha: WinterOpacity.tintFill),
        color.withValues(alpha: WinterOpacity.tintSelected),
      ),
      StatusChipEmphasis.onScene => (
        colors.skyTop.withValues(alpha: WinterOpacity.scrim),
        color.withValues(alpha: WinterOpacity.accentBorder),
      ),
    };
    final style =
        labelStyle ?? context.winterText.capsLabel.copyWith(color: color);
    final chip = Container(
      padding: padding,
      decoration: BoxDecoration(
        color: fill,
        borderRadius: BorderRadius.circular(WinterRadii.pill),
        border: Border.all(color: border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon case final icon?) ...[
            Icon(icon, size: iconSize, color: color),
            const SizedBox(width: WinterSpacing.xs),
          ],
          Flexible(
            child: labelChild ?? Text(label, overflow: overflow, style: style),
          ),
        ],
      ),
    );
    if (semanticLabel case final spoken?) {
      return Semantics(label: spoken, excludeSemantics: true, child: chip);
    }
    return chip;
  }
}
