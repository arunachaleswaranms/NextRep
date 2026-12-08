import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:nextrep/app/app.dart';
import 'package:nextrep/app/dependencies.dart';
import 'package:nextrep/core/database/app_database.dart';

import '../test/support/ui.dart';

/// Runs the Day 1 flow on a real device with the system clock and a real
/// SQLite file, then relaunches the app on a fresh connection to that file.
///
/// `flutter test integration_test -d <device>`
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  Widget app(AppDatabase db) => ProviderScope(
    overrides: [
      appDatabaseProvider.overrideWithValue(db),
      // Looping snow / aurora would keep pumpAndSettle from settling.
      ambientMotionProvider.overrideWithValue(false),
    ],
    retry: (_, _) => null,
    child: const NextRepApp(),
  );

  testWidgets('Day 1 flow persists across relaunch on device', (tester) async {
    final dir = Directory.systemTemp.createTempSync('nextrep_it_');
    final file = File('${dir.path}/nextrep.sqlite');

    var db = AppDatabase(NativeDatabase(file));
    await tester.pumpWidget(app(db));
    await tester.pumpAndSettle();

    await tester.tap(find.text("Let's Begin"));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Rolling 92-Day Arc'));
    await tester.pumpAndSettle();
    expect(find.text('Choose your habits'), findsOneWidget);

    await _confirmStart(tester);
    expect(find.text('Day 1 of 92'), findsOneWidget);
    expect(find.text('0%'), findsOneWidget);

    // Scrolled into view first: on shorter screens (e.g. an iPhone) the
    // last habit starts below the fold.
    await reveal(tester, find.byTooltip('Complete No Junk Food'));
    await tester.tap(find.byTooltip('Complete No Junk Food'));
    await tester.pumpAndSettle();
    expect(find.text('25%'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 4));
    await db.close();

    db = AppDatabase(NativeDatabase(file));
    await tester.pumpWidget(app(db));
    await tester.pumpAndSettle();
    expect(find.text('Day 1 of 92'), findsOneWidget);
    expect(find.text('25%'), findsOneWidget);
    expect(find.byTooltip('Undo No Junk Food'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 4));
    await db.close();
    dir.deleteSync(recursive: true);
  });
}

/// Phase 12D: Habit Setup no longer starts the Arc. Review → Continue →
/// the confirm button is the only way (Phase 13C's labels; refreshed in
/// Phase 13D).
Future<void> _confirmStart(
  WidgetTester tester, {
  String confirm = 'Confirm & Start Challenge',
}) async {
  for (final label in ['Review', 'Continue', confirm]) {
    final finder = find.text(label);
    if (finder.hitTestable().evaluate().isEmpty) {
      await tester.scrollUntilVisible(
        finder,
        200,
        scrollable: find.byType(Scrollable).first,
      );
    }
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }
}
