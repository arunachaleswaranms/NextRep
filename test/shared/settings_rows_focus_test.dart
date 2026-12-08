import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nextrep/app/theme/winter_theme.dart';
import 'package:nextrep/app/theme/winter_tokens.dart';
import 'package:nextrep/shared/widgets/settings_rows.dart';
import 'package:nextrep/shared/widgets/winter_focus_ring.dart';

/// Phase 13D (PHASE_13C.md § 24 item 14, § 25; spec § 10 X2, X7): the
/// settings rows ring on keyboard focus **without moving anything**. 13B's
/// rows drew the ring as the tile's `shape`, which a `ListTile` lays out as
/// padding: the focused row grew by 4 dp and pushed the rows below it. The
/// ring is now painted over the row ([WinterRingOverlay]).
///
/// Each case lays out three rows, focuses the middle one with a keyboard
/// in use, and compares every row's rectangle and every text's position
/// before and after. The ring's pixels and contrast are measured on
/// rendered pixels in `test/app/control_contrast_test.dart`; that the ring
/// shows at all is asserted here too (it paints a `DecoratedBox` border).

final _theme = buildWinterTheme();

Widget _host(List<Widget> rows) => MaterialApp(
  theme: _theme,
  home: Scaffold(
    body: SafeArea(
      child: SingleChildScrollView(
        child: SizedBox(
          width: 360,
          child: Column(mainAxisSize: MainAxisSize.min, children: rows),
        ),
      ),
    ),
  ),
);

List<Rect> _rects(Finder finder) => [
  for (final e in finder.evaluate())
    if (e.renderObject case final RenderBox box when box.hasSize)
      box.localToGlobal(Offset.zero) & box.size,
];

List<Rect> _texts() => _rects(find.byType(RichText));

/// The focus node of the first focusable control under [row].
FocusNode _nodeIn(WidgetTester tester, Finder row) {
  final focus = find
      .descendant(of: row, matching: find.byType(Focus), matchRoot: true)
      .first;
  FocusNode? node;
  tester
      .element(focus)
      .visitChildElements(
        (e) => node ??= (e.widget as InheritedNotifier<FocusNode>).notifier,
      );
  return node!;
}

/// Whether a ring border (textPrimary, 2 dp) is painted under [row].
bool _ringShown(WidgetTester tester, Finder row) => find
    .descendant(
      of: row,
      matching: find.byWidgetPredicate(
        (w) =>
            w is DecoratedBox &&
            w.decoration is BoxDecoration &&
            (w.decoration as BoxDecoration).border is Border &&
            ((w.decoration as BoxDecoration).border! as Border).top.width ==
                WinterSizes.focusRing,
      ),
    )
    .evaluate()
    .isNotEmpty;

void main() {
  setUp(() {
    FocusManager.instance.highlightStrategy =
        FocusHighlightStrategy.alwaysTraditional;
  });
  tearDown(() {
    FocusManager.instance.highlightStrategy = FocusHighlightStrategy.automatic;
  });

  final cases = <String, (Type, List<Widget> Function())>{
    'SettingsRow': (
      SettingsRow,
      () => [
        for (final t in ['A', 'B', 'C'])
          SettingsRow(title: 'Row $t', status: 'On', onTap: () {}),
      ],
    ),
    'SettingsNavRow': (
      SettingsNavRow,
      () => [
        for (final t in ['A', 'B', 'C'])
          SettingsNavRow(
            title: 'Row $t',
            description:
                'A description that is long enough to wrap twice '
                'at 360 dp in the test font.',
            status: 'Status',
            onTap: () {},
          ),
      ],
    ),
    'SettingsSwitchRow': (
      SettingsSwitchRow,
      () => [
        for (final t in ['A', 'B', 'C'])
          SettingsSwitchRow(
            title: 'Row $t',
            description: 'Description',
            value: t == 'B',
            onChanged: (_) {},
          ),
      ],
    ),
    'SettingsRadioRow': (
      SettingsRadioRow<int>,
      () => [
        RadioGroup<int>(
          groupValue: 1,
          onChanged: (_) {},
          child: const Column(
            children: [
              SettingsRadioRow<int>(value: 0, title: 'Row A'),
              SettingsRadioRow<int>(
                value: 1,
                title: 'Row B',
                description: 'Up to 4 nudges a day',
              ),
              SettingsRadioRow<int>(value: 2, title: 'Row C'),
            ],
          ),
        ),
      ],
    ),
  };

  for (final MapEntry(key: name, value: (type, build)) in cases.entries) {
    for (final scale in [1.0, 2.0]) {
      testWidgets('$name at ${scale}x: keyboard focus rings the row and '
          'moves nothing', (tester) async {
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await tester.pumpWidget(_host(build()));
        final rows = find.byType(type);
        expect(rows, findsNWidgets(3));
        final idleRows = _rects(rows);
        final idleTexts = _texts();
        final middle = rows.at(1);
        expect(_ringShown(tester, middle), isFalse);

        _nodeIn(tester, middle).requestFocus();
        await tester.pumpAndSettle();
        expect(
          FocusManager.instance.highlightMode,
          FocusHighlightMode.traditional,
        );
        expect(_ringShown(tester, middle), isTrue, reason: 'ring painted');
        expect(_rects(rows), idleRows, reason: 'focus resized a row');
        expect(_texts(), idleTexts, reason: 'focus moved text');
        for (final r in idleRows) {
          expect(r.height, greaterThanOrEqualTo(WinterSizes.minTarget));
        }

        // And back: unfocused, the ring is gone and nothing moved.
        FocusManager.instance.primaryFocus?.unfocus();
        await tester.pumpAndSettle();
        expect(_ringShown(tester, middle), isFalse);
        expect(_rects(rows), idleRows);
      });
    }
  }

  testWidgets('a disabled row takes no focus and draws no ring', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(const [
        SettingsNavRow(title: 'Disabled', onTap: null),
        SettingsSwitchRow(title: 'Off', value: false, onChanged: null),
      ]),
    );
    final before = _rects(find.byType(ListTile));
    // Tab through the page: nothing in it can take focus.
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pumpAndSettle();
    expect(_ringShown(tester, find.byType(SettingsNavRow)), isFalse);
    expect(_ringShown(tester, find.byType(SettingsSwitchRow)), isFalse);
    expect(_rects(find.byType(ListTile)), before);
  });

  testWidgets('before the fix: a ring laid out as a ListTile shape grows '
      'the focused row (the defect this phase removes)', (tester) async {
    // The 13B construction, rebuilt here to prove the check above would
    // have caught it.
    Widget old(String t) => WinterFocusRing(
      builder: (context, focusNode, ring) => ListTile(
        focusNode: focusNode,
        shape: ring == null ? null : Border.fromBorderSide(ring),
        onTap: () {},
        minTileHeight: WinterSizes.minTarget,
        title: Text(t),
      ),
    );
    await tester.pumpWidget(_host([old('A'), old('B'), old('C')]));
    final tiles = find.byType(ListTile);
    final idle = _rects(tiles);
    _nodeIn(tester, tiles.at(1)).requestFocus();
    await tester.pumpAndSettle();
    final focused = _rects(tiles);
    expect(focused[1].height, greaterThan(idle[1].height));
    expect(focused[2].top, greaterThan(idle[2].top));
  });
}
