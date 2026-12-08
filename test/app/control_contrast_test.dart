import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nextrep/app/theme/winter_text.dart';
import 'package:nextrep/app/theme/winter_theme.dart';
import 'package:nextrep/app/theme/winter_tokens.dart';
import 'package:nextrep/shared/widgets/choice_card.dart';
import 'package:nextrep/shared/widgets/contextual_help.dart';
import 'package:nextrep/shared/widgets/settings_rows.dart';
import 'package:nextrep/shared/widgets/winter_card.dart';
import 'package:nextrep/shared/widgets/winter_progress_bar.dart';

import '../support/a11y.dart';

/// Phase 13B, F2 (spec § 10 X2): every non-text indicator needed to tell
/// what a control is, what state it is in, or where keyboard focus is, is
/// at least 3:1 against what is next to it, in the standard and the
/// high-contrast palette.
///
/// Measured on rendered pixels, not token values: each control is drawn by
/// the real theme on the surfaces controls sit on (a sheet or dialog's
/// surface, a glass card composited over the brightest sky behind it, and
/// the raised surface), captured at 3× and searched for the indicator's
/// colour, so blending and Material's own defaults are what is measured.
///
/// Decorative borders (a glass card's hairline) are not indicators and are
/// not raised in the standard palette; the high-contrast palette raises
/// them (`design_system_theme_test.dart`). Known gaps are pinned at the end,
/// with the phase that closes them (docs/PHASE_13B.md § 18).

const _minimum = 3.0;

final _palettes = <String, WinterColors>{
  'standard': WinterColors.night,
  'high contrast': WinterColors.highContrast,
};

/// What controls sit on, composited as drawn.
Map<String, Color> _surfaces(WinterColors c) => {
  'surface': c.surface,
  // The sky is brightest at the horizon; a card there is the lightest glass.
  'glass card': Color.alphaBlend(c.glass, c.skyHorizon),
  'raised surface': c.surfaceElevated,
};

/// The rendered pixels of the boundary at [finder], at 3×, counted by
/// colour (RGB).
Future<Map<int, int>> _pixels(WidgetTester tester, Finder finder) async {
  final boundary = tester.renderObject<RenderRepaintBoundary>(finder);
  final image = (await tester.runAsync(() => boundary.toImage(pixelRatio: 3)))!;
  final data = (await tester.runAsync(
    () => image.toByteData(format: ui.ImageByteFormat.rawRgba),
  ))!;
  image.dispose();
  final counts = <int, int>{};
  for (var i = 0; i < data.lengthInBytes; i += 4) {
    final rgb =
        data.getUint8(i) << 16 |
        data.getUint8(i + 1) << 8 |
        data.getUint8(i + 2);
    counts[rgb] = (counts[rgb] ?? 0) + 1;
  }
  return counts;
}

int _rgb(Color c) => c.toARGB32() & 0xFFFFFF;

String _hex(Color c) =>
    '#${_rgb(c).toRadixString(16).padLeft(6, '0').toUpperCase()}';

/// Pixels of [color], within 3 per channel: blending rounds, and Material's
/// own focus tint (12 % white) over a list tile's ring shifts it by 2.
int _count(Map<int, int> pixels, Color color) {
  final r = (color.r * 255).round(), g = (color.g * 255).round();
  final b = (color.b * 255).round();
  var n = 0;
  for (final MapEntry(key: rgb, value: count) in pixels.entries) {
    if (((rgb >> 16) - r).abs() <= 3 &&
        ((rgb >> 8 & 0xFF) - g).abs() <= 3 &&
        ((rgb & 0xFF) - b).abs() <= 3) {
      n += count;
    }
  }
  return n;
}

/// [indicator] is drawn (at least [pixels] pixels at 3×) and is 3:1 or
/// more against each colour in [against].
void _expectIndicator(
  Map<int, int> rendered,
  String what,
  Color indicator,
  Map<String, Color> against, {
  int pixels = 40,
}) {
  expect(
    _count(rendered, indicator),
    greaterThanOrEqualTo(pixels),
    reason: '$what: ${_hex(indicator)} is drawn',
  );
  for (final MapEntry(key: name, value: other) in against.entries) {
    expect(
      contrastRatio(indicator, other),
      greaterThanOrEqualTo(_minimum),
      reason:
          '$what ${_hex(indicator)} on $name ${_hex(other)}: '
          '${contrastRatio(indicator, other).toStringAsFixed(2)}:1',
    );
  }
}

/// Draws [control] in the [palette]'s theme on [surface] and returns its
/// pixels. [focus] focuses the first focusable node with a keyboard in use.
Future<Map<int, int>> _render(
  WidgetTester tester,
  WinterColors palette,
  Color surface,
  Widget control, {
  bool focus = false,
  double width = 360,
}) async {
  final key = GlobalKey();
  await tester.pumpWidget(
    MaterialApp(
      theme: buildWinterTheme(palette),
      home: Scaffold(
        body: Align(
          alignment: Alignment.topLeft,
          child: RepaintBoundary(
            key: key,
            child: Material(
              color: surface,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: SizedBox(
                  width: width,
                  child: Center(child: control),
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
  if (focus) {
    // A hardware keyboard: Tab moves focus and shows it.
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
  }
  await tester.pumpAndSettle();
  return _pixels(tester, find.byKey(key));
}

void main() {
  for (final MapEntry(key: paletteName, value: c) in _palettes.entries) {
    group('$paletteName palette', () {
      for (final MapEntry(key: surfaceName, value: surface) in _surfaces(
        c,
      ).entries) {
        final on = {surfaceName: surface};

        group('on the $surfaceName', () {
          testWidgets('switch: the unselected track\'s edge and thumb; the '
              'selected track and thumb', (tester) async {
            var px = await _render(
              tester,
              c,
              surface,
              Switch(value: false, onChanged: (_) {}),
            );
            _expectIndicator(px, 'unselected track edge', c.controlOutline, on);
            _expectIndicator(px, 'unselected thumb', c.textSecondary, {
              ...on,
              'its track': c.surfaceElevated,
            });
            px = await _render(
              tester,
              c,
              surface,
              Switch(value: true, onChanged: (_) {}),
            );
            _expectIndicator(px, 'selected track', c.accent, on);
            _expectIndicator(px, 'selected thumb', c.background, {
              'its track': c.accent,
            });
          });

          testWidgets('checkbox and radio: unselected and selected', (
            tester,
          ) async {
            for (final selected in [false, true]) {
              final mark = selected ? c.accent : c.textSecondary;
              var px = await _render(
                tester,
                c,
                surface,
                Checkbox(value: selected, onChanged: (_) {}),
              );
              _expectIndicator(px, 'checkbox ($selected)', mark, on);
              if (selected) {
                _expectIndicator(px, 'check mark', c.background, {
                  'its box': c.accent,
                }, pixels: 10);
              }
              px = await _render(
                tester,
                c,
                surface,
                RadioGroup<int>(
                  groupValue: selected ? 0 : 1,
                  onChanged: (_) {},
                  child: const Radio<int>(value: 0),
                ),
              );
              _expectIndicator(px, 'radio ($selected)', mark, on, pixels: 20);
            }
          });

          testWidgets('text fields: the underline, the outline, and the '
              'focused edge', (tester) async {
            var px = await _render(tester, c, surface, const TextField());
            _expectIndicator(px, 'underline', c.controlOutline, on);
            px = await _render(
              tester,
              c,
              surface,
              const TextField(
                decoration: InputDecoration(border: OutlineInputBorder()),
              ),
            );
            _expectIndicator(px, 'outline', c.controlOutline, on);
            px = await _render(
              tester,
              c,
              surface,
              const TextField(
                autofocus: true,
                decoration: InputDecoration(border: OutlineInputBorder()),
              ),
            );
            _expectIndicator(px, 'focused outline', c.accent, on);
          });

          testWidgets('choice chip: the unselected edge; the selected fill '
              'and check', (tester) async {
            late Color edge;
            var px = await _render(
              tester,
              c,
              surface,
              Builder(
                builder: (context) {
                  edge = Theme.of(context).colorScheme.outlineVariant;
                  return ChoiceChip(
                    label: const Text(''),
                    selected: false,
                    onSelected: (_) {},
                  );
                },
              ),
            );
            _expectIndicator(px, 'unselected chip edge', edge, on);
            px = await _render(
              tester,
              c,
              surface,
              ChoiceChip(
                label: const Text(''),
                selected: true,
                onSelected: (_) {},
              ),
            );
            _expectIndicator(px, 'selected chip', c.accentSecondary, on);
            _expectIndicator(px, 'chip check', c.background, {
              'the chip': c.accentSecondary,
            }, pixels: 10);
          });

          testWidgets('segmented button: its edge and the selected segment', (
            tester,
          ) async {
            final px = await _render(
              tester,
              c,
              surface,
              SegmentedButton<int>(
                showSelectedIcon: false,
                segments: const [
                  ButtonSegment(value: 0, label: Text('Path')),
                  ButtonSegment(value: 1, label: Text('Calendar')),
                ],
                selected: const {0},
                onSelectionChanged: (_) {},
              ),
            );
            _expectIndicator(px, 'segmented edge', c.controlOutline, on);
            _expectIndicator(px, 'selected segment', c.accentSecondary, on);
          });

          testWidgets('progress bar: the fill on its track; choice card: the '
              'selection mark', (tester) async {
            var px = await _render(
              tester,
              c,
              surface,
              const WinterProgressBar(value: 0.5, semanticsLabel: 'Water'),
            );
            _expectIndicator(px, 'progress fill', c.accentSecondary, {
              'its track': c.surfaceElevated,
            });
            for (final selected in [false, true]) {
              px = await _render(
                tester,
                c,
                surface,
                ChoiceCard(title: '', selected: selected, onTap: () {}),
              );
              final glass = Color.alphaBlend(c.glass, surface);
              _expectIndicator(
                px,
                'choice mark ($selected)',
                selected ? c.accentSecondary : c.textSecondary,
                {'the card': glass},
                pixels: 20,
              );
            }
          });

          group('keyboard focus', () {
            final controls = <String, Widget Function()>{
              'filled button': () =>
                  FilledButton(onPressed: () {}, child: const Text('Go')),
              'compact and destructive buttons': () => Builder(
                builder: (context) => FilledButton(
                  style: context.buttons.destructiveCompact,
                  onPressed: () {},
                  child: const Text('Go'),
                ),
              ),
              'outlined button': () =>
                  OutlinedButton(onPressed: () {}, child: const Text('Go')),
              'text button': () =>
                  TextButton(onPressed: () {}, child: const Text('Go')),
              'icon button (and the help button)': () =>
                  const ContextualHelpButton(
                    topic: HelpTopic(topic: 'Snow', points: ['A point.']),
                  ),
              'choice chip': () => ChoiceChip(
                label: const Text('A'),
                selected: false,
                onSelected: (_) {},
              ),
              'switch': () => Switch(value: false, onChanged: (_) {}),
              'segmented button': () => SegmentedButton<int>(
                segments: const [
                  ButtonSegment(value: 0, label: Text('A')),
                  ButtonSegment(value: 1, label: Text('B')),
                ],
                selected: const {1},
                onSelectionChanged: (_) {},
              ),
              'tappable card': () =>
                  WinterCard(onTap: () {}, child: const SizedBox(height: 40)),
              'settings row': () => SettingsNavRow(title: 'Row', onTap: () {}),
              'settings switch row': () => SettingsSwitchRow(
                title: 'Row',
                value: false,
                onChanged: (_) {},
              ),
              // Phase 13D: the radio rows of Hydration Coach and Sound.
              'settings radio row': () => RadioGroup<int>(
                groupValue: 0,
                onChanged: (_) {},
                child: const SettingsRadioRow<int>(value: 1, title: 'Row'),
              ),
            };
            for (final MapEntry(key: name, value: build) in controls.entries) {
              testWidgets('$name: the focus ring', (tester) async {
                final idle = await _render(tester, c, surface, build());
                final focused = await _render(
                  tester,
                  c,
                  surface,
                  build(),
                  focus: true,
                );
                expect(
                  FocusManager.instance.highlightMode,
                  FocusHighlightMode.traditional,
                );
                // The ring's pixels: what focus adds in the ring colour.
                final ring =
                    _count(focused, c.textPrimary) -
                    _count(idle, c.textPrimary);
                expect(
                  ring,
                  greaterThanOrEqualTo(300),
                  reason: '$name: a ring is drawn',
                );
                final glass = Color.alphaBlend(c.glass, surface);
                _expectIndicator(focused, '$name ring', c.textPrimary, {
                  ...on,
                  'a card': glass,
                });
              });
            }

            testWidgets('touch never shows the ring', (tester) async {
              final focus = FocusNode();
              addTearDown(focus.dispose);
              Widget button() => FilledButton(
                focusNode: focus,
                onPressed: () {},
                child: const Text(''),
              );
              final idle = await _render(tester, c, surface, button());
              // A touch, then focus moved there by code (not a keyboard).
              await tester.tap(find.byType(FilledButton));
              focus.requestFocus();
              await tester.pumpAndSettle();
              expect(
                FocusManager.instance.highlightMode,
                FocusHighlightMode.touch,
              );
              expect(focus.hasPrimaryFocus, isTrue);
              final touched = await _pixels(
                tester,
                find.byType(RepaintBoundary).first,
              );
              expect(
                _count(touched, c.textPrimary),
                _count(idle, c.textPrimary),
              );
            });
          });
        });
      }

      testWidgets('time picker: the selected hour, AM/PM and dial hand; the '
          'AM/PM edge', (tester) async {
        final px = await _render(
          tester,
          c,
          c.surface,
          const MediaQuery(
            data: MediaQueryData(size: Size(400, 800)),
            child: SizedBox(
              width: 330,
              height: 560,
              child: TimePickerDialog(
                initialTime: TimeOfDay(hour: 9, minute: 30),
              ),
            ),
          ),
          width: 360,
        );
        final dialog = {'the dialog': c.surface};
        _expectIndicator(px, 'selected hour', c.accent, dialog);
        _expectIndicator(px, 'selected AM/PM', c.accentSecondary, dialog);
        _expectIndicator(px, 'AM/PM edge', c.controlOutline, dialog);
        _expectIndicator(px, 'dial hand', c.accent, {
          'the dial': c.surfaceElevated,
        });
      });

      testWidgets('navigation bar: the selected pill and icons', (
        tester,
      ) async {
        final px = await _render(
          tester,
          c,
          c.skyTop,
          NavigationBar(
            selectedIndex: 0,
            destinations: const [
              NavigationDestination(icon: Icon(Icons.today), label: ''),
              NavigationDestination(icon: Icon(Icons.route), label: ''),
            ],
          ),
        );
        final pill = Color.alphaBlend(
          c.accentSecondary.withValues(alpha: WinterOpacity.selectedIndicator),
          c.skyTop,
        );
        final bar = {'the bar': c.skyTop};
        _expectIndicator(px, 'selected pill', pill, bar);
        _expectIndicator(px, 'selected icon', c.accentSecondary, {
          'the pill': pill,
        }, pixels: 20);
        _expectIndicator(px, 'unselected icon', c.textSecondary, bar);
      });

      // Known gaps (docs/PHASE_13B.md § 18): measured, not passed. Each
      // fails here once fixed, so the record can't go stale.
      testWidgets('known gap: a Material list tile shows keyboard focus only '
          'as a tint, below 3:1 (13D moves the settings screens to the '
          'settings rows, which ring)', (tester) async {
        final idle = await _render(
          tester,
          c,
          c.surface,
          ListTile(onTap: () {}, title: const Text('')),
        );
        final focused = await _render(
          tester,
          c,
          c.surface,
          ListTile(onTap: () {}, title: const Text('')),
          focus: true,
        );
        expect(_count(focused, c.textPrimary), _count(idle, c.textPrimary));
        final tint = Color.alphaBlend(
          Theme.of(tester.element(find.byType(ListTile))).focusColor,
          c.surface,
        );
        expect(_count(focused, tint), greaterThan(1000));
        expect(contrastRatio(tint, c.surface), lessThan(_minimum));
      });
    });
  }
}
