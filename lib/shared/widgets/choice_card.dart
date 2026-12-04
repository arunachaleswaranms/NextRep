import 'package:flutter/material.dart';

import '../../app/theme/winter_tokens.dart';
import 'winter_card.dart';

/// One option of a "pick one of N" choice, drawn as a card (spec § 4.4).
///
/// Selection is shown by a radio mark and the card's highlight, never by
/// colour alone, and announced as one node: a selected or unselected
/// button in a group, with its title and description.
class ChoiceCard extends StatelessWidget {
  const ChoiceCard({
    super.key,
    required this.title,
    required this.selected,
    required this.onTap,
    this.description,
    this.leading,
    this.accent,
  });

  final String title;
  final bool selected;

  /// Null disables the option.
  final VoidCallback? onTap;

  /// Never hidden: the whole description is shown at any text size.
  final String? description;
  final Widget? leading;

  /// Highlight colour. Defaults to the progress accent.
  final Color? accent;

  @override
  Widget build(BuildContext context) {
    final colors = context.winter;
    final text = Theme.of(context).textTheme;
    final mark = accent ?? colors.accentSecondary;
    return MergeSemantics(
      child: Semantics(
        button: true,
        selected: selected,
        inMutuallyExclusiveGroup: true,
        enabled: onTap != null,
        child: WinterCard(
          highlighted: selected,
          accent: accent,
          onTap: onTap,
          child: Row(
            children: [
              if (leading case final leading?) ...[
                leading,
                const SizedBox(width: WinterSpacing.smd),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: text.titleMedium),
                    if (description case final description?) ...[
                      const SizedBox(height: WinterSpacing.xxs),
                      Text(description, style: text.bodyMedium),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: WinterSpacing.sm),
              ExcludeSemantics(
                child: Icon(
                  selected
                      ? Icons.radio_button_checked_rounded
                      : Icons.radio_button_unchecked_rounded,
                  color: selected ? mark : colors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
