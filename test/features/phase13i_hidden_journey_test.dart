import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nextrep/app/app.dart';
import 'package:nextrep/app/arc_refresh.dart';
import 'package:nextrep/app/dependencies.dart';
import 'package:nextrep/domain/winter_arc/winter_arc_service.dart';
import 'package:nextrep/domain/winter_arc/winter_arc_session.dart';
import 'package:nextrep/features/insights/insights_screen.dart';
import 'package:nextrep/features/journey/widgets/arc_calendar_view.dart';
import 'package:nextrep/features/journey/widgets/journey_marker.dart';
import 'package:nextrep/features/journey/widgets/journey_path.dart';
import 'package:nextrep/features/today/widgets/time_before_tile.dart';

import '../support/fakes.dart';
import '../support/ui.dart';

/// A11Y-1 (Phase 13I, before signing): each tab stays alive, so the keyboard
/// opening over the Journal, or over a dialog on Today, resizes a visited
/// Journey behind it. Rebuilding Journey's days there hit a Flutter 3.47
/// defect (flutter/flutter#195316): `PipelineOwner.flushSemantics` threw
/// "Null check operator used on a null value" and stopped half way, leaving
/// the accessibility tree out of date.
///
/// Whether it threw depended on where Journey was scrolled, so these tests
/// sweep the scroll position. Accessibility is on throughout.
void main() {
  const keyboard = 850.0; // Physical pixels at 3×: 283 dp.

  Finder tab(String label) => find.descendant(
    of: find.byType(NavigationBar),
    matching: find.text(label),
  );

  Future<void> open(WidgetTester tester, Finder finder) async {
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  /// An Arc joined on Day 5 and now on Day 20, as in the Phase 6 smoke.
  Future<void> launch(WidgetTester tester, {double textScale = 1}) async {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3;
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final db = memoryDatabase();
    addTearDown(db.close);
    final clock = FakeClock(DateTime(2026, 10, 5, 9));
    final app = TestApp(db, clock);
    await app.winterArc.startNewArc(
      NewArcBaseline.fresh,
      kind: ArcKind.seasonalWinter,
    );
    await app.winterArc.setHabitEnabled('sleep_before', enabled: true);
    await app.winterArc.startWinterArc();
    clock.current = DateTime(2026, 10, 20, 9);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          clockProvider.overrideWithValue(clock),
          ambientMotionProvider.overrideWithValue(false),
        ],
        retry: (_, _) => null,
        child: const NextRepApp(),
      ),
    );
    await tester.pumpAndSettle();
    await clearCelebrations(tester);
  }

  Future<void> close(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 5));
  }

  /// Slides the keyboard in or out over 16 frames, as a phone does, and
  /// fails on the first frame that throws.
  Future<void> slideKeyboard(
    WidgetTester tester, {
    required bool open,
    required String reason,
  }) async {
    for (var i = 1; i <= 16; i++) {
      final shown = open ? i / 16 : 1 - i / 16;
      tester.view.viewInsets = FakeViewPadding(bottom: keyboard * shown);
      await tester.pump(const Duration(milliseconds: 16));
      expect(tester.takeException(), isNull, reason: '$reason, frame $i');
    }
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull, reason: reason);
  }

  Future<void> keyboardInAndOut(WidgetTester tester, String reason) async {
    await slideKeyboard(tester, open: true, reason: '$reason, opening');
    await slideKeyboard(tester, open: false, reason: '$reason, closing');
  }

  ScrollPosition position(WidgetTester tester, Type view) => tester
      .state<ScrollableState>(
        find.descendant(
          of: find.byType(view),
          matching: find.byType(Scrollable),
        ),
      )
      .position;

  /// Drags the shown Journey [view] by [by], as a finger does: over several
  /// frames, which the defect needs.
  Future<void> scroll(WidgetTester tester, Type view, double by) async {
    await tester.timedDrag(
      find.byType(view),
      Offset(0, by),
      const Duration(milliseconds: 160),
    );
    await tester.pumpAndSettle();
  }

  Future<void> focusJournal(WidgetTester tester) async {
    await open(tester, tab('Journal'));
    await tester.ensureVisible(find.byType(TextField).first);
    await tester.pumpAndSettle();
    await open(tester, find.byType(TextField).first);
  }

  for (final (name, view, textScale) in [
    ('path', JourneyPath, 1.0),
    ('path at 2× text', JourneyPath, 2.0),
    ('calendar', ArcCalendarView, 1.0),
  ]) {
    testWidgets('writing in the Journal after Journey ($name) never breaks '
        'accessibility, wherever Journey is scrolled', (tester) async {
      final handle = tester.ensureSemantics();
      await launch(tester, textScale: textScale);
      await open(tester, tab('Journey'));
      if (view == ArcCalendarView) await open(tester, find.text('Calendar'));
      for (var step = 0; step < 24; step++) {
        await open(tester, tab('Journey'));
        await scroll(tester, view, step.isEven ? 131 : -122);
        await focusJournal(tester);
        await keyboardInAndOut(tester, '$name, step $step');
        // What the user is on is still there for a screen reader.
        expect(find.bySemanticsLabel('Save Reflection'), findsOneWidget);
      }
      handle.dispose();
      await close(tester);
    });
  }

  testWidgets('typing a bedtime after Journey never breaks accessibility, '
      'and the picker is still spoken', (tester) async {
    final handle = tester.ensureSemantics();
    await launch(tester);
    for (var step = 0; step < 16; step++) {
      await open(tester, tab('Journey'));
      await scroll(tester, JourneyPath, step.isEven ? 131 : -122);
      await open(tester, tab('Today'));
      await reveal(tester, find.byType(TimeBeforeHabitTile));
      await tester.ensureVisible(find.byType(TimeBeforeHabitTile));
      await tester.pumpAndSettle();
      await open(tester, find.byType(TimeBeforeHabitTile));
      final toggle = find.byIcon(Icons.keyboard_outlined);
      if (toggle.evaluate().isNotEmpty) await open(tester, toggle);
      await keyboardInAndOut(tester, 'picker, step $step');
      expect(find.bySemanticsLabel('OK'), findsOneWidget);
      await open(tester, find.text('Cancel'));
    }
    handle.dispose();
    await close(tester);
  });

  testWidgets('back on Journey after the keyboard: same place, every shown '
      'day spoken and tappable', (tester) async {
    final handle = tester.ensureSemantics();
    await launch(tester);
    await open(tester, tab('Journey'));
    await scroll(tester, JourneyPath, 100);
    final before = position(tester, JourneyPath).pixels;
    List<String> spoken() => [
      for (final element in find.byType(JourneyMarker).hitTestable().evaluate())
        tester.getSemantics(find.byElementPredicate((e) => e == element)).label,
    ];
    final labels = spoken();
    expect(labels, isNotEmpty);
    expect(labels.toSet(), hasLength(labels.length), reason: 'no duplicates');

    await focusJournal(tester);
    await keyboardInAndOut(tester, 'journal');
    await open(tester, tab('Journey'));
    expect(position(tester, JourneyPath).pixels, before);
    expect(spoken(), labels);

    final today = find.byWidgetPredicate(
      (w) => w is JourneyMarker && w.day.isToday,
    );
    await tester.ensureVisible(today);
    await tester.pumpAndSettle();
    expect(
      tester
          .getSemantics(today)
          .getSemanticsData()
          .hasAction(SemanticsAction.tap),
      isTrue,
    );
    await open(tester, today);
    expect(find.byType(BottomSheet), findsOneWidget);
    handle.dispose();
    await close(tester);
  });

  group('the days are kept when only the height changes', () {
    Widget list(WidgetTester tester, Type view) => tester.widget(
      find
          .descendant(
            of: find.byType(view, skipOffstage: false),
            matching: find.byWidgetPredicate(
              (w) => w is ScrollView,
              skipOffstage: false,
            ),
            skipOffstage: false,
          )
          .first,
    );

    for (final (name, view) in [
      ('path', JourneyPath),
      ('calendar', ArcCalendarView),
    ]) {
      testWidgets('$name: kept for the keyboard; built again for a new '
          'width, text size or refresh', (tester) async {
        await launch(tester);
        await open(tester, tab('Journey'));
        if (view == ArcCalendarView) await open(tester, find.text('Calendar'));
        var built = list(tester, view);

        await focusJournal(tester);
        await slideKeyboard(tester, open: true, reason: name);
        expect(list(tester, view), same(built));
        await slideKeyboard(tester, open: false, reason: name);
        expect(list(tester, view), same(built));
        await open(tester, tab('Journey'));
        expect(list(tester, view), same(built));

        tester.view.physicalSize = const Size(1080, 2532);
        await tester.pumpAndSettle();
        expect(list(tester, view), isNot(same(built)), reason: 'width');
        built = list(tester, view);

        tester.platformDispatcher.textScaleFactorTestValue = 1.3;
        await tester.pumpAndSettle();
        expect(list(tester, view), isNot(same(built)), reason: 'text size');
        built = list(tester, view);

        // What every stored change to the Arc announces: Journey reads its
        // days again.
        ProviderScope.containerOf(tester.element(find.byType(NextRepApp)))
            .read(arcRefreshProvider.notifier)
            .changed();
        await tester.pumpAndSettle();
        expect(list(tester, view), isNot(same(built)), reason: 'refresh');
        await close(tester);
      });
    }
  });

  testWidgets('History → Insights and back, again and again, with Journey '
      'visited: no exception, and every statistic is spoken', (tester) async {
    final handle = tester.ensureSemantics();
    await launch(tester);
    await open(tester, tab('Journey'));
    await scroll(tester, JourneyPath, 60);
    await open(tester, tab('History'));
    for (var visit = 0; visit < 8; visit++) {
      await tester.tap(find.widgetWithText(OutlinedButton, 'Insights'));
      for (var frame = 0; frame < 40; frame++) {
        await tester.pump(const Duration(milliseconds: 16));
        expect(tester.takeException(), isNull, reason: 'visit $visit');
      }
      await tester.pumpAndSettle();
      expect(find.byType(InsightsScreen), findsOneWidget);
      for (final label in [
        'Arcs: 0 done · Day 20 now',
        RegExp(r'^Days climbed: \d+$'),
        RegExp(r'^Consistency: \d+%, \d+ of \d+ days full$'),
        RegExp(r'^Total XP: \d+$'),
      ]) {
        expect(find.bySemanticsLabel(label), findsOneWidget, reason: '$label');
      }
      expect(
        tester
            .getSemantics(find.text('ACROSS YOUR ARCS'))
            .getSemanticsData()
            .flagsCollection
            .isHeader,
        isTrue,
      );
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    }
    handle.dispose();
    await close(tester);
  });
}
