import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/arc_refresh.dart';
import '../../app/arc_status.dart';
import '../../app/router/app_router.dart';
import '../../app/theme/winter_tokens.dart';
import '../../core/errors/app_failure.dart';
import '../../domain/winter_arc/winter_arc_service.dart';
import '../../shared/widgets/failure_view.dart';
import '../../shared/widgets/loading_view.dart';
import '../../shared/widgets/primary_button.dart';
import '../../shared/widgets/winter_background.dart';
import '../../shared/widgets/settings_rows.dart';
import '../../shared/widgets/winter_card.dart';
import 'cancel_setup.dart';
import 'habit_setup_controller.dart';
import 'setup_labels.dart';
import 'setup_navigation.dart';

/// The saved-setup hub (`/setup/saved`): the home of an arc in setup. The
/// app opens here whenever a setup exists (launch, process death, a
/// restore), and Save for Later lands here.
///
/// Reads only. Review & Start opens Review Setup (it never starts the arc
/// itself: only Confirm & Start does); Continue Editing opens Habit Setup
/// over the hub. Cancel Setup is the editor's own dialog and deletion.
/// System back leaves the app.
class SavedSetupScreen extends ConsumerStatefulWidget {
  const SavedSetupScreen({super.key});

  @override
  ConsumerState<SavedSetupScreen> createState() => _SavedSetupScreenState();
}

class _SavedSetupScreenState extends ConsumerState<SavedSetupScreen> {
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    // Whether it can start depends on today's date (a season opens on
    // 1 October and ends on 31 December).
    _lifecycle = AppLifecycleListener(onResume: _refresh);
    WidgetsBinding.instance.addPostFrameCallback((_) => _refresh());
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  void _refresh() {
    if (mounted) ref.read(habitSetupControllerProvider.notifier).refresh();
  }

  @override
  Widget build(BuildContext context) {
    final setup = ref.watch(habitSetupControllerProvider);
    ref.listen(dayChangedProvider, (_, _) => _refresh());
    return Scaffold(
      body: WinterBackground(
        child: SafeArea(
          child: switch (setup) {
            AsyncData(:final value) => _Hub(setup: value),
            AsyncError(:final error, :final stackTrace) => FailureView(
              failure: toAppFailure(error, stackTrace),
              onRetry: () => ref.invalidate(habitSetupControllerProvider),
            ),
            _ => const LoadingView(),
          },
        ),
      ),
    );
  }
}

class _Hub extends ConsumerWidget {
  const _Hub({required this.setup});

  final ArcSetup setup;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;
    final colors = context.winter;
    final empty = setup.habits.isEmpty;
    final reviewable = setup.blocker != SetupBlocker.seasonEnded;
    final hasHistory =
        ref.watch(arcResolutionProvider)?.latestCompleted != null;

    void edit() => context.push(AppRoutes.habitSetup);
    void review() => context.push(AppRoutes.reviewSetup);

    // One action leads to Review Setup (Phase 13C; previously Start
    // Challenge and Review Setup both did). Unavailable only once the
    // season has ended. Why the Arc can't start yet is said once (C4):
    // the season's reasons are already the hub's statement above
    // ([SetupLabels.whenItStarts]); "turn one on" is said under the button.
    final blocked = SetupLabels.blocked(setup);
    final saidAbove =
        setup.blocker == SetupBlocker.seasonNotStarted ||
        setup.blocker == SetupBlocker.seasonEnded;
    final Widget reviewAndStart = empty
        ? SizedBox(
            width: double.infinity,
            child: OutlinedButton(
              onPressed: reviewable ? review : null,
              child: const Text(SetupLabels.reviewAndStart),
            ),
          )
        : Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (reviewable)
                PrimaryButton(
                  label: SetupLabels.reviewAndStart,
                  onPressed: review,
                )
              else
                Semantics(
                  button: true,
                  enabled: false,
                  label: SetupLabels.unavailable(
                    SetupLabels.reviewAndStart,
                    blocked ?? SetupLabels.seasonEnded,
                  ),
                  excludeSemantics: true,
                  child: const PrimaryButton(
                    label: SetupLabels.reviewAndStart,
                    onPressed: null,
                  ),
                ),
              if (blocked != null && !saidAbove)
                Padding(
                  padding: const EdgeInsets.only(top: WinterSpacing.xs),
                  child: Text(
                    blocked,
                    textAlign: TextAlign.center,
                    style: text.bodySmall,
                  ),
                ),
            ],
          );
    final continueEditing = empty
        ? PrimaryButton(label: SetupLabels.continueEditing, onPressed: edit)
        : SizedBox(
            width: double.infinity,
            child: OutlinedButton(
              onPressed: edit,
              child: const Text(SetupLabels.continueEditing),
            ),
          );

    return LayoutBuilder(
      builder: (context, constraints) {
        final side = SetupLayout.side(constraints.maxWidth);
        return ListView(
          padding: EdgeInsets.fromLTRB(
            side,
            WinterSpacing.lg,
            side,
            WinterSpacing.lg,
          ),
          children: [
            ExcludeSemantics(
              child: Text(
                SetupLabels.hubEyebrow,
                style: text.labelLarge?.copyWith(
                  color: colors.accentSecondary,
                  letterSpacing: 3,
                ),
              ),
            ),
            const SizedBox(height: WinterSpacing.xs),
            Semantics(
              header: true,
              child: Text(SetupLabels.hubTitle, style: text.headlineMedium),
            ),
            const SizedBox(height: WinterSpacing.sm),
            Text(SetupLabels.hubSummary(setup), style: text.titleMedium),
            const SizedBox(height: WinterSpacing.xs),
            Text(
              SetupLabels.whenItStarts(setup),
              style: text.bodyLarge?.copyWith(color: colors.textSecondary),
            ),
            if (empty) ...[
              const SizedBox(height: WinterSpacing.sm),
              Text(SetupLabels.addAHabit, style: text.bodyLarge),
            ],
            const SizedBox(height: WinterSpacing.lg),
            // Zero habits: Continue Editing is the filled action ("Add a
            // habit to start." is said above).
            if (empty) ...[
              continueEditing,
              const SizedBox(height: WinterSpacing.sm),
              reviewAndStart,
            ] else ...[
              reviewAndStart,
              const SizedBox(height: WinterSpacing.sm),
              continueEditing,
            ],
            const SizedBox(height: WinterSpacing.xl),
            // One Settings row instead of six links (Phase 13D, spec
            // § 2.4, § 8), and Arc History when there is history.
            WinterCard(
              padding: const EdgeInsets.symmetric(vertical: WinterSpacing.xs),
              child: Column(
                children: [
                  SettingsNavRow(
                    title: 'Settings',
                    leading: const Icon(Icons.settings_outlined),
                    onTap: () => context.push(AppRoutes.settings),
                  ),
                  // Only with a finished Arc to show.
                  if (hasHistory)
                    SettingsNavRow(
                      title: 'Arc History',
                      leading: const Icon(Icons.history_rounded),
                      onTap: () => context.push(AppRoutes.arcs),
                    ),
                ],
              ),
            ),
            const SizedBox(height: WinterSpacing.lg),
            Center(
              child: TextButton(
                onPressed: () => confirmCancelSetup(context, ref),
                child: const Text(SetupLabels.hubCancelSetup),
              ),
            ),
          ],
        );
      },
    );
  }
}
