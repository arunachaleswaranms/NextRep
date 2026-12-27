import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nextrep/shared/widgets/clock_time_picker.dart';

/// Checks on the app's time picker ([showClockTimePicker]): Material's
/// dial where it fits, else [CompactClockPicker]. Written for Today's
/// bedtime picker in Phase 13H corrections H1–H2 and shared, unchanged,
/// with the final corrections' H4 tests (finding 13H-A11Y-4), which hold
/// the habit editor, habit setup, the reminder times and active hours to
/// the same checks. The heading each check looks for is the caller's.
///
/// The test font draws every glyph one em wide, far wider than any real
/// font, so geometry checks load Roboto ([loadRealFonts], Flutter's own
/// copy). A loaded font stays for every later test in the file, so files
/// that use it load it in `setUpAll`.

/// Loads Roboto and the Material icons from Flutter's cache.
Future<void> loadRealFonts() async {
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

/// Either picker.
final Finder anyClockPicker = find.byWidgetPredicate(
  (w) => w is TimePickerDialog || w is CompactClockPicker,
);

/// Which picker is open.
ClockPickerMode shownClockPicker() {
  final dial = find.byType(TimePickerDialog).evaluate().length;
  final compact = find.byType(CompactClockPicker).evaluate().length;
  expect(dial + compact, 1, reason: 'exactly one picker is open');
  return dial == 1 ? ClockPickerMode.dial : ClockPickerMode.compact;
}

Finder inClockPicker(Finder finder) =>
    find.descendant(of: anyClockPicker, matching: finder);

Finder clockPickerPartNamed(String name) => inClockPicker(
  find.byWidgetPredicate((w) => w.runtimeType.toString() == name),
);

/// The picker's dialog surface.
Rect clockPickerDialogRect(WidgetTester tester) =>
    tester.getRect(inClockPicker(find.byType(Material)).first);

/// The hour and minute controls, the ":" between them, AM / PM and the
/// dial (dial mode), the hour and minute fields (Material's keyboard
/// entry), or the compact picker's hour and minute fields and AM / PM.
List<Rect> clockPickerTimeControls(WidgetTester tester) => [
  for (final name in const [
    '_DialHourControl',
    '_DialMinuteControl',
    '_TimeSelectorSeparator',
    '_DayPeriodControl',
    '_Dial',
    '_HourTextField',
    '_MinuteTextField',
  ])
    for (final element in clockPickerPartNamed(name).evaluate())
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

/// [heading] is drawn in full (no line cut, nothing outside the dialog or
/// the screen) and touches none of the time controls.
void expectClockPickerHeadingClear(
  WidgetTester tester,
  String heading,
  Size screen,
  String where,
) {
  final text = inClockPicker(find.text(heading));
  expect(text, findsOneWidget, reason: '$where: the heading is shown');
  final rect = tester.getRect(text);
  final paragraph = tester.renderObject<RenderParagraph>(text);
  expect(
    paragraph.didExceedMaxLines,
    isFalse,
    reason: '$where: no line of the heading is cut',
  );
  final dialog = clockPickerDialogRect(tester);
  expect(
    dialog.inflate(0.5).contains(rect.topLeft) &&
        dialog.inflate(0.5).contains(rect.bottomRight),
    isTrue,
    reason: '$where: heading $rect inside the dialog $dialog',
  );
  expect(rect.left, greaterThanOrEqualTo(-0.5), reason: where);
  expect(rect.right, lessThanOrEqualTo(screen.width + 0.5), reason: where);
  expect(rect.top, greaterThanOrEqualTo(-0.5), reason: where);
  expect(rect.bottom, lessThanOrEqualTo(screen.height + 0.5), reason: where);
  final controls = clockPickerTimeControls(tester);
  expect(controls, isNotEmpty, reason: '$where: time controls found');
  for (final control in controls) {
    final overlap = rect.intersect(control);
    expect(
      overlap.width <= 0.5 || overlap.height <= 0.5,
      isTrue,
      reason: '$where: heading $rect overlaps a control at $control',
    );
  }
}

/// The ways in and out: Cancel, OK and the way to type a time (the dial's
/// keyboard toggle, or the compact picker's hour and minute fields) are
/// inside the dialog, on the screen above any keyboard, and a tap at
/// their centre reaches them. Cancel and OK must be in view as opened;
/// so must the dial's toggle. A compact-picker field may need scrolling
/// to (its content scrolls in a short window): it is scrolled into view
/// the way a screen reader or Tab would, added to [scrolledToFields] if
/// given, and then held to the same checks.
Future<void> expectClockPickerActionsReachable(
  WidgetTester tester,
  Size screen,
  String where, {
  double keyboard = 0,
  List<String>? scrolledToFields,
}) async {
  final dialog = clockPickerDialogRect(tester);
  final visible = Rect.fromLTWH(0, 0, screen.width, screen.height - keyboard);
  final entry = shownClockPicker() == ClockPickerMode.dial
      ? [inClockPicker(find.byIcon(Icons.keyboard_outlined))]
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
    inClockPicker(find.text('Cancel')),
    inClockPicker(find.text('OK')),
    ...entry,
  ]) {
    expect(action, findsOneWidget, reason: '$where: $action');
    if (entry.contains(action) &&
        shownClockPicker() == ClockPickerMode.compact &&
        action.hitTestable().evaluate().isEmpty) {
      await tester.ensureVisible(action);
      await tester.pumpAndSettle();
      scrolledToFields?.add(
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

/// Switches to typing a time: the dial's keyboard toggle (its own action,
/// so the switch is checked even where a cut-off toggle can't be tapped),
/// or nothing for the compact picker, which is typing already.
Future<void> toClockPickerKeyboardEntry(WidgetTester tester) async {
  if (shownClockPicker() == ClockPickerMode.compact) return;
  tester
      .widget<IconButton>(
        inClockPicker(
          find.ancestor(
            of: find.byIcon(Icons.keyboard_outlined),
            matching: find.byType(IconButton),
          ),
        ),
      )
      .onPressed!();
  await tester.pumpAndSettle();
  expect(clockPickerPartNamed('_HourTextField'), findsOneWidget);
}

/// Taps the hour field and raises a software keyboard over the bottom
/// half of the screen.
Future<double> raiseClockPickerKeyboard(
  WidgetTester tester,
  Size screen,
) async {
  final hour = shownClockPicker() == ClockPickerMode.dial
      ? inClockPicker(find.byType(TextField)).first
      : compactClockField('Hour');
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
Future<void> expectClockPickerUsableAboveKeyboard(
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
  ).intersect(clockPickerDialogRect(tester));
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
  final compact = shownClockPicker() == ClockPickerMode.compact;
  final box = compact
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
    compact ? inFull(box) : inFull(caret) && shown().contains(box.center),
    isTrue,
    reason:
        '$where: the focused field $box (caret $caret) shows above the '
        'keyboard (${shown()})',
  );
  for (final label in const ['Cancel', 'OK']) {
    final action = inClockPicker(find.text(label));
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
Finder compactClockField(String label) => find.descendant(
  of: find.byType(CompactClockPicker),
  matching: find.widgetWithText(TextField, label),
);

String compactClockFieldText(WidgetTester tester, String label) =>
    tester.widget<TextField>(compactClockField(label)).controller!.text;
