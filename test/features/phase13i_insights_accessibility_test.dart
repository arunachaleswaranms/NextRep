import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nextrep/app/app.dart';
import 'package:nextrep/app/dependencies.dart';
import 'package:nextrep/app/theme/winter_theme.dart';
import 'package:nextrep/domain/insights/insight_snapshot.dart';
import 'package:nextrep/domain/reflection/daily_reflection.dart';
import 'package:nextrep/features/insights/insights_controller.dart';
import 'package:nextrep/features/insights/insights_screen.dart';

import '../support/arcs.dart';
import '../support/fakes.dart';
import '../support/ui.dart';

/// What a screen reader is given on Insights, with accessibility on for the
/// whole test (Phase 13I, A11Y-1). The exception first blamed on this screen
/// came from Journey (see phase13i_hidden_journey_test.dart); these tests
/// hold Insights to the same standard: every frame of opening, loading,
/// failing, retrying and refreshing, without an exception or a lost label.
void main() {
  Future<void> open(WidgetTester tester, Finder finder) async {
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  Future<void> tab(WidgetTester tester, String label) => open(
    tester,
    find.descendant(of: find.byType(NavigationBar), matching: find.text(label)),
  );

  void phone(WidgetTester tester, {double textScale = 1}) {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3;
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  }

  /// A rolling Arc with one perfect day out of [days] and [moods] saved.
  Future<TestApp> arc({int days = 10, List<Mood> moods = const []}) async {
    final db = memoryDatabase();
    addTearDown(db.close);
    final app = TestApp(db, FakeClock(DateTime(2026, 10, 4, 9)));
    await app.winterArc.beginSetup();
    await app.winterArc.startWinterArc();
    await completeAll(app);
    final id = (await app.sessions.currentSession())!.id;
    for (final (i, mood) in moods.indexed) {
      app.clock.current = DateTime(2026, 10, 4 + i, 9);
      await app.reflections.save(
        sessionId: id,
        date: app.clock.today(),
        draft: ReflectionDraft(mood: mood),
      );
    }
    app.clock.current = DateTime(2026, 10, 3 + days, 9);
    return app;
  }

  Future<void> launch(
    WidgetTester tester,
    TestApp app, {
    FakeBackupFiles? files,
  }) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(app.db),
          clockProvider.overrideWithValue(app.clock),
          ambientMotionProvider.overrideWithValue(false),
          backupFilesProvider.overrideWithValue(files ?? FakeBackupFiles()),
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

  /// Runs every frame of what was just started, failing on the first that
  /// throws.
  Future<void> everyFrame(WidgetTester tester, String reason) async {
    for (var frame = 0; frame < 40; frame++) {
      await tester.pump(const Duration(milliseconds: 16));
      expect(tester.takeException(), isNull, reason: '$reason, frame $frame');
    }
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull, reason: reason);
  }

  Future<void> openInsights(WidgetTester tester, String reason) async {
    await tester.tap(find.widgetWithText(OutlinedButton, 'Insights'));
    await everyFrame(tester, reason);
    expect(find.byType(InsightsScreen), findsOneWidget);
  }

  /// Everything a screen reader says, swiping from the top of the screen to
  /// the bottom, with the headings marked.
  Future<List<String>> spoken(WidgetTester tester) async {
    final list = find.descendant(
      of: find.byType(InsightsScreen),
      matching: find.byType(Scrollable),
    );
    final heard = <String>[];
    void listen() {
      for (final node in tester.semantics.simulatedAccessibilityTraversal()) {
        final data = node.getSemanticsData();
        final line =
            '${data.flagsCollection.isHeader ? '# ' : ''}${data.label}';
        if (data.label.isNotEmpty && !heard.contains(line)) heard.add(line);
      }
    }

    for (var i = 0; i < 40; i++) {
      listen();
      final position = tester.state<ScrollableState>(list).position;
      if (position.extentAfter == 0) break;
      await tester.drag(list, const Offset(0, -250));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    }
    tester.state<ScrollableState>(list).position.jumpTo(0);
    await tester.pumpAndSettle();
    return heard;
  }

  final content = [
    '# ACROSS YOUR ARCS',
    'Arcs: 0 done · Day 10 now',
    'Days climbed: 10',
    'Consistency: 10%, 1 of 10 days full',
    'Perfect Days: 1',
    'Minimum Days completed: 0',
    RegExp(r'^Total XP: [1-9]\d*$'),
    RegExp(r'^Highest level: Level \d+$'),
    RegExp(r'^XP per day: \d+$'),
    '# STRONGEST HABITS',
    RegExp(r'^Most consistent: .+, 10%$'),
    RegExp(r'^Best streak: .+, 1 day$'),
    '# HABITS',
    'Water Intake: 10% done. 1 of 10 days · best streak 1 day · 1 Arc',
    '# YOUR REFLECTIONS',
    '2 reflections, on 20% of days',
    'Excellent: 1',
    'Good: 1',
    'Okay: 0',
    'Rough: 0',
    RegExp(r'^Recent moods, oldest first\. Day 1: Good.*Day 2: Excellent'),
  ];

  void expectContent(List<String> heard) {
    var from = 0;
    for (final line in content) {
      final at = heard.indexWhere(
        (l) => line is RegExp ? line.hasMatch(l) : l == line,
        from,
      );
      expect(at, isNot(-1), reason: '"$line" missing or out of order: $heard');
      from = at + 1;
    }
  }

  for (final (name, textScale, reduced) in [
    ('usual text', 1.0, false),
    ('2× text', 2.0, false),
    ('reduced motion', 1.0, true),
  ]) {
    testWidgets('every heading, statistic, habit, chart and reflection is '
        'spoken in order, on each visit ($name)', (tester) async {
      final handle = tester.ensureSemantics();
      phone(tester, textScale: textScale);
      if (reduced) {
        tester.platformDispatcher.accessibilityFeaturesTestValue =
            const FakeAccessibilityFeatures(disableAnimations: true);
        addTearDown(
          tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
        );
      }
      await launch(tester, await arc(moods: [Mood.good, Mood.excellent]));
      for (final label in ['Journey', 'Journal', 'History']) {
        await tab(tester, label); // Every tab is alive behind Insights.
      }
      for (var visit = 1; visit <= 4; visit++) {
        await openInsights(tester, 'visit $visit');
        expectContent(await spoken(tester));
        await tester.pageBack();
        await everyFrame(tester, 'back from visit $visit');
        expect(find.byType(InsightsScreen), findsNothing);
      }
      handle.dispose();
      await close(tester);
    });
  }

  testWidgets('loading → failed → retried → content → refreshed → empty: each '
      'state is spoken and replaces the one before', (tester) async {
    final handle = tester.ensureSemantics();
    phone(tester);
    final app = await arc(moods: [Mood.good, Mood.excellent]);
    final populated = await app.insights.snapshot();
    final emptyDb = memoryDatabase();
    addTearDown(emptyDb.close);
    final empty = await TestApp(emptyDb, app.clock).insights.snapshot();
    final loads = <Completer<InsightSnapshot>>[];
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          insightsProvider.overrideWith((ref) {
            loads.add(Completer());
            return loads.last.future;
          }),
        ],
        retry: (_, _) => null,
        child: MaterialApp(
          theme: buildWinterTheme(),
          home: const InsightsScreen(),
        ),
      ),
    );
    Future<void> frames(String reason) async {
      for (var i = 0; i < 20; i++) {
        await tester.pump(const Duration(milliseconds: 16));
        expect(tester.takeException(), isNull, reason: reason);
      }
    }

    await frames('loading');
    expect(find.bySemanticsLabel('Loading'), findsOneWidget);

    loads.last.completeError(StateError('synthetic'), StackTrace.empty);
    await frames('failed');
    expect(find.bySemanticsLabel('Loading'), findsNothing);
    final retry = find.bySemanticsLabel('Try again');
    expect(
      tester
          .getSemantics(retry)
          .getSemanticsData()
          .hasAction(SemanticsAction.tap),
      isTrue,
    );

    await tester.tap(retry);
    await frames('retrying');
    expect(loads, hasLength(2));
    loads.last.complete(populated);
    await frames('content');
    expect(find.bySemanticsLabel('Try again'), findsNothing);
    expectContent(await spoken(tester));

    final container = ProviderScope.containerOf(
      tester.element(find.byType(InsightsScreen)),
    );
    container.invalidate(insightsProvider);
    await frames('refreshing');
    loads.last.complete(empty);
    await frames('empty');
    expect(find.bySemanticsLabel('Days climbed: 10'), findsNothing);
    expect(
      find.bySemanticsLabel(
        'Insights appear once your first Winter Arc has started.',
      ),
      findsOneWidget,
    );
    handle.dispose();
    await close(tester);
  });

  testWidgets('after a restore, Insights speaks the restored history only', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    phone(tester);
    final source = await arc(moods: [Mood.good, Mood.excellent]);
    final bytes = (await source.backup.export()).bytes;
    final target = await arc(days: 1);
    target.clock.current = source.clock.now();
    await launch(tester, target, files: FakeBackupFiles(toPick: bytes));
    await tab(tester, 'Journey');
    await tab(tester, 'History');
    await openInsights(tester, 'before the restore');
    expect(await spoken(tester), isNot(contains('Good: 1')));
    await tester.pageBack();
    await everyFrame(tester, 'back');

    await open(tester, find.byTooltip('Settings').hitTestable());
    await tester.scrollUntilVisible(
      find.text('Data & Backup'),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    await open(tester, find.text('Data & Backup'));
    await open(tester, find.text('Restore Backup'));
    await open(tester, find.widgetWithText(FilledButton, 'Restore'));
    await tester.tap(find.widgetWithText(FilledButton, 'Replace Data'));
    await everyFrame(tester, 'restoring');
    await clearCelebrations(tester);

    await tab(tester, 'Journey');
    await tab(tester, 'History');
    await openInsights(tester, 'after the restore');
    expectContent(await spoken(tester));
    handle.dispose();
    await close(tester);
  });
}
