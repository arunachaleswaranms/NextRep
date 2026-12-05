import 'package:flutter/material.dart';

import '../../app/theme/winter_text.dart';
import 'loading_view.dart';

/// The weight of a [WinterActionButton] (spec § 4.4).
enum WinterActionVariant {
  /// Filled, 56 dp, full width: the one main action of a screen.
  primary,

  /// Outlined, 48 dp.
  secondary,

  /// Text, 48 dp.
  tertiary,

  /// Danger-filled with dark text (6.68:1), 56 dp; named in words, never
  /// by colour alone.
  destructive,
}

/// One button for every action, sized and coloured by the theme: no call
/// site sets a height, a width or a colour.
///
/// In a dialog ([dialog]) filled actions are 48 dp and only as wide as
/// their label, so they never stretch across the dialog. While [busy] the
/// button is disabled and shows a spinner but keeps its name, so a double
/// tap can't run [onPressed] twice and a screen reader still knows what is
/// in progress.
class WinterActionButton extends StatelessWidget {
  const WinterActionButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.variant = WinterActionVariant.primary,
    this.icon,
    this.busy = false,
    this.dialog = false,
    this.expand = false,
    this.focusNode,
    this.autofocus = false,
  });

  const WinterActionButton.primary({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.busy = false,
    this.dialog = false,
    this.focusNode,
    this.autofocus = false,
  }) : variant = WinterActionVariant.primary,
       expand = false;

  const WinterActionButton.secondary({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.busy = false,
    this.expand = false,
    this.focusNode,
    this.autofocus = false,
  }) : variant = WinterActionVariant.secondary,
       dialog = false;

  const WinterActionButton.tertiary({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.busy = false,
    this.expand = false,
    this.focusNode,
    this.autofocus = false,
  }) : variant = WinterActionVariant.tertiary,
       dialog = false;

  const WinterActionButton.destructive({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.busy = false,
    this.dialog = false,
    this.focusNode,
    this.autofocus = false,
  }) : variant = WinterActionVariant.destructive,
       expand = false;

  final String label;

  /// Null disables the button.
  final VoidCallback? onPressed;
  final WinterActionVariant variant;
  final IconData? icon;
  final bool busy;

  /// A dialog action: 48 dp, as wide as its label.
  final bool dialog;

  /// Stretch an outlined or text button across the available width
  /// (filled buttons outside dialogs are always full width).
  final bool expand;
  final FocusNode? focusNode;
  final bool autofocus;

  @override
  Widget build(BuildContext context) {
    final pressed = busy ? null : onPressed;
    final Widget content = busy
        // The button keeps its name while busy.
        ? Semantics(
            label: label,
            excludeSemantics: true,
            child: LoadingView.inline(label: label, size: LoadingSize.button),
          )
        : Text(label);
    final leading = icon == null || busy ? null : Icon(icon);
    final buttons = context.buttons;

    Widget button = switch (variant) {
      WinterActionVariant.primary => _filled(
        style: dialog ? buttons.compact : null,
        pressed: pressed,
        leading: leading,
        content: content,
      ),
      WinterActionVariant.destructive => _filled(
        style: dialog ? buttons.destructiveCompact : buttons.destructive,
        pressed: pressed,
        leading: leading,
        content: content,
      ),
      WinterActionVariant.secondary =>
        leading == null
            ? OutlinedButton(
                onPressed: pressed,
                focusNode: focusNode,
                autofocus: autofocus,
                child: content,
              )
            : OutlinedButton.icon(
                onPressed: pressed,
                focusNode: focusNode,
                autofocus: autofocus,
                icon: leading,
                label: content,
              ),
      WinterActionVariant.tertiary =>
        leading == null
            ? TextButton(
                onPressed: pressed,
                focusNode: focusNode,
                autofocus: autofocus,
                child: content,
              )
            : TextButton.icon(
                onPressed: pressed,
                focusNode: focusNode,
                autofocus: autofocus,
                icon: leading,
                label: content,
              ),
    };
    if (expand &&
        (variant == WinterActionVariant.secondary ||
            variant == WinterActionVariant.tertiary)) {
      button = SizedBox(width: double.infinity, child: button);
    }
    return button;
  }

  Widget _filled({
    required ButtonStyle? style,
    required VoidCallback? pressed,
    required Widget? leading,
    required Widget content,
  }) => leading == null
      ? FilledButton(
          onPressed: pressed,
          style: style,
          focusNode: focusNode,
          autofocus: autofocus,
          child: content,
        )
      : FilledButton.icon(
          onPressed: pressed,
          style: style,
          focusNode: focusNode,
          autofocus: autofocus,
          icon: leading,
          label: content,
        );
}
