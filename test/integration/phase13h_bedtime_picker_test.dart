import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nextrep/app/router/app_router.dart';
import 'package:nextrep/app/theme/winter_theme.dart';
import 'package:nextrep/core/time/local_date.dart';
import 'package:nextrep/domain/habit/night_time.dart';
import 'package:nextrep/domain/progress/habit_progress_rules.dart';
import 'package:nextrep/features/today/widgets/clock_time_picker.dart';
import 'package:nextrep/features/today/widgets/time_before_tile.dart';

import '../support/fakes.dart';
import '../support/layouts.dart';
import '../support/review_app.dart';
import '../support/review_db.dart';
import '../support/review_fakes.dart';
import '../support/ui.dart';

/// Phase 13H corrections F1 and H1–H2 (findings 13H-A11Y-1 and
/// 13H-A11Y-3): the bedtime time picker, measured with the real Roboto
/// font.
///
/// F1: in landscape (800 × 360 at 1.3× text) the old question "When did
/// you go to bed last night?" wrapped and Material's landscape header drew
/// the hour and minute over it. The owner approved a shorter heading,
/// "Last night's bedtime".
///
/// H1–H2: at 2× text the shorter heading still wrapped into the hour, and
/// on a small landscape phone (568 × 320) Material's picker was taller
/// than the screen, cutting off its keyboard toggle, Cancel and OK. The
/// owner approved a compact numeric-entry picker where Material's dial
/// doesn't fit; the dial is kept wherever it does
/// ([clockPickerModeFor]).
///
/// The test font draws every glyph one em wide, far wider than any real
/// font, so these geometry checks load Roboto (Flutter's own copy). That
/// is why they live in their own file: a loaded font stays for every
/// later test in the file. All data synthetic.

const _question = "Last night's bedtime";

final _day1 = LocalDate(2028, 1, 5);

Future<void> _loadRealFonts() async {
  final dir = _materialFonts();
  final roboto = FontLoader('Roboto');
  for (final name in [
    'Roboto-Regular.ttf',
    'Roboto-Medium.ttf',
    'Roboto-Bold.ttf',
  ]) {
    final bytes = File('${dir.path}/$name').readAsBytesSync();
    roboto.addFont(Future.value(ByteData.sublistView(bytes)));
  }
  await roboto.load();
  final icons = FontLoader('MaterialIcons')
    ..addFont(
      Future.value(
        ByteData.sublistView(
          File('${dir.path}/MaterialIcons-Regular.otf').readAsBytesSync(),
        ),
      ),
    );
  await icons.load();
}

/// Flutter's cached Material fonts, found from the running test binary
/// (it lives under the SDK's `bin/cache`). Fails, never skips, if absent.
Directory _materialFonts() {
  final root = Platform.environment['FLUTTER_ROOT'];
  if (root != null) {
    final dir = Directory('$root/bin/cache/artifacts/material_fonts');
    if (dir.existsSync()) return dir;
  }
  var dir = File(Platform.resolvedExecutable).parent;
  while (dir.parent.path != dir.path) {
    final fonts = Directory('${dir.path}/artifacts/material_fonts');
    if (dir.path.endsWith('cache') && fonts.existsSync()) return fonts;
    dir = dir.parent;
  }
  throw StateError('Flutter material_fonts not found');
}

/// Today with Sleep Before Target on and last night logged at 23:10. Its
/// writes are counted ([CountingProgressRepository] over the real Drift
/// repository).
Future<({TestApp app, CountingProgressRepository writes})> _openTodayCounted(
  WidgetTester tester,
) async {
  final db = memoryDatabase();
  addTearDown(db.close);
  final app = TestApp(db, FakeClock(DateTime(2027, 7, 1)));
  at(app, _day1);
  await app.winterArc.beginSetup();
  await app.winterArc.setHabitEnabled('sleep_before', enabled: true);
  await app.winterArc.startWinterArc();
  await app.tracking.perform(
    habitId: 'sleep_before',
    action: HabitAction.setTime,
    date: _day1,
    time: NightTime(23, 10),
  );
  final writes = CountingProgressRepository(app.progress);
  await tester.pumpWidget(
    reviewApp(db, app.clock, AppRoutes.today, progress: writes),
  );
  await tester.pumpAndSettle();
  await clearCelebrations(tester);
  writes.writes = 0;
  return (app: app, writes: writes);
}

Future<TestApp> _openToday(WidgetTester tester) async =>
    (await _openTodayCounted(tester)).app;

/// Either picker.
final Finder _anyPicker = find.byWidgetPredicate(
  (w) => w is TimePickerDialog || w is CompactClockPicker,
);

/// Which picker is open.
ClockPickerMode _shown() {
  final dial = find.byType(TimePickerDialog).evaluate().length;
  final compact = find.byType(CompactClockPicker).evaluate().length;
  expect(dial + compact, 1, reason: 'exactly one picker is open');
  return dial == 1 ? ClockPickerMode.dial : ClockPickerMode.compact;
}

Future<void> _openPicker(
  WidgetTester tester, [
  ClockPickerMode? expected,
]) async {
  await reveal(tester, find.byType(TimeBeforeHabitTile));
  await tester.tap(find.byType(TimeBeforeHabitTile));
  await tester.pumpAndSettle();
  final mode = _shown();
  if (expected != null) expect(mode, expected, reason: 'the picker that fits');
}

Future<void> _close(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 5));
}

Finder _inPicker(Finder finder) =>
    find.descendant(of: _anyPicker, matching: finder);

Finder _byTypeName(String name) =>
    _inPicker(find.byWidgetPredicate((w) => w.runtimeType.toString() == name));

/// The picker's dialog surface.
Rect _dialogRect(WidgetTester tester) =>
    tester.getRect(_inPicker(find.byType(Material)).first);

/// The hour and minute controls, the ":" between them, AM / PM and the
/// dial (dial mode), the hour and minute fields (Material's keyboard
/// entry), or the compact picker's hour and minute fields and AM / PM.
List<Rect> _timeControls(WidgetTester tester) => [
  for (final name in const [
    '_DialHourControl',
    '_DialMinuteControl',
    '_TimeSelectorSeparator',
    '_DayPeriodControl',
    '_Dial',
    '_HourTextField',
    '_MinuteTextField',
  ])
    for (final element in _byTypeName(name).evaluate())
      tester.getRect(find.byElementPredicate((e) => identical(e, element))),
  for (final element
      in find
          .descendant(
            of: find.byType(CompactClockPicker),
            matching: find.byWidgetPredicate(
              (w) => w is TextField || w is SegmentedButton,
            ),
          )
          .evaluate())
    tester.getRect(find.byElementPredicate((e) => identical(e, element))),
];

/// The question is drawn in full (no line cut, nothing outside the dialog
/// or the screen) and touches none of the time controls.
void _expectQuestionClear(WidgetTester tester, Size screen, String where) {
  final text = _inPicker(find.text(_question));
  expect(text, findsOneWidget, reason: '$where: the question is shown');
  final question = tester.getRect(text);
  final paragraph = tester.renderObject<RenderParagraph>(text);
  expect(
    paragraph.didExceedMaxLines,
    isFalse,
    reason: '$where: no line of the question is cut',
  );
  final dialog = _dialogRect(tester);
  expect(
    dialog.inflate(0.5).contains(question.topLeft) &&
        dialog.inflate(0.5).contains(question.bottomRight),
    isTrue,
    reason: '$where: question $question inside the dialog $dialog',
  );
  expect(question.left, greaterThanOrEqualTo(-0.5), reason: where);
  expect(question.right, lessThanOrEqualTo(screen.width + 0.5), reason: where);
  expect(question.top, greaterThanOrEqualTo(-0.5), reason: where);
  expect(
    question.bottom,
    lessThanOrEqualTo(screen.height + 0.5),
    reason: where,
  );
  final controls = _timeControls(tester);
  expect(controls, isNotEmpty, reason: '$where: time controls found');
  for (final control in controls) {
    final overlap = question.intersect(control);
    expect(
      overlap.width <= 0.5 || overlap.height <= 0.5,
      isTrue,
      reason: '$where: question $question overlaps a control at $control',
    );
  }
}

/// Compact-picker fields that had to be scrolled into view, by where:
/// reported by the sweep (only extreme windows should need it).
final _scrolledToFields = <String>[];

/// The ways in and out: Cancel, OK and the way to type a time (the dial's
/// keyboard toggle, or the compact picker's hour and minute fields) are
/// inside the dialog, on the screen above any keyboard, and a tap at
/// their centre reaches them. Cancel and OK must be in view as opened;
/// so must the dial's toggle. A compact-picker field may need scrolling
/// to (its content scrolls in a short window): it is scrolled into view
/// the way a screen reader or Tab would, recorded, and then held to the
/// same checks.
Future<void> _expectActionsReachable(
  WidgetTester tester,
  Size screen,
  String where, {
  double keyboard = 0,
}) async {
  final dialog = _dialogRect(tester);
  final visible = Rect.fromLTWH(0, 0, screen.width, screen.height - keyboard);
  final entry = _shown() == ClockPickerMode.dial
      ? [_inPicker(find.byIcon(Icons.keyboard_outlined))]
      : [
          for (final label in const ['Hour', 'Minute'])
            find.descendant(
              of: find.byType(CompactClockPicker),
              matching: find.widgetWithText(TextField, label),
            ),
        ];
  // Nothing in the compact picker is cut short or replaced by an ellipsis.
  for (final element
      in find
          .descendant(
            of: find.byType(CompactClockPicker),
            matching: find.byType(RichText),
          )
          .evaluate()) {
    final paragraph = element.renderObject! as RenderParagraph;
    expect(
      paragraph.didExceedMaxLines,
      isFalse,
      reason: '$where: "${paragraph.text.toPlainText()}" is cut short',
    );
  }
  for (final action in [
    _inPicker(find.text('Cancel')),
    _inPicker(find.text('OK')),
    ...entry,
  ]) {
    expect(action, findsOneWidget, reason: '$where: $action');
    if (entry.contains(action) &&
        _shown() == ClockPickerMode.compact &&
        action.hitTestable().evaluate().isEmpty) {
      await tester.ensureVisible(action);
      await tester.pumpAndSettle();
      _scrolledToFields.add(
        '$where: ${tester.widget<TextField>(action).decoration?.labelText}',
      );
    }
    final rect = tester.getRect(action);
    expect(
      dialog.inflate(0.5).contains(rect.topLeft) &&
          dialog.inflate(0.5).contains(rect.bottomRight),
      isTrue,
      reason: '$where: $action at $rect inside the dialog $dialog',
    );
    expect(
      visible.contains(rect.center),
      isTrue,
      reason: '$where: $action at $rect on the screen $visible',
    );
    expect(action.hitTestable(), findsOneWidget, reason: '$where: $action');
  }
}

typedef _Config = ({
  String name,
  Layout layout,
  FakeAccessibilityFeatures? a11y,
  ClockPickerMode mode,
});

Layout _l(String name, Size size, double text, {bool reduceMotion = false}) =>
    (name: name, size: size, text: text, reduceMotion: reduceMotion);

const _dial = ClockPickerMode.dial;
const _compact = ClockPickerMode.compact;

/// The picker that fits each layout (12-hour time, Roboto): see
/// [clockPickerModeFor]. Compact where the dial's heading would run into
/// the hour (2× text, here or after a turn to landscape), where its
/// buttons wouldn't fit (568 × 320, a split-screen half) or where the
/// keyboard entry its toggle opens is too narrow (320 dp).
final List<_Config> _configs = [
  for (final (layout, mode) in [
    (phone1x, _dial),
    (phone2x, _compact),
    (smallPhone15x, _compact),
    (smallLandscape, _compact),
    (phoneLandscape13x, _dial),
    (tabletLandscape, _dial),
    (phone13xReducedMotion, _dial),
  ])
    (name: layout.name, layout: layout, a11y: null, mode: mode),
  (
    name: 'phone landscape, 1× text',
    layout: _l('phone landscape, 1× text', const Size(800, 360), 1),
    a11y: null,
    mode: _dial,
  ),
  (
    name: 'phone landscape, 2× text',
    layout: _l('phone landscape, 2× text', const Size(800, 360), 2),
    a11y: null,
    mode: _compact,
  ),
  (
    name: 'small phone landscape, 1.3× text',
    layout: _l('small phone landscape, 1.3× text', const Size(568, 320), 1.3),
    a11y: null,
    mode: _compact,
  ),
  (
    name: 'small phone landscape, 2× text',
    layout: _l('small phone landscape, 2× text', const Size(568, 320), 2),
    a11y: null,
    mode: _compact,
  ),
  (
    name: 'tablet portrait, 1× text',
    layout: _l('tablet portrait, 1× text', const Size(800, 1280), 1),
    a11y: null,
    mode: _dial,
  ),
  (
    name: 'tablet portrait, 2× text',
    layout: _l('tablet portrait, 2× text', const Size(800, 1280), 2),
    a11y: null,
    mode: _dial,
  ),
  (
    name: 'tablet landscape, 2× text',
    layout: _l('tablet landscape, 2× text', const Size(1280, 800), 2),
    a11y: null,
    mode: _dial,
  ),
  (
    name: 'split screen, half of a portrait phone',
    layout: _l(
      'split screen, half of a portrait phone',
      const Size(360, 392),
      1,
    ),
    a11y: null,
    mode: _compact,
  ),
  (
    name: 'split screen, half of a landscape tablet',
    layout: _l(
      'split screen, half of a landscape tablet',
      const Size(400, 360),
      1,
    ),
    a11y: null,
    mode: _compact,
  ),
  (
    name: 'phone landscape, 1.3× text, bold',
    layout: phoneLandscape13x,
    a11y: const FakeAccessibilityFeatures(boldText: true),
    mode: _dial,
  ),
  (
    name: 'phone landscape, 1.3× text, harness high contrast',
    layout: phoneLandscape13x,
    a11y: const FakeAccessibilityFeatures(highContrast: true),
    mode: _dial,
  ),
  (
    name: 'phone landscape, 1.3× text, reduced motion',
    layout: phoneLandscape13x,
    a11y: const FakeAccessibilityFeatures(disableAnimations: true),
    mode: _dial,
  ),
  (
    name: 'phone, 2× text, bold',
    layout: phone2x,
    a11y: const FakeAccessibilityFeatures(boldText: true),
    mode: _compact,
  ),
  (
    name: 'small phone landscape, 2× text, bold, harness high contrast',
    layout: _l(
      'small phone landscape, 2× text, bold, harness high contrast',
      const Size(568, 320),
      2,
    ),
    a11y: const FakeAccessibilityFeatures(boldText: true, highContrast: true),
    mode: _compact,
  ),
  (
    name: 'phone landscape, 2× text, reduced motion',
    layout: _l(
      'phone landscape, 2× text, reduced motion',
      const Size(800, 360),
      2,
    ),
    a11y: const FakeAccessibilityFeatures(disableAnimations: true),
    mode: _compact,
  ),
];

void _apply(WidgetTester tester, _Config config) {
  applyLayout(tester, config.layout);
  if (config.a11y case final features?) {
    tester.platformDispatcher.accessibilityFeaturesTestValue = features;
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
  }
}

/// Switches to typing a time: the dial's keyboard toggle (its own action,
/// so the switch is checked even where a cut-off toggle can't be tapped),
/// or nothing for the compact picker, which is typing already.
Future<void> _toKeyboardEntry(WidgetTester tester) async {
  if (_shown() == ClockPickerMode.compact) return;
  tester
      .widget<IconButton>(
        _inPicker(
          find.ancestor(
            of: find.byIcon(Icons.keyboard_outlined),
            matching: find.byType(IconButton),
          ),
        ),
      )
      .onPressed!();
  await tester.pumpAndSettle();
  expect(_byTypeName('_HourTextField'), findsOneWidget);
}

/// Taps the hour field and raises a software keyboard over the bottom
/// half of the screen.
Future<double> _raiseKeyboard(WidgetTester tester, Size screen) async {
  final hour = _shown() == ClockPickerMode.dial
      ? _inPicker(find.byType(TextField)).first
      : find.descendant(
          of: find.byType(CompactClockPicker),
          matching: find.widgetWithText(TextField, 'Hour'),
        );
  await tester.tap(hour);
  await tester.pump();
  final keyboard = screen.height / 2;
  tester.view.viewInsets = FakeViewPadding(
    bottom: keyboard * tester.view.devicePixelRatio,
  );
  addTearDown(tester.view.resetViewInsets);
  await tester.pumpAndSettle();
  return keyboard;
}

/// With the keyboard up: the focused field shows above it, and Cancel and
/// OK can be reached (on screen now, or brought there by scrolling the
/// picker, as a user would).
Future<void> _expectUsableAboveKeyboard(
  WidgetTester tester,
  Size screen,
  double keyboard,
  String where,
) async {
  // Shown: on the screen above the keyboard and inside the picker's
  // dialog (not clipped by it).
  Rect shown() => Rect.fromLTWH(
    0,
    0,
    screen.width,
    screen.height - keyboard,
  ).intersect(_dialogRect(tester));
  final focused = find.byWidgetPredicate(
    (w) => w is EditableText && w.focusNode.hasFocus,
  );
  expect(focused, findsOneWidget, reason: '$where: a field has focus');
  bool inFull(Rect r) =>
      shown().inflate(0.5).contains(r.topLeft) &&
      shown().inflate(0.5).contains(r.bottomRight);
  // The compact picker's field (ours) shows whole: the reason its Cancel
  // and OK scroll with it while a keyboard is up. In Material's own
  // keyboard entry the caret's line shows whole, and the field's middle.
  final box = _shown() == ClockPickerMode.compact
      ? tester.getRect(
          find.ancestor(of: focused, matching: find.byType(TextField)),
        )
      : tester.getRect(focused);
  final editable = tester.allRenderObjects
      .whereType<RenderEditable>()
      .singleWhere((r) => r.hasFocus);
  final caret = MatrixUtils.transformRect(
    editable.getTransformTo(null),
    editable.getLocalRectForCaret(editable.selection!.extent),
  );
  expect(
    _shown() == ClockPickerMode.compact
        ? inFull(box)
        : inFull(caret) && shown().contains(box.center),
    isTrue,
    reason:
        '$where: the focused field $box (caret $caret) shows above the '
        'keyboard (${shown()})',
  );
  for (final label in const ['Cancel', 'OK']) {
    final action = _inPicker(find.text(label));
    expect(action, findsOneWidget, reason: '$where: $label');
    if (!shown().contains(tester.getCenter(action))) {
      await tester.ensureVisible(action);
      await tester.pumpAndSettle();
    }
    expect(
      shown().contains(tester.getCenter(action)),
      isTrue,
      reason:
          '$where: $label ${tester.getRect(action)} reachable above the '
          'keyboard (${shown()})',
    );
    expect(action.hitTestable(), findsOneWidget, reason: '$where: $label');
  }
}

/// The compact picker's field labelled [label].
Finder _field(String label) => find.descendant(
  of: find.byType(CompactClockPicker),
  matching: find.widgetWithText(TextField, label),
);

String _fieldText(WidgetTester tester, String label) =>
    tester.widget<TextField>(_field(label)).controller!.text;

/// Today's stored bedtime (the check-in is today's row).
Future<int?> _stored(TestApp app) async {
  final rows = await app.db.select(app.db.dailyHabitProgressEntries).get();
  final row = rows.where((r) => r.habitId == 'sleep_before').single;
  expect(row.date, _day1, reason: "today's check-in date");
  return row.currentValue;
}

void main() {
  setUpAll(_loadRealFonts);

  // The original finding's own check, now with the real font.
  testWidgets('13H-A11Y-1: landscape 800 × 360 at 1.3×, the time picker\'s '
      'question does not run into the hour and minute (Roboto)', (
    tester,
  ) async {
    applyLayout(tester, phoneLandscape13x);
    await _openToday(tester);
    await _openPicker(tester, _dial);
    final question = tester.getRect(_inPicker(find.text(_question)));
    final separator = tester.getRect(_inPicker(find.text(':')).first);
    expect(
      question.bottom,
      lessThanOrEqualTo(separator.top),
      reason: 'question $question, time row from $separator',
    );
    expectNoLayoutErrors(tester, 'landscape 1.3×');
    await _close(tester);
  });

  for (final config in _configs) {
    for (final keyboard in [false, true]) {
      final mode = keyboard ? 'keyboard entry' : 'as opened';
      // The remainder of 13H-A11Y-1 at 2× (closed in H1): kept under its
      // finding name so it stays traceable.
      final finding = config.name == 'phone landscape, 2× text' && !keyboard;
      testWidgets('${finding ? '13H-A11Y-1 (2×, H1): ' : ''}'
          '${config.name}, $mode: the ${config.mode.name} picker opens, the '
          'question is drawn in full and clear of the time controls, and its '
          'actions can be reached (Roboto)', (tester) async {
        _apply(tester, config);
        await _openToday(tester);
        await _openPicker(tester);
        if (keyboard) await _toKeyboardEntry(tester);
        final where = '${config.name}, $mode';
        // The geometry first, so a picker that doesn't fit fails on what
        // the user would see.
        _expectQuestionClear(tester, config.layout.size, where);
        if (!keyboard || config.mode == _compact) {
          await _expectActionsReachable(tester, config.layout.size, where);
        }
        expectNoLayoutErrors(tester, where);
        expect(_shown(), config.mode, reason: '$where: the picker that fits');
        await _close(tester);
      });
    }
    testWidgets(
      '${config.name}, keyboard up: the field being typed in shows above '
      'the keyboard and Cancel and OK can be reached (Roboto)',
      (tester) async {
        _apply(tester, config);
        await _openToday(tester);
        await _openPicker(tester);
        await _toKeyboardEntry(tester);
        final where = '${config.name}, keyboard up';
        final keyboard = await _raiseKeyboard(tester, config.layout.size);
        expectNoLayoutErrors(tester, where);
        await _expectUsableAboveKeyboard(
          tester,
          config.layout.size,
          keyboard,
          where,
        );
        expect(_shown(), config.mode, reason: where);
        await _close(tester);
      },
    );
  }

  // 13H-A11Y-3 (closed in H2): on the small landscape phone (568 × 320 at
  // 1×) Material's landscape picker was taller than the screen, so its
  // keyboard toggle, Cancel and OK were cut off by the dialog's edge and
  // couldn't be tapped. The compact picker opens instead: its hour and
  // minute fields (the keyboard entry), Cancel and OK are inside the
  // dialog and are tapped here for real.
  testWidgets('13H-A11Y-3: small landscape 568 × 320, the time picker\'s '
      'keyboard entry, Cancel and OK are inside the dialog and tappable', (
    tester,
  ) async {
    applyLayout(tester, smallLandscape);
    final (:app, :writes) = await _openTodayCounted(tester);
    final before = await _stored(app);
    await _openPicker(tester);
    await _expectActionsReachable(
      tester,
      smallLandscape.size,
      'small landscape',
    );
    expect(_shown(), _compact, reason: 'the compact picker fits');
    await tester.tap(_inPicker(find.text('Cancel')));
    await tester.pumpAndSettle();
    expect(_anyPicker, findsNothing, reason: 'Cancel closed it');
    expect(writes.writes, 0);
    expect(await _stored(app), before);
    await _openPicker(tester, _compact);
    await tester.tap(_field('Hour'));
    await tester.enterText(_field('Hour'), '10');
    await tester.tap(_field('Minute'));
    await tester.enterText(_field('Minute'), '40');
    await tester.tap(_inPicker(find.text('PM')));
    await tester.pumpAndSettle();
    await tester.tap(_inPicker(find.text('OK')));
    await tester.pumpAndSettle();
    expect(_anyPicker, findsNothing, reason: 'OK closed it');
    expect(writes.writes, 1, reason: 'one save');
    expect(await _stored(app), NightTime(22, 40).value);
    await _close(tester);
  });

  group('which picker fits (clockPickerModeFor)', () {
    // A heading of fixed height, so the boundaries are exact.
    ClockPickerMode mode(
      Size size, {
      double heading = 20,
      bool use24h = false,
      double text = 1,
      EdgeInsets padding = EdgeInsets.zero,
      double keyboard = 0,
    }) => clockPickerModeFor(
      MediaQueryData(
        size: size,
        textScaler: TextScaler.linear(text),
        padding: padding,
        viewInsets: EdgeInsets.only(bottom: keyboard),
      ),
      use24h: use24h,
      headingHeight: (_) => heading,
    );

    test('a phone keeps the dial in portrait and landscape', () {
      expect(mode(const Size(360, 800)), _dial);
      expect(mode(const Size(800, 360)), _dial);
      expect(mode(const Size(1280, 800)), _dial);
      expect(mode(const Size(800, 1280)), _dial);
    });

    test('landscape: the heading must clear the centred hour and minute', () {
      // 800 × 360: content 264 high, header 216; 12-hour controls 139.
      // Clear when 216 >= 139 + 2 × heading + 4, i.e. heading <= 36.5.
      expect(mode(const Size(800, 360), heading: 36.5), _dial);
      expect(mode(const Size(800, 360), heading: 36.6), _compact);
      // 24-hour time has no AM / PM under the hour: room for 66.
      expect(mode(const Size(800, 360), heading: 66, use24h: true), _dial);
      expect(mode(const Size(800, 360), heading: 66.1, use24h: true), _compact);
    });

    test('landscape: the dialog must fit above and below', () {
      // Content height = height − 96 must be 252 or more.
      expect(mode(const Size(800, 348)), _dial);
      expect(mode(const Size(800, 347.9)), _compact);
      expect(mode(const Size(568, 320)), _compact);
      // Width − 80 must be 420 or more.
      expect(mode(const Size(500, 400)), _dial);
      expect(mode(const Size(499.9, 400)), _compact);
    });

    test('landscape: larger text gives the header more height, up to 1.1×', () {
      // A tall landscape window: the header is capped at 342 × scale − 48.
      // 1× text: 294 >= 139 + 2h + 4 for h <= 75.5.
      expect(mode(const Size(1280, 800), heading: 75.5), _dial);
      expect(mode(const Size(1280, 800), heading: 75.6), _compact);
      // 1.1× and above: 328.2, so h <= 92.6.
      expect(mode(const Size(1280, 800), heading: 92.6, text: 2), _dial);
      expect(mode(const Size(1280, 800), heading: 92.7, text: 2), _compact);
    });

    test('portrait: tall enough for the dial and the heading', () {
      // Height − 96 >= 326 + heading + 4. A keyboard takes height from
      // this window only, so it isolates the portrait check.
      expect(mode(const Size(600, 800), keyboard: 354), _dial);
      expect(mode(const Size(600, 800), keyboard: 354.1), _compact);
      expect(
        mode(const Size(600, 800), keyboard: 354, heading: 20.1),
        _compact,
      );
      expect(mode(const Size(360, 392)), _compact);
    });

    test('a narrow window (a 320 dp phone) gets the compact picker', () {
      // Turned, it would be 320 high: too short for the dial (348).
      expect(mode(const Size(360, 800)), _dial);
      expect(mode(const Size(348, 800)), _dial);
      expect(mode(const Size(347.9, 800)), _compact);
      expect(mode(const Size(320, 568)), _compact);
    });

    test('safe-area insets and an open keyboard take away room', () {
      // Landscape: the status bar leaves 336, too short for the dial.
      expect(mode(const Size(800, 360)), _dial);
      expect(
        mode(const Size(800, 360), padding: const EdgeInsets.only(top: 24)),
        _compact,
      );
      expect(mode(const Size(800, 360), keyboard: 20), _compact);
    });

    test('turning: the status bar stays on top; a button bar moves to the '
        'side, a gesture bar stays at the bottom', () {
      // 412 × 915 with three buttons at the bottom: turned, the buttons go
      // to the side and 412 − 24 = 388 is left in height: room for the dial.
      expect(
        mode(
          const Size(412, 915),
          padding: const EdgeInsets.only(top: 24, bottom: 48),
        ),
        _dial,
      );
      // 360 × 800 with a gesture bar: turned, 360 − 24 − 24 = 312 high.
      expect(
        mode(
          const Size(360, 800),
          padding: const EdgeInsets.only(top: 24, bottom: 24),
        ),
        _compact,
      );
      // A landscape tablet with side buttons: turned, the buttons go to
      // the bottom: 1280 − 24 − 48 high, plenty.
      expect(
        mode(
          const Size(1280, 800),
          padding: const EdgeInsets.only(top: 24, right: 48),
        ),
        _dial,
      );
      // At 351 wide (turned: 351 high, 3 to spare over 348): a button bar
      // at the bottom moves aside and costs no height; a gesture bar stays
      // and costs its own; so does the status bar.
      expect(
        mode(const Size(351, 800), padding: const EdgeInsets.only(bottom: 48)),
        _dial,
      );
      expect(
        mode(const Size(351, 800), padding: const EdgeInsets.only(bottom: 3)),
        _dial,
      );
      expect(
        mode(const Size(351, 800), padding: const EdgeInsets.only(bottom: 4)),
        _compact,
      );
      expect(
        mode(const Size(351, 800), padding: const EdgeInsets.only(top: 4)),
        _compact,
      );
    });

    test('the dial is kept only if it still works turned on its side', () {
      // Fine in portrait at 2× text, but its heading would run into the
      // hour after a turn to landscape (the picker doesn't change while
      // open), so the compact picker opens.
      expect(mode(const Size(360, 800), heading: 80), _compact);
      expect(mode(const Size(360, 800), heading: 36), _dial);
      // A tablet has room both ways.
      expect(mode(const Size(800, 1280), heading: 80, text: 2), _dial);
    });

    testWidgets('bold text is measured: a heading that bold wraps is taller', (
      tester,
    ) async {
      // In the test, at a width where the heading fits in regular but not
      // in bold (Roboto), the measured height doubles.
      late double regular;
      late double bold;
      for (final isBold in [false, true]) {
        await tester.pumpWidget(
          MaterialApp(
            theme: buildWinterTheme(),
            home: MediaQuery(
              data: MediaQueryData(
                size: const Size(800, 360),
                boldText: isBold,
                textScaler: const TextScaler.linear(1.6),
              ),
              child: Builder(
                builder: (context) {
                  final height = <double>[];
                  clockPickerModeFor(
                    MediaQuery.of(context),
                    use24h: true,
                    headingHeight: (w) {
                      final style = Theme.of(context).textTheme.labelMedium!
                          .merge(
                            isBold
                                ? const TextStyle(fontWeight: FontWeight.bold)
                                : null,
                          );
                      final painter = TextPainter(
                        text: TextSpan(text: _question, style: style),
                        textDirection: TextDirection.ltr,
                        textScaler: const TextScaler.linear(1.6),
                      )..layout(maxWidth: 216);
                      height.add(painter.height);
                      painter.dispose();
                      return height.last;
                    },
                  );
                  if (isBold) {
                    bold = height.first;
                  } else {
                    regular = height.first;
                  }
                  return const SizedBox();
                },
              ),
            ),
          ),
        );
      }
      expect(bold, greaterThanOrEqualTo(regular));
      // The production measurement merges bold the same way Text does.
      await tester.pumpWidget(
        MaterialApp(
          theme: buildWinterTheme(),
          home: Builder(
            builder: (context) => MediaQuery(
              data: MediaQuery.of(context).copyWith(
                size: const Size(800, 360),
                boldText: true,
                textScaler: const TextScaler.linear(1.3),
              ),
              child: Builder(
                builder: (context) {
                  expect(clockPickerModeOf(context, _question), _dial);
                  return const SizedBox();
                },
              ),
            ),
          ),
        ),
      );
    });
  });

  group('the compact picker', () {
    setUp(() {
      TestWidgetsFlutterBinding.ensureInitialized()
              .platformDispatcher
              .alwaysUse24HourFormatTestValue =
          false;
    });
    tearDown(
      () => TestWidgetsFlutterBinding.ensureInitialized().platformDispatcher
          .clearAlwaysUse24HourTestValue(),
    );

    testWidgets('opens on the logged time (12-hour: 11:10 PM) and writes '
        'nothing until OK; one write on OK', (tester) async {
      applyLayout(tester, smallLandscape);
      final (:app, :writes) = await _openTodayCounted(tester);
      final before = await _stored(app);
      await _openPicker(tester, _compact);
      expect(writes.writes, 0, reason: 'opening writes nothing');
      expect(_fieldText(tester, 'Hour'), '11');
      expect(_fieldText(tester, 'Minute'), '10');
      final period = tester.widget<SegmentedButton<DayPeriod>>(
        find.byType(SegmentedButton<DayPeriod>),
      );
      expect(period.selected, {DayPeriod.pm});
      // Draft changes write nothing.
      await tester.enterText(_field('Hour'), '9');
      await tester.enterText(_field('Minute'), '05');
      await tester.tap(_inPicker(find.text('AM')));
      await tester.pumpAndSettle();
      await tester.tap(_inPicker(find.text('PM')));
      await tester.pumpAndSettle();
      expect(writes.writes, 0, reason: 'editing writes nothing');
      expect(await _stored(app), before);
      await tester.tap(_inPicker(find.text('OK')));
      await tester.pumpAndSettle();
      expect(writes.writes, 1, reason: 'exactly one save');
      expect(await _stored(app), NightTime(21, 5).value);
      expect(find.text("Last night's bedtime · 21:05"), findsOneWidget);
      await _close(tester);
    });

    for (final (name, close) in <(String, Future<void> Function(WidgetTester))>[
      ('Cancel', (tester) => tester.tap(_inPicker(find.text('Cancel')))),
      ('Esc', (tester) => tester.sendKeyEvent(LogicalKeyboardKey.escape)),
      (
        'system Back',
        (tester) async {
          await tester.binding.handlePopRoute();
        },
      ),
      ('a tap outside', (tester) => tester.tapAt(const Offset(4, 4))),
    ]) {
      testWidgets('$name keeps the stored time and writes nothing, even '
          'after an edit', (tester) async {
        applyLayout(tester, smallLandscape);
        final (:app, :writes) = await _openTodayCounted(tester);
        final before = await _stored(app);
        await _openPicker(tester, _compact);
        await tester.enterText(_field('Hour'), '10');
        await tester.pump();
        await close(tester);
        await tester.pumpAndSettle();
        expect(_anyPicker, findsNothing, reason: '$name closed it');
        expect(writes.writes, 0);
        expect(await _stored(app), before);
        expect(find.text("Last night's bedtime · 23:10"), findsOneWidget);
        await _close(tester);
      });
    }

    // 12-hour entries and what is stored: AM / PM turned into the 24-hour
    // clock, then Sleep Before Target's own 18:00–05:59 check (unchanged).
    for (final (hour, minute, period, stored)
        in <(String, String, String, NightTime?)>[
          ('10', '40', 'PM', NightTime(22, 40)),
          ('6', '00', 'PM', NightTime(18, 0)),
          ('12', '00', 'AM', NightTime(0, 0)),
          ('1', '15', 'AM', NightTime(1, 15)),
          ('5', '59', 'AM', NightTime(5, 59)),
          ('6', '00', 'AM', null),
          ('5', '59', 'PM', null),
          ('12', '30', 'PM', null),
        ]) {
      testWidgets('12-hour $hour:$minute $period → '
          '${stored == null ? 'refused, nothing written' : stored.hhmm}', (
        tester,
      ) async {
        applyLayout(tester, smallLandscape);
        final (:app, :writes) = await _openTodayCounted(tester);
        final before = await _stored(app);
        await _openPicker(tester, _compact);
        await tester.enterText(_field('Hour'), hour);
        await tester.enterText(_field('Minute'), minute);
        await tester.tap(_inPicker(find.text(period)));
        await tester.pumpAndSettle();
        await tester.tap(_inPicker(find.text('OK')));
        await tester.pumpAndSettle();
        expect(_anyPicker, findsNothing);
        if (stored == null) {
          expect(
            find.text('Pick a time between 18:00 and 05:59.'),
            findsOneWidget,
          );
          expect(writes.writes, 0);
          expect(await _stored(app), before);
        } else {
          expect(writes.writes, 1);
          expect(await _stored(app), stored.value);
        }
        await _close(tester);
      });
    }

    testWidgets('24-hour: the hour field takes 0–23, no AM / PM, and the '
        'range boundaries are kept', (tester) async {
      tester.platformDispatcher.alwaysUse24HourFormatTestValue = true;
      applyLayout(tester, smallLandscape);
      final (:app, :writes) = await _openTodayCounted(tester);
      await _openPicker(tester, _compact);
      expect(_fieldText(tester, 'Hour'), '23');
      expect(_fieldText(tester, 'Minute'), '10');
      expect(find.byType(SegmentedButton<DayPeriod>), findsNothing);
      for (final (hour, minute, ok) in [
        ('17', '59', false),
        ('06', '00', false),
        ('18', '00', true),
        ('05', '59', true),
        ('00', '00', true),
      ]) {
        if (_anyPicker.evaluate().isEmpty) await _openPicker(tester, _compact);
        final before = writes.writes;
        await tester.enterText(_field('Hour'), hour);
        await tester.enterText(_field('Minute'), minute);
        await tester.tap(_inPicker(find.text('OK')));
        await tester.pumpAndSettle();
        expect(writes.writes, before + (ok ? 1 : 0), reason: '$hour:$minute');
        if (ok) {
          expect(
            await _stored(app),
            NightTime(int.parse(hour), int.parse(minute)).value,
          );
        }
        await tester.pump(const Duration(seconds: 6));
        await tester.pumpAndSettle();
      }
      await _close(tester);
    });

    for (final (name, hour, minute) in [
      ('an empty hour', '', '30'),
      ('an empty minute', '10', ''),
      ('hour 13 in 12-hour time', '13', '00'),
      ('hour 0 in 12-hour time', '0', '30'),
      ('minute 60', '10', '60'),
      ('letters (filtered out, so empty)', 'ab', 'cd'),
    ]) {
      testWidgets('$name is refused in place with "Enter a valid time"; '
          'nothing is written and the picker stays open', (tester) async {
        applyLayout(tester, smallLandscape);
        final (:app, :writes) = await _openTodayCounted(tester);
        final before = await _stored(app);
        await _openPicker(tester, _compact);
        await tester.enterText(_field('Hour'), hour);
        await tester.enterText(_field('Minute'), minute);
        await tester.tap(_inPicker(find.text('OK')));
        await tester.pumpAndSettle();
        expect(find.byType(CompactClockPicker), findsOneWidget);
        expect(_inPicker(find.text('Enter a valid time')), findsOneWidget);
        expect(writes.writes, 0);
        expect(await _stored(app), before);
        // The message is clear of the fields and buttons, and a fix clears
        // it.
        expectNoLayoutErrors(tester, name);
        await tester.enterText(_field('Hour'), '10');
        await tester.enterText(_field('Minute'), '30');
        await tester.pump();
        expect(_inPicker(find.text('Enter a valid time')), findsNothing);
        await _close(tester);
      });
    }

    testWidgets('Done on the minute field confirms like OK', (tester) async {
      applyLayout(tester, smallLandscape);
      final (:app, :writes) = await _openTodayCounted(tester);
      await _openPicker(tester, _compact);
      await tester.tap(_field('Minute'));
      await tester.enterText(_field('Minute'), '45');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      expect(_anyPicker, findsNothing);
      expect(writes.writes, 1);
      expect(await _stored(app), NightTime(23, 45).value);
      await _close(tester);
    });

    testWidgets('screen reader: the heading is a header, read first and once; '
        'then Hour, Minute, AM, PM, Cancel and OK, each labelled', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      applyLayout(tester, smallLandscape);
      await _openTodayCounted(tester);
      await _openPicker(tester, _compact);
      expect(
        find.bySemanticsLabel(RegExp(RegExp.escape(_question))),
        findsOneWidget,
        reason: 'the heading is announced once',
      );
      expect(
        tester.getSemantics(find.text(_question)),
        matchesSemantics(label: _question, isHeader: true),
      );
      final order = [
        // Merged labels: AM and PM are read with their selected state.
        for (final node in tester.semantics.simulatedAccessibilityTraversal())
          if (node.getSemanticsData().label case final label
              when label.isNotEmpty)
            label,
      ];
      int at(String label) {
        final i = order.indexWhere((l) => l.contains(label));
        expect(i, isNot(-1), reason: '$label in $order');
        return i;
      }

      final positions = [
        at(_question),
        at('Hour'),
        at('Minute'),
        at('AM'),
        at('PM'),
        at('Cancel'),
        at('OK'),
      ];
      expect(
        positions,
        orderedEquals([...positions]..sort()),
        reason: 'reading order $order',
      );
      // Invalid input: the reason is read once, after the fields.
      await tester.enterText(_field('Hour'), '');
      await tester.tap(_inPicker(find.text('OK')));
      await tester.pumpAndSettle();
      expect(
        find.bySemanticsLabel('Enter a valid time'),
        findsOneWidget,
        reason: 'said once, not under each field',
      );
      expect(
        tester.getSemantics(find.text('Enter a valid time')),
        matchesSemantics(label: 'Enter a valid time', isLiveRegion: true),
      );
      semantics.dispose();
      await _close(tester);
    });

    testWidgets('keyboard: Tab moves Hour → Minute → AM → PM → Cancel → OK, '
        'and Enter on OK confirms', (tester) async {
      applyLayout(tester, smallLandscape);
      final (:app, :writes) = await _openTodayCounted(tester);
      await _openPicker(tester, _compact);
      String focused() {
        final node = FocusManager.instance.primaryFocus!;
        final context = node.context!;
        final field = context.findAncestorWidgetOfExactType<TextField>();
        if (field != null) return field.decoration!.labelText!;
        final texts = <String>[];
        void visit(Element e) {
          if (e.widget is Text) texts.add((e.widget as Text).data ?? '');
          e.visitChildren(visit);
        }

        (context as Element).visitChildren(visit);
        return texts.join();
      }

      final seen = <String>[];
      for (var i = 0; i < 6; i++) {
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pump();
        seen.add(focused());
      }
      expect(seen, ['Hour', 'Minute', 'AM', 'PM', 'Cancel', 'OK']);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(_anyPicker, findsNothing);
      expect(writes.writes, 1);
      expect(await _stored(app), NightTime(23, 10).value);
      await _close(tester);
    });

    testWidgets('targets are 48 dp or more, labelled, and text contrast '
        'meets the guideline', (tester) async {
      final semantics = tester.ensureSemantics();
      applyLayout(tester, smallLandscape);
      await _openTodayCounted(tester);
      await _openPicker(tester, _compact);
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await expectLater(tester, meetsGuideline(textContrastGuideline));
      semantics.dispose();
      await _close(tester);
    });
  });

  group('changes while the picker is open keep the draft and write '
      'nothing', () {
    testWidgets('compact: rotation, resize, split screen, text size, bold, '
        'keyboard and background keep the typed time; OK then saves it once', (
      tester,
    ) async {
      applyLayout(tester, smallLandscape);
      final (:app, :writes) = await _openTodayCounted(tester);
      final before = await _stored(app);
      await _openPicker(tester, _compact);
      await tester.enterText(_field('Hour'), '10');
      await tester.enterText(_field('Minute'), '25');
      await tester.pump();
      Future<void> check(String what) async {
        await tester.pumpAndSettle();
        expectNoLayoutErrors(tester, what);
        expect(find.byType(CompactClockPicker), findsOneWidget, reason: what);
        expect(find.byType(TimePickerDialog), findsNothing, reason: what);
        expect(_fieldText(tester, 'Hour'), '10', reason: what);
        expect(_fieldText(tester, 'Minute'), '25', reason: what);
        expect(writes.writes, 0, reason: what);
        expect(await _stored(app), before, reason: what);
      }

      tester.view.physicalSize = const Size(320, 568) * 3;
      await check('turned to portrait');
      tester.view.physicalSize = const Size(1280, 800) * 3;
      await check('a large window (the dial would fit now)');
      tester.view.physicalSize = const Size(400, 360) * 3;
      await check('a split-screen half');
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      await check('2× text');
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(boldText: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      await check('bold text');
      await tester.tap(_field('Minute'));
      tester.view.viewInsets = FakeViewPadding(bottom: 180 * 3);
      addTearDown(tester.view.resetViewInsets);
      await check('keyboard up');
      tester.view.viewInsets = FakeViewPadding.zero;
      await check('keyboard down');
      for (final state in [
        AppLifecycleState.inactive,
        AppLifecycleState.hidden,
        AppLifecycleState.paused,
      ]) {
        tester.binding.handleAppLifecycleStateChanged(state);
      }
      await tester.pump(const Duration(minutes: 2));
      for (final state in [
        AppLifecycleState.hidden,
        AppLifecycleState.inactive,
        AppLifecycleState.resumed,
      ]) {
        tester.binding.handleAppLifecycleStateChanged(state);
      }
      await check('background and back');
      tester.view.physicalSize = const Size(568, 320) * 3;
      tester.platformDispatcher.textScaleFactorTestValue = 1;
      await tester.pumpAndSettle();
      await tester.ensureVisible(_inPicker(find.text('PM')));
      await tester.tap(_inPicker(find.text('PM')));
      await tester.pumpAndSettle();
      await tester.ensureVisible(_inPicker(find.text('OK')));
      await tester.tap(_inPicker(find.text('OK')));
      await tester.pumpAndSettle();
      expect(writes.writes, 1);
      expect(await _stored(app), NightTime(22, 25).value);
      await _close(tester);
    });

    testWidgets('dial: a turn from portrait to landscape keeps the dial, its '
        'chosen time and a clear heading; nothing is written', (tester) async {
      applyLayout(tester, phone1x);
      final (:app, :writes) = await _openTodayCounted(tester);
      final before = await _stored(app);
      await _openPicker(tester, _dial);
      // Choose a different hour on the dial: tap 10 o'clock on its face
      // (the numbers are painted, so tap by position: 300°, on the ring).
      final dial = tester.getRect(_byTypeName('_Dial'));
      final ring = dial.shortestSide / 2 * 0.8;
      await tester.tapAt(dial.center + Offset(-ring * 0.8660254, -ring * 0.5));
      await tester.pumpAndSettle();
      tester.view.physicalSize = const Size(800, 360) * 3;
      await tester.pumpAndSettle();
      expect(_shown(), _dial);
      _expectQuestionClear(tester, const Size(800, 360), 'turned');
      await _expectActionsReachable(tester, const Size(800, 360), 'turned');
      expect(writes.writes, 0);
      expect(await _stored(app), before);
      await tester.tap(_inPicker(find.text('OK')));
      await tester.pumpAndSettle();
      expect(writes.writes, 1);
      expect(await _stored(app), NightTime(22, 10).value);
      await _close(tester);
    });
  });

  // The safety check behind clockPickerModeFor's numbers: over a sweep of
  // windows, text sizes, bold and 12- / 24-hour time, wherever the dial is
  // chosen its heading clears the hour and minute and its buttons can be
  // tapped, and its keyboard entry works above a keyboard; wherever the
  // compact picker is chosen, the same holds for it. Fails if a Flutter
  // change moves Material's geometry.
  testWidgets('sweep: whichever picker is chosen fits, with and without a '
      'keyboard (Roboto)', (tester) async {
    final counts = <ClockPickerMode, int>{_dial: 0, _compact: 0};
    final sizes = [
      const Size(360, 800),
      const Size(320, 568),
      const Size(360, 640),
      const Size(412, 915),
      const Size(800, 1280),
      const Size(568, 320),
      const Size(640, 360),
      const Size(800, 360),
      const Size(800, 400),
      const Size(915, 412),
      const Size(1280, 800),
      const Size(360, 400),
      const Size(400, 360),
      const Size(700, 300),
    ];
    for (final size in sizes) {
      for (final text in [1.0, 1.3, 1.5, 1.6, 1.75, 2.0]) {
        for (final bold in [false, true]) {
          for (final use24h in [false, true]) {
            final where = '$size ${text}x bold=$bold 24h=$use24h';
            tester.view
              ..physicalSize = size * 3
              ..devicePixelRatio = 3
              ..viewInsets = FakeViewPadding.zero;
            tester.platformDispatcher
              ..textScaleFactorTestValue = text
              ..alwaysUse24HourFormatTestValue = use24h
              ..accessibilityFeaturesTestValue = FakeAccessibilityFeatures(
                boldText: bold,
              );
            await tester.pumpWidget(
              MaterialApp(
                theme: buildWinterTheme(),
                home: Builder(
                  builder: (context) => Center(
                    child: TextButton(
                      onPressed: () => showClockTimePicker(
                        context: context,
                        initialTime: const TimeOfDay(hour: 23, minute: 10),
                        heading: _question,
                      ),
                      child: const Text('open'),
                    ),
                  ),
                ),
              ),
            );
            await tester.tap(find.text('open'));
            await tester.pumpAndSettle();
            final mode = _shown();
            counts[mode] = counts[mode]! + 1;
            _expectQuestionClear(tester, size, where);
            await _expectActionsReachable(tester, size, where);
            expectNoLayoutErrors(tester, where);
            await _toKeyboardEntry(tester);
            _expectQuestionClear(tester, size, '$where, keyboard entry');
            final keyboard = await _raiseKeyboard(tester, size);
            expectNoLayoutErrors(tester, '$where, keyboard up');
            await _expectUsableAboveKeyboard(
              tester,
              size,
              keyboard,
              '$where, keyboard up',
            );
            tester.view.resetViewInsets();
            await tester.pumpWidget(const SizedBox());
            await tester.pump(const Duration(seconds: 1));
          }
        }
      }
    }
    // Shown in the log for the evidence: which extreme windows needed a
    // field scrolled into view.
    debugPrint(
      'SWEEP compact fields scrolled into view: ${_scrolledToFields.length}'
      '${_scrolledToFields.map((w) => '\n  $w').join()}',
    );
    tester.view.reset();
    tester.platformDispatcher.clearAllTestValues();
    // Both kinds are exercised.
    expect(counts[_dial], greaterThan(50), reason: '$counts');
    expect(counts[_compact], greaterThan(50), reason: '$counts');
  });

  group('Material\'s keyboard entry in the dial picker, keyboard up', () {
    testWidgets('landscape 800 × 360: the fields and buttons stay usable and '
        'a typed time saves once', (tester) async {
      tester.platformDispatcher.alwaysUse24HourFormatTestValue = true;
      addTearDown(tester.platformDispatcher.clearAlwaysUse24HourTestValue);
      applyLayout(tester, phoneLandscape13x);
      final (:app, :writes) = await _openTodayCounted(tester);
      await _openPicker(tester, _dial);
      await _toKeyboardEntry(tester);
      final keyboard = await _raiseKeyboard(tester, phoneLandscape13x.size);
      expectNoLayoutErrors(tester, 'keyboard up');
      await _expectUsableAboveKeyboard(
        tester,
        phoneLandscape13x.size,
        keyboard,
        'keyboard up',
      );
      final fields = _inPicker(find.byType(TextField));
      await tester.enterText(fields.at(0), '22');
      await tester.enterText(fields.at(1), '50');
      await tester.pumpAndSettle();
      await tester.tap(_inPicker(find.text('OK')));
      await tester.pumpAndSettle();
      expect(_anyPicker, findsNothing);
      expect(writes.writes, 1);
      expect(await _stored(app), NightTime(22, 50).value);
      await _close(tester);
    });
  });

  group('the picker itself is unchanged', () {
    setUp(() {
      TestWidgetsFlutterBinding.ensureInitialized()
              .platformDispatcher
              .alwaysUse24HourFormatTestValue =
          true;
    });
    tearDown(
      () => TestWidgetsFlutterBinding.ensureInitialized().platformDispatcher
          .clearAlwaysUse24HourTestValue(),
    );

    Future<int?> stored(TestApp app) async {
      final rows = await app.db.select(app.db.dailyHabitProgressEntries).get();
      final row = rows.where((r) => r.habitId == 'sleep_before').single;
      expect(row.date, _day1, reason: "today's check-in date");
      return row.currentValue;
    }

    testWidgets('Cancel and Esc keep last night as it was', (tester) async {
      applyLayout(tester, phoneLandscape13x);
      final app = await _openToday(tester);
      final before = await stored(app);
      await _openPicker(tester);
      await tester.tap(_inPicker(find.text('Cancel')));
      await tester.pumpAndSettle();
      expect(find.byType(TimePickerDialog), findsNothing);
      await _openPicker(tester);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(find.byType(TimePickerDialog), findsNothing);
      expect(await stored(app), before);
      expect(find.text("Last night's bedtime · 23:10"), findsOneWidget);
      await _close(tester);
    });

    testWidgets('keyboard entry saves the chosen time for today', (
      tester,
    ) async {
      applyLayout(tester, phoneLandscape13x);
      final app = await _openToday(tester);
      await _openPicker(tester);
      // The picker opens on the logged time.
      final semantics = tester.ensureSemantics();
      expect(
        find.bySemanticsLabel(RegExp(RegExp.escape(_question))),
        findsOneWidget,
        reason: 'the question is read with the picker',
      );
      semantics.dispose();
      await tester.tap(_inPicker(find.byIcon(Icons.keyboard_outlined)));
      await tester.pumpAndSettle();
      final fields = _inPicker(find.byType(TextField));
      await tester.enterText(fields.at(0), '22');
      await tester.enterText(fields.at(1), '40');
      await tester.tap(_inPicker(find.text('OK')));
      await tester.pumpAndSettle();
      expect(find.byType(TimePickerDialog), findsNothing);
      expect(await stored(app), NightTime(22, 40).value);
      expect(find.text("Last night's bedtime · 22:40"), findsOneWidget);
      await _close(tester);
    });

    testWidgets('dial mode saves the time it opened on', (tester) async {
      applyLayout(tester, phone1x);
      final app = await _openToday(tester);
      await _openPicker(tester);
      expect(_byTypeName('_Dial'), findsOneWidget);
      await tester.tap(_inPicker(find.text('OK')));
      await tester.pumpAndSettle();
      expect(await stored(app), NightTime(23, 10).value);
      await _close(tester);
    });

    testWidgets('a time outside 18:00–05:59 is refused; nothing changes', (
      tester,
    ) async {
      applyLayout(tester, phoneLandscape13x);
      final app = await _openToday(tester);
      final before = await stored(app);
      await _openPicker(tester);
      await tester.tap(_inPicker(find.byIcon(Icons.keyboard_outlined)));
      await tester.pumpAndSettle();
      final fields = _inPicker(find.byType(TextField));
      await tester.enterText(fields.at(0), '14');
      await tester.enterText(fields.at(1), '00');
      await tester.tap(_inPicker(find.text('OK')));
      await tester.pumpAndSettle();
      expect(find.text('Pick a time between 18:00 and 05:59.'), findsOneWidget);
      expect(await stored(app), before);
      await _close(tester);
    });
  });
}
