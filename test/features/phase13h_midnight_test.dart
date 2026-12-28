import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nextrep/app/dependencies.dart';
import 'package:nextrep/app/router/app_router.dart';
import 'package:nextrep/core/time/local_date.dart';
import 'package:nextrep/features/weekly_focus/weekly_focus_sheet.dart';
import 'package:nextrep/shared/widgets/contextual_help.dart';

import '../support/fakes.dart';
import '../support/pause_support.dart';
import '../support/review_app.dart';
import '../support/review_db.dart';
import '../support/sound_fakes.dart';
import '../support/ui.dart';

/// Phase 13H: local midnight while a v1.4 screen is open (brief § 8), for
/// the screens and sheets that Phases 12H, 13D, 13E2 and 13G did not
/// already cross midnight with (Today, the Weekly Focus picker across a
/// week boundary, the Weekly Review, the Pause / Resume / Restart screens,
/// Sound & Feedback and About are covered there).
///
/// The Arc is in Week 2 (Day 9, days 8–14) with a Weekly Focus chosen, so
/// each screen shows the v1.4 state; the clock passes from 23:59:30 on
/// Day 9 to 00:00:02 on Day 10, inside the same Arc week, and the app's
/// day-change ticker runs. The screen must stay usable, nothing may be
/// written (every table identical: a view, an open sheet or a draft never
/// becomes an action by itself), no completion sound may play, and no
/// exception may surface. All data synthetic.

final _day1 = LocalDate(2028, 3, 6); // a Monday
LocalDate _d(int n) => _day1.addDays(n - 1);

typedef _Scene = ({
  String name,
  String route,
  Future<void> Function(WidgetTester tester)? open,
  Finder still,
});

final _reviewRow = find.byKey(const ValueKey('review-weekly-focus'));
Finder _radio(String id) => find.byKey(ValueKey('weekly-focus-$id'));
Finder _inSheet(String text) => find.descendant(
  of: find.byType(WeeklyFocusSheet),
  matching: find.text(text),
);

Future<void> _revealReviewRow(WidgetTester tester) =>
    reveal(tester, _reviewRow);

Future<void> _tapHelp(WidgetTester tester) async {
  await tester.tap(find.byType(ContextualHelpButton).first);
  await tester.pumpAndSettle();
}

final _scenes = <_Scene>[
  (
    name: 'the Settings hub',
    route: AppRoutes.settings,
    open: null,
    still: find.text('Hydration Coach'),
  ),
  (
    name: 'Reminders',
    route: AppRoutes.reminders,
    open: null,
    still: find.byType(Switch),
  ),
  (
    name: 'Hydration Coach',
    route: AppRoutes.hydrationCoach,
    open: null,
    still: find.byType(ContextualHelpButton),
  ),
  (
    name: 'the Hydration Coach help sheet',
    route: AppRoutes.hydrationCoach,
    open: _tapHelp,
    still: find.byType(BottomSheet),
  ),
  (
    name: 'Focus Guard',
    route: AppRoutes.focusGuard,
    open: null,
    still: find.byType(ContextualHelpButton),
  ),
  (
    name: 'Data & Backup',
    route: AppRoutes.dataBackup,
    open: null,
    still: find.textContaining('Restore'),
  ),
  (
    name: 'Journey (path)',
    route: AppRoutes.journey,
    open: null,
    still: find.text('Path'),
  ),
  (
    name: 'Journey (calendar)',
    route: AppRoutes.journey,
    open: (tester) async {
      await tester.tap(find.text('Calendar'));
      await tester.pumpAndSettle();
    },
    still: find.text('Calendar'),
  ),
  (
    name: 'the Journey help sheet',
    route: AppRoutes.journey,
    open: _tapHelp,
    still: find.byType(BottomSheet),
  ),
  (
    name: 'the Journal',
    route: AppRoutes.journal,
    open: null,
    still: find.byType(NavigationBar),
  ),
  (
    name: 'Achievements',
    route: AppRoutes.achievements,
    open: null,
    still: find.byType(ContextualHelpButton),
  ),
  (
    name: 'Insights',
    route: AppRoutes.insights,
    open: null,
    still: find.byType(ContextualHelpButton),
  ),
  (
    name: 'the current Weekly Review with its focus row',
    route: AppRoutes.activeReview(2),
    open: _revealReviewRow,
    still: find.text('Focus this week: Water Intake'),
  ),
  (
    name: 'a past Weekly Review',
    route: AppRoutes.activeReview(1),
    open: null,
    still: find.textContaining('Week 1'),
  ),
  (
    name: 'the Habits screen',
    route: AppRoutes.habits,
    open: null,
    still: find.byType(ContextualHelpButton),
  ),
];

Future<TestApp> _seed() async {
  final app = TestApp(memoryDatabase(), FakeClock(DateTime(2028, 3, 6)));
  final arc = await startRolling(app, _day1);
  await liveDays(app, _d(1), _d(8));
  at(app, _d(9), hour: 8);
  await app.weeklyFocus.choose(
    sessionId: arc.id,
    shownWeek: 2,
    habitId: 'water',
  );
  return app;
}

Future<FakeSoundPlayer> _launch(
  WidgetTester tester,
  TestApp app,
  String route,
) async {
  tester.view
    ..physicalSize = const Size(1080, 2400)
    ..devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  final player = FakeSoundPlayer();
  await tester.pumpWidget(
    reviewApp(
      app.db,
      app.clock,
      route,
      overrides: [soundPlayerProvider.overrideWithValue(player)],
    ),
  );
  await tester.pumpAndSettle();
  await clearCelebrations(tester);
  return player;
}

Future<void> _crossMidnight(WidgetTester tester, TestApp app) async {
  app.clock.current = DateTime(2028, 3, 15, 0, 0, 2); // Day 10, Week 2
  await tester.pump(const Duration(seconds: 40));
  await tester.pumpAndSettle();
  await clearCelebrations(tester);
}

Future<void> _done(WidgetTester tester, TestApp app) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 5));
  await app.db.close();
}

void main() {
  for (final scene in _scenes) {
    testWidgets('midnight with ${scene.name} open: still usable, nothing '
        'written, no sound', (tester) async {
      final app = await _seed();
      app.clock.current = DateTime(2028, 3, 14, 23, 59, 30); // Day 9
      final player = await _launch(tester, app, scene.route);
      if (scene.open case final open?) await open(tester);
      expect(scene.still, findsWidgets, reason: 'opened');
      final before = await snapshotAll(app.db);

      await _crossMidnight(tester, app);

      expect(tester.takeException(), isNull);
      expect(scene.still, findsWidgets, reason: 'still shown after midnight');
      expect(await snapshotAll(app.db), before, reason: 'nothing written');
      expect(player.plays, isEmpty, reason: 'no sound at midnight');
      await _done(tester, app);
    });
  }

  testWidgets('the Weekly Focus picker open from the Review across a '
      'midnight inside the week: the draft writes nothing at midnight, and '
      'Save then still changes Week 2 (the request is for the week shown, '
      'which is still this week)', (tester) async {
    final app = await _seed();
    app.clock.current = DateTime(2028, 3, 14, 23, 59, 30);
    await _launch(tester, app, AppRoutes.activeReview(2));
    await _revealReviewRow(tester);
    await tester.tap(_reviewRow);
    await tester.pumpAndSettle();
    expect(find.text('Focus for Week 2'), findsOneWidget);
    await tester.ensureVisible(_radio('workout'));
    await tester.pumpAndSettle();
    await tester.tap(_radio('workout'));
    await tester.pumpAndSettle();
    final before = await snapshotAll(app.db);

    await _crossMidnight(tester, app);
    expect(tester.takeException(), isNull);
    expect(find.text('Focus for Week 2'), findsOneWidget, reason: 'kept');
    expect(await snapshotAll(app.db), before, reason: 'the draft wrote none');

    final save = _inSheet('Save focus');
    await tester.ensureVisible(save);
    await tester.pumpAndSettle();
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(await app.weeklyFocus.habitInFocus(1, 2), 'workout');
    await _done(tester, app);
  });

  testWidgets('control: in this harness the day change does reach the app '
      '(Today moves from Day 9 to Day 10, the focus row stays on Week 2)', (
    tester,
  ) async {
    final app = await _seed();
    app.clock.current = DateTime(2028, 3, 14, 23, 59, 30);
    await _launch(tester, app, AppRoutes.today);
    expect(find.text('Day 9 of 92'), findsOneWidget);
    await _crossMidnight(tester, app);
    expect(find.text('Day 10 of 92'), findsOneWidget);
    expect(find.text("This week's focus: Water Intake"), findsOneWidget);
    await _done(tester, app);
  });
}
