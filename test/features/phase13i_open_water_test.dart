import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nextrep/app/app.dart';
import 'package:nextrep/app/dependencies.dart';
import 'package:nextrep/app/open_water.dart';
import 'package:nextrep/app/router/app_router.dart';
import 'package:nextrep/core/time/local_date.dart';
import 'package:nextrep/domain/habit/habit_edit.dart';
import 'package:nextrep/domain/habit/setup_habit_rules.dart';
import 'package:nextrep/domain/habit/habit.dart';
import 'package:nextrep/domain/progress/habit_progress_rules.dart';
import 'package:nextrep/domain/reminder/hydration_planner.dart';
import 'package:nextrep/domain/reminder/reminder_plan.dart';
import 'package:nextrep/features/celebration/celebration_cards.dart';
import 'package:nextrep/features/habit_setup/habit_setup_screen.dart';
import 'package:nextrep/features/habit_setup/saved_setup_screen.dart';
import 'package:nextrep/features/habits/widgets/habit_edit_sheet.dart';
import 'package:nextrep/features/onboarding/onboarding_screen.dart';
import 'package:nextrep/features/settings/settings_hub_screen.dart';
import 'package:nextrep/features/today/today_screen.dart';
import 'package:nextrep/features/today/widgets/habit_progress_tile.dart';
import 'package:nextrep/features/weekly_focus/weekly_focus_sheet.dart';

import '../support/arcs.dart';
import '../support/fakes.dart';
import '../support/pause_support.dart';
import '../support/review_app.dart';
import '../support/review_db.dart';
import '../support/ui.dart';

/// Phase 13I-B: "Open Water" on the NextRep Water widget, from the tap's
/// payload on (the Android side is OpenWaterTest.kt). The whole app over
/// the real router, services and Drift: it opens Today, brings the
/// existing Water card into view once, and writes nothing an ordinary
/// opening wouldn't. All data is synthetic.
final _day1 = LocalDate(2026, 9, 7);
final _water = find.byKey(const ValueKey(builtInWaterHabitId));

void main() {
  late TestApp app;
  late StreamController<String?> taps;

  /// Called in each test's body: Drift must live in its fake-async zone.
  void newApp() {
    final db = memoryDatabase();
    addTearDown(db.close);
    app = TestApp(db, FakeClock(DateTime(2026, 9, 7)));
    taps = StreamController<String?>.broadcast();
    addTearDown(taps.close);
  }

  void phone(WidgetTester tester, {double text = 1}) {
    tester.view
      ..physicalSize = const Size(1080, 2400)
      ..devicePixelRatio = 3;
    tester.platformDispatcher.textScaleFactorTestValue = text;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  }

  /// The app as a tap (or nothing) cold-starts it: the real boot location.
  Future<void> boot(
    WidgetTester tester, {
    String? payload,
    double text = 1,
    FakeReminderScheduler? reminders,
  }) async {
    phone(tester, text: text);
    await tester.pumpWidget(
      reviewScope(
        app.db,
        app.clock,
        reminders: reminders,
        overrides: [
          reminderTapsProvider.overrideWithValue(taps.stream),
          reminderLaunchPayloadProvider.overrideWith((ref) => payload),
        ],
        child: const NextRepApp(),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> tapOpenWater(WidgetTester tester) async {
    taps.add(openWaterTapPayload);
    await tester.pumpAndSettle();
  }

  Future<void> done(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 5));
  }

  /// Twelve habits, the most an Arc can have, with Water last.
  Future<void> twelveWithWaterLast() async {
    at(app, _day1);
    await app.winterArc.beginSetup();
    var habits = await app.winterArc.setupHabits();
    for (var i = habits.length; i < SetupHabitRules.maxHabits; i++) {
      await app.winterArc.addCustomHabit(
        HabitDraft(
          title: 'Synthetic habit $i',
          iconKey: HabitIconKeys.fallback,
          type: HabitType.binary,
          target: 1,
          minimumTarget: 1,
        ),
      );
    }
    habits = await app.winterArc.setupHabits();
    expect(habits, hasLength(12));
    await app.winterArc.reorderSetupHabits([
      for (final h in habits)
        if (h.id != builtInWaterHabitId) h.id,
      builtInWaterHabitId,
    ]);
    await app.winterArc.startWinterArc();
  }

  double offset(WidgetTester tester) => tester
      .state<ScrollableState>(
        find
            .descendant(
              of: find.byType(TodayScreen),
              matching: find.byType(Scrollable),
            )
            .first,
      )
      .position
      .pixels;

  /// The card is whole between the status bar and the navigation bar, and
  /// centred there unless Today can't scroll that far.
  void expectWaterInView(WidgetTester tester) {
    expect(_water, findsOneWidget);
    final card = tester.getRect(_water);
    final bar = tester.getRect(find.byType(NavigationBar));
    expect(card.top, greaterThanOrEqualTo(0));
    expect(card.bottom, lessThanOrEqualTo(bar.top));
    expect(_water.hitTestable(), findsOneWidget);
    final position = tester
        .state<ScrollableState>(
          find
              .descendant(
                of: find.byType(TodayScreen),
                matching: find.byType(Scrollable),
              )
              .first,
        )
        .position;
    if (position.pixels < position.maxScrollExtent - 1) {
      // Measured while Today's opening reveal still rises a few pixels.
      expect(card.center.dy, closeTo(bar.top / 2, 16));
    }
  }

  group('reveals the Water card', () {
    for (final text in [1.0, 2.0]) {
      testWidgets('last of 12 habits, cold and warm, at ${text}x text', (
        tester,
      ) async {
        newApp();
        await twelveWithWaterLast();
        await boot(tester, payload: openWaterTapPayload, text: text);
        expect(find.byType(TodayScreen), findsOneWidget);
        expectWaterInView(tester);
        expect(offset(tester), greaterThan(0));
        await done(tester);
      });
    }

    testWidgets('an ordinary launch stays at the top', (tester) async {
      newApp();
      await twelveWithWaterLast();
      await boot(tester);
      expect(offset(tester), 0);
      expect(_water.hitTestable(), findsNothing);
      await tapOpenWater(tester);
      expectWaterInView(tester);
      await done(tester);
    });

    testWidgets('once per tap: not after a tab change, a log, a rotation, a '
        'refresh or a resume', (tester) async {
      newApp();
      await twelveWithWaterLast();
      await boot(tester, payload: openWaterTapPayload);
      Future<void> toTop() async {
        await tester.fling(
          find.byType(TodayScreen),
          const Offset(0, 3000),
          4000,
        );
        await tester.pumpAndSettle();
        expect(offset(tester), 0);
      }

      await toTop();
      await tester.tap(find.text('Journey'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Today'));
      await tester.pumpAndSettle();
      expect(offset(tester), 0, reason: 'tab change');
      await app.tracking.perform(
        habitId: builtInWaterHabitId,
        action: HabitAction.increment,
        date: _day1,
      );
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
      await tester.pumpAndSettle();
      expect(offset(tester), 0, reason: 'resume');
      tester.view.physicalSize = const Size(2400, 1080);
      await tester.pumpAndSettle();
      tester.view.physicalSize = const Size(1080, 2400);
      await tester.pumpAndSettle();
      expect(offset(tester), 0, reason: 'rotation');
      // Another tap is another request; several at once are one place.
      for (var i = 0; i < 4; i++) {
        taps.add(openWaterTapPayload);
      }
      await tester.pumpAndSettle();
      expectWaterInView(tester);
      await done(tester);
    });

    testWidgets('at once under reduced motion', (tester) async {
      newApp();
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      await twelveWithWaterLast();
      await boot(tester);
      taps.add(openWaterTapPayload);
      double? moved;
      // Whatever frame first scrolls, it lands there: no frame between.
      for (var i = 0; i < 30; i++) {
        await tester.pump(const Duration(milliseconds: 16));
        final now = offset(tester);
        if (now == 0) continue;
        moved ??= now;
        expect(now, moved);
      }
      expect(moved, isNotNull);
      expectWaterInView(tester);
      await done(tester);
    });
  });

  group('without a Water card it only navigates', () {
    testWidgets('Water off', (tester) async {
      newApp();
      at(app, _day1);
      await app.winterArc.beginSetup();
      await app.winterArc.startWinterArc();
      await app.tracking.editHabit(
        habitId: builtInWaterHabitId,
        edit: const HabitEdit(enabled: false),
        date: _day1,
      );
      at(app, _day1.addDays(1));
      final before = await snapshotAll(app.db);
      await boot(tester, payload: openWaterTapPayload);
      expect(find.byType(TodayScreen), findsOneWidget);
      expect(_water, findsNothing);
      expect(await snapshotAll(app.db), before);
      await done(tester);
    });

    testWidgets('Water never in the Arc; nothing waits for a later one', (
      tester,
    ) async {
      newApp();
      at(app, _day1);
      await app.winterArc.beginSetup();
      await app.winterArc.deleteSetupHabit(builtInWaterHabitId);
      await app.winterArc.startWinterArc();
      await boot(tester, payload: openWaterTapPayload);
      expect(find.byType(TodayScreen), findsOneWidget);
      expect(_water, findsNothing);
      expect(offset(tester), 0);
      await done(tester);
    });

    testWidgets('a paused date shows the paused Arc, still paused', (
      tester,
    ) async {
      newApp();
      final arc = await startRolling(app, _day1);
      await pauseServiceOf(app)
          .pause(sessionId: arc.id, frozenFrom: _day1.addDays(1));
      at(app, _day1.addDays(2));
      final before = await snapshotAll(app.db);
      await boot(tester, payload: openWaterTapPayload);
      expect(find.byType(TodayScreen), findsOneWidget);
      expect(find.byType(HabitProgressTile), findsNothing);
      expect(await snapshotAll(app.db), before);
      await done(tester);
    });

    testWidgets('no Arc, a setup and a completed Arc open their home', (
      tester,
    ) async {
      newApp();
      await boot(tester, payload: openWaterTapPayload);
      expect(find.byType(OnboardingScreen), findsOneWidget);
      await done(tester);
      await tester.pumpWidget(const SizedBox());

      at(app, _day1);
      await app.winterArc.beginSetup();
      final before = await snapshotAll(app.db);
      await boot(tester, payload: openWaterTapPayload);
      expect(find.byType(SavedSetupScreen), findsOneWidget);
      await tapOpenWater(tester);
      expect(find.byType(SavedSetupScreen), findsOneWidget);
      expect(await snapshotAll(app.db), before, reason: 'no Arc started');
      await done(tester);
    });
  });

  group('from another place it does what a tapped reminder does', () {
    /// Opens [place], then taps "Open Water" and, in a second run of the
    /// same state, a hydration reminder: both leave the same screen.
    Future<void> compare(
      WidgetTester tester,
      Future<void> Function() place,
      void Function() gone, {
      bool overToday = false,
    }) async {
      newApp();
      await startRolling(app, _day1);
      final before = await snapshotAll(app.db);
      for (final payload in [
        openWaterTapPayload,
        ReminderKind.hydration.payload,
      ]) {
        await boot(tester);
        await clearCelebrations(tester);
        await place();
        taps.add(payload);
        await tester.pumpAndSettle();
        if (!overToday) {
          expect(find.byType(TodayScreen).hitTestable(), findsOneWidget);
        }
        gone();
        await done(tester);
        expect(await snapshotAll(app.db), before, reason: '$payload wrote');
      }
    }

    testWidgets('another tab', (tester) async {
      await compare(tester, () async {
        await tester.tap(find.text('Journal'));
        await tester.pumpAndSettle();
      }, () {});
    });

    testWidgets('a full-screen route', (tester) async {
      await compare(
        tester,
        () => openSettingsHub(tester),
        () => expect(find.byType(SettingsHubScreen), findsNothing),
      );
    });

    // 13I-B correction B-F1: this test used to expect Open Water to drop the
    // draft, as a reminder does. It is kept now; a reminder is unchanged.
    // Every editor: phase13i_draft_protection_test.dart.
    testWidgets('except over an unsaved habit edit, which stays', (
      tester,
    ) async {
      newApp();
      await startRolling(app, _day1);
      final before = await snapshotAll(app.db);
      for (final (payload, kept) in [
        (openWaterTapPayload, true),
        (ReminderKind.hydration.payload, false),
      ]) {
        await boot(tester);
        await clearCelebrations(tester);
        await chooseFromTodayMore(tester, 'Edit habits');
        final edit = find.text('Water Intake').last;
        await tester.ensureVisible(edit);
        await tester.pumpAndSettle();
        await tester.tap(edit);
        await tester.pumpAndSettle();
        expect(find.byType(HabitEditSheet), findsOneWidget);
        await tester.enterText(find.byType(TextField).first, 'Draft name');
        await tester.pump();
        taps.add(payload);
        await tester.pumpAndSettle();
        final draft = find.widgetWithText(TextField, 'Draft name');
        expect(draft, kept ? findsOneWidget : findsNothing);
        expect(
          find.byType(TodayScreen).hitTestable(),
          kept ? findsNothing : findsOneWidget,
        );
        await done(tester);
        expect(await snapshotAll(app.db), before, reason: '$payload wrote');
      }
    });

    testWidgets('a sheet open over Today, with an unsaved Weekly Focus '
        'choice: it stays open with the choice, unsaved', (tester) async {
      final choice = find.byKey(const ValueKey('weekly-focus-water'));
      await compare(
        tester,
        () async {
          final row = find.byKey(const ValueKey('today-weekly-focus'));
          await tester.ensureVisible(row);
          await tester.pumpAndSettle();
          await tester.tap(row);
          await tester.pumpAndSettle();
          await tester.ensureVisible(choice);
          await tester.pumpAndSettle();
          await tester.tap(choice);
          await tester.pumpAndSettle();
        },
        () => expect(find.byType(WeeklyFocusSheet), findsOneWidget),
        overToday: true,
      );
    });
  });

  testWidgets('Habit Setup with nothing unsaved leads to the saved setup, and '
      'no Arc starts', (tester) async {
    newApp();
    at(app, _day1);
    await app.winterArc.beginSetup();
    final before = await snapshotAll(app.db);
    for (final payload in [
      openWaterTapPayload,
      ReminderKind.hydration.payload,
    ]) {
      await boot(tester);
      await continueEditing(tester);
      expect(find.byType(HabitSetupScreen), findsOneWidget);
      taps.add(payload);
      await tester.pumpAndSettle();
      expect(find.byType(SavedSetupScreen), findsOneWidget);
      expect(await snapshotAll(app.db), before);
      await done(tester);
    }
  });

  testWidgets('a celebration waiting is shown once, not lost or repeated', (
    tester,
  ) async {
    newApp();
    await startRolling(app, _day1);
    await boot(tester);
    await clearCelebrations(tester);
    // The last habits of a Perfect Day, logged in the app.
    await completeAll(app);
    await app.achievements.reconcile();
    await tapOpenWater(tester);
    final shown = find.byType(CelebrationCard).evaluate().length;
    await clearCelebrations(tester);
    await tapOpenWater(tester);
    expect(find.byType(CelebrationCard), findsNothing);
    expect(shown, lessThanOrEqualTo(1));
    await done(tester);
  });

  group('writes nothing (matched control)', () {
    Future<void> lived() async {
      await startRolling(app, _day1);
      await liveDays(app, _day1, _day1.addDays(2));
      at(app, _day1.addDays(3));
      for (var i = 0; i < 3; i++) {
        await app.tracking.perform(
          habitId: builtInWaterHabitId,
          action: HabitAction.increment,
          date: app.clock.today(),
        );
      }
    }

    /// Every table after one run of [open], and what was scheduled.
    Future<(DbSnapshot, int, List<String>)> run(
      WidgetTester tester,
      Future<void> Function(FakeReminderScheduler scheduler) open,
    ) async {
      final scheduler = FakeReminderScheduler(granted: true);
      await open(scheduler);
      await clearCelebrations(tester);
      await done(tester);
      return (
        await snapshotAll(app.db),
        scheduler.scheduleCalls + scheduler.cancelCalls,
        [for (final r in scheduler.pending) '$r'],
      );
    }

    testWidgets('a cold start by Open Water equals an ordinary one', (
      tester,
    ) async {
      newApp();
      await lived();
      final start = await snapshotAll(app.db);
      final a = await run(tester, (s) => boot(tester, reminders: s));
      final b = await run(
        tester,
        (s) => boot(tester, reminders: s, payload: openWaterTapPayload),
      );
      expect(a.$1, start);
      expect(b.$1, start);
      expect(b.$2, a.$2, reason: 'reminder reconciliations');
      expect(b.$3, a.$3);
    });

    testWidgets('twenty warm taps write and schedule nothing', (tester) async {
      newApp();
      await lived();
      final start = await snapshotAll(app.db);
      final scheduler = FakeReminderScheduler(granted: true);
      await boot(tester, reminders: scheduler);
      final calls = scheduler.scheduleCalls + scheduler.cancelCalls;
      for (var i = 0; i < 20; i++) {
        taps.add(openWaterTapPayload);
        await tester.pump(const Duration(milliseconds: 40));
      }
      await tester.pumpAndSettle();
      expect(await snapshotAll(app.db), start);
      expect(scheduler.scheduleCalls + scheduler.cancelCalls, calls);
      // The control is not blind: a glass in the app does change storage.
      await clearCelebrations(tester);
      await app.tracking.perform(
        habitId: builtInWaterHabitId,
        action: HabitAction.increment,
        date: app.clock.today(),
      );
      expect(await snapshotAll(app.db), isNot(start));
      await done(tester);
    });
  });

  test('the payload is no reminder’s and no Focus Guard nudge’s', () {
    expect(ReminderKind.fromPayload(openWaterTapPayload), isNull);
    expect(AppRoutes.today, isNot(openWaterTapPayload));
  });
}
