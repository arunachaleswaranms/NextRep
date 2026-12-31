import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../app/theme/winter_tokens.dart';
import '../../../domain/journey/arc_milestones.dart';
import '../../../domain/journey/journey_day.dart';
import '../../../domain/journey/journey_overview.dart';
import '../../../domain/winter_arc/winter_arc_session.dart';
import '../../../shared/formatting/arc_labels.dart';
import '../../../shared/winter_scene/cabin_layer.dart';
import '../../../shared/winter_scene/mountain_layer.dart';
import '../../../shared/winter_scene/scene_progress.dart';
import '../../../shared/winter_scene/sky_layer.dart';
import 'day_detail_sheet.dart';
import 'journey_marker.dart';
import '../../../shared/widgets/reduced_motion.dart';

/// Shared by every row label, rather than built per row.
final _dayMonth = DateFormat('d MMM');

/// An entry of the path, bottom (Day 1) to top (the summit).
sealed class PathItem {
  const PathItem();
}

final class TrailheadItem extends PathItem {
  const TrailheadItem();
}

final class ChapterItem extends PathItem {
  const ChapterItem(this.chapter, this.days);

  final JourneyChapter chapter;

  /// The chapter's days, first day first.
  final List<JourneyDay> days;
}

final class DayItem extends PathItem {
  const DayItem(this.day);

  final JourneyDay day;
}

final class SummitItem extends PathItem {
  const SummitItem(this.day);

  /// The last day of the arc.
  final JourneyDay day;
}

/// Where everything sits on the path. Extents are fixed per item kind (and
/// grow with the text scale), so the list stays lazy and the scroll offset
/// of any day is known without building it.
final class JourneyPathLayout {
  /// [minChapterExtent] makes room for the tallest chapter card measured at
  /// the view's width (F3): its heading wraps rather than being cut short.
  JourneyPathLayout(
    List<JourneyDay> days, {
    double textScale = 1,
    double minChapterExtent = 0,
  }) {
    final growth = (textScale - 1).clamp(0.0, 2.0);
    // Room for a day's label and its milestone, each on up to two lines
    // (Phase 13C: at 360 dp and 2× text "TODAY · Day 19" was cut short on
    // one line).
    dayExtent = math.max(72 + 16 * growth, 68 * textScale);
    chapterExtent = math.max(104 + 44 * growth, minChapterExtent);
    items.add(const TrailheadItem());
    for (final chapter in JourneyChapter.values) {
      final inChapter = [
        for (final d in days)
          if (chapter.contains(d.dayNumber)) d,
      ];
      if (inChapter.isEmpty) continue;
      items.add(ChapterItem(chapter, inChapter));
      items.addAll(inChapter.map(DayItem.new));
    }
    if (days.isNotEmpty) items.add(SummitItem(days.last));
    var start = 0.0;
    for (final item in items) {
      starts.add(start);
      start += extentOf(item);
    }
    total = start;
  }

  static const double trailheadExtent = 112;
  static const double summitExtent = 236;
  late final double dayExtent;
  late final double chapterExtent;

  /// Bottom to top.
  final List<PathItem> items = [];

  /// Distance of each item's bottom edge from the bottom of the path.
  final List<double> starts = [];
  late final double total;

  double extentOf(PathItem item) => switch (item) {
    TrailheadItem() => trailheadExtent,
    ChapterItem() => chapterExtent,
    DayItem() => dayExtent,
    SummitItem() => summitExtent,
  };

  int indexOfDay(int dayNumber) => items.indexWhere(
    (item) => item is DayItem && item.day.dayNumber == dayNumber,
  );

  /// Height (from the bottom of the path) of the centre of [index].
  double centerOf(int index) => starts[index] + extentOf(items[index]) / 2;

  /// The scroll offset that centres [index] in a [viewport] tall view.
  double offsetToShow(int index, double viewport) =>
      (centerOf(index) - viewport / 2).clamp(
        0.0,
        math.max(0, total - viewport),
      );

  /// The path's horizontal position at height [y] for a [width] wide view.
  static double pathX(double y, double width) {
    final amplitude = (width / 2 - 76).clamp(24.0, 120.0);
    return width / 2 + amplitude * math.sin(y / 130 + 0.4);
  }
}

/// The 92 days as a winding trail up the mountain, Day 1 at the bottom and
/// the summit on top. Opens centred on today.
///
/// The list depends on the width, not the height, and is kept when only the
/// height changes. Besides saving work, this avoids a Flutter 3.47 defect
/// (flutter/flutter#195316, A11Y-1): each tab stays alive, so the keyboard
/// opening over another tab resizes this one behind it; rebuilding its
/// markers there, while the accessibility tree leaves them out, could throw
/// in `PipelineOwner.flushSemantics` and leave that tree out of date.
class JourneyPath extends StatefulWidget {
  const JourneyPath({super.key, required this.journey});

  final JourneyOverview journey;

  /// Where everything sits for [days] in a [width] wide path, at the text
  /// size of [context]: the layout the path itself uses.
  static JourneyPathLayout layoutOf(
    BuildContext context,
    List<JourneyDay> days,
    double width,
  ) => JourneyPathLayout(
    days,
    textScale: MediaQuery.textScalerOf(context).scale(14) / 14,
    minChapterExtent: _ChapterRow.extentFor(context, width),
  );

  @override
  State<JourneyPath> createState() => _JourneyPathState();
}

class _JourneyPathState extends State<JourneyPath> {
  ScrollController? _controller;

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final journey = widget.journey;
    // The list for [builtWidth], for as long as this build is current: a new
    // journey, theme or text size builds again and starts afresh.
    double? builtWidth;
    Widget? list;
    return LayoutBuilder(
      // Reads the theme and the text size through this state's own context,
      // so that a change to them builds again.
      builder: (_, constraints) {
        final width = constraints.maxWidth;
        if (list case final list? when width == builtWidth) return list;
        builtWidth = width;
        final layout = JourneyPath.layoutOf(context, journey.days, width);
        final todayIndex = journey.days.indexWhere((d) => d.isToday);
        // The walked trail ends at today's marker, or at the summit once
        // over. A season joined late is only walked from the day the user
        // joined.
        final joinIndex = journey.session.joinedLate
            ? journey.days.indexWhere((d) => !d.isNotJoined)
            : -1;
        final litFrom = joinIndex > 0
            ? layout.centerOf(
                layout.indexOfDay(journey.days[joinIndex].dayNumber),
              )
            : 0.0;
        // Every day lived: the trail reaches the summit. Never for an ended
        // arc (schema v7), even one that ended on Day 92: it did not run to
        // its close (ARC_CONTROL_SPEC § 6.5), so its trail stops at its last
        // day.
        final reachedSummit =
            journey.session.status != WinterArcStatus.ended &&
            journey.days.every((d) => !d.isFuture);
        // Without a today marker (before the start, on or after an ended
        // arc's last day, or on a paused date: schema v7) the trail ends at
        // the last day that has a record. Before v7 that case only meant
        // "before the start", which has none.
        final lastLived = journey.days.lastIndexWhere((d) => d.record != null);
        final litUntil = todayIndex >= 0
            ? layout.centerOf(
                layout.indexOfDay(journey.days[todayIndex].dayNumber),
              )
            : reachedSummit
            ? layout.total
            : lastLived >= 0
            ? layout.centerOf(
                layout.indexOfDay(journey.days[lastLived].dayNumber),
              )
            : 0.0;
        // Opens on today; else on the summit once reached; else on the last
        // day lived (an ended or paused arc); else at the trailhead.
        final initialIndex = todayIndex >= 0
            ? layout.indexOfDay(journey.days[todayIndex].dayNumber)
            : reachedSummit
            ? layout.items.length - 1
            : lastLived >= 0
            ? layout.indexOfDay(journey.days[lastLived].dayNumber)
            : 0;
        // Created once, so refreshes keep the scroll position.
        _controller ??= ScrollController(
          initialScrollOffset: layout.offsetToShow(
            initialIndex,
            constraints.maxHeight,
          ),
        );
        return list = ListView.builder(
          controller: _controller,
          reverse: true,
          itemCount: layout.items.length,
          itemExtentBuilder: (index, _) => layout.extentOf(layout.items[index]),
          itemBuilder: (context, index) {
            final item = layout.items[index];
            final slice = _PathSlice(
              start: layout.starts[index],
              extent: layout.extentOf(item),
              litFrom: litFrom,
              litUntil: litUntil,
              chapter: switch (item) {
                DayItem(:final day) => JourneyChapter.forDay(day.dayNumber),
                ChapterItem(:final chapter) => chapter,
                TrailheadItem() => JourneyChapter.frozenForest,
                SummitItem() => JourneyChapter.summitApproach,
              },
              seed: index,
            );
            return switch (item) {
              DayItem(:final day) => _DayRow(
                key: ValueKey(day.dayNumber),
                day: day,
                joinDay: journey.session.joinDayNumber,
                width: width,
                center: layout.centerOf(index),
                slice: slice,
              ),
              ChapterItem() => _ChapterRow(
                item: item,
                width: width,
                center: layout.centerOf(index),
                slice: slice,
              ),
              TrailheadItem() => _TrailheadRow(slice: slice),
              SummitItem(:final day) => _SummitRow(
                day: day,
                reached: litUntil >= layout.total,
                slice: slice,
              ),
            };
          },
        );
      },
    );
  }
}

/// The part of the trail behind one item.
final class _PathSlice {
  const _PathSlice({
    required this.start,
    required this.extent,
    required this.litUntil,
    required this.chapter,
    required this.seed,
    this.litFrom = 0,
  });

  final double start;
  final double extent;

  /// The walked trail runs from [litFrom] to [litUntil] (path offsets):
  /// from the day the user joined to today.
  final double litFrom;
  final double litUntil;
  final JourneyChapter chapter;
  final int seed;
}

class _SlicePainter extends CustomPainter {
  const _SlicePainter({
    required this.slice,
    required this.colors,
    this.toTop = 1,
  });

  final _PathSlice slice;
  final WinterColors colors;

  /// Share of the item's height (from the bottom) the trail runs through.
  final double toTop;

  @override
  void paint(Canvas canvas, Size size) {
    _decorate(canvas, size);
    final lit = Path();
    final unlit = <Offset>[];
    var litStarted = false;
    final top = size.height * (1 - toTop);
    for (var y = size.height; y >= top - 0.01; y -= 3) {
      final g = slice.start + size.height - y;
      final point = Offset(JourneyPathLayout.pathX(g, size.width), y);
      if (g >= slice.litFrom && g <= slice.litUntil) {
        litStarted
            ? lit.lineTo(point.dx, point.dy)
            : lit.moveTo(point.dx, point.dy);
        litStarted = true;
      } else {
        unlit.add(point);
      }
    }
    final dash = Paint()
      ..color = colors.snow.withValues(alpha: 0.25)
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i + 1 < unlit.length; i += 3) {
      canvas.drawLine(unlit[i], unlit[i + 1], dash);
    }
    if (!litStarted) return;
    canvas.drawPath(
      lit,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 7
        ..strokeCap = StrokeCap.round
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5)
        ..color = colors.accentSecondary.withValues(alpha: 0.45),
    );
    canvas.drawPath(
      lit,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4
        ..strokeCap = StrokeCap.round
        ..color = Color.lerp(colors.accentSecondary, colors.snow, 0.4)!,
    );
  }

  /// Sparse scenery at the far edge, away from the trail.
  void _decorate(Canvas canvas, Size size) {
    if (slice.seed.isOdd) return;
    final random = math.Random(slice.seed);
    final mid = slice.start + size.height / 2;
    final trailLeft = JourneyPathLayout.pathX(mid, size.width) < size.width / 2;
    final x = trailLeft
        ? size.width - 14 - random.nextDouble() * 16
        : 14 + random.nextDouble() * 16;
    final base = Offset(x, size.height * (0.55 + random.nextDouble() * 0.35));
    final body = Paint()..color = colors.mountainMid.withValues(alpha: 0.9);
    final snow = Paint()..color = colors.snow.withValues(alpha: 0.55);
    switch (slice.chapter) {
      case JourneyChapter.frozenForest || JourneyChapter.firstAscent:
        final h = 22 + random.nextDouble() * 14;
        for (var tier = 0; tier < 3; tier++) {
          final t = base.dy - h + tier * h * 0.3;
          final half = h * (0.14 + tier * 0.08);
          canvas.drawPath(
            Path()
              ..moveTo(base.dx, t)
              ..lineTo(base.dx + half, t + h * 0.45)
              ..lineTo(base.dx - half, t + h * 0.45)
              ..close(),
            body,
          );
        }
        canvas.drawCircle(Offset(base.dx, base.dy - h + 2), 1.6, snow);
      case JourneyChapter.ridge || JourneyChapter.highMountain:
        final w = 16 + random.nextDouble() * 12;
        final rock = Path()
          ..moveTo(base.dx - w / 2, base.dy)
          ..lineTo(base.dx - w * 0.2, base.dy - w * 0.7)
          ..lineTo(base.dx + w * 0.15, base.dy - w * 0.5)
          ..lineTo(base.dx + w / 2, base.dy)
          ..close();
        canvas.drawPath(rock, body);
        canvas.drawPath(
          Path()
            ..moveTo(base.dx - w * 0.28, base.dy - w * 0.55)
            ..lineTo(base.dx - w * 0.2, base.dy - w * 0.7)
            ..lineTo(base.dx + w * 0.15, base.dy - w * 0.5)
            ..close(),
          snow,
        );
      case JourneyChapter.auroraPass:
        final glint = Paint()
          ..color = colors.auroraGreen.withValues(alpha: 0.5)
          ..strokeWidth = 1.2;
        canvas.drawLine(
          base - const Offset(4, 0),
          base + const Offset(4, 0),
          glint,
        );
        canvas.drawLine(
          base - const Offset(0, 4),
          base + const Offset(0, 4),
          glint,
        );
      case JourneyChapter.summitApproach:
        canvas.drawOval(
          Rect.fromCenter(center: base, width: 34, height: 9),
          Paint()..color = colors.snow.withValues(alpha: 0.18),
        );
    }
  }

  @override
  bool shouldRepaint(_SlicePainter old) =>
      old.colors != colors ||
      old.toTop != toTop ||
      old.slice.start != slice.start ||
      old.slice.extent != slice.extent ||
      old.slice.litFrom != slice.litFrom ||
      old.slice.litUntil != slice.litUntil;
}

class _DayRow extends StatelessWidget {
  const _DayRow({
    super.key,
    required this.day,
    required this.joinDay,
    required this.width,
    required this.center,
    required this.slice,
  });

  final JourneyDay day;

  /// The day the user joined the arc, for the "before you joined" note.
  final int? joinDay;
  final double width;
  final double center;
  final _PathSlice slice;

  @override
  Widget build(BuildContext context) {
    final colors = context.winter;
    final text = Theme.of(context).textTheme;
    final x = JourneyPathLayout.pathX(center, width);
    final labelRight = x < width / 2;
    const half = JourneyMarker.extent / 2;
    // The label's outer margin: the screen margin with large text, so a
    // label and its milestone each fit on two lines at 360 dp and 2× text
    // (Phase 13C); the scene's wider margin otherwise.
    final edge = WinterLayout.isLargeText(context) ? WinterSpacing.md : 44.0;
    final milestone = ArcMilestone.values
        .where((m) => m.day == day.dayNumber)
        .firstOrNull;
    final reached = !day.isFuture;

    final label = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: labelRight
          ? CrossAxisAlignment.start
          : CrossAxisAlignment.end,
      children: [
        ExcludeSemantics(
          child: Text(
            day.isToday
                ? 'TODAY · Day ${day.dayNumber}'
                : switch (day.date) {
                    final date? =>
                      'Day ${day.dayNumber} · '
                          '${_dayMonth.format(date.toLocalDateTime())}',
                    // Not dated yet: after an open pause (schema v7).
                    null => 'Day ${day.dayNumber}',
                  },
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: text.labelSmall?.copyWith(
              color: day.isToday ? colors.snow : colors.textSecondary,
              fontWeight: day.isToday ? FontWeight.w800 : FontWeight.w500,
              letterSpacing: day.isToday ? 1 : 0.2,
            ),
          ),
        ),
        if (milestone != null)
          SettlingTweenBuilder<double>(
            // A milestone lights up once the trail reaches it.
            tween: Tween(end: reached ? 1 : 0),
            duration: context.motion.celebration,
            builder: (context, glow, _) => Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.flag_rounded,
                  size: 14,
                  color: Color.lerp(
                    colors.textSecondary,
                    colors.warmLight,
                    glow,
                  ),
                ),
                const SizedBox(width: 3),
                Flexible(
                  child: Text(
                    milestoneTitle(milestone),
                    semanticsLabel:
                        'Milestone ${milestoneTitle(milestone)}'
                        '${reached ? ', reached' : ''}',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: text.labelMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: Color.lerp(
                        colors.textSecondary,
                        colors.warmLight,
                        glow,
                      ),
                      shadows: [
                        Shadow(
                          color: colors.warmLight.withValues(alpha: 0.6 * glow),
                          blurRadius: 10,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );

    return Stack(
      children: [
        Positioned.fill(
          child: RepaintBoundary(
            child: CustomPaint(
              painter: _SlicePainter(slice: slice, colors: colors),
            ),
          ),
        ),
        Positioned(
          left: x - half,
          top: slice.extent / 2 - half,
          child: JourneyMarker(
            day: day,
            onTap: day.isFuture
                ? null
                : () => DayDetailSheet.show(context, day, joinDay: joinDay),
          ),
        ),
        Positioned(
          left: labelRight ? x + half : edge,
          right: labelRight ? edge : width - x + half,
          top: 0,
          bottom: 0,
          child: Align(
            alignment: labelRight
                ? Alignment.centerLeft
                : Alignment.centerRight,
            child: label,
          ),
        ),
      ],
    );
  }
}

class _ChapterRow extends StatelessWidget {
  const _ChapterRow({
    required this.item,
    required this.width,
    required this.center,
    required this.slice,
  });

  static const _padding = EdgeInsets.symmetric(
    horizontal: WinterSpacing.md,
    vertical: WinterSpacing.sm,
  );
  static const double _border = 1;

  /// Room above and below the card within its row.
  static const double _margin = WinterSpacing.xs;

  /// The card's heading, e.g. "CHAPTER 2 · DAYS 15–30". It wraps between
  /// words (F3); a word joiner keeps the day range on one line.
  static String heading(JourneyChapter chapter) =>
      'CHAPTER ${chapter.index + 1} · DAYS '
      '${chapter.firstDay}–\u2060${chapter.lastDay}';

  /// The widest the card may be in a [width] wide path: it sits on one
  /// side of the trail.
  static double cardWidth(double width) =>
      width - WinterSpacing.md - width * 0.36;

  static TextStyle? _headingStyle(BuildContext context, bool started) {
    final colors = context.winter;
    return Theme.of(context).textTheme.labelSmall?.copyWith(
      color: started ? colors.accentSecondary : colors.textSecondary,
      letterSpacing: 1.4,
      fontWeight: FontWeight.w700,
    );
  }

  static TextStyle? _titleStyle(BuildContext context, bool started) {
    final colors = context.winter;
    return Theme.of(context).textTheme.titleMedium
        ?.copyWith(color: started ? colors.textPrimary : colors.textSecondary);
  }

  /// Every status line [chapter]'s card can show, at its widest: a count
  /// with as many digits as the chapter has days, before joining, or not
  /// yet started.
  static List<String> _statuses(JourneyChapter chapter) {
    final days = chapter.lastDay - chapter.firstDay + 1;
    return [
      '$days of $days full days',
      'Before you joined',
      'Starts on Day ${chapter.firstDay}',
    ];
  }

  /// The row height that fits the tallest chapter card at this text size
  /// in a [width] wide path: its heading, title and status, each in full
  /// and wrapped between words.
  static double extentFor(BuildContext context, double width) {
    final base = DefaultTextStyle.of(context).style;
    final bold = MediaQuery.boldTextOf(context);
    final scaler = MediaQuery.textScalerOf(context);
    final direction = Directionality.of(context);
    final textWidth = math.max(
      0.0,
      cardWidth(width) - _padding.horizontal - 2 * _border,
    );
    double heightOf(String text, TextStyle? style) {
      final painter = TextPainter(
        // As `Text` draws it: bold last, when the platform asks for it.
        text: TextSpan(
          text: text,
          style: bold
              ? base
                    .merge(style)
                    .merge(const TextStyle(fontWeight: FontWeight.bold))
              : base.merge(style),
        ),
        textDirection: direction,
        textScaler: scaler,
      )..layout(maxWidth: textWidth);
      final height = painter.height;
      painter.dispose();
      return height;
    }

    final text = Theme.of(context).textTheme;
    var tallest = 0.0;
    for (final chapter in JourneyChapter.values) {
      final height =
          heightOf(heading(chapter), _headingStyle(context, true)) +
          heightOf(chapterTitle(chapter), _titleStyle(context, true)) +
          _statuses(chapter)
              .map((s) => heightOf(s, text.bodySmall))
              .reduce(math.max);
      tallest = math.max(tallest, height);
    }
    return (tallest + _padding.vertical + 2 * _border + 2 * _margin)
        .ceilToDouble();
  }

  final ChapterItem item;
  final double width;
  final double center;
  final _PathSlice slice;

  @override
  Widget build(BuildContext context) {
    final colors = context.winter;
    final text = Theme.of(context).textTheme;
    final chapter = item.chapter;
    final started = item.days.any((d) => !d.isFuture);
    final full = item.days
        .where(
          (d) =>
              d.state == JourneyDayState.perfect ||
              d.state == JourneyDayState.minimumComplete,
        )
        .length;
    final cardOnRight = JourneyPathLayout.pathX(center, width) < width / 2;
    // Days before the user joined a season are not part of their chapter.
    final joinable = item.days.where((d) => !d.isNotJoined).length;
    final status = joinable == 0
        ? 'Before you joined'
        : started
        ? '$full of $joinable full days'
        : 'Starts on Day ${chapter.firstDay}';

    final card = Semantics(
      container: true,
      label:
          'Chapter ${chapter.index + 1}, ${chapterTitle(chapter)}, days '
          '${chapter.firstDay} to ${chapter.lastDay}. $status',
      excludeSemantics: true,
      child: Container(
        padding: _padding,
        decoration: BoxDecoration(
          color: colors.glass,
          borderRadius: BorderRadius.circular(WinterRadii.button),
          border: Border.all(
            color: started
                ? colors.accentSecondary.withValues(alpha: 0.5)
                : colors.glassBorder,
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Each in full, on as many lines as it needs (F3); the row is
            // tall enough for them (extentFor).
            Text(heading(chapter), style: _headingStyle(context, started)),
            Text(chapterTitle(chapter), style: _titleStyle(context, started)),
            Text(status, style: text.bodySmall),
          ],
        ),
      ),
    );

    return Stack(
      children: [
        Positioned.fill(
          child: RepaintBoundary(
            child: CustomPaint(
              painter: _SlicePainter(slice: slice, colors: colors),
            ),
          ),
        ),
        Positioned(
          left: cardOnRight ? width * 0.36 : WinterSpacing.md,
          right: cardOnRight ? WinterSpacing.md : width * 0.36,
          top: 0,
          bottom: 0,
          child: Align(
            alignment: cardOnRight
                ? Alignment.centerRight
                : Alignment.centerLeft,
            child: card,
          ),
        ),
      ],
    );
  }
}

class _TrailheadRow extends StatelessWidget {
  const _TrailheadRow({required this.slice});

  final _PathSlice slice;

  @override
  Widget build(BuildContext context) {
    final colors = context.winter;
    final text = Theme.of(context).textTheme;
    return Stack(
      children: [
        Positioned.fill(
          child: CustomPaint(
            painter: _SlicePainter(slice: slice, colors: colors),
          ),
        ),
        // The trail starts right of centre, so the sign sits on the left.
        Align(
          alignment: const Alignment(-0.85, 0.6),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'BASE CAMP',
                style: text.labelMedium?.copyWith(
                  color: colors.accentSecondary,
                  letterSpacing: 3,
                ),
              ),
              Text('The climb starts at Day 1.', style: text.bodySmall),
            ],
          ),
        ),
      ],
    );
  }
}

class _SummitRow extends StatelessWidget {
  const _SummitRow({
    required this.day,
    required this.reached,
    required this.slice,
  });

  final JourneyDay day;
  final bool reached;
  final _PathSlice slice;

  @override
  Widget build(BuildContext context) {
    final colors = context.winter;
    final text = Theme.of(context).textTheme;
    final scene = reached
        ? SceneProgress.summit()
        : SceneProgress(dayNumber: ArcMilestone.summitShelter.day);
    return Stack(
      children: [
        Positioned.fill(
          child: CustomPaint(
            painter: _SlicePainter(slice: slice, colors: colors, toTop: 0.2),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            WinterSpacing.md,
            WinterSpacing.md,
            WinterSpacing.md,
            WinterSpacing.xxl,
          ),
          child: Semantics(
            container: true,
            label: reached
                ? 'Summit, Day ${day.dayNumber}, reached'
                : 'Summit, Day ${day.dayNumber}',
            excludeSemantics: true,
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(WinterRadii.card),
                border: Border.all(
                  color: reached
                      ? colors.warmLight.withValues(alpha: 0.7)
                      : colors.glassBorder,
                ),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(WinterRadii.card),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    // A still picture of the summit: no ticker of its own.
                    RepaintBoundary(
                      child: CustomPaint(
                        painter: SkyPainter(
                          colors: colors,
                          warmth: scene.warmth,
                        ),
                        foregroundPainter: MountainPainter(
                          scene: scene,
                          colors: colors,
                        ),
                        child: CustomPaint(
                          foregroundPainter: CampPainter(
                            scene: scene,
                            colors: colors,
                          ),
                        ),
                      ),
                    ),
                    DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            colors.background.withValues(alpha: 0),
                            colors.background.withValues(alpha: 0.8),
                          ],
                          stops: const [0.45, 1],
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(WinterSpacing.md),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.end,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'SUMMIT',
                            style: text.labelLarge?.copyWith(
                              color: reached
                                  ? colors.warmLight
                                  : colors.textSecondary,
                              letterSpacing: 3,
                            ),
                          ),
                          Text(switch (day.date) {
                            _ when reached => 'Reached',
                            final date? =>
                              'Day ${day.dayNumber} · '
                                  '${DateFormat('d MMMM').format(date.toLocalDateTime())}',
                            null => 'Day ${day.dayNumber}',
                          }, style: text.titleMedium),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
