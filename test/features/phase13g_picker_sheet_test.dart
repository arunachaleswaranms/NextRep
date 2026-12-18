import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nextrep/app/theme/winter_theme.dart';
import 'package:nextrep/core/errors/app_failure.dart';
import 'package:nextrep/core/time/local_date.dart';
import 'package:nextrep/domain/habit/habit.dart';
import 'package:nextrep/domain/journey/arc_weeks.dart';
import 'package:nextrep/domain/weekly_focus/weekly_focus.dart';
import 'package:nextrep/domain/weekly_focus/weekly_focus_suggestion.dart';
import 'package:nextrep/domain/winter_arc/winter_arc_session.dart';
import 'package:nextrep/features/weekly_focus/weekly_focus_copy.dart';
import 'package:nextrep/features/weekly_focus/weekly_focus_sheet.dart';
import 'package:nextrep/features/weekly_focus/weekly_focus_state.dart';

import '../support/a11y.dart';
import '../support/layouts.dart';

/// Phase 13G (WEEKLY_FOCUS_SPEC § 7.2): the Weekly Focus picker sheet on
/// its own, with its two requests answered by the test. The selection is
/// a draft; only Save focus and Clear focus call a request, once per tap;
/// no route dismisses the sheet while one is in flight (the Phase 13D
/// save-sheet protections); a refusal shows its reason and a failure keeps
/// the draft for a deliberate retry. The real service and database are in
/// phase13g_weekly_focus_test.dart. All data is synthetic.

final _start = LocalDate(2026, 9, 7);
final _today = _start.addDays(16); // Day 17, Week 3

final _session = WinterArcSession(
  id: 7,
  kind: ArcKind.rolling92,
  startDate: _start,
  endDate: WinterArcRules.endDateFor(_start),
  status: WinterArcStatus.active,
  createdAt: DateTime(2026, 9, 6),
  startedAt: DateTime(2026, 9, 7, 8),
  participationStartDate: _start,
);

Habit _habit(String id, String title, int order) => Habit(
  id: id,
  title: title,
  type: HabitType.binary,
  target: 1,
  minimumTarget: 1,
  iconKey: 'water',
  enabled: true,
  sortOrder: order,
  createdAt: DateTime(2026, 9, 6),
);

final _workout = _habit('workout', 'Workout', 0);
final _water = _habit('water', 'Water', 1);
final _reading = _habit('reading', 'Reading', 2);
final _meditation = _habit('meditation', 'Meditation', 3);

WeeklyFocusPickerModel _model({
  Habit? stored,
  bool storedOff = false,
  WeeklyFocusSuggestion? suggestion = const WeeklyFocusSuggestion(
    habitId: 'reading',
    fromWeek: 2,
  ),
  List<Habit>? habits,
}) => WeeklyFocusPickerModel(
  sessionId: _session.id,
  today: _today,
  week: ArcWeeks.of(_session, _today).week(3),
  habits: habits ?? [_workout, _water, _reading, _meditation],
  stored: stored,
  storedOff: storedOff,
  suggestion: suggestion,
);

const _done = WeeklyFocusDone(WeeklyFocusUnchanged());

typedef _Sheet = ({
  List<String> chosen,
  List<String> clears,
  List<WeeklyFocusSheetResult?> closed,
});

/// Opens the sheet over a bare page. [answer] decides what each request
/// returns (by default: stored).
Future<_Sheet> _open(
  WidgetTester tester, {
  WeeklyFocusPickerModel? model,
  Future<WeeklyFocusOutcome> Function()? answer,
  bool reduceMotion = false,
  bool highContrast = false,
  bool boldText = false,
  bool settle = true,
  bool tapOpen = true,
}) async {
  final chosen = <String>[];
  final clears = <String>[];
  final closed = <WeeklyFocusSheetResult?>[];
  await tester.pumpWidget(
    MaterialApp(
      theme: buildWinterTheme(),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(
          disableAnimations: reduceMotion,
          highContrast: highContrast,
          boldText: boldText,
        ),
        child: child!,
      ),
      home: Builder(
        builder: (context) => Scaffold(
          body: Center(
            child: TextButton(
              onPressed: () async => closed.add(
                await WeeklyFocusSheet.show(
                  context,
                  model: model ?? _model(),
                  choose: (id) async {
                    chosen.add(id);
                    return await answer?.call() ?? _done;
                  },
                  clear: () async {
                    clears.add('clear');
                    return await answer?.call() ?? _done;
                  },
                ),
              ),
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    ),
  );
  if (tapOpen) {
    await tester.tap(find.text('Open'));
    if (settle) await tester.pumpAndSettle();
  }
  return (chosen: chosen, clears: clears, closed: closed);
}

Finder _radio(String id) => find.byKey(ValueKey('weekly-focus-$id'));
final _handle = find.byKey(const ValueKey('weekly-focus-drag-handle'));

Finder _inSheet(String text) => find.descendant(
  of: find.byType(WeeklyFocusSheet),
  matching: find.text(text),
);

ButtonStyleButton _button(WidgetTester tester, String label) =>
    tester.widget<ButtonStyleButton>(
      find
          .ancestor(
            of: _inSheet(label),
            matching: find.byWidgetPredicate((w) => w is ButtonStyleButton),
          )
          .first,
    );

bool _enabled(WidgetTester tester, String label) =>
    _button(tester, label).onPressed != null;

/// The drag handle's screen-reader "Dismiss" action.
VoidCallback _handleDismiss(WidgetTester tester) => tester
    .widget<Semantics>(
      find.ancestor(of: _handle, matching: find.byType(Semantics)).first,
    )
    .properties
    .onTap!;

Future<void> _select(WidgetTester tester, String id) async {
  await tester.ensureVisible(_radio(id));
  await tester.pumpAndSettle();
  await tester.tap(_radio(id));
  await tester.pumpAndSettle();
}

Future<void> _tapLabel(WidgetTester tester, String label) async {
  await tester.ensureVisible(_inSheet(label));
  await tester.pumpAndSettle();
  await tester.tap(_inSheet(label));
}

RadioListTile<String> _tile(WidgetTester tester, String id) =>
    tester.widget<RadioListTile<String>>(_radio(id));

/// The draft the sheet holds (its radio group's value).
String? _draft(WidgetTester tester) => tester
    .widget<RadioGroup<String>>(find.byType(RadioGroup<String>))
    .groupValue;

/// Whether keyboard focus is on, or inside, [finder]'s widget.
bool _focusedWithin(Finder finder) {
  final focused = FocusManager.instance.primaryFocus?.context;
  if (focused == null) return false;
  return find
      .descendant(
        of: finder,
        matching: find.byElementPredicate((e) => identical(e, focused)),
        matchRoot: true,
      )
      .evaluate()
      .isNotEmpty;
}

void main() {
  group('content (spec § 7.2)', () {
    testWidgets('week, days and dates, the habits on today in display order, '
        'the suggestion label, the explanation, Clear and Save', (
      tester,
    ) async {
      await _open(tester);
      expect(find.text(WeeklyFocusCopy.pickerTitle(3)), findsOneWidget);
      expect(find.text('Focus for Week 3'), findsOneWidget);
      expect(find.text('Days 15–21 · Mon 21 Sep – Sun 27 Sep'), findsOneWidget);
      final titles = [
        for (final id in ['workout', 'water', 'reading', 'meditation'])
          tester.getTopLeft(_radio(id)).dy,
      ];
      expect([...titles]..sort(), titles, reason: 'display order');
      expect(find.text('Suggested from Week 2'), findsOneWidget);
      expect(
        find.descendant(
          of: _radio('reading'),
          matching: find.text('Suggested from Week 2'),
        ),
        findsOneWidget,
      );
      expect(
        find.text(
          'No reward, no goal change: it just stays at the top of your mind.',
        ),
        findsOneWidget,
      );
      expect(find.text('Clear focus'), findsOneWidget);
      expect(find.text('Save focus'), findsOneWidget);
    });

    testWidgets('the suggestion is never selected; nothing is preselected '
        'without a stored focus; Save and Clear start disabled', (
      tester,
    ) async {
      await _open(tester);
      expect(_draft(tester), isNull);
      expect(_enabled(tester, 'Save focus'), isFalse);
      expect(_enabled(tester, 'Clear focus'), isFalse);
    });

    testWidgets('no suggestion: no label', (tester) async {
      await _open(tester, model: _model(suggestion: null));
      expect(find.textContaining('Suggested from'), findsNothing);
    });

    testWidgets('the stored focus is selected when it is on today', (
      tester,
    ) async {
      await _open(tester, model: _model(stored: _water));
      expect(_draft(tester), 'water');
      expect(_enabled(tester, 'Save focus'), isFalse, reason: 'unchanged');
      expect(_enabled(tester, 'Clear focus'), isTrue);
    });

    testWidgets('a stored focus turned off is said, not listed, never '
        'replaced or cleared by itself; it can be cleared deliberately', (
      tester,
    ) async {
      final sheet = await _open(
        tester,
        model: _model(
          stored: _meditation,
          storedOff: true,
          habits: [_workout, _water, _reading],
        ),
      );
      expect(
        find.text(
          'Meditation is your focus this week but is turned off today. It '
          'stays your focus unless you choose another habit or clear it.',
        ),
        findsOneWidget,
      );
      expect(_radio('meditation'), findsNothing);
      expect(_enabled(tester, 'Save focus'), isFalse);
      expect(_enabled(tester, 'Clear focus'), isTrue);
      await tester.tap(find.byTooltip('Close'));
      await tester.pumpAndSettle();
      expect(sheet.chosen, isEmpty);
      expect(sheet.clears, isEmpty);
      expect(sheet.closed, [null]);
    });

    testWidgets('no habit on today: said, and nothing can be saved', (
      tester,
    ) async {
      await _open(tester, model: _model(habits: const [], suggestion: null));
      expect(find.text(WeeklyFocusCopy.noHabitOn), findsOneWidget);
      expect(_enabled(tester, 'Save focus'), isFalse);
    });
  });

  group('drafts, Save, replace, Clear', () {
    testWidgets('selecting a draft writes nothing; Save stores it once and '
        'closes', (tester) async {
      final sheet = await _open(tester);
      await _select(tester, 'reading');
      await _select(tester, 'water');
      expect(sheet.chosen, isEmpty, reason: 'a draft is not a write');
      expect(_enabled(tester, 'Save focus'), isTrue);
      await _tapLabel(tester, 'Save focus');
      await tester.pumpAndSettle();
      expect(sheet.chosen, ['water']);
      expect(sheet.clears, isEmpty);
      expect(find.byType(WeeklyFocusSheet), findsNothing);
      expect(
        sheet.closed.single,
        isA<WeeklyFocusSaved>().having((s) => s.habit.id, 'habit', 'water'),
      );
    });

    testWidgets('replace: the stored habit, then another; only the new one '
        'is sent', (tester) async {
      final sheet = await _open(tester, model: _model(stored: _water));
      await _select(tester, 'reading');
      await _tapLabel(tester, 'Save focus');
      await tester.pumpAndSettle();
      expect(sheet.chosen, ['reading']);
      expect(
        sheet.closed.single,
        isA<WeeklyFocusSaved>().having((s) => s.habit.id, 'habit', 'reading'),
      );
    });

    testWidgets('Clear focus clears once and closes', (tester) async {
      final sheet = await _open(tester, model: _model(stored: _water));
      await _tapLabel(tester, 'Clear focus');
      await tester.pumpAndSettle();
      expect(sheet.clears, ['clear']);
      expect(sheet.chosen, isEmpty);
      expect(sheet.closed.single, isA<WeeklyFocusCleared>());
    });

    final dismissals = <String, Future<void> Function(WidgetTester tester)>{
      'Close': (tester) => tester.tap(find.byTooltip('Close')),
      'Escape': (tester) => tester.sendKeyEvent(LogicalKeyboardKey.escape),
      'system Back': (tester) => tester.binding.handlePopRoute(),
      'a tap outside': (tester) => tester.tapAt(const Offset(10, 10)),
      'a drag down': (tester) =>
          tester.drag(_inSheet('Focus for Week 3'), const Offset(0, 600)),
      'a drag down on the drag handle': (tester) =>
          tester.drag(_handle, const Offset(0, 600)),
      "the drag handle's Dismiss action": (tester) async =>
          _handleDismiss(tester)(),
    };
    for (final MapEntry(key: how, value: dismiss) in dismissals.entries) {
      testWidgets('$how after choosing a draft writes nothing', (tester) async {
        final sheet = await _open(tester, model: _model(stored: _water));
        await _select(tester, 'reading');
        await dismiss(tester);
        await tester.pumpAndSettle();
        expect(find.byType(WeeklyFocusSheet), findsNothing, reason: how);
        expect(sheet.chosen, isEmpty, reason: how);
        expect(sheet.clears, isEmpty, reason: how);
        expect(sheet.closed, [null], reason: how);
      });
    }
  });

  group('in flight (the Phase 13D save-sheet protections)', () {
    final inFlight = <String, Future<void> Function(WidgetTester tester)>{
      'a second Save': (tester) =>
          tester.tap(_inSheet('Saving…'), warnIfMissed: false),
      'Clear focus': (tester) =>
          tester.tap(_inSheet('Clear focus'), warnIfMissed: false),
      'Close': (tester) =>
          tester.tap(find.byTooltip('Close'), warnIfMissed: false),
      'a radio': (tester) => tester.tap(_radio('workout'), warnIfMissed: false),
      'system Back': (tester) => tester.binding.handlePopRoute(),
      'Escape': (tester) => tester.sendKeyEvent(LogicalKeyboardKey.escape),
      'a tap outside': (tester) => tester.tapAt(const Offset(10, 10)),
      'a drag down on the content': (tester) =>
          tester.drag(_inSheet('Focus for Week 3'), const Offset(0, 600)),
      'a fling down': (tester) => tester.fling(
        _inSheet(WeeklyFocusCopy.explanation),
        const Offset(0, 400),
        3000,
      ),
      'a drag down on the drag handle': (tester) =>
          tester.drag(_handle, const Offset(0, 600)),
      "the drag handle's Dismiss action": (tester) async =>
          _handleDismiss(tester)(),
    };

    for (final MapEntry(key: how, value: attempt) in inFlight.entries) {
      testWidgets('Save in flight: $how keeps the sheet and sends nothing '
          'more; the save\'s own result closes it', (tester) async {
        final pending = Completer<WeeklyFocusOutcome>();
        final sheet = await _open(
          tester,
          model: _model(stored: _water),
          answer: () => pending.future,
        );
        await _select(tester, 'reading');
        await _tapLabel(tester, 'Save focus');
        await tester.pump();
        expect(find.text('Saving…'), findsOneWidget);
        final top = tester.getTopLeft(find.byType(WeeklyFocusSheet));
        await attempt(tester);
        await tester.pumpAndSettle();
        expect(find.byType(WeeklyFocusSheet), findsOneWidget, reason: how);
        expect(
          tester.getTopLeft(find.byType(WeeklyFocusSheet)),
          top,
          reason: '$how: the sheet did not move',
        );
        expect(sheet.chosen, ['reading'], reason: how);
        expect(sheet.clears, isEmpty, reason: how);
        expect(sheet.closed, isEmpty, reason: how);
        pending.complete(
          WeeklyFocusDone(
            WriteWeeklyFocus(
              WeeklyFocus(
                week: 3,
                habitId: 'reading',
                changedAt: DateTime(2026, 9, 23, 9),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.byType(WeeklyFocusSheet), findsNothing, reason: how);
        expect(sheet.closed.single, isA<WeeklyFocusSaved>(), reason: how);
      });
    }

    testWidgets('Clear in flight: Back, Escape, a tap outside, a drag and the '
        'handle keep the sheet; one clear; its result closes it', (
      tester,
    ) async {
      final pending = Completer<WeeklyFocusOutcome>();
      final sheet = await _open(
        tester,
        model: _model(stored: _water),
        answer: () => pending.future,
      );
      await _tapLabel(tester, 'Clear focus');
      await tester.pump();
      expect(find.text('Clearing…'), findsOneWidget);
      expect(_enabled(tester, 'Save focus'), isFalse);
      for (final how in [
        'system Back',
        'Escape',
        'a tap outside',
        'a drag down on the content',
        "the drag handle's Dismiss action",
      ]) {
        await inFlight[how]!(tester);
        await tester.pumpAndSettle();
        expect(find.byType(WeeklyFocusSheet), findsOneWidget, reason: how);
      }
      await tester.tap(_inSheet('Clearing…'), warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(sheet.clears, ['clear']);
      pending.complete(_done);
      await tester.pumpAndSettle();
      expect(sheet.closed.single, isA<WeeklyFocusCleared>());
    });
  });

  group('failures and refusals', () {
    testWidgets('a storage failure keeps the draft and says so; nothing is '
        'retried by itself; a deliberate retry is a second request', (
      tester,
    ) async {
      var answers = <WeeklyFocusOutcome>[
        const WeeklyFocusFailed(PersistenceFailure('disk full')),
        _done,
      ];
      final sheet = await _open(
        tester,
        answer: () async => answers.removeAt(0),
      );
      await _select(tester, 'reading');
      await _tapLabel(tester, 'Save focus');
      await tester.pumpAndSettle();
      expect(
        find.text(
          "Couldn't save the focus. Nothing was changed. Please try "
          'again.',
        ),
        findsOneWidget,
      );
      expect(find.byType(WeeklyFocusSheet), findsOneWidget);
      expect(_draft(tester), 'reading', reason: 'the draft is kept');
      expect(sheet.chosen, ['reading'], reason: 'no silent retry');
      await tester.pump(const Duration(seconds: 5));
      expect(sheet.chosen, ['reading'], reason: 'still no silent retry');
      expect(_enabled(tester, 'Save focus'), isTrue);
      await _tapLabel(tester, 'Save focus');
      await tester.pumpAndSettle();
      expect(sheet.chosen, ['reading', 'reading']);
      expect(sheet.closed.single, isA<WeeklyFocusSaved>());
      answers = const [];
    });

    testWidgets('the Arc is gone (deleted, or replaced by a restore): said, '
        'and only Close remains', (tester) async {
      final sheet = await _open(
        tester,
        model: _model(stored: _water),
        answer: () async => const WeeklyFocusFailed(
          DomainFailure(DomainRule.sessionNotFound, 'No session 7'),
        ),
      );
      await _select(tester, 'reading');
      await _tapLabel(tester, 'Save focus');
      await tester.pumpAndSettle();
      expect(
        find.text('This Arc is no longer on this device. Nothing was changed.'),
        findsOneWidget,
      );
      expect(_enabled(tester, 'Save focus'), isFalse);
      expect(_enabled(tester, 'Clear focus'), isFalse);
      await tester.tap(find.byTooltip('Close'));
      await tester.pumpAndSettle();
      expect(sheet.closed, [null]);
    });

    // Every blocker: its message (with the date where one is known), and
    // whether a retry from this sheet could ever work.
    final cases =
        <({WeeklyFocusRefused refused, String message, bool terminal})>[
          (
            refused: const WeeklyFocusRefused(WeeklyFocusBlocker.notActive),
            message:
                "This Arc isn't running any more, so its focus can't be "
                'changed. Nothing was changed.',
            terminal: true,
          ),
          (
            refused: const WeeklyFocusRefused(WeeklyFocusBlocker.paused),
            message:
                'Your Arc is paused today. You can change the focus again '
                'after you resume. Nothing was changed.',
            terminal: true,
          ),
          (
            refused: const WeeklyFocusRefused(
              WeeklyFocusBlocker.notChallengeDay,
            ),
            message:
                "Today isn't one of your Arc's challenge days, so the focus "
                "can't be changed. Nothing was changed.",
            terminal: true,
          ),
          (
            refused: const WeeklyFocusRefused(WeeklyFocusBlocker.weekChanged),
            message:
                'The date changed while this was open, so Week 3 is no longer '
                "this week. Close this to see this week's focus. Nothing was "
                'changed.',
            terminal: true,
          ),
          (
            refused: WeeklyFocusRefused(
              WeeklyFocusBlocker.clockBehindHistory,
              availableOn: LocalDate(2026, 9, 25),
            ),
            message:
                "Your phone's date is earlier than a day already recorded in "
                'this Arc (Fri 25 Sep). You can change the focus again from '
                'then. Nothing was changed.',
            terminal: false,
          ),
          (
            refused: WeeklyFocusRefused(
              WeeklyFocusBlocker.clockBehindLatestWrite,
              notBefore: DateTime(2026, 9, 23, 14, 5),
            ),
            message:
                "Your phone's clock is earlier than the last change saved in "
                'this Arc (Wed 23 Sep, 2:05 PM). You can change the focus '
                'again from then. Nothing was changed.',
            terminal: false,
          ),
          (
            refused: WeeklyFocusRefused(
              WeeklyFocusBlocker.laterWeekRecorded,
              availableOn: LocalDate(2026, 9, 28),
            ),
            message:
                'A focus is already recorded for a later week, which starts '
                "Mon 28 Sep, so your phone's date may be set back. You can "
                'change the focus again from then. Nothing was changed.',
            terminal: false,
          ),
          (
            refused: const WeeklyFocusRefused(
              WeeklyFocusBlocker.laterWeekRecorded,
            ),
            message:
                'A focus is already recorded for a later week, so your '
                "phone's date may be set back. Nothing was changed.",
            terminal: false,
          ),
          (
            refused: const WeeklyFocusRefused(WeeklyFocusBlocker.habitNotFound),
            message:
                'That habit is no longer in this Arc. Choose another. Nothing '
                'was changed.',
            terminal: false,
          ),
          (
            refused: const WeeklyFocusRefused(WeeklyFocusBlocker.habitOff),
            message:
                "Reading is turned off today, so it can't be chosen. Choose "
                'another habit. Nothing was changed.',
            terminal: false,
          ),
        ];
    for (final c in cases) {
      testWidgets('refused (${c.refused.blocker.name}'
          '${c.refused.availableOn == null && c.refused.notBefore == null ? '' : ', dated'}'
          '): the reason is shown in a live region, the draft kept, nothing '
          'retried', (tester) async {
        final sheet = await _open(
          tester,
          model: _model(stored: _water),
          answer: () async => WeeklyFocusBlocked(c.refused),
        );
        await _select(tester, 'reading');
        await _tapLabel(tester, 'Save focus');
        await tester.pumpAndSettle();
        expect(find.text(c.message), findsOneWidget);
        final live = find.ancestor(
          of: find.text(c.message),
          matching: find.byWidgetPredicate(
            (w) => w is Semantics && (w.properties.liveRegion ?? false),
          ),
        );
        expect(live, findsOneWidget);
        expect(find.byType(WeeklyFocusSheet), findsOneWidget);
        expect(sheet.chosen, ['reading']);
        expect(sheet.closed, isEmpty);
        expect(_enabled(tester, 'Save focus'), !c.terminal);
        expect(_enabled(tester, 'Clear focus'), !c.terminal);
        expect(_tile(tester, 'workout').enabled, !c.terminal);
        await tester.tap(find.byTooltip('Close'));
        await tester.pumpAndSettle();
        expect(sheet.closed, [null]);
        expect(sheet.chosen, ['reading']);
      });
    }

    test('24-hour devices see a 24-hour time', () {
      expect(
        WeeklyFocusCopy.refusal(
          WeeklyFocusRefused(
            WeeklyFocusBlocker.clockBehindLatestWrite,
            notBefore: DateTime(2026, 9, 23, 14, 5),
          ),
          shownWeek: 3,
          today: _today,
          use24HourTime: true,
        ),
        contains('(Wed 23 Sep, 14:05)'),
      );
    });

    test('a date in another year carries its year', () {
      expect(
        WeeklyFocusCopy.refusal(
          WeeklyFocusRefused(
            WeeklyFocusBlocker.clockBehindHistory,
            availableOn: LocalDate(2027, 1, 4),
          ),
          shownWeek: 3,
          today: _today,
        ),
        contains('(Mon 4 Jan 2027)'),
      );
    });
  });

  group('copy (WF-A21)', () {
    /// Every string Weekly Focus can show or speak, with sample values.
    List<String> allCopy() {
      final week = ArcWeeks.of(_session, _today).week(3);
      return [
        WeeklyFocusCopy.chooseRow,
        WeeklyFocusCopy.chooseRowSpoken(3),
        WeeklyFocusCopy.chosenRow('Reading', off: false),
        WeeklyFocusCopy.chosenRow('Reading', off: true),
        WeeklyFocusCopy.chosenRowSpoken(3, 'Reading', off: true),
        WeeklyFocusCopy.change,
        WeeklyFocusCopy.changeHint,
        WeeklyFocusCopy.chooseHint,
        WeeklyFocusCopy.pausedRow(3, 'Reading', off: true),
        WeeklyFocusCopy.chip,
        WeeklyFocusCopy.chipSpoken,
        WeeklyFocusCopy.pickerTitle(3),
        WeeklyFocusCopy.pickerRange(week),
        WeeklyFocusCopy.pickerRangeSpoken(week),
        WeeklyFocusCopy.explanation,
        WeeklyFocusCopy.suggestedFrom(2),
        WeeklyFocusCopy.currentOff('Reading'),
        WeeklyFocusCopy.noHabitOn,
        WeeklyFocusCopy.habitsHeading,
        WeeklyFocusCopy.close,
        WeeklyFocusCopy.clear,
        WeeklyFocusCopy.save,
        WeeklyFocusCopy.saving,
        WeeklyFocusCopy.clearing,
        WeeklyFocusCopy.saved(3, 'Reading'),
        WeeklyFocusCopy.cleared(3),
        for (final blocker in WeeklyFocusBlocker.values) ...[
          WeeklyFocusCopy.refusal(
            WeeklyFocusRefused(blocker),
            shownWeek: 3,
            today: _today,
          ),
          WeeklyFocusCopy.refusal(
            WeeklyFocusRefused(
              blocker,
              availableOn: LocalDate(2026, 9, 25),
              notBefore: DateTime(2026, 9, 23, 14, 5),
            ),
            shownWeek: 3,
            today: _today,
            habit: 'Reading',
          ),
        ],
        WeeklyFocusCopy.failure(const PersistenceFailure('x')),
        WeeklyFocusCopy.failure(
          const DomainFailure(DomainRule.sessionNotFound, 'x'),
        ),
        WeeklyFocusCopy.reviewHeading('Reading', off: true),
        WeeklyFocusCopy.reviewRowSpoken(
          3,
          'Reading',
          off: true,
          detail: '5 of 7 days, today not counted yet',
        ),
        WeeklyFocusCopy.tally(5, 7),
        WeeklyFocusCopy.tally(1, 1),
        WeeklyFocusCopy.todayNotCounted,
        WeeklyFocusCopy.todayNotCountedAlone,
        WeeklyFocusCopy.noFinishedDays,
        WeeklyFocusCopy.offOnFinishedDays,
      ];
    }

    test('nothing calls a past week locked, final, permanent or '
        'irreversible, and no copy promises a reward', () {
      final banned = RegExp(
        r'\b(lock(ed)?|final(i[sz]ed)?|permanent(ly)?|irreversibl[ey]|'
        r'forever|frozen|xp|streak|reward(ed|s)? you|earn)\b',
        caseSensitive: false,
      );
      for (final line in allCopy()) {
        expect(banned.hasMatch(line), isFalse, reason: line);
      }
      // The one mention of a reward is the denial the spec requires.
      expect(WeeklyFocusCopy.explanation, startsWith('No reward'));
    });

    test('every refusal and failure says nothing was changed', () {
      for (final blocker in WeeklyFocusBlocker.values) {
        expect(
          WeeklyFocusCopy.refusal(
            WeeklyFocusRefused(blocker),
            shownWeek: 3,
            today: _today,
          ),
          contains('Nothing was changed.'),
          reason: blocker.name,
        );
      }
      expect(
        WeeklyFocusCopy.failure(const PersistenceFailure('x')),
        contains('Nothing was changed.'),
      );
    });

    test('a habit off reads "(off)", the word Pause uses never appears', () {
      expect(
        WeeklyFocusCopy.chosenRow('Reading', off: true),
        "This week's focus: Reading (off)",
      );
      for (final line in allCopy()) {
        expect(line.contains('(paused)'), isFalse, reason: line);
      }
    });
  });

  group('accessibility', () {
    testWidgets('the heading is a header and takes focus; the selection is '
        'announced as checked; the guidelines pass', (tester) async {
      final handle = tester.ensureSemantics();
      await _open(tester, model: _model(stored: _water));
      final heading = tester.getSemantics(find.text('Focus for Week 3'));
      expect(heading.flagsCollection.isHeader, isTrue);
      expect(FocusManager.instance.primaryFocus?.context?.widget, isA<Focus>());
      expect(
        tester.getSemantics(_radio('water')),
        matchesSemantics(
          label: 'Water',
          isInMutuallyExclusiveGroup: true,
          hasCheckedState: true,
          isChecked: true,
          hasSelectedState: true,
          hasEnabledState: true,
          isEnabled: true,
          isFocusable: true,
          hasTapAction: true,
          hasFocusAction: true,
        ),
      );
      expect(
        tester.getSemantics(_radio('reading')),
        matchesSemantics(
          label: 'Reading\nSuggested from Week 2',
          isInMutuallyExclusiveGroup: true,
          hasCheckedState: true,
          hasSelectedState: true,
          hasEnabledState: true,
          isEnabled: true,
          isFocusable: true,
          hasTapAction: true,
          hasFocusAction: true,
        ),
      );
      await expectA11yGuidelines(tester);
      handle.dispose();
    });

    testWidgets('keyboard: Tab reaches the habits, the arrow keys move '
        'between them (a radio group), Space selects a draft without writing, '
        'Tab reaches Save focus and Enter saves', (tester) async {
      final sheet = await _open(tester);
      const ids = ['workout', 'water', 'reading', 'meditation'];
      String? focusedHabit() {
        for (final id in ids) {
          if (_focusedWithin(_radio(id))) return id;
        }
        return null;
      }

      for (var i = 0; i < 6 && focusedHabit() == null; i++) {
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pumpAndSettle();
      }
      final reached = <String?>{focusedHabit()};
      for (var i = 0; i < 3; i++) {
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
        await tester.pumpAndSettle();
        reached.add(focusedHabit());
      }
      expect(reached, ids.toSet(), reason: 'every habit by keyboard');
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
      await tester.pumpAndSettle();
      expect(focusedHabit(), 'reading');
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      await tester.pumpAndSettle();
      expect(_draft(tester), 'reading');
      expect(sheet.chosen, isEmpty, reason: 'a draft is not a write');

      final saveButton = find.ancestor(
        of: _inSheet('Save focus'),
        matching: find.byWidgetPredicate((w) => w is ButtonStyleButton),
      );
      for (var i = 0; i < 6 && !_focusedWithin(saveButton); i++) {
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pumpAndSettle();
      }
      expect(_focusedWithin(saveButton), isTrue);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(sheet.chosen, ['reading']);
      expect(sheet.closed.single, isA<WeeklyFocusSaved>());
    });

    for (final layout in layoutMatrix) {
      testWidgets('${layout.name}: long names wrap in full, nothing overflows, '
          'every control is reachable', (tester) async {
        applyLayout(tester, layout);
        const long =
            'Practise the cello scales slowly for twenty minutes before '
            'breakfast every single morning';
        await _open(
          tester,
          reduceMotion: layout.reduceMotion,
          model: _model(
            habits: [_workout, _habit('long', long, 1), _reading],
            stored: _habit('long', long, 1),
          ),
        );
        expectNoLayoutErrors(tester, layout.name);
        final text = tester.widget<Text>(
          find.descendant(of: _radio('long'), matching: find.text(long)),
        );
        expect(text.maxLines, isNull);
        expect(text.overflow, isNot(TextOverflow.ellipsis));
        for (final label in ['Clear focus', 'Save focus']) {
          await tester.ensureVisible(_inSheet(label));
          await tester.pumpAndSettle();
          expect(_inSheet(label).hitTestable(), findsOneWidget, reason: label);
        }
        expectNoLayoutErrors(tester, layout.name);
      });
    }

    testWidgets('2× text, bold text and high contrast at 360 dp: guidelines '
        'pass', (tester) async {
      applyLayout(tester, phone2x);
      await _open(tester, highContrast: true, boldText: true);
      expectNoLayoutErrors(tester, 'high contrast, bold, 2×');
      await expectA11yGuidelines(tester);
    });

    testWidgets('reduced motion: the sheet is in place on its first frame', (
      tester,
    ) async {
      await _open(tester, reduceMotion: true, settle: false);
      await tester.pump();
      await tester.pump();
      expect(find.byType(WeeklyFocusSheet), findsOneWidget);
      final first = tester.getTopLeft(find.text('Focus for Week 3'));
      await tester.pump(const Duration(milliseconds: 100));
      expect(tester.getTopLeft(find.text('Focus for Week 3')), first);
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(find.text('Focus for Week 3')), first);
    });

    testWidgets('keyboard: focus returns to what opened the sheet when it '
        'closes', (tester) async {
      await _open(tester, tapOpen: false);
      final opener = find.ancestor(
        of: find.text('Open'),
        matching: find.byType(TextButton),
      );
      for (var i = 0; i < 4 && !_focusedWithin(opener); i++) {
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pumpAndSettle();
      }
      expect(_focusedWithin(opener), isTrue);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(find.byType(WeeklyFocusSheet), findsOneWidget);
      expect(_focusedWithin(opener), isFalse, reason: 'focus moved in');
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(find.byType(WeeklyFocusSheet), findsNothing);
      expect(_focusedWithin(opener), isTrue, reason: 'focus restored');
    });
  });
}
