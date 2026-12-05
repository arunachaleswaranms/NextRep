import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nextrep/app/theme/winter_text.dart';
import 'package:nextrep/app/theme/winter_theme.dart';
import 'package:nextrep/app/theme/winter_tokens.dart';

import '../support/a11y.dart';

/// Phase 13B (spec § 4.1, § 4.2, DS1, DS2, DS9): the scheme's on-roles,
/// the component themes, the type ramp and the high-contrast palette.

void main() {
  final theme = buildWinterTheme();
  final scheme = theme.colorScheme;
  final colors = theme.extension<WinterColors>()!;

  group('DS1: every ColorScheme on-pair the app uses is at least 4.5:1', () {
    for (final (name, palette) in [
      ('default', WinterColors.night),
      ('high contrast', WinterColors.highContrast),
    ]) {
      final s = buildWinterTheme(palette).colorScheme;
      final pairs = <String, (Color, Color)>{
        'onPrimary / primary': (s.onPrimary, s.primary),
        'onError / error': (s.onError, s.error),
        'onPrimaryContainer / primaryContainer': (
          s.onPrimaryContainer,
          s.primaryContainer,
        ),
        'onSecondary / secondary': (s.onSecondary, s.secondary),
        'onSecondaryContainer / secondaryContainer': (
          s.onSecondaryContainer,
          s.secondaryContainer,
        ),
        'onTertiaryContainer / tertiaryContainer': (
          s.onTertiaryContainer,
          s.tertiaryContainer,
        ),
        'onErrorContainer / errorContainer': (
          s.onErrorContainer,
          s.errorContainer,
        ),
        'onSurface / surface': (s.onSurface, s.surface),
        'onSurfaceVariant / surface': (s.onSurfaceVariant, s.surface),
        'onSurface / surfaceContainerHighest': (
          s.onSurface,
          s.surfaceContainerHighest,
        ),
        'onSurfaceVariant / surfaceContainerHighest': (
          s.onSurfaceVariant,
          s.surfaceContainerHighest,
        ),
      };
      for (final MapEntry(key: pair, value: (fg, bg)) in pairs.entries) {
        test('$name: $pair', () {
          expect(contrastRatio(fg, bg), greaterThanOrEqualTo(4.5));
        });
      }
    }

    test('the measured values of the corrected pairs (spec § 4.1)', () {
      // Before 13B: textPrimary on accent 2.61:1, on danger 2.71:1.
      expect(
        contrastRatio(colors.textPrimary, colors.accent),
        closeTo(2.61, 0.01),
      );
      expect(
        contrastRatio(colors.textPrimary, colors.danger),
        closeTo(2.71, 0.01),
      );
      expect(scheme.onPrimary, colors.background);
      expect(scheme.onError, colors.background);
      expect(scheme.onPrimaryContainer, colors.background);
      expect(
        contrastRatio(scheme.onPrimary, scheme.primary),
        closeTo(6.95, 0.01),
      );
      expect(contrastRatio(scheme.onError, scheme.error), closeTo(6.68, 0.01));
    });

    test('no on-role is textPrimary on accent or danger (spec § 10 X2)', () {
      expect(scheme.onPrimary, isNot(colors.textPrimary));
      expect(scheme.onError, isNot(colors.textPrimary));
      expect(scheme.onPrimaryContainer, isNot(colors.textPrimary));
    });
  });

  group('high contrast (spec § 4.1, X9)', () {
    const night = WinterColors.night;
    final high = WinterColors.highContrast;

    test('glass surfaces are opaque and borders are at least 3:1', () {
      expect(high.glass, night.surface);
      expect(high.glass.a, 1.0);
      for (final border in [high.glassBorder, high.outline]) {
        expect(contrastRatio(border, high.surface), greaterThanOrEqualTo(3));
        expect(contrastRatio(border, high.background), greaterThanOrEqualTo(3));
      }
    });

    test('changes only the glass, its border and the outline', () {
      expect(
        high.copyWith(
          glass: night.glass,
          glassBorder: night.glassBorder,
          outline: night.outline,
        ),
        isA<WinterColors>(),
      );
      expect(high.textPrimary, night.textPrimary);
      expect(high.textSecondary, night.textSecondary);
      expect(high.accent, night.accent);
      expect(high.surface, night.surface);
      expect(high.background, night.background);
      expect(high.danger, night.danger);
    });

    test('the default palette keeps its translucent glass and hairline', () {
      // High contrast must not leak into the default look.
      expect(night.glass, const Color(0xB3101A30));
      expect(night.glassBorder, const Color(0x3DA9C7FF));
      expect(night.outline, const Color(0xFF26355A));
      expect(colors, same(WinterColors.night));
    });
  });

  group('F2: control outlines and keyboard focus (spec § 10 X2)', () {
    // Rendered measurements are in control_contrast_test.dart; these pin
    // the tokens and the theme wiring.
    for (final MapEntry(key: name, value: palette) in {
      'standard': WinterColors.night,
      'high contrast': WinterColors.highContrast,
    }.entries) {
      test('$name: the control outline is at least 3:1 on everything a '
          'control sits on, and Material gets it as the scheme outline', () {
        final edge = palette.controlOutline;
        for (final under in [
          palette.background,
          palette.surface,
          palette.surfaceElevated,
          Color.alphaBlend(palette.glass, palette.skyHorizon),
        ]) {
          expect(contrastRatio(edge, under), greaterThanOrEqualTo(3));
        }
        expect(buildWinterTheme(palette).colorScheme.outline, edge);
      });
    }

    test('the decorative hairline is unchanged in the standard palette', () {
      expect(colors.outline, const Color(0xFF26355A));
      expect(colors.controlOutline, const Color(0xFF63769E));
      expect(WinterColors.highContrast.controlOutline, colors.controlOutline);
    });

    test('the focus ring is 13.8:1 or more on every surface', () {
      for (final palette in [WinterColors.night, WinterColors.highContrast]) {
        final ring = WinterFocus.ring(palette);
        expect(ring.width, WinterSizes.focusRing);
        for (final under in [
          palette.background,
          palette.surface,
          palette.surfaceElevated,
          Color.alphaBlend(palette.glass, palette.skyHorizon),
        ]) {
          expect(contrastRatio(ring.color, under), greaterThanOrEqualTo(13.8));
        }
        expect(
          WinterFocus.outerRing(palette).strokeAlign,
          BorderSide.strokeAlignOutside,
        );
      }
    });

    test('the standard and high-contrast themes animate into each other '
        '(no theme property resolves to a null edge)', () {
      final standard = buildWinterTheme();
      final high = buildWinterTheme(WinterColors.highContrast);
      for (final t in [0.0, 0.25, 0.5, 1.0]) {
        expect(() => ThemeData.lerp(standard, high, t), returnsNormally);
        expect(() => ThemeData.lerp(high, standard, t), returnsNormally);
      }
      // Every state of the chip edge resolves.
      final side = theme.chipTheme.side! as WidgetStateBorderSide;
      for (final states in [
        <WidgetState>{},
        {WidgetState.selected},
        {WidgetState.disabled},
        {WidgetState.focused},
      ]) {
        expect(side.resolve(states), isNotNull);
      }
    });
  });

  group('DS2 and DS9: component themes', () {
    test('the seven component themes are set', () {
      expect(theme.textButtonTheme.style, isNotNull);
      expect(theme.outlinedButtonTheme.style, isNotNull);
      expect(theme.bottomSheetTheme.backgroundColor, colors.surface);
      expect(theme.bottomSheetTheme.showDragHandle, isTrue);
      expect(theme.dialogTheme.backgroundColor, colors.surface);
      expect(theme.chipTheme.selectedColor, colors.accentSecondary);
      expect(theme.timePickerTheme.backgroundColor, colors.surface);
      expect(theme.inputDecorationTheme.hintStyle?.color, colors.textSecondary);
    });

    test('text and outlined buttons are at least 48 dp from the theme', () {
      for (final style in [
        theme.textButtonTheme.style!,
        theme.outlinedButtonTheme.style!,
      ]) {
        expect(style.minimumSize!.resolve({}), const Size(48, 48));
      }
      expect(
        theme.filledButtonTheme.style!.minimumSize!.resolve({}),
        const Size.fromHeight(56),
      );
    });

    test('the theme\'s extra button styles: 48 dp compact and destructive '
        'variants, with readable dark text on danger', () {
      final buttons = theme.extension<WinterButtonStyles>()!;
      expect(buttons.compact.minimumSize!.resolve({}), const Size(48, 48));
      expect(
        buttons.destructiveCompact.minimumSize!.resolve({}),
        const Size(48, 48),
      );
      expect(
        buttons.destructive.minimumSize!.resolve({}),
        const Size.fromHeight(56),
      );
      for (final style in [buttons.destructive, buttons.destructiveCompact]) {
        final bg = style.backgroundColor!.resolve({})!;
        final fg = style.foregroundColor!.resolve({})!;
        expect(bg, colors.danger);
        expect(contrastRatio(fg, bg), greaterThanOrEqualTo(4.5));
      }
    });

    test('the time picker\'s selected text is at least 4.5:1 (DS9)', () {
      final picker = theme.timePickerTheme;
      const selected = {WidgetState.selected};
      Color resolve(Color c, Set<WidgetState> states) =>
          c is WidgetStateColor ? c.resolve(states) : c;
      for (final (fg, bg) in [
        (picker.hourMinuteTextColor!, picker.hourMinuteColor!),
        (picker.dayPeriodTextColor!, picker.dayPeriodColor!),
      ]) {
        expect(
          contrastRatio(resolve(fg, selected), resolve(bg, selected)),
          greaterThanOrEqualTo(4.5),
        );
        // Unselected numbers on the picker's own surface.
        final unselectedBg = resolve(bg, {});
        expect(
          contrastRatio(
            resolve(fg, {}),
            unselectedBg.a == 0 ? colors.surface : unselectedBg,
          ),
          greaterThanOrEqualTo(4.5),
        );
      }
      expect(
        contrastRatio(
          resolve(picker.dialTextColor!, selected),
          picker.dialHandColor!,
        ),
        greaterThanOrEqualTo(4.5),
      );
      expect(
        contrastRatio(
          resolve(picker.dialTextColor!, {}),
          picker.dialBackgroundColor!,
        ),
        greaterThanOrEqualTo(4.5),
      );
    });

    testWidgets('a rendered 24-hour time picker passes the text-contrast '
        'guideline', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(
        MaterialApp(
          theme: theme,
          home: Builder(
            builder: (context) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(alwaysUse24HourFormat: true),
              child: Scaffold(
                body: Center(
                  child: TextButton(
                    onPressed: () => showTimePicker(
                      context: context,
                      initialTime: const TimeOfDay(hour: 21, minute: 30),
                    ),
                    child: const Text('Pick'),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Pick'));
      await tester.pumpAndSettle();
      expect(find.byType(Dialog), findsOneWidget);
      await expectLater(tester, meetsGuideline(textContrastGuideline));
      handle.dispose();
    });

    testWidgets('a selected and an unselected chip pass the text-contrast '
        'guideline', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(
        MaterialApp(
          theme: theme,
          home: Scaffold(
            body: Center(
              child: Wrap(
                spacing: 8,
                children: [
                  ChoiceChip(
                    label: const Text('Selected'),
                    selected: true,
                    onSelected: (_) {},
                  ),
                  ChoiceChip(
                    label: const Text('Other'),
                    selected: false,
                    onSelected: (_) {},
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      await expectLater(tester, meetsGuideline(textContrastGuideline));
      handle.dispose();
    });
  });

  group('WinterText (spec § 4.2)', () {
    final styles = theme.extension<WinterText>()!;
    // What a widget reads through Theme.of: the stored text theme with the
    // English geometry (sizes, line heights) merged in. The stored one
    // alone has no sizes, so comparing with it proves nothing.
    final text = ThemeData.localize(
      theme,
      theme.typography.englishLike,
    ).textTheme;

    test('each style is sized like the role a widget reads', () {
      for (final (style, role) in [
        (styles.kicker, text.labelLarge!),
        (styles.sectionLabel, text.labelLarge!),
        (styles.capsLabel, text.labelSmall!),
        (styles.statValue, text.titleMedium!),
        (styles.bodySecondary, text.bodySmall!),
        (styles.celebrationHeading, text.titleLarge!),
      ]) {
        expect(style.fontSize, isNotNull);
        expect(style.fontSize, role.fontSize);
        expect(style.height, role.height);
        expect(style.textBaseline, role.textBaseline);
      }
      // The Material 3 English sizes.
      expect(styles.statValue.fontSize, 16);
      expect(styles.capsLabel.fontSize, 11);
      expect(styles.celebrationHeading.fontSize, 22);
    });

    testWidgets('a dialog title and message keep their Material sizes', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: theme,
          home: const AlertDialog(
            title: Text('Title'),
            content: Text('Message'),
          ),
        ),
      );
      final context = tester.element(find.text('Title'));
      final local = Theme.of(context).textTheme;
      TextStyle styleOf(String text) => tester
          .widget<RichText>(
            find.descendant(
              of: find.text(text),
              matching: find.byType(RichText),
            ),
          )
          .text
          .style!;
      expect(styleOf('Title').fontSize, local.headlineSmall!.fontSize);
      expect(styleOf('Title').fontSize, 24);
      expect(styleOf('Message').fontSize, local.bodyMedium!.fontSize);
      expect(styleOf('Message').fontSize, 14);
      expect(styleOf('Message').height, local.bodyMedium!.height);
    });

    test('each style is its Material role plus a fixed change', () {
      expect(styles.kicker.fontSize, text.labelLarge!.fontSize);
      expect(styles.kicker.letterSpacing, 3);
      expect(styles.kicker.color, colors.accentSecondary);
      expect(styles.sectionLabel.fontSize, text.labelLarge!.fontSize);
      expect(styles.sectionLabel.letterSpacing, 2);
      expect(styles.capsLabel.fontSize, text.labelSmall!.fontSize);
      expect(styles.capsLabel.fontWeight, FontWeight.w800);
      expect(styles.capsLabel.letterSpacing, 1.2);
      expect(styles.statValue.fontSize, text.titleMedium!.fontSize);
      expect(styles.statValue.fontWeight, FontWeight.w800);
      expect(styles.bodySecondary.fontSize, text.bodySmall!.fontSize);
      expect(styles.bodySecondary.color, colors.textSecondary);
      expect(styles.celebrationHeading.fontSize, text.titleLarge!.fontSize);
      expect(styles.celebrationHeading.fontWeight, FontWeight.w900);
      expect(styles.celebrationHeading.letterSpacing, 3);
    });

    test('coloured styles are readable on the background and surface', () {
      for (final style in [
        styles.kicker,
        styles.sectionLabel,
        styles.statValue,
        styles.bodySecondary,
      ]) {
        expect(
          contrastRatio(style.color!, colors.surface),
          greaterThanOrEqualTo(4.5),
        );
        expect(
          contrastRatio(style.color!, colors.background),
          greaterThanOrEqualTo(4.5),
        );
      }
    });

    testWidgets('styles scale with the platform text size (never clamped)', (
      tester,
    ) async {
      late double one;
      late double two;
      for (final scale in [1.0, 2.0]) {
        await tester.pumpWidget(
          MaterialApp(
            theme: theme,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: TextScaler.linear(scale)),
              child: child!,
            ),
            home: Center(
              child: Builder(
                builder: (context) =>
                    Text('KICKER', style: context.winterText.kicker),
              ),
            ),
          ),
        );
        final height = tester.getSize(find.text('KICKER')).height;
        if (scale == 1) {
          one = height;
        } else {
          two = height;
        }
      }
      expect(two, greaterThan(one * 1.8));
    });
  });

  group('tokens (spec § 4.3)', () {
    test('the spacing scale is 2, 4, 8, 12, 16, 24, 32, 48', () {
      expect(
        [
          WinterSpacing.xxs,
          WinterSpacing.xs,
          WinterSpacing.sm,
          WinterSpacing.smd,
          WinterSpacing.md,
          WinterSpacing.lg,
          WinterSpacing.xl,
          WinterSpacing.xxl,
        ],
        [2, 4, 8, 12, 16, 24, 32, 48],
      );
      expect(WinterSpacing.gutterDense, 16);
      expect(WinterSpacing.gutterComfortable, 24);
    });

    test('layout constants and named radii, with the old names as aliases', () {
      expect(WinterLayout.contentMaxWidth, 600);
      expect(WinterLayout.largeTextScale, 1.3);
      expect(
        [
          WinterRadii.xs,
          WinterRadii.sm,
          WinterRadii.md,
          WinterRadii.lg,
          WinterRadii.xl,
          WinterRadii.sheet,
        ],
        [8, 12, 16, 20, 24, 28],
      );
      expect(WinterRadii.card, WinterRadii.lg);
      expect(WinterRadii.button, WinterRadii.md);
      expect(WinterRadii.pill, 999);
    });

    test('the opacity steps', () {
      expect(WinterOpacity.tintFill, 0.14);
      expect(WinterOpacity.tintSelected, 0.28);
      expect(WinterOpacity.accentBorder, 0.7);
      expect(WinterOpacity.scrim, 0.55);
    });

    testWidgets('isLargeText is true only above 1.3×', (tester) async {
      final seen = <double, bool>{};
      for (final scale in [1.0, 1.3, 1.31, 2.0]) {
        await tester.pumpWidget(
          MediaQuery(
            data: MediaQueryData(textScaler: TextScaler.linear(scale)),
            child: Builder(
              builder: (context) {
                seen[scale] = WinterLayout.isLargeText(context);
                return const SizedBox();
              },
            ),
          ),
        );
      }
      expect(seen, {1.0: false, 1.3: false, 1.31: true, 2.0: true});
    });
  });
}
