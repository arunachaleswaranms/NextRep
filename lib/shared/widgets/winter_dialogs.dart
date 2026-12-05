import 'package:flutter/material.dart';

import 'winter_action_button.dart';

/// Asks to confirm something the user already chose (spec § 4.6).
///
/// One dialog shape for the app: the confirm action is filled, the
/// dismiss action is text, both 48 dp and only as wide as their labels.
/// Completes with true only when [confirmLabel] is chosen. Cancel, the
/// back button, Esc and (when [barrierDismissible]) a tap outside all
/// complete with false, and change nothing.
Future<bool> confirmDialog(
  BuildContext context, {
  required String title,
  required String confirmLabel,
  String cancelLabel = 'Cancel',
  String? message,
  Widget? content,
  Widget? icon,
  bool barrierDismissible = true,
}) => _show(
  context,
  title: title,
  confirmLabel: confirmLabel,
  cancelLabel: cancelLabel,
  message: message,
  content: content,
  icon: icon,
  barrierDismissible: barrierDismissible,
  destructive: false,
);

/// [confirmDialog] for an action that deletes or replaces something: the
/// confirm action is danger-filled with dark text and named in words
/// ("Replace Data"), and [keepLabel] is the way out. Irreversible Arc
/// deletion keeps its typed-word screen; this is for confirmations that
/// are already dialogs.
Future<bool> destructiveConfirmDialog(
  BuildContext context, {
  required String title,
  required String confirmLabel,
  required String keepLabel,
  String? message,
  Widget? content,
  Widget? icon,
  bool barrierDismissible = true,
}) => _show(
  context,
  title: title,
  confirmLabel: confirmLabel,
  cancelLabel: keepLabel,
  message: message,
  content: content,
  icon: icon,
  barrierDismissible: barrierDismissible,
  destructive: true,
);

Future<bool> _show(
  BuildContext context, {
  required String title,
  required String confirmLabel,
  required String cancelLabel,
  required String? message,
  required Widget? content,
  required Widget? icon,
  required bool barrierDismissible,
  required bool destructive,
}) async {
  assert(
    message == null || content == null,
    'Give a message or content, not both.',
  );
  final confirmed = await showDialog<bool>(
    context: context,
    barrierDismissible: barrierDismissible,
    builder: (context) => AlertDialog(
      icon: icon,
      title: Text(title),
      content: content ?? (message == null ? null : Text(message)),
      actions: [
        WinterActionButton.tertiary(
          label: cancelLabel,
          onPressed: () => Navigator.pop(context, false),
        ),
        destructive
            ? WinterActionButton.destructive(
                label: confirmLabel,
                dialog: true,
                onPressed: () => Navigator.pop(context, true),
              )
            : WinterActionButton.primary(
                label: confirmLabel,
                dialog: true,
                onPressed: () => Navigator.pop(context, true),
              ),
      ],
    ),
  );
  return confirmed ?? false;
}
