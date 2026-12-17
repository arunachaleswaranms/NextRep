import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nextrep/app/router/app_router.dart';
import 'package:nextrep/core/time/local_date.dart';
import 'package:nextrep/domain/habit/habit_edit.dart';
import 'package:nextrep/features/weekly_focus/weekly_focus_sheet.dart';

import '../support/a11y.dart';
import '../support/fakes.dart';
import '../support/layouts.dart';
import '../support/pause_support.dart';
import '../support/review_app.dart';
import '../support/review_db.dart';
import '../support/ui.dart';

/// Phase 13G (WEEKLY_FOCUS_SPEC § 7.4, UI_UX_V1_4_SPEC § 10): every Weekly
/// Focus surface on the seven layouts of the shared matrix, with a 40-
/// character habit name in focus: Today's row and the chip on its card,
/// the paused card's line, the Weekly Review row with its tally, and the
/// picker opened from Today. Each page is scrolled through: nothing may
/// overflow, clip a line or scroll sideways, and every visible button is
/// at least 48 dp. Then Flutter's tap-target, label and text-contrast
/// guidelines at 360 × 800 at 1× and 2× text, with bold text and with the
/// high-contrast palette. (The picker on its own, its keyboard order and
/// reduced motion are in phase13g_picker_sheet_test.dart; the 13C sweep
/// covers Today's empty "Choose a focus" row.) All data synthetic.

enum _Scene { todayChosen, todayOff, todayPaused, review, picker }

final _day1 = LocalDate(2026, 9, 7);
LocalDate _d(int n) => _day1.addDays(n - 1);
final _long = 'W' * HabitEditRules.maxTitleLength;

final _todayRow = find.byKey(const ValueKey('today-weekly-focus'));

Future<void> _open(WidgetTester tester, _Scene scene) async {
  final db = memoryDatabase();
  addTearDown(db.close);
  final app = TestApp(db, FakeClock(DateTime(2026, 9, 7)));
  final arc = await startRolling(app, _day1);
  app.clock.current = DateTime(2026, 9, 7, 9, 30);
  await app.weeklyFocus.choose(
    sessionId: arc.id,
    shownWeek: 1,
    habitId: 'water',
  );
  await liveDays(app, _d(1), _d(3));
  at(app, _d(4), hour: 8);
  await app.tracking.editHabit(
    habitId: 'water',
    edit: HabitEdit(title: _long, enabled: scene != _Scene.todayOff),
    date: _d(4),
  );
  late String route;
  switch (scene) {
    case _Scene.todayChosen || _Scene.picker:
      route = AppRoutes.today;
    case _Scene.todayOff:
      at(app, _d(5), hour: 8); // off from the next day
      route = AppRoutes.today;
    case _Scene.todayPaused:
      await pauseServiceOf(app).pause(sessionId: arc.id, frozenFrom: _d(5));
      at(app, _d(5), hour: 8);
      route = AppRoutes.today;
    case _Scene.review:
      route = AppRoutes.activeReview(1);
  }
  await tester.pumpWidget(reviewApp(db, app.clock, route));
  await tester.pumpAndSettle();
  await clearCelebrations(tester);
  if (scene == _Scene.picker) {
    await tester.ensureVisible(_todayRow);
    await tester.pumpAndSettle();
    await tester.tap(_todayRow);
    await tester.pumpAndSettle();
    expect(find.byType(WeeklyFocusSheet), findsOneWidget);
  }
}

Future<void> _close(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 5));
}

/// What each scene must show (the long name in full).
Finder _expected(_Scene scene) => switch (scene) {
  _Scene.todayChosen => find.text("This week's focus: $_long"),
  _Scene.todayOff => find.text("This week's focus: $_long (off)"),
  _Scene.todayPaused => find.text('Week 1 focus: $_long'),
  _Scene.review => find.text('Focus this week: $_long'),
  _Scene.picker => find.descendant(
    of: find.byType(WeeklyFocusSheet),
    matching: find.text(_long),
  ),
};

void _checkVisible(WidgetTester tester, Size screen, String where) {
  for (final element
      in find
          .byWidgetPredicate((w) => w is ButtonStyleButton || w is IconButton)
          .hitTestable()
          .evaluate()) {
    final rect = tester.getRect(find.byWidget(element.widget));
    final what = '$where: ${element.widget.runtimeType}';
    expect(rect.height, greaterThanOrEqualTo(48 - 1e-6), reason: what);
    expect(rect.width, greaterThanOrEqualTo(48 - 1e-6), reason: what);
    expect(rect.left, greaterThanOrEqualTo(-0.5), reason: what);
    expect(rect.right, lessThanOrEqualTo(screen.width + 0.5), reason: what);
  }
  // App bar titles are left out: Material's AppBar caps its title's text
  // scale (docs/PHASE_12H.md § 6), as in the Phase 13C sweep.
  final inAppBars = tester
      .renderObjectList<RenderParagraph>(
        find.descendant(
          of: find.byType(AppBar),
          matching: find.byType(RichText),
        ),
      )
      .toSet();
  final clipped = [
    for (final paragraph in tester.renderObjectList<RenderParagraph>(
      find.byType(RichText),
    ))
      if (!inAppBars.contains(paragraph) && paragraph.didExceedMaxLines)
        paragraph.text.toPlainText(),
  ];
  expect(clipped, isEmpty, reason: '$where: clipped text');
}

List<Element> _scrollables(bool Function(AxisDirection) direction) => [
  for (final element
      in find
          .byWidgetPredicate(
            (w) => w is Scrollable && direction(w.axisDirection),
          )
          .evaluate())
    if (element.findAncestorWidgetOfExactType<EditableText>() == null) element,
];

void main() {
  for (final layout in layoutMatrix) {
    for (final scene in _Scene.values) {
      testWidgets('${layout.name}: ${scene.name}', (tester) async {
        applyLayout(tester, layout);
        await _open(tester, scene);
        final where = '${layout.name}, ${scene.name}';
        expect(tester.takeException(), isNull, reason: where);
        expect(
          _scrollables(
            (d) => d == AxisDirection.left || d == AxisDirection.right,
          ),
          isEmpty,
          reason: '$where: nothing scrolls sideways',
        );
        var seen = false;
        final vertical = _scrollables((d) => d == AxisDirection.down);
        final position =
            (vertical.last as StatefulElement).state as ScrollableState;
        for (var page = 0; page < 80; page++) {
          _checkVisible(tester, layout.size, where);
          seen = seen || _expected(scene).evaluate().isNotEmpty;
          final p = position.position;
          if (p.pixels >= p.maxScrollExtent) break;
          p.jumpTo(
            (p.pixels + p.viewportDimension * 0.6).clamp(
              p.minScrollExtent,
              p.maxScrollExtent,
            ),
          );
          await tester.pumpAndSettle();
        }
        expect(seen, isTrue, reason: '$where: the focus, its name in full');
        if (scene == _Scene.todayChosen) {
          expect(
            find.byKey(const ValueKey('weekly-focus-chip')),
            findsOneWidget,
          );
        }
        expect(tester.takeException(), isNull, reason: where);
        await _close(tester);
      });
    }
  }

  for (final (name, text, features) in [
    ('1× text', 1.0, const FakeAccessibilityFeatures()),
    ('2× text', 2.0, const FakeAccessibilityFeatures()),
    ('1× text, bold', 1.0, const FakeAccessibilityFeatures(boldText: true)),
    (
      '1× text, high contrast',
      1.0,
      const FakeAccessibilityFeatures(highContrast: true),
    ),
  ]) {
    testWidgets('A11y guidelines at 360 × 800, $name: tap targets, labels '
        'and text contrast on every Weekly Focus scene', (tester) async {
      final handle = tester.ensureSemantics();
      tester.view
        ..physicalSize = const Size(1080, 2400)
        ..devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      tester.platformDispatcher.textScaleFactorTestValue = text;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      tester.platformDispatcher.accessibilityFeaturesTestValue = features;
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      for (final scene in _Scene.values) {
        await _open(tester, scene);
        expectNoLayoutErrors(tester, '$scene, $name');
        await expectA11yGuidelines(tester, reason: '$scene, $name');
        await _close(tester);
      }
      handle.dispose();
    });
  }
}
