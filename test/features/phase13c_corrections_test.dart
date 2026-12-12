import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nextrep/app/router/app_router.dart';
import 'package:nextrep/core/errors/app_failure.dart';
import 'package:nextrep/core/time/local_date.dart';
import 'package:nextrep/domain/habit/habit.dart';
import 'package:nextrep/domain/habit/habit_template_catalog.dart';
import 'package:nextrep/domain/habit/setup_habit_rules.dart';
import 'package:nextrep/domain/progress/arc_history.dart';
import 'package:nextrep/domain/progress/daily_habit_progress.dart';
import 'package:nextrep/domain/progress/habit_progress_rules.dart';
import 'package:nextrep/domain/progress/commit_stage.dart';
import 'package:nextrep/domain/progress/progress_repository.dart';
import 'package:nextrep/domain/xp/xp.dart';
import 'package:nextrep/domain/progress/day_rules.dart';
import 'package:nextrep/features/celebration/celebration_burst.dart';
import 'package:nextrep/features/celebration/celebration_cards.dart';
import 'package:nextrep/features/habit_setup/widgets/habit_toggle_tile.dart';
import 'package:nextrep/features/journey/widgets/arc_calendar_view.dart';
import 'package:nextrep/features/journey/widgets/journey_path.dart';
import 'package:nextrep/features/today/widgets/today_entrance.dart';
import 'package:nextrep/features/today/widgets/today_hero.dart';
import 'package:nextrep/features/today/xp_gain.dart';
import 'package:nextrep/shared/widgets/drawn_check.dart';
import 'package:nextrep/shared/widgets/habit_icon.dart';
import 'package:nextrep/shared/widgets/press_feedback.dart';
import 'package:nextrep/shared/widgets/value_pulse.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../support/a11y.dart';
import '../support/fakes.dart';
import '../support/pause_support.dart';
import '../support/review_app.dart';
import '../support/review_db.dart';
import '../support/ui.dart';

/// Phase 13C final corrections, over the real router, services and Drift
/// with synthetic data only:
///
/// * F1: a saved change that revokes a habit's XP stops that habit's
///   "+XP" chip while it is still rising; a failed Undo doesn't.
/// * F2: reduced motion turned on while an effect runs shows the saved
///   state at once, stops the effect and its ticker, and turning motion
///   back on replays nothing.
/// * F3: Habit Setup tiles give a habit name its widest word at 360 dp,
///   and the Journey chapter card's heading wraps in full at 2× text.

final _day1 = LocalDate(2028, 1, 5);

/// The reward rise's length: the F1 checks must land before it would end.
const _rewardMs = 900;
const _frame = Duration(milliseconds: 16);

/// A 360 × 800 dp phone; [tall] makes it 360 × 1,400 dp so every habit
/// card is on screen at once (F1 taps several while a chip rises).
void _phone(
  WidgetTester tester, {
  double text = 1,
  bool tall = false,
  bool bold = false,
  bool landscape = false,
}) {
  tester.view
    ..physicalSize = landscape
        ? const Size(2400, 1080)
        : Size(1080, tall ? 4200 : 2400)
    ..devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  if (text != 1) {
    tester.platformDispatcher.textScaleFactorTestValue = text;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  }
  if (bold) {
    // Android's "Bold text": `Text` draws every string in bold.
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(boldText: true);
  }
  addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
}

/// Turns the platform's "remove animations" setting on or off, as the user
/// would in system settings while the app is open.
void _setReducedMotion(WidgetTester tester, bool on) {
  if (on) {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
  } else {
    tester.platformDispatcher.clearAccessibilityFeaturesTestValue();
  }
}

TestApp _newApp() {
  final db = memoryDatabase();
  addTearDown(db.close);
  return TestApp(db, FakeClock(DateTime(2028, 1, 5, 9)));
}

Future<void> _launch(
  WidgetTester tester,
  TestApp app, {
  String route = AppRoutes.today,
  ProgressRepository? progress,
}) async {
  await tester.pumpWidget(
    reviewApp(app.db, app.clock, route, progress: progress),
  );
  await tester.pumpAndSettle();
  await clearCelebrations(tester);
}

Future<void> _close(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 5));
}

/// Pumps 16 ms frames until [done] holds, failing after a second. Returns
/// how long that took.
Future<Duration> _until(WidgetTester tester, bool Function() done) async {
  var waited = Duration.zero;
  for (var i = 0; i < 60; i++) {
    if (done()) return waited;
    await tester.pump(_frame);
    waited += _frame;
  }
  fail('condition not reached within a second');
}

Finder _tile(String id) => find.byKey(ValueKey(id));

/// [id]'s "+N XP" chip, if it is showing.
Finder _chip(String id) => find.descendant(
  of: find.byKey(ValueKey('xp-$id')),
  matching: find.textContaining(RegExp(r'^\+\d+ XP$')),
);

/// Any habit's "+N XP" chip.
Finder _anyChip() => find.descendant(
  of: find.byType(XpGainFloat),
  matching: find.textContaining(RegExp(r'^\+\d+ XP$')),
);

double _check(WidgetTester tester, String id) => tester
    .state<DrawnCheckState>(
      find.descendant(of: _tile(id), matching: find.byType(DrawnCheck)),
    )
    .progress;

double _pulse(WidgetTester tester, String id) => tester
    .state<ValuePulseState>(
      find.descendant(of: _tile(id), matching: find.byType(ValuePulse)),
    )
    .scale;

double? _badgeFill(WidgetTester tester, String id) {
  final builders = find.descendant(
    of: find.descendant(of: _tile(id), matching: find.byType(HabitIcon)),
    matching: find.byType(FractionallySizedBox),
  );
  if (builders.evaluate().isEmpty) return null;
  return tester.widget<FractionallySizedBox>(builders).heightFactor;
}

Color _cardColor(WidgetTester tester, String id) => tester
    .widget<Material>(
      find.descendant(of: _tile(id), matching: find.byType(Material)).first,
    )
    .color!;

double _revealOpacity(WidgetTester tester, Finder child) => tester
    .widget<FadeTransition>(
      find
          .descendant(
            of: find.ancestor(of: child, matching: find.byType(EntranceReveal)),
            matching: find.byType(FadeTransition),
          )
          .first,
    )
    .opacity
    .value;

Future<DailyHabitProgress> _progress(TestApp app, String id) async =>
    (await app.tracking.today()).entries
        .firstWhere((e) => e.habit.id == id)
        .progress;

Future<int> _xp(TestApp app) async => (await app.tracking.today()).totalXp;

/// Water at 7 of 8 glasses, so one + completes it.
Future<void> _waterAtSeven(TestApp app) async {
  final date = (await app.tracking.today()).date;
  for (var i = 0; i < 7; i++) {
    await app.tracking.perform(
      habitId: 'water',
      action: HabitAction.increment,
      date: date,
    );
  }
}

/// How many lines [paragraph] is laid out on.
int _lines(RenderParagraph paragraph) => {
  for (final box in paragraph.getBoxesForSelection(
    TextSelection(
      baseOffset: 0,
      extentOffset: paragraph.text.toPlainText().length,
    ),
  ))
    box.top.round(),
}.length;

/// Waits out Flutter's own ink ripple from a tap (Material's InkSparkle,
/// 617 ms), the one ticker that isn't the app's, then checks that nothing
/// ticks. Called within about 120 ms of a 900 ms reward starting, so an
/// unsettled reward would still be running here.
Future<void> _expectNoTickerAfterInk(WidgetTester tester) async {
  await tester.pump(const Duration(milliseconds: 640));
  expect(tester.binding.transientCallbackCount, 0, reason: 'no ticker');
}

/// The painted scale of the press feedback nearest [target].
double _pressScale(WidgetTester tester, Finder target) {
  final press = find
      .ancestor(of: target, matching: find.byType(PressFeedback))
      .first;
  return tester
      .widget<Transform>(
        find.descendant(of: press, matching: find.byType(Transform)).first,
      )
      .transform
      .storage[0];
}

bool _checkAnimating(WidgetTester tester, String id) => tester
    .state<DrawnCheckState>(
      find.descendant(of: _tile(id), matching: find.byType(DrawnCheck)),
    )
    .animating;

bool _pulseAnimating(WidgetTester tester, String id) => tester
    .state<ValuePulseState>(
      find.descendant(of: _tile(id), matching: find.byType(ValuePulse)),
    )
    .animating;

Future<void> _tapNow(WidgetTester tester, Finder finder) async {
  await tester.tap(finder);
  await tester.pump();
}

void main() {
  group('F1: revoked XP cancels its "+XP"', () {
    testWidgets('Undo while the chip rises clears it at once; the saved XP '
        'is back to zero; a later completion shows its new award', (
      tester,
    ) async {
      _phone(tester);
      final app = _newApp();
      await startRolling(app, _day1);
      await _launch(tester, app);
      await reveal(tester, find.byTooltip('Complete No Junk Food'));

      await _tapNow(tester, find.byTooltip('Complete No Junk Food'));
      final shownAfter = await _until(
        tester,
        () => _chip('no_junk_food').evaluate().isNotEmpty,
      );
      expect(find.text('+15 XP'), findsOneWidget, reason: 'its award, once');
      expect((await _progress(app, 'no_junk_food')).completed, isTrue);
      await tester.pump(const Duration(milliseconds: 150));
      var elapsed = const Duration(milliseconds: 150);
      expect(_chip('no_junk_food'), findsOneWidget, reason: 'still rising');

      // The card's own Undo: the completion is reverted and its XP revoked.
      await _tapNow(tester, find.byTooltip('Undo No Junk Food'));
      elapsed += _frame;
      elapsed += await _until(
        tester,
        () => _chip('no_junk_food').evaluate().isEmpty,
      );
      expect(
        elapsed.inMilliseconds,
        lessThan(_rewardMs - 300),
        reason:
            'cleared while the 900 ms rise was still running '
            '(shown after ${shownAfter.inMilliseconds} ms)',
      );
      expect((await _progress(app, 'no_junk_food')).completed, isFalse);
      expect(await _xp(app), 0);
      // It doesn't come back in the frames that remain of the old rise.
      for (var i = 0; i < 50; i++) {
        await tester.pump(_frame);
        expect(_anyChip(), findsNothing);
      }
      await tester.pumpAndSettle();
      expect(find.text('0 XP'), findsOneWidget);

      // A later genuine completion shows its own award.
      await _tapNow(tester, find.byTooltip('Complete No Junk Food'));
      await _until(tester, () => _chip('no_junk_food').evaluate().isNotEmpty);
      expect(find.text('+15 XP'), findsOneWidget);
      await tester.pumpAndSettle();
      expect(await _xp(app), 15);
      await _close(tester);
    });

    testWidgets("the snack bar's Undo clears it too", (tester) async {
      _phone(tester);
      final app = _newApp();
      await startRolling(app, _day1);
      await _launch(tester, app);
      await reveal(tester, find.byTooltip('Complete No Junk Food'));

      await _tapNow(tester, find.byTooltip('Complete No Junk Food'));
      await _until(tester, () => _chip('no_junk_food').evaluate().isNotEmpty);
      await _until(
        tester,
        () => find.widgetWithText(SnackBarAction, 'Undo').evaluate().isNotEmpty,
      );
      await tester.pump(const Duration(milliseconds: 250));
      expect(_chip('no_junk_food'), findsOneWidget, reason: 'still rising');
      await _tapNow(tester, find.widgetWithText(SnackBarAction, 'Undo'));
      final cleared = await _until(
        tester,
        () => _chip('no_junk_food').evaluate().isEmpty,
      );
      expect(cleared.inMilliseconds, lessThan(_rewardMs - 400));
      expect((await _progress(app, 'no_junk_food')).completed, isFalse);
      await tester.pumpAndSettle();
      expect(await _xp(app), 0);
      await _close(tester);
    });

    testWidgets('a decrement that revokes a numeric award clears its chip; '
        'another habit keeps its own', (tester) async {
      _phone(tester, tall: true);
      final app = _newApp();
      await startRolling(app, _day1);
      await _waterAtSeven(app);
      await _launch(tester, app);
      // Two awards in flight: No Junk Food first, then Water's 8th glass.
      await _tapNow(tester, find.byTooltip('Complete No Junk Food'));
      await _until(tester, () => _chip('no_junk_food').evaluate().isNotEmpty);
      await _tapNow(tester, find.byTooltip('Add to Water Intake'));
      await _until(tester, () => _chip('water').evaluate().isNotEmpty);
      expect((await _progress(app, 'water')).completed, isTrue);
      await tester.pump(const Duration(milliseconds: 100));
      expect(_chip('no_junk_food'), findsOneWidget);
      expect(_chip('water'), findsOneWidget);

      // − takes Water below its goal: its XP is revoked, so its chip goes;
      // No Junk Food's award stands and its chip keeps rising.
      await _tapNow(tester, find.byTooltip('Decrease Water Intake'));
      final cleared = await _until(
        tester,
        () => _chip('water').evaluate().isEmpty,
      );
      expect(cleared.inMilliseconds, lessThan(_rewardMs - 300));
      final water = await _progress(app, 'water');
      expect((water.currentValue, water.completed), (7, false));
      expect(_chip('no_junk_food'), findsOneWidget, reason: 'independent');
      expect(await _xp(app), 15);

      await tester.pumpAndSettle();
      expect(_anyChip(), findsNothing);
      await _close(tester);
    });

    testWidgets('a revocation of another habit leaves a rising chip alone', (
      tester,
    ) async {
      _phone(tester, tall: true);
      final app = _newApp();
      await startRolling(app, _day1);
      // Water was completed before Today opened: no chip of its own.
      await completeHabitFor(app, 'water');
      await _launch(tester, app);
      expect(find.byTooltip('Complete No Junk Food').hitTestable(), findsOne);
      expect(find.byTooltip('Decrease Water Intake').hitTestable(), findsOne);

      await _tapNow(tester, find.byTooltip('Complete No Junk Food'));
      await _until(tester, () => _chip('no_junk_food').evaluate().isNotEmpty);
      await tester.pump(const Duration(milliseconds: 100));

      // Water's award is revoked; No Junk Food's is not.
      await _tapNow(tester, find.byTooltip('Decrease Water Intake'));
      await _until(
        tester,
        () => find.text('7 / 8 glasses').evaluate().isNotEmpty,
      );
      await tester.pump(_frame);
      expect(_chip('no_junk_food'), findsOneWidget, reason: 'not its XP');
      expect(_chip('water'), findsNothing);
      expect((await _progress(app, 'water')).completed, isFalse);
      expect(await _xp(app), 15);
      await tester.pumpAndSettle();
      await _close(tester);
    });

    testWidgets('a failed Undo revokes nothing: the chip plays on and the '
        'completion and its XP stay saved', (tester) async {
      _phone(tester);
      final app = _newApp();
      await startRolling(app, _day1);
      final writes = _SwitchableWrites(app.progress);
      await _launch(tester, app, progress: writes);
      await reveal(tester, find.byTooltip('Complete No Junk Food'));

      await _tapNow(tester, find.byTooltip('Complete No Junk Food'));
      await _until(tester, () => _chip('no_junk_food').evaluate().isNotEmpty);
      await tester.pump(const Duration(milliseconds: 100));

      writes.failing = true;
      await _tapNow(tester, find.byTooltip('Undo No Junk Food'));
      await _until(
        tester,
        () => find
            .text("Couldn't save or load your progress. Please try again.")
            .evaluate()
            .isNotEmpty,
      );
      // Still rising after the failure was shown.
      await tester.pump(_frame);
      expect(_chip('no_junk_food'), findsOneWidget);
      await tester.pumpAndSettle();
      expect((await _progress(app, 'no_junk_food')).completed, isTrue);
      expect(await _xp(app), 15);
      expect(find.byTooltip('Undo No Junk Food'), findsOneWidget);
      await _close(tester);
    });

    test('the notifier reads grants and revocations from the ledger only', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      final notifier = container.read(xpGainProvider.notifier);
      XpAward award(String id) => XpAward(
        sourceKey: 'habit:$id',
        reason: XpReason.habitCompleted,
        amount: 15,
        date: _day1,
        awardedAt: DateTime(2028, 1, 5, 9),
        habitId: id,
      );
      XpLedgerEntry entry(String? id, XpReason reason) => XpLedgerEntry(
        sourceKey: 'k:$id:$reason',
        reason: reason,
        amount: 15,
        habitId: id,
      );

      // Nothing for habits, nothing recorded.
      notifier.settled(const LedgerChange());
      notifier.settled(
        LedgerChange(revoked: [entry(null, XpReason.perfectDay)]),
      );
      expect(container.read(xpGainProvider), isNull);

      notifier.settled(LedgerChange(granted: [award('a')]));
      var gain = container.read(xpGainProvider)!;
      expect(gain.serial, 1);
      expect(gain.amounts, {'a': 15});
      expect(gain.revoked, isEmpty);

      notifier.settled(
        LedgerChange(revoked: [entry('a', XpReason.habitCompleted)]),
      );
      gain = container.read(xpGainProvider)!;
      expect(gain.serial, 2);
      expect(gain.amounts, isEmpty);
      expect(gain.revoked, {'a'});

      // A grant for a habit wins over a revocation of it in one change.
      notifier.settled(
        LedgerChange(
          granted: [award('b')],
          revoked: [
            entry('b', XpReason.habitCompleted),
            entry('c', XpReason.habitCompleted),
          ],
        ),
      );
      gain = container.read(xpGainProvider)!;
      expect(gain.amounts, {'b': 15});
      expect(gain.revoked, {'c'});
    });
  });

  group('F2: reduced motion turned on mid-effect', () {
    testWidgets("Today's reveal: the content is in full at once and its "
        'ticker stops; turning motion back on replays nothing', (tester) async {
      _phone(tester);
      final app = _newApp();
      await startRolling(app, _day1);
      await tester.pumpWidget(reviewApp(app.db, app.clock, AppRoutes.today));
      await _until(tester, () => find.byType(TodayHero).evaluate().isNotEmpty);
      await tester.pump(const Duration(milliseconds: 80));
      final habits = find.text("Today's habits");
      expect(_revealOpacity(tester, find.byType(TodayHero)), lessThan(1));
      expect(_revealOpacity(tester, habits), lessThan(1));

      _setReducedMotion(tester, true);
      await tester.pump();
      expect(_revealOpacity(tester, find.byType(TodayHero)), 1);
      expect(_revealOpacity(tester, habits), 1);
      final heroAt = tester.getTopLeft(find.byType(TodayHero));
      await tester.pump(const Duration(milliseconds: 200));
      expect(
        tester.getTopLeft(find.byType(TodayHero)),
        heroAt,
        reason: 'still',
      );
      expect(tester.binding.transientCallbackCount, 0, reason: 'no ticker');

      _setReducedMotion(tester, false);
      await tester.pump();
      expect(_revealOpacity(tester, find.byType(TodayHero)), 1);
      expect(tester.binding.transientCallbackCount, 0, reason: 'no replay');
      await _close(tester);
    });

    testWidgets('a completion: the check, wash and badge show their saved '
        'state at once, the "+XP" chip and pulse stop; no replay later', (
      tester,
    ) async {
      _phone(tester);
      final app = _newApp();
      await startRolling(app, _day1);
      await _launch(tester, app);

      // Water's + : the pulse and the badge fill are under way.
      await reveal(tester, find.byTooltip('Add to Water Intake'));
      await _tapNow(tester, find.byTooltip('Add to Water Intake'));
      await _until(
        tester,
        () => find.text('1 / 8 glasses').evaluate().isNotEmpty,
      );
      await tester.pump(const Duration(milliseconds: 60));
      expect(_pulse(tester, 'water'), greaterThan(1));
      expect(_badgeFill(tester, 'water'), lessThan(1 / 8));

      _setReducedMotion(tester, true);
      await tester.pump();
      expect(_pulse(tester, 'water'), 1, reason: 'normal scale at once');
      expect(_pulseAnimating(tester, 'water'), isFalse);
      expect(_badgeFill(tester, 'water'), closeTo(1 / 8, 1e-9));
      await tester.pump(_frame);
      expect(_badgeFill(tester, 'water'), closeTo(1 / 8, 1e-9));
      _setReducedMotion(tester, false);
      await tester.pumpAndSettle();

      // No Junk Food's completion: the check draws, the card washes and
      // the chip rises.
      await reveal(tester, find.byTooltip('Complete No Junk Food'));
      final glass = _cardColor(tester, 'no_junk_food');
      await _tapNow(tester, find.byTooltip('Complete No Junk Food'));
      await _until(tester, () => _chip('no_junk_food').evaluate().isNotEmpty);
      await tester.pump(const Duration(milliseconds: 32));
      expect(_check(tester, 'no_junk_food'), inExclusiveRange(0, 1));
      final washing = _cardColor(tester, 'no_junk_food');

      _setReducedMotion(tester, true);
      await tester.pump();
      expect(_check(tester, 'no_junk_food'), 1, reason: 'saved: done');
      expect(_checkAnimating(tester, 'no_junk_food'), isFalse);
      expect(_anyChip(), findsNothing, reason: 'the chip is gone');
      final washed = _cardColor(tester, 'no_junk_food');
      expect(washed, isNot(glass));
      expect(washed, isNot(washing), reason: 'the wash is at its end');
      await _expectNoTickerAfterInk(tester);
      expect(_cardColor(tester, 'no_junk_food'), washed);
      expect((await _progress(app, 'no_junk_food')).completed, isTrue);

      // Motion back on: nothing replays.
      _setReducedMotion(tester, false);
      for (var i = 0; i < 30; i++) {
        await tester.pump(_frame);
        expect(_anyChip(), findsNothing);
        expect(_check(tester, 'no_junk_food'), 1);
        expect(_pulse(tester, 'water'), 1);
      }
      expect(tester.binding.transientCallbackCount, 0);

      // Undo mid-draw under reduced motion: at once, to the saved state.
      _setReducedMotion(tester, true);
      await tester.pump();
      await _tapNow(tester, find.byTooltip('Undo No Junk Food'));
      await _until(tester, () => _check(tester, 'no_junk_food') == 0);
      expect((await _progress(app, 'no_junk_food')).completed, isFalse);
      await tester.pumpAndSettle();
      await _close(tester);
    });

    testWidgets("a celebration's burst disappears at once and never comes "
        'back', (tester) async {
      _phone(tester);
      final app = _newApp();
      await startRolling(app, _day1);
      for (final id in ['water', 'workout', 'learning']) {
        await completeHabitFor(app, id);
      }
      await _launch(tester, app);
      await reveal(tester, find.byTooltip('Complete No Junk Food'));
      await _tapNow(tester, find.byTooltip('Complete No Junk Food'));
      await _until(
        tester,
        () => find.byType(CelebrationBurst).evaluate().isNotEmpty,
      );
      await tester.pump(const Duration(milliseconds: 100));
      CelebrationBurstState burst() =>
          tester.state<CelebrationBurstState>(find.byType(CelebrationBurst));
      expect(burst().playing, isTrue);

      _setReducedMotion(tester, true);
      await tester.pump();
      expect(burst().playing, isFalse);
      await _expectNoTickerAfterInk(tester);
      expect(
        find.descendant(
          of: find.byType(CelebrationCard),
          matching: find.text('PERFECT DAY'),
        ),
        findsOneWidget,
        reason: 'the card itself stays',
      );
      _setReducedMotion(tester, false);
      for (var i = 0; i < 20; i++) {
        await tester.pump(_frame);
        expect(burst().playing, isFalse, reason: 'not replayed');
      }
      await tester.pumpAndSettle();
      await clearCelebrations(tester);
      await _close(tester);
    });

    testWidgets('Journey shows the selected view in full at once', (
      tester,
    ) async {
      _phone(tester);
      final app = _newApp();
      await startRolling(app, _day1);
      await _launch(tester, app, route: AppRoutes.journey);
      // The first showing builds the calendar without a fade; it fades in
      // when it is chosen again.
      await tester.tap(find.text('Calendar'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Path'));
      await tester.pumpAndSettle();

      await _tapNow(tester, find.text('Calendar'));
      await tester.pump(const Duration(milliseconds: 60));
      double calendar() => tester
          .widget<FadeTransition>(
            find
                .ancestor(
                  of: find.byType(ArcCalendarView),
                  matching: find.byType(FadeTransition),
                )
                .first,
          )
          .opacity
          .value;
      expect(calendar(), lessThan(1));

      _setReducedMotion(tester, true);
      await tester.pump();
      expect(calendar(), 1);
      await tester.pump(_frame);
      expect(calendar(), 1);
      _setReducedMotion(tester, false);
      await tester.pump();
      expect(calendar(), 1, reason: 'no replay');
      await _close(tester);
    });
    testWidgets('press feedback is at its normal size at once, held or '
        'springing back', (tester) async {
      _phone(tester);
      final app = _newApp();
      await startRolling(app, _day1);
      await _launch(tester, app);
      final target = find.byTooltip('Complete No Junk Food');
      await reveal(tester, target);

      // Held: settled under the finger.
      var press = await tester.startGesture(tester.getCenter(target));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 150));
      expect(_pressScale(tester, target), lessThan(1));
      _setReducedMotion(tester, true);
      await tester.pump();
      expect(_pressScale(tester, target), 1, reason: 'normal at once');
      await tester.pump(_frame);
      expect(_pressScale(tester, target), 1);
      await press.cancel();
      await tester.pump();
      expect(_pressScale(tester, target), 1);
      _setReducedMotion(tester, false);
      await tester.pumpAndSettle();
      expect(_pressScale(tester, target), 1, reason: 'nothing replays');

      // Released: springing back when reduced motion turns on.
      press = await tester.startGesture(tester.getCenter(target));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 150));
      expect(_pressScale(tester, target), lessThan(1));
      await press.cancel();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 30));
      final springing = _pressScale(tester, target);
      expect(springing, inExclusiveRange(0.97, 1));
      _setReducedMotion(tester, true);
      await tester.pump();
      expect(_pressScale(tester, target), 1, reason: 'normal at once');
      // Nothing was saved by a cancelled press.
      expect((await _progress(app, 'no_junk_food')).completed, isFalse);
      await _expectNoTickerAfterInk(tester);
      await _close(tester);
    });
  });

  group('F3: layout corrections', () {
    /// Every word of [finder]'s text is on one line, unless [allowWide]
    /// and the word is wider than the whole line it was given (the test
    /// font's square glyphs are far wider than Roboto's at 2×).
    void expectWordsUnbroken(
      WidgetTester tester,
      Finder finder,
      String why, {
      bool allowWide = false,
    }) {
      final paragraph = tester.renderObject<RenderParagraph>(finder);
      final text = paragraph.text.toPlainText();
      for (final match in RegExp(r'\S+').allMatches(text)) {
        if (allowWide) {
          final word = TextPainter(
            text: TextSpan(text: match[0], style: paragraph.text.style),
            textDirection: TextDirection.ltr,
            textScaler: paragraph.textScaler,
          )..layout();
          final wide = word.width > paragraph.constraints.maxWidth;
          word.dispose();
          if (wide) continue;
        }
        final boxes = paragraph.getBoxesForSelection(
          TextSelection(baseOffset: match.start, extentOffset: match.end),
        );
        final tops = {for (final b in boxes) b.top.round()};
        expect(tops, hasLength(1), reason: '"${match[0]}" in $why');
      }
    }

    for (final (text, bold) in [(1.0, false), (2.0, false), (2.0, true)]) {
      final layout = '$text×${bold ? ', bold text' : ''}';
      testWidgets('Habit Setup at 360 dp, $layout: every habit name wraps '
          'only between words; handles, switches, menus and targets '
          'unchanged', (tester) async {
        _phone(tester, text: text, bold: bold);
        final handle = tester.ensureSemantics();
        final app = _newApp();
        at(app, _day1);
        await app.winterArc.beginSetup();
        // Two custom habits, a long multi-word name and a long single word,
        // then templates up to the 12-habit limit, so the longest names are
        // all in the list.
        for (final title in [
          'Evening mobility and breathing routine',
          'Visualisation',
        ]) {
          await app.winterArc.addCustomHabit(
            HabitDraft(
              title: title,
              type: HabitType.count,
              iconKey: 'star',
              target: 12,
              minimumTarget: 6,
              unit: 'repetitions',
            ),
          );
        }
        final config = await app.winterArc.setupHabits();
        final present = {for (final h in config) h.id};
        for (final template in HabitTemplateCatalog.all) {
          if (present.contains(template.id)) continue;
          if (present.length >= 12) break;
          await app.winterArc.addTemplateHabit(template.id);
          present.add(template.id);
        }
        await _launch(tester, app, route: AppRoutes.habitSetup);

        final habits = await app.winterArc.setupHabits();
        expect(
          habits.map((h) => h.title),
          containsAll([
            'Meditation',
            'Evening mobility and breathing routine',
            'Visualisation',
          ]),
        );
        for (final habit in habits) {
          final tile = find.byWidgetPredicate(
            (w) => w is HabitToggleTile && w.habit.id == habit.id,
          );
          await showIn(tester, tile);
          // The setting reaches the tile. (The test font's bold glyphs are as
          // wide as its regular ones, so the bold widths themselves are
          // checked on the emulator, § 28.4.)
          expect(MediaQuery.boldTextOf(tester.element(tile)), bold);
          final title = find.descendant(
            of: tile,
            matching: find.text(habit.title),
          );
          expectWordsUnbroken(
            tester,
            title,
            '${habit.title} at $layout',
            allowWide: text > 1,
          );
          // The name never gets less than its widest word, or the whole
          // card body when that is narrower.
          final paragraph = tester.renderObject<RenderParagraph>(title);
          final body = tester.getSize(
            find
                .ancestor(of: title, matching: find.byType(LayoutBuilder))
                .first,
          );
          final needed = HabitToggleTile.widestWordWidth(
            habit.title,
            paragraph.text.style,
            paragraph.textScaler,
            TextDirection.ltr,
          );
          expect(
            paragraph.constraints.maxWidth,
            greaterThanOrEqualTo(math.min(needed, body.width) - 1),
            reason: '${habit.title} at $layout',
          );
          // Its controls are still all there, at full size.
          final handleBox = tester.getSize(
            find
                .descendant(
                  of: find.descendant(
                    of: tile,
                    matching: find.bySemanticsLabel(RegExp('^Reorder')),
                  ),
                  matching: find.byType(SizedBox),
                )
                .first,
          );
          expect(handleBox.width, greaterThanOrEqualTo(48));
          // Move up / Move down are still offered to screen readers on the
          // card, whichever arrangement it has (none past either end).
          final index = habits.indexOf(habit);
          expect(
            tester.getSemantics(
              find
                  .descendant(
                    of: tile,
                    matching: find.bySemanticsLabel(
                      RegExp('^${RegExp.escape(habit.title)}, '),
                    ),
                  )
                  .first,
            ),
            isSemantics(
              customActions: [
                if (index > 0) const CustomSemanticsAction(label: 'Move up'),
                if (index < habits.length - 1)
                  const CustomSemanticsAction(label: 'Move down'),
              ],
            ),
            reason: '${habit.title} at $layout',
          );
          expect(
            find.descendant(of: tile, matching: find.byType(Switch)),
            findsOneWidget,
          );
          expect(
            find.descendant(
              of: tile,
              matching: find.byTooltip('Options for ${habit.title}'),
            ),
            findsOneWidget,
          );
        }

        // Meditation's tile still switches and opens its menu.
        final meditation = find.byWidgetPredicate(
          (w) => w is HabitToggleTile && w.habit.title == 'Meditation',
        );
        await showIn(tester, meditation);
        final wasOn = tester.widget<HabitToggleTile>(meditation).habit.enabled;
        await tester.tap(
          find.descendant(of: meditation, matching: find.byType(Switch)),
        );
        await tester.pumpAndSettle();
        expect(
          tester.widget<HabitToggleTile>(meditation).habit.enabled,
          !wasOn,
        );
        await tapShown(tester, find.byTooltip('Options for Meditation'));
        expect(find.text('Move up'), findsOneWidget);
        expect(find.text('Remove'), findsOneWidget);
        await tester.tapAt(const Offset(4, 4));
        await tester.pumpAndSettle();

        await expectA11yGuidelines(tester, reason: 'Habit Setup at $layout');
        handle.dispose();
        await _close(tester);
      });
    }

    testWidgets('the one-row arrangement reserves exactly the menu and '
        "switch's width", (tester) async {
      _phone(tester);
      final app = _newApp();
      at(app, _day1);
      await app.winterArc.beginSetup();
      await _launch(tester, app, route: AppRoutes.habitSetup);
      // Workout fits on one row at 360 dp, so its controls sit beside it.
      final tile = find.byWidgetPredicate(
        (w) => w is HabitToggleTile && w.habit.id == 'workout',
      );
      await showIn(tester, tile);
      final menu = tester.getRect(
        find.descendant(
          of: tile,
          matching: find.byType(PopupMenuButton<VoidCallback>),
        ),
      );
      final toggle = tester.getRect(
        find
            .ancestor(
              of: find.descendant(of: tile, matching: find.byType(Switch)),
              matching: find.byType(Semantics),
            )
            .first,
      );
      expect(menu.top, closeTo(toggle.top, 12), reason: 'one row');
      expect(menu.width + toggle.width, HabitToggleTile.rowControlsWidth);
      await _close(tester);
    });

    testWidgets('Meditation gets one row only where its name fits: on a '
        'wide screen it keeps the one-row arrangement', (tester) async {
      tester.view
        ..physicalSize = const Size(2400, 1800)
        ..devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      final app = _newApp();
      at(app, _day1);
      await app.winterArc.beginSetup();
      await _launch(tester, app, route: AppRoutes.habitSetup);
      final tile = find.byWidgetPredicate(
        (w) => w is HabitToggleTile && w.habit.title == 'Meditation',
      );
      await showIn(tester, tile);
      final name = tester.getRect(
        find.descendant(of: tile, matching: find.text('Meditation')),
      );
      final toggle = tester.getRect(
        find.descendant(of: tile, matching: find.byType(Switch)),
      );
      expect(toggle.left, greaterThan(name.right), reason: 'beside the name');
      expect(toggle.top, lessThan(name.bottom + 24));
      await _close(tester);
    });

    for (final (label, text, bold, landscape) in [
      ('360 dp and 2× text', 2.0, false, false),
      ('360 dp, 2× and bold text', 2.0, true, false),
      ('landscape (800 × 360 dp), 1×', 1.0, false, true),
      ('landscape (800 × 360 dp), 2× and bold text', 2.0, true, true),
    ]) {
      testWidgets('Journey at $label: every chapter heading, '
          'title and status is in full, wrapped between words, inside a card '
          'its row fits', (tester) async {
        _phone(tester, text: text, bold: bold, landscape: landscape);
        // The Base Camp row below Chapter 1 (v1.3, a fixed 112 dp) overflows
        // in the test font's square glyphs at 2×; it is checked on the
        // emulator instead. Every other error still fails the test.
        final errors = <FlutterErrorDetails>[];
        final onError = FlutterError.onError;
        final app = _newApp();
        await startRolling(app, _day1);
        await _launch(tester, app, route: AppRoutes.journey);

        final path = find.byType(JourneyPath);
        // The setting reaches the path (bold widths: emulator, § 28.4).
        expect(MediaQuery.boldTextOf(tester.element(path)), bold);
        final scrollable = find.descendant(
          of: path,
          matching: find.byType(Scrollable),
        );
        for (var n = 1; n <= 6; n++) {
          // The path is a lazy list: scroll each chapter's card into view.
          final card = find.bySemanticsLabel(RegExp('^Chapter $n, '));
          // Built rows in the list's cache region count as offstage; they are
          // found too (a short landscape path can step over a card), then
          // scrolled into view.
          final heading = find.textContaining(
            RegExp('^CHAPTER $n · DAYS'),
            skipOffstage: false,
          );
          final ensureSemantics = tester.ensureSemantics();
          // Only while scrolling (the rows build then): an expect must never
          // run with the handler replaced.
          FlutterError.onError = errors.add;
          try {
            // Up or down the trail, whichever way the card is.
            for (final step in [200.0, -200.0]) {
              if (heading.evaluate().isNotEmpty) break;
              for (var i = 0; i < 80 && heading.evaluate().isEmpty; i++) {
                await tester.drag(scrollable, Offset(0, step));
                await tester.pump();
              }
            }
            await tester.ensureVisible(heading);
            await tester.pumpAndSettle();
          } finally {
            FlutterError.onError = onError;
          }
          final paragraph = tester.renderObject<RenderParagraph>(heading);
          expect(paragraph.didExceedMaxLines, isFalse, reason: 'chapter $n');
          expect(
            paragraph.text.toPlainText().replaceAll('⁠', ''),
            matches(RegExp(r'^CHAPTER \d · DAYS \d+–\d+$')),
          );
          if (!landscape) {
            expect(
              _lines(paragraph),
              greaterThan(1),
              reason: 'chapter $n wraps at 2× rather than being cut short',
            );
          }
          expectWordsUnbroken(tester, heading, 'chapter $n');
          // The whole card, heading, title and status, inside its row.
          final cardRect = tester.getRect(card);
          final row = find
              .ancestor(of: heading, matching: find.byType(Stack))
              .first;
          final rowRect = tester.getRect(row);
          expect(cardRect.top, greaterThanOrEqualTo(rowRect.top), reason: '$n');
          expect(
            cardRect.bottom,
            lessThanOrEqualTo(rowRect.bottom),
            reason: '$n',
          );
          // The title and the status too: in full, inside the card.
          final lines = find.descendant(
            of: find.ancestor(of: heading, matching: find.byType(Column)).first,
            matching: find.byType(RichText),
          );
          expect(lines, findsNWidgets(3));
          for (final line in lines.evaluate()) {
            final paragraph = line.renderObject! as RenderParagraph;
            final what = '${paragraph.text.toPlainText()} (chapter $n)';
            expect(paragraph.didExceedMaxLines, isFalse, reason: what);
            expect(paragraph.maxLines, isNull, reason: what);
            final r = tester.getRect(find.byWidget(line.widget));
            expect(r.bottom, lessThanOrEqualTo(cardRect.bottom), reason: what);
          }
          ensureSemantics.dispose();
        }
        expect([
          for (final e in errors)
            if (!e.toString().contains('_TrailheadRow')) e.toString(),
        ], isEmpty);
        await _close(tester);
      });
    }

    testWidgets('at 1× the chapter rows keep their v1.3 height where the '
        'heading fits on one line', (tester) async {
      // 600 dp wide: the test font's heading fits on one line there, as
      // Roboto's does on a 360 dp phone (emulator evidence).
      tester.view
        ..physicalSize = const Size(1800, 2400)
        ..devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      final app = _newApp();
      await startRolling(app, _day1);
      await _launch(tester, app, route: AppRoutes.journey);
      final heading = find.textContaining(RegExp('^CHAPTER 1 · DAYS'));
      await tester.scrollUntilVisible(
        heading,
        -200,
        scrollable: find.descendant(
          of: find.byType(JourneyPath),
          matching: find.byType(Scrollable),
        ),
      );
      await tester.pumpAndSettle();
      expect(_lines(tester.renderObject<RenderParagraph>(heading)), 1);
      final row = find
          .ancestor(of: heading, matching: find.byType(Stack))
          .first;
      expect(tester.getSize(row).height, 104);
      await _close(tester);
    });
  });
}

/// Completes [id] through the real tracking service, before the screen.
Future<void> completeHabitFor(TestApp app, String id) async {
  final date = (await app.tracking.today()).date;
  while (!(await _progress(app, id)).completed) {
    final entry = (await app.tracking.today()).entries.firstWhere(
      (e) => e.habit.id == id,
    );
    await app.tracking.perform(
      habitId: id,
      action: entry.habit.type.isNumeric
          ? HabitAction.increment
          : HabitAction.complete,
      date: date,
    );
  }
}

/// Progress writes that succeed until [failing] is set, then fail as a
/// full disk would. Reads always work.
final class _SwitchableWrites implements ProgressRepository {
  _SwitchableWrites(this._inner);

  final ProgressRepository _inner;
  bool failing = false;

  @override
  Future<List<DailyHabitProgress>> progressOn(int sessionId, LocalDate date) =>
      _inner.progressOn(sessionId, date);

  @override
  Future<DateTime?> progressUpdatedAt(
    int sessionId,
    String habitId,
    LocalDate date,
  ) => _inner.progressUpdatedAt(sessionId, habitId, date);

  @override
  Future<int> totalXp(int sessionId) => _inner.totalXp(sessionId);

  @override
  Future<ArcRecords> loadArc(int sessionId) => _inner.loadArc(sessionId);

  @override
  Future<DayCommit<T>> commitDay<T>({
    required int sessionId,
    required LocalDate date,
    required DayCommitBuilder<T> build,
    DayCommitGuard? guard,
    CommitStage? stage,
  }) async {
    if (failing) throw const PersistenceFailure('disk I/O error (simulated)');
    return _inner.commitDay(
      sessionId: sessionId,
      date: date,
      build: build,
      guard: guard,
      stage: stage,
    );
  }
}
