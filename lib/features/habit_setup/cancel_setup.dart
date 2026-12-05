import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/arc_status.dart';
import '../../core/errors/action_result.dart';
import '../../shared/formatting/failure_messages.dart';
import '../summary/arc_removal.dart';
import '../../shared/widgets/winter_dialogs.dart';
import '../../shared/widgets/winter_snack.dart';

/// "Cancel setup", the one way to delete a saved setup, from Habit Setup
/// and from the saved-setup hub: the existing confirmation dialog, then
/// [ArcRemoval.cancelSetup], which deletes only the arc in setup and its
/// habits (completed and ended arcs are untouched) and says where to go.
/// Nothing is deleted unless "Cancel Setup" is chosen in the dialog.
Future<void> confirmCancelSetup(BuildContext context, WidgetRef ref) async {
  final hasHistory = ref.read(arcResolutionProvider)?.latestCompleted != null;
  final confirmed = await destructiveConfirmDialog(
    context,
    title: 'Cancel this setup?',
    message: hasHistory
        ? 'Your previous completed Arcs will remain safe.'
        : 'Your habit choices will be cleared. You can start again '
              'whenever you are ready.',
    keepLabel: 'Keep Setup',
    confirmLabel: 'Cancel Setup',
  );
  if (!confirmed || !context.mounted) return;
  final result = await ref.read(arcRemovalProvider).cancelSetup();
  if (!context.mounted) return;
  switch (result) {
    case ActionSuccess(:final value):
      context.go(value);
    case ActionFailure(:final failure):
      showWinterSnack(context, userMessageFor(failure));
  }
}
