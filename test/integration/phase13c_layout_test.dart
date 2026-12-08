import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nextrep/app/router/app_router.dart';
import 'package:nextrep/core/time/local_date.dart';
import 'package:nextrep/data/drift_focus_guard_settings_repository.dart';
import 'package:nextrep/domain/focus_guard/focus_guard_platform.dart';
import 'package:nextrep/domain/focus_guard/focus_guard_settings.dart';
import 'package:nextrep/domain/reflection/daily_reflection.dart';
import 'package:nextrep/features/habits/widgets/habit_edit_sheet.dart';
import 'package:nextrep/features/journey/widgets/arc_calendar_view.dart';
import 'package:nextrep/features/journey/widgets/journey_path.dart';
import 'package:nextrep/features/today/widgets/this_week_line.dart';

import '../support/a11y.dart';
import '../support/arcs.dart';
import '../support/fakes.dart';
import '../support/layouts.dart';
import '../support/pause_support.dart';
import '../support/review_app.dart';
import '../support/review_db.dart';
import '../support/ui.dart';

/// Phase 13C (spec § 10 X1–X10, C12): every screen, menu, sheet and dialog
/// the phase changed, on the seven layouts of the shared matrix (360 × 800
/// at 1× and 2×, 320 × 568 at 1.5×, 568 × 320, 800 × 360 at 1.3×,
/// 1280 × 800, and 360 × 640 at 1.3× with reduced motion). Each is
/// scrolled through: nothing may overflow, clip a line or scroll sideways,
/// and every visible button is at least 48 dp. Then Flutter's tap-target,
/// label and text-contrast guidelines at 360 × 800, at 1× and 2× text and
/// with the high-contrast palette. All data synthetic.

enum _Scene {
  today,
  todayMoreMenu,
  settingsHub,
  todayMinimumDay,
  todayPaused,
  savedSetup,
  habitSetup,
  removeDialog,
  addHabitSheet,
  newArcStartFrom,
  habitEditSheet,
  journeyPath,
  journeyCalendar,
  weeklyReview,
  insights,
  journal,
  history,
  achievements,
  summary,
}

/// Scenes drawn over the page (a menu, sheet or dialog): checked as shown,
/// without scrolling the page beneath.
const _overlays = {
  _Scene.todayMoreMenu,
  _Scene.removeDialog,
  _Scene.addHabitSheet,
  _Scene.habitEditSheet,
};

final _day1 = LocalDate(2028, 1, 5);
LocalDate _d(int n) => _day1.addDays(n - 1);
const _video = 'org.example.video';

Future<void> _open(
  WidgetTester tester,
  _Scene scene, {
  bool highContrast = false,
}) async {
  final db = memoryDatabase();
  addTearDown(db.close);
  final app = TestApp(db, FakeClock(DateTime(2027, 7, 1)));
  FocusGuardPlatform? focusGuard;
  late String route;
  switch (scene) {
    case _Scene.today ||
        _Scene.todayMoreMenu ||
        _Scene.settingsHub ||
        _Scene.weeklyReview ||
        _Scene.journeyPath ||
        _Scene.journeyCalendar ||
        _Scene.journal ||
        _Scene.achievements ||
        _Scene.history:
      final arc = await startRolling(app, _day1);
      await liveDays(app, _d(1), _d(9));
      await app.reflections.save(
        sessionId: arc.id,
        date: _d(9),
        draft: const ReflectionDraft(mood: Mood.good, win: 'Synthetic win'),
      );
      at(app, _d(10));
      // Focus Guard on, with its meter: Today's last section.
      await DriftFocusGuardSettingsRepository(db).save(
        const FocusGuardSettings(
          enabled: true,
          dailyBudgetMinutes: 60,
          selectedPackages: [_video],
        ),
        at: app.clock.now(),
      );
      focusGuard = FakeFocusGuardPlatform(
        access: UsageAccess.granted,
        apps: const [
          LaunchableAppCandidate(packageName: _video, label: 'Video Stream'),
        ],
        usage: const {_video: Duration(minutes: 38)},
      )..nudges = false;
      route = switch (scene) {
        _Scene.weeklyReview => AppRoutes.activeReview(2),
        _Scene.journeyPath || _Scene.journeyCalendar => AppRoutes.journey,
        _Scene.journal => AppRoutes.journal,
        _Scene.achievements => AppRoutes.achievements,
        _Scene.history => AppRoutes.history,
        _ => AppRoutes.today,
      };
    case _Scene.todayMinimumDay:
      await startRolling(app, _day1);
      await liveDays(app, _d(1), _d(3));
      at(app, _d(4));
      await app.tracking.activateMinimumDay(date: _d(4));
      route = AppRoutes.today;
    case _Scene.todayPaused:
      final arc = await startRolling(app, _day1);
      await liveDays(app, _d(1), _d(3));
      await pauseServiceOf(app).pause(sessionId: arc.id, frozenFrom: _d(4));
      at(app, _d(6));
      route = AppRoutes.today;
    case _Scene.savedSetup ||
        _Scene.habitSetup ||
        _Scene.removeDialog ||
        _Scene.addHabitSheet:
      at(app, _day1);
      await app.winterArc.beginSetup();
      route = scene == _Scene.savedSetup
          ? AppRoutes.savedSetup
          : AppRoutes.habitSetup;
    case _Scene.newArcStartFrom || _Scene.summary:
      final arc = await runFirstArc(app, start: DateTime(2027, 7, 1));
      route = scene == _Scene.summary
          ? AppRoutes.arc(arc.id)
          : AppRoutes.newArc;
    case _Scene.habitEditSheet:
      await startRolling(app, _day1);
      route = AppRoutes.habits;
    case _Scene.insights:
      final arc = await startRolling(app, _day1);
      await liveDays(app, _d(1), _d(9));
      await app.reflections.save(
        sessionId: arc.id,
        date: _d(9),
        draft: const ReflectionDraft(mood: Mood.okay, win: 'Synthetic win'),
      );
      at(app, _d(10));
      route = AppRoutes.insights;
  }
  if (highContrast) {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(highContrast: true);
  }
  await tester.pumpWidget(
    reviewApp(db, app.clock, route, focusGuard: focusGuard),
  );
  await tester.pumpAndSettle();
  await clearCelebrations(tester);

  switch (scene) {
    case _Scene.today:
      expect(find.byType(ThisWeekLine), findsOneWidget);
    case _Scene.todayMoreMenu:
      await tester.tap(find.byTooltip('More options'));
      await tester.pumpAndSettle();
      expect(find.text('Share progress'), findsOneWidget);
    case _Scene.settingsHub:
      // Phase 13D: the gear opens the Settings hub, a page (it was a menu).
      await tester.tap(find.byTooltip('Settings'));
      await tester.pumpAndSettle();
      await _expectBelow(tester, find.text('About NextRep'));
    case _Scene.todayMinimumDay:
      expect(find.text('Keep moving, even if today is smaller.'), findsOne);
    case _Scene.todayPaused:
      expect(find.text('Resume Arc'), findsOneWidget);
    case _Scene.savedSetup:
      await _expectBelow(tester, find.text('Review & Start'));
    case _Scene.habitSetup:
      await _expectBelow(tester, find.text('Review'));
    case _Scene.removeDialog:
      await tapShown(tester, find.byTooltip('Options for Water Intake'));
      await tester.tap(find.text('Remove'));
      await tester.pumpAndSettle();
      expect(find.text('Remove Water Intake?'), findsOneWidget);
    case _Scene.addHabitSheet:
      await tapShown(tester, find.text('Add Habit'));
      expect(find.text('Create your own'), findsOneWidget);
    case _Scene.newArcStartFrom:
      await tapShown(tester, find.text('Rolling 92-Day Arc'));
      expect(find.text('Start from'), findsOneWidget);
    case _Scene.habitEditSheet:
      await tapShown(tester, find.text('Water Intake'));
      expect(find.byType(HabitEditSheet), findsOneWidget);
    case _Scene.journeyPath:
      expect(find.text('Path'), findsOneWidget);
    case _Scene.journeyCalendar:
      await tapShown(tester, find.text('Calendar'));
      expect(find.byType(ArcCalendarView), findsOneWidget);
    case _Scene.weeklyReview:
      expect(find.text('Week 2 review'), findsOneWidget);
    case _Scene.insights:
      await showIn(
        tester,
        find.textContaining('Moods are shown exactly as you chose them.'),
      );
      final list = tester.state<ScrollableState>(find.byType(Scrollable).first);
      list.position.jumpTo(0);
      await tester.pumpAndSettle();
    case _Scene.journal:
      expect(find.text('JOURNAL'), findsOneWidget);
    case _Scene.history:
      expect(find.text('ARC HISTORY'), findsOneWidget);
    case _Scene.achievements:
      // Phase 13D: E47 is in "About achievements".
      expect(find.byTooltip('About achievements'), findsOne);
    case _Scene.summary:
      await _expectBelow(tester, find.text('Insights'));
  }
}

/// [finder] is on the page, perhaps below the fold (a lazy list builds it
/// only there); the page is then shown from the top again for the sweep.
Future<void> _expectBelow(WidgetTester tester, Finder finder) async {
  await showIn(tester, finder);
  expect(finder, findsOneWidget);
  final scrollable = tester.state<ScrollableState>(
    find.byType(Scrollable).first,
  );
  scrollable.position.jumpTo(scrollable.position.minScrollExtent);
  await tester.pumpAndSettle();
}

Future<void> _close(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 5));
}

/// Every visible button is at least 48 dp and inside the screen, and no
/// visible line of text is cut short.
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
  // scale, as in the Phase 12H sweep (docs/PHASE_12H.md § 6).
  final inAppBars = tester
      .renderObjectList<RenderParagraph>(
        find.descendant(
          of: find.byType(AppBar),
          matching: find.byType(RichText),
        ),
      )
      .toSet();
  // The Journey path's day and milestone labels are capped at two lines
  // (its rows have fixed heights). The square test font needs more; on the
  // API 36 emulator at 360 dp and 2× text every label fits in two
  // (docs/PHASE_13C.md § 16). The path's other texts keep the check where
  // the sweep shows them (its rows build lazily; the chapter card's
  // one-line heading, unchanged since v1.3, is recorded in § 24).
  final onPathTwoLines = tester
      .renderObjectList<RenderParagraph>(
        find.descendant(
          of: find.byType(JourneyPath),
          matching: find.byType(RichText),
        ),
      )
      .where((p) => p.maxLines == 2)
      .toSet();
  final clipped = [
    for (final paragraph in tester.renderObjectList<RenderParagraph>(
      find.byType(RichText),
    ))
      if (!inAppBars.contains(paragraph) &&
          !onPathTwoLines.contains(paragraph) &&
          paragraph.didExceedMaxLines)
        paragraph.text.toPlainText(),
  ];
  expect(clipped, isEmpty, reason: '$where: clipped text');
}

List<Element> _pageScrollables(bool Function(AxisDirection) direction) => [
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
          _pageScrollables(
            (d) => d == AxisDirection.left || d == AxisDirection.right,
          ),
          isEmpty,
          reason: '$where: nothing scrolls sideways',
        );
        final vertical = _pageScrollables((d) => d == AxisDirection.down);
        if (!_overlays.contains(scene) && vertical.isNotEmpty) {
          final position =
              (vertical.last as StatefulElement).state as ScrollableState;
          for (var page = 0; page < 80; page++) {
            _checkVisible(tester, layout.size, where);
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
        } else {
          _checkVisible(tester, layout.size, where);
        }
        expect(tester.takeException(), isNull, reason: where);
        await _close(tester);
      });
    }
  }

  for (final (name, text, highContrast) in [
    ('1× text', 1.0, false),
    ('2× text', 2.0, false),
    ('1× text, high contrast', 1.0, true),
  ]) {
    testWidgets('A11y guidelines at 360 × 800, $name: tap targets, labels '
        'and text contrast on every Phase 13C scene', (tester) async {
      final handle = tester.ensureSemantics();
      tester.view
        ..physicalSize = const Size(1080, 2400)
        ..devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      tester.platformDispatcher.textScaleFactorTestValue = text;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      for (final scene in _Scene.values) {
        await _open(tester, scene, highContrast: highContrast);
        await expectA11yGuidelines(tester, reason: '$scene, $name');
        await _close(tester);
      }
      handle.dispose();
    });
  }
}
