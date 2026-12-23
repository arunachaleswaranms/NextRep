import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nextrep/app/router/app_router.dart';
import 'package:nextrep/features/achievements/widgets/trophy_button.dart';
import 'package:nextrep/features/journey/journey_screen.dart';
import 'package:nextrep/features/journey/widgets/arc_calendar_view.dart';
import 'package:nextrep/features/journey/widgets/journey_path.dart';

import '../support/calendar_support.dart';
import '../support/fakes.dart';
import '../support/layouts.dart';
import '../support/review_app.dart';
import '../support/review_seed.dart';
import '../support/ui.dart' show clearCelebrations;

/// Phase 13H: the landscape Journey viewport (Phase 13C § 24 and § 29,
/// Phase 13D § 23), implemented as the owner chose (Option C).
///
/// - A short body (under 480 dp tall) wide enough for two 320 dp columns
///   puts the header beside the path. The header scrolls in its column,
///   and the Path / Calendar switch stays pinned below it.
/// - A short body too narrow for that keeps the stacked layout, with the
///   header capped at a third of the height.
/// - Portrait is unchanged: the header is capped at half the height.
///
/// A rotation keeps the chosen view and the scroll positions. All data
/// synthetic.

/// Opens the active Arc's Journey (or the ended Arc's) over seeded
/// synthetic data.
Future<ReviewSeed> _open(WidgetTester tester, {bool ended = false}) async {
  final db = memoryDatabase();
  addTearDown(db.close);
  final clock = FakeClock(DateTime(2026, 7, 1));
  final seed = await seedReviewData(TestApp(db, clock));
  await tester.pumpWidget(
    reviewApp(
      db,
      clock,
      ended ? AppRoutes.arcJourney(seed.endedId) : AppRoutes.journey,
    ),
  );
  await tester.pumpAndSettle();
  // The seed unlocks achievements; their celebrations would cover the
  // screen.
  await clearCelebrations(tester);
  return seed;
}

Rect _rect(WidgetTester tester, Finder finder) => tester.getRect(finder);

Finder get _path => find.byType(JourneyPath);
Finder get _switch => find.byType(SegmentedButton<JourneyView>);
Finder get _trophy => find.byType(TrophyButton);

ScrollPosition _pathScroll(WidgetTester tester) => tester
    .state<ScrollableState>(
      find.descendant(of: _path, matching: find.byType(Scrollable)).first,
    )
    .position;

void main() {
  group('the layout rule', () {
    test('side by side only on a short body with two 320 dp columns', () {
      expect(JourneyScreen.sideBySide(const Size(800, 360)), isTrue);
      expect(JourneyScreen.sideBySide(const Size(640, 360)), isTrue);
      expect(JourneyScreen.sideBySide(const Size(639, 360)), isFalse);
      expect(JourneyScreen.sideBySide(const Size(568, 320)), isFalse);
      expect(JourneyScreen.sideBySide(const Size(1280, 479)), isTrue);
      expect(JourneyScreen.sideBySide(const Size(1280, 480)), isFalse);
      expect(JourneyScreen.sideBySide(const Size(360, 800)), isFalse);
    });

    test('the header column is 42 % of the width, never under 320 dp', () {
      expect(JourneyScreen.headerColumnWidth(640), 320);
      expect(JourneyScreen.headerColumnWidth(800), 336);
      expect(JourneyScreen.headerColumnWidth(1000), 420);
    });

    test('a stacked header takes at most a third of a short body', () {
      expect(JourneyScreen.stackedHeaderMaxHeight(320), closeTo(106.7, 0.1));
      expect(JourneyScreen.stackedHeaderMaxHeight(479), closeTo(159.7, 0.1));
      expect(JourneyScreen.stackedHeaderMaxHeight(480), 240);
      expect(JourneyScreen.stackedHeaderMaxHeight(700), 350);
    });
  });

  for (final text in [1.0, 1.3, 2.0]) {
    testWidgets(
      'phone landscape 800 × 360 at $text× text: header beside the path, '
      'the path takes the full height, the switch stays pinned',
      (tester) async {
        applyLayout(tester, (
          name: 'landscape',
          size: const Size(800, 360),
          text: text,
          reduceMotion: false,
        ));
        await _open(tester);
        expectNoLayoutErrors(tester, 'landscape $text×');

        final path = _rect(tester, _path);
        final header = _rect(tester, _trophy);
        final toggle = _rect(tester, _switch);
        expect(header.right, lessThanOrEqualTo(path.left));
        expect(toggle.right, lessThanOrEqualTo(path.left));
        expect(path.width, closeTo(800 - 336, 0.5));
        // The whole body's height (360 less the navigation bar), against
        // 88 dp before Phase 13H.
        expect(path.height, greaterThanOrEqualTo(240));
        expect(path.height, greaterThan(2.5 * 88));
        // The switch sits at the column's foot, hit-testable, and still
        // switches the view.
        expect(
          path.bottom - toggle.bottom,
          inInclusiveRange(0, 8),
          reason: 'pinned at the foot, above its bottom padding',
        );
        await choose(tester, 'Calendar');
        expect(selectedView(tester), JourneyView.calendar);
        expect(find.byType(ArcCalendarView).hitTestable(), findsOneWidget);
        expectNoLayoutErrors(tester, 'landscape $text× calendar');
      },
    );
  }

  testWidgets('an ended Arc at 800 × 360 and 2× text: the back button, '
      'help and trophy fit the header column', (tester) async {
    applyLayout(tester, (
      name: 'landscape',
      size: const Size(800, 360),
      text: 2,
      reduceMotion: false,
    ));
    await _open(tester, ended: true);
    expectNoLayoutErrors(tester, 'ended landscape 2×');
    expect(find.byType(BackButton).hitTestable(), findsOneWidget);
    expect(find.byTooltip('About the Journey').hitTestable(), findsOneWidget);
    expect(_trophy.hitTestable(), findsOneWidget);
    expect(
      _rect(tester, _trophy).right,
      lessThanOrEqualTo(_rect(tester, _path).left),
    );
  });

  testWidgets('a small landscape 568 × 320 stays stacked, with the header '
      'capped at a third of the height', (tester) async {
    applyLayout(tester, smallLandscape);
    await _open(tester);
    expectNoLayoutErrors(tester, 'small landscape');
    final path = _rect(tester, _path);
    final toggle = _rect(tester, _switch);
    expect(toggle.bottom, lessThanOrEqualTo(path.top + 0.5));
    expect(path.width, closeTo(568, 0.5));
    // 108 dp against 68 dp before Phase 13H.
    expect(path.height, greaterThanOrEqualTo(100));
  });

  testWidgets('portrait is unchanged: header, switch, then the path below', (
    tester,
  ) async {
    applyLayout(tester, phone1x);
    await _open(tester);
    final path = _rect(tester, _path);
    expect(_rect(tester, _switch).bottom, lessThanOrEqualTo(path.top + 0.5));
    expect(_rect(tester, _trophy).bottom, lessThanOrEqualTo(path.top));
    expect(path.width, closeTo(360, 0.5));
    // Portrait's rule, as before Phase 13H: the header (capped at half the
    // body) above the switch, and the path filling the rest of the body.
    final body = 800 - tester.getSize(find.byType(NavigationBar)).height;
    final toggle = _rect(tester, _switch);
    expect(toggle.top, lessThanOrEqualTo(body / 2 + 0.5));
    expect(path.top - toggle.bottom, inInclusiveRange(0, 8));
    expect(path.bottom, closeTo(body, 0.5));
  });

  testWidgets('a rotation keeps the chosen view and the scroll positions '
      'of both views, both ways', (tester) async {
    applyLayout(tester, phone1x);
    await _open(tester);

    // Portrait: scroll the path, then choose and scroll the calendar.
    _pathScroll(tester).jumpTo(_pathScroll(tester).pixels + 300);
    await tester.pumpAndSettle();
    final pathOffset = _pathScroll(tester).pixels;
    await choose(tester, 'Calendar');
    final calendar = tester
        .state<ScrollableState>(calendarScrollable())
        .position;
    calendar.jumpTo(calendar.pixels + 400);
    await tester.pumpAndSettle();
    final calendarState = tester.state(find.byType(ArcCalendarView));
    final calendarOffset = calendar.pixels;

    // Landscape: the same calendar, at the same offset, still chosen.
    tester.view.physicalSize = const Size(800, 360) * 3;
    await tester.pumpAndSettle();
    expectNoLayoutErrors(tester, 'rotated to landscape');
    expect(JourneyScreen.sideBySide(const Size(800, 360 - 80)), isTrue);
    expect(
      _rect(tester, _switch).right,
      lessThanOrEqualTo(_rect(tester, find.byType(ArcCalendarView)).left),
      reason: 'the landscape layout is in use',
    );
    expect(selectedView(tester), JourneyView.calendar);
    expect(
      tester.state(find.byType(ArcCalendarView)),
      same(calendarState),
      reason: 'the calendar is kept, not rebuilt',
    );
    expect(
      tester.state<ScrollableState>(calendarScrollable()).position.pixels,
      calendarOffset,
    );

    // Back to the path: its offset kept too; then rotate back.
    await choose(tester, 'Path');
    expect(_pathScroll(tester).pixels, pathOffset);
    tester.view.physicalSize = const Size(360, 800) * 3;
    await tester.pumpAndSettle();
    expectNoLayoutErrors(tester, 'rotated back to portrait');
    expect(selectedView(tester), JourneyView.path);
    expect(_pathScroll(tester).pixels, pathOffset);
  });

  testWidgets('side by side, the screen reader still meets the header, '
      'then the switch, then the path', (tester) async {
    final semantics = tester.ensureSemantics();
    applyLayout(tester, phoneLandscape13x);
    await _open(tester);
    final labels = [
      // A merged node's label is in its merged data, not on the node.
      for (final node in tester.semantics.simulatedAccessibilityTraversal())
        if (node.getSemanticsData().label.isNotEmpty)
          node.getSemanticsData().label,
    ];
    int first(Pattern pattern) =>
        labels.indexWhere((label) => label.contains(pattern));
    final heading = first(RegExp(r'^Day \d+ of 92'));
    final pathSegment = first('Path');
    final today = first(RegExp(r'^Day \d+\. Today\.'));
    expect(heading, isNonNegative, reason: labels.join(' | '));
    expect(pathSegment, greaterThan(heading), reason: labels.join(' | '));
    expect(today, greaterThan(pathSegment), reason: labels.join(' | '));
    semantics.dispose();
  });
}
