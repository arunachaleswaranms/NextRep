import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/arc_status.dart';
import '../../app/router/app_router.dart';
import '../../app/theme/winter_tokens.dart';
import '../../core/errors/app_failure.dart';
import '../../domain/winter_arc/arc_pause.dart';
import '../../domain/winter_arc/winter_arc_session.dart';
import '../../shared/formatting/arc_labels.dart';
import '../../shared/widgets/failure_view.dart';
import '../../shared/widgets/habit_icon.dart';
import '../../shared/widgets/loading_view.dart';
import '../../shared/widgets/winter_background.dart';
import '../../shared/winter_scene/scene_progress.dart';
import '../../shared/winter_scene/winter_scene.dart';
import '../settings/settings_hub_screen.dart';
import '../arc_pause/pause_labels.dart';
import '../arc_restart/restart_labels.dart';
import 'summary_controller.dart';
import '../../shared/widgets/winter_action_button.dart';
import '../../shared/widgets/winter_menu.dart';
import '../../shared/widgets/reduced_motion.dart';

/// End-of-Arc summary of arc [sessionId]: the summit, warm and fully
/// revealed, with the arc's results derived from its stored history. The
/// home of a completed arc, and the overview of any arc in Arc History.
/// Read-only.
class SummaryScreen extends ConsumerWidget {
  const SummaryScreen({super.key, required this.sessionId});

  final int sessionId;

  /// Delete Arc: the separate typed-DELETE screen (spec § 9.11, owner
  /// decision O11), for any finished arc. Nothing is deleted here.
  void _delete(BuildContext context, SummaryView view) =>
      context.push(AppRoutes.deleteArc(view.session.id));

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final view = ref.watch(summaryControllerProvider(sessionId));
    final resolution = ref.watch(arcResolutionProvider);
    // Another arc can only start from the latest completed arc, and only
    // while nothing is in setup or running.
    final isHome =
        resolution != null &&
        resolution.current == null &&
        resolution.latestCompleted?.id == sessionId;
    return Scaffold(
      body: WinterBackground(
        child: switch (view) {
          AsyncData(:final value) => _content(
            context,
            value,
            isHome: isHome,
            onDelete: value.session.status.isFinished
                ? () => _delete(context, value)
                : null,
          ),
          AsyncError(:final error, :final stackTrace) => SafeArea(
            child: FailureView(
              failure: toAppFailure(error, stackTrace),
              onRetry: () =>
                  ref.invalidate(summaryControllerProvider(sessionId)),
            ),
          ),
          _ => const LoadingView(),
        },
      ),
    );
  }

  /// "1 day", "12 days".
  static String _days(int count) => '$count ${count == 1 ? 'day' : 'days'}';

  Widget _content(
    BuildContext context,
    SummaryView view, {
    required bool isHome,
    required VoidCallback? onDelete,
  }) {
    final colors = context.winter;
    final text = Theme.of(context).textTheme;
    final summary = view.summary;
    final dates = arcDateRange(view.session, today: view.today);
    final strongest = summary.strongestHabit;
    final stats = [
      _StatData('Total XP', '${summary.totalXp}', Icons.bolt_rounded),
      _StatData(
        'Final level',
        'Level ${summary.level.level}',
        Icons.trending_up_rounded,
      ),
      _StatData('Perfect Days', '${summary.perfectDays}', Icons.star_rounded),
      _StatData(
        'Best Perfect streak',
        '${summary.bestPerfectStreak} ${summary.bestPerfectStreak == 1 ? 'day' : 'days'}',
        Icons.local_fire_department_rounded,
      ),
      _StatData(
        'Habits completed',
        '${summary.habitsCompleted}',
        Icons.check_circle_rounded,
      ),
      _StatData(
        'Minimum Days completed',
        '${summary.minimumDaysCompleted}',
        Icons.spa_rounded,
      ),
      _StatData(
        'Achievements',
        '${summary.achievementsUnlocked} / ${summary.achievementsTotal}',
        Icons.emoji_events_rounded,
      ),
      _StatData(
        'Consistency',
        '${summary.consistencyPercent}%',
        Icons.insights_rounded,
      ),
    ];

    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(
          // At least 340 tall, and taller when the heading needs it (large
          // text, a late-join line): the heading is laid out in flow, below
          // the Back and options buttons, and the scene fills behind it.
          child: Stack(
            children: [
              // Summit reveal: the walked trail draws itself to the top.
              Positioned.fill(
                child: SettlingTweenBuilder<double>(
                  tween: Tween(begin: 0, end: 1),
                  duration: context.motion.celebration * 3,
                  curve: WinterCurves.move,
                  builder: (context, reveal, _) => WinterScene(
                    // An arc ended early (schema v7) didn't reach the summit:
                    // its trail stops at its last counted day.
                    scene: switch (view.session.closedOn) {
                      final last? => SceneProgress(
                        dayNumber: view.session.dayNumberOf(last) ?? 1,
                      ),
                      null => SceneProgress.summit(),
                    },
                    trailReveal: reveal,
                    maxSnow: 36,
                  ),
                ),
              ),
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        colors.background.withValues(alpha: 0),
                        colors.background.withValues(alpha: 0.95),
                      ],
                      stops: const [0.4, 1],
                    ),
                  ),
                ),
              ),
              Container(
                constraints: const BoxConstraints(minHeight: 340),
                alignment: AlignmentDirectional.bottomStart,
                padding: EdgeInsets.fromLTRB(
                  WinterSpacing.lg,
                  MediaQuery.paddingOf(context).top + kToolbarHeight,
                  WinterSpacing.lg,
                  WinterSpacing.md,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      // An ended arc (schema v7) is never called complete.
                      switch ((
                        view.session.isSeasonal,
                        view.session.status == WinterArcStatus.ended,
                      )) {
                        (true, true) => 'SEASONAL WINTER ARC ENDED EARLY',
                        (false, true) => 'WINTER ARC ENDED EARLY',
                        (true, false) => 'SEASONAL WINTER ARC COMPLETE',
                        (false, false) => 'WINTER ARC COMPLETE',
                      },
                      style: text.labelLarge?.copyWith(
                        color: colors.warmLight,
                        letterSpacing: 3,
                      ),
                    ),
                    const SizedBox(height: WinterSpacing.xs),
                    // An ended arc reads "Ended early · Day 37 of 92",
                    // never its full length (spec § 6.5).
                    if (endedEarlyLabel(view.session) case final ended?)
                      Text(ended, style: text.headlineSmall)
                    else
                      Text(
                        view.session.isSeasonal
                            ? '${summary.totalDays}-day season'
                            : '${summary.totalDays} days',
                        style: text.displaySmall,
                      ),
                    Text(dates, style: text.bodyMedium),
                    // Total paused days (spec § 5.2 F11): the record is
                    // honest about the calendar the 92 days took.
                    if (pausedTotalLabel(
                          view.session.pausedDaysThrough(view.today),
                        )
                        case final paused?)
                      Text(paused, style: text.bodyMedium),
                    // Season length and participation are different
                    // things; consistency counts participated days.
                    if (joinedLabel(view.session) case final joined?)
                      Text(
                        joined,
                        style: text.bodyMedium?.copyWith(
                          color: colors.textPrimary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                  ],
                ),
              ),
              // Opened from Arc History rather than as the home.
              if (ModalRoute.of(context)?.canPop ?? false)
                const Positioned(
                  left: WinterSpacing.xs,
                  top: 0,
                  child: SafeArea(child: BackButton()),
                ),
              // Settings (Phase 13D, spec § 8) beside Arc options.
              Positioned(
                right: WinterSpacing.xs,
                top: 0,
                child: SafeArea(
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const SettingsButton(),
                      if (onDelete != null)
                        PopupMenuButton<void>(
                          tooltip: 'Arc options',
                          icon: const Icon(Icons.more_vert_rounded),
                          // Rows show keyboard focus as a ring (R1).
                          itemBuilder: (context) => [
                            winterMenuItem(
                              icon: Icons.delete_forever_rounded,
                              label: 'Delete Arc',
                              onTap: onDelete,
                              destructive: true,
                            ),
                          ],
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(
            WinterSpacing.md,
            WinterSpacing.sm,
            WinterSpacing.md,
            0,
          ),
          sliver: SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (strongest != null) ...[
                  _Panel(
                    accent: colors.celebration,
                    child: Row(
                      children: [
                        HabitIcon(iconKey: strongest.habit.iconKey),
                        const SizedBox(width: WinterSpacing.md),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'STRONGEST HABIT',
                                style: text.labelSmall?.copyWith(
                                  color: colors.celebration,
                                  letterSpacing: 1.5,
                                ),
                              ),
                              Text(
                                strongest.habit.title,
                                style: text.titleMedium,
                              ),
                              Text(
                                'Best streak ${_days(strongest.bestStreak)} · '
                                'done on ${_days(strongest.completedDays)}',
                                style: text.bodySmall,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: WinterSpacing.sm),
                ],
                for (var i = 0; i < stats.length; i += 2) ...[
                  IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(child: _Stat(stats[i])),
                        const SizedBox(width: WinterSpacing.sm),
                        Expanded(child: _Stat(stats[i + 1])),
                      ],
                    ),
                  ),
                  const SizedBox(height: WinterSpacing.sm),
                ],
              ],
            ),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(
            WinterSpacing.lg,
            WinterSpacing.sm,
            WinterSpacing.lg,
            WinterSpacing.xl,
          ),
          sliver: SliverToBoxAdapter(
            child: SafeArea(
              top: false,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // The shared button sizes (DS2; Phase 13C).
                  if (isHome) ...[
                    WinterActionButton.primary(
                      onPressed: () => context.push(AppRoutes.newArc),
                      icon: Icons.add_rounded,
                      label: 'Start New Arc',
                    ),
                    const SizedBox(height: WinterSpacing.sm),
                  ],
                  _SecondaryAction(
                    icon: Icons.terrain_rounded,
                    label: 'View Journey',
                    filled: !isHome,
                    onPressed: () =>
                        context.push(AppRoutes.arcJourney(view.session.id)),
                  ),
                  const SizedBox(height: WinterSpacing.sm),
                  _SecondaryAction(
                    icon: Icons.edit_note_rounded,
                    label: 'View Journal',
                    onPressed: () =>
                        context.push(AppRoutes.arcJournal(view.session.id)),
                  ),
                  const SizedBox(height: WinterSpacing.sm),
                  _SecondaryAction(
                    icon: Icons.emoji_events_rounded,
                    label: 'Achievements',
                    onPressed: () => context.push(
                      AppRoutes.arcAchievements(view.session.id),
                    ),
                  ),
                  // Insights across every Arc, on its existing route
                  // (Phase 13C, C10; before, only from Arc History).
                  const SizedBox(height: WinterSpacing.sm),
                  _SecondaryAction(
                    icon: Icons.insights_rounded,
                    label: 'Insights',
                    onPressed: () => context.push(AppRoutes.insights),
                  ),
                  if (isHome) ...[
                    const SizedBox(height: WinterSpacing.xs),
                    WinterActionButton.tertiary(
                      onPressed: () => context.push(AppRoutes.arcs),
                      icon: Icons.history_rounded,
                      label: 'Arc History',
                      expand: true,
                    ),
                    // About is in Settings, in the header (Phase 13D).
                  ],
                  const SizedBox(height: WinterSpacing.md),
                  Text(
                    view.session.status == WinterArcStatus.ended
                        ? 'This Winter Arc ended early and is kept as it '
                              'was. Its history is read-only.'
                        : 'Your Winter Arc is complete and kept as it was. '
                              'Its history is read-only.',
                    textAlign: TextAlign.center,
                    style: text.bodySmall,
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// A full-width summary action: filled for the primary one, outlined
/// otherwise.
class _SecondaryAction extends StatelessWidget {
  const _SecondaryAction({
    required this.icon,
    required this.label,
    required this.onPressed,
    this.filled = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onPressed;
  final bool filled;

  @override
  Widget build(BuildContext context) => filled
      ? WinterActionButton.primary(
          onPressed: onPressed,
          icon: icon,
          label: label,
        )
      : WinterActionButton.secondary(
          onPressed: onPressed,
          icon: icon,
          label: label,
          expand: true,
        );
}

final class _StatData {
  const _StatData(this.label, this.value, this.icon);

  final String label;
  final String value;
  final IconData icon;
}

class _Stat extends StatelessWidget {
  const _Stat(this.data);

  final _StatData data;

  @override
  Widget build(BuildContext context) {
    final colors = context.winter;
    final text = Theme.of(context).textTheme;
    return Semantics(
      container: true,
      label: '${data.label}: ${data.value}',
      excludeSemantics: true,
      child: _Panel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(data.icon, size: 18, color: colors.accentSecondary),
            const SizedBox(height: WinterSpacing.xs),
            Text(data.value, style: text.titleLarge),
            Text(data.label, style: text.bodySmall),
          ],
        ),
      ),
    );
  }
}

class _Panel extends StatelessWidget {
  const _Panel({required this.child, this.accent});

  final Widget child;
  final Color? accent;

  @override
  Widget build(BuildContext context) {
    final colors = context.winter;
    return Container(
      padding: const EdgeInsets.all(WinterSpacing.md),
      decoration: BoxDecoration(
        color: colors.glass,
        borderRadius: BorderRadius.circular(WinterRadii.card),
        border: Border.all(
          color: accent?.withValues(alpha: 0.6) ?? colors.glassBorder,
        ),
      ),
      child: child,
    );
  }
}
