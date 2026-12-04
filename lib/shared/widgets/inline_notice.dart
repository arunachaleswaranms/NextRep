import 'package:flutter/material.dart';

import '../../app/theme/winter_tokens.dart';
import 'winter_card.dart';

/// A short notice inside a screen: an icon and a sentence or two in a
/// card, with an optional title and action (spec § 4.4).
///
/// The text is always shown in full; a notice never replaces information
/// that must stay visible. The icon and text are read together; the
/// action stays its own control.
class InlineNotice extends StatelessWidget {
  const InlineNotice({
    super.key,
    required this.icon,
    required this.message,
    this.title,
    this.color,
    this.action,
    this.liveRegion = false,
  });

  final IconData icon;
  final String message;
  final String? title;

  /// The icon's colour. Defaults to the progress accent.
  final Color? color;
  final Widget? action;

  /// Announce the notice when it appears or changes.
  final bool liveRegion;

  @override
  Widget build(BuildContext context) {
    final colors = context.winter;
    final text = Theme.of(context).textTheme;
    return WinterCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            container: true,
            liveRegion: liveRegion,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(icon, color: color ?? colors.accentSecondary),
                const SizedBox(width: WinterSpacing.smd),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (title case final title?) ...[
                        Text(title, style: text.titleSmall),
                        const SizedBox(height: WinterSpacing.xxs),
                      ],
                      Text(message, style: text.bodyMedium),
                    ],
                  ),
                ),
              ],
            ),
          ),
          if (action case final action?) ...[
            const SizedBox(height: WinterSpacing.sm),
            Align(alignment: AlignmentDirectional.centerEnd, child: action),
          ],
        ],
      ),
    );
  }
}
