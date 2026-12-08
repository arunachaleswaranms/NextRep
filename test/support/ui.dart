import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nextrep/features/celebration/celebration_cards.dart';
import 'package:nextrep/features/settings/settings_hub_screen.dart';

/// Lets queued celebration cards (Perfect Day, achievements) time out. They
/// float over the top of the screen and take taps, so a test about to tap
/// something waits for them like a user would.
Future<void> clearCelebrations(WidgetTester tester) async {
  for (var i = 0; i < 6; i++) {
    if (find.byType(CelebrationCard).evaluate().isEmpty) return;
    await tester.pump(const Duration(seconds: 4));
    await tester.pumpAndSettle();
  }
}

/// Scrolls the first scrollable on screen (Today's list) until [finder] is
/// built and visible, as a user would to reach a lower habit, once no
/// celebration covers the screen.
Future<void> reveal(WidgetTester tester, Finder finder) async {
  await clearCelebrations(tester);
  await tester.scrollUntilVisible(
    finder,
    120,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.pumpAndSettle();
}

/// Scrolls the first scrollable, down and then up, until [finder] is on
/// screen (Habit Setup's lazy list may have been scrolled either way).
Future<void> showIn(WidgetTester tester, Finder finder) async {
  if (finder.hitTestable().evaluate().isEmpty) {
    final scrollable = find.byType(Scrollable).first;
    try {
      await tester.scrollUntilVisible(
        finder,
        200,
        scrollable: scrollable,
        maxScrolls: 30,
      );
    } on StateError {
      await tester.scrollUntilVisible(
        finder,
        -200,
        scrollable: scrollable,
        maxScrolls: 30,
      );
    }
  }
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
}

/// Taps [finder] once [showIn] has brought it on screen.
Future<void> tapShown(WidgetTester tester, Finder finder) async {
  await showIn(tester, finder);
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

/// Phase 12D: starts the Arc from Habit Setup the only way the app offers:
/// Review → Review Setup's Continue → Confirm & Start's "Confirm & Start
/// Challenge" (or "Confirm & Join Season"). Phase 13C renamed the first
/// two (they were "Review & Start" and "Continue to Start"); the path and
/// its three taps are unchanged.
Future<void> startFromSetup(WidgetTester tester) async {
  await tapShown(tester, find.text('Review'));
  await confirmFromReview(tester);
}

/// From Review Setup: Continue, then the confirm button.
Future<void> confirmFromReview(WidgetTester tester) async {
  await tapShown(tester, find.text('Continue'));
  await tapShown(tester, find.textContaining(RegExp(r'^Confirm & ')));
}

/// Phase 12D: from the saved-setup hub (where the app opens with a setup),
/// Continue Editing opens Habit Setup.
Future<void> continueEditing(WidgetTester tester) =>
    tapShown(tester, find.text('Continue Editing'));

/// Phase 13D: opens [label]'s row ("Reminders", "Hydration Coach", "Focus
/// Guard", "Sound & Feedback", "Data & Backup" or "About NextRep") from
/// the Settings hub, reached by the Settings button of the current screen
/// (Today, Arc History, a summary). Phase 13C's interim menu listed the
/// same screens; their routes are unchanged.
Future<void> openFromSettings(WidgetTester tester, String label) async {
  await openSettingsHub(tester);
  await tapShown(
    tester,
    find.descendant(
      of: find.byType(SettingsHubScreen),
      matching: find.text(label),
    ),
  );
}

/// Phase 13D: the Settings button of the current screen's header.
Future<void> openSettingsHub(WidgetTester tester) async {
  await clearCelebrations(tester);
  final button = find.byTooltip('Settings');
  await tester.ensureVisible(button);
  await tester.pumpAndSettle();
  await tester.tap(button);
  await tester.pumpAndSettle();
  expect(find.byType(SettingsHubScreen), findsOneWidget);
}

/// [openFromSettings] from Today (the name the earlier phases' tests use).
Future<void> openFromTodaySettings(WidgetTester tester, String label) =>
    openFromSettings(tester, label);

/// Phase 13C: chooses [label] ("Share progress", "Edit habits" or "Pause
/// Arc") from Today's More menu, where those actions moved from the header
/// and the habit list.
Future<void> chooseFromTodayMore(WidgetTester tester, String label) async {
  await clearCelebrations(tester);
  await tester.ensureVisible(find.byTooltip('More options'));
  await tester.pumpAndSettle();
  await tester.tap(find.byTooltip('More options'));
  await tester.pumpAndSettle();
  await tester.tap(find.text(label).last);
  await tester.pumpAndSettle();
}
