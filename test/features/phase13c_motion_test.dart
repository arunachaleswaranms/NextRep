import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nextrep/app/router/app_router.dart';
import 'package:nextrep/app/theme/winter_page_transitions.dart';
import 'package:nextrep/app/theme/winter_theme.dart';
import 'package:nextrep/app/theme/winter_tokens.dart';
import 'package:nextrep/core/errors/app_failure.dart';
import 'package:nextrep/core/time/local_date.dart';
import 'package:nextrep/domain/habit/habit_template_catalog.dart';
import 'package:nextrep/domain/journey/journey_day.dart';
import 'package:nextrep/domain/progress/arc_history.dart';
import 'package:nextrep/domain/progress/daily_habit_progress.dart';
import 'package:nextrep/domain/progress/habit_progress_rules.dart';
import 'package:nextrep/domain/progress/commit_stage.dart';
import 'package:nextrep/domain/progress/progress_repository.dart';
import 'package:nextrep/features/celebration/celebration_burst.dart';
import 'package:nextrep/features/celebration/celebration_cards.dart';
import 'package:nextrep/features/journey/widgets/arc_calendar_view.dart';
import 'package:nextrep/features/journey/widgets/journey_day_style.dart';
import 'package:nextrep/features/journey/widgets/journey_path.dart';
import 'package:nextrep/features/review/weekly_review_screen.dart';
import 'package:nextrep/features/today/widgets/this_week_line.dart';
import 'package:nextrep/features/today/widgets/today_entrance.dart';
import 'package:nextrep/features/today/widgets/today_hero.dart';
import 'package:nextrep/features/today/xp_gain.dart';
import 'package:nextrep/shared/widgets/drawn_check.dart';
import 'package:nextrep/shared/widgets/habit_icon.dart';
import 'package:nextrep/shared/widgets/press_feedback.dart';
import 'package:nextrep/shared/widgets/value_pulse.dart';

import '../support/arcs.dart';
import '../support/fakes.dart';
import '../support/pause_support.dart';
import '../support/review_app.dart';
import '../support/review_db.dart';
import '../support/ui.dart';

/// Phase 13C motion addendum (M1–M7): the shared motion tokens, habit
/// completion feedback, rewards only for real events, no replayed
/// celebration, reduced motion, correctness while animations run and
/// nothing left running. Over the real router, services and Drift; all data
/// synthetic. Owner sign-off (M10) and device evidence (M8, M9) are in
/// docs/PHASE_13C.md § 27.

final _day1 = LocalDate(2028, 1, 5);
LocalDate _d(int n) => _day1.addDays(n - 1);

void _phone(WidgetTester tester) {
  tester.view
    ..physicalSize = const Size(1080, 2400)
    ..devicePixelRatio = 3;
  addTearDown(tester.view.reset);
}

void _reducedMotion(WidgetTester tester) {
  tester.platformDispatcher.accessibilityFeaturesTestValue =
      const FakeAccessibilityFeatures(disableAnimations: true);
  addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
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

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

/// Pumps 16 ms frames until [done] holds (the save, re-read and rebuild
/// take a few frames), failing after a second.
Future<void> _until(WidgetTester tester, bool Function() done) async {
  for (var i = 0; i < 60; i++) {
    if (done()) return;
    await tester.pump(const Duration(milliseconds: 16));
  }
  fail('condition not reached within a second');
}

/// The app goes to the background and comes back (Today re-reads).
Future<void> _resume(WidgetTester tester) async {
  for (final state in [
    AppLifecycleState.inactive,
    AppLifecycleState.hidden,
    AppLifecycleState.paused,
    AppLifecycleState.hidden,
    AppLifecycleState.inactive,
    AppLifecycleState.resumed,
  ]) {
    tester.binding.handleAppLifecycleStateChanged(state);
  }
}

/// Unmounts the app, as a process ending would, before another launch.
Future<void> _unmount(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 5));
}

Finder _tile(String id) => find.byKey(ValueKey(id));

/// A habit card's "+N XP" rise, wherever it is on screen.
Finder _xpRise() => find.descendant(
  of: find.byType(XpGainFloat),
  matching: find.textContaining(RegExp(r'^\+\d+ XP$')),
);

double _check(WidgetTester tester, String id) => tester
    .state<DrawnCheckState>(
      find.descendant(of: _tile(id), matching: find.byType(DrawnCheck)),
    )
    .progress;

/// The colour of the habit card's glass.
Color _cardColor(WidgetTester tester, String id) => tester
    .widget<Material>(
      find.descendant(of: _tile(id), matching: find.byType(Material)).first,
    )
    .color!;

/// The badge fill shown now for [id], or null when it draws none.
double? _badgeFill(WidgetTester tester, String id) {
  final builders = find.descendant(
    of: find.descendant(of: _tile(id), matching: find.byType(HabitIcon)),
    matching: find.byType(FractionallySizedBox),
  );
  if (builders.evaluate().isEmpty) return null;
  return tester.widget<FractionallySizedBox>(builders).heightFactor;
}

/// The opacity of the part of Today's reveal around [child].
double _revealOpacity(WidgetTester tester, Finder child) {
  final reveal = find.ancestor(
    of: child,
    matching: find.byType(EntranceReveal),
  );
  return tester
      .widget<FadeTransition>(
        find
            .descendant(of: reveal.first, matching: find.byType(FadeTransition))
            .first,
      )
      .opacity
      .value;
}

Future<int> _waterValue(TestApp app) async => (await app.tracking.today())
    .entries
    .firstWhere((e) => e.habit.id == 'water')
    .progress
    .currentValue;

Future<bool> _completed(TestApp app, String id) async =>
    (await app.tracking.today()).entries
        .firstWhere((e) => e.habit.id == id)
        .progress
        .completed;

/// Day 1 with every default habit but No Junk Food already complete, so
/// one tap makes a Perfect Day.
Future<void> _oneTapFromPerfect(TestApp app) async {
  await startRolling(app, _day1);
  for (final id in ['water', 'workout', 'learning']) {
    await completeHabit(app, id);
  }
}

/// The source of every Dart file under [dirs], comment lines removed.
Map<String, String> _sources(List<String> dirs) => {
  for (final dir in dirs)
    for (final file in Directory(
      dir,
    ).listSync(recursive: true).whereType<File>())
      if (file.path.endsWith('.dart'))
        file.path: file
            .readAsLinesSync()
            .where((l) => !l.trimLeft().startsWith('//'))
            .join('\n'),
};

const _ui = ['lib/features', 'lib/shared', 'lib/app/theme'];

void main() {
  group('M1: one shared motion system', () {
    test('the new tokens follow the motion guidance', () {
      bool within(Duration d, int lo, int hi) =>
          d.inMilliseconds >= lo && d.inMilliseconds <= hi;
      expect(within(WinterDurations.press, 80, 120), isTrue);
      expect(within(WinterDurations.micro, 100, 250), isTrue);
      expect(within(WinterDurations.progress, 250, 450), isTrue);
      expect(within(WinterDurations.entrance, 300, 500), isTrue);
      expect(within(WinterDurations.celebration, 600, 1200), isTrue);
      expect(within(WinterDurations.reward, 600, 1200), isTrue);
    });

    testWidgets('WinterMotion zeroes every duration and stops decorative '
        'motion when the platform asks', (tester) async {
      late WinterMotion normal;
      late WinterMotion reduced;
      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(),
          child: Builder(
            builder: (context) {
              normal = context.motion;
              return MediaQuery(
                data: const MediaQueryData(disableAnimations: true),
                child: Builder(
                  builder: (context) {
                    reduced = context.motion;
                    return const SizedBox();
                  },
                ),
              );
            },
          ),
        ),
      );
      expect(normal.decorative, isTrue);
      expect(normal.press, WinterDurations.press);
      expect(normal.reward, WinterDurations.reward);
      expect(reduced.decorative, isFalse);
      expect(reduced.ambient, isFalse);
      for (final d in [
        reduced.press,
        reduced.micro,
        reduced.standard,
        reduced.progress,
        reduced.celebration,
        reduced.reward,
      ]) {
        expect(d, Duration.zero);
      }
    });

    test('screens take their curves and durations from the tokens', () {
      final curves = <String>[];
      final durations = <String>[];
      // Not animations: how long a snack bar is offered.
      const snackBars = {
        'lib/features/journal/journal_screen.dart',
        'lib/features/today/today_screen.dart',
      };
      final duration = RegExp(r'duration:\s*([^,)\n]+)');
      _sources(_ui).forEach((path, source) {
        if (path.endsWith('winter_tokens.dart')) return;
        for (final m in RegExp(r'(?<!Winter)Curves\.\w+').allMatches(source)) {
          curves.add('$path: ${m[0]}');
        }
        for (final m in duration.allMatches(source)) {
          final value = m[1]!.trim();
          final tokened =
              value.contains('motion.') ||
              value.contains('WinterDurations.') ||
              value.contains('TodayEntrance._total') ||
              value == 'duration';
          if (!tokened && !snackBars.contains(path)) {
            durations.add('$path: $value');
          }
        }
      });
      expect(curves, isEmpty);
      expect(durations, isEmpty);
    });

    test('every platform keeps its default page transition', () {
      final theme = buildWinterTheme();
      for (final platform in TargetPlatform.values) {
        final ours = theme.pageTransitionsTheme.builders[platform];
        final standard = const PageTransitionsTheme().builders[platform];
        expect(ours, isA<WinterPageTransitionsBuilder>());
        if (standard == null) continue;
        expect(ours!.transitionDuration, standard.transitionDuration);
        expect(
          ours.reverseTransitionDuration,
          standard.reverseTransitionDuration,
        );
        expect(
          ours.delegatedTransition == null,
          standard.delegatedTransition == null,
        );
      }
    });
  });

  group('M2: completion feedback, tracking unchanged', () {
    testWidgets('a saved completion draws the check and washes the card; '
        'Undo clears both and stores the revert', (tester) async {
      _phone(tester);
      final app = _newApp();
      await startRolling(app, _day1);
      await _launch(tester, app);
      await reveal(tester, find.byTooltip('Complete No Junk Food'));
      final glass = _cardColor(tester, 'no_junk_food');
      expect(_check(tester, 'no_junk_food'), 0);

      await tester.tap(find.byTooltip('Complete No Junk Food'));
      await _until(tester, () => _check(tester, 'no_junk_food') > 0);
      // Drawing, not snapped: the save came first, then the check.
      expect(_check(tester, 'no_junk_food'), lessThan(1));
      expect(await _completed(app, 'no_junk_food'), isTrue);
      await tester.pumpAndSettle();
      expect(_check(tester, 'no_junk_food'), 1);
      expect(_cardColor(tester, 'no_junk_food'), isNot(glass));

      await _tap(tester, find.byTooltip('Undo No Junk Food'));
      expect(await _completed(app, 'no_junk_food'), isFalse);
      expect(_check(tester, 'no_junk_food'), 0);
      expect(_cardColor(tester, 'no_junk_food'), glass);
      await _close(tester);
    });

    testWidgets('+ updates the line in place with a swell and fills the '
        'badge; − dips it; the stored value is as without motion', (
      tester,
    ) async {
      _phone(tester);
      final app = _newApp();
      await startRolling(app, _day1);
      await _launch(tester, app);
      await reveal(tester, find.byTooltip('Add to Water Intake'));
      expect(_badgeFill(tester, 'water'), 0);
      double pulse() => tester
          .state<ValuePulseState>(
            find.descendant(
              of: _tile('water'),
              matching: find.byType(ValuePulse),
            ),
          )
          .scale;

      await tester.tap(find.byTooltip('Add to Water Intake'));
      await _until(
        tester,
        () => find.text('1 / 8 glasses').evaluate().isNotEmpty,
      );
      // In place (Phase 10B): the new line at once, the old one gone.
      expect(find.text('0 / 8 glasses'), findsNothing);
      await tester.pump(const Duration(milliseconds: 100));
      expect(pulse(), greaterThan(1), reason: 'a rise swells');
      final fill = _badgeFill(tester, 'water')!;
      expect(fill, inExclusiveRange(0, 1 / 8), reason: 'filling');
      await tester.pumpAndSettle();
      expect(pulse(), 1);
      expect(_badgeFill(tester, 'water'), closeTo(1 / 8, 1e-9));
      expect(await _waterValue(app), 1);

      await tester.tap(find.byTooltip('Decrease Water Intake'));
      await _until(
        tester,
        () => find.text('0 / 8 glasses').evaluate().isNotEmpty,
      );
      expect(find.text('1 / 8 glasses'), findsNothing);
      await tester.pump(const Duration(milliseconds: 100));
      expect(pulse(), lessThan(1), reason: 'a fall dips');
      await tester.pumpAndSettle();
      expect(_badgeFill(tester, 'water'), 0);
      expect(await _waterValue(app), 0);
      await _close(tester);
    });

    testWidgets('a completed card keeps every text colour readable on its '
        'wash (4.5:1 or more)', (tester) async {
      double luminance(Color c) => c.computeLuminance();
      double contrast(Color a, Color b) {
        final x = luminance(a);
        final y = luminance(b);
        return (x > y ? x + 0.05 : y + 0.05) / (x > y ? y + 0.05 : x + 0.05);
      }

      for (final palette in [WinterColors.night, WinterColors.highContrast]) {
        final accents = [
          palette.recovery,
          palette.accentSecondary,
          for (final t in HabitTemplateCatalog.all)
            WinterHabitAccents.of(t.iconKey),
        ];
        for (final accent in accents) {
          // The glass over the darkest and the lightest of the background.
          for (final under in [palette.background, palette.backgroundTop]) {
            final glass = Color.alphaBlend(palette.glass, under);
            final washed = Color.alphaBlend(
              accent.withValues(alpha: WinterOpacity.completionWash),
              glass,
            );
            for (final text in [palette.textPrimary, palette.textSecondary]) {
              expect(
                contrast(text, washed),
                greaterThanOrEqualTo(4.5),
                reason: '$text on $washed',
              );
            }
          }
        }
      }
    });
  });

  group('M3: rewards only for their real events', () {
    testWidgets('"+15 XP" rises only from a completion that granted XP; a '
        'step, a decrement and an Undo show none', (tester) async {
      _phone(tester);
      final app = _newApp();
      await startRolling(app, _day1);
      await _launch(tester, app);

      await reveal(tester, find.byTooltip('Add to Water Intake'));
      await tester.tap(find.byTooltip('Add to Water Intake'));
      for (var i = 0; i < 20; i++) {
        await tester.pump(const Duration(milliseconds: 16));
        expect(_xpRise(), findsNothing);
      }
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Decrease Water Intake'));
      for (var i = 0; i < 20; i++) {
        await tester.pump(const Duration(milliseconds: 16));
        expect(_xpRise(), findsNothing);
      }
      await tester.pumpAndSettle();

      await reveal(tester, find.byTooltip('Complete No Junk Food'));
      await tester.tap(find.byTooltip('Complete No Junk Food'));
      await _until(tester, () => find.text('+15 XP').evaluate().isNotEmpty);
      // It stays on its own card: never more than maxRiseAbove over the
      // card's top edge, so it covers neither the header nor the card above.
      final cardTop = tester.getRect(_tile('no_junk_food')).top;
      var highest = double.infinity;
      for (var i = 0; i < 60 && _xpRise().evaluate().isNotEmpty; i++) {
        final chip = find
            .ancestor(of: _xpRise(), matching: find.byType(DecoratedBox))
            .first;
        highest = math.min(highest, tester.getRect(chip).top);
        await tester.pump(const Duration(milliseconds: 16));
      }
      expect(highest, lessThan(cardTop), reason: 'it rises across the edge');
      expect(
        highest,
        greaterThanOrEqualTo(cardTop - XpGainFloat.maxRiseAbove - 0.01),
      );
      expect(XpGainFloat.maxRiseAbove, lessThan(WinterSpacing.sm));
      await tester.tap(find.byTooltip('Undo No Junk Food'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Complete No Junk Food'));
      await _until(tester, () => find.text('+15 XP').evaluate().isNotEmpty);
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('xp-no_junk_food')),
          matching: find.text('+15 XP'),
        ),
        findsOneWidget,
      );
      // No touches and no second announcement: the snack bar says it.
      expect(
        find.ancestor(
          of: find.text('+15 XP'),
          matching: find.byType(IgnorePointer),
        ),
        findsWidgets,
      );
      await tester.pumpAndSettle();
      expect(find.text('+15 XP'), findsNothing, reason: 'played once');

      await tester.tap(find.byTooltip('Undo No Junk Food'));
      for (var i = 0; i < 30; i++) {
        await tester.pump(const Duration(milliseconds: 16));
        expect(_xpRise(), findsNothing);
      }
      await tester.pumpAndSettle();
      expect(await _completed(app, 'no_junk_food'), isFalse);
      await _close(tester);
    });

    testWidgets('a Perfect Day gets its card and burst; an ordinary '
        'completion gets neither', (tester) async {
      _phone(tester);
      final app = _newApp();
      await startRolling(app, _day1);
      await completeHabit(app, 'water');
      await _launch(tester, app);

      await reveal(tester, find.byTooltip('Complete No Junk Food'));
      await tester.tap(find.byTooltip('Complete No Junk Food'));
      for (var i = 0; i < 40; i++) {
        await tester.pump(const Duration(milliseconds: 16));
        expect(find.byType(CelebrationBurst), findsNothing);
      }
      await tester.pumpAndSettle();
      await clearCelebrations(tester);

      await completeHabit(app, 'workout');
      await completeHabit(app, 'learning');
      await _tap(tester, find.byTooltip('Undo No Junk Food'));
      await clearCelebrations(tester);
      await tester.tap(find.byTooltip('Complete No Junk Food'));
      await _until(
        tester,
        () => find.byType(CelebrationBurst).evaluate().isNotEmpty,
      );
      expect(
        find.descendant(
          of: find.byType(CelebrationCard),
          matching: find.text('PERFECT DAY'),
        ),
        findsOneWidget,
      );
      await _close(tester);
    });
  });

  group('M4: no celebration plays twice', () {
    testWidgets('after a Perfect Day: tabs, a resume, a relaunch and past '
        'days replay nothing', (tester) async {
      _phone(tester);
      final app = _newApp();
      await startRolling(app, _day1);
      await liveDays(app, _d(1), _d(3));
      at(app, _d(4));
      for (final id in ['water', 'workout', 'learning']) {
        await completeHabit(app, id);
      }
      await _launch(tester, app);
      await reveal(tester, find.byTooltip('Complete No Junk Food'));
      await tester.tap(find.byTooltip('Complete No Junk Food'));
      await tester.pumpAndSettle();
      expect(find.byType(CelebrationCard), findsOneWidget);
      await clearCelebrations(tester);

      void nothingReplayed(String when) {
        expect(find.byType(CelebrationCard), findsNothing, reason: when);
        expect(find.byType(CelebrationBurst), findsNothing, reason: when);
        expect(_xpRise(), findsNothing, reason: when);
      }

      Future<void> watch(String when) async {
        for (var i = 0; i < 30; i++) {
          await tester.pump(const Duration(milliseconds: 16));
          nothingReplayed(when);
        }
        await tester.pumpAndSettle();
        nothingReplayed(when);
      }

      Finder tab(String label) => find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text(label),
      );
      await tester.tap(tab('Journey'));
      await watch('on Journey');
      await tester.tap(tab('Today'));
      await watch('back on Today');
      expect(_revealOpacity(tester, find.byType(TodayHero)), 1);

      await _resume(tester);
      await watch('after a resume');

      // A new app session on the same data: the earned rewards are shown as
      // they are, not earned again.
      await _unmount(tester);
      await tester.pumpWidget(reviewApp(app.db, app.clock, AppRoutes.today));
      await watch('after a relaunch');
      await reveal(tester, find.byTooltip('Undo No Junk Food'));
      expect(_check(tester, 'no_junk_food'), 1);

      await _unmount(tester);
      await tester.pumpWidget(
        reviewApp(app.db, app.clock, AppRoutes.activeReview(1)),
      );
      await watch('on a past week');
      expect(find.byType(WeeklyReviewScreen), findsOneWidget);
      await _close(tester);
    });

    testWidgets('opening a day that is already done draws its checks and '
        'fills as they are, with no reveal of rewards', (tester) async {
      _phone(tester);
      final app = _newApp();
      await startRolling(app, _day1);
      await completeHabit(app, 'no_junk_food');
      await app.tracking.perform(
        habitId: 'water',
        action: HabitAction.increment,
        date: _day1,
      );
      // Its unlocks were stored (and celebrated) when they were earned.
      await app.achievements.reconcile();
      await tester.pumpWidget(reviewApp(app.db, app.clock, AppRoutes.today));
      await _until(
        tester,
        () => find.byTooltip('Undo No Junk Food').evaluate().isNotEmpty,
      );
      final check = tester.state<DrawnCheckState>(
        find.descendant(
          of: _tile('no_junk_food'),
          matching: find.byType(DrawnCheck),
        ),
      );
      expect(check.progress, 1, reason: 'drawn from the first frame');
      expect(_badgeFill(tester, 'water'), closeTo(1 / 8, 1e-9));
      expect(_xpRise(), findsNothing);
      await tester.pumpAndSettle();
      expect(find.byType(CelebrationCard), findsNothing);
      await _close(tester);
    });

    testWidgets("Today's reveal plays once per app session: not again on a "
        'tab change, a refresh or a provider update', (tester) async {
      _phone(tester);
      final app = _newApp();
      await startRolling(app, _day1);
      await tester.pumpWidget(reviewApp(app.db, app.clock, AppRoutes.today));
      await _until(tester, () => find.byType(TodayHero).evaluate().isNotEmpty);
      await tester.pump(const Duration(milliseconds: 16));
      final first = _revealOpacity(tester, find.byType(TodayHero));
      expect(first, lessThan(1), reason: 'the reveal is playing');
      expect(_revealOpacity(tester, find.text("Today's habits")), lessThan(1));
      await tester.pumpAndSettle();
      expect(_revealOpacity(tester, find.byType(TodayHero)), 1);

      Future<void> stillShown(String when) async {
        await tester.pump();
        expect(_revealOpacity(tester, find.byType(TodayHero)), 1, reason: when);
        await tester.pumpAndSettle();
      }

      await reveal(tester, find.byTooltip('Add to Water Intake'));
      await tester.tap(find.byTooltip('Add to Water Intake'));
      await stillShown('after a save');
      await _tap(
        tester,
        find.descendant(
          of: find.byType(NavigationBar),
          matching: find.text('Journey'),
        ),
      );
      await tester.tap(
        find.descendant(
          of: find.byType(NavigationBar),
          matching: find.text('Today'),
        ),
      );
      await stillShown('after a tab change');
      await _resume(tester);
      await stillShown('after a refresh');
      await _close(tester);
    });
  });

  group('M5: reduced motion', () {
    testWidgets('Today: no reveal, checks and lines change at once, no '
        '"+XP" rise, no press feedback; nothing keeps ticking', (tester) async {
      _phone(tester);
      _reducedMotion(tester);
      final app = _newApp();
      await startRolling(app, _day1);
      await tester.pumpWidget(reviewApp(app.db, app.clock, AppRoutes.today));
      await _until(tester, () => find.byType(TodayHero).evaluate().isNotEmpty);
      expect(_revealOpacity(tester, find.byType(TodayHero)), 1);
      await tester.pumpAndSettle();
      expect(tester.binding.transientCallbackCount, 0);

      await reveal(tester, find.byTooltip('Complete No Junk Food'));
      // Press feedback doesn't play.
      final press = await tester.startGesture(
        tester.getCenter(find.byTooltip('Complete No Junk Food')),
      );
      await tester.pump(const Duration(milliseconds: 50));
      // (Since F2, § 28.2, the scale is a settling tween painting a
      // Transform, not an AnimatedScale; the same value is checked.)
      for (final element in find.byType(PressFeedback).evaluate()) {
        final transform = tester.widget<Transform>(
          find
              .descendant(
                of: find.byElementPredicate((e) => e == element),
                matching: find.byType(Transform),
              )
              .first,
        );
        expect(transform.transform.storage[0], 1);
      }
      await press.up();
      await _until(tester, () => _check(tester, 'no_junk_food') > 0);
      expect(_check(tester, 'no_junk_food'), 1, reason: 'at once');
      expect(_xpRise(), findsNothing);
      // The reward is still told: the snack bar and the XP total.
      await tester.pumpAndSettle();
      expect(find.text('No Junk Food complete · +15 XP'), findsOneWidget);
      expect(find.text('15 XP'), findsOneWidget);

      await reveal(tester, find.byTooltip('Add to Water Intake'));
      await tester.tap(find.byTooltip('Add to Water Intake'));
      await _until(
        tester,
        () => find.text('1 / 8 glasses').evaluate().isNotEmpty,
      );
      expect(find.text('0 / 8 glasses'), findsNothing, reason: 'replaced');
      expect(_badgeFill(tester, 'water'), closeTo(1 / 8, 1e-9));
      await tester.pumpAndSettle();
      await _close(tester);
    });

    testWidgets('a celebration appears without its burst; Journey switches '
        'views and a page opens in place', (tester) async {
      _phone(tester);
      _reducedMotion(tester);
      final app = _newApp();
      await _oneTapFromPerfect(app);
      await _launch(tester, app);
      await reveal(tester, find.byTooltip('Complete No Junk Food'));
      await tester.tap(find.byTooltip('Complete No Junk Food'));
      await _until(
        tester,
        () => find.byType(CelebrationCard).evaluate().isNotEmpty,
      );
      expect(
        find.descendant(
          of: find.byType(CelebrationCard),
          matching: find.text('PERFECT DAY'),
        ),
        findsOneWidget,
      );
      await tester.pump();
      expect(
        tester
            .state<CelebrationBurstState>(find.byType(CelebrationBurst))
            .playing,
        isFalse,
        reason: 'no burst',
      );
      expect(
        tester
            .widget<FadeTransition>(
              find
                  .ancestor(
                    of: find.byType(CelebrationCard),
                    matching: find.byType(FadeTransition),
                  )
                  .first,
            )
            .opacity
            .value,
        1,
        reason: 'arrived at once',
      );
      await clearCelebrations(tester);

      await _tap(
        tester,
        find.descendant(
          of: find.byType(NavigationBar),
          matching: find.text('Journey'),
        ),
      );
      await tester.tap(find.text('Calendar'));
      await tester.pump();
      final calendar = find
          .ancestor(
            of: find.byType(ArcCalendarView),
            matching: find.byType(FadeTransition),
          )
          .first;
      expect(tester.widget<FadeTransition>(calendar).opacity.value, 1);
      await tester.pumpAndSettle();

      // A pushed page is in its final place on its first frame.
      await tester.tap(find.text('Path'));
      await tester.pumpAndSettle();
      await tester.pumpWidget(reviewApp(app.db, app.clock, AppRoutes.today));
      await tester.pumpAndSettle();
      await clearCelebrations(tester);
      final week = find.textContaining('Week 1');
      await reveal(tester, week);
      await tester.tap(week);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 16));
      final title = find.byType(WeeklyReviewScreen);
      expect(title, findsOneWidget);
      final early = tester.getTopLeft(title);
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(title), early);
      await _close(tester);
    });
  });

  group('M6: correct while animations run', () {
    testWidgets('rapid + and − taps mid-animation are all applied in '
        'order', (tester) async {
      _phone(tester);
      final app = _newApp();
      await startRolling(app, _day1);
      await _launch(tester, app);
      await reveal(tester, find.byTooltip('Add to Water Intake'));
      for (var i = 0; i < 5; i++) {
        await tester.tap(find.byTooltip('Add to Water Intake'));
        await tester.pump(const Duration(milliseconds: 40));
      }
      for (var i = 0; i < 2; i++) {
        await tester.tap(find.byTooltip('Decrease Water Intake'));
        await tester.pump(const Duration(milliseconds: 40));
      }
      await tester.pumpAndSettle();
      expect(await _waterValue(app), 3);
      expect(find.text('3 / 8 glasses'), findsOneWidget);
      expect(_badgeFill(tester, 'water'), closeTo(3 / 8, 1e-9));
      await _close(tester);
    });

    testWidgets('Undo tapped while the check is still drawing reverts it', (
      tester,
    ) async {
      _phone(tester);
      final app = _newApp();
      await startRolling(app, _day1);
      await _launch(tester, app);
      await reveal(tester, find.byTooltip('Complete No Junk Food'));
      await tester.tap(find.byTooltip('Complete No Junk Food'));
      await _until(tester, () => _check(tester, 'no_junk_food') > 0);
      expect(_check(tester, 'no_junk_food'), lessThan(1));
      await tester.tap(find.byTooltip('Undo No Junk Food'));
      await tester.pumpAndSettle();
      expect(await _completed(app, 'no_junk_food'), isFalse);
      expect(_check(tester, 'no_junk_food'), 0);
      expect(find.text('0 XP'), findsOneWidget);
      await _close(tester);
    });

    testWidgets('a failed save shows its message and no success: no check, '
        'no wash, no "+XP"', (tester) async {
      _phone(tester);
      final app = _newApp();
      await startRolling(app, _day1);
      await _launch(tester, app, progress: _FailingWrites(app.progress));
      await reveal(tester, find.byTooltip('Complete No Junk Food'));
      final glass = _cardColor(tester, 'no_junk_food');
      await tester.tap(find.byTooltip('Complete No Junk Food'));
      for (var i = 0; i < 40; i++) {
        await tester.pump(const Duration(milliseconds: 16));
        expect(_check(tester, 'no_junk_food'), 0);
        expect(_xpRise(), findsNothing);
      }
      await tester.pumpAndSettle();
      expect(
        find.text("Couldn't save or load your progress. Please try again."),
        findsOneWidget,
      );
      expect(_cardColor(tester, 'no_junk_food'), glass);
      expect(find.byTooltip('Complete No Junk Food'), findsOneWidget);
      await _close(tester);
    });
  });

  group('M7: nothing blocks, nothing keeps running', () {
    testWidgets("taps work during Today's reveal and a celebration", (
      tester,
    ) async {
      _phone(tester);
      final app = _newApp();
      await _oneTapFromPerfect(app);
      await tester.pumpWidget(reviewApp(app.db, app.clock, AppRoutes.today));
      await _until(tester, () => find.byType(TodayHero).evaluate().isNotEmpty);
      await tester.pump(const Duration(milliseconds: 16));
      expect(_revealOpacity(tester, find.byType(TodayHero)), lessThan(1));
      // Mid-reveal, the This week line (part of the reveal) opens its week.
      await tester.tap(find.byType(ThisWeekLine));
      await tester.pumpAndSettle();
      expect(find.byType(WeeklyReviewScreen), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await clearCelebrations(tester);

      await reveal(tester, find.byTooltip('Complete No Junk Food'));
      await tester.tap(find.byTooltip('Complete No Junk Food'));
      await _until(
        tester,
        () => find.byType(CelebrationBurst).evaluate().isNotEmpty,
      );
      // While the burst plays, the tabs still work.
      await tester.tap(
        find.descendant(
          of: find.byType(NavigationBar),
          matching: find.text('Journey'),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(JourneyPath), findsOneWidget);
      await _close(tester);
    });

    testWidgets('once Today settles nothing animates, and no timer was '
        'added', (tester) async {
      _phone(tester);
      final app = _newApp();
      await startRolling(app, _day1);
      await _launch(tester, app);
      await reveal(tester, find.byTooltip('Complete No Junk Food'));
      await _tap(tester, find.byTooltip('Complete No Junk Food'));
      await clearCelebrations(tester);
      await tester.pumpAndSettle();
      expect(tester.binding.transientCallbackCount, 0);
      expect(tester.binding.hasScheduledFrame, isFalse);

      // The motion layer adds no timer: the only ones in the UI are the
      // celebration card's hold (v1.3) and the midnight tick (v1.3).
      final timers = <String>[];
      _sources(['lib/features', 'lib/shared', 'lib/app']).forEach((path, s) {
        for (final _ in RegExp(r'Timer(\.periodic)?\(').allMatches(s)) {
          timers.add(path);
        }
      });
      expect(timers..sort(), [
        'lib/app/day_change.dart',
        'lib/features/celebration/celebration_overlay.dart',
      ]);
      await _close(tester);
    });
  });

  group('§ 8: calm for Minimum, paused and missed days', () {
    test('no day state is drawn in the danger colour', () {
      for (final palette in [WinterColors.night, WinterColors.highContrast]) {
        for (final state in JourneyDayState.values) {
          expect(state.color(palette), isNot(palette.danger), reason: '$state');
        }
      }
    });

    test('no guilt, urgency or streak-loss wording in the app', () {
      final pressure = RegExp(
        r"don'?t break|lose your streak|streak (is )?lost|lost your streak|"
        r'last chance|hurry|before it.s too late|you failed|you missed out|'
        r"don'?t let .* down|shame|lazy",
        caseSensitive: false,
      );
      final found = <String>[];
      _sources(['lib/features', 'lib/shared']).forEach((path, source) {
        for (final m in RegExp(r"'([^'\\]|\\.)*'").allMatches(source)) {
          if (pressure.hasMatch(m[0]!)) found.add('$path: ${m[0]}');
        }
      });
      expect(found, isEmpty);
    });
  });
}

/// Reads work; every write fails like a full or corrupted disk would.
final class _FailingWrites implements ProgressRepository {
  _FailingWrites(this._inner);

  final ProgressRepository _inner;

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
  }) async => throw const PersistenceFailure('disk I/O error (simulated)');
}
