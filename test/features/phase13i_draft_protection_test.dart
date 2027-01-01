import 'dart:async';

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:nextrep/app/app.dart';
import 'package:nextrep/app/app_restart.dart';
import 'package:nextrep/app/arc_status.dart';
import 'package:nextrep/app/dependencies.dart';
import 'package:nextrep/app/draft_guard.dart';
import 'package:nextrep/app/open_water.dart';
import 'package:nextrep/core/database/app_database.dart';
import 'package:nextrep/core/time/local_date.dart';
import 'package:nextrep/data/drift_focus_guard_settings_repository.dart';
import 'package:nextrep/domain/focus_guard/focus_guard_platform.dart';
import 'package:nextrep/domain/focus_guard/focus_guard_service.dart';
import 'package:nextrep/domain/focus_guard/focus_guard_settings.dart';
import 'package:nextrep/domain/reminder/hydration_planner.dart';
import 'package:nextrep/domain/reminder/reminder_plan.dart';
import 'package:nextrep/domain/reminder/reminder_preferences.dart';
import 'package:nextrep/features/arc_pause/pause_sheet.dart';
import 'package:nextrep/features/arc_restart/delete_arc_screen.dart';
import 'package:nextrep/features/arc_restart/restart_screen.dart';
import 'package:nextrep/features/focus_guard/focus_guard_app_picker_screen.dart';
import 'package:nextrep/features/habit_setup/widgets/habit_form_sheet.dart';
import 'package:nextrep/features/habits/widgets/habit_edit_sheet.dart';
import 'package:nextrep/features/journal/widgets/reflection_editor.dart';
import 'package:nextrep/features/new_arc/new_arc_screen.dart';
import 'package:nextrep/features/reminders/active_hours_sheet.dart';
import 'package:nextrep/features/today/today_screen.dart';
import 'package:nextrep/features/weekly_focus/weekly_focus_sheet.dart';

import '../support/arcs.dart';
import '../support/clock_picker_checks.dart';
import '../support/fakes.dart';
import '../support/pause_support.dart';
import '../support/review_app.dart';
import '../support/review_db.dart';
import '../support/ui.dart';

/// Phase 13I-B, finding B-F1: "Open Water" never takes the user away from
/// unsaved input or a save in flight. The whole app, over its real router,
/// services and Drift; every value is synthetic.
///
/// Each editor is checked the same way ([_Harness.kept]): the same moment
/// with no request (the control), then three requests. The page, every text
/// and field on screen, the database and the scheduled reminders must stay
/// exactly as they were, and nothing may be left to navigate later.
final _day1 = LocalDate(2026, 9, 7);
final _water = find.byKey(const ValueKey(builtInWaterHabitId));

/// Holds or fails the next transactions at their commit, so a save can be
/// caught in flight.
final class _Commits extends QueryInterceptor {
  Completer<void>? hold;
  bool fail = false;

  /// While set, reads wait for it.
  Completer<void>? holdReads;

  @override
  Future<List<Map<String, Object?>>> runSelect(
    QueryExecutor executor,
    String statement,
    List<Object?> args,
  ) async {
    if (holdReads case final hold?) await hold.future;
    return super.runSelect(executor, statement, args);
  }

  @override
  Future<void> commitTransaction(TransactionExecutor inner) async {
    if (hold case final hold?) await hold.future;
    if (fail) throw StateError('synthetic storage failure');
    return super.commitTransaction(inner);
  }
}

class _Harness {
  _Harness(this.tester) {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    db = AppDatabase(NativeDatabase.memory().interceptWith(commits));
    addTearDown(db.close);
    app = TestApp(db, FakeClock(DateTime(2026, 9, 7, 9)));
    taps = StreamController<String?>.broadcast();
    addTearDown(taps.close);
  }

  final WidgetTester tester;
  final commits = _Commits();
  final scheduler = FakeReminderScheduler(granted: true);
  final files = FakeBackupFiles();
  final focusGuard = FakeFocusGuardPlatform(
    access: UsageAccess.granted,
    apps: const [
      LaunchableAppCandidate(packageName: 'synthetic.video', label: 'Video'),
      LaunchableAppCandidate(packageName: 'synthetic.chat', label: 'Chat'),
    ],
  );
  late final AppDatabase db;
  late final TestApp app;
  late final StreamController<String?> taps;

  Future<void> boot({String? payload}) async {
    tester.view
      ..physicalSize = const Size(1080, 2400)
      ..devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      reviewScope(
        db,
        app.clock,
        reminders: scheduler,
        focusGuard: focusGuard,
        overrides: [
          reminderTapsProvider.overrideWithValue(taps.stream),
          reminderLaunchPayloadProvider.overrideWith((ref) => payload),
          backupFilesProvider.overrideWithValue(files),
        ],
        child: const NextRepApp(),
      ),
    );
    await settle();
    await clearCelebrations(tester);
  }

  Future<void> settle() => tester.pumpAndSettle();

  Future<void> openWater([int times = 1]) async {
    for (var i = 0; i < times; i++) {
      taps.add(openWaterTapPayload);
    }
    await settle();
  }

  Future<void> back() async {
    await tester.binding.handlePopRoute();
    await settle();
  }

  ProviderContainer get container =>
      ProviderScope.containerOf(tester.element(find.byType(NextRepApp)));

  GoRouter get router =>
      GoRouter.of(tester.element(find.byType(Navigator).first));

  /// The page on top, pushed or not.
  String get location {
    final shown = router.routerDelegate.currentConfiguration;
    return switch (shown.last) {
      ImperativeRouteMatch(:final matches) => '${matches.uri}',
      _ => '${shown.uri}',
    };
  }

  /// Everything the user can read, type or choose on screen now.
  List<String> screen() => [
    location,
    for (final e in find.byType(RichText).hitTestable().evaluate())
      (e.widget as RichText).text.toPlainText(),
    for (final e in find.byType(EditableText).evaluate())
      'field: ${(e.widget as EditableText).controller.text}',
    for (final e in find.byType(RadioGroup<String>).evaluate())
      'choice: ${(e.widget as RadioGroup<String>).groupValue}',
    for (final e in find.byType(CheckboxListTile).evaluate())
      'checked: ${(e.widget as CheckboxListTile).value}',
    for (final e in find.byType(ChoiceChip).evaluate())
      'chip: ${(e.widget as ChoiceChip).selected}',
  ];

  Future<(DbSnapshot, List<String>, int)> durable() async => (
    await snapshotAll(db),
    [for (final r in scheduler.pending) '$r'],
    scheduler.scheduleCalls + scheduler.cancelCalls,
  );

  void expectSame(
    (DbSnapshot, List<String>, int) now,
    (DbSnapshot, List<String>, int) before,
  ) {
    expect(now.$1, before.$1, reason: 'database');
    expect(now.$2, before.$2, reason: 'reminders');
    expect(now.$3, before.$3, reason: 'reminder reconciliations');
  }

  /// The matched control: an editor left alone, then asked for Water.
  Future<void> kept(Finder editor) async {
    expect(editor, findsOneWidget);
    final screenBefore = screen();
    final before = await durable();
    await tester.pump(const Duration(seconds: 1));
    await settle();
    expect(screen(), screenBefore, reason: 'control: left alone');
    expectSame(await durable(), before);
    await openWater(3);
    await tester.pump(const Duration(seconds: 1));
    await settle();
    expect(editor, findsOneWidget);
    expect(screen(), screenBefore, reason: 'after Open Water');
    expectSame(await durable(), before);
    expect(container.read(waterRevealProvider).take(), isFalse);
  }

  /// Nothing dropped earlier comes back, and a new tap works.
  Future<void> thenWorks() async {
    final here = location;
    await tester.pump(const Duration(seconds: 5));
    await settle();
    expect(location, here, reason: 'a dropped request must not come back');
    expect(container.read(waterRevealProvider).take(), isFalse);
    await clearCelebrations(tester);
    await openWater();
    expect(location, '/today');
    expect(find.byType(TodayScreen).hitTestable(), findsOneWidget);
    expect(_water.hitTestable(), findsOneWidget);
  }

  Future<void> close() async {
    commits
      ..hold = null
      ..fail = false;
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 5));
  }

  // ---------------------------------------------------------------- editors

  Future<void> openHabitEdit() async {
    await chooseFromTodayMore(tester, 'Edit habits');
    await tapShown(tester, find.text('Water Intake').last);
    expect(find.byType(HabitEditSheet), findsOneWidget);
  }

  Future<void> draftHabitEdit() async {
    await openHabitEdit();
    await tester.enterText(find.byType(TextField).first, 'Draft water');
    await tester.tap(find.byTooltip('Increase Daily goal'));
    await settle();
  }

  Future<void> openFocus() async {
    await tapShown(tester, find.byKey(const ValueKey('today-weekly-focus')));
    expect(find.byType(WeeklyFocusSheet), findsOneWidget);
  }

  Future<void> draftFocus() async {
    await openFocus();
    await tapShown(tester, find.byKey(const ValueKey('weekly-focus-water')));
  }

  Future<void> draftJournal() async {
    await tester.tap(find.text('Journal'));
    await settle();
    final win = find.widgetWithText(TextField, 'One win today');
    await showIn(tester, win);
    await tester.enterText(win, 'Synthetic win');
    await settle();
  }

  Future<void> openCustomHabit() async {
    await continueEditing(tester);
    await tapShown(tester, find.text('Add Habit'));
    await tapShown(tester, find.text('Create your own'));
    expect(find.byType(HabitFormSheet), findsOneWidget);
  }

  Future<void> openActiveHours() async {
    await openFromSettings(tester, 'Hydration Coach');
    await tapShown(tester, find.text('Active hours'));
    expect(find.byType(ActiveHoursSheet), findsOneWidget);
  }

  /// Sets the open picker's hour in its keyboard entry, not confirmed.
  Future<void> enterHour(String hour) async {
    await toClockPickerKeyboardEntry(tester);
    await tester.enterText(
      find
          .descendant(of: anyClockPicker, matching: find.byType(TextField))
          .first,
      hour,
    );
    await settle();
  }

  Future<String> habitTitle(String id) async => (await app.tracking.today())
      .entries
      .firstWhere((e) => e.habit.id == id)
      .habit
      .title;
}

void main() {
  Future<_Harness> active(WidgetTester tester) async {
    final h = _Harness(tester);
    await startRolling(h.app, _day1);
    await h.boot();
    return h;
  }

  group('a habit edit', () {
    testWidgets('keeps the name and goal, and Save works once', (tester) async {
      final h = await active(tester);
      await h.draftHabitEdit();
      await h.kept(find.byType(HabitEditSheet));
      expect(find.widgetWithText(TextField, 'Draft water'), findsOneWidget);
      expect(find.text('9 glasses'), findsOneWidget);
      expect(await h.habitTitle('water'), 'Water Intake');
      final revisions = (await snapshotAll(h.db))['habit_revisions']!.length;
      await tapShown(tester, find.text('Save'));
      expect(h.location, '/today/habits');
      expect(await h.habitTitle('water'), 'Draft water');
      expect(
        (await snapshotAll(h.db))['habit_revisions'],
        hasLength(revisions + 1),
      );
      await h.thenWorks();
      await h.close();
    });

    testWidgets('Cancel still discards it, and stays on that page', (
      tester,
    ) async {
      final h = await active(tester);
      final before = await snapshotAll(h.db);
      await h.draftHabitEdit();
      await h.kept(find.byType(HabitEditSheet));
      await h.back();
      expect(find.byType(HabitEditSheet), findsNothing);
      expect(h.location, '/today/habits');
      expect(await snapshotAll(h.db), before);
      await h.thenWorks();
      await h.close();
    });

    testWidgets('a clock-time goal being picked is kept, then so is the '
        'picked goal', (tester) async {
      final h = _Harness(tester);
      at(h.app, _day1);
      await h.app.winterArc.beginSetup();
      await h.app.winterArc.setHabitEnabled('sleep_before', enabled: true);
      await h.app.winterArc.startWinterArc();
      await h.boot();
      await chooseFromTodayMore(tester, 'Edit habits');
      await tapShown(tester, find.text('Sleep Before Target').last);
      await tapShown(tester, find.text('Goal: before'));
      await h.enterHour('10');
      await h.kept(anyClockPicker);
      await tester.tap(find.text('OK'));
      await h.settle();
      expect(find.text('22:30'), findsOneWidget);
      await h.kept(find.byType(HabitEditSheet));
      await h.back();
      await h.thenWorks();
      await h.close();
    });

    testWidgets('an untouched sheet doesn’t block Open Water', (tester) async {
      final h = await active(tester);
      final before = await snapshotAll(h.db);
      await h.openHabitEdit();
      await h.openWater();
      expect(find.byType(HabitEditSheet), findsNothing);
      expect(h.location, '/today');
      expect(await snapshotAll(h.db), before);
      await h.close();
    });

    testWidgets('typed and put back is no draft', (tester) async {
      final h = await active(tester);
      await h.openHabitEdit();
      await tester.enterText(find.byType(TextField).first, 'Draft');
      await tester.enterText(find.byType(TextField).first, 'Water Intake');
      await h.openWater();
      expect(h.location, '/today');
      await h.close();
    });
  });

  group('habit setup', () {
    Future<_Harness> setup(WidgetTester tester) async {
      final h = _Harness(tester);
      at(h.app, _day1);
      await h.app.winterArc.beginSetup();
      await h.boot();
      return h;
    }

    testWidgets('a new custom habit is kept; adding it is still the '
        'user’s', (tester) async {
      final h = await setup(tester);
      final before = await snapshotAll(h.db);
      await h.openCustomHabit();
      await tester.enterText(
        find.widgetWithText(TextField, 'Name'),
        'Synthetic sketch',
      );
      await h.settle();
      await h.kept(find.byType(HabitFormSheet));
      expect(await snapshotAll(h.db), before);
      await tapShown(tester, find.text('Add habit'));
      final habits = await h.app.winterArc.setupHabits();
      expect(habits.last.title, 'Synthetic sketch');
      expect(h.location, '/setup');
      expect((await h.app.lifecycle.resolve()).active, isNull);
      await h.close();
    });

    testWidgets('Cancel adds nothing; a type alone is a draft too', (
      tester,
    ) async {
      final h = await setup(tester);
      final before = await snapshotAll(h.db);
      await h.openCustomHabit();
      await tapShown(tester, find.widgetWithText(ChoiceChip, 'Count'));
      await h.kept(find.byType(HabitFormSheet));
      await h.back();
      expect(h.location, '/setup');
      expect(await snapshotAll(h.db), before);
      // Nothing unsaved: Open Water leads to this state's home, as before.
      await h.openWater();
      expect(h.location, '/setup/saved');
      expect(await snapshotAll(h.db), before);
      await h.close();
    });

    testWidgets('removing a habit and Cancel Setup need their own answer', (
      tester,
    ) async {
      final h = await setup(tester);
      final before = await snapshotAll(h.db);
      await tapShown(tester, find.text('Cancel Setup'));
      expect(find.text('Cancel this setup?'), findsOneWidget);
      await h.openWater(3);
      expect(await snapshotAll(h.db), before);
      await h.close();
    });
  });

  group('reminders', () {
    testWidgets('a reminder time being picked is kept and not scheduled', (
      tester,
    ) async {
      final h = _Harness(tester);
      await startRolling(h.app, _day1);
      await h.app.reminderStore.save(
        ReminderPreferences.defaults.copyWith(dailyEnabled: true),
        at: h.app.clock.now(),
      );
      await h.boot();
      await openFromSettings(tester, 'Reminders');
      await tapShown(tester, find.text('Time').first);
      await h.enterHour('7');
      await h.kept(anyClockPicker);
      await tester.tap(find.text('OK'));
      await h.settle();
      expect((await h.app.reminderStore.load()).dailyTime.hour, 7);
      expect(h.location, '/settings/reminders');
      await h.thenWorks();
      await h.close();
    });

    testWidgets('a switch saves at once, as before, and isn’t a draft', (
      tester,
    ) async {
      final h = await active(tester);
      await openFromSettings(tester, 'Reminders');
      await tester.tap(find.byType(Switch).first);
      await h.settle();
      expect((await h.app.reminderStore.load()).dailyEnabled, isTrue);
      final before = await h.durable();
      await h.openWater();
      expect(h.location, '/today');
      expect((await h.durable()).$1, before.$1);
      expect((await h.durable()).$2, before.$2);
      await h.close();
    });

    testWidgets('active hours: the draft is kept, Cancel stores nothing', (
      tester,
    ) async {
      final h = await active(tester);
      final before = await snapshotAll(h.db);
      await h.openActiveHours();
      await tester.tap(find.byKey(const ValueKey('active-hours-start')));
      await h.settle();
      await h.enterHour('9');
      await h.kept(anyClockPicker);
      await tester.tap(find.text('OK'));
      await h.settle();
      await h.kept(find.byType(ActiveHoursSheet));
      await tester.tap(find.text('Cancel'));
      await h.settle();
      expect(await snapshotAll(h.db), before);
      expect(h.location, '/settings/hydration');
      await h.thenWorks();
      await h.close();
    });

    testWidgets('active hours: a save in flight settles where it was asked '
        'for', (tester) async {
      final h = _Harness(tester);
      await startRolling(h.app, _day1);
      await h.app.reminderStore.save(
        ReminderPreferences.defaults.copyWith(hydrationEnabled: true),
        at: h.app.clock.now(),
      );
      await h.boot();
      await h.openActiveHours();
      await tester.tap(find.byKey(const ValueKey('active-hours-start')));
      await h.settle();
      await h.enterHour('9');
      await tester.tap(find.text('OK'));
      await h.settle();
      final gate = Completer<void>();
      h.scheduler.scheduleGate = gate.future;
      await tester.tap(find.text('Save'));
      await tester.pump();
      expect(find.text('Saving…'), findsOneWidget);
      h.taps
        ..add(openWaterTapPayload)
        ..add(openWaterTapPayload);
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Saving…'), findsOneWidget);
      expect(h.location, '/settings/hydration');
      gate.complete();
      await h.settle();
      expect(find.byType(ActiveHoursSheet), findsNothing);
      expect(
        (await h.app.reminderStore.load()).hydrationWindow,
        isNot(HydrationWindow.defaults),
      );
      expect(h.location, '/settings/hydration');
      await h.thenWorks();
      await h.close();
    });
  });

  group('Weekly Focus', () {
    Future<int> rows(_Harness h) async =>
        (await snapshotAll(h.db))['weekly_focus']!.length;

    testWidgets('the choice stays; only Save stores it', (tester) async {
      final h = await active(tester);
      await h.draftFocus();
      await h.kept(find.byType(WeeklyFocusSheet));
      expect(await rows(h), 0);
      await tapShown(tester, find.text('Save focus'));
      expect(await rows(h), 1);
      await h.thenWorks();
      await h.close();
    });

    testWidgets('Close stores nothing', (tester) async {
      final h = await active(tester);
      await h.draftFocus();
      await h.kept(find.byType(WeeklyFocusSheet));
      await tester.tap(find.byTooltip('Close'));
      await h.settle();
      expect(await rows(h), 0);
      await h.thenWorks();
      await h.close();
    });

    testWidgets('a save in flight: one row, reported there', (tester) async {
      final h = await active(tester);
      await h.draftFocus();
      h.commits.hold = Completer<void>();
      await tester.tap(find.text('Save focus'));
      await tester.pump();
      expect(find.text('Saving…'), findsOneWidget);
      h.taps.add(openWaterTapPayload);
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Saving…'), findsOneWidget);
      h.commits.hold!.complete();
      h.commits.hold = null;
      await h.settle();
      expect(find.byType(WeeklyFocusSheet), findsNothing);
      expect(await rows(h), 1);
      expect(h.container.read(waterRevealProvider).take(), isFalse);
      await h.thenWorks();
      await h.close();
    });

    testWidgets('a failed save keeps its message and the draft', (
      tester,
    ) async {
      final h = await active(tester);
      await h.draftFocus();
      h.commits.fail = true;
      await tester.tap(find.text('Save focus'));
      await h.settle();
      h.commits.fail = false;
      await h.kept(find.byType(WeeklyFocusSheet));
      expect(await rows(h), 0);
      await tapShown(tester, find.text('Save focus'));
      expect(await rows(h), 1);
      await h.close();
    });
  });

  group('the Journal', () {
    testWidgets('text being written is kept; Save stores it once', (
      tester,
    ) async {
      final h = await active(tester);
      await h.draftJournal();
      await h.kept(find.byType(ReflectionEditor));
      expect(h.location, '/journal');
      expect((await snapshotAll(h.db))['daily_reflections'], isEmpty);
      await tapShown(tester, find.bySemanticsLabel(RegExp('Good')).first);
      await tapShown(tester, find.text('Save Reflection'));
      expect((await snapshotAll(h.db))['daily_reflections'], hasLength(1));
      expect(h.location, '/journal');
      await h.thenWorks();
      await h.close();
    });

    testWidgets('a refused save keeps its message and the text', (
      tester,
    ) async {
      final h = await active(tester);
      await h.draftJournal();
      await tapShown(tester, find.bySemanticsLabel(RegExp('Good')).first);
      h.commits.fail = true;
      await tapShown(tester, find.text('Save Reflection'));
      h.commits.fail = false;
      expect(find.byIcon(Icons.info_outline_rounded), findsWidgets);
      await h.kept(find.byType(ReflectionEditor));
      expect((await snapshotAll(h.db))['daily_reflections'], isEmpty);
      await h.close();
    });

    testWidgets('a draft left on its tab neither blocks Open Water nor is '
        'lost', (tester) async {
      final h = await active(tester);
      await h.draftJournal();
      await tester.tap(find.text('Today'));
      await h.settle();
      await h.openWater();
      expect(_water.hitTestable(), findsOneWidget);
      await tester.tap(find.text('Journal'));
      await h.settle();
      expect(find.widgetWithText(TextField, 'Synthetic win'), findsOneWidget);
      // And under a page opened from the Journal.
      await showIn(tester, find.byTooltip('Reminders'));
      await tester.tap(find.byTooltip('Reminders'));
      await h.settle();
      expect(h.location, '/settings/reminders');
      await h.openWater();
      expect(h.location, '/today');
      await tester.tap(find.text('Journal'));
      await h.settle();
      expect(find.widgetWithText(TextField, 'Synthetic win'), findsOneWidget);
      expect((await snapshotAll(h.db))['daily_reflections'], isEmpty);
      await h.close();
    });
  });

  group('confirmations are never answered', () {
    testWidgets('Restart: the typed word stays, nothing restarts', (
      tester,
    ) async {
      final h = await active(tester);
      final before = await snapshotAll(h.db);
      await chooseFromTodayMore(tester, 'Edit habits');
      await tapShown(tester, find.text('Restart with this setup'));
      final word = find.byKey(const ValueKey('restart-word'));
      await showIn(tester, word);
      await tester.enterText(word, 'RESTART');
      await h.settle();
      await h.kept(find.byType(RestartScreen));
      await h.back();
      expect(h.location, '/today/habits');
      expect(await snapshotAll(h.db), before);
      await h.thenWorks();
      await h.close();
    });

    testWidgets('Delete: the typed word stays, nothing is deleted', (
      tester,
    ) async {
      final h = _Harness(tester);
      await runFirstArc(h.app);
      final done = (await h.app.lifecycle.resolve()).latestCompleted!;
      await h.boot();
      final before = await snapshotAll(h.db);
      h.router.push<void>('/arc/${done.id}/delete');
      await h.settle();
      final word = find.byKey(const ValueKey('delete-word'));
      await showIn(tester, word);
      await tester.enterText(word, 'DELETE');
      await h.settle();
      await h.kept(find.byType(DeleteArcScreen));
      await tapShown(tester, find.text('Keep it'));
      expect(await snapshotAll(h.db), before);
      await h.close();
    });

    testWidgets('Pause: the sheet closes as Not now would, or its save '
        'settles first', (tester) async {
      final h = await active(tester);
      final before = await snapshotAll(h.db);
      Future<void> open() async {
        await chooseFromTodayMore(tester, 'Edit habits');
        await tapShown(tester, find.text('Pause Arc'));
        expect(find.byType(PauseArcSheet), findsOneWidget);
      }

      await open();
      await h.openWater(3);
      expect(await snapshotAll(h.db), before);
      expect(h.location, '/today');
      await open();
      h.commits.hold = Completer<void>();
      final pause = find.text('Pause from tomorrow');
      await tester.ensureVisible(pause);
      await h.settle();
      await tester.tap(pause);
      await tester.pump();
      h.taps.add(openWaterTapPayload);
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byType(PauseArcSheet), findsOneWidget);
      h.commits.hold!.complete();
      h.commits.hold = null;
      await h.settle();
      expect(find.byType(PauseArcSheet), findsNothing);
      expect(h.location, '/today/habits');
      expect((await snapshotAll(h.db))['arc_freezes'], hasLength(1));
      await h.close();
    });

    testWidgets('Restore: neither confirmation is answered; one that runs '
        'leaves nothing waiting for the restored data', (tester) async {
      final h = _Harness(tester);
      await startRolling(h.app, _day1);
      await completeHabit(h.app, builtInWaterHabitId);
      h.files.toPick = (await h.app.backup.export()).bytes;
      await h.boot();
      Future<void> open() async {
        await openFromSettings(tester, 'Data & Backup');
        await tapShown(tester, find.text('Restore Backup'));
      }

      final before = await snapshotAll(h.db);
      await open();
      await h.openWater(3);
      expect(await snapshotAll(h.db), before);
      expect(h.location, '/today');
      expect(find.byType(AlertDialog), findsNothing);

      await open();
      await tester.tap(find.text('Restore'));
      await h.settle();
      h.commits.hold = Completer<void>();
      await tester.tap(find.text('Replace Data'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      h.taps.add(openWaterTapPayload);
      await tester.pump(const Duration(milliseconds: 300));
      expect(h.location, '/settings/data');
      final epoch = h.container.read(appEpochProvider);
      h.commits.hold!.complete();
      h.commits.hold = null;
      await h.settle();
      expect(h.container.read(appEpochProvider), epoch + 1);
      expect(find.textContaining('Backup restored.'), findsOneWidget);
      expect(h.container.read(waterRevealProvider).take(), isFalse);
      expect(h.container.read(draftGuardProvider).isHeld, isFalse);
      await h.thenWorks();
      await h.close();
    });
  });

  group('other choices', () {
    testWidgets('Focus Guard: chosen apps and a typed budget', (tester) async {
      final h = _Harness(tester);
      await startRolling(h.app, _day1);
      await DriftFocusGuardSettingsRepository(h.db).save(
        const FocusGuardSettings(
          enabled: false,
          dailyBudgetMinutes: 60,
          selectedPackages: ['synthetic.chat'],
        ),
        at: h.app.clock.now(),
      );
      await h.boot();
      await openFromSettings(tester, 'Focus Guard');
      final before = await snapshotAll(h.db);
      await tapShown(tester, find.text('Combined daily budget'));
      await tester.enterText(find.byType(TextField), '75');
      await h.settle();
      await h.kept(find.byType(AlertDialog));
      await tester.tap(find.text('Cancel'));
      await h.settle();
      h.router.push<void>('/settings/focus-guard/apps');
      await h.settle();
      await tester.tap(find.text('Video'));
      await h.settle();
      await h.kept(find.byType(FocusGuardAppPickerScreen));
      expect(await snapshotAll(h.db), before);
      await h.back();
      await h.thenWorks();
      await h.close();
    });

    testWidgets('a new Arc’s kind, chosen but not created', (tester) async {
      final h = _Harness(tester);
      await runFirstArc(h.app);
      await h.boot();
      h.router.push<void>('/new-arc');
      await h.settle();
      await tapShown(tester, find.text('Rolling 92-Day Arc'));
      final before = await snapshotAll(h.db);
      await h.kept(find.byType(NewArcScreen));
      expect(await snapshotAll(h.db), before);
      await h.close();
    });
  });

  group('saves without an editor of their own', () {
    testWidgets('a habit edit in flight, then refused: said on its page', (
      tester,
    ) async {
      for (final fails in [false, true]) {
        final h = await active(tester);
        await h.draftHabitEdit();
        h.commits
          ..hold = Completer<void>()
          ..fail = fails;
        await tester.tap(find.text('Save'));
        await tester.pump(const Duration(milliseconds: 400));
        expect(h.container.read(draftGuardProvider).isHeld, isTrue);
        h.taps.add(openWaterTapPayload);
        await tester.pump(const Duration(milliseconds: 300));
        expect(h.location, '/today/habits');
        h.commits.hold!.complete();
        await tester.pump();
        h.commits.hold = null;
        await tester.pump(const Duration(milliseconds: 100));
        await tester.pump(const Duration(milliseconds: 400));
        h.commits.fail = false;
        expect(find.byType(SnackBar), findsOneWidget);
        await h.settle();
        expect(h.location, '/today/habits');
        expect(
          await h.habitTitle('water'),
          fails ? 'Water Intake' : 'Draft water',
        );
        expect(h.container.read(draftGuardProvider).isHeld, isFalse);
        await h.thenWorks();
        await h.close();
      }
    });

    test('the guard lets go whether a save succeeds or throws', () async {
      final guard = DraftGuard();
      expect(guard.isHeld, isFalse);
      final done = Completer<int>();
      final saving = guard.during(done.future);
      final failing = guard.during(Future<void>.error(StateError('synthetic')));
      expect(guard.isHeld, isTrue);
      await expectLater(failing, throwsStateError);
      expect(guard.isHeld, isTrue, reason: 'the other one still runs');
      done.complete(7);
      expect(await saving, 7);
      expect(guard.isHeld, isFalse);
    });
  });

  group('the request itself', () {
    testWidgets('dropped ones don’t queue: leaving by another way, turning '
        'the phone and coming back never navigate', (tester) async {
      final h = await active(tester);
      await h.draftHabitEdit();
      await h.openWater(5);
      tester.view.physicalSize = const Size(2400, 1080);
      await h.settle();
      expect(find.widgetWithText(TextField, 'Draft water'), findsOneWidget);
      await h.openWater();
      tester.view.physicalSize = const Size(1080, 2400);
      await h.settle();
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
      await h.settle();
      expect(find.widgetWithText(TextField, 'Draft water'), findsOneWidget);
      await h.back();
      await h.back();
      expect(h.location, '/today');
      await tester.tap(find.text('Journey'));
      await h.settle();
      expect(h.location, '/journey');
      await h.thenWorks();
      await h.close();
    });

    testWidgets('an editor opened while the arcs are being read is safe too', (
      tester,
    ) async {
      final h = await active(tester);
      await h.openHabitEdit();
      h.commits.holdReads = Completer<void>();
      h.taps.add(openWaterTapPayload);
      await tester.pump(); // Nothing unsaved yet: the tap is being resolved.
      await tester.enterText(find.byType(TextField).first, 'Draft water');
      h.commits.holdReads!.complete();
      h.commits.holdReads = null;
      await h.settle();
      expect(find.widgetWithText(TextField, 'Draft water'), findsOneWidget);
      expect(h.location, '/today/habits');
      await h.close();
    });

    testWidgets('a sheet being cancelled no longer blocks', (tester) async {
      final h = await active(tester);
      await h.draftHabitEdit();
      await tester.binding.handlePopRoute();
      await tester.pump();
      expect(find.byType(HabitEditSheet), findsOneWidget, reason: 'closing');
      await h.openWater();
      expect(h.location, '/today');
      await h.close();
    });

    testWidgets('under reduced motion', (tester) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      final h = await active(tester);
      await h.draftFocus();
      await h.kept(find.byType(WeeklyFocusSheet));
      await h.back();
      await h.thenWorks();
      await h.close();
    });

    testWidgets('a reload or an ended Arc drops the editor as before, and '
        'nothing navigates for the old request', (tester) async {
      final h = await active(tester);
      await h.draftHabitEdit();
      await h.openWater(2);
      h.container.read(appEpochProvider.notifier).restart();
      await h.settle();
      expect(find.byType(HabitEditSheet), findsNothing);
      expect(h.container.read(draftGuardProvider).isHeld, isFalse);
      expect(h.container.read(waterRevealProvider).take(), isFalse);
      await h.thenWorks();

      await h.draftHabitEdit();
      await h.openWater(2);
      at(h.app, _day1.addDays(92));
      await h.container.read(arcResolutionProvider.notifier).reconcile();
      await h.settle();
      expect(h.location, startsWith('/arc/'));
      expect(h.container.read(draftGuardProvider).isHeld, isFalse);
      expect(h.container.read(waterRevealProvider).take(), isFalse);
      await h.openWater();
      expect(h.location, startsWith('/arc/'), reason: 'no active Arc');
      await h.close();
    });

    testWidgets('Water off: an editor is kept, then Today opens as it is', (
      tester,
    ) async {
      final h = await active(tester);
      await (h.db.update(h.db.habits)..where((r) => r.id.equals('water')))
          .write(const HabitsCompanion(enabled: Value(false)));
      await chooseFromTodayMore(tester, 'Edit habits');
      await tapShown(tester, find.text('Workout').last);
      await tester.enterText(find.byType(TextField).first, 'Draft workout');
      await h.settle();
      await h.kept(find.byType(HabitEditSheet));
      await h.back();
      final before = await snapshotAll(h.db);
      await h.openWater();
      expect(h.location, '/today');
      expect(await snapshotAll(h.db), before);
      await h.close();
    });

    testWidgets('a cold start by Open Water is never blocked', (tester) async {
      final h = _Harness(tester);
      await startRolling(h.app, _day1);
      await h.boot(payload: openWaterTapPayload);
      expect(h.location, '/today');
      expect(_water.hitTestable(), findsOneWidget);
      await h.close();
    });
  });

  /// Not changed here, and recorded as its own finding: a tapped reminder
  /// or Focus Guard nudge still leaves an unsaved edit, as in v1.3.0.
  testWidgets('reminder and Focus Guard taps behave as before', (tester) async {
    for (final payload in [
      ReminderKind.hydration.payload,
      focusGuardTapPayload,
    ]) {
      final h = await active(tester);
      final before = await snapshotAll(h.db);
      await h.draftHabitEdit();
      h.taps.add(payload);
      await h.settle();
      expect(h.location, '/today');
      expect(find.byType(HabitEditSheet), findsNothing);
      expect(await snapshotAll(h.db), before);
      await h.close();
    }
  });
}
