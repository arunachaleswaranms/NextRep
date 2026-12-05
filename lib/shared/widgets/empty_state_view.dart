import 'package:flutter/material.dart';

import '../../app/theme/winter_tokens.dart';

/// An intentional "nothing here yet" state: a quiet icon, a title and a
/// line of guidance, and an optional way forward. Empty is a normal state,
/// never styled as an error, and never used to hide a failure.
class EmptyStateView extends StatelessWidget {
  /// Centred in (and scrolling within) the space it is given.
  const EmptyStateView({
    super.key,
    required this.icon,
    required this.title,
    this.message,
    this.action,
  }) : _inline = false;

  /// For an empty list section inside a screen: no centring or scrolling
  /// of its own.
  const EmptyStateView.inline({
    super.key,
    required this.icon,
    required this.title,
    this.message,
    this.action,
  }) : _inline = true;

  final IconData icon;
  final String title;
  final String? message;

  /// A button below the text, kept out of the merged description so it
  /// stays its own control.
  final Widget? action;
  final bool _inline;

  @override
  Widget build(BuildContext context) {
    final colors = context.winter;
    final text = Theme.of(context).textTheme;
    final content = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        MergeSemantics(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: WinterSizes.stateIcon,
                color: colors.textSecondary,
              ),
              const SizedBox(height: WinterSpacing.md),
              Text(title, textAlign: TextAlign.center, style: text.titleMedium),
              if (message case final message?) ...[
                const SizedBox(height: WinterSpacing.xs),
                Text(
                  message,
                  textAlign: TextAlign.center,
                  style: text.bodyMedium,
                ),
              ],
            ],
          ),
        ),
        if (action case final action?) ...[
          const SizedBox(height: WinterSpacing.md),
          action,
        ],
      ],
    );
    if (_inline) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: WinterSpacing.lg),
        child: content,
      );
    }
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(WinterSpacing.lg),
        child: content,
      ),
    );
  }
}
