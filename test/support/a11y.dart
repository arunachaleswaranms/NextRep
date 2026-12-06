import 'dart:ui' show Color;

import 'package:flutter_test/flutter_test.dart';

/// Phase 13B (spec § 4.5, § 10 X1–X2, DS8): the accessibility guidelines
/// every component and screen test checks, in one place:
///
/// * Android's 48 × 48 dp tap-target guideline,
/// * every tap target has a label,
/// * text contrast (WCAG AA, 4.5:1; 3:1 for large text).
///
/// [textContrast] can be turned off only where a test documents why (e.g.
/// text drawn over the animated scene, which the guideline can't sample).
///
/// [reason] names what was checked when a guideline fails (Phase 13C: a
/// sweep checks many screens in one test).
Future<void> expectA11yGuidelines(
  WidgetTester tester, {
  bool textContrast = true,
  String? reason,
}) async {
  await expectLater(
    tester,
    meetsGuideline(androidTapTargetGuideline),
    reason: reason,
  );
  await expectLater(
    tester,
    meetsGuideline(labeledTapTargetGuideline),
    reason: reason,
  );
  if (textContrast) {
    await expectLater(
      tester,
      meetsGuideline(textContrastGuideline),
      reason: reason,
    );
  }
}

/// The WCAG contrast ratio of two opaque colours, 1 to 21.
double contrastRatio(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  final hi = la > lb ? la : lb;
  final lo = la > lb ? lb : la;
  return (hi + 0.05) / (lo + 0.05);
}
