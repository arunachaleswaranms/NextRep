import 'package:flutter/material.dart';

/// Shows [message] in the app's SnackBar, replacing any SnackBar already
/// showing (spec § 4.4).
///
/// [duration] and [persist] pass through unchanged, so a call site keeps
/// exactly the timing it had: with them left out the SnackBar uses
/// Flutter's defaults (4 s; and, when there is an action, it stays until
/// it is dismissed or the action is used). [onAction] runs at most once:
/// the SnackBar closes as its action is pressed.
ScaffoldFeatureController<SnackBar, SnackBarClosedReason> showWinterSnack(
  BuildContext context,
  String message, {
  String? actionLabel,
  VoidCallback? onAction,
  Duration? duration,
  bool? persist,
}) => showWinterSnackOn(
  ScaffoldMessenger.of(context),
  message,
  actionLabel: actionLabel,
  onAction: onAction,
  duration: duration,
  persist: persist,
);

/// [showWinterSnack] on a known [messenger] (e.g. the app's root one).
ScaffoldFeatureController<SnackBar, SnackBarClosedReason> showWinterSnackOn(
  ScaffoldMessengerState messenger,
  String message, {
  String? actionLabel,
  VoidCallback? onAction,
  Duration? duration,
  bool? persist,
}) {
  assert(
    (actionLabel == null) == (onAction == null),
    'An action needs both a label and a callback.',
  );
  final action = actionLabel == null || onAction == null
      ? null
      : SnackBarAction(label: actionLabel, onPressed: onAction);
  messenger.hideCurrentSnackBar();
  return messenger.showSnackBar(
    duration == null
        ? SnackBar(content: Text(message), action: action, persist: persist)
        : SnackBar(
            content: Text(message),
            action: action,
            duration: duration,
            persist: persist,
          ),
  );
}
