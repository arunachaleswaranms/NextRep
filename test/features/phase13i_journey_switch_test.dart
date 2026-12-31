import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nextrep/app/router/app_router.dart';
import 'package:nextrep/domain/winter_arc/winter_arc_service.dart';
import 'package:nextrep/features/journey/journey_screen.dart';
import 'package:nextrep/features/journey/widgets/arc_calendar_view.dart';

import '../support/fakes.dart';
import '../support/review_app.dart';
import '../support/ui.dart';

/// Phase 13I-C: at 2× text, Android 7 broke "Calendar" mid-word in Journey's
/// Path / Calendar switch on a 320 dp phone, and in the side-by-side header's
/// column in landscape. Each label stays on one line and shrinks where it
/// doesn't fit. (The test font is wider than Roboto, so it shrinks more here
/// than on a phone.)
void main() {
  Future<void> launch(WidgetTester tester, Size size, double textScale) async {
    tester.view.physicalSize = size * 3;
    tester.view.devicePixelRatio = 3;
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final db = memoryDatabase();
    addTearDown(db.close);
    final clock = FakeClock(DateTime(2026, 10, 5, 9));
    final app = TestApp(db, clock);
    await app.winterArc.startNewArc(NewArcBaseline.fresh);
    await app.winterArc.startWinterArc();
    // Straight to Journey: Today's habit heading overflows at 320 dp and 2×
    // in the test font only (Roboto fits).
    await tester.pumpWidget(reviewApp(db, clock, AppRoutes.journey));
    await tester.pumpAndSettle();
    await clearCelebrations(tester);
  }

  final journeySwitch = find.byType(SegmentedButton<JourneyView>);
  Finder label(String text) =>
      find.descendant(of: journeySwitch, matching: find.text(text));

  /// How large [text] is painted, against its own size.
  double paintedScale(WidgetTester tester, String text) =>
      tester.getRect(label(text)).height / tester.getSize(label(text)).height;

  for (final (name, size, sideBySide) in [
    ('320 dp phone', const Size(320, 693), false),
    ('360 dp phone', const Size(360, 780), false),
    ('320 dp phone in landscape', const Size(693, 320), true),
    ('360 dp phone in landscape', const Size(780, 360), true),
    ('small phone in landscape', const Size(569, 320), false),
  ]) {
    testWidgets('$name, 2× text: Path and Calendar each stay on one line '
        'inside the switch, and still switch', (tester) async {
      await launch(tester, size, 2);
      expect(
        JourneyScreen.sideBySide(
          Size(size.width, tester.getSize(find.byType(JourneyScreen)).height),
        ),
        sideBySide,
        reason: 'the layout this case is about',
      );
      final box = tester.getRect(journeySwitch);
      for (final text in ['Path', 'Calendar']) {
        final paragraph = tester.renderObject<RenderParagraph>(label(text));
        expect(
          paragraph.size.height,
          closeTo(paragraph.getMaxIntrinsicHeight(double.infinity), 0.01),
          reason: '$text is on one line',
        );
        final painted = tester.getRect(label(text));
        expect(painted.left, greaterThanOrEqualTo(box.left), reason: text);
        expect(painted.right, lessThanOrEqualTo(box.right), reason: text);
        expect(paintedScale(tester, text), lessThanOrEqualTo(1), reason: text);
      }

      await tester.tap(label('Calendar'));
      await tester.pumpAndSettle();
      expect(find.byType(ArcCalendarView), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 5));
    });
  }

  testWidgets('where they fit, the labels keep their full size, and each is '
      'spoken once', (tester) async {
    final handle = tester.ensureSemantics();
    await launch(tester, const Size(412, 892), 1);
    for (final text in ['Path', 'Calendar']) {
      expect(paintedScale(tester, text), closeTo(1, 0.001), reason: text);
      expect(find.bySemanticsLabel(text), findsOneWidget);
    }
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 5));
    handle.dispose();
  });
}
