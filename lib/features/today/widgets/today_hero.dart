import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../app/theme/winter_tokens.dart';
import '../../../domain/journey/arc_milestones.dart';
import '../../../domain/progress/day_summary.dart';
import '../../../domain/winter_arc/winter_arc_session.dart';
import '../../../shared/formatting/arc_labels.dart';
import '../../../shared/widgets/level_bar.dart';
import '../../../shared/widgets/progress_ring.dart';
import '../../../shared/widgets/status_chip.dart';
import '../../../shared/widgets/winter_progress_bar.dart';
import '../../../shared/winter_scene/scene_progress.dart';
import '../../../shared/winter_scene/winter_scene.dart';
import 'today_entrance.dart';

/// The Winter Arc command center at the top of Today: the living winter
/// world at today's stage, the day, today's completion, level and XP.
///
/// Everything shown comes from the persisted [DaySummary]; the scene only
/// visualises it (warmer on a Perfect Day, a recovery tint on a Minimum
/// Day) and is excluded from semantics.
class TodayHero extends StatelessWidget {
  const TodayHero({super.key, required this.summary});

  /// Height of the clear view of the scene in the middle of the hero.
  static const double sceneWindow = 92;

  /// Width of the bar beside "Next: …" (component geometry).
  static const double milestoneBarWidth = 56;

  final DaySummary summary;

  static SceneProgress sceneFor(DaySummary summary) => SceneProgress(
    dayNumber: switch (summary.position) {
      ArcInProgress(:final dayNumber) => dayNumber,
      ArcNotStarted() => 1,
      ArcFinished(:final totalDays) => totalDays,
      // A paused date (Freeze, Phase 12E2), or after an ended arc's last
      // day: the last day lived.
      ArcPaused(:final lastDayNumber) => lastDayNumber,
      ArcEnded(:final lastDayNumber) => lastDayNumber,
    },
    totalDays: summary.position.totalDays,
    dayCompletion: summary.completion.ratio,
    perfect: summary.isPerfect,
    minimum: summary.mode.isMinimum,
  );

  @override
  Widget build(BuildContext context) {
    final colors = context.winter;
    final text = Theme.of(context).textTheme;
    final completion = summary.completion;
    final minimum = summary.mode.isMinimum;
    final scene = sceneFor(summary);
    final perfect = summary.perfectDays;
    final ringColor = summary.isPerfect
        ? colors.celebration
        : minimum
        ? colors.recovery
        : colors.accentSecondary;
    final glow = summary.isPerfect
        ? colors.celebration
        : minimum
        ? colors.recovery
        : null;
    final next = summary.position is ArcInProgress
        ? nextMilestoneLabel(scene.dayNumber)
        : null;
    final toNext = next == null ? null : _towardsNext(scene.dayNumber);

    return AnimatedContainer(
      duration: context.motion.celebration,
      curve: WinterCurves.enter,
      decoration: BoxDecoration(
        color: colors.glass,
        borderRadius: BorderRadius.circular(WinterRadii.xl),
        border: Border.all(
          color: glow?.withValues(alpha: 0.7) ?? colors.glassBorder,
          width: glow == null ? 1 : 1.4,
        ),
        boxShadow: [
          if (glow != null)
            BoxShadow(
              color: glow.withValues(alpha: 0.2),
              blurRadius: 28,
              spreadRadius: -6,
            ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Stack(
            children: [
              // On Today's opening reveal the walked trail draws itself up
              // to today (Phase 13C motion addendum); otherwise it is whole.
              Positioned.fill(
                child: TodayEntrance.trail(
                  context,
                  (reveal) => WinterScene(scene: scene, trailReveal: reveal),
                ),
              ),
              // Keeps the text readable over the illustration.
              Positioned.fill(
                child: IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          colors.skyTop.withValues(alpha: 0.15),
                          colors.skyTop.withValues(alpha: 0),
                          colors.background.withValues(alpha: 0.82),
                        ],
                        stops: const [0, 0.35, 1],
                      ),
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(WinterSpacing.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Wrap(
                      spacing: WinterSpacing.sm,
                      runSpacing: WinterSpacing.xs,
                      children: [
                        _Chip(
                          label: milestoneTitle(scene.milestone),
                          icon: Icons.terrain_rounded,
                          color: colors.snow,
                        ),
                        AnimatedSwitcher(
                          duration: context.motion.standard,
                          child: minimum
                              ? _Chip(
                                  key: const ValueKey('minimum'),
                                  label: 'MINIMUM DAY',
                                  icon: Icons.local_fire_department_rounded,
                                  color: colors.recovery,
                                )
                              : summary.isPerfect
                              ? _Chip(
                                  key: const ValueKey('perfect'),
                                  label: 'PERFECT DAY',
                                  icon: Icons.star_rounded,
                                  color: colors.celebration,
                                )
                              : const SizedBox.shrink(),
                        ),
                      ],
                    ),
                    // Scene geometry, not spacing: the window onto the
                    // winter world between the chips and the ring. Halved
                    // with large text, where the facts below need the room
                    // (Phase 13C): the scene complements them.
                    SizedBox(
                      height: WinterLayout.isLargeText(context)
                          ? TodayHero.sceneWindow / 2
                          : TodayHero.sceneWindow,
                    ),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                dayTitle(summary.position),
                                style: text.headlineMedium?.copyWith(
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: WinterSpacing.xxs),
                              Text(
                                DateFormat('EEEE, d MMMM')
                                    .format(summary.date.toLocalDateTime()),
                                style: text.bodyMedium?.copyWith(
                                  color: colors.textPrimary.withValues(
                                    alpha: 0.8,
                                  ),
                                ),
                              ),
                              // A season joined late keeps its own day
                              // numbers; say so rather than look like Day 1.
                              if (summary.session.isSeasonal)
                                Text(
                                  summary.session.joinedLate
                                      ? 'Seasonal Winter Arc · joined Day '
                                            '${summary.session.joinDayNumber}'
                                      : 'Seasonal Winter Arc',
                                  style: text.bodySmall?.copyWith(
                                    color: colors.textPrimary.withValues(
                                      alpha: 0.8,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                        const SizedBox(width: WinterSpacing.sm),
                        Semantics(
                          label:
                              'Daily completion ${completion.percent} percent',
                          excludeSemantics: true,
                          child: ProgressRing(
                            ratio: completion.ratio,
                            semanticsLabel: 'Daily completion',
                            label: '${completion.percent}%',
                            color: ringColor,
                            size: 76,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              WinterSpacing.md,
              WinterSpacing.sm,
              WinterSpacing.md,
              WinterSpacing.md,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    _XpPill(xp: summary.totalXp),
                    const SizedBox(width: WinterSpacing.md),
                    Expanded(child: LevelBar(level: summary.level)),
                  ],
                ),
                if (perfect.total > 0 || next != null)
                  const SizedBox(height: WinterSpacing.sm),
                // The flame is decoration: spoken without it (C5).
                if (perfect.total > 0)
                  Semantics(
                    label:
                        'Perfect streak ${perfect.streak.current}, '
                        'best ${perfect.streak.best}, '
                        '${perfect.total} total',
                    excludeSemantics: true,
                    child: Text(
                      '🔥 Perfect streak ${perfect.streak.current} · '
                      'best ${perfect.streak.best} · '
                      '${perfect.total} total',
                      style: text.bodySmall?.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                  ),
                if (perfect.total > 0 && next != null)
                  const SizedBox(height: WinterSpacing.xs),
                // The next milestone, with a short bar of how far the climb
                // from the last one has come (Phase 13C motion addendum).
                // Its words are unchanged; the bar repeats them, so it isn't
                // spoken. On the same line, so the hero keeps its height.
                if (next != null && toNext != null)
                  Row(
                    children: [
                      ExcludeSemantics(
                        child: Icon(
                          Icons.flag_rounded,
                          size: 14,
                          color: colors.warmLight,
                        ),
                      ),
                      const SizedBox(width: WinterSpacing.xs),
                      Expanded(
                        child: Text(
                          'Next: $next',
                          style: text.bodySmall?.copyWith(
                            color: colors.textSecondary,
                          ),
                        ),
                      ),
                      const SizedBox(width: WinterSpacing.sm),
                      SizedBox(
                        width: TodayHero.milestoneBarWidth,
                        child: ExcludeSemantics(
                          child: WinterProgressBar(
                            value: toNext,
                            semanticsLabel: 'Progress to the next milestone',
                            color: colors.warmLight,
                          ),
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// How far Day [dayNumber] is from the last milestone reached to the next,
/// `0..1` (Day 9: 2 of the 7 days from First Camp to Forest Camp). Derived
/// from the day alone, as the "Next:" line is.
double _towardsNext(int dayNumber) {
  final reached = ArcMilestone.forDay(dayNumber);
  final next = reached.next;
  if (next == null) return 1;
  return (dayNumber - reached.day) / (next.day - reached.day);
}

class _Chip extends StatelessWidget {
  const _Chip({
    super.key,
    required this.label,
    required this.icon,
    required this.color,
  });

  final String label;
  final IconData icon;
  final Color color;

  // Over the scene image: a dark scrim fill under the coloured border.
  @override
  Widget build(BuildContext context) => StatusChip(
    label: label,
    icon: icon,
    color: color,
    emphasis: StatusChipEmphasis.onScene,
    iconSize: 13,
  );
}

class _XpPill extends StatelessWidget {
  const _XpPill({required this.xp});

  final int xp;

  @override
  Widget build(BuildContext context) {
    final colors = context.winter;
    return StatusChip(
      label: '$xp XP',
      color: colors.warmLight,
      icon: Icons.bolt_rounded,
      iconSize: 16,
      emphasis: StatusChipEmphasis.quiet,
      padding: const EdgeInsets.symmetric(
        horizontal: WinterSpacing.smd,
        vertical: WinterSpacing.xs,
      ),
      // Counts up to the new total; read as the text it shows.
      labelChild: AnimatedCount(
        value: xp,
        builder: (context, shown) => Text(
          '$shown XP',
          style: Theme.of(context).textTheme.labelLarge
              ?.copyWith(color: colors.textPrimary),
        ),
      ),
    );
  }
}
