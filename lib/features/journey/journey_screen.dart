import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/router/app_router.dart';
import '../../app/theme/winter_tokens.dart';
import '../../core/errors/app_failure.dart';
import '../../core/time/local_date.dart';
import '../../domain/journey/arc_milestones.dart';
import '../../domain/journey/arc_weeks.dart';
import '../../domain/journey/journey_day.dart';
import '../../domain/journey/journey_overview.dart';
import '../../domain/winter_arc/winter_arc_session.dart';
import '../../shared/help/help_topics.dart';
import '../../shared/widgets/contextual_help.dart';
import '../../shared/formatting/arc_labels.dart';
import '../../shared/widgets/failure_view.dart';
import '../../shared/widgets/level_bar.dart';
import '../../shared/widgets/loading_view.dart';
import '../../shared/widgets/reduced_motion.dart';
import '../../shared/widgets/winter_card.dart';
import '../../shared/widgets/winter_focus_ring.dart';
import '../../shared/winter_scene/scene_progress.dart';
import '../../shared/winter_scene/winter_scene.dart';
import '../achievements/widgets/trophy_button.dart';
import 'journey_controller.dart';
import 'widgets/arc_calendar_view.dart';
import 'widgets/journey_day_style.dart';
import 'widgets/journey_marker.dart';
import 'widgets/journey_path.dart';

/// The two layouts of the same Journey: the climb, or the Arc Consistency
/// Calendar's 13 week blocks.
enum JourneyView { path, calendar }

/// The Journey tab's layout chosen last, for as long as the app runs
/// (Phase 13C, C9): leaving Journey for another tab or screen and coming
/// back keeps it; a new app session starts on the Path again. Memory only:
/// never stored, backed up or read from storage. A past Arc's Journey
/// (Arc History) keeps its own choice while it is open, as in v1.3, and
/// doesn't change this one.
final journeyViewProvider = NotifierProvider<JourneyViewChoice, JourneyView>(
  JourneyViewChoice.new,
);

class JourneyViewChoice extends Notifier<JourneyView> {
  @override
  JourneyView build() => JourneyView.path;

  void show(JourneyView view) => state = view;
}

/// Journey v2: the arc's days as a climb up the mountain, from stored
/// history. Without [sessionId] it shows the active arc (the Journey tab);
/// with one, that arc from Arc History, read-only.
///
/// A Path | Calendar switch (Phase 12C) shows the same loaded Journey as
/// the Arc Consistency Calendar instead. On the Journey tab the choice
/// lasts for the app session ([journeyViewProvider]); on a past Arc it
/// lasts while the screen is open. It is never stored; switching reads and
/// writes nothing.
class JourneyScreen extends ConsumerStatefulWidget {
  const JourneyScreen({super.key, this.sessionId});

  final int? sessionId;

  /// Below this height Journey's body counts as short (a phone in
  /// landscape).
  static const shortMaxHeight = 480.0;

  /// The narrowest column the header and the path are each laid out in:
  /// the smallest portrait width qualified (320 dp).
  static const minColumnWidth = 320.0;

  /// The share of the width the header column takes side by side.
  static const sideBySideHeaderShare = 0.42;

  /// Whether Journey's body of [size] lays the header beside the path: a
  /// short body wide enough for two columns of [minColumnWidth].
  static bool sideBySide(Size size) =>
      size.height < shortMaxHeight && size.width >= 2 * minColumnWidth;

  /// The header column's width side by side.
  static double headerColumnWidth(double width) =>
      math.max(width * sideBySideHeaderShare, minColumnWidth);

  /// The most height the stacked header takes before it scrolls: a third
  /// of a short body (too narrow for two columns), else half.
  static double stackedHeaderMaxHeight(double height) =>
      height < shortMaxHeight ? height / 3 : height / 2;

  @override
  ConsumerState<JourneyScreen> createState() => _JourneyScreenState();
}

class _JourneyScreenState extends ConsumerState<JourneyScreen> {
  late final AppLifecycleListener _lifecycle;

  /// The calendar is built the first time it is shown, then kept (with
  /// its scroll position) while the screen is open, as the path is.
  bool _calendarBuilt = false;

  /// A past Arc's choice, while its Journey is open (v1.3's behaviour).
  JourneyView _pastArcView = JourneyView.path;

  /// Keeps the path and the calendar (and their scroll positions) when a
  /// rotation moves them between the stacked and the side-by-side layout.
  final _viewsKey = GlobalKey(debugLabel: 'journey-views');

  void _show(JourneyView view) => widget.sessionId == null
      ? ref.read(journeyViewProvider.notifier).show(view)
      : setState(() => _pastArcView = view);

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onResume: () {
        // A historical arc never changes; only the active arc's Journey
        // re-reads on resume.
        if (widget.sessionId == null) ref.invalidate(journeyControllerProvider);
      },
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  void _retry() => switch (widget.sessionId) {
    null => ref.invalidate(journeyControllerProvider),
    final id => ref.invalidate(arcJourneyProvider(id)),
  };

  @override
  Widget build(BuildContext context) {
    final journey = switch (widget.sessionId) {
      null => ref.watch(journeyControllerProvider),
      final id => ref.watch(arcJourneyProvider(id)),
    };
    final colors = context.winter;
    final view = widget.sessionId == null
        ? ref.watch(journeyViewProvider)
        : _pastArcView;
    if (view == JourneyView.calendar) _calendarBuilt = true;
    // Keep showing the previous Journey while a refresh is loading, so the
    // path (and its scroll position) is not torn down.
    final value = journey.hasError ? null : journey.value;
    // Built here rather than in the LayoutBuilder below, so a new height
    // alone (the keyboard opening over another tab, which resizes this one
    // behind it) doesn't rebuild the path or the calendar: see [JourneyPath].
    final header = value == null
        ? const SizedBox.shrink()
        : _Header(journey: value, historical: widget.sessionId != null);
    final views = value == null
        ? const SizedBox.shrink()
        : IndexedStack(
            key: _viewsKey,
            index: view.index,
            children: [
              _FadeInWhenShown(
                shown: view == JourneyView.path,
                child: JourneyPath(journey: value),
              ),
              if (_calendarBuilt)
                _FadeInWhenShown(
                  shown: view == JourneyView.calendar,
                  child: ArcCalendarView(
                    journey: value,
                    historical: widget.sessionId != null,
                  ),
                )
              else
                const SizedBox.shrink(),
            ],
          );
    return Scaffold(
      backgroundColor: colors.background,
      body: Stack(
        fit: StackFit.expand,
        children: [
          if (value != null) ...[
            WinterScene(scene: _backdrop(value), showTrail: false, maxSnow: 30),
            // Dims the world so the path and its labels stay readable.
            ColoredBox(color: colors.background.withValues(alpha: 0.45)),
          ],
          SafeArea(
            bottom: false,
            child: switch (journey) {
              _ when value != null => LayoutBuilder(
                builder: (context, constraints) {
                  // A short, wide screen (a phone in landscape) puts the
                  // header beside the path instead of above it, so the
                  // path keeps the full height (Phase 13H, the owner's
                  // decision on the landscape Journey viewport: Option C).
                  // The header scrolls in its column; the Path / Calendar
                  // switch stays pinned below it.
                  if (JourneyScreen.sideBySide(constraints.biggest)) {
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        SizedBox(
                          width: JourneyScreen.headerColumnWidth(
                            constraints.maxWidth,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Expanded(
                                child: SingleChildScrollView(
                                  primary: false,
                                  child: header,
                                ),
                              ),
                              _ViewSwitch(view: view, onChanged: _show),
                            ],
                          ),
                        ),
                        Expanded(child: views),
                      ],
                    );
                  }
                  // With large text the header scrolls within at most half
                  // the height (a third on a short screen too narrow for
                  // two columns), so the path always keeps room.
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      ConstrainedBox(
                        constraints: BoxConstraints(
                          maxHeight: JourneyScreen.stackedHeaderMaxHeight(
                            constraints.maxHeight,
                          ),
                        ),
                        child: SingleChildScrollView(
                          primary: false,
                          child: header,
                        ),
                      ),
                      _ViewSwitch(view: view, onChanged: _show),
                      Expanded(child: views),
                    ],
                  );
                },
              ),
              AsyncError(:final error, :final stackTrace) => FailureView(
                failure: toAppFailure(error, stackTrace),
                onRetry: _retry,
              ),
              _ => const LoadingView(),
            },
          ),
        ],
      ),
    );
  }

  static SceneProgress _backdrop(JourneyOverview journey) => SceneProgress(
    dayNumber: switch (journey.position) {
      ArcInProgress(:final dayNumber) => dayNumber,
      ArcNotStarted() => 1,
      ArcFinished(:final totalDays) => totalDays,
      // A paused date (Freeze, Phase 12E2), or after an ended arc's last
      // day: the last day lived.
      ArcPaused(:final lastDayNumber) => lastDayNumber,
      ArcEnded(:final lastDayNumber) => lastDayNumber,
    },
    totalDays: journey.position.totalDays,
  );
}

/// Fades [child] in each time it becomes the [shown] view of Journey's
/// Path / Calendar switch. Keeps its state either way; a first build, a
/// refresh or a rebuild doesn't fade. Immediate under reduced motion, and
/// reduced motion turned on mid-fade shows the view in full at once.
class _FadeInWhenShown extends StatefulWidget {
  const _FadeInWhenShown({required this.shown, required this.child});

  final bool shown;
  final Widget child;

  @override
  State<_FadeInWhenShown> createState() => _FadeInWhenShownState();
}

class _FadeInWhenShownState extends State<_FadeInWhenShown>
    with SingleTickerProviderStateMixin, ReducedMotionSettle {
  late final AnimationController _opacity = AnimationController(
    vsync: this,
    value: 1,
  );

  @override
  void didUpdateWidget(_FadeInWhenShown oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.shown && !oldWidget.shown) {
      final duration = context.motion.standard;
      if (duration == Duration.zero) {
        _opacity.value = 1;
      } else {
        _opacity
          ..value = 0
          ..animateTo(1, duration: duration, curve: WinterCurves.enter);
      }
    }
  }

  @override
  void settleForReducedMotion() => _opacity.value = 1;

  @override
  void dispose() {
    _opacity.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FadeTransition(
    opacity: _opacity,
    alwaysIncludeSemantics: true,
    child: widget.child,
  );
}

class _Header extends StatelessWidget {
  const _Header({required this.journey, required this.historical});

  final JourneyOverview journey;

  /// Shown from Arc History: names the arc by its dates.
  final bool historical;

  @override
  Widget build(BuildContext context) {
    final colors = context.winter;
    final text = Theme.of(context).textTheme;
    final perfect = journey.perfectDays;
    final day = switch (journey.position) {
      ArcInProgress(:final dayNumber) => dayNumber,
      ArcNotStarted() => 1,
      ArcFinished(:final totalDays) => totalDays,
      // A paused date (Freeze, Phase 12E2), or after an ended arc's last
      // day: the last day lived.
      ArcPaused(:final lastDayNumber) => lastDayNumber,
      ArcEnded(:final lastDayNumber) => lastDayNumber,
    };
    // The Weekly Review opens on the current (or paused) week, Week 13 of
    // a completed Arc, or an ended Arc's last week. Hidden while no week
    // can be reviewed (before the participation start).
    final reviewWeek = ArcWeeks.of(journey.session, journey.today).defaultWeek;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        WinterSpacing.md,
        WinterSpacing.xs,
        WinterSpacing.md,
        WinterSpacing.sm,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              if (context.canPop()) ...[
                const BackButton(),
                const SizedBox(width: WinterSpacing.xs),
              ],
              Expanded(
                child: Text(
                  'JOURNEY',
                  style: text.labelLarge?.copyWith(
                    color: colors.accentSecondary,
                    letterSpacing: 3,
                  ),
                ),
              ),
              // The former Legend (Phase 13D): its markers, then the
              // topic's points (E39, E38's second sentence).
              ContextualHelpButton(
                topic: HelpTopics.journey,
                figure: (_) => _LegendMarkers(
                  showNotJoined: journey.session.joinedLate,
                  showNotReached:
                      journey.session.status == WinterArcStatus.ended,
                ),
              ),
              TrophyButton(sessionId: historical ? journey.session.id : null),
            ],
          ),
          if (historical || journey.session.isSeasonal)
            Text(
              arcHeading(journey.session, today: journey.today),
              style: text.bodyMedium?.copyWith(color: colors.textSecondary),
            ),
          Text(dayTitle(journey.position), style: text.headlineSmall),
          if (journey.session.joinedLate)
            Text(
              // E38: the fact stays (class C); the rule is in "About the
              // Journey" (class B, Phase 13D).
              'Joined on Day ${journey.session.joinDayNumber}.',
              style: text.bodySmall?.copyWith(color: colors.textSecondary),
            ),
          Text(
            '${chapterTitle(JourneyChapter.forDay(day))} · '
            '${milestoneTitle(ArcMilestone.forDay(day))}',
            style: text.bodyMedium?.copyWith(color: colors.textPrimary),
          ),
          if (reviewWeek != null) ...[
            const SizedBox(height: WinterSpacing.xs),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: OutlinedButton.icon(
                onPressed: () => context.push(
                  historical
                      ? AppRoutes.arcReview(journey.session.id, reviewWeek)
                      : AppRoutes.activeReview(reviewWeek),
                ),
                icon: const Icon(Icons.calendar_view_week_rounded),
                label: Text('Week $reviewWeek review'),
              ),
            ),
          ],
          const SizedBox(height: WinterSpacing.sm),
          WinterCard(
            padding: const EdgeInsets.fromLTRB(
              WinterSpacing.md,
              WinterSpacing.sm,
              WinterSpacing.md,
              WinterSpacing.smd,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    _Stat(label: 'Perfect Days', value: '${perfect.total}'),
                    _Stat(
                      label: 'Perfect streak',
                      value: '${perfect.streak.current}',
                    ),
                    _Stat(label: 'Best', value: '${perfect.streak.best}'),
                  ],
                ),
                const SizedBox(height: WinterSpacing.sm),
                LevelBar(level: journey.level),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Expanded(
      child: Column(
        children: [
          Text(value, style: text.titleLarge),
          Text(label, style: text.bodySmall, textAlign: TextAlign.center),
        ],
      ),
    );
  }
}

/// What each marker means, drawn above "About the Journey"'s points:
/// shapes and icons, not only colours. Shared by the Path and the
/// Calendar, which use the same states and words.
class _LegendMarkers extends StatelessWidget {
  const _LegendMarkers({
    required this.showNotJoined,
    required this.showNotReached,
  });

  /// Include the "before you joined" marker of a seasonal arc joined late.
  final bool showNotJoined;

  /// Include the "not reached" marker of an ended arc.
  final bool showNotReached;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final sample = LocalDate(2026, 10, 7);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final state in JourneyDayState.values)
          // Only a seasonal arc joined late has days before joining, and
          // only an ended arc days it did not reach.
          if ((showNotJoined || state != JourneyDayState.notJoined) &&
              (showNotReached || state != JourneyDayState.notReached))
            Row(
              children: [
                ExcludeSemantics(
                  child: JourneyMarker(
                    day: JourneyDay(
                      dayNumber: 7,
                      date: sample,
                      state: state,
                      isToday: state == JourneyDayState.today,
                      xpEarned: 0,
                    ),
                  ),
                ),
                const SizedBox(width: WinterSpacing.sm),
                Expanded(child: Text(state.label, style: text.bodyLarge)),
              ],
            ),
      ],
    );
  }
}

/// Path | Calendar: two layouts of the same Journey (spec § 7.1).
class _ViewSwitch extends StatelessWidget {
  const _ViewSwitch({required this.view, required this.onChanged});

  final JourneyView view;
  final ValueChanged<JourneyView> onChanged;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(
      WinterSpacing.md,
      0,
      WinterSpacing.md,
      WinterSpacing.xs,
    ),
    child: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: ArcCalendarView.maxWidth),
        child: SizedBox(
          width: double.infinity,
          child: SegmentedButton<JourneyView>(
            showSelectedIcon: false,
            // The focused segment rings itself (_SegmentLabel, R4), so the
            // outline keeps Material's colours instead of the theme's ring,
            // which Material would draw around both segments.
            style: ButtonStyle(
              // Material's padding for a segment with an icon (12, 8, 16, 8
              // at 1× text, 4 at the sides from 2×), which these segments
              // have inside their label (_SegmentLabel).
              padding: WidgetStatePropertyAll(
                ButtonStyleButton.scaledPadding(
                  const EdgeInsetsDirectional.fromSTEB(
                    WinterSpacing.smd,
                    WinterSpacing.sm,
                    WinterSpacing.md,
                    WinterSpacing.sm,
                  ),
                  const EdgeInsets.symmetric(horizontal: WinterSpacing.xs),
                  const EdgeInsets.symmetric(horizontal: WinterSpacing.xs),
                  MediaQuery.textScalerOf(context).scale(14) / 14,
                ),
              ),
              side: WidgetStateProperty.resolveWith((states) {
                final scheme = Theme.of(context).colorScheme;
                return BorderSide(
                  color: states.contains(WidgetState.disabled)
                      ? scheme.onSurface.withValues(alpha: 0.12)
                      : scheme.outline,
                );
              }),
            ),
            // Each segment shows its own keyboard focus (R4): Material
            // rings only the whole control and tints the segment.
            segments: const [
              ButtonSegment(
                value: JourneyView.path,
                label: _SegmentLabel(icon: Icons.route_rounded, label: 'Path'),
              ),
              ButtonSegment(
                value: JourneyView.calendar,
                label: _SegmentLabel(
                  icon: Icons.calendar_month_rounded,
                  label: 'Calendar',
                ),
              ),
            ],
            selected: {view},
            onSelectionChanged: (selected) => onChanged(selected.single),
          ),
        ),
      ),
    ),
  );
}

/// A segment's icon and label, ringed while that segment has keyboard
/// focus (R4). The ring sits inside the segment, around its content, in
/// the segment's own text colour: light on the plain segment, the selected
/// colour's text on the selected one, so it keeps 3:1 on either fill.
///
/// The content is laid out as Material lays out a segment's icon and
/// label, so the segment keeps v1.3's size: "Calendar" stays on one line at
/// 360 dp and 2× text. The ring is painted in the segment's padding and
/// takes no space, so nothing moves when it appears.
class _SegmentLabel extends StatelessWidget {
  const _SegmentLabel({required this.icon, required this.label});

  final IconData icon;
  final String label;

  /// The ring and a 1 dp gap, beside the content: inside the 4 dp side
  /// padding a segment keeps at 2× text. Above and below, the label's line
  /// height leaves the room, as the segment has no vertical padding at 2×.
  static const _ringInset = WinterSizes.focusRing + 1;

  @override
  Widget build(BuildContext context) => WinterEnclosingFocusRing(
    builder: (context, ring) {
      final color = DefaultTextStyle.of(context).style.color;
      final scale =
          (MediaQuery.textScalerOf(context).scale(14) / 14).clamp(1.0, 2.0) - 1;
      return WinterRingOverlay(
        ring: ring?.copyWith(color: color),
        borderRadius: BorderRadius.circular(WinterRadii.xs),
        outset: const EdgeInsets.symmetric(horizontal: _ringInset),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          // Material's icon gap: 8 at 1× text, 4 from 2×.
          spacing: WinterSpacing.sm - WinterSpacing.xs * scale,
          children: [
            Icon(icon, size: 18, color: color),
            // One line always: where the label doesn't fit (2× text on a
            // 320 dp phone, or in the side-by-side header's column) it
            // shrinks a little rather than break inside "Calendar".
            Flexible(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(label, softWrap: false),
              ),
            ),
          ],
        ),
      );
    },
  );
}
