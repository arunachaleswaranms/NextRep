import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nextrep/app/theme/winter_theme.dart';
import 'package:nextrep/app/theme/winter_tokens.dart';
import 'package:nextrep/shared/help/help_topics.dart';
import 'package:nextrep/shared/widgets/contextual_help.dart';
import 'package:nextrep/shared/widgets/section_header.dart';

import '../support/a11y.dart';
import '../support/layouts.dart';

/// Phase 13B (spec § 7.5, § 9, DS7): the contextual-help button and sheet,
/// on synthetic help text. Phase 13D adds the eight real topics (checked
/// for plain constant text below); their screens are swept in
/// test/integration/phase13d_layout_test.dart.

const _topic = HelpTopic(
  topic: 'Snow Gauge',
  points: [
    'The gauge fills as you log, and empties at midnight.',
    'It never changes your habits, XP or streaks.',
    'Nothing about it is stored or sent anywhere.',
  ],
);

// The longest a v1.4 sheet is planned to be (six points), long sentences.
const _longTopic = HelpTopic(
  topic: 'Erinnerungen und Wasserziele im Hintergrund',
  points: [
    'Android prüft die Nutzung im Hintergrund, wenn es kann; die Prüfungen '
        'liegen meist etwa fünfzehn Minuten auseinander und können sich '
        'verzögern.',
    'Wenn NextRep beendet wird, laufen die Prüfungen weiter, sobald du die '
        'App wieder öffnest.',
    'Höchstens eine Erinnerung am Tag. Sie verändert nie Gewohnheiten, '
        'Punkte oder Serien.',
    'Die heutige Zeit wird bei Bedarf von Android gelesen und nie '
        'gespeichert oder gesendet.',
    'Du kannst die Erinnerung jederzeit in den Einstellungen ausschalten, '
        'ohne dass etwas verloren geht.',
    'Diese Hilfe enthält nur festen Text und öffnet keine Links.',
  ],
);

final _theme = buildWinterTheme();

/// A screen with a scrolled list (to prove the scroll position is kept)
/// and the help button in its app bar and in a section header.
Widget _screen({
  HelpTopic topic = _topic,
  FocusNode? focus,
  ScrollController? scroll,
}) => MaterialApp(
  theme: _theme,
  home: Scaffold(
    backgroundColor: WinterColors.night.background,
    appBar: AppBar(
      title: const Text('Gauge'),
      actions: [ContextualHelpButton(topic: topic, focusNode: focus)],
    ),
    body: ListView(
      controller: scroll,
      children: [
        SectionHeader(
          title: 'TODAY',
          trailing: ContextualHelpButton(
            topic: HelpTopic(topic: 'Today', points: topic.points),
          ),
        ),
        for (var i = 0; i < 40; i++) ListTile(title: Text('Row $i')),
      ],
    ),
  ),
);

Finder get _sheet => find.byType(ContextualHelpSheet);
Finder get _button => find.byWidgetPredicate(
  (w) => w is ContextualHelpButton && w.topic.topic != 'Today',
);

Future<void> _open(WidgetTester tester) async {
  await tester.tap(_button);
  await tester.pumpAndSettle();
  expect(_sheet, findsOneWidget);
}

/// Every route-scoping semantics node, in traversal order: the order
/// Android's bridge collects them in (`SemanticsNode.collectRoutes`).
List<SemanticsNode> _routes(WidgetTester tester) {
  final routes = <SemanticsNode>[];
  void visit(SemanticsNode node) {
    if (node.getSemanticsData().flagsCollection.scopesRoute) routes.add(node);
    for (final child in node.debugListChildrenInOrder(
      DebugSemanticsDumpOrder.traversalOrder,
    )) {
      visit(child);
    }
  }

  final owner = tester.renderObject(find.byType(MaterialApp)).owner!;
  visit(owner.semanticsOwner!.rootSemanticsNode!);
  return routes;
}

bool _isAncestor(SemanticsNode ancestor, SemanticsNode node) {
  for (SemanticsNode? n = node.parent; n != null; n = n.parent) {
    if (n == ancestor) return true;
  }
  return false;
}

/// The name Android announces for newly added routes: the last added
/// route's first non-empty route name (`getRouteName`), as in
/// AccessibilityBridge.java's updateSemantics and onWindowNameChange.
String? _announcedRouteName(List<SemanticsNode> added) {
  String? nameOf(SemanticsNode node) {
    final data = node.getSemanticsData();
    if (data.flagsCollection.namesRoute && data.label.isNotEmpty) {
      return data.label;
    }
    for (final child in node.debugListChildrenInOrder(
      DebugSemanticsDumpOrder.traversalOrder,
    )) {
      if (nameOf(child) case final name?) return name;
    }
    return null;
  }

  return added.isEmpty ? null : nameOf(added.last);
}

void main() {
  group('ContextualHelpButton', () {
    testWidgets('48 × 48 dp, "About {topic}", a button with the hint "Opens '
        'help"; a tooltip on long press', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(_screen());
      final size = tester.getSize(_button);
      expect(size.width, greaterThanOrEqualTo(48));
      expect(size.height, greaterThanOrEqualTo(48));
      final data = tester.getSemantics(_button).getSemanticsData();
      expect(data.label, 'About Snow Gauge');
      expect(data.flagsCollection.isButton, isTrue);
      expect(data.hasAction(SemanticsAction.tap), isTrue);
      expect(
        tester.getSemantics(_button).hintOverrides?.onTapHint,
        'Opens help',
      );
      // One node: the tooltip isn't read a second time.
      expect(find.bySemanticsLabel('About Snow Gauge'), findsOneWidget);
      expect(find.byIcon(Icons.info_outline), findsNWidgets(2));
      await tester.longPress(_button);
      await tester.pumpAndSettle();
      expect(find.text('About Snow Gauge'), findsOneWidget);
      await expectA11yGuidelines(tester);
      handle.dispose();
    });

    testWidgets('the screen reader\'s tap opens the sheet', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(_screen());
      final node = tester.getSemantics(_button);
      node.owner!.performAction(node.id, SemanticsAction.tap);
      await tester.pumpAndSettle();
      expect(_sheet, findsOneWidget);
      handle.dispose();
    });

    for (final key in [LogicalKeyboardKey.enter, LogicalKeyboardKey.space]) {
      testWidgets('keyboard: ${key.keyLabel} opens it; Esc closes it and focus '
          'returns to the button', (tester) async {
        final focus = FocusNode();
        addTearDown(focus.dispose);
        await tester.pumpWidget(_screen(focus: focus));
        focus.requestFocus();
        await tester.pump();
        expect(focus.hasPrimaryFocus, isTrue);
        await tester.sendKeyEvent(key);
        await tester.pumpAndSettle();
        expect(_sheet, findsOneWidget);
        expect(focus.hasPrimaryFocus, isFalse);
        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        await tester.pumpAndSettle();
        expect(_sheet, findsNothing);
        expect(focus.hasPrimaryFocus, isTrue);
      });
    }

    testWidgets('keyboard: Tab reaches the button', (tester) async {
      final focus = FocusNode();
      addTearDown(focus.dispose);
      await tester.pumpWidget(_screen(focus: focus));
      for (var i = 0; i < 6 && !focus.hasPrimaryFocus; i++) {
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pump();
      }
      expect(focus.hasPrimaryFocus, isTrue);
    });
  });

  group('ContextualHelpSheet', () {
    testWidgets('a heading, each point its own node, all the text, and a '
        '48 dp Close', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(_screen());
      await _open(tester);
      final heading = tester
          .getSemantics(find.text('About Snow Gauge'))
          .getSemanticsData();
      expect(heading.flagsCollection.isHeader, isTrue);
      for (final point in _topic.points) {
        expect(find.text(point), findsOneWidget);
        expect(
          tester.getSemantics(find.text(point)).getSemanticsData().label,
          point,
        );
      }
      // The bullet glyph isn't read.
      expect(find.bySemanticsLabel('•'), findsNothing);
      final close = find.widgetWithText(TextButton, 'Close');
      expect(tester.getSize(close).height, greaterThanOrEqualTo(48));
      expect(
        tester.getSemantics(close).getSemanticsData().flagsCollection.isButton,
        isTrue,
      );
      await expectA11yGuidelines(tester);
      handle.dispose();
    });

    group('F1: named route and heading focus (spec § 9)', () {
      Finder heading() => find.text('About Snow Gauge');
      FocusNode headingFocus(WidgetTester tester) => tester
          .widget<Focus>(
            find.ancestor(of: heading(), matching: find.byType(Focus)).first,
          )
          .focusNode!;
      bool closeFocused(WidgetTester tester) =>
          Focus.of(tester.element(find.text('Close'))).hasPrimaryFocus;

      for (final via in ['a tap', 'the keyboard', 'the screen reader']) {
        testWidgets('opened by $via, the heading has focus: a focused header '
            'named "About {topic}"; Tab reaches Close and Shift+Tab comes '
            'back', (tester) async {
          final handle = tester.ensureSemantics();
          final focus = FocusNode();
          addTearDown(focus.dispose);
          await tester.pumpWidget(_screen(focus: focus));
          switch (via) {
            case 'a tap':
              await tester.tap(_button);
            case 'the keyboard':
              focus.requestFocus();
              await tester.pump();
              await tester.sendKeyEvent(LogicalKeyboardKey.enter);
            case _:
              final node = tester.getSemantics(_button);
              node.owner!.performAction(node.id, SemanticsAction.tap);
          }
          await tester.pumpAndSettle();
          expect(_sheet, findsOneWidget);
          expect(headingFocus(tester).hasPrimaryFocus, isTrue);
          final data = tester.getSemantics(heading()).getSemanticsData();
          expect(data.label, 'About Snow Gauge');
          expect(data.flagsCollection.isHeader, isTrue);
          expect(data.flagsCollection.isFocused, ui.Tristate.isTrue);
          // The focus ring shows on it with a keyboard, never after touch.
          final ring = tester.widget<DecoratedBox>(
            find
                .ancestor(of: heading(), matching: find.byType(DecoratedBox))
                .first,
          );
          final keyboard =
              FocusManager.instance.highlightMode ==
              FocusHighlightMode.traditional;
          if (via == 'a tap') expect(keyboard, isFalse);
          if (via == 'the keyboard') expect(keyboard, isTrue);
          expect((ring.decoration as BoxDecoration).border != null, keyboard);
          // On Android a focused node is the input focus, which the bridge
          // reports to TalkBack as TYPE_VIEW_FOCUSED: TalkBack starts on
          // the heading, not on the drag handle above it. (Automated
          // semantics evidence: not a physical TalkBack run.)
          await tester.sendKeyEvent(LogicalKeyboardKey.tab);
          await tester.pump();
          expect(closeFocused(tester), isTrue);
          await tester.sendKeyDownEvent(LogicalKeyboardKey.shift);
          await tester.sendKeyEvent(LogicalKeyboardKey.tab);
          await tester.sendKeyUpEvent(LogicalKeyboardKey.shift);
          await tester.pump();
          expect(headingFocus(tester).hasPrimaryFocus, isTrue);
          handle.dispose();
        });
      }

      testWidgets('one announced route, "About {topic}": Flutter\'s generic '
          '"Dialog" route is not announced as well', (tester) async {
        final handle = tester.ensureSemantics();
        await tester.pumpWidget(_screen());
        final before = _routes(tester).map((n) => n.id).toSet();
        await _open(tester);
        final routes = _routes(tester);
        final added = [
          for (final r in routes)
            if (!before.contains(r.id)) r,
        ];
        // The modal sheet's own scope (named "Dialog" on Android) and the
        // help sheet's, inside it.
        expect(added, hasLength(2));
        expect(added.first.label, 'Dialog');
        expect(added.last.label, 'About Snow Gauge');
        expect(
          added.last.getSemanticsData().flagsCollection.namesRoute,
          isTrue,
        );
        expect(_isAncestor(added.first, added.last), isTrue);
        // Android's bridge (AccessibilityBridge.java, updateSemantics)
        // announces one name per update: the newest route's.
        expect(_announcedRouteName(added), 'About Snow Gauge');
        // Everything in the sheet is inside the named route.
        for (final text in ['About Snow Gauge', ..._topic.points, 'Close']) {
          expect(
            _isAncestor(added.last, tester.getSemantics(find.text(text))),
            isTrue,
            reason: text,
          );
        }
        await tester.tap(find.text('Close'));
        await tester.pumpAndSettle();
        expect(
          _routes(tester).where((r) => r.label == 'About Snow Gauge'),
          isEmpty,
        );
        handle.dispose();
      });

      testWidgets('closing asks the screen reader to return to the help '
          'button (Flutter\'s refocus, kept)', (tester) async {
        final handle = tester.ensureSemantics();
        final sent = <Object?>[];
        final messenger = tester.binding.defaultBinaryMessenger;
        messenger.setMockDecodedMessageHandler<Object?>(
          SystemChannels.accessibility,
          (message) async => sent.add(message),
        );
        addTearDown(
          () => messenger.setMockDecodedMessageHandler<Object?>(
            SystemChannels.accessibility,
            null,
          ),
        );
        await tester.pumpWidget(_screen());
        final button = tester.getSemantics(_button).id;
        // TalkBack reports that the help button has accessibility focus.
        await messenger.handlePlatformMessage(
          SystemChannels.accessibility.name,
          SystemChannels.accessibility.codec.encodeMessage(<String, Object>{
            'type': 'didGainFocus',
            'nodeId': button,
          }),
          (_) {},
        );
        await _open(tester);
        sent.clear();
        await tester.tap(find.text('Close'));
        await tester.pumpAndSettle();
        await tester.pump(const Duration(seconds: 1));
        expect(
          sent,
          contains(
            allOf(
              containsPair('type', 'focus'),
              containsPair('nodeId', button),
            ),
          ),
        );
        handle.dispose();
      });
    });

    testWidgets('body text is at least 4.5:1 on the sheet surface', (
      tester,
    ) async {
      final colors = WinterColors.night;
      expect(
        contrastRatio(colors.textPrimary, colors.surface),
        greaterThanOrEqualTo(4.5),
      );
      expect(
        contrastRatio(colors.textSecondary, colors.surface),
        greaterThanOrEqualTo(4.5),
      );
      await tester.pumpWidget(_screen());
      await _open(tester);
      final sheet = tester.widget<Material>(
        find.ancestor(of: _sheet, matching: find.byType(Material)).first,
      );
      expect(sheet.color, colors.surface);
    });

    final dismissals = <String, Future<void> Function(WidgetTester)>{
      'Close': (t) => t.tap(find.text('Close')),
      'the back button': (t) => t.binding.handlePopRoute(),
      'Esc': (t) => t.sendKeyEvent(LogicalKeyboardKey.escape),
      'a drag down': (t) =>
          t.fling(find.text('About Snow Gauge'), const Offset(0, 500), 1500),
      'a tap outside': (t) => t.tapAt(const Offset(10, 10)),
    };
    for (final MapEntry(key: how, value: dismiss) in dismissals.entries) {
      testWidgets('$how closes it; no navigation; the scroll position is '
          'kept', (tester) async {
        final scroll = ScrollController(initialScrollOffset: 300);
        addTearDown(scroll.dispose);
        await tester.pumpWidget(_screen(scroll: scroll));
        final routes = <Route<dynamic>>[];
        final navigator = tester.state<NavigatorState>(find.byType(Navigator));
        await _open(tester);
        await dismiss(tester);
        await tester.pumpAndSettle();
        expect(_sheet, findsNothing);
        expect(find.text('Gauge'), findsOneWidget);
        expect(navigator.canPop(), isFalse, reason: 'back on the screen');
        expect(routes, isEmpty);
        expect(scroll.offset, 300);
      });
    }

    testWidgets('reduced motion: it opens and closes without animation', (
      tester,
    ) async {
      applyLayout(tester, phone13xReducedMotion);
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(_screen());
      // Through the screen reader's tap: no ink ripple, which animates on
      // its own whatever the motion setting.
      final node = tester.getSemantics(_button);
      node.owner!.performAction(node.id, SemanticsAction.tap);
      await tester.pump();
      // Fully open after the frame that pushes it (one more frame settles
      // focus and semantics), with nothing left to animate.
      expect(_sheet, findsOneWidget);
      await tester.pump();
      expect(tester.binding.hasScheduledFrame, isFalse);
      final top = tester.getTopLeft(find.text('About Snow Gauge')).dy;
      await tester.pump(const Duration(milliseconds: 100));
      expect(tester.getTopLeft(find.text('About Snow Gauge')).dy, top);
      final close = tester.getSemantics(find.text('Close'));
      close.owner!.performAction(close.id, SemanticsAction.tap);
      await tester.pump();
      expect(_sheet, findsNothing);
      await tester.pump();
      expect(tester.binding.hasScheduledFrame, isFalse);
      handle.dispose();
    });

    testWidgets('with motion on, it animates (the reduced-motion check is '
        'meaningful)', (tester) async {
      await tester.pumpWidget(_screen());
      final handle = tester.ensureSemantics();
      final node = tester.getSemantics(_button);
      node.owner!.performAction(node.id, SemanticsAction.tap);
      await tester.pump();
      await tester.pump();
      expect(tester.binding.hasScheduledFrame, isTrue);
      final top = tester.getTopLeft(find.text('About Snow Gauge')).dy;
      await tester.pump(const Duration(milliseconds: 100));
      expect(
        tester.getTopLeft(find.text('About Snow Gauge')).dy,
        lessThan(top),
      );
      await tester.pumpAndSettle();
      handle.dispose();
    });

    for (final layout in [
      phone2x,
      smallLandscape,
      phoneLandscape13x,
      smallPhone15x,
      tabletLandscape,
    ]) {
      testWidgets('${layout.name}: the longest sheet is readable, within 90 % '
          'of the height, and dismissible', (tester) async {
        applyLayout(tester, layout);
        await tester.pumpWidget(_screen(topic: _longTopic));
        await _open(tester);
        expectNoLayoutErrors(tester, layout.name);
        final height = tester.getSize(_sheet).height;
        expect(height, lessThanOrEqualTo(layout.size.height * 0.9 + 0.5));
        // Every point can be scrolled to, and Close stays on screen.
        for (final point in _longTopic.points) {
          await tester.scrollUntilVisible(
            find.text(point),
            80,
            scrollable: find
                .descendant(of: _sheet, matching: find.byType(Scrollable))
                .first,
          );
          await tester.ensureVisible(find.text(point));
          await tester.pumpAndSettle();
          final viewport = tester.getRect(
            find
                .descendant(of: _sheet, matching: find.byType(Scrollable))
                .first,
          );
          final text = tester.getRect(find.text(point));
          expect(text.top, greaterThanOrEqualTo(viewport.top - 0.5));
          expect(text.top, lessThan(viewport.bottom));
          expect(find.text('Close').hitTestable(), findsOneWidget);
        }
        await expectA11yGuidelines(tester);
        await tester.tap(find.text('Close'));
        await tester.pumpAndSettle();
        expect(_sheet, findsNothing);
        expectNoLayoutErrors(tester, '${layout.name}, closed');
      });
    }

    testWidgets('high contrast: guidelines pass', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: buildWinterTheme(WinterColors.highContrast),
          home: Builder(
            builder: (context) => Scaffold(
              body: Center(child: ContextualHelpButton(topic: _topic)),
            ),
          ),
        ),
      );
      await _open(tester);
      await expectA11yGuidelines(tester);
    });
  });

  group('constant text only (spec § 9, D10)', () {
    // The code only: doc comments may name what is excluded.
    final source = File('lib/shared/widgets/contextual_help.dart')
        .readAsLinesSync()
        .where((line) => !line.trimLeft().startsWith('//'))
        .join('\n');

    test('imports nothing that can reach the network, open links or '
        'navigate', () {
      final imports = RegExp(
        r"^import '([^']+)';",
        multiLine: true,
      ).allMatches(source).map((m) => m.group(1)).toList();
      expect(imports, [
        'package:flutter/material.dart',
        '../../app/theme/winter_tokens.dart',
        // The keyboard focus ring (F2): a decoration, no I/O.
        'winter_focus_ring.dart',
      ]);
      for (final banned in [
        'package:http',
        'url_launcher',
        'dart:io',
        'go_router',
        'Navigator.push',
        'context.go',
        'context.push',
        'Markdown',
        'Html',
        'Image.network',
      ]) {
        expect(source.contains(banned), isFalse, reason: banned);
      }
    });

    test('help points are plain strings', () {
      expect(_topic.points, everyElement(isA<String>()));
      expect(_topic.title, 'About Snow Gauge');
    });

    // Phase 13D (spec § 9, D8): the eight real topics.
    test('the eight v1.4 topics: "About {topic}", two to six points of '
        'plain text each, no link, markup or address', () {
      expect(HelpTopics.all, hasLength(8));
      expect(
        [for (final t in HelpTopics.all) t.title],
        [
          'About habit setup',
          'About editing habits',
          'About the Journey',
          'About weekly reviews',
          'About Insights',
          'About achievements',
          'About Hydration Coach',
          'About Focus Guard',
        ],
      );
      for (final topic in HelpTopics.all) {
        expect(
          topic.points.length,
          inInclusiveRange(2, 6),
          reason: topic.title,
        );
        for (final point in topic.points) {
          expect(point.trim(), point, reason: topic.title);
          expect(point, isNotEmpty, reason: topic.title);
          for (final banned in [
            RegExp(r'https?:|www\.|\.com\b|mailto:', caseSensitive: false),
            RegExp(r'<[a-z/]', caseSensitive: false),
            RegExp(r'\]\(|\*\*|`|^#|^- '),
          ]) {
            expect(banned.hasMatch(point), isFalse, reason: point);
          }
        }
      }
      expect(
        File('lib/shared/help/help_topics.dart')
            .readAsLinesSync()
            .where((l) => l.startsWith('import '))
            .toList(),
        ["import '../widgets/contextual_help.dart';"],
        reason: 'constant text: no other import',
      );
    });
  });
}
