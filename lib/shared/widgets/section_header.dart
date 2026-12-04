import 'package:flutter/material.dart';

import '../../app/theme/winter_text.dart';
import '../../app/theme/winter_tokens.dart';

/// The label above a group of rows or cards: an optional kicker, a title
/// and an optional trailing action (at most one, e.g. a
/// `ContextualHelpButton`).
///
/// The kicker and title are one heading for screen readers; the trailing
/// action stays its own control. Long titles wrap; the trailing action
/// keeps its 48 dp target beside them.
class SectionHeader extends StatelessWidget {
  const SectionHeader({
    super.key,
    required this.title,
    this.kicker,
    this.trailing,
    this.titleStyle,
  });

  final String title;

  /// A small caps line above the title.
  final String? kicker;

  /// One action at the end of the header.
  final Widget? trailing;

  /// Defaults to `WinterText.sectionLabel`.
  final TextStyle? titleStyle;

  @override
  Widget build(BuildContext context) {
    final styles = context.winterText;
    final heading = Semantics(
      header: true,
      container: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (kicker case final kicker?) ...[
            Text(kicker, style: styles.kicker),
            const SizedBox(height: WinterSpacing.xxs),
          ],
          Text(title, style: titleStyle ?? styles.sectionLabel),
        ],
      ),
    );
    if (trailing case final trailing?) {
      return Row(
        children: [
          Expanded(child: heading),
          const SizedBox(width: WinterSpacing.sm),
          trailing,
        ],
      );
    }
    return heading;
  }
}
