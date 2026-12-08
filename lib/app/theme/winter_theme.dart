import 'package:flutter/material.dart';

import 'winter_page_transitions.dart';
import 'winter_text.dart';
import 'winter_tokens.dart';

/// Builds the app's dark Winter Arc theme from the semantic tokens.
///
/// Pass [WinterColors.highContrast] for the theme used when the platform
/// asks for more contrast (the app wires it as `highContrastTheme` and
/// `highContrastDarkTheme`).
ThemeData buildWinterTheme([WinterColors? palette]) {
  final colors = palette ?? WinterColors.night;
  final scheme = ColorScheme.dark(
    primary: colors.accent,
    // Dark text on the bright accent and danger colours: 6.95:1 and 6.68:1.
    // The light text they had was 2.61:1 and 2.71:1 (below WCAG AA's 4.5:1),
    // patched button by button; the scheme now gives every Material
    // component (time pickers, check marks, chips) the readable pair
    // (Phase 13B, spec § 4.1, DS1).
    onPrimary: colors.background,
    primaryContainer: colors.accent,
    onPrimaryContainer: colors.background,
    secondary: colors.accentSecondary,
    onSecondary: colors.background,
    surface: colors.surface,
    onSurface: colors.textPrimary,
    onSurfaceVariant: colors.textSecondary,
    surfaceContainerHighest: colors.surfaceElevated,
    // The edge of a control (a switch's track, an outlined field, the
    // segmented button): 3:1 or more, unlike the decorative hairline
    // `colors.outline` the app's own widgets keep (Phase 13B, F2).
    outline: colors.controlOutline,
    error: colors.danger,
    onError: colors.background,
  );

  final base = ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    colorScheme: scheme,
    scaffoldBackgroundColor: colors.background,
  );

  final text = base.textTheme.apply(
    bodyColor: colors.textPrimary,
    displayColor: colors.textPrimary,
  );
  final textTheme = text.copyWith(
    displaySmall: text.displaySmall?.copyWith(
      fontWeight: FontWeight.w800,
      height: 1.1,
    ),
    headlineMedium: text.headlineMedium?.copyWith(
      fontWeight: FontWeight.w700,
      letterSpacing: -0.5,
    ),
    headlineSmall: text.headlineSmall?.copyWith(
      fontWeight: FontWeight.w700,
      letterSpacing: -0.3,
    ),
    titleLarge: text.titleLarge?.copyWith(fontWeight: FontWeight.w700),
    titleMedium: text.titleMedium?.copyWith(fontWeight: FontWeight.w600),
    bodyMedium: text.bodyMedium?.copyWith(color: colors.textSecondary),
    labelLarge: text.labelLarge?.copyWith(
      fontWeight: FontWeight.w700,
      letterSpacing: 0.4,
    ),
  );

  // ThemeData's text theme carries no sizes or line heights: Theme.of
  // merges in the script's geometry when a widget reads it. Styles stored
  // elsewhere in the theme (an extension, a component theme) are read
  // without that merge, so they are built from the same merge here. The
  // app is English-only, so the geometry is always English-like.
  final sized = base.typography.englishLike.merge(textTheme);

  const minTarget = Size(WinterSizes.minTarget, WinterSizes.minTarget);
  final buttonShape = RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(WinterRadii.button),
  );
  final sheetShape = RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(WinterRadii.sheet),
  );

  Color selectedOr(Color selected, Color other) => WidgetStateColor.resolveWith(
    (states) => states.contains(WidgetState.selected) ? selected : other,
  );

  // Keyboard focus (F2): a 2 dp ring just outside the control, 13.8:1 or
  // more on anything a control sits on. Material's own focus tint (about
  // 1.2–1.6:1 here) stays underneath it.
  bool focusShown(Set<WidgetState> states) =>
      states.contains(WidgetState.focused) && WinterFocus.showing;
  WidgetStateProperty<BorderSide?> focusSide([BorderSide? otherwise]) =>
      WidgetStateProperty.resolveWith(
        (states) =>
            focusShown(states) ? WinterFocus.outerRing(colors) : otherwise,
      );

  ButtonStyle danger(Size minimumSize) => FilledButton.styleFrom(
    backgroundColor: scheme.error,
    foregroundColor: scheme.onError,
    minimumSize: minimumSize,
  );

  return base.copyWith(
    textTheme: textTheme,
    // Each platform's default page transition, which steps aside when
    // the user asks for reduced motion (Phase 13C motion addendum).
    pageTransitionsTheme: PageTransitionsTheme(
      builders: WinterPageTransitionsBuilder.all,
    ),
    extensions: [
      colors,
      WinterText.from(sized, colors),
      WinterButtonStyles(
        compact: FilledButton.styleFrom(minimumSize: minTarget),
        destructive: danger(const Size.fromHeight(WinterSizes.primaryAction)),
        destructiveCompact: danger(minTarget),
      ),
    ],
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: colors.accent,
        // The scheme's on-primary: dark text on the bright accent, about
        // 6.95:1. The same pairing as the Minimum Day button (`background`
        // on `recovery`).
        foregroundColor: scheme.onPrimary,
        disabledBackgroundColor: colors.surfaceElevated,
        disabledForegroundColor: colors.textSecondary,
        minimumSize: const Size.fromHeight(WinterSizes.primaryAction),
        shape: buttonShape,
        // From the untouched Material label (letter spacing 0.1), as before.
        textStyle: text.labelLarge?.copyWith(
          fontSize: 16,
          fontWeight: FontWeight.w700,
        ),
      ).copyWith(side: focusSide()),
    ),
    // Text and outlined buttons are never shorter than a touch target
    // (DS2): 48 dp from the theme instead of a local override per button.
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: colors.textPrimary,
        minimumSize: minTarget,
        shape: buttonShape,
      ).copyWith(side: focusSide(BorderSide(color: colors.glassBorder))),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        minimumSize: minTarget,
        shape: buttonShape,
      ).copyWith(side: focusSide()),
    ),
    iconButtonTheme: IconButtonThemeData(style: ButtonStyle(side: focusSide())),
    // The ring goes round the whole segmented button while one of its
    // segments has keyboard focus (Flutter draws one edge for the group).
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: ButtonStyle(side: focusSide()),
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: colors.backgroundTop,
      foregroundColor: colors.textPrimary,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: colors.skyTop,
      surfaceTintColor: Colors.transparent,
      // The selected pill: 3.22:1 on the bar, the icon 3.96:1 on it. It
      // was 0.18 (1.41:1), too faint to mark the selected tab (F2).
      indicatorColor: colors.accentSecondary.withValues(
        alpha: WinterOpacity.selectedIndicator,
      ),
      iconTheme: WidgetStateProperty.resolveWith(
        (states) => IconThemeData(
          color: states.contains(WidgetState.selected)
              ? colors.accentSecondary
              : colors.textSecondary,
        ),
      ),
      labelTextStyle: WidgetStateProperty.resolveWith(
        (states) => textTheme.labelMedium?.copyWith(
          color: states.contains(WidgetState.selected)
              ? colors.textPrimary
              : colors.textSecondary,
          fontWeight: FontWeight.w600,
        ),
      ),
    ),
    // Every sheet: the drag handle, the opaque surface and the Material 3
    // top corners from the theme (each sheet also still asks for them).
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: colors.surface,
      showDragHandle: true,
      dragHandleColor: colors.textSecondary.withValues(alpha: 0.5),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(WinterRadii.sheet),
        ),
      ),
    ),
    // The Material 3 dialog, made explicit: surface, 28 dp corners, the
    // headline title and secondary body text.
    dialogTheme: DialogThemeData(
      backgroundColor: colors.surface,
      shape: sheetShape,
      titleTextStyle: sized.headlineSmall,
      contentTextStyle: sized.bodyMedium,
    ),
    // A selected chip: dark text and check on the cyan fill (12.4:1), the
    // Material 3 pairing made explicit.
    chipTheme: ChipThemeData(
      selectedColor: colors.accentSecondary,
      checkmarkColor: colors.background,
      // Keyboard focus rings the chip (F2); otherwise Material 3's own
      // choice-chip edge, spelled out: the theme's side must never resolve
      // to null, or animating between the standard and high-contrast themes
      // throws (ChipThemeData.lerp).
      side: WidgetStateBorderSide.resolveWith(
        (states) => focusShown(states)
            ? WinterFocus.outerRing(colors)
            : states.contains(WidgetState.selected)
            ? const BorderSide(color: Colors.transparent)
            : states.contains(WidgetState.disabled)
            ? BorderSide(color: scheme.onSurface.withValues(alpha: 0.12))
            : BorderSide(color: scheme.outlineVariant),
      ),
    ),
    // The four time pickers: every selected number is dark on a bright
    // fill (6.95:1 on the accent, 12.4:1 on cyan), never light on blue.
    timePickerTheme: TimePickerThemeData(
      backgroundColor: colors.surface,
      shape: sheetShape,
      hourMinuteColor: selectedOr(colors.accent, colors.surfaceElevated),
      hourMinuteTextColor: selectedOr(colors.background, colors.textPrimary),
      dialHandColor: colors.accent,
      dialBackgroundColor: colors.surfaceElevated,
      dialTextColor: selectedOr(colors.background, colors.textPrimary),
      dayPeriodColor: selectedOr(colors.accentSecondary, Colors.transparent),
      dayPeriodTextColor: selectedOr(colors.background, colors.textSecondary),
      entryModeIconColor: colors.textPrimary,
    ),
    // Text fields keep Material's look; hints, helpers and errors use the
    // readable secondary and danger colours explicitly.
    inputDecorationTheme: InputDecorationThemeData(
      hintStyle: TextStyle(color: colors.textSecondary),
      helperStyle: TextStyle(color: colors.textSecondary),
      errorStyle: TextStyle(color: colors.danger),
    ),
    // F2: every part that shows a switch's state is 3:1 or more. The
    // selected thumb is the dark on-primary (6.95:1 on the accent track; the
    // light thumb was 2.61:1), the unselected track's edge the control
    // outline (3.30:1 or more; it was 1.24–1.44:1), and keyboard focus turns
    // the edge into the focus ring.
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected)
            ? scheme.onPrimary
            : colors.textSecondary,
      ),
      trackColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected)
            ? colors.accent
            : colors.surfaceElevated,
      ),
      trackOutlineColor: WidgetStateProperty.resolveWith(
        (states) => focusShown(states)
            ? WinterFocus.ring(colors).color
            : states.contains(WidgetState.selected)
            ? colors.outline
            : colors.controlOutline,
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: colors.surfaceElevated,
      contentTextStyle: textTheme.bodyMedium?.copyWith(
        color: colors.textPrimary,
      ),
      actionTextColor: colors.accentSecondary,
      shape: buttonShape,
    ),
    progressIndicatorTheme: ProgressIndicatorThemeData(
      color: colors.accentSecondary,
      linearTrackColor: colors.surfaceElevated,
      circularTrackColor: colors.surfaceElevated,
    ),
  );
}
