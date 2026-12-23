import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nextrep/app/dependencies.dart';
import 'package:nextrep/app/router/app_router.dart';
import 'package:nextrep/core/errors/app_failure.dart';
import 'package:nextrep/core/time/local_date.dart';
import 'package:nextrep/data/backup_files.dart';
import 'package:nextrep/data/drift_progress_repository.dart';
import 'package:nextrep/domain/habit/habit_edit.dart';
import 'package:nextrep/domain/habit/night_time.dart';
import 'package:nextrep/domain/progress/habit_progress_rules.dart';
import 'package:nextrep/features/achievements/widgets/achievement_detail_sheet.dart';
import 'package:nextrep/features/arc_widget/arc_widget_platform.dart';
import 'package:nextrep/features/habit_setup/widgets/habit_form_sheet.dart';
import 'package:nextrep/features/share/share_choice_sheet.dart';
import 'package:nextrep/features/shell/unknown_page_screen.dart';
import 'package:nextrep/features/today/today_screen.dart';
import 'package:nextrep/features/today/widgets/minimum_day.dart';
import 'package:nextrep/features/today/widgets/time_before_tile.dart';
import 'package:nextrep/shared/help/help_topics.dart';
import 'package:nextrep/shared/widgets/failure_view.dart';

import '../support/a11y.dart';
import '../support/fakes.dart';
import '../support/layouts.dart';
import '../support/pause_support.dart';
import '../support/review_app.dart';
import '../support/review_db.dart';
import '../support/review_fakes.dart';
import '../support/ui.dart';

/// Phase 13H: the layout and accessibility sweep's remaining scenes (the
/// unknown page; the Minimum Day sheet and its "Return to full targets?"
/// dialog; the custom habit form with a 40-character name, and with its
/// validation error; an unlocked achievement's detail sheet, and a locked
/// one that opens nothing; the share choice sheet; Today's clock-time
/// (Sleep Before Target) card, the time picker it opens and its "Why does
/// this count for today?" dialog; FailureView, as "Try again" and as
/// "Go home"; and Data & Backup's export-failure message and its three
/// restore problem dialogs), on the seven layouts of the Phase 13B
/// matrix, plus guidelines at 1×, 2×, bold and harness high contrast.
///
/// Each scene is scrolled through (a sheet or dialog: its own list):
/// nothing may overflow, clip a line or scroll sideways, every visible
/// button is at least 48 dp and on screen, every action is reached, and
/// the sheet, dialog or message can be closed. Then, per scene: Flutter's
/// tap-target, label and text-contrast guidelines at 360 × 800; reduced
/// motion (nothing animates once shown); the keyboard (Tab reaches every
/// action, Esc closes) and semantics (a named route, the title read as
/// its own node, labelled actions) for each sheet and dialog. All data
/// synthetic.

enum _Scene {
  unknownPage,
  minimumDaySheet,
  returnToFullDialog,
  habitFormLongName,
  habitFormError,
  achievementDetail,
  shareChoice,
  timeBeforeTile,
  timePicker,
  bedtimeDialog,
  failureTryAgain,
  failureGoHome,
  exportFailure,
  restorePickFailure,
  restoreBadFile,
  restoreFailure,
}

enum _Kind { page, sheet, dialog, snack }

_Kind _kindOf(_Scene scene) => switch (scene) {
  _Scene.unknownPage ||
  _Scene.timeBeforeTile ||
  _Scene.failureTryAgain ||
  _Scene.failureGoHome => _Kind.page,
  _Scene.minimumDaySheet ||
  _Scene.habitFormLongName ||
  _Scene.habitFormError ||
  _Scene.achievementDetail ||
  _Scene.shareChoice => _Kind.sheet,
  _Scene.returnToFullDialog ||
  _Scene.timePicker ||
  _Scene.bedtimeDialog ||
  _Scene.restorePickFailure ||
  _Scene.restoreBadFile ||
  _Scene.restoreFailure => _Kind.dialog,
  _Scene.exportFailure => _Kind.snack,
};

final _day1 = LocalDate(2028, 1, 5);
LocalDate _d(int n) => _day1.addDays(n - 1);

/// A 40-character habit name, the longest allowed (as in Phase 13G).
final _long = 'W' * HabitEditRules.maxTitleLength;

const _bedtimeQuestion = BedtimeExplanation.question;
const _exportFailed = "Couldn't save the backup. Nothing was changed.";

/// What [_open] left for the scene's close step.
typedef _Opened = ({CountingProgressRepository? progress});

/// Backup files whose save or pick throws, as a broken picker or a full
/// disk would (Phase 7's `_FailingPicker`, both ways).
final class _FailingFiles implements BackupFiles {
  _FailingFiles({this.failSave = false, this.failPick = false, this.toPick});

  final bool failSave;
  final bool failPick;
  final Uint8List? toPick;

  @override
  Future<bool> save(String fileName, Uint8List bytes) async {
    if (failSave) throw StateError('disk full');
    return true;
  }

  @override
  Future<Uint8List?> pick() async {
    if (failPick) throw StateError('picker unavailable');
    return toPick;
  }
}

/// A widget coordinator that can't delete the snapshot: a restore is then
/// refused before it starts, so nothing is changed ("Couldn't restore").
final class _RefusingWidgets implements ArcWidgetPlatform {
  @override
  Future<String> Function()? builder;

  @override
  void requestPublish(String reason) {}

  @override
  Future<ArcWidgetHold> invalidate(String reason) async =>
      throw const PersistenceFailure('Widget snapshot was not invalidated');

  @override
  void release(ArcWidgetHold hold) {}
}

Finder _in(Finder scope, Finder finder) =>
    find.descendant(of: scope, matching: finder);

final _sheet = find.byType(BottomSheet);
final _dialog = find.byType(Dialog);

/// The scene's own surface (null: the page).
Finder? _scopeOf(_Scene scene) => switch (_kindOf(scene)) {
  _Kind.sheet => _sheet,
  _Kind.dialog => _dialog,
  _Kind.page || _Kind.snack => null,
};

/// The scene's title, read in full.
String _titleOf(_Scene scene) => switch (scene) {
  _Scene.unknownPage => "That page isn't available.",
  _Scene.minimumDaySheet => 'Today can be smaller.',
  _Scene.returnToFullDialog => 'Return to full targets?',
  _Scene.habitFormLongName || _Scene.habitFormError => 'Create your own',
  _Scene.achievementDetail => 'First Rep',
  _Scene.shareChoice => 'Share your Arc',
  _Scene.timeBeforeTile => 'Sleep Before Target',
  _Scene.timePicker => 'When did you go to bed last night?',
  _Scene.bedtimeDialog => _bedtimeQuestion,
  _Scene.failureTryAgain =>
    "Couldn't save or load your progress. Please try again.",
  _Scene.failureGoHome => 'This Winter Arc is no longer on this device.',
  _Scene.exportFailure => _exportFailed,
  _Scene.restorePickFailure => "Couldn't open the file",
  _Scene.restoreBadFile => "Can't use this file",
  _Scene.restoreFailure => "Couldn't restore",
};

/// Every action the scene offers: each must be reached (on screen at some
/// point of the sweep), and, in a sheet or dialog, by Tab.
List<Finder> _actionsOf(_Scene scene) {
  final scope = _scopeOf(scene);
  Finder f(Finder finder) => scope == null ? finder : _in(scope, finder);
  return switch (scene) {
    _Scene.unknownPage || _Scene.failureGoHome => [f(find.text('Go home'))],
    _Scene.minimumDaySheet => [
      f(find.text('Switch to Minimum Day')),
      f(find.text('Not now')),
    ],
    _Scene.returnToFullDialog => [
      f(find.text('Cancel')),
      f(find.text('Return to full targets')),
    ],
    _Scene.habitFormLongName => [
      f(find.byTooltip(HelpTopics.habitSetup.title)),
      f(find.widgetWithText(ChoiceChip, 'Done / not done')),
      f(find.widgetWithText(ChoiceChip, 'Before a time')),
      f(find.byTooltip('Decrease Daily goal')),
      f(find.byTooltip('Increase Daily goal')),
      f(find.byTooltip('Decrease Minimum Day goal')),
      f(find.byTooltip('Increase Minimum Day goal')),
      f(find.bySemanticsLabel(RegExp(r'^Icon '))),
      f(find.text('Add habit')),
    ],
    _Scene.habitFormError => [
      f(find.text('Goal: before')),
      f(find.text('Add habit')),
    ],
    _Scene.achievementDetail => [f(find.text('Share First Rep'))],
    _Scene.shareChoice => [
      f(find.text("Today's Progress")),
      f(find.text('My Arc')),
    ],
    _Scene.timeBeforeTile => [
      find.byType(TimeBeforeHabitTile),
      find.byTooltip(_bedtimeQuestion),
      find.byTooltip('Clear Sleep Before Target time'),
    ],
    _Scene.timePicker => [
      f(find.text('Cancel')),
      f(find.text('OK')),
      f(find.byIcon(Icons.keyboard_outlined)),
    ],
    _Scene.bedtimeDialog => [f(find.text('Got it'))],
    _Scene.failureTryAgain => [f(find.text('Try again'))],
    _Scene.exportFailure => const [],
    _Scene.restorePickFailure ||
    _Scene.restoreBadFile ||
    _Scene.restoreFailure => [f(find.text('OK'))],
  };
}

/// Text the scene must show besides its title and actions.
List<Finder> _contentOf(_Scene scene) => switch (scene) {
  _Scene.minimumDaySheet => [
    _in(_sheet, find.text(_long)),
    _in(_sheet, find.text('Switch to Minimum Day')),
  ],
  _Scene.habitFormLongName => [_in(_sheet, find.text(_long))],
  _Scene.habitFormError => [_in(_sheet, find.text('Give your habit a name.'))],
  _Scene.timeBeforeTile => [find.text("Last night's bedtime · 23:10")],
  _Scene.restoreFailure => [
    _in(
      _dialog,
      find.textContaining('The restore did not complete, so nothing'),
    ),
  ],
  _ => const [],
};

Future<_Opened> _open(WidgetTester tester, _Scene scene) async {
  final db = memoryDatabase();
  addTearDown(db.close);
  final app = TestApp(db, FakeClock(DateTime(2027, 7, 1)));
  BackupFiles files = FakeBackupFiles();
  ArcWidgetPlatform? widgets;
  CountingProgressRepository? progress;
  late String route;
  switch (scene) {
    case _Scene.unknownPage:
      await startRolling(app, _day1);
      route = '/nowhere';
    case _Scene.minimumDaySheet || _Scene.returnToFullDialog:
      await startRolling(app, _day1);
      await liveDays(app, _d(1), _d(3));
      at(app, _d(4));
      await app.tracking.editHabit(
        habitId: 'water',
        edit: HabitEdit(title: _long),
        date: _d(4),
      );
      if (scene == _Scene.returnToFullDialog) {
        await app.tracking.activateMinimumDay(date: _d(4));
      }
      route = AppRoutes.today;
    case _Scene.habitFormLongName || _Scene.habitFormError:
      at(app, _day1);
      await app.winterArc.beginSetup();
      route = AppRoutes.habitSetup;
    case _Scene.achievementDetail:
      await startRolling(app, _day1);
      await liveDays(app, _d(1), _d(2));
      at(app, _d(3));
      route = AppRoutes.achievements;
    case _Scene.shareChoice:
      await startRolling(app, _day1);
      await liveDays(app, _d(1), _d(2));
      at(app, _d(3));
      route = AppRoutes.today;
    case _Scene.timeBeforeTile || _Scene.timePicker || _Scene.bedtimeDialog:
      // Sleep Before Target on; no day is lived (liveDays can't log it).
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
      route = AppRoutes.today;
    case _Scene.failureTryAgain:
      await startRolling(app, _day1);
      await liveDays(app, _d(1), _d(9));
      at(app, _d(10));
      // Every read of the Arc's records fails until the close step.
      progress = CountingProgressRepository(
        DriftProgressRepository(db, app.clock),
      )..failNextLoads = 1 << 20;
      route = AppRoutes.activeReview(2);
    case _Scene.failureGoHome:
      await startRolling(app, _day1);
      route = AppRoutes.arc(999);
    case _Scene.exportFailure:
      await startRolling(app, _day1);
      await liveDays(app, _d(1), _d(2));
      files = _FailingFiles(failSave: true);
      route = AppRoutes.dataBackup;
    case _Scene.restorePickFailure:
      await startRolling(app, _day1);
      files = _FailingFiles(failPick: true);
      route = AppRoutes.dataBackup;
    case _Scene.restoreBadFile:
      await startRolling(app, _day1);
      files = _FailingFiles(
        toPick: Uint8List.fromList(utf8.encode('not a NextRep backup')),
      );
      route = AppRoutes.dataBackup;
    case _Scene.restoreFailure:
      await startRolling(app, _day1);
      await liveDays(app, _d(1), _d(2));
      files = FakeBackupFiles(toPick: (await app.backup.export()).bytes);
      widgets = _RefusingWidgets();
      route = AppRoutes.dataBackup;
  }
  await tester.pumpWidget(
    reviewApp(
      db,
      app.clock,
      route,
      progress: progress,
      overrides: [
        backupFilesProvider.overrideWithValue(files),
        if (widgets != null)
          arcWidgetPlatformProvider.overrideWithValue(widgets),
      ],
    ),
  );
  await tester.pumpAndSettle();
  await clearCelebrations(tester);

  switch (scene) {
    case _Scene.unknownPage:
      expect(find.byType(UnknownPageScreen), findsOneWidget);
    case _Scene.minimumDaySheet:
      await reveal(tester, find.text('Having a rough day?'));
      await tester.tap(find.text('Having a rough day?'));
      await tester.pumpAndSettle();
      expect(find.byType(MinimumDaySheet), findsOneWidget);
    case _Scene.returnToFullDialog:
      final banner = find.widgetWithText(TextButton, 'Return to full targets');
      await reveal(tester, banner);
      await tester.tap(banner);
      await tester.pumpAndSettle();
      expect(find.text('Return to full targets?'), findsOneWidget);
    case _Scene.habitFormLongName || _Scene.habitFormError:
      await tapShown(tester, find.text('Add Habit'));
      final create = _in(_sheet, find.text('Create your own'));
      await tester.scrollUntilVisible(
        create,
        150,
        scrollable: _in(_sheet, find.byType(Scrollable)).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(create);
      await tester.pumpAndSettle();
      expect(find.byType(HabitFormSheet), findsOneWidget);
      if (scene == _Scene.habitFormLongName) {
        // Typed into the controller: no focus, so no blinking cursor.
        tester
                .widget<TextField>(
                  _in(_sheet, find.widgetWithText(TextField, 'Name')),
                )
                .controller!
                .text =
            _long;
        await tester.pump();
        await _tapIn(tester, find.widgetWithText(ChoiceChip, 'Count'));
      } else {
        await _tapIn(tester, find.widgetWithText(ChoiceChip, 'Before a time'));
        await _tapIn(tester, find.text('Add habit'));
        expect(find.text('Give your habit a name.'), findsOneWidget);
      }
      _resetSheetScroll(tester);
      await tester.pumpAndSettle();
    case _Scene.achievementDetail:
      await reveal(tester, find.text('First Rep'));
      await tester.tap(find.text('First Rep'));
      await tester.pumpAndSettle();
      expect(find.byType(AchievementDetailSheet), findsOneWidget);
    case _Scene.shareChoice:
      await chooseFromTodayMore(tester, 'Share progress');
      expect(find.byType(ShareChoiceSheet), findsOneWidget);
    case _Scene.timeBeforeTile:
      await reveal(tester, find.byType(TimeBeforeHabitTile));
      final list = tester.state<ScrollableState>(find.byType(Scrollable).first);
      list.position.jumpTo(list.position.minScrollExtent);
      await tester.pumpAndSettle();
    case _Scene.timePicker:
      await reveal(tester, find.byType(TimeBeforeHabitTile));
      await tester.tap(find.byType(TimeBeforeHabitTile));
      await tester.pumpAndSettle();
      expect(find.byType(TimePickerDialog), findsOneWidget);
    case _Scene.bedtimeDialog:
      await reveal(tester, find.byTooltip(_bedtimeQuestion));
      await tester.tap(find.byTooltip(_bedtimeQuestion));
      await tester.pumpAndSettle();
      expect(_in(_dialog, find.text(_bedtimeQuestion)), findsOneWidget);
    case _Scene.failureTryAgain || _Scene.failureGoHome:
      expect(find.byType(FailureView), findsOneWidget);
    case _Scene.exportFailure:
      await _tapIn(tester, find.text('Export Backup'));
      await _tapIn(tester, find.text('Choose Location'));
      expect(find.text(_exportFailed), findsOneWidget);
    case _Scene.restorePickFailure ||
        _Scene.restoreBadFile ||
        _Scene.restoreFailure:
      await _tapIn(tester, find.text('Restore Backup'));
      if (scene == _Scene.restoreFailure) {
        await _tapIn(tester, find.widgetWithText(FilledButton, 'Restore'));
        await _tapIn(tester, find.widgetWithText(FilledButton, 'Replace Data'));
      }
      expect(_in(_dialog, find.text(_titleOf(scene))), findsOneWidget);
  }
  return (progress: progress);
}

Future<void> _tapIn(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

/// Shows the sheet's list from the top again (an action may have scrolled
/// it), for the sweep.
void _resetSheetScroll(WidgetTester tester) {
  for (final element in _scrollables(
    (d) => d == AxisDirection.down,
    within: _sheet,
  )) {
    final position =
        ((element as StatefulElement).state as ScrollableState).position;
    position.jumpTo(position.minScrollExtent);
  }
}

/// Closes the scene the way its user would; the scene must be gone.
Future<void> _closeScene(
  WidgetTester tester,
  _Scene scene,
  _Opened opened,
  String where,
) async {
  switch (_kindOf(scene)) {
    case _Kind.sheet || _Kind.dialog:
      // Android's back button.
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(_scopeOf(scene)!, findsNothing, reason: '$where: closed by back');
    case _Kind.snack:
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      expect(find.text(_exportFailed), findsNothing, reason: where);
    case _Kind.page:
      switch (scene) {
        case _Scene.unknownPage || _Scene.failureGoHome:
          await _tapIn(tester, find.text('Go home'));
          expect(find.byType(TodayScreen), findsOneWidget, reason: where);
        case _Scene.failureTryAgain:
          opened.progress!.failNextLoads = 0;
          await _tapIn(tester, find.text('Try again'));
          expect(find.byType(FailureView), findsNothing, reason: where);
          expect(find.text('Week 2 review'), findsOneWidget, reason: where);
        case _:
          break; // Today's card: a page section, nothing to close.
      }
  }
}

Future<void> _close(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 5));
}

/// Every visible button in [scope] (or on screen) is at least 48 dp and
/// inside the screen, and no visible line of its text is cut short.
void _checkVisible(
  WidgetTester tester,
  Size screen,
  String where, {
  Finder? scope,
}) {
  final buttons = find
      .byWidgetPredicate((w) => w is ButtonStyleButton || w is IconButton)
      .hitTestable();
  for (final element
      in (scope == null ? buttons : _in(scope, buttons)).evaluate()) {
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
        _in(find.byType(AppBar), find.byType(RichText)),
      )
      .toSet();
  // A text field's one-line floating label ("Name", "Unit (e.g. pages,
  // glasses)") is wider than the field at 1.5× and 2× only in the test's
  // square font, as in the Phase 13D sweep (docs/PHASE_13D.md).
  final inFields = tester
      .renderObjectList<RenderParagraph>(
        _in(find.byType(InputDecorator), find.byType(RichText)),
      )
      .toSet();
  final texts = find.byType(RichText);
  final clipped = [
    for (final paragraph in tester.renderObjectList<RenderParagraph>(
      scope == null ? texts : _in(scope, texts),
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

/// Whether one of [finder]'s widgets is wholly on screen and inside the
/// viewport of the list it is in.
bool _shown(Finder finder, Size screen) {
  for (final element in finder.evaluate()) {
    final box = element.renderObject;
    if (box is! RenderBox || !box.hasSize) continue;
    final rect = box.localToGlobal(Offset.zero) & box.size;
    var visible = Offset.zero & screen;
    final list = element.findAncestorStateOfType<ScrollableState>();
    final listBox = list?.context.findRenderObject();
    if (listBox is RenderBox) {
      visible = visible.intersect(
        listBox.localToGlobal(Offset.zero) & listBox.size,
      );
    }
    if (visible.inflate(0.5).contains(rect.topLeft) &&
        visible.inflate(0.5).contains(rect.bottomRight - const Offset(1, 1))) {
      return true;
    }
  }
  return false;
}

/// Horizontal scrollables, but for Material's time picker's own: it wraps
/// its landscape layout in a sideways scroll view as an overflow guard,
/// which counts only if it can actually scroll.
List<Element> _sideways() => [
  for (final element in _scrollables(
    (d) => d == AxisDirection.left || d == AxisDirection.right,
  ))
    if (element.findAncestorWidgetOfExactType<TimePickerDialog>() == null ||
        ((element as StatefulElement).state as ScrollableState)
                .position
                .maxScrollExtent >
            0)
      element,
];

/// Whether keyboard focus is on [action]: the focused node's widget is in
/// it, or it is in the focused widget (a button's label).
bool _focusedOn(Finder action) {
  final node = FocusManager.instance.primaryFocus;
  final focused = node?.context as Element?;
  if (node == null || node is FocusScopeNode || focused == null) {
    return false;
  }
  bool within(Element child, Element parent) {
    var found = child == parent;
    child.visitAncestorElements((e) {
      found = e == parent;
      return !found;
    });
    return found;
  }

  return action.evaluate().any((e) => within(e, focused) || within(focused, e));
}

void main() {
  for (final layout in layoutMatrix) {
    for (final scene in _Scene.values) {
      testWidgets('${layout.name}: ${scene.name}', (tester) async {
        applyLayout(tester, layout);
        final opened = await _open(tester, scene);
        final where = '${layout.name}, ${scene.name}';
        expectNoLayoutErrors(tester, where);
        expect(
          _sideways(),
          isEmpty,
          reason: '$where: nothing scrolls sideways',
        );
        final scope = _scopeOf(scene);
        final texts = <Finder>[
          scope == null
              ? find.text(_titleOf(scene))
              : _in(scope, find.text(_titleOf(scene))),
          ..._contentOf(scene),
        ];
        final actions = _actionsOf(scene);
        final mustSee = [...texts, ...actions];
        final seen = <Finder>{};
        void look() {
          // An action must be tappable where it is; a text, wholly shown.
          for (final f in actions) {
            if (f.hitTestable().evaluate().isNotEmpty) seen.add(f);
          }
          for (final f in texts) {
            if (_shown(f, layout.size)) seen.add(f);
          }
        }

        final vertical = _scrollables(
          (d) => d == AxisDirection.down,
          within: scope,
        );
        if (vertical.isNotEmpty) {
          final position =
              (vertical.last as StatefulElement).state as ScrollableState;
          for (var page = 0; page < 80; page++) {
            _checkVisible(tester, layout.size, where, scope: scope);
            look();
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
          _checkVisible(tester, layout.size, where, scope: scope);
          look();
        }
        // What the sweep's steps passed over is scrolled to, as a user
        // would, and must then be shown.
        for (final f in mustSee) {
          if (seen.contains(f) || f.evaluate().isEmpty) continue;
          await tester.ensureVisible(f.first);
          await tester.pumpAndSettle();
          look();
        }
        expect(
          [
            for (final f in mustSee)
              if (!seen.contains(f)) f.describeMatch(Plurality.zero),
          ],
          isEmpty,
          reason: '$where: every action and the title reached',
        );
        expectNoLayoutErrors(tester, where);
        await _closeScene(tester, scene, opened, where);
        expectNoLayoutErrors(tester, '$where, closed');
        await _close(tester);
      });
    }
  }

  testWidgets('a locked achievement opens no sheet: not a button, and a tap '
      'changes nothing (only an unlocked one has details)', (tester) async {
    applyLayout(tester, phone1x);
    final handle = tester.ensureSemantics();
    final db = memoryDatabase();
    addTearDown(db.close);
    final app = TestApp(db, FakeClock(DateTime(2027, 7, 1)));
    await startRolling(app, _day1);
    await liveDays(app, _d(1), _d(2));
    at(app, _d(3));
    await tester.pumpWidget(reviewApp(db, app.clock, AppRoutes.achievements));
    await tester.pumpAndSettle();
    await clearCelebrations(tester);
    await reveal(tester, find.text('Summit'));
    final summit = tester.getSemantics(
      find.bySemanticsLabel(RegExp(r'^Summit\. Locked\.')),
    );
    expect(summit.getSemanticsData().hasAction(SemanticsAction.tap), isFalse);
    await tester.tap(find.text('Summit'));
    await tester.pumpAndSettle();
    expect(find.byType(AchievementDetailSheet), findsNothing);
    expect(find.byType(BottomSheet), findsNothing);
    expectNoLayoutErrors(tester, 'locked achievement');
    handle.dispose();
    await _close(tester);
  });

  for (final (name, text, features) in [
    ('1× text', 1.0, const FakeAccessibilityFeatures()),
    ('2× text', 2.0, const FakeAccessibilityFeatures()),
    ('1× text, bold', 1.0, const FakeAccessibilityFeatures(boldText: true)),
    (
      '1× text, high contrast',
      1.0,
      const FakeAccessibilityFeatures(highContrast: true),
    ),
  ]) {
    testWidgets('A11y guidelines at 360 × 800, $name: tap targets, labels '
        'and text contrast on every Phase 13H scene', (tester) async {
      final handle = tester.ensureSemantics();
      tester.view
        ..physicalSize = const Size(1080, 2400)
        ..devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      tester.platformDispatcher.textScaleFactorTestValue = text;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      tester.platformDispatcher.accessibilityFeaturesTestValue = features;
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      for (final scene in _Scene.values) {
        await _open(tester, scene);
        expectNoLayoutErrors(tester, '$scene, $name');
        await expectA11yGuidelines(tester, reason: '$scene, $name');
        await _close(tester);
      }
      handle.dispose();
    });
  }

  for (final scene in _Scene.values) {
    testWidgets('reduced motion: ${scene.name} stops animating once shown', (
      tester,
    ) async {
      applyLayout(tester, phone13xReducedMotion);
      await _open(tester, scene);
      await tester.pump(const Duration(seconds: 1));
      expect(
        tester.binding.hasScheduledFrame,
        isFalse,
        reason: '${scene.name}: nothing animates with reduced motion',
      );
      await _close(tester);
    });
  }

  final overlays = [
    for (final scene in _Scene.values)
      if (_kindOf(scene) case _Kind.sheet || _Kind.dialog) scene,
  ];

  for (final scene in overlays) {
    testWidgets('keyboard: ${scene.name}: Tab reaches every action; Esc '
        'closes it', (tester) async {
      applyLayout(tester, phone1x);
      await _open(tester, scene);
      final actions = _actionsOf(scene);
      final reached = <Finder>{};
      for (var i = 0; i < 80 && reached.length < actions.length; i++) {
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pumpAndSettle();
        for (final action in actions) {
          if (_focusedOn(action)) reached.add(action);
        }
      }
      expect(
        [
          for (final a in actions)
            if (!reached.contains(a)) a.describeMatch(Plurality.zero),
        ],
        isEmpty,
        reason: '${scene.name}: reached by Tab',
      );
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(_scopeOf(scene)!, findsNothing, reason: 'Esc closes it');
      await _close(tester);
    });

    testWidgets('semantics: ${scene.name}: a named route, the title read as '
        'its own node, labelled actions', (tester) async {
      applyLayout(tester, phone1x);
      final handle = tester.ensureSemantics();
      await _open(tester, scene);
      final scope = _scopeOf(scene)!;
      final title = _titleOf(scene);
      if (scene == _Scene.timePicker) {
        // Material's own picker names no route and reads its help text
        // with the time ("11:10 PM, When did you go to bed last night?"),
        // which is what TalkBack announces on opening it.
        expect(
          find.bySemanticsLabel(RegExp(RegExp.escape(title))),
          findsOneWidget,
          reason: 'the question is read',
        );
      } else {
        final named = find.byWidgetPredicate(
          (w) => w is Semantics && (w.properties.namesRoute ?? false),
        );
        expect(
          [
            ...find.ancestor(of: scope, matching: named).evaluate(),
            ..._in(scope, named).evaluate(),
          ],
          isNotEmpty,
          reason: '${scene.name}: the route is named',
        );
        expect(
          tester.getSemantics(_in(scope, find.text(title)).first),
          isSemantics(label: title),
          reason: '${scene.name}: the title is its own node',
        );
      }
      for (final action in _actionsOf(scene)) {
        final data = tester.getSemantics(action.first).getSemanticsData();
        expect(
          data.hasAction(SemanticsAction.tap),
          isTrue,
          reason: '${scene.name}: $action is a tap target',
        );
        // An icon button is named by its tooltip, which TalkBack reads.
        expect(
          '${data.label}${data.tooltip}'.trim(),
          isNotEmpty,
          reason: '${scene.name}: $action is labelled',
        );
      }
      handle.dispose();
      await _close(tester);
    });
  }

  // FINDING 13H-A11Y-1 (confirmed in Phase 13H with the real Roboto font,
  // ~/nextrep-qualification/13h/a11y/): in landscape (800 × 360 at 1.3×
  // text) the time picker's question wraps to two lines and Material's
  // landscape header draws the hour and minute over its second line
  // ("last night?"). Pre-existing: the question is the app's `helpText`
  // since Phase 6 (v1.0.0). Every correction changes copy (a shorter
  // question) or interaction (keyboard entry in landscape), so it is an
  // owner decision at Gate 13H; skipped until then, not waived.
  testWidgets(
    'FINDING 13H-A11Y-1: landscape 800 × 360 at 1.3×, the time picker\'s '
    'question does not run into the hour and minute',
    (tester) async {
      applyLayout(tester, phoneLandscape13x);
      await _open(tester, _Scene.timePicker);
      final question = tester.getRect(find.text(_titleOf(_Scene.timePicker)));
      final separator = tester.getRect(
        _in(find.byType(TimePickerDialog), find.text(':')).first,
      );
      expect(
        question.bottom,
        lessThanOrEqualTo(separator.top),
        reason: 'question $question, time row from $separator',
      );
      await _close(tester);
    },
    skip: true, // FINDING 13H-A11Y-1: owner decision at Gate 13H
  );

  // 13H-A11Y-2 (found and corrected in Phase 13H): the titles of the four
  // older sheets (Minimum Day, the custom habit form, an achievement's
  // details, the share choice) were plain text, not headings, unlike the
  // Pause, Resume, Active hours and Weekly Focus sheets
  // (`Semantics(header: true)`), so TalkBack's headings navigation found no
  // heading in them.
  testWidgets('13H-A11Y-2: each Phase 13H sheet\'s title is a heading', (
    tester,
  ) async {
    applyLayout(tester, phone1x);
    final handle = tester.ensureSemantics();
    for (final scene in overlays) {
      if (_kindOf(scene) != _Kind.sheet) continue;
      await _open(tester, scene);
      final title = _titleOf(scene);
      expect(
        tester.getSemantics(_in(_sheet, find.text(title)).first),
        isSemantics(label: title, isHeader: true),
        reason: '${scene.name}: "$title" is a heading',
      );
      await _close(tester);
    }
    handle.dispose();
  });
}
