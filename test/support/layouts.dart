import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

/// Phase 13B (spec § 4.5, § 10 X3, DS8): the layout matrix that the
/// layout sweeps of Phases 11E, 12B, 12C, 12D, 12E2, 12F and 12H each
/// copied, in one place, with no case dropped.
///
/// The project's text-scale bar is 2× on a 360 dp phone (Phases 7, 10D);
/// the other six cases cover a small phone at 1.5×, both landscapes, a
/// tablet and 1.3× text with reduced motion.
typedef Layout = ({String name, Size size, double text, bool reduceMotion});

const Layout phone1x = (
  name: 'phone, 1× text',
  size: Size(360, 800),
  text: 1,
  reduceMotion: false,
);
const Layout phone2x = (
  name: 'phone, 2× text',
  size: Size(360, 800),
  text: 2,
  reduceMotion: false,
);
const Layout smallPhone15x = (
  name: 'small phone, 1.5× text',
  size: Size(320, 568),
  text: 1.5,
  reduceMotion: false,
);
const Layout smallLandscape = (
  name: 'small phone landscape',
  size: Size(568, 320),
  text: 1,
  reduceMotion: false,
);
const Layout phoneLandscape13x = (
  name: 'phone landscape, 1.3× text',
  size: Size(800, 360),
  text: 1.3,
  reduceMotion: false,
);
const Layout tabletLandscape = (
  name: 'tablet landscape',
  size: Size(1280, 800),
  text: 1,
  reduceMotion: false,
);
const Layout phone13xReducedMotion = (
  name: 'phone, 1.3× text, reduced motion',
  size: Size(360, 640),
  text: 1.3,
  reduceMotion: true,
);

/// The seven layouts.
const List<Layout> layoutMatrix = [
  phone1x,
  phone2x,
  smallPhone15x,
  smallLandscape,
  phoneLandscape13x,
  tabletLandscape,
  phone13xReducedMotion,
];

/// The same seven sizes and text scales for the sweeps that never turned
/// reduced motion on (Phases 12E2 and 12F): the last case keeps motion on
/// and its original name, so those sweeps run exactly as before.
final List<Layout> layoutMatrixWithMotion = [
  for (final layout in layoutMatrix)
    layout.reduceMotion
        ? (
            name: 'phone, 1.3× text',
            size: layout.size,
            text: layout.text,
            reduceMotion: false,
          )
        : layout,
];

/// Sets the test view to [layout]: its size at 3× density, its text scale
/// and, if it asks for it, reduced motion. Everything is reset when the
/// test ends.
void applyLayout(WidgetTester tester, Layout layout) {
  tester.view
    ..physicalSize = layout.size * 3
    ..devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  tester.platformDispatcher.textScaleFactorTestValue = layout.text;
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  if (layout.reduceMotion) {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
  }
}

/// Fails if any widget reported an overflow or other layout error during
/// the last frames, naming [where] (e.g. the layout and screen).
void expectNoLayoutErrors(WidgetTester tester, String where) {
  final error = tester.takeException();
  expect(error, isNull, reason: '$where: $error');
}
