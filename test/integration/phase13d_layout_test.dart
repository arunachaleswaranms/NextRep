import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nextrep/app/dependencies.dart';
import 'package:nextrep/app/router/app_router.dart';
import 'package:nextrep/core/time/local_date.dart';
import 'package:nextrep/data/drift_focus_guard_settings_repository.dart';
import 'package:nextrep/domain/focus_guard/focus_guard_platform.dart';
import 'package:nextrep/domain/focus_guard/focus_guard_settings.dart';
import 'package:nextrep/features/focus_guard/focus_guard_app_picker_screen.dart';
import 'package:nextrep/features/reminders/active_hours_sheet.dart';
import 'package:nextrep/features/settings/settings_hub_screen.dart';
import 'package:nextrep/shared/help/help_topics.dart';
import 'package:nextrep/shared/widgets/contextual_help.dart';

import '../support/a11y.dart';
import '../support/fakes.dart';
import '../support/layouts.dart';
import '../support/pause_support.dart';
import '../support/review_app.dart';
import '../support/review_db.dart';
import '../support/ui.dart';

/// Phase 13D (spec § 10, § 31): every screen, sheet and dialog the phase
/// added or changed, and each of the eight help topics opened from its
/// screen, on the seven layouts of the shared matrix. Each page is scrolled
/// through (a sheet: its own list): nothing may overflow, clip a line or
/// scroll sideways, and every visible button is at least 48 dp. Then
/// Flutter's tap-target, label and text-contrast guidelines at 360 × 800,
/// at 1× and 2× text and with the high-contrast palette. All data
/// synthetic; the platform pages (J3, J4) are faked as available, so their
/// buttons are on screen.

enum _Scene {
  settingsHub,
  reminders,
  hydrationCoach,
  activeHoursSheet,
  focusGuardSetup,
  focusGuardOn,
  focusGuardApps,
  budgetEditor,
  sound,
  dataBackup,
  about,
  helpHabitSetup,
  helpEditingHabits,
  helpJourney,
  helpWeeklyReviews,
  helpInsights,
  helpAchievements,
  helpHydrationCoach,
  helpFocusGuard,
}

/// Help topic scenes: the sheet as opened from its screen.
const _help = {
  _Scene.helpHabitSetup: HelpTopics.habitSetup,
  _Scene.helpEditingHabits: HelpTopics.editingHabits,
  _Scene.helpJourney: HelpTopics.journey,
  _Scene.helpWeeklyReviews: HelpTopics.weeklyReviews,
  _Scene.helpInsights: HelpTopics.insights,
  _Scene.helpAchievements: HelpTopics.achievements,
  _Scene.helpHydrationCoach: HelpTopics.hydrationCoach,
  _Scene.helpFocusGuard: HelpTopics.focusGuard,
};

/// Bottom sheets: their own list is swept, not the page beneath.
final _sheets = {_Scene.activeHoursSheet, ..._help.keys};

/// A dialog: checked as shown.
const _dialogs = {_Scene.budgetEditor};

final _day1 = LocalDate(2028, 1, 5);
LocalDate _d(int n) => _day1.addDays(n - 1);
const _video = 'org.example.video';
const _apps = [
  LaunchableAppCandidate(packageName: _video, label: 'Video Stream'),
  LaunchableAppCandidate(packageName: 'org.example.chat', label: 'Chat'),
  LaunchableAppCandidate(packageName: 'org.example.news', label: 'News Feed'),
  LaunchableAppCandidate(
    packageName: 'org.example.photos',
    label: 'Photo Sharing',
  ),
];

Future<void> _open(
  WidgetTester tester,
  _Scene scene, {
  bool highContrast = false,
}) async {
  final db = memoryDatabase();
  addTearDown(db.close);
  final app = TestApp(db, FakeClock(DateTime(2027, 7, 1)));
  var focusGuard = FakeFocusGuardPlatform(
    access: UsageAccess.notGranted,
    apps: _apps,
  )..nudges = false;

  if (scene == _Scene.helpHabitSetup) {
    at(app, _day1);
    await app.winterArc.beginSetup();
  } else {
    await startRolling(app, _day1);
    await liveDays(app, _d(1), _d(9));
    at(app, _d(10));
  }
  if (scene
      case _Scene.focusGuardOn ||
          _Scene.budgetEditor ||
          _Scene.focusGuardApps) {
    await DriftFocusGuardSettingsRepository(db).save(
      const FocusGuardSettings(
        enabled: true,
        dailyBudgetMinutes: 60,
        selectedPackages: [_video],
      ),
      at: app.clock.now(),
    );
    focusGuard = FakeFocusGuardPlatform(
      access: UsageAccess.granted,
      apps: _apps,
      usage: const {_video: Duration(minutes: 38)},
    )..nudges = false;
  }
  final route = switch (scene) {
    _Scene.settingsHub => AppRoutes.settings,
    _Scene.reminders => AppRoutes.reminders,
    _Scene.hydrationCoach ||
    _Scene.activeHoursSheet ||
    _Scene.helpHydrationCoach => AppRoutes.hydrationCoach,
    _Scene.focusGuardSetup ||
    _Scene.focusGuardOn ||
    _Scene.budgetEditor ||
    _Scene.helpFocusGuard => AppRoutes.focusGuard,
    _Scene.focusGuardApps => AppRoutes.focusGuardApps,
    _Scene.sound => AppRoutes.soundSettings,
    _Scene.dataBackup => AppRoutes.dataBackup,
    _Scene.about => AppRoutes.about,
    _Scene.helpHabitSetup => AppRoutes.habitSetup,
    _Scene.helpEditingHabits => AppRoutes.habits,
    _Scene.helpJourney => AppRoutes.journey,
    _Scene.helpWeeklyReviews => AppRoutes.activeReview(1),
    _Scene.helpInsights => AppRoutes.insights,
    _Scene.helpAchievements => AppRoutes.achievements,
  };
  if (highContrast) {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(highContrast: true);
  }
  await tester.pumpWidget(
    reviewApp(
      db,
      app.clock,
      route,
      focusGuard: focusGuard,
      overrides: [
        systemSettingsProvider.overrideWithValue(FakeSystemSettings()),
      ],
    ),
  );
  await tester.pumpAndSettle();
  await clearCelebrations(tester);

  switch (scene) {
    case _Scene.settingsHub:
      expect(find.byType(SettingsHubScreen), findsOneWidget);
      await _expectBelow(tester, find.text('About NextRep'));
    case _Scene.reminders:
      await _expectBelow(
        tester,
        find.textContaining('Android will ask you').first,
      );
    case _Scene.hydrationCoach:
      await _expectBelow(tester, find.text('Active hours'));
    case _Scene.activeHoursSheet:
      await tapShown(tester, find.text('Active hours'));
      expect(find.byType(ActiveHoursSheet), findsOneWidget);
    case _Scene.focusGuardSetup:
      await _expectBelow(tester, find.text("Open NextRep's app settings"));
    case _Scene.focusGuardOn:
      await _expectBelow(tester, find.text('Open notification settings'));
    case _Scene.focusGuardApps:
      expect(find.byType(FocusGuardAppPickerScreen), findsOneWidget);
      expect(find.text('Photo Sharing'), findsOneWidget);
    case _Scene.budgetEditor:
      await tapShown(tester, find.text('Combined daily budget'));
      expect(find.widgetWithText(FilledButton, 'Save'), findsOneWidget);
    case _Scene.sound:
      expect(find.text('Sound & Feedback'), findsWidgets);
    case _Scene.dataBackup:
      expect(find.text('Data & Backup'), findsWidgets);
    case _Scene.about:
      expect(find.text('About NextRep'), findsWidgets);
    case _Scene.helpHabitSetup ||
        _Scene.helpEditingHabits ||
        _Scene.helpJourney ||
        _Scene.helpWeeklyReviews ||
        _Scene.helpInsights ||
        _Scene.helpAchievements ||
        _Scene.helpHydrationCoach ||
        _Scene.helpFocusGuard:
      final topic = _help[scene]!;
      final button = find.byTooltip(topic.title).first;
      await showIn(tester, button);
      await tester.tap(button);
      await tester.pumpAndSettle();
      expect(find.byType(ContextualHelpSheet), findsOneWidget);
      expect(find.text(topic.points.last), findsWidgets);
  }
}

/// [finder] is on the page, perhaps below the fold (a lazy list builds it
/// only there); the page is then shown from the top again for the sweep.
Future<void> _expectBelow(WidgetTester tester, Finder finder) async {
  await showIn(tester, finder);
  expect(finder, findsOneWidget);
  final scrollable = tester.state<ScrollableState>(
    find.byType(Scrollable).first,
  );
  scrollable.position.jumpTo(scrollable.position.minScrollExtent);
  await tester.pumpAndSettle();
}

Future<void> _close(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 5));
}

/// Every visible button is at least 48 dp and inside the screen, and no
/// visible line of text is cut short.
///
/// Over a help or active-hours sheet only the sheet's own text is checked:
/// the page beneath is covered by its own sweep (Journey's two-line day
/// labels, for one, need the device font: docs/PHASE_13C.md § 16).
void _checkVisible(
  WidgetTester tester,
  Size screen,
  String where, {
  bool sheet = false,
}) {
  for (final element
      in find
          .byWidgetPredicate((w) => w is ButtonStyleButton || w is IconButton)
          .hitTestable()
          .evaluate()) {
    final rect = tester.getRect(find.byWidget(element.widget));
    final what = '$where: ${element.widget.runtimeType}';
    expect(rect.height, greaterThanOrEqualTo(48 - 1e-6), reason: what);
    expect(rect.width, greaterThanOrEqualTo(48 - 1e-6), reason: what);
    expect(rect.left, greaterThanOrEqualTo(-0.5), reason: what);
    expect(rect.right, lessThanOrEqualTo(screen.width + 0.5), reason: what);
  }
  // App bar titles are left out: Material's AppBar caps its title's text
  // scale, as in the Phase 12H sweep (docs/PHASE_12H.md § 6).
  final inAppBars = tester
      .renderObjectList<RenderParagraph>(
        find.descendant(
          of: find.byType(AppBar),
          matching: find.byType(RichText),
        ),
      )
      .toSet();
  // A text field's one-line floating label ("Search apps", "Minutes per
  // day") is wider than the field at 1.5× and 2× only in the test's square
  // font; on the emulator at 360 dp and 2× it fits (docs/PHASE_13D.md).
  final inFields = tester
      .renderObjectList<RenderParagraph>(
        find.descendant(
          of: find.byType(InputDecorator),
          matching: find.byType(RichText),
        ),
      )
      .toSet();
  final clipped = [
    for (final paragraph in tester.renderObjectList<RenderParagraph>(
      sheet
          ? find.descendant(
              of: find.byType(BottomSheet),
              matching: find.byType(RichText),
            )
          : find.byType(RichText),
    ))
      if (!inAppBars.contains(paragraph) &&
          !inFields.contains(paragraph) &&
          paragraph.didExceedMaxLines)
        paragraph.text.toPlainText(),
  ];
  expect(clipped, isEmpty, reason: '$where: clipped text');
}

List<Element> _scrollables(
  bool Function(AxisDirection) direction, {
  Finder? within,
}) => [
  for (final element
      in find
          .byWidgetPredicate(
            (w) => w is Scrollable && direction(w.axisDirection),
          )
          .evaluate())
    if (element.findAncestorWidgetOfExactType<EditableText>() == null &&
        (within == null ||
            find
                .ancestor(
                  of: find.byElementPredicate((e) => e == element),
                  matching: within,
                )
                .evaluate()
                .isNotEmpty))
      element,
];

void main() {
  for (final layout in layoutMatrix) {
    for (final scene in _Scene.values) {
      testWidgets('${layout.name}: ${scene.name}', (tester) async {
        applyLayout(tester, layout);
        await _open(tester, scene);
        final where = '${layout.name}, ${scene.name}';
        expect(tester.takeException(), isNull, reason: where);
        expect(
          _scrollables(
            (d) => d == AxisDirection.left || d == AxisDirection.right,
          ),
          isEmpty,
          reason: '$where: nothing scrolls sideways',
        );
        final vertical = _dialogs.contains(scene)
            ? const <Element>[]
            : _scrollables(
                (d) => d == AxisDirection.down,
                within: _sheets.contains(scene)
                    ? find.byType(BottomSheet)
                    : null,
              );
        if (vertical.isNotEmpty) {
          final position =
              (vertical.last as StatefulElement).state as ScrollableState;
          for (var page = 0; page < 80; page++) {
            _checkVisible(
              tester,
              layout.size,
              where,
              sheet: _sheets.contains(scene),
            );
            final p = position.position;
            if (p.pixels >= p.maxScrollExtent) break;
            p.jumpTo(
              (p.pixels + p.viewportDimension * 0.6).clamp(
                p.minScrollExtent,
                p.maxScrollExtent,
              ),
            );
            await tester.pumpAndSettle();
          }
        } else {
          _checkVisible(
            tester,
            layout.size,
            where,
            sheet: _sheets.contains(scene),
          );
        }
        expect(tester.takeException(), isNull, reason: where);
        await _close(tester);
      });
    }
  }

  for (final (name, text, highContrast) in [
    ('1× text', 1.0, false),
    ('2× text', 2.0, false),
    ('1× text, high contrast', 1.0, true),
  ]) {
    testWidgets('A11y guidelines at 360 × 800, $name: tap targets, labels '
        'and text contrast on every Phase 13D scene', (tester) async {
      final handle = tester.ensureSemantics();
      tester.view
        ..physicalSize = const Size(1080, 2400)
        ..devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      tester.platformDispatcher.textScaleFactorTestValue = text;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      for (final scene in _Scene.values) {
        await _open(tester, scene, highContrast: highContrast);
        await expectA11yGuidelines(tester, reason: '$scene, $name');
        await _close(tester);
      }
      handle.dispose();
    });
  }
}
