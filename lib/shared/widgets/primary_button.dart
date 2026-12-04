import 'package:flutter/material.dart';

import 'winter_action_button.dart';

/// Full-width call to action. While [busy] it is disabled and shows a
/// spinner, so a double tap cannot submit twice.
///
/// Kept for its many call sites: it is the primary [WinterActionButton].
class PrimaryButton extends StatelessWidget {
  const PrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.busy = false,
  });

  final String label;

  /// Null disables the button.
  final VoidCallback? onPressed;
  final bool busy;

  @override
  Widget build(BuildContext context) => WinterActionButton.primary(
    label: label,
    onPressed: onPressed,
    busy: busy,
  );
}
