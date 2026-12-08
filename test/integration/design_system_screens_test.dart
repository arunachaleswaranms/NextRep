import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nextrep/app/router/app_router.dart';
import 'package:nextrep/app/theme/winter_tokens.dart';
import 'package:nextrep/core/time/local_date.dart';

import '../support/a11y.dart';
import '../support/fakes.dart';
import '../support/pause_support.dart';
import '../support/review_app.dart';
import '../support/ui.dart';

/// Phase 13B (spec § 4.1, § 10 X1, X9; DS1, DS8, DS9): the whole app picks
/// the high-contrast palette when the platform asks for it, and the
/// screens no earlier sweep checked against the Flutter accessibility
/// guidelines (tap targets, labels, text contrast) meet them, at 1× and
/// 2× text, with high contrast off and on. All data synthetic.

final _day1 = LocalDate(2028, 10, 1);

/// Screens without a guideline check before Phase 13B, with an active Arc
/// (the settings screens) or without one (onboarding).
const _withArc = [
  AppRoutes.about,
  AppRoutes.reminders,
  AppRoutes.focusGuard,
  AppRoutes.arcs,
];

/// A text each screen shows, so a redirect can't pass for the screen.
const _shows = {
  AppRoutes.onboarding: 'WINTER ARC',
  AppRoutes.about: 'Every rep counts.',
  AppRoutes.reminders: 'Daily reminder',
  // Phase 13D: the eyebrow that repeated the title is gone.
  AppRoutes.focusGuard: 'Stay aware of time spent in selected apps.',
  AppRoutes.arcs: 'ROLLING WINTER ARC',
};

enum _Seed { none, setup, active }

Future<void> _open(
  WidgetTester tester,
  String route, {
  bool arc = false,
  _Seed? seed,
}) async {
  final db = memoryDatabase();
  addTearDown(db.close);
  final app = TestApp(db, FakeClock(DateTime(2028, 9, 27)));
  switch (seed ?? (arc ? _Seed.active : _Seed.none)) {
    case _Seed.none:
      break;
    case _Seed.setup:
      await app.winterArc.beginSetup();
    case _Seed.active:
      await startRolling(app, _day1);
  }
  await tester.pumpWidget(reviewApp(db, app.clock, route));
  await tester.pumpAndSettle();
  await clearCelebrations(tester);
}

Future<void> _close(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 5));
}

void _platform(WidgetTester tester, {required bool highContrast}) {
  tester.platformDispatcher.accessibilityFeaturesTestValue =
      FakeAccessibilityFeatures(highContrast: highContrast);
  addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
}

/// DS2: the screens whose buttons Phase 13B touched, with the data that
/// shows those buttons.
const _buttonScreens = [
  (AppRoutes.onboarding, _Seed.none),
  (AppRoutes.habitSetup, _Seed.setup),
  (AppRoutes.savedSetup, _Seed.setup),
  (AppRoutes.reviewSetup, _Seed.setup),
  (AppRoutes.today, _Seed.active),
  (AppRoutes.journal, _Seed.active),
  (AppRoutes.arcs, _Seed.active),
  (AppRoutes.dataBackup, _Seed.active),
  (AppRoutes.about, _Seed.active),
  (AppRoutes.reminders, _Seed.active),
  (AppRoutes.focusGuard, _Seed.active),
  (AppRoutes.soundSettings, _Seed.active),
];

void main() {
  testWidgets('DS2: at 1× text every visible button is 48 or 56 dp high', (
    tester,
  ) async {
    tester.view
      ..physicalSize = const Size(1080, 2400)
      ..devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final heights = <String>{};
    var measured = 0;
    for (final (route, seed) in _buttonScreens) {
      await _open(tester, route, seed: seed);
      final buttons = find.byWidgetPredicate((w) => w is ButtonStyleButton);
      for (final element in buttons.evaluate()) {
        final box = element.renderObject! as RenderBox;
        if (!box.hasSize || !box.attached) continue;
        final height = box.size.height;
        measured++;
        heights.add('$height');
        expect(
          height == 48 || height == 56,
          isTrue,
          reason:
              '$route: ${element.widget.runtimeType} is $height dp '
              '(${element.widget.key})',
        );
      }
      await _close(tester);
    }
    // Not vacuous: buttons were found, and both heights occur.
    expect(measured, greaterThan(20));
    expect(heights, containsAll(['48.0', '56.0']));
  });

  for (final highContrast in [false, true]) {
    final mode = highContrast ? 'high contrast' : 'standard';

    testWidgets('$mode: the app uses the matching palette', (tester) async {
      _platform(tester, highContrast: highContrast);
      await _open(tester, AppRoutes.today, arc: true);
      final context = tester.element(find.byType(Scaffold).first);
      expect(
        Theme.of(context).extension<WinterColors>(),
        highContrast ? WinterColors.highContrast : WinterColors.night,
      );
      await _close(tester);
    });

    testWidgets('$mode: guidelines at 360 × 800, 1× and 2× (screens not '
        'checked before)', (tester) async {
      final handle = tester.ensureSemantics();
      tester.view
        ..physicalSize = const Size(1080, 2400)
        ..devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      _platform(tester, highContrast: highContrast);
      for (final text in [1.0, 2.0]) {
        tester.platformDispatcher.textScaleFactorTestValue = text;
        for (final (route, arc) in [
          (AppRoutes.onboarding, false),
          for (final route in _withArc) (route, true),
        ]) {
          await _open(tester, route, arc: arc);
          expect(tester.takeException(), isNull, reason: '$route at $text×');
          expect(find.text(_shows[route]!), findsWidgets, reason: route);
          await expectA11yGuidelines(tester);
          await _close(tester);
        }
      }
      tester.platformDispatcher.clearTextScaleFactorTestValue();
      handle.dispose();
    });
  }
}
