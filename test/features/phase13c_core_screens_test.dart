import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:nextrep/app/router/app_router.dart';
import 'package:nextrep/app/theme/winter_theme.dart';
import 'package:nextrep/core/time/local_date.dart';
import 'package:nextrep/data/drift_focus_guard_settings_repository.dart';
import 'package:nextrep/domain/focus_guard/focus_guard_platform.dart';
import 'package:nextrep/domain/focus_guard/focus_guard_settings.dart';
import 'package:nextrep/domain/progress/habit_progress_rules.dart';
import 'package:nextrep/domain/reflection/daily_reflection.dart';
import 'package:nextrep/domain/winter_arc/winter_arc_session.dart';
import 'package:nextrep/features/about/about_screen.dart';
import 'package:nextrep/features/arc_pause/pause_sheet.dart';
import 'package:nextrep/features/arc_pause/paused_arc_card.dart';
import 'package:nextrep/features/backup/data_backup_screen.dart';
import 'package:nextrep/features/focus_guard/focus_guard_card.dart';
import 'package:nextrep/features/focus_guard/focus_guard_settings_screen.dart';
import 'package:nextrep/features/habit_setup/confirm_start_screen.dart';
import 'package:nextrep/features/habit_setup/habit_setup_screen.dart';
import 'package:nextrep/features/habit_setup/review_setup_screen.dart';
import 'package:nextrep/features/habit_setup/setup_labels.dart';
import 'package:nextrep/features/habits/habits_screen.dart';
import 'package:nextrep/features/habits/widgets/habit_edit_sheet.dart';
import 'package:nextrep/features/insights/insights_screen.dart';
import 'package:nextrep/features/journey/journey_screen.dart';
import 'package:nextrep/features/journey/widgets/arc_calendar_view.dart';
import 'package:nextrep/features/journey/widgets/journey_path.dart';
import 'package:nextrep/features/reminders/hydration_coach_screen.dart';
import 'package:nextrep/features/reminders/reminder_settings_screen.dart';
import 'package:nextrep/features/review/weekly_review_screen.dart';
import 'package:nextrep/features/settings/settings_hub_screen.dart';
import 'package:nextrep/features/share/share_choice_sheet.dart';
import 'package:nextrep/features/sound/sound_settings_screen.dart';
import 'package:nextrep/features/summary/summary_screen.dart';
import 'package:nextrep/features/today/today_screen.dart';
import 'package:nextrep/features/today/widgets/habit_progress_tile.dart';
import 'package:nextrep/features/today/widgets/minimum_day.dart';
import 'package:nextrep/features/today/widgets/this_week_line.dart';
import 'package:nextrep/shared/widgets/empty_state_view.dart';

import '../support/arcs.dart';
import '../support/fakes.dart';
import '../support/pause_support.dart';
import '../support/review_app.dart';
import '../support/review_db.dart';
import '../support/ui.dart';

/// Phase 13C (UI_UX_V1_4_SPEC § 7.1–§ 7.3, C1–C11): the redesigned core
/// screens over the real router, services and Drift. Today's three header
/// actions, its More menu and Settings hub, its order, the This week
/// line, name-first habit labels, the setup funnel and its removal
/// confirmation, the edit-sheet stepper, Journey's session-local view and
/// Summary's Insights link. All data synthetic.

final _day1 = LocalDate(2028, 1, 5);
LocalDate _d(int n) => _day1.addDays(n - 1);

const _video = 'org.example.video';

void _phone(WidgetTester tester) {
  tester.view
    ..physicalSize = const Size(1080, 2400)
    ..devicePixelRatio = 3;
  addTearDown(tester.view.reset);
}

TestApp _newApp() {
  final db = memoryDatabase();
  addTearDown(db.close);
  return TestApp(db, FakeClock(DateTime(2028, 1, 5, 9)));
}

Future<void> _launch(
  WidgetTester tester,
  TestApp app,
  String route, {
  FocusGuardPlatform? focusGuard,
}) async {
  await tester.pumpWidget(
    reviewApp(app.db, app.clock, route, focusGuard: focusGuard),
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

Future<void> _back(WidgetTester tester) async {
  await tester.binding.handlePopRoute();
  await tester.pumpAndSettle();
}

/// An active Arc on Day 4 with Days 1–3 lived as Perfect Days.
Future<WinterArcSession> _activeDay4(TestApp app) async {
  final arc = await startRolling(app, _day1);
  await liveDays(app, _d(1), _d(3));
  at(app, _d(4));
  return arc;
}

/// The tooltips of Today's header actions, in order.
List<String> _headerActions(WidgetTester tester) {
  final header = find
      .ancestor(of: find.byTooltip('Settings'), matching: find.byType(Wrap))
      .first;
  return [
    for (final tip in tester.widgetList<Tooltip>(
      find.descendant(of: header, matching: find.byType(Tooltip)),
    ))
      tip.message ?? '',
  ];
}

/// The button (any [ButtonStyleButton], an [IconButton]'s included) that
/// [inner] is in: its size is the touch target, the padding Material adds
/// around a 40 dp icon button included.
/// The Material button around [inner], or inside it (the trophy wraps its
/// button in a Tooltip).
Finder _buttonAround(Finder inner) {
  final isButton = find.byWidgetPredicate((w) => w is ButtonStyleButton);
  final above = find.ancestor(of: inner, matching: isButton);
  return above.evaluate().isNotEmpty
      ? above.first
      : find.descendant(of: inner, matching: isButton).first;
}

/// Every label in the semantics tree.
List<String> _spokenLabels(WidgetTester tester) {
  final labels = <String>[];
  void visit(SemanticsNode node) {
    if (node.label.isNotEmpty) labels.add(node.label);
    node.visitChildren((child) {
      visit(child);
      return true;
    });
  }

  final owner = tester.renderObject(find.byType(MaterialApp)).owner!;
  visit(owner.semanticsOwner!.rootSemanticsNode!);
  return labels;
}

/// Pictographic emoji (and the variation selector that makes a symbol
/// one).
final _emoji = RegExp(
  r'[\u{1F000}-\u{1FAFF}\u{2600}-\u{27BF}\u{2B00}-\u{2BFF}\u{FE0F}]',
  unicode: true,
);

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

Future<List<String>> _setupOrder(TestApp app) async {
  final id = (await app.winterArc.currentSession())!.id;
  return [for (final h in await app.habits.habitsForSession(id)) h.id];
}

/// Focus Guard turned on (Usage Access [access]) with [packages] chosen.
Future<FakeFocusGuardPlatform> _focusGuardOn(
  TestApp app, {
  UsageAccess access = UsageAccess.granted,
  List<String> packages = const [_video],
}) async {
  await DriftFocusGuardSettingsRepository(app.db).save(
    FocusGuardSettings(
      enabled: true,
      dailyBudgetMinutes: 60,
      selectedPackages: packages,
    ),
    at: app.clock.now(),
  );
  return FakeFocusGuardPlatform(
    access: access,
    apps: const [
      LaunchableAppCandidate(packageName: _video, label: 'Video Stream'),
    ],
    usage: const {_video: Duration(minutes: 15)},
  )..nudges = false;
}

void main() {
  group('C1: Today header, More and Settings', () {
    testWidgets('an active Arc: three actions (Achievements with its count, '
        'Settings, More), each with a tooltip, a label and a 48 dp target; '
        'the five old actions are gone', (tester) async {
      _phone(tester);
      final app = _newApp();
      await _activeDay4(app);
      await _launch(tester, app, AppRoutes.today);
      final handle = tester.ensureSemantics();

      expect(_headerActions(tester), [
        'Achievements',
        'Settings',
        'More options',
      ]);
      for (final tip in _headerActions(tester)) {
        final size = tester.getSize(_buttonAround(find.byTooltip(tip)));
        expect(size.width, greaterThanOrEqualTo(48), reason: tip);
        expect(size.height, greaterThanOrEqualTo(48), reason: tip);
      }
      expect(
        find.bySemanticsLabel(RegExp(r'^Achievements, \d+ of 32 unlocked$')),
        findsOneWidget,
      );
      expect(find.textContaining(RegExp(r'^\d+/32$')), findsOneWidget);
      for (final old in ['Share progress', 'Reminders', 'Sound & Feedback']) {
        expect(find.byTooltip(old), findsNothing, reason: old);
      }
      expect(find.widgetWithText(TextButton, 'Edit habits'), findsNothing);
      handle.dispose();
      await _close(tester);
    });

    testWidgets('More: Share progress, Edit habits and Pause Arc open what '
        'they opened before; nothing is written', (tester) async {
      _phone(tester);
      final app = _newApp();
      await _activeDay4(app);
      await _launch(tester, app, AppRoutes.today);
      final before = await snapshotAll(app.db);

      await _tap(tester, find.byTooltip('More options'));
      final rows = ['Share progress', 'Edit habits', 'Pause Arc'];
      for (final row in rows) {
        expect(find.text(row), findsOneWidget, reason: row);
      }
      final tops = [for (final r in rows) tester.getTopLeft(find.text(r)).dy];
      expect(tops, orderedEquals([...tops]..sort()));
      for (final row in rows) {
        final box = tester.getSize(
          find
              .ancestor(
                of: find.text(row),
                matching: find.byWidgetPredicate((w) => w is PopupMenuItem),
              )
              .first,
        );
        expect(box.height, greaterThanOrEqualTo(48), reason: row);
      }

      await _tap(tester, find.text('Share progress'));
      expect(find.byType(ShareChoiceSheet), findsOneWidget);
      expect(
        find.text("Pick a card. You'll see it before anything is shared."),
        findsOneWidget,
        reason: 'E50 (consent) stays',
      );
      await _back(tester);

      await _tap(tester, find.byTooltip('More options'));
      await _tap(tester, find.text('Edit habits'));
      expect(find.byType(HabitsScreen), findsOneWidget);
      await _back(tester);
      expect(find.byType(TodayScreen), findsOneWidget);

      await _tap(tester, find.byTooltip('More options'));
      await _tap(tester, find.text('Pause Arc'));
      expect(find.byType(PauseArcSheet), findsOneWidget);
      await _back(tester);

      expect(await snapshotAll(app.db), before);
      await _close(tester);
    });

    testWidgets('More offers Pause Arc only when it is offered (not on the '
        'last day)', (tester) async {
      _phone(tester);
      final app = _newApp();
      await startRolling(app, _day1);
      at(app, _d(92));
      await _launch(tester, app, AppRoutes.today);
      await _tap(tester, find.byTooltip('More options'));
      expect(find.text('Share progress'), findsOneWidget);
      expect(find.text('Edit habits'), findsOneWidget);
      expect(find.text('Pause Arc'), findsNothing);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(find.text('Share progress'), findsNothing, reason: 'Escape');
      await _close(tester);
    });

    testWidgets('Settings opens the hub (Phase 13D), which lists the '
        'settings screens in order; each opens on its existing route and '
        'Back returns to the hub, then Today', (tester) async {
      _phone(tester);
      final app = _newApp();
      await _activeDay4(app);
      await _launch(tester, app, AppRoutes.today);
      final screens = <String, Type>{
        'Reminders': ReminderSettingsScreen,
        'Hydration Coach': HydrationCoachScreen,
        'Focus Guard': FocusGuardSettingsScreen,
        'Sound & Feedback': SoundSettingsScreen,
        'Data & Backup': DataBackupScreen,
        'About NextRep': AboutScreen,
      };
      final rows = {
        for (final label in screens.keys)
          label: find.descendant(
            of: find.byType(SettingsHubScreen),
            matching: find.text(label),
          ),
      };

      await openSettingsHub(tester);
      // Each row's place in the list: its top plus how far the list is
      // scrolled, so rows off screen at the same time still compare.
      final tops = <double>[];
      for (final label in screens.keys) {
        await showIn(tester, rows[label]!);
        final offset = Scrollable.of(tester.element(rows[label]!))
            .position
            .pixels;
        tops.add(tester.getTopLeft(rows[label]!).dy + offset);
      }
      expect(tops, orderedEquals([...tops]..sort()));

      for (final MapEntry(key: label, value: screen) in screens.entries) {
        await tapShown(tester, rows[label]!);
        expect(find.byType(screen), findsOneWidget, reason: label);
        await _back(tester);
        expect(find.byType(SettingsHubScreen), findsOneWidget, reason: label);
      }
      await _back(tester);
      expect(find.byType(TodayScreen), findsOneWidget);
      expect(find.byTooltip('Settings'), findsOneWidget);
      await _close(tester);
    });

    testWidgets('where Focus Guard is unsupported, Settings leaves it out', (
      tester,
    ) async {
      _phone(tester);
      final app = _newApp();
      await _activeDay4(app);
      await _launch(
        tester,
        app,
        AppRoutes.today,
        focusGuard: FakeFocusGuardPlatform(access: UsageAccess.unsupported),
      );
      await openSettingsHub(tester);
      expect(find.text('Reminders'), findsOneWidget);
      expect(find.text('Focus Guard'), findsNothing);
      expect(find.text('FOCUS'), findsNothing);
      await _close(tester);
    });

    testWidgets('paused Today: Achievements and Settings only; Resume and '
        'the paused card stay; nothing to log', (tester) async {
      _phone(tester);
      final app = _newApp();
      final arc = await startRolling(app, _day1);
      await liveDays(app, _d(1), _d(3));
      await pauseServiceOf(app).pause(sessionId: arc.id, frozenFrom: _d(4));
      at(app, _d(6));
      await _launch(tester, app, AppRoutes.today);

      expect(_headerActions(tester), ['Achievements', 'Settings']);
      expect(find.byTooltip('More options'), findsNothing);
      expect(find.byType(PausedArcCard), findsOneWidget);
      expect(find.text('Resume Arc'), findsOneWidget);
      expect(find.byType(HabitProgressTile), findsNothing);
      expect(find.byType(ThisWeekLine), findsNothing);
      expect(find.byTooltip(RegExp(r'^(Add to|Complete) ')), findsNothing);

      await _tap(tester, find.byTooltip('Settings'));
      await _tap(tester, find.text('Reminders'));
      expect(find.byType(ReminderSettingsScreen), findsOneWidget);
      await _close(tester);
    });
  });

  group('C2: Today order and Focus Guard', () {
    double topOf(WidgetTester tester, Finder f) => tester.getTopLeft(f).dy;
    double bottomOf(WidgetTester tester, Finder f) =>
        tester.getBottomLeft(f).dy;

    testWidgets('Focus Guard off: no promo card; habits, then "Having a rough '
        'day?" last', (tester) async {
      _phone(tester);
      final app = _newApp();
      await _activeDay4(app);
      await _launch(tester, app, AppRoutes.today);
      expect(
        find.text('Stay aware of time spent in selected apps.'),
        findsNothing,
      );
      expect(
        find.descendant(
          of: find.byType(FocusGuardCard),
          matching: find.byType(Text),
        ),
        findsNothing,
      );
      final lastHabit = find.byType(HabitProgressTile).last;
      expect(find.byType(RoughDayCard), findsOneWidget);
      expect(
        topOf(tester, find.byType(RoughDayCard)),
        greaterThanOrEqualTo(bottomOf(tester, lastHabit)),
      );
      expect(find.text('Having a rough day?'), findsOneWidget);
      await _close(tester);
    });

    for (final (name, access, packages, expected) in [
      ('meter', UsageAccess.granted, const [_video], null as String?),
      (
        'Usage Access off',
        UsageAccess.notGranted,
        const [_video],
        "Usage Access is off, so today's time can't be measured. "
            'Tap to allow it.',
      ),
      (
        'no apps chosen',
        UsageAccess.granted,
        const <String>[],
        'Choose the apps to keep an eye on.',
      ),
    ]) {
      testWidgets('Focus Guard on ($name): its card comes after "Having a '
          'rough day?" and opens Focus Guard', (tester) async {
        _phone(tester);
        final app = _newApp();
        await _activeDay4(app);
        final platform = await _focusGuardOn(
          app,
          access: access,
          packages: packages,
        );
        await _launch(tester, app, AppRoutes.today, focusGuard: platform);
        final card = find.byType(FocusGuardCard);
        await reveal(tester, card);
        expect(
          find.descendant(
            of: card,
            matching: find.text(expected ?? '15 / 60 min'),
          ),
          findsOneWidget,
        );
        expect(
          topOf(tester, find.byType(FocusGuardCard)),
          greaterThanOrEqualTo(bottomOf(tester, find.byType(RoughDayCard))),
        );
        await _tap(tester, card);
        expect(find.byType(FocusGuardSettingsScreen), findsOneWidget);
        await _close(tester);
      });
    }
  });

  group('C9: This week', () {
    Future<String?> lineOn(WidgetTester tester, TestApp app) async {
      await _launch(tester, app, AppRoutes.today);
      final line = find.byType(ThisWeekLine);
      if (line.evaluate().isEmpty) return null;
      final text = find.descendant(
        of: line,
        matching: find.textContaining('Week '),
      );
      if (text.evaluate().isEmpty) return null;
      return tester.widget<Text>(text).data;
    }

    testWidgets('Day 1: Week 1, today counts once it ends; it opens this '
        "week's review and Back returns to Today", (tester) async {
      _phone(tester);
      final app = _newApp();
      await startRolling(app, _day1);
      expect(await lineOn(tester, app), 'Week 1 · Today counts once it ends');
      final handle = tester.ensureSemantics();
      expect(
        find.bySemanticsLabel('Week 1 · Today counts once it ends'),
        findsOneWidget,
      );
      handle.dispose();
      final before = await snapshotAll(app.db);

      await _tap(tester, find.byType(ThisWeekLine));
      expect(find.byType(WeeklyReviewScreen), findsOneWidget);
      expect(find.text('Week 1 review'), findsOneWidget);
      await _back(tester);
      expect(find.byType(TodayScreen), findsOneWidget);
      expect(
        tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex,
        0,
        reason: 'still on the Today tab',
      );
      expect(await snapshotAll(app.db), before, reason: 'read-only');

      // The same through accessibility (TalkBack, Switch Access, Voice
      // Access): the line's one node carries the tap itself.
      final a11y = tester.ensureSemantics();
      final node = tester.getSemantics(
        find
            .descendant(
              of: find.byType(ThisWeekLine),
              matching: find.byType(Semantics),
            )
            .first,
      );
      expect(
        node,
        isSemantics(
          label: 'Week 1 · Today counts once it ends',
          isButton: true,
          hasTapAction: true,
        ),
      );
      node.owner!.performAction(node.id, SemanticsAction.tap);
      await tester.pumpAndSettle();
      expect(find.text('Week 1 review'), findsOneWidget);
      a11y.dispose();
      await _back(tester);
      await _close(tester);
    });

    testWidgets('settled days only: today never counts, even when complete', (
      tester,
    ) async {
      _phone(tester);
      final app = _newApp();
      await startRolling(app, _day1);
      await liveDays(app, _d(1), _d(2));
      at(app, _d(3)); // Day 3: nothing logged.
      at(app, _d(4));
      await completeAll(app); // today is complete, but still open
      expect(await lineOn(tester, app), 'Week 1 · 2 of 3 full days');
      await _close(tester);
    });

    testWidgets('one settled day reads "1 full day"', (tester) async {
      _phone(tester);
      final app = _newApp();
      await startRolling(app, _day1);
      await liveDay(app, _d(1));
      at(app, _d(2));
      expect(await lineOn(tester, app), 'Week 1 · 1 of 1 full day');
      await _close(tester);
    });

    testWidgets('a new week starts with nothing settled', (tester) async {
      _phone(tester);
      final app = _newApp();
      await startRolling(app, _day1);
      await liveDays(app, _d(1), _d(7));
      at(app, _d(8));
      expect(await lineOn(tester, app), 'Week 2 · Today counts once it ends');
      await _close(tester);
    });

    testWidgets('the last week, without a full day', (tester) async {
      _phone(tester);
      final app = _newApp();
      await startRolling(app, _day1);
      at(app, _d(89));
      expect(await lineOn(tester, app), 'Week 13 · 0 of 4 full days');
      await _tap(tester, find.byType(ThisWeekLine));
      expect(find.text('Week 13 review'), findsOneWidget);
      await _close(tester);
    });

    testWidgets('a late Seasonal join: days before joining never count', (
      tester,
    ) async {
      _phone(tester);
      final app = _newApp();
      await joinSeason(app, DateTime(2028, 10, 10)); // Day 10, Week 2
      expect(await lineOn(tester, app), 'Week 2 · Today counts once it ends');
      await _close(tester);
      await liveDay(app, LocalDate(2028, 10, 10));
      at(app, LocalDate(2028, 10, 11));
      expect(await lineOn(tester, app), 'Week 2 · 1 of 1 full day');
      await _close(tester);
    });

    testWidgets('a pause scheduled for tomorrow keeps the line; on a paused '
        'date there is none', (tester) async {
      _phone(tester);
      final app = _newApp();
      final arc = await startRolling(app, _day1);
      await liveDays(app, _d(1), _d(3));
      await pauseServiceOf(app).pause(sessionId: arc.id, frozenFrom: _d(4));
      expect(await lineOn(tester, app), 'Week 1 · 2 of 2 full days');
      await _close(tester);
      at(app, _d(5));
      expect(await lineOn(tester, app), isNull);
      await _close(tester);
    });
  });

  group('C5: habit cards', () {
    testWidgets('each card is read as one label that starts with the name; '
        'no emoji is spoken anywhere on Today', (tester) async {
      _phone(tester);
      final app = _newApp();
      await _activeDay4(app);
      await app.tracking.perform(
        habitId: 'water',
        action: HabitAction.increment,
        date: _d(4),
      );
      await _launch(tester, app, AppRoutes.today);
      final handle = tester.ensureSemantics();
      expect(
        find.bySemanticsLabel(
          RegExp(r'^Water Intake, 1 of 8 glasses, 3 day streak'),
        ),
        findsOneWidget,
      );
      expect(
        find.bySemanticsLabel(RegExp(r'^Workout, 0 of 30 minutes')),
        findsOneWidget,
      );
      expect(
        find.bySemanticsLabel(RegExp(r'^No Junk Food, not done yet')),
        findsOneWidget,
      );
      // The hero's streak line is spoken without its flame.
      expect(
        find.bySemanticsLabel(RegExp(r'^Perfect streak 3')),
        findsOneWidget,
      );
      expect(find.textContaining('🔥'), findsWidgets, reason: 'still shown');
      final spoken = _spokenLabels(tester);
      expect(spoken.where(_emoji.hasMatch), isEmpty);
      handle.dispose();
      await _close(tester);
    });

    testWidgets('above 1.3× text a numeric card stacks its controls below '
        'the name; at 1× they share a row', (tester) async {
      final app = _newApp();
      await startRolling(app, _day1);
      for (final (scale, stacked) in [(1.0, false), (2.0, true)]) {
        tester.view
          ..physicalSize = const Size(1080, 2400)
          ..devicePixelRatio = 3;
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        await _launch(tester, app, AppRoutes.today);
        final tile = find.widgetWithText(HabitProgressTile, 'Water Intake');
        await reveal(tester, tile);
        final title = find.descendant(
          of: tile,
          matching: find.text('Water Intake'),
        );
        final add = find.byTooltip('Add to Water Intake');
        final addTop = tester.getTopLeft(add).dy;
        final titleBottom = tester.getBottomLeft(title).dy;
        if (stacked) {
          expect(addTop, greaterThanOrEqualTo(titleBottom), reason: '$scale×');
        } else {
          expect(addTop, lessThan(titleBottom), reason: '$scale×');
        }
        final size = tester.getSize(_buttonAround(add));
        expect(size.height, greaterThanOrEqualTo(48));
        expect(size.width, greaterThanOrEqualTo(48));
        expect(tester.takeException(), isNull);
        await _close(tester);
      }
      tester.platformDispatcher.clearTextScaleFactorTestValue();
      tester.view.reset();
    });

    testWidgets('C11: + / − and the check reach the tracking service as '
        'before; Undo still reverts', (tester) async {
      _phone(tester);
      final app = _newApp();
      await startRolling(app, _day1);
      await _launch(tester, app, AppRoutes.today);

      await reveal(tester, find.byTooltip('Add to Water Intake'));
      await _tap(tester, find.byTooltip('Add to Water Intake'));
      await _tap(tester, find.byTooltip('Add to Water Intake'));
      expect(await _waterValue(app), 2);
      await _tap(tester, find.byTooltip('Decrease Water Intake'));
      expect(await _waterValue(app), 1);

      await reveal(tester, find.byTooltip('Complete No Junk Food'));
      await _tap(tester, find.byTooltip('Complete No Junk Food'));
      expect(await _completed(app, 'no_junk_food'), isTrue);
      await clearCelebrations(tester);
      final undo = find.widgetWithText(SnackBarAction, 'Undo');
      expect(undo, findsOneWidget);
      // C-G8, as it is: the Undo SnackBar has an action, so Flutter keeps
      // it until it is used, dismissed or replaced; the 4 s duration it is
      // given does not close it.
      await tester.pump(const Duration(seconds: 6));
      await tester.pumpAndSettle();
      expect(undo, findsOneWidget, reason: 'still offered after 6 s');
      await _tap(tester, undo);
      expect(await _completed(app, 'no_junk_food'), isFalse);
      await _close(tester);
    });
  });

  group('C3: setup funnel', () {
    testWidgets('the saved-setup hub has one way to Review (Review & Start) '
        'and Continue Editing; reviewing starts nothing', (tester) async {
      _phone(tester);
      final app = _newApp();
      await app.winterArc.beginSetup();
      await _launch(tester, app, AppRoutes.savedSetup);
      expect(find.text(SetupLabels.reviewAndStart), findsOneWidget);
      expect(find.text(SetupLabels.continueEditing), findsOneWidget);
      expect(find.text('Review Setup'), findsNothing);
      expect(find.text('Start Challenge'), findsNothing);

      await tapShown(tester, find.text(SetupLabels.reviewAndStart));
      expect(find.byType(ReviewSetupScreen), findsOneWidget);
      expect(
        (await app.winterArc.currentSession())!.status,
        WinterArcStatus.setup,
      );
      await _close(tester);
    });

    testWidgets('Habit Setup → Review → Continue → Confirm & Start: only the '
        'last starts the Arc', (tester) async {
      _phone(tester);
      final app = _newApp();
      await app.winterArc.beginSetup();
      await _launch(tester, app, AppRoutes.habitSetup);
      expect(find.byType(HabitSetupScreen), findsOneWidget);
      expect(find.text('Start Challenge'), findsNothing);
      Future<WinterArcStatus> status() async =>
          (await app.winterArc.currentSession())!.status;

      await tapShown(tester, find.text(SetupLabels.review));
      expect(find.byType(ReviewSetupScreen), findsOneWidget);
      await showIn(tester, find.text('Edit Setup'));
      expect(find.text('Edit Setup'), findsOneWidget);
      expect(await status(), WinterArcStatus.setup);
      await showIn(tester, find.text(SetupLabels.continueToStart));

      await tapShown(tester, find.text(SetupLabels.continueToStart));
      expect(find.byType(ConfirmStartScreen), findsOneWidget);
      expect(find.text(SetupLabels.rollingConsequence), findsOneWidget);
      expect(await status(), WinterArcStatus.setup);

      await tapShown(tester, find.text('Confirm & Start Challenge'));
      expect(find.byType(TodayScreen), findsOneWidget);
      expect(await status(), WinterArcStatus.active);
      await _close(tester);
    });

    testWidgets('first launch to Today takes the same five taps, with the '
        'start consent (E17) shown before the last', (tester) async {
      _phone(tester);
      final app = _newApp();
      await _launch(tester, app, AppRoutes.onboarding);
      var taps = 0;
      Future<void> tap(Finder f) async {
        await showIn(tester, f);
        await tester.tap(f);
        await tester.pumpAndSettle();
        taps++;
      }

      await tap(find.text("Let's Begin"));
      await tap(find.text('Rolling 92-Day Arc'));
      await tap(find.text(SetupLabels.review));
      await tap(find.text(SetupLabels.continueToStart));
      await showIn(tester, find.text(SetupLabels.rollingConsequence));
      expect(find.text(SetupLabels.rollingConsequence), findsOneWidget);
      await tap(find.text('Confirm & Start Challenge'));
      expect(taps, 5);
      expect(find.byType(TodayScreen), findsOneWidget);
      expect(
        (await app.winterArc.currentSession())!.status,
        WinterArcStatus.active,
      );
      await _close(tester);
    });

    testWidgets('Add Habit offers "Create your own" above the templates', (
      tester,
    ) async {
      _phone(tester);
      final app = _newApp();
      await app.winterArc.beginSetup();
      await _launch(tester, app, AppRoutes.habitSetup);
      await tapShown(tester, find.text('Add Habit'));
      expect(find.text('Create your own'), findsOneWidget);
      expect(
        tester.getTopLeft(find.text('Create your own')).dy,
        lessThan(tester.getTopLeft(find.text('TEMPLATES')).dy),
      );
      await _close(tester);
    });

    testWidgets('New Arc after a finished Arc: "Start from", without the '
        'class-A repeats', (tester) async {
      _phone(tester);
      final app = _newApp();
      await runFirstArc(app, start: DateTime(2027, 7, 1));
      await _launch(tester, app, AppRoutes.newArc);
      expect(
        find.text(
          'Pick how your Winter Arc runs. Your finished arcs stay in '
          'Arc History.',
        ),
        findsOneWidget,
      );
      expect(find.textContaining('You can change your habits'), findsNothing);
      await tapShown(tester, find.text('Rolling 92-Day Arc'));
      expect(find.text('Start from'), findsOneWidget);
      expect(find.text('Choose your habits'), findsNothing);
      expect(
        find.text('You can add, change or remove habits before you start.'),
        findsNothing,
      );
      expect(find.text('Reuse last setup'), findsOneWidget);
      expect(find.text('Start fresh'), findsOneWidget);
      await _close(tester);
    });
  });

  group('C8: removing a setup habit asks first', () {
    Future<void> askToRemove(WidgetTester tester, String title) async {
      await tapShown(tester, find.byTooltip('Options for $title'));
      await _tap(tester, find.text('Remove'));
    }

    testWidgets('Cancel (or Back) keeps it; Remove removes only it, once, and '
        'keeps the order', (tester) async {
      _phone(tester);
      final app = _newApp();
      await app.winterArc.beginSetup();
      await _launch(tester, app, AppRoutes.habitSetup);
      final order = await _setupOrder(app);
      expect(order, contains('water'));

      await askToRemove(tester, 'Water Intake');
      expect(find.byType(AlertDialog), findsOneWidget);
      expect(find.text('Remove Water Intake?'), findsOneWidget);
      final cancel = find.descendant(
        of: find.byType(AlertDialog),
        matching: find.text('Cancel'),
      );
      expect(cancel, findsOneWidget);
      await _tap(tester, cancel);
      expect(find.byType(AlertDialog), findsNothing);
      expect(await _setupOrder(app), order);

      await askToRemove(tester, 'Water Intake');
      await _back(tester);
      expect(find.byType(AlertDialog), findsNothing);
      expect(await _setupOrder(app), order);

      await askToRemove(tester, 'Water Intake');
      await _tap(
        tester,
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.text('Remove'),
        ),
      );
      expect(find.byType(AlertDialog), findsNothing);
      expect(await _setupOrder(app), [
        for (final id in order)
          if (id != 'water') id,
      ]);
      expect(find.text('Water Intake removed'), findsOneWidget);
      await _close(tester);
    });

    testWidgets('the dialog is labelled and its actions are 48 dp', (
      tester,
    ) async {
      _phone(tester);
      final app = _newApp();
      await app.winterArc.beginSetup();
      await _launch(tester, app, AppRoutes.habitSetup);
      final handle = tester.ensureSemantics();
      await askToRemove(tester, 'Workout');
      for (final label in ['Cancel', 'Remove']) {
        final button = _buttonAround(
          find.descendant(
            of: find.byType(AlertDialog),
            matching: find.text(label),
          ),
        );
        expect(button, findsOneWidget, reason: label);
        expect(tester.getSize(button).height, greaterThanOrEqualTo(48));
      }
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      handle.dispose();
      await _close(tester);
    });
  });

  testWidgets('C6: the edit sheet\'s goal stepper is one node ("Daily goal, '
      '8 glasses") whose buttons still work; E33 stays', (tester) async {
    _phone(tester);
    final app = _newApp();
    await startRolling(app, _day1);
    await _launch(tester, app, AppRoutes.habits);
    await tapShown(tester, find.text('Water Intake'));
    expect(find.byType(HabitEditSheet), findsOneWidget);
    final handle = tester.ensureSemantics();
    expect(find.bySemanticsLabel('Daily goal, 8 glasses'), findsOneWidget);
    expect(find.bySemanticsLabel('Daily goal'), findsNothing);
    expect(find.bySemanticsLabel('8 glasses'), findsNothing);
    await tapShown(tester, find.byTooltip('Increase Daily goal'));
    expect(find.bySemanticsLabel('Daily goal, 9 glasses'), findsOneWidget);
    expect(
      find.textContaining('A new name applies now.'),
      findsOneWidget,
      reason: 'E33 at the point of editing',
    );
    handle.dispose();
    await _close(tester);
  });

  group('C9: Journey remembers Path / Calendar for the app session', () {
    Future<void> openJourney(WidgetTester tester) =>
        _tap(tester, find.text('Journey'));

    testWidgets('kept across tabs and pushed screens; a new app session '
        'starts on the Path', (tester) async {
      _phone(tester);
      final app = _newApp();
      await _activeDay4(app);
      await _launch(tester, app, AppRoutes.today);
      await openJourney(tester);
      expect(find.byType(JourneyPath), findsOneWidget);
      await _tap(tester, find.text('Calendar'));
      expect(find.byType(ArcCalendarView), findsOneWidget);

      await _tap(tester, find.text('Today'));
      expect(find.byType(TodayScreen), findsOneWidget);
      await openJourney(tester);
      expect(find.byType(ArcCalendarView), findsOneWidget);
      expect(find.byType(JourneyPath), findsNothing);

      // A pushed screen and back (Today's This week opens Journey's route).
      await _tap(tester, find.text('Today'));
      await _tap(tester, find.byType(ThisWeekLine));
      expect(find.byType(WeeklyReviewScreen), findsOneWidget);
      await _back(tester);
      await openJourney(tester);
      expect(find.byType(ArcCalendarView), findsOneWidget);

      // A new app session: a new provider scope.
      await _close(tester);
      await _launch(tester, app, AppRoutes.today);
      await openJourney(tester);
      expect(find.byType(JourneyPath), findsOneWidget);
      expect(find.byType(ArcCalendarView), findsNothing);
      await _close(tester);
    });

    testWidgets("a past Arc's Journey keeps its own choice while open, as "
        "in v1.3: it neither follows nor changes the tab's", (tester) async {
      _phone(tester);
      final app = _newApp();
      final past = await runFirstArc(app, start: DateTime(2027, 7, 1));
      await app.winterArc.beginSetup();
      await app.winterArc.startWinterArc();
      await _launch(tester, app, AppRoutes.journey);
      await _tap(tester, find.text('Calendar'));
      expect(find.byType(ArcCalendarView), findsOneWidget);

      Future<void> openPast() async {
        GoRouter.of(tester.element(find.byType(Scaffold).first))
            .push(AppRoutes.arcJourney(past.id));
        await tester.pumpAndSettle();
        expect(
          tester.widget<JourneyScreen>(find.byType(JourneyScreen)).sessionId,
          past.id,
        );
      }

      await openPast();
      expect(find.byType(JourneyPath), findsOneWidget, reason: 'opens on Path');
      await _tap(tester, find.text('Calendar'));
      expect(find.byType(ArcCalendarView), findsOneWidget);
      await _tap(tester, find.text('Path'));
      await _back(tester);
      expect(
        find.byType(ArcCalendarView),
        findsOneWidget,
        reason: "the tab's choice is unchanged",
      );

      await openPast();
      expect(find.byType(JourneyPath), findsOneWidget, reason: 'Path again');
      await _back(tester);
      await _close(tester);
    });
  });

  testWidgets('Path / Calendar keep v1.3\'s layout: each label gets the '
      'room Material gives an icon segment, at 1× and 2× text', (tester) async {
    // On the API 36 emulator at 360 dp and 2× text, a ring that took space
    // broke "Calendar" mid-word (docs/PHASE_13C.md § 16). The test font is
    // too wide to show that here, so the label's room is compared with
    // v1.3's segments, built as they were.
    final app = _newApp();
    await _activeDay4(app);
    // Since Phase 13I-C the label shrinks where it doesn't fit, so its room
    // is that of the box it shrinks in; v1.3's label has no such box.
    double room() {
      final box = find.ancestor(
        of: find.text('Calendar'),
        matching: find.byType(FittedBox),
      );
      return tester
          .renderObject<RenderBox>(
            box.evaluate().isEmpty ? find.text('Calendar') : box,
          )
          .constraints
          .maxWidth;
    }

    /// The label's height on one line at this text size.
    double oneLine() {
      final label = tester.renderObject<RenderParagraph>(find.text('Calendar'));
      return label.getMaxIntrinsicHeight(double.infinity);
    }

    for (final scale in [1.0, 2.0]) {
      _phone(tester);
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      await _launch(tester, app, AppRoutes.journey);
      final ours = room();
      expect(
        tester.getSize(find.text('Calendar')).height,
        closeTo(oneLine(), 0.01),
        reason: '$scale×: one line',
      );
      await _close(tester);

      await tester.pumpWidget(
        MaterialApp(
          theme: buildWinterTheme(),
          home: Scaffold(
            body: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    maxWidth: ArcCalendarView.maxWidth,
                  ),
                  child: SizedBox(
                    width: double.infinity,
                    child: SegmentedButton<int>(
                      showSelectedIcon: false,
                      segments: const [
                        ButtonSegment(
                          value: 0,
                          icon: Icon(Icons.route_rounded),
                          label: Text('Path'),
                        ),
                        ButtonSegment(
                          value: 1,
                          icon: Icon(Icons.calendar_month_rounded),
                          label: Text('Calendar'),
                        ),
                      ],
                      selected: const {0},
                      onSelectionChanged: (_) {},
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      final v13 = room();
      expect(ours, closeTo(v13, 0.01), reason: '$scale×: label width');
      await _close(tester);
    }
    tester.platformDispatcher.clearTextScaleFactorTestValue();
  });

  testWidgets('C10: Summary links to Insights; its buttons are 48 or 56 dp', (
    tester,
  ) async {
    _phone(tester);
    final app = _newApp();
    final arc = await runFirstArc(app, start: DateTime(2027, 7, 1));
    await _launch(tester, app, AppRoutes.arc(arc.id));
    expect(find.byType(SummaryScreen), findsOneWidget);
    await showIn(tester, find.text('Insights'));
    final insights = _buttonAround(find.text('Insights'));
    for (final element
        in find
            .byWidgetPredicate((w) => w is ButtonStyleButton)
            .hitTestable()
            .evaluate()) {
      final height = (element.renderObject! as RenderBox).size.height;
      expect(height == 48 || height == 56, isTrue, reason: '$height');
    }
    await _tap(tester, insights);
    expect(find.byType(InsightsScreen), findsOneWidget);
    await _back(tester);
    expect(find.byType(SummaryScreen), findsOneWidget);
    await _close(tester);
  });

  group('C4: class-A repeats gone, class-C lines kept where they decide', () {
    testWidgets('Minimum Day: the banner drops E23\'s repeat; the sheet keeps '
        'E21 and the E22 consent', (tester) async {
      _phone(tester);
      final app = _newApp();
      await _activeDay4(app);
      await _launch(tester, app, AppRoutes.today);
      await reveal(tester, find.byType(RoughDayCard));
      await _tap(tester, find.byType(RoughDayCard));
      expect(find.byType(MinimumDaySheet), findsOneWidget);
      expect(
        find.textContaining('Consistency beats intensity on hard days.'),
        findsOneWidget,
      );
      expect(
        find.textContaining('Your progress so far is kept.'),
        findsOneWidget,
      );
      await _close(tester);

      await app.tracking.activateMinimumDay(date: _d(4));
      await _launch(tester, app, AppRoutes.today);
      expect(find.byType(MinimumDayBanner), findsOneWidget);
      expect(
        find.text('Keep moving, even if today is smaller.'),
        findsOneWidget,
      );
      expect(find.text('Consistency beats intensity.'), findsNothing);
      await _close(tester);
    });

    testWidgets('Journal and History drop their intros (E45, E48)', (
      tester,
    ) async {
      _phone(tester);
      final app = _newApp();
      await _activeDay4(app);
      await _launch(tester, app, AppRoutes.journal);
      expect(find.text('JOURNAL'), findsOneWidget);
      expect(find.textContaining('A minute to look back'), findsNothing);
      expect(find.byTooltip('Reminders'), findsOneWidget, reason: 'kept');
      await _close(tester);
      await _launch(tester, app, AppRoutes.history);
      expect(find.text('ARC HISTORY'), findsOneWidget);
      expect(find.textContaining('Every climb you have made'), findsNothing);
      await _close(tester);
    });

    testWidgets('Habit Setup drops E8 and E9; E10 (class B) stays until '
        '13D', (tester) async {
      _phone(tester);
      final app = _newApp();
      await app.winterArc.beginSetup();
      await _launch(tester, app, AppRoutes.habitSetup);
      expect(find.text('Choose your habits'), findsOneWidget);
      expect(
        find.text('Pick the small daily actions you will show up for.'),
        findsNothing,
      );
      expect(find.textContaining('Arc begins when you confirm'), findsNothing);
      // Phase 13D: E10, the reorder hint, is in "About habit setup".
      expect(find.textContaining('Hold and drag'), findsNothing);
      await _tap(tester, find.byTooltip('About habit setup'));
      expect(
        find.text('Hold and drag a habit to put your habits in your order.'),
        findsOneWidget,
      );
      await _close(tester);
    });

    testWidgets('Insights keeps E44 and uses the shared empty state', (
      tester,
    ) async {
      _phone(tester);
      final app = _newApp();
      // Before any Arc has started: the shared empty state.
      at(app, _day1);
      await _launch(tester, app, AppRoutes.insights);
      expect(find.byType(InsightsScreen), findsOneWidget);
      expect(find.byType(EmptyStateView), findsOneWidget);
      expect(
        find.text('Insights appear once your first Winter Arc has started.'),
        findsOneWidget,
      );
      await _close(tester);

      await startRolling(app, _day1);
      final arc = await app.winterArc.currentSession();
      await liveDays(app, _d(1), _d(3));
      await app.reflections.save(
        sessionId: arc!.id,
        date: _d(3),
        draft: const ReflectionDraft(mood: Mood.good, win: 'Synthetic'),
      );
      at(app, _d(4));
      await _launch(tester, app, AppRoutes.insights);
      expect(find.byType(EmptyStateView), findsNothing);
      await showIn(
        tester,
        find.textContaining('Moods are shown exactly as you chose them.'),
      );
      expect(
        find.textContaining('Moods are shown exactly as you chose them.'),
        findsOneWidget,
      );
      await _close(tester);
    });
  });
}
