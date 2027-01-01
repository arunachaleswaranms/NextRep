import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nextrep/app/theme/winter_theme.dart';
import 'package:nextrep/features/today/widgets/minimum_day.dart';

/// Phase 13I-B (owner decision, Option B): the Minimum Day entry says what
/// a Minimum Day is, and no longer tells anyone to keep a streak alive.
/// Copy only: what a Minimum Day does is unchanged (phase2_flow_test.dart).
void main() {
  for (final scale in [1.0, 2.0]) {
    testWidgets('the entry reads as approved at ${scale}x text, 360 dp', (
      tester,
    ) async {
      tester.view
        ..physicalSize = const Size(1080, 2400)
        ..devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      var taps = 0;
      await tester.pumpWidget(
        MaterialApp(
          theme: buildWinterTheme(),
          home: MediaQuery(
            data: MediaQueryData(
              size: const Size(360, 800),
              textScaler: TextScaler.linear(scale),
            ),
            child: Scaffold(
              body: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: RoughDayCard(onTap: () => taps++),
              ),
            ),
          ),
        ),
      );
      expect(find.text('Having a rough day?'), findsOneWidget);
      final line = find.text('A Minimum Day still counts as a full day.');
      expect(line, findsOneWidget);
      expect(tester.takeException(), isNull);
      // Whole: neither cut off nor ellipsized.
      expect(tester.widget<Text>(line).maxLines, isNull);
      expect(tester.getRect(line).right, lessThanOrEqualTo(360));
      await tester.tap(line);
      expect(taps, 1);
    });
  }

  test('the earlier streak wording is gone from the app', () {
    for (final file in Directory('lib').listSync(recursive: true)) {
      if (file is! File || !file.path.endsWith('.dart')) continue;
      expect(
        file.readAsStringSync(),
        isNot(contains('Keep your streaks alive')),
        reason: file.path,
      );
    }
  });
}
