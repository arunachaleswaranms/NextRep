import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nextrep/app/router/app_router.dart';
import 'package:nextrep/core/database/app_database.dart';
import 'package:nextrep/core/time/local_date.dart';
import 'package:nextrep/domain/habit/habit_edit.dart';
import 'package:nextrep/domain/winter_arc/winter_arc_session.dart';
import 'package:nextrep/features/today/widgets/habit_progress_tile.dart';
import 'package:nextrep/features/today/widgets/time_before_tile.dart';
import 'package:nextrep/features/weekly_focus/weekly_focus_sheet.dart';

import '../support/arcs.dart';
import '../support/backup_formats.dart';
import '../support/fakes.dart';
import '../support/pause_support.dart';
import '../support/restart_support.dart';
import '../support/review_app.dart';
import '../support/review_db.dart';
import '../support/ui.dart';

/// Phase 13G: Weekly Focus on Today and the Weekly Review, in the whole
/// app over the real Drift database and the real WeeklyFocusService
/// (WEEKLY_FOCUS_SPEC § 7; the picker on its own is in
/// phase13g_picker_sheet_test.dart). Covers the Today row and chip in
/// every Arc state, the Review row and its tally, reconciliation between
/// the two, that viewing writes nothing and a change writes only
/// `weekly_focus`, requests made stale by midnight or a changed clock,
/// and how restore, Restart and pauses meet the UI. All data is synthetic.
///
/// The Rolling Arc starts Monday 7 September 2026 (Day 1, 09:00). Week 1 is
/// Days 1–7 (7–13 Sep), Week 2 Days 8–14 (14–20 Sep), Week 3 Days 15–21.

final _day1 = LocalDate(2026, 9, 7);
LocalDate _d(int n) => _day1.addDays(n - 1);

final _row = find.byKey(const ValueKey('today-weekly-focus'));
final _pausedRow = find.byKey(const ValueKey('paused-weekly-focus'));
final _reviewRow = find.byKey(const ValueKey('review-weekly-focus'));
final _chip = find.byKey(const ValueKey('weekly-focus-chip'));
const _choose = 'Choose a focus for this week (optional)';

Finder _radio(String id) => find.byKey(ValueKey('weekly-focus-$id'));

Finder _inSheet(String text) => find.descendant(
  of: find.byType(WeeklyFocusSheet),
  matching: find.text(text),
);

/// Every table but `weekly_focus`.
Future<DbSnapshot> _others(AppDatabase db) async =>
    (await snapshotAll(db))..remove('weekly_focus');

Future<List<WeeklyFocusRow>> _focusRows(AppDatabase db) =>
    (db.select(db.weeklyFocuses)..orderBy([
          (f) => OrderingTerm.asc(f.sessionId),
          (f) => OrderingTerm.asc(f.weekNumber),
        ]))
        .get();

TestApp _newApp() {
  final db = memoryDatabase();
  addTearDown(db.close);
  return TestApp(db, FakeClock(DateTime(2026, 9, 7)));
}

void _phone(WidgetTester tester) {
  tester.view
    ..physicalSize = const Size(1080, 2400)
    ..devicePixelRatio = 3;
  addTearDown(tester.view.reset);
}

Future<void> _launch(WidgetTester tester, TestApp app, String route) async {
  _phone(tester);
  await tester.pumpWidget(reviewApp(app.db, app.clock, route));
  await tester.pumpAndSettle();
  await clearCelebrations(tester);
}

Future<void> _done(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 5));
}

/// The habit ids of the cards that carry the Focus chip.
List<String> _chipped(WidgetTester tester) => [
  for (final chip in _chip.evaluate())
    tester
        .widget<HabitProgressTile>(
          find
              .ancestor(
                of: find.byWidget(chip.widget),
                matching: find.byType(HabitProgressTile),
              )
              .first,
        )
        .entry
        .habit
        .id,
];

/// Opens the picker from [row], selects [habitId] and saves.
Future<void> _pick(WidgetTester tester, Finder row, String habitId) async {
  await tester.ensureVisible(row);
  await tester.pumpAndSettle();
  await tester.tap(row);
  await tester.pumpAndSettle();
  expect(find.byType(WeeklyFocusSheet), findsOneWidget);
  await tester.ensureVisible(_radio(habitId));
  await tester.pumpAndSettle();
  await tester.tap(_radio(habitId));
  await tester.pumpAndSettle();
  await tester.ensureVisible(_inSheet('Save focus'));
  await tester.pumpAndSettle();
  await tester.tap(_inSheet('Save focus'));
  await tester.pumpAndSettle();
}

String _text(WidgetTester tester, Finder row) => [
  for (final t in tester.widgetList<Text>(
    find.descendant(of: row, matching: find.byType(Text)),
  ))
    t.data ?? t.textSpan?.toPlainText() ?? '',
].join(' | ');

/// Every node of the semantics tree [from] belongs to whose label
/// contains [pattern] (to prove a fact is announced once).
List<SemanticsNode> _spoken(SemanticsNode from, Pattern pattern) {
  var root = from;
  while (root.parent != null) {
    root = root.parent!;
  }
  final found = <SemanticsNode>[];
  bool visit(SemanticsNode node) {
    if (node.label.contains(pattern)) found.add(node);
    node.visitChildren(visit);
    return true;
  }

  visit(root);
  return found;
}

/// The Review row's one node, its label and whether it offers a tap.
({SemanticsNode node, String label, bool tap}) _reviewNode(
  WidgetTester tester,
) {
  final node = tester.getSemantics(_reviewRow);
  final data = node.getSemanticsData();
  return (
    node: node,
    label: data.label,
    tap: data.hasAction(SemanticsAction.tap),
  );
}

/// Week 1 with water in focus, done on 5 of its 7 days, then the clock on
/// [day] at 08:00 (reconciled, unlocks included, as on launch).
Future<WinterArcSession> _week1Water(TestApp app, {required int day}) async {
  final arc = await startRolling(app, _day1);
  app.clock.current = DateTime(2026, 9, 7, 9, 30);
  await app.weeklyFocus.choose(
    sessionId: arc.id,
    shownWeek: 1,
    habitId: 'water',
  );
  for (var n = 1; n <= 7; n++) {
    at(app, _d(n), hour: 10);
    await app.lifecycle.reconcile();
    if (n != 2 && n != 5) await completeHabit(app, 'water');
  }
  at(app, _d(day), hour: 8);
  await app.lifecycle.reconcile();
  await app.achievements.reconcile();
  return arc;
}

void main() {
  group('Today (spec § 7.1)', () {
    testWidgets('no focus: the optional row below This week, no chip; '
        'opening Today and the picker and closing it writes nothing', (
      tester,
    ) async {
      final app = _newApp();
      await startRolling(app, _day1);
      await liveDays(app, _d(1), _d(9));
      at(app, _d(10), hour: 8);
      final before = await snapshotAll(app.db);
      await _launch(tester, app, AppRoutes.today);
      expect(find.text(_choose), findsOneWidget);
      expect(
        tester.getTopLeft(_row).dy,
        greaterThan(tester.getTopLeft(find.textContaining('Week 2')).dy),
        reason: 'below the This week line',
      );
      expect(_chip, findsNothing);
      await tester.tap(_row);
      await tester.pumpAndSettle();
      expect(find.text('Focus for Week 2'), findsOneWidget);
      // Week 1 was a Perfect Week: no Room to grow, so no suggestion.
      expect(find.textContaining('Suggested from'), findsNothing);
      await tester.tap(find.byTooltip('Close'));
      await tester.pumpAndSettle();
      expect(await snapshotAll(app.db), before, reason: 'nothing written');
      await _done(tester);
    });

    testWidgets('choose from Today: one row in weekly_focus, nothing else '
        'changes (no XP, no progress, no achievement); the row and the chip '
        'on that habit only', (tester) async {
      final app = _newApp();
      final arc = await startRolling(app, _day1);
      await liveDays(app, _d(1), _d(9));
      at(app, _d(10), hour: 8);
      await _launch(tester, app, AppRoutes.today);
      final others = await _others(app.db);
      await _pick(tester, _row, 'water');
      expect(find.text('Week 2 focus: Water Intake'), findsOneWidget);
      expect(find.byType(WeeklyFocusSheet), findsNothing);
      expect(find.text("This week's focus: Water Intake"), findsOneWidget);
      expect(find.text('Change'), findsOneWidget);
      expect(_chipped(tester), ['water']);
      final rows = await _focusRows(app.db);
      expect(rows, hasLength(1));
      expect(rows.single.sessionId, arc.id);
      expect(rows.single.weekNumber, 2);
      expect(rows.single.habitId, 'water');
      expect(await _others(app.db), others, reason: 'only weekly_focus');
      await _done(tester);
    });

    testWidgets('replace, then clear, from Today: the same row, then a '
        'cleared row; the chip moves, then goes', (tester) async {
      final app = _newApp();
      final arc = await startRolling(app, _day1);
      at(app, _d(3), hour: 8);
      await app.weeklyFocus.choose(
        sessionId: arc.id,
        shownWeek: 1,
        habitId: 'water',
      );
      app.clock.advance(const Duration(minutes: 5));
      await _launch(tester, app, AppRoutes.today);
      final others = await _others(app.db);
      expect(_chipped(tester), ['water']);
      await _pick(tester, _row, 'workout');
      expect(find.text("This week's focus: Workout"), findsOneWidget);
      expect(_chipped(tester), ['workout']);
      expect((await _focusRows(app.db)).single.habitId, 'workout');

      await tester.tap(_row);
      await tester.pumpAndSettle();
      await tester.ensureVisible(_inSheet('Clear focus'));
      await tester.pumpAndSettle();
      await tester.tap(_inSheet('Clear focus'));
      await tester.pumpAndSettle();
      expect(find.text('Week 1 focus cleared'), findsOneWidget);
      expect(find.text(_choose), findsOneWidget);
      expect(_chip, findsNothing);
      final rows = await _focusRows(app.db);
      expect(rows.single.habitId, isNull, reason: 'a cleared row is kept');
      expect(await _others(app.db), others);
      await _done(tester);
    });

    testWidgets('a renamed focus shows its new name; a focus turned off '
        'reads "(off)", has no card and no chip, and stays the focus', (
      tester,
    ) async {
      final app = _newApp();
      final arc = await startRolling(app, _day1);
      at(app, _d(2), hour: 8);
      await app.weeklyFocus.choose(
        sessionId: arc.id,
        shownWeek: 1,
        habitId: 'workout',
      );
      await app.tracking.editHabit(
        habitId: 'workout',
        edit: const HabitEdit(title: 'Strength'),
        date: _d(2),
      );
      await _launch(tester, app, AppRoutes.today);
      expect(find.text("This week's focus: Strength"), findsOneWidget);
      expect(_chipped(tester), ['workout']);
      await _done(tester);

      await app.tracking.editHabit(
        habitId: 'workout',
        edit: const HabitEdit(enabled: false),
        date: _d(2),
      );
      // Turned off from the next day.
      at(app, _d(3), hour: 8);
      await _launch(tester, app, AppRoutes.today);
      expect(find.text("This week's focus: Strength (off)"), findsOneWidget);
      expect(_chip, findsNothing);
      await tester.tap(_row);
      await tester.pumpAndSettle();
      expect(
        find.textContaining(
          'Strength is your focus this week but is turned '
          'off today.',
        ),
        findsOneWidget,
      );
      expect(_radio('workout'), findsNothing);
      await tester.tap(find.byTooltip('Close'));
      await tester.pumpAndSettle();
      expect((await _focusRows(app.db)).single.habitId, 'workout');
      await _done(tester);
    });

    testWidgets('a clock-time habit in focus (Sleep Before Target): the chip '
        'on its card and "this week\'s focus" in its spoken label', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      final app = _newApp();
      at(app, _day1);
      await app.winterArc.beginSetup();
      await app.winterArc.setHabitEnabled('sleep_before', enabled: true);
      final arc = await app.winterArc.startWinterArc();
      app.clock.current = DateTime(2026, 9, 7, 9, 30);
      await app.weeklyFocus.choose(
        sessionId: arc.id,
        shownWeek: 1,
        habitId: 'sleep_before',
      );
      await _launch(tester, app, AppRoutes.today);
      final tile = find.byType(TimeBeforeHabitTile);
      await reveal(tester, tile);
      expect(find.descendant(of: tile, matching: _chip), findsOneWidget);
      expect(_chip, findsOneWidget, reason: 'on that card only');
      expect(
        tester.getSemantics(tile).getSemanticsData().label,
        contains("this week's focus"),
      );
      semantics.dispose();
      await _done(tester);
    });

    testWidgets('the screen reader hears one button with the week', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      final app = _newApp();
      final arc = await startRolling(app, _day1);
      at(app, _d(2), hour: 8);
      await _launch(tester, app, AppRoutes.today);
      expect(
        tester.getSemantics(_row),
        matchesSemantics(
          label: 'Choose a focus habit for Week 1, optional',
          isButton: true,
          hasTapAction: true,
          onTapHint: "choose this week's focus",
        ),
      );
      await app.weeklyFocus.choose(
        sessionId: arc.id,
        shownWeek: 1,
        habitId: 'water',
      );
      await _done(tester);
      await _launch(tester, app, AppRoutes.today);
      expect(
        tester.getSemantics(_row),
        matchesSemantics(
          label: 'Week 1 focus: Water Intake',
          isButton: true,
          hasTapAction: true,
          onTapHint: "change this week's focus",
        ),
      );
      semantics.dispose();
      await _done(tester);
    });

    testWidgets('Week 13 (Days 85–92): the row and the picker name it', (
      tester,
    ) async {
      final app = _newApp();
      await startRolling(app, _day1);
      at(app, _d(92), hour: 8);
      await app.lifecycle.reconcile();
      await _launch(tester, app, AppRoutes.today);
      expect(find.text(_choose), findsOneWidget);
      await tester.tap(_row);
      await tester.pumpAndSettle();
      expect(find.text('Focus for Week 13'), findsOneWidget);
      expect(find.textContaining('Days 85–92'), findsOneWidget);
      await tester.tap(find.byTooltip('Close'));
      await tester.pumpAndSettle();
      await _done(tester);
    });

    testWidgets('a suggestion from the last finished week is labelled, never '
        'selected; saving without choosing is impossible', (tester) async {
      final app = _newApp();
      await startRolling(app, _day1);
      // Week 1: every habit but water every day; water on none.
      for (var n = 1; n <= 7; n++) {
        at(app, _d(n));
        await app.lifecycle.reconcile();
        for (final id in ['workout', 'learning', 'no_junk_food']) {
          await completeHabit(app, id);
        }
      }
      at(app, _d(8), hour: 8);
      await app.lifecycle.reconcile();
      await _launch(tester, app, AppRoutes.today);
      await tester.tap(_row);
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: _radio('water'),
          matching: find.text('Suggested from Week 1'),
        ),
        findsOneWidget,
      );
      expect(
        tester
            .widget<FilledButton>(
              find.ancestor(
                of: _inSheet('Save focus'),
                matching: find.byType(FilledButton),
              ),
            )
            .onPressed,
        isNull,
        reason: 'nothing selected, so nothing to save',
      );
      await tester.tap(find.byTooltip('Close'));
      await tester.pumpAndSettle();
      expect(await _focusRows(app.db), isEmpty);
      await _done(tester);
    });
  });

  group('motion (spec § 8)', () {
    /// The opacity the saved-focus fade gives Today's row.
    double rowOpacity(WidgetTester tester) => tester
        .widget<Opacity>(
          find.descendant(of: _row, matching: find.byType(Opacity)).first,
        )
        .opacity;

    /// Saves Water from Today's picker and pumps frame by frame until the
    /// row shows it (the fade's first frame).
    Future<void> saveUntilShown(WidgetTester tester) async {
      await tester.tap(_row);
      await tester.pumpAndSettle();
      await tester.tap(_radio('water'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(_inSheet('Save focus'));
      await tester.pumpAndSettle();
      await tester.tap(_inSheet('Save focus'));
      for (var i = 0; i < 200; i++) {
        await tester.pump(const Duration(milliseconds: 4));
        final shown = find.descendant(
          of: _row,
          matching: find.text("This week's focus: Water Intake"),
        );
        if (shown.evaluate().isNotEmpty) return;
      }
      fail('the saved focus never appeared');
    }

    testWidgets('reduced motion turned on during the saved-focus fade: the '
        'row settles at once', (tester) async {
      final app = _newApp();
      await startRolling(app, _day1);
      at(app, _d(3), hour: 8);
      await _launch(tester, app, AppRoutes.today);
      await saveUntilShown(tester);
      final mid = rowOpacity(tester);
      expect(mid, lessThan(1), reason: 'mid-fade');
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      await tester.pump();
      expect(rowOpacity(tester), 1, reason: 'settled at once');
      await tester.pumpAndSettle();
      await _done(tester);
    });

    testWidgets('reduced motion on: the saved focus appears at full opacity '
        'on its first frame', (tester) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      final app = _newApp();
      await startRolling(app, _day1);
      at(app, _d(3), hour: 8);
      await _launch(tester, app, AppRoutes.today);
      await saveUntilShown(tester);
      await tester.pump();
      expect(rowOpacity(tester), 1);
      await tester.pumpAndSettle();
      await _done(tester);
    });
  });

  group('Arc states on Today (spec § 5)', () {
    testWidgets('paused: the paused card shows "Week N focus: X", read-only; '
        'no choose row, no chip', (tester) async {
      final semantics = tester.ensureSemantics();
      final app = _newApp();
      final arc = await startRolling(app, _day1);
      await liveDays(app, _d(1), _d(9));
      at(app, _d(10), hour: 8);
      await app.weeklyFocus.choose(
        sessionId: arc.id,
        shownWeek: 2,
        habitId: 'learning',
      );
      app.clock.advance(const Duration(minutes: 1));
      await pauseServiceOf(app).pause(sessionId: arc.id, frozenFrom: _d(11));
      at(app, _d(11), hour: 8);
      final before = await snapshotAll(app.db);
      await _launch(tester, app, AppRoutes.today);
      expect(_row, findsNothing);
      expect(_pausedRow, findsOneWidget);
      expect(find.text('Week 2 focus: Learning / Skills'), findsOneWidget);
      final node = tester.getSemantics(_pausedRow);
      expect(node.flagsCollection.isButton, isFalse);
      expect(node.getSemanticsData().hasAction(SemanticsAction.tap), isFalse);
      expect(_chip, findsNothing);
      await tester.tap(_pausedRow, warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(find.byType(WeeklyFocusSheet), findsNothing);
      expect(await snapshotAll(app.db), before);
      semantics.dispose();
      await _done(tester);
    });

    testWidgets('paused without a focus: no focus line at all', (tester) async {
      final app = _newApp();
      final arc = await startRolling(app, _day1);
      at(app, _d(3), hour: 8);
      await pauseServiceOf(app).pause(sessionId: arc.id, frozenFrom: _d(4));
      at(app, _d(4), hour: 8);
      await _launch(tester, app, AppRoutes.today);
      expect(find.text('Arc paused'), findsWidgets);
      expect(_row, findsNothing);
      expect(_pausedRow, findsNothing);
      await _done(tester);
    });

    testWidgets('a scheduled pause (starts tomorrow): the focus can still be '
        'changed today', (tester) async {
      final app = _newApp();
      final arc = await startRolling(app, _day1);
      at(app, _d(3), hour: 8);
      await pauseServiceOf(app).pause(sessionId: arc.id, frozenFrom: _d(4));
      await _launch(tester, app, AppRoutes.today);
      await _pick(tester, _row, 'water');
      expect(find.text("This week's focus: Water Intake"), findsOneWidget);
      expect((await _focusRows(app.db)).single.weekNumber, 1);
      await _done(tester);
    });

    testWidgets('resumed: the row is back, for the week containing today', (
      tester,
    ) async {
      final app = _newApp();
      final arc = await startRolling(app, _day1);
      at(app, _d(3), hour: 8);
      await app.weeklyFocus.choose(
        sessionId: arc.id,
        shownWeek: 1,
        habitId: 'water',
      );
      app.clock.advance(const Duration(minutes: 1));
      await pauseServiceOf(app).pause(sessionId: arc.id, frozenFrom: _d(4));
      // Paused days later: the pause shifts the Arc's dates.
      at(app, LocalDate(2026, 9, 19), hour: 8);
      await pauseServiceOf(app)
          .resume(sessionId: arc.id, on: app.clock.today());
      await _launch(tester, app, AppRoutes.today);
      // Resumed on Day 4 of the shifted Arc: still Week 1, still Water.
      expect(find.text("This week's focus: Water Intake"), findsOneWidget);
      expect(_chipped(tester), ['water']);
      await _done(tester);
    });

    testWidgets('completed Arc: no focus line on Today, nothing written', (
      tester,
    ) async {
      final app = _newApp();
      final arc = await startRolling(app, _day1);
      at(app, _d(5), hour: 8);
      await app.weeklyFocus.choose(
        sessionId: arc.id,
        shownWeek: 1,
        habitId: 'water',
      );
      at(app, _d(93), hour: 8);
      await app.lifecycle.reconcile();
      expect((await stored(app, arc.id)).status, WinterArcStatus.completed);
      // What opening Today reconciles anyway (achievements of the finished
      // Arc), so the snapshot isolates what the focus UI might write.
      await app.achievements.reconcile();
      final before = await snapshotAll(app.db);
      await _launch(tester, app, AppRoutes.today);
      expect(_row, findsNothing);
      expect(_pausedRow, findsNothing);
      expect(_chip, findsNothing);
      expect(await snapshotAll(app.db), before);
      await _done(tester);
    });

    testWidgets('Restart: the new Arc starts with no focus; the ended '
        'Arc\'s Review still shows its own, read-only', (tester) async {
      final app = _newApp();
      final arc = await startRolling(app, _day1);
      await liveDays(app, _d(1), _d(6));
      at(app, _d(7), hour: 8);
      await app.weeklyFocus.choose(
        sessionId: arc.id,
        shownWeek: 1,
        habitId: 'water',
      );
      at(app, _d(7), hour: 12);
      final fresh = (await restartNow(app, arc.id)).started;
      expect(await app.weeklyFocus.habitInFocus(fresh.id, 1), isNull);
      await _launch(tester, app, AppRoutes.today);
      expect(find.text(_choose), findsOneWidget);
      expect(_chip, findsNothing);
      await _done(tester);

      await _launch(tester, app, AppRoutes.arcReview(arc.id, 1));
      await reveal(tester, _reviewRow);
      expect(_reviewRow, findsOneWidget);
      expect(find.text('Focus this week: Water Intake'), findsOneWidget);
      expect(find.text('Change'), findsNothing);
      await _done(tester);
    });

    testWidgets('a seasonal Arc joined late, in Week 3: the row and the '
        'picker are for Week 3', (tester) async {
      final late = _newApp();
      late.clock.current = DateTime(2026, 10, 16, 9);
      await late.winterArc.beginSetup(kind: ArcKind.seasonalWinter);
      await late.winterArc.startWinterArc();
      await _launch(tester, late, AppRoutes.today);
      await tester.tap(_row);
      await tester.pumpAndSettle();
      expect(find.text('Focus for Week 3'), findsOneWidget);
      expect(find.textContaining('Days 15–21'), findsOneWidget);
      await tester.tap(find.byTooltip('Close'));
      await tester.pumpAndSettle();
      await _done(tester);
    });
  });

  group('the Weekly Review (spec § 7.3)', () {
    testWidgets('a past week with a focus: its tally, the same as the habit '
        'list, read-only; the current week is editable; no row on a past '
        'week without one', (tester) async {
      final semantics = tester.ensureSemantics();
      final app = _newApp();
      final arc = await startRolling(app, _day1);
      app.clock.current = DateTime(2026, 9, 7, 9, 30);
      await app.weeklyFocus.choose(
        sessionId: arc.id,
        shownWeek: 1,
        habitId: 'water',
      );
      // Week 1: water done on 5 of the 7 days.
      for (var n = 1; n <= 7; n++) {
        at(app, _d(n), hour: 10);
        await app.lifecycle.reconcile();
        if (n != 2 && n != 5) await completeHabit(app, 'water');
      }
      at(app, _d(10), hour: 8);
      await app.lifecycle.reconcile();
      // What the app reconciles on launch anyway (unlocks of Week 1).
      await app.achievements.reconcile();
      final before = await snapshotAll(app.db);

      await _launch(tester, app, AppRoutes.activeReview(1));
      await reveal(tester, _reviewRow);
      expect(find.text('Focus this week: Water Intake'), findsOneWidget);
      expect(_text(tester, _reviewRow), contains('5 of 7 days'));
      expect(find.text('Change'), findsNothing, reason: 'Week 1 is past');
      expect(tester.getSemantics(_reviewRow).flagsCollection.isButton, isFalse);
      await _done(tester);

      // Week 2, current, no focus yet: the choose row.
      await _launch(tester, app, AppRoutes.activeReview(2));
      await reveal(tester, _reviewRow);
      expect(find.text(_choose), findsOneWidget);
      expect(await snapshotAll(app.db), before, reason: 'viewing writes none');
      await _done(tester);

      // Week 1 of an Arc with no focus that week: no row.
      final other = _newApp();
      await startRolling(other, _day1);
      await liveDays(other, _d(1), _d(8));
      await _launch(tester, other, AppRoutes.activeReview(1));
      expect(_reviewRow, findsNothing);
      semantics.dispose();
      await _done(tester);
    });

    testWidgets('the current week mid-week: settled days only, today said '
        'apart (WF-A16)', (tester) async {
      final app = _newApp();
      final arc = await startRolling(app, _day1);
      app.clock.current = DateTime(2026, 9, 7, 9, 30);
      await app.weeklyFocus.choose(
        sessionId: arc.id,
        shownWeek: 1,
        habitId: 'water',
      );
      await liveDays(app, _d(1), _d(3));
      at(app, _d(4), hour: 10);
      await completeHabit(app, 'water');
      await _launch(tester, app, AppRoutes.activeReview(1));
      await reveal(tester, _reviewRow);
      expect(
        _text(tester, _reviewRow),
        contains('3 of 3 days · today not counted yet'),
      );
      await _done(tester);
    });

    testWidgets('change from the Review: the Review and Today agree, and only '
        'weekly_focus changed', (tester) async {
      final app = _newApp();
      await startRolling(app, _day1);
      await liveDays(app, _d(1), _d(9));
      at(app, _d(10), hour: 8);
      final others = await _others(app.db);
      await _launch(tester, app, AppRoutes.activeReview(2));
      await reveal(tester, _reviewRow);
      await _pick(tester, _reviewRow, 'learning');
      expect(find.text('Focus this week: Learning / Skills'), findsOneWidget);
      await _done(tester);
      await _launch(tester, app, AppRoutes.today);
      expect(find.text("This week's focus: Learning / Skills"), findsOneWidget);
      expect(_chipped(tester), ['learning']);
      expect(await _others(app.db), others);
      await _done(tester);
    });

    testWidgets('a paused week shows its focus read-only', (tester) async {
      final app = _newApp();
      final arc = await startRolling(app, _day1);
      at(app, _d(2), hour: 8);
      await app.weeklyFocus.choose(
        sessionId: arc.id,
        shownWeek: 1,
        habitId: 'water',
      );
      app.clock.advance(const Duration(minutes: 1));
      await pauseServiceOf(app).pause(sessionId: arc.id, frozenFrom: _d(3));
      at(app, LocalDate(2026, 9, 12), hour: 8);
      expect(await app.weeklyFocus.habitInFocus(arc.id, 1), 'water');
      await _launch(tester, app, AppRoutes.activeReview(1));
      await reveal(tester, _reviewRow);
      expect(find.text('Focus this week: Water Intake'), findsOneWidget);
      expect(find.text('Change'), findsNothing);
      await _done(tester);
    });
  });

  group('the Weekly Review row for a screen reader (spec § 8; Gate 13G '
      'review F1)', () {
    testWidgets('the current week with a focus: the week, the habit, the '
        'tally and that today is not counted, in one button that opens '
        'the picker', (tester) async {
      final semantics = tester.ensureSemantics();
      final app = _newApp();
      final arc = await startRolling(app, _day1);
      app.clock.current = DateTime(2026, 9, 7, 9, 30);
      await app.weeklyFocus.choose(
        sessionId: arc.id,
        shownWeek: 1,
        habitId: 'water',
      );
      await liveDays(app, _d(1), _d(3));
      at(app, _d(4), hour: 10);
      await completeHabit(app, 'water');
      final before = await snapshotAll(app.db);
      await _launch(tester, app, AppRoutes.activeReview(1));
      await reveal(tester, _reviewRow);
      expect(
        tester.getSemantics(_reviewRow),
        matchesSemantics(
          label:
              'Week 1 focus: Water Intake. 3 of 3 days, today not '
              'counted yet.',
          isButton: true,
          hasTapAction: true,
          onTapHint: "change this week's focus",
        ),
      );
      // The screen reader's own tap opens the picker; closing it writes
      // nothing.
      final node = _reviewNode(tester).node;
      node.owner!.performAction(node.id, SemanticsAction.tap);
      await tester.pumpAndSettle();
      expect(find.byType(WeeklyFocusSheet), findsOneWidget);
      await tester.tap(find.byTooltip('Close'));
      await tester.pumpAndSettle();
      expect(await snapshotAll(app.db), before);
      semantics.dispose();
      await _done(tester);
    });

    testWidgets('a past week with a focus: the week, the habit and its '
        'final tally, read-only (no button, no tap)', (tester) async {
      final semantics = tester.ensureSemantics();
      final app = _newApp();
      await _week1Water(app, day: 10);
      await _launch(tester, app, AppRoutes.activeReview(1));
      await reveal(tester, _reviewRow);
      expect(
        tester.getSemantics(_reviewRow),
        matchesSemantics(label: 'Week 1 focus: Water Intake. 5 of 7 days.'),
      );
      expect(_reviewNode(tester).tap, isFalse);
      semantics.dispose();
      await _done(tester);
    });

    testWidgets('a paused week with a focus: the week, the habit and the '
        'tally of its counted days, read-only', (tester) async {
      final semantics = tester.ensureSemantics();
      final app = _newApp();
      final arc = await startRolling(app, _day1);
      at(app, _d(2), hour: 8);
      await app.weeklyFocus.choose(
        sessionId: arc.id,
        shownWeek: 1,
        habitId: 'water',
      );
      await completeHabit(app, 'water');
      app.clock.advance(const Duration(minutes: 1));
      await pauseServiceOf(app).pause(sessionId: arc.id, frozenFrom: _d(3));
      at(app, LocalDate(2026, 9, 12), hour: 8);
      await app.lifecycle.reconcile();
      await _launch(tester, app, AppRoutes.activeReview(1));
      await reveal(tester, _reviewRow);
      expect(
        tester.getSemantics(_reviewRow),
        matchesSemantics(label: 'Week 1 focus: Water Intake. 1 of 2 days.'),
      );
      expect(_reviewNode(tester).tap, isFalse);
      semantics.dispose();
      await _done(tester);
    });

    testWidgets('the focus habit turned off: "turned off today" is said '
        'with the week and the tally', (tester) async {
      final semantics = tester.ensureSemantics();
      final app = _newApp();
      final arc = await startRolling(app, _day1);
      at(app, _d(2), hour: 8);
      await app.weeklyFocus.choose(
        sessionId: arc.id,
        shownWeek: 1,
        habitId: 'workout',
      );
      await app.tracking.editHabit(
        habitId: 'workout',
        edit: const HabitEdit(enabled: false),
        date: _d(2),
      );
      // Off from Day 3; Days 1 and 2 count, Workout not done on either.
      at(app, _d(3), hour: 8);
      await app.lifecycle.reconcile();
      await _launch(tester, app, AppRoutes.activeReview(1));
      await reveal(tester, _reviewRow);
      expect(find.text('Focus this week: Workout (off)'), findsOneWidget);
      expect(
        _reviewNode(tester).label,
        'Week 1 focus: Workout, turned off today. 0 of 2 days, today not '
        'counted yet.',
      );
      expect(_reviewNode(tester).tap, isTrue, reason: 'the current week');
      semantics.dispose();
      await _done(tester);
    });

    testWidgets('the tap is offered for the active Arc\'s current week only: '
        'not a past week, not a paused week, not an ended Arc', (tester) async {
      final semantics = tester.ensureSemantics();
      final app = _newApp();
      final arc = await _week1Water(app, day: 10);
      // Week 2 (current) with a focus too.
      await app.weeklyFocus.choose(
        sessionId: arc.id,
        shownWeek: 2,
        habitId: 'learning',
      );
      expect(await app.weeklyFocus.habitInFocus(arc.id, 2), 'learning');
      final seen = <int, bool>{};
      for (final week in [1, 2]) {
        await _launch(tester, app, AppRoutes.activeReview(week));
        await reveal(tester, _reviewRow);
        final row = _reviewNode(tester);
        expect(row.label, startsWith('Week $week focus: '));
        seen[week] = row.tap;
        expect(
          tester.getSemantics(_reviewRow).flagsCollection.isButton,
          row.tap,
        );
        await _done(tester);
      }
      expect(seen, {1: false, 2: true});

      // The same Arc ended by Restart: no week of it offers a tap.
      at(app, _d(10), hour: 12);
      await restartNow(app, arc.id);
      for (final week in [1, 2]) {
        await _launch(tester, app, AppRoutes.arcReview(arc.id, week));
        await reveal(tester, _reviewRow);
        expect(_reviewNode(tester).label, startsWith('Week $week focus: '));
        expect(_reviewNode(tester).tap, isFalse, reason: 'Week $week');
        await _done(tester);
      }
      semantics.dispose();
    });

    testWidgets('no duplicate announcements: the row is one node with no '
        'children; its visible lines are not announced again', (tester) async {
      final semantics = tester.ensureSemantics();
      final app = _newApp();
      await _week1Water(app, day: 10);
      await _launch(tester, app, AppRoutes.activeReview(1));
      await reveal(tester, _reviewRow);
      final row = _reviewNode(tester);
      expect(row.node.childrenCount, 0);
      expect(_spoken(row.node, 'Week 1 focus'), [row.node]);
      expect(_spoken(row.node, 'Focus this week'), isEmpty);
      // The tally is said once by the row; the other two are the review's
      // own highlight and habit list, as before Phase 13G.
      expect(_spoken(row.node, '5 of 7 days').map((n) => n.label), [
        'Week 1 focus: Water Intake. 5 of 7 days.',
        'Most consistent this week: Water Intake, 5 of 7 days.',
        'Water Intake: 5 of 7 days.',
      ]);
      semantics.dispose();
      await _done(tester);
    });
  });

  group('stale requests and clock changes (WF-A18, § 5.1)', () {
    testWidgets('midnight with Today open into a new week: the row follows '
        'the new week, nothing written', (tester) async {
      final app = _newApp();
      final arc = await startRolling(app, _day1);
      at(app, _d(6), hour: 8);
      await app.weeklyFocus.choose(
        sessionId: arc.id,
        shownWeek: 1,
        habitId: 'water',
      );
      app.clock.current = DateTime(2026, 9, 13, 23, 59, 30); // Day 7
      await _launch(tester, app, AppRoutes.today);
      expect(find.text("This week's focus: Water Intake"), findsOneWidget);
      final before = await snapshotAll(app.db);
      app.clock.current = DateTime(2026, 9, 14, 0, 0, 2); // Day 8, Week 2
      await tester.pump(const Duration(seconds: 40));
      await tester.pumpAndSettle();
      await clearCelebrations(tester);
      expect(tester.takeException(), isNull);
      expect(find.text('Day 8 of 92'), findsOneWidget);
      expect(find.text(_choose), findsOneWidget);
      expect(_chip, findsNothing);
      expect(await snapshotAll(app.db), before, reason: 'nothing written');
      await _done(tester);
    });

    testWidgets('the picker open across the week boundary: Save is refused '
        'as a changed week, nothing is written, the draft is not carried '
        'into the new week', (tester) async {
      final app = _newApp();
      await startRolling(app, _day1);
      app.clock.current = DateTime(2026, 9, 13, 23, 59, 30);
      await _launch(tester, app, AppRoutes.today);
      await tester.tap(_row);
      await tester.pumpAndSettle();
      await tester.tap(_radio('water'));
      await tester.pumpAndSettle();
      final before = await snapshotAll(app.db);
      app.clock.current = DateTime(2026, 9, 14, 0, 0, 2);
      await tester.pump(const Duration(seconds: 40));
      await tester.pumpAndSettle();
      expect(find.text('Focus for Week 1'), findsOneWidget, reason: 'kept');
      await tester.ensureVisible(_inSheet('Save focus'));
      await tester.pumpAndSettle();
      await tester.tap(_inSheet('Save focus'));
      await tester.pumpAndSettle();
      expect(
        find.textContaining('Week 1 is no longer this week'),
        findsOneWidget,
      );
      expect(await snapshotAll(app.db), before);
      await tester.tap(find.byTooltip('Close'));
      await tester.pumpAndSettle();
      expect(find.text(_choose), findsOneWidget);
      expect(await _focusRows(app.db), isEmpty);
      await _done(tester);
    });

    testWidgets('the clock set back behind recorded activity: the refusal '
        'names the date, nothing is written', (tester) async {
      final app = _newApp();
      await startRolling(app, _day1);
      await liveDays(app, _d(1), _d(9));
      // Back to Day 6 (Week 1) after activity on Day 9 (Week 2).
      at(app, _d(6), hour: 10);
      final before = await snapshotAll(app.db);
      await _launch(tester, app, AppRoutes.today);
      expect(_row, findsOneWidget);
      await _pick(tester, _row, 'water');
      expect(find.byType(WeeklyFocusSheet), findsOneWidget);
      expect(
        find.textContaining("Your phone's date is earlier"),
        findsOneWidget,
      );
      expect(find.textContaining('Tue 15 Sep'), findsOneWidget);
      expect(await snapshotAll(app.db), before);
      await tester.tap(find.byTooltip('Close'));
      await tester.pumpAndSettle();
      await _done(tester);
    });

    testWidgets('the Arc replaced under an open picker (a restore): Save '
        'says the Arc is gone and writes nothing', (tester) async {
      final app = _newApp();
      final arc = await startRolling(app, _day1);
      at(app, _d(3), hour: 8);
      final backup = (await app.backup.export()).bytes;
      await _launch(tester, app, AppRoutes.today);
      await tester.tap(_row);
      await tester.pumpAndSettle();
      await tester.tap(_radio('water'));
      await tester.pumpAndSettle();
      await app.backup.restore(await app.backup.inspect(backup));
      expect(
        await app.sessions.sessionById(arc.id),
        isNull,
        reason: 'id shift',
      );
      final before = await snapshotAll(app.db);
      await tester.ensureVisible(_inSheet('Save focus'));
      await tester.pumpAndSettle();
      await tester.tap(_inSheet('Save focus'));
      await tester.pumpAndSettle();
      expect(
        find.text(
          'This Arc is no longer on this device. Nothing was '
          'changed.',
        ),
        findsOneWidget,
      );
      expect(await snapshotAll(app.db), before);
      await tester.tap(find.byTooltip('Close'));
      await tester.pumpAndSettle();
      await _done(tester);
    });
  });

  group('restore (spec § 9)', () {
    testWidgets('format 5 restores a chosen focus and a cleared one; format 4 '
        'restores none', (tester) async {
      final source = _newApp();
      final arc = await startRolling(source, _day1);
      at(source, _d(3), hour: 8);
      final none = asFormat4((await source.backup.export()).bytes);
      source.clock.advance(const Duration(minutes: 1));
      await source.weeklyFocus.choose(
        sessionId: arc.id,
        shownWeek: 1,
        habitId: 'water',
      );
      final chosen = (await source.backup.export()).bytes;
      source.clock.advance(const Duration(minutes: 1));
      await source.weeklyFocus.clear(sessionId: arc.id, shownWeek: 1);
      final cleared = (await source.backup.export()).bytes;
      source.clock.advance(const Duration(minutes: 1));

      Future<TestApp> restored(Uint8List bytes) async {
        final device = _newApp();
        device.clock.current = source.clock.now();
        await device.backup.restore(await device.backup.inspect(bytes));
        return device;
      }

      final a = await restored(chosen);
      await _launch(tester, a, AppRoutes.today);
      expect(find.text("This week's focus: Water Intake"), findsOneWidget);
      expect(_chipped(tester), ['water']);
      await _done(tester);

      final b = await restored(cleared);
      expect((await _focusRows(b.db)).single.habitId, isNull);
      await _launch(tester, b, AppRoutes.today);
      expect(find.text(_choose), findsOneWidget);
      await _done(tester);

      final c = await restored(none);
      expect(await _focusRows(c.db), isEmpty);
      await _launch(tester, c, AppRoutes.today);
      expect(find.text(_choose), findsOneWidget);
      await _done(tester);
    });
  });
}
