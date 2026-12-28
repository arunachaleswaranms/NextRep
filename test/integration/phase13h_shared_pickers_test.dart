import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nextrep/app/router/app_router.dart';
import 'package:nextrep/core/time/local_date.dart';
import 'package:nextrep/domain/habit/habit.dart';
import 'package:nextrep/domain/reminder/reminder_preferences.dart';
import 'package:nextrep/domain/winter_arc/winter_arc_session.dart';
import 'package:nextrep/features/habit_setup/widgets/habit_form_sheet.dart';
import 'package:nextrep/features/habits/widgets/habit_edit_sheet.dart';
import 'package:nextrep/features/reminders/active_hours_sheet.dart';
import 'package:nextrep/shared/widgets/clock_time_picker.dart';

import '../support/clock_picker_checks.dart';
import '../support/fakes.dart';
import '../support/layouts.dart';
import '../support/review_app.dart';
import '../support/review_db.dart';
import '../support/ui.dart';

/// Phase 13H final corrections, H4 (finding 13H-A11Y-4): every other
/// screen that asks for a time now uses the app's adaptive time picker
/// ([showClockTimePicker], moved to `lib/shared/widgets` for them).
///
/// The H1–H3 cycle found that Material's own picker on these screens was
/// taller than a small landscape phone (568 × 320) at every text size:
/// its Cancel, OK and keyboard toggle were drawn but no tap reached them.
/// There are six picker actions on the four screens:
///
/// * the habit editor's "Goal: before" (a clock-time habit's goal);
/// * habit setup's "Goal: before" (a new "Before a time" habit);
/// * the Reminders screen's daily reminder time and evening reflection
///   time (no heading of their own: Material's);
/// * Hydration Coach's active hours, Start ("Active from") and End
///   ("Active until").
///
/// Each is opened from its real screen, over the real Drift database,
/// with the real Roboto font ([loadRealFonts]). The checks are the
/// bedtime picker's (`test/support/clock_picker_checks.dart`), with each
/// screen's own heading; what each screen does with the time it gets back
/// (validation, the draft, the save, the reminders scheduled) is checked
/// against the screen as it was. All data synthetic.

final _day1 = LocalDate(2028, 1, 5);

/// What a screen's picker action is, how to reach it, and what it shows.
final class _Action {
  const _Action({
    required this.name,
    required this.heading,
    required this.open,
    required this.value,
  });

  final String name;

  /// The heading the screen passes; null for Material's own.
  final String? heading;

  /// Opens the app on the screen and taps the control that opens the
  /// picker. Returns what the test needs to look at afterwards.
  final Future<_Env> Function(WidgetTester tester, {bool granted}) open;

  /// The value the screen shows for this time (its draft or its stored
  /// setting), read from the screen.
  final String Function(WidgetTester tester) value;

  /// The heading drawn in [mode]: the screen's, else Material's ("Select
  /// time" on the dial, "Enter time" when typing).
  String headingIn(ClockPickerMode mode) =>
      heading ?? (mode == ClockPickerMode.dial ? 'Select time' : 'Enter time');
}

typedef _Env = ({TestApp app, FakeReminderScheduler scheduler});

/// A fresh app over a new in-memory database, Sleep Before Target on.
Future<_Env> _launch(
  WidgetTester tester,
  String route, {
  bool started = true,
  bool granted = false,
  Future<void> Function(TestApp app)? seed,
}) async {
  final db = memoryDatabase();
  addTearDown(db.close);
  final scheduler = FakeReminderScheduler(granted: granted);
  final app = TestApp(
    db,
    FakeClock(DateTime(2027, 7, 1)),
    scheduler: scheduler,
  );
  at(app, _day1);
  await app.winterArc.beginSetup();
  if (started) {
    await app.winterArc.setHabitEnabled('sleep_before', enabled: true);
    await app.winterArc.startWinterArc();
  }
  await seed?.call(app);
  await tester.pumpWidget(
    reviewApp(db, app.clock, route, reminders: scheduler),
  );
  await tester.pumpAndSettle();
  await clearCelebrations(tester);
  return (app: app, scheduler: scheduler);
}

/// Brings [finder] into view (scrolling its own scrollable) and taps it.
Future<void> _tapIn(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Finder _inSheet(Type sheet, Finder finder) =>
    find.descendant(of: find.byType(sheet), matching: finder);

/// The trailing value of the list tile titled [title] in [sheet].
String _tileValue(WidgetTester tester, Type sheet, String title) {
  final tile = tester.widget<ListTile>(
    find
        .ancestor(
          of: _inSheet(sheet, find.text(title)),
          matching: find.byType(ListTile),
        )
        .first,
  );
  return (tile.trailing! as Text).data!;
}

/// The last text in the widget found by [row] (a settings row's value).
String _rowValue(WidgetTester tester, Finder row) => tester
    .widgetList<Text>(find.descendant(of: row, matching: find.byType(Text)))
    .last
    .data!;

Future<void> _enableReminders(TestApp app) async {
  final prefs = await app.reminderStore.load();
  await app.reminderStore.save(
    prefs.copyWith(dailyEnabled: true, reflectionEnabled: true),
    at: app.clock.now(),
  );
}

/// The Reminders screen's "Time" row of the card titled [title], found by
/// the label it is read with ("Daily reminder time, 8:00 PM").
Finder _reminderTimeRow(String title) => find.byWidgetPredicate(
  (w) =>
      w is Semantics &&
      (w.properties.label?.startsWith('$title time, ') ?? false),
  description: '$title time row',
);

final _habitEditor = _Action(
  name: 'habit editor, Goal: before',
  heading: 'Goal: before',
  open: (tester, {granted = false}) async {
    final env = await _launch(tester, AppRoutes.habits, granted: granted);
    await tapShown(tester, find.text('Sleep Before Target'));
    expect(find.byType(HabitEditSheet), findsOneWidget);
    await _tapIn(tester, _inSheet(HabitEditSheet, find.text('Goal: before')));
    return env;
  },
  value: (tester) => _tileValue(tester, HabitEditSheet, 'Goal: before'),
);

final _habitSetup = _Action(
  name: 'habit setup, Goal: before',
  heading: 'Goal: before',
  open: (tester, {granted = false}) async {
    final env = await _launch(
      tester,
      AppRoutes.habitSetup,
      started: false,
      granted: granted,
    );
    await tapShown(tester, find.text('Add Habit'));
    await tester.scrollUntilVisible(
      find.text('Create your own'),
      150,
      scrollable: find.byType(Scrollable).last,
    );
    await _tapIn(tester, find.text('Create your own'));
    expect(find.byType(HabitFormSheet), findsOneWidget);
    await _tapIn(
      tester,
      _inSheet(
        HabitFormSheet,
        find.widgetWithText(ChoiceChip, 'Before a time'),
      ),
    );
    await _tapIn(tester, _inSheet(HabitFormSheet, find.text('Goal: before')));
    return env;
  },
  value: (tester) => _tileValue(tester, HabitFormSheet, 'Goal: before'),
);

_Action _reminder(String title) => _Action(
  name: 'Reminders, $title time',
  heading: null,
  open: (tester, {granted = false}) async {
    final env = await _launch(
      tester,
      AppRoutes.reminders,
      granted: granted,
      seed: _enableReminders,
    );
    await tapShown(tester, _reminderTimeRow(title));
    return env;
  },
  value: (tester) => _rowValue(tester, _reminderTimeRow(title)),
);

final _dailyReminder = _reminder('Daily reminder');
final _reflectionReminder = _reminder('Evening reflection');

_Action _activeHours(String name, String key, String heading) => _Action(
  name: 'active hours, $name',
  heading: heading,
  open: (tester, {granted = false}) async {
    final env = await _launch(
      tester,
      AppRoutes.hydrationCoach,
      granted: granted,
    );
    await tapShown(tester, find.text('Active hours'));
    expect(find.byType(ActiveHoursSheet), findsOneWidget);
    await _tapIn(tester, find.byKey(ValueKey(key)));
    return env;
  },
  value: (tester) => _rowValue(tester, find.byKey(ValueKey(key))),
);

final _activeStart = _activeHours(
  'Start',
  'active-hours-start',
  ActiveHoursCopy.startPicker,
);
final _activeEnd = _activeHours(
  'End',
  'active-hours-end',
  ActiveHoursCopy.endPicker,
);

final _actions = [
  _habitEditor,
  _habitSetup,
  _dailyReminder,
  _reflectionReminder,
  _activeStart,
  _activeEnd,
];

typedef _Config = ({
  String name,
  Size size,
  double text,
  FakeAccessibilityFeatures? a11y,
  ClockPickerMode? mode,
});

/// The H4 matrix. [_Config.mode] is set where the picker is fixed for
/// every heading: compact on the small landscape phone (the finding),
/// the dial on a large portrait or landscape screen at 1×. Elsewhere it
/// depends on the heading's length and is held only to "whichever opens
/// fits".
final List<_Config> _configs = [
  for (final text in [1.0, 1.3, 2.0])
    (
      name: 'small phone landscape 568 × 320, ${text}x',
      size: const Size(568, 320),
      text: text,
      a11y: null,
      mode: ClockPickerMode.compact,
    ),
  for (final size in [const Size(640, 360), const Size(800, 360)])
    for (final text in [1.0, 1.3, 2.0])
      (
        name:
            'landscape ${size.width.toInt()} × ${size.height.toInt()}, '
            '${text}x',
        size: size,
        text: text,
        a11y: null,
        mode: null,
      ),
  (
    name: 'phone portrait 360 × 800, 1x',
    size: const Size(360, 800),
    text: 1,
    a11y: null,
    mode: ClockPickerMode.dial,
  ),
  (
    name: 'phone portrait 360 × 800, 2x',
    size: const Size(360, 800),
    text: 2,
    a11y: null,
    mode: null,
  ),
  (
    name: 'large portrait 412 × 915, 1x',
    size: const Size(412, 915),
    text: 1,
    a11y: null,
    mode: ClockPickerMode.dial,
  ),
  (
    name: 'large landscape 1280 × 800, 1x',
    size: const Size(1280, 800),
    text: 1,
    a11y: null,
    mode: ClockPickerMode.dial,
  ),
  (
    name: 'split screen 400 × 360, 1x',
    size: const Size(400, 360),
    text: 1,
    a11y: null,
    mode: ClockPickerMode.compact,
  ),
  (
    name: 'landscape 800 × 360, 1.3x, bold',
    size: const Size(800, 360),
    text: 1.3,
    a11y: const FakeAccessibilityFeatures(boldText: true),
    mode: null,
  ),
  (
    name: 'small phone landscape 568 × 320, 2x, bold, harness high contrast',
    size: const Size(568, 320),
    text: 2,
    a11y: const FakeAccessibilityFeatures(boldText: true, highContrast: true),
    mode: ClockPickerMode.compact,
  ),
  (
    name: 'landscape 800 × 360, 1.3x, reduced motion',
    size: const Size(800, 360),
    text: 1.3,
    a11y: const FakeAccessibilityFeatures(disableAnimations: true),
    mode: null,
  ),
];

void _apply(WidgetTester tester, _Config config) {
  tester.view
    ..physicalSize = config.size * 3
    ..devicePixelRatio = 3
    ..viewInsets = FakeViewPadding.zero;
  addTearDown(tester.view.reset);
  tester.platformDispatcher.textScaleFactorTestValue = config.text;
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  tester.platformDispatcher.accessibilityFeaturesTestValue =
      config.a11y ?? const FakeAccessibilityFeatures();
  addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
}

/// Small landscape phone at [text] (the finding's window).
_Config _small(double text) => _configs.firstWhere(
  (c) => c.size == const Size(568, 320) && c.text == text && c.a11y == null,
);

Future<void> _end(WidgetTester tester) async {
  tester.view.resetViewInsets();
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 5));
}

/// Taps the picker's [label] button, brought into view first.
Future<void> _press(WidgetTester tester, String label) =>
    _tapIn(tester, inClockPicker(find.text(label)));

/// Types [hour] and [minute] into the compact picker, choosing [period]
/// in 12-hour time.
Future<void> _type(
  WidgetTester tester,
  String hour,
  String minute, {
  String? period,
}) async {
  expect(shownClockPicker(), ClockPickerMode.compact);
  await tester.enterText(compactClockField('Hour'), hour);
  await tester.enterText(compactClockField('Minute'), minute);
  if (period != null) {
    await _tapIn(
      tester,
      find.descendant(
        of: find.byType(CompactClockPicker),
        matching: find.text(period),
      ),
    );
  }
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(loadRealFonts);

  group('13H-A11Y-4 (H4): small landscape phone 568 × 320', () {
    for (final action in _actions) {
      testWidgets('13H-A11Y-4: ${action.name}, at 1×, 1.3× and 2× text: '
          'Cancel, OK and the hour and minute fields are reached by a tap '
          '(the compact picker opens, its heading clear); Cancel keeps the '
          'time (Roboto)', (tester) async {
        for (final text in [1.0, 1.3, 2.0]) {
          final config = _small(text);
          final where = '${action.name}, ${config.name}';
          _apply(tester, config);
          await action.open(tester);
          final before = action.value(tester);
          await expectClockPickerActionsReachable(tester, config.size, where);
          expect(shownClockPicker(), ClockPickerMode.compact, reason: where);
          expectClockPickerHeadingClear(
            tester,
            action.headingIn(ClockPickerMode.compact),
            config.size,
            where,
          );
          expectNoLayoutErrors(tester, where);
          // A real tap (hit-tested at its centre) closes it.
          await tester.tap(inClockPicker(find.text('Cancel')));
          await tester.pumpAndSettle();
          expect(anyClockPicker, findsNothing, reason: '$where: closed');
          expect(action.value(tester), before, reason: '$where: unchanged');
          await _end(tester);
        }
      });
    }
  });

  // Found on the emulator: a modal sheet takes the status bar out of its
  // own padding, so the habit editor, habit setup and active hours (all
  // sheets) measured a window 24 taller than the picker opens in and chose
  // a squeezed dial on 372–396-wide phones. The picker is measured where
  // it opens (the root navigator), so every screen gets the same picker.
  group('13H-A11Y-4 (H4): a phone with its status and navigation bars', () {
    const bars = [
      (size: Size(393, 851), mode: ClockPickerMode.compact),
      (size: Size(851, 393), mode: ClockPickerMode.compact),
      (size: Size(832, 384), mode: ClockPickerMode.compact),
      (size: Size(412, 915), mode: ClockPickerMode.dial),
    ];
    for (final action in _actions) {
      testWidgets('${action.name}: with 24 dp status and navigation bars the '
          'picker is the one the window it opens in calls for, from a sheet '
          'as from a page; Cancel and OK in reach (Roboto)', (tester) async {
        for (final window in bars) {
          final where =
              '${action.name}, ${window.size.width.toInt()} × '
              '${window.size.height.toInt()} with bars';
          tester.view
            ..physicalSize = window.size * 3
            ..devicePixelRatio = 3
            ..padding = const FakeViewPadding(top: 72, bottom: 72)
            ..viewPadding = const FakeViewPadding(top: 72, bottom: 72)
            ..viewInsets = FakeViewPadding.zero;
          addTearDown(tester.view.reset);
          await action.open(tester);
          final before = action.value(tester);
          expect(shownClockPicker(), window.mode, reason: where);
          await expectClockPickerActionsReachable(tester, window.size, where);
          expectNoLayoutErrors(tester, where);
          await _press(tester, 'Cancel');
          expect(anyClockPicker, findsNothing, reason: '$where: closed');
          expect(action.value(tester), before, reason: '$where: unchanged');
          await _end(tester);
        }
      });
    }
  });

  group('every picker action, every layout of the H4 matrix', () {
    for (final action in _actions) {
      testWidgets('${action.name}: whichever picker opens has its heading '
          'clear and Cancel, OK and the way to type a time in reach, with '
          'and without a keyboard; Cancel keeps the time (Roboto)', (
        tester,
      ) async {
        final counts = <ClockPickerMode, int>{
          ClockPickerMode.dial: 0,
          ClockPickerMode.compact: 0,
        };
        for (final config in _configs) {
          final where = '${action.name}, ${config.name}';
          _apply(tester, config);
          await action.open(tester);
          final before = action.value(tester);
          final mode = shownClockPicker();
          counts[mode] = counts[mode]! + 1;
          if (config.mode case final expected?) {
            expect(mode, expected, reason: '$where: the picker that fits');
          }
          expectClockPickerHeadingClear(
            tester,
            action.headingIn(mode),
            config.size,
            where,
          );
          await expectClockPickerActionsReachable(tester, config.size, where);
          expectNoLayoutErrors(tester, where);
          await toClockPickerKeyboardEntry(tester);
          final keyboard = await raiseClockPickerKeyboard(tester, config.size);
          expectNoLayoutErrors(tester, '$where, keyboard up');
          await expectClockPickerUsableAboveKeyboard(
            tester,
            config.size,
            keyboard,
            '$where, keyboard up',
          );
          tester.view.resetViewInsets();
          await tester.pumpAndSettle();
          await _press(tester, 'Cancel');
          expect(anyClockPicker, findsNothing, reason: '$where: closed');
          expect(action.value(tester), before, reason: '$where: unchanged');
          await _end(tester);
        }
        // Shown in the log for the evidence.
        debugPrint(
          'H4 SWEEP ${action.name}: ${_configs.length} layouts, dial '
          '${counts[ClockPickerMode.dial]}, compact '
          '${counts[ClockPickerMode.compact]}',
        );
        // Both pickers are exercised on every screen.
        expect(counts[ClockPickerMode.dial], greaterThan(0));
        expect(counts[ClockPickerMode.compact], greaterThan(0));
      });
    }
  });

  group('screen reader: each screen\'s heading, the fields\' labels', () {
    testWidgets('the compact picker\'s heading is the screen\'s own (or '
        'Material\'s "Enter time"), a header read once; Hour, Minute, AM '
        'and PM are labelled', (tester) async {
      for (final action in _actions) {
        _apply(tester, _small(1.3));
        final handle = tester.ensureSemantics();
        await action.open(tester);
        final heading = action.headingIn(ClockPickerMode.compact);
        final nodes = find.semantics.byLabel(heading).evaluate().toList();
        expect(nodes, hasLength(1), reason: '${action.name}: read once');
        expect(
          nodes.single.flagsCollection.isHeader,
          isTrue,
          reason: '${action.name}: a header',
        );
        for (final label in ['Hour', 'Minute', 'AM', 'PM']) {
          expect(
            find.semantics.byLabel(label),
            findsOne,
            reason: '${action.name}: $label',
          );
        }
        handle.dispose();
        await _end(tester);
      }
    });
  });

  group('what each screen does with the time is unchanged', () {
    testWidgets('habit editor: Back and Esc keep the goal; a time sets the '
        'draft only; one outside 18:00–05:59 is refused as before; an empty '
        'hour is refused in place; Save stores the goal for tomorrow once', (
      tester,
    ) async {
      _apply(tester, _small(1.3));
      final env = await _habitEditor.open(tester);
      final app = env.app;
      final goal = _habitEditor.value(tester);
      final stored = await snapshotAll(app.db);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(anyClockPicker, findsNothing, reason: 'Back closes it');
      expect(_habitEditor.value(tester), goal);

      await _tapIn(tester, _inSheet(HabitEditSheet, find.text('Goal: before')));
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(anyClockPicker, findsNothing, reason: 'Esc closes it');
      expect(_habitEditor.value(tester), goal);

      await _tapIn(tester, _inSheet(HabitEditSheet, find.text('Goal: before')));
      await _type(tester, '9', '30', period: 'PM');
      await _press(tester, 'OK');
      expect(_habitEditor.value(tester), '21:30', reason: 'the draft');
      expect(await snapshotAll(app.db), stored, reason: 'nothing stored yet');

      await _tapIn(tester, _inSheet(HabitEditSheet, find.text('Goal: before')));
      await _type(tester, '12', '00', period: 'PM');
      await _press(tester, 'OK');
      expect(find.text('Pick a time between 18:00 and 05:59.'), findsOneWidget);
      expect(_habitEditor.value(tester), '21:30', reason: 'refused');

      await _tapIn(tester, _inSheet(HabitEditSheet, find.text('Goal: before')));
      await tester.enterText(compactClockField('Hour'), '');
      await _press(tester, 'OK');
      expect(find.text('Enter a valid time'), findsOneWidget);
      expect(anyClockPicker, findsOneWidget, reason: 'stays open');
      await _press(tester, 'Cancel');
      expect(await snapshotAll(app.db), stored, reason: 'nothing stored yet');

      await _tapIn(tester, _inSheet(HabitEditSheet, find.text('Save')));
      expect(find.byType(HabitEditSheet), findsNothing);
      final settings = await app.tracking.habitSettings();
      final sleep = settings.habits.singleWhere(
        (s) => s.habit.id == 'sleep_before',
      );
      expect(sleep.upcoming?.target, NightTime(21, 30).value);
      expect(sleep.config.target, isNot(NightTime(21, 30).value));
      final after = await snapshotAll(app.db);
      for (final table in stored.keys) {
        if (table.contains('progress') || table.contains('xp')) {
          expect(after[table], stored[table], reason: '$table untouched');
        }
      }
      await _end(tester);
    });

    testWidgets('habit setup: a time sets the form only (nothing stored, no '
        'Arc started); one outside 18:00–05:59 shows the form\'s error; '
        'Cancel keeps it; Add habit stores one habit with that goal', (
      tester,
    ) async {
      _apply(tester, _small(1.3));
      final env = await _habitSetup.open(tester);
      final app = env.app;
      final stored = await snapshotAll(app.db);
      final habits = (await app.winterArc.setupHabits()).length;

      await _type(tester, '10', '15', period: 'PM');
      await _press(tester, 'OK');
      expect(_habitSetup.value(tester), '22:15');
      expect(await snapshotAll(app.db), stored, reason: 'a draft only');

      await _tapIn(tester, _inSheet(HabitFormSheet, find.text('Goal: before')));
      await _type(tester, '12', '00', period: 'PM');
      await _press(tester, 'OK');
      expect(
        _inSheet(
          HabitFormSheet,
          find.text('Pick a time between 18:00 and 05:59.'),
        ),
        findsOneWidget,
      );
      expect(_habitSetup.value(tester), '22:15');

      await _tapIn(tester, _inSheet(HabitFormSheet, find.text('Goal: before')));
      await _press(tester, 'Cancel');
      expect(_habitSetup.value(tester), '22:15');
      expect(await snapshotAll(app.db), stored, reason: 'a draft only');

      await tester.enterText(
        _inSheet(HabitFormSheet, find.widgetWithText(TextField, 'Name')),
        'Phone off',
      );
      await tester.pumpAndSettle();
      await _tapIn(tester, _inSheet(HabitFormSheet, find.text('Add habit')));
      final after = await app.winterArc.setupHabits();
      expect(after, hasLength(habits + 1), reason: 'one habit added');
      final phone = after.singleWhere((h) => h.title == 'Phone off');
      expect(phone.type, HabitType.timeBefore);
      expect(phone.target, NightTime(22, 15).value);
      final session = (await app.sessions.latestSession())!;
      expect(session.status, WinterArcStatus.setup, reason: 'no Arc started');
      await _end(tester);
    });

    testWidgets('reminders: Cancel and Back store and schedule nothing; a '
        'new time is stored and scheduled exactly as the dial does; the '
        'evening reflection in 24-hour time takes 0–23 with no AM / PM', (
      tester,
    ) async {
      // The dial (a large screen): what one confirmed time stores and
      // schedules.
      _apply(tester, _configs.firstWhere((c) => c.size.width == 1280));
      var env = await _dailyReminder.open(tester, granted: true);
      expect(shownClockPicker(), ClockPickerMode.dial);
      var calls = env.scheduler.scheduleCalls;
      await toClockPickerKeyboardEntry(tester);
      await tester.enterText(clockPickerPartNamed('_HourTextField').first, '7');
      await tester.enterText(
        clockPickerPartNamed('_MinuteTextField').first,
        '45',
      );
      await _tapIn(tester, inClockPicker(find.text('PM')));
      await _press(tester, 'OK');
      final dialPrefs = await env.app.reminderStore.load();
      final dialCalls = env.scheduler.scheduleCalls - calls;
      final dialPending = env.scheduler.pending
          .map((r) => (r.kind, r.at))
          .toList();
      expect(dialPrefs.dailyTime, const ReminderTime(19, 45));
      await _end(tester);

      // The compact picker on the small phone.
      _apply(tester, _small(1.3));
      env = await _dailyReminder.open(tester, granted: true);
      final before = await env.app.reminderStore.load();
      calls = env.scheduler.scheduleCalls;
      final pending = env.scheduler.pending;
      await _press(tester, 'Cancel');
      await tapShown(tester, _reminderTimeRow('Daily reminder'));
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(anyClockPicker, findsNothing);
      expect(await env.app.reminderStore.load(), before, reason: 'stored');
      expect(env.scheduler.scheduleCalls, calls, reason: 'scheduled');
      expect(env.scheduler.pending, pending, reason: 'pending');

      await tapShown(tester, _reminderTimeRow('Daily reminder'));
      await _type(tester, '7', '45', period: 'PM');
      await _press(tester, 'OK');
      final prefs = await env.app.reminderStore.load();
      expect(prefs.dailyTime, const ReminderTime(19, 45));
      expect(prefs, dialPrefs.copyWith(), reason: 'the same as the dial');
      expect(env.scheduler.scheduleCalls - calls, dialCalls);
      expect(
        env.scheduler.pending.map((r) => (r.kind, r.at)).toList(),
        dialPending,
        reason: 'the same reminders, once each',
      );
      await _end(tester);
    });

    testWidgets('reminders in 24-hour time: the evening reflection\'s '
        'compact picker takes 0–23 with no AM / PM and stores the time', (
      tester,
    ) async {
      // Before the first frame: the app's MediaQuery reads it then.
      tester.platformDispatcher.alwaysUse24HourFormatTestValue = true;
      addTearDown(tester.platformDispatcher.clearAlwaysUse24HourTestValue);
      _apply(tester, _small(1.3));
      final env = await _reflectionReminder.open(tester, granted: true);
      expect(shownClockPicker(), ClockPickerMode.compact);
      expect(
        find.descendant(
          of: find.byType(CompactClockPicker),
          matching: find.byType(SegmentedButton<DayPeriod>),
        ),
        findsNothing,
      );
      await _type(tester, '21', '05');
      await _press(tester, 'OK');
      expect(
        (await env.app.reminderStore.load()).reflectionTime,
        const ReminderTime(21, 5),
      );
      await _end(tester);
    });

    testWidgets('active hours: Start and End change the draft only; Cancel '
        'keeps them; Save refuses a window outside the rule as before and '
        'stores a valid one once', (tester) async {
      _apply(tester, _small(1.3));
      final env = await _activeStart.open(tester);
      final app = env.app;
      final stored = (await app.reminderStore.load()).hydrationWindow;
      final start = _activeStart.value(tester);

      await _press(tester, 'Cancel');
      expect(_activeStart.value(tester), start);

      await _tapIn(tester, find.byKey(const ValueKey('active-hours-start')));
      await _type(tester, '9', '00', period: 'AM');
      await _press(tester, 'OK');
      expect(_activeStart.value(tester), '9:00 AM');
      await _tapIn(tester, find.byKey(const ValueKey('active-hours-end')));
      await _type(tester, '10', '00', period: 'AM');
      await _press(tester, 'OK');
      expect(_activeEnd.value(tester), '10:00 AM');
      expect(
        (await app.reminderStore.load()).hydrationWindow,
        stored,
        reason: 'a draft only',
      );

      await _tapIn(tester, _inSheet(ActiveHoursSheet, find.text('Save')));
      expect(
        find.text(
          'Active hours must start before they end, within one day, and '
          'last between 8 and 18 hours.',
        ),
        findsOneWidget,
      );
      expect(find.byType(ActiveHoursSheet), findsOneWidget);
      expect((await app.reminderStore.load()).hydrationWindow, stored);

      await _tapIn(tester, find.byKey(const ValueKey('active-hours-end')));
      await _type(tester, '7', '00', period: 'PM');
      await _press(tester, 'OK');
      await _tapIn(tester, _inSheet(ActiveHoursSheet, find.text('Save')));
      expect(find.byType(ActiveHoursSheet), findsNothing);
      expect(
        (await app.reminderStore.load()).hydrationWindow,
        HydrationWindow(const ReminderTime(9, 0), const ReminderTime(19, 0)),
      );
      await _end(tester);
    });
  });
}
