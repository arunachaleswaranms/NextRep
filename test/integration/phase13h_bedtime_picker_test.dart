import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nextrep/app/router/app_router.dart';
import 'package:nextrep/core/time/local_date.dart';
import 'package:nextrep/domain/habit/night_time.dart';
import 'package:nextrep/domain/progress/habit_progress_rules.dart';
import 'package:nextrep/features/today/widgets/time_before_tile.dart';

import '../support/fakes.dart';
import '../support/layouts.dart';
import '../support/review_app.dart';
import '../support/review_db.dart';
import '../support/ui.dart';

/// Phase 13H correction F1 (finding 13H-A11Y-1): the bedtime time picker's
/// heading, measured with the real Roboto font.
///
/// In landscape (800 × 360 at 1.3× text) the old question "When did you go
/// to bed last night?" wrapped and Material's landscape header drew the
/// hour and minute over it (seen on the emulator and in a Roboto render).
/// The owner approved a shorter heading, "Last night's bedtime"; the
/// picker, its dial and keyboard modes, validation and saving are
/// unchanged.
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

/// Today with Sleep Before Target on and last night logged at 23:10.
Future<TestApp> _openToday(WidgetTester tester) async {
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
  await tester.pumpWidget(reviewApp(db, app.clock, AppRoutes.today));
  await tester.pumpAndSettle();
  await clearCelebrations(tester);
  return app;
}

Future<void> _openPicker(WidgetTester tester) async {
  await reveal(tester, find.byType(TimeBeforeHabitTile));
  await tester.tap(find.byType(TimeBeforeHabitTile));
  await tester.pumpAndSettle();
  expect(find.byType(TimePickerDialog), findsOneWidget);
}

Future<void> _close(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 5));
}

Finder _inPicker(Finder finder) =>
    find.descendant(of: find.byType(TimePickerDialog), matching: finder);

Finder _byTypeName(String name) =>
    _inPicker(find.byWidgetPredicate((w) => w.runtimeType.toString() == name));

/// The hour and minute controls, the ":" between them, AM / PM and the
/// dial (dial mode), or the hour and minute fields (keyboard mode).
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
  final dialog = tester.getRect(
    find
        .descendant(
          of: find.byType(TimePickerDialog),
          matching: find.byType(Material),
        )
        .first,
  );
  expect(
    dialog.inflate(0.5).contains(question.topLeft) &&
        dialog.inflate(0.5).contains(question.bottomRight),
    isTrue,
    reason: '$where: question $question inside the dialog $dialog',
  );
  expect(question.left, greaterThanOrEqualTo(-0.5), reason: where);
  expect(question.right, lessThanOrEqualTo(screen.width + 0.5), reason: where);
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

typedef _Config = ({
  String name,
  Layout layout,
  FakeAccessibilityFeatures? a11y,
});

Layout _l(String name, Size size, double text, {bool reduceMotion = false}) =>
    (name: name, size: size, text: text, reduceMotion: reduceMotion);

final List<_Config> _configs = [
  for (final layout in layoutMatrix)
    (name: layout.name, layout: layout, a11y: null),
  (
    name: 'phone landscape, 1× text',
    layout: _l('phone landscape, 1× text', const Size(800, 360), 1),
    a11y: null,
  ),
  (
    name: 'phone landscape, 2× text',
    layout: _l('phone landscape, 2× text', const Size(800, 360), 2),
    a11y: null,
  ),
  (
    name: 'phone landscape, 1.3× text, bold',
    layout: phoneLandscape13x,
    a11y: const FakeAccessibilityFeatures(boldText: true),
  ),
  (
    name: 'phone landscape, 1.3× text, harness high contrast',
    layout: phoneLandscape13x,
    a11y: const FakeAccessibilityFeatures(highContrast: true),
  ),
  (
    name: 'phone landscape, 1.3× text, reduced motion',
    layout: phoneLandscape13x,
    a11y: const FakeAccessibilityFeatures(disableAnimations: true),
  ),
  (
    name: 'phone, 2× text, bold',
    layout: phone2x,
    a11y: const FakeAccessibilityFeatures(boldText: true),
  ),
];

void _apply(WidgetTester tester, _Config config) {
  applyLayout(tester, config.layout);
  if (config.a11y case final features?) {
    tester.platformDispatcher.accessibilityFeaturesTestValue = features;
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
  }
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
    await _openPicker(tester);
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
      final mode = keyboard ? 'keyboard entry' : 'dial';
      // FINDING 13H-A11Y-1 (remaining at 2×): in landscape at 2× text the
      // shorter heading still wraps and "bedtime" is drawn under the hour
      // (Roboto: question to 128 dp, hour from 86.5 dp). The approved
      // correction was this heading only, so the remainder goes back to
      // the owner; kept as a failing check, skipped, not waived.
      final residual = config.name == 'phone landscape, 2× text' && !keyboard;
      testWidgets(
        '${residual ? 'FINDING 13H-A11Y-1 (remaining at 2×): ' : ''}'
        '${config.name}, $mode: the question is drawn in full and clear of '
        'the time controls (Roboto)',
        (tester) async {
          _apply(tester, config);
          await _openToday(tester);
          await _openPicker(tester);
          if (keyboard) {
            // The toggle's own action, so the question is checked even
            // where the action row is cut off (13H-A11Y-3, below).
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
          final where = '${config.name}, $mode';
          _expectQuestionClear(tester, config.layout.size, where);
          expectNoLayoutErrors(tester, where);
          await _close(tester);
        },
        skip: residual, // FINDING 13H-A11Y-1 (remaining at 2×): owner decision
      );
    }
  }

  // FINDING 13H-A11Y-3 (found in the F1 correction, pre-existing, not
  // caused by the heading): on the small landscape phone (568 × 320 at 1×)
  // Material's landscape time picker is taller than the screen allows, so
  // its bottom row (the keyboard toggle, Cancel and OK) is cut off by the
  // dialog's edge and can't be tapped at its centre. The Phase 13H sweep
  // checks only buttons it can hit, so it missed this. Owner decision;
  // skipped, not waived.
  testWidgets(
    'FINDING 13H-A11Y-3: small landscape 568 × 320, the time picker\'s '
    'keyboard toggle, Cancel and OK are inside the dialog and tappable',
    (tester) async {
      applyLayout(tester, smallLandscape);
      await _openToday(tester);
      await _openPicker(tester);
      final dialog = tester.getRect(
        find
            .descendant(
              of: find.byType(TimePickerDialog),
              matching: find.byType(Material),
            )
            .first,
      );
      for (final action in [
        _inPicker(find.byIcon(Icons.keyboard_outlined)),
        _inPicker(find.text('Cancel')),
        _inPicker(find.text('OK')),
      ]) {
        final rect = tester.getRect(action);
        expect(
          rect.bottom,
          lessThanOrEqualTo(dialog.bottom + 0.5),
          reason: '$action at $rect, dialog $dialog',
        );
        expect(action.hitTestable(), findsOneWidget, reason: '$action');
      }
      await _close(tester);
    },
    skip: true, // FINDING 13H-A11Y-3: owner decision
  );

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
