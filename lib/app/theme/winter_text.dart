import 'package:flutter/material.dart';

import 'winter_tokens.dart';

/// The recurring text styles derived from the Material roles (spec § 4.2).
///
/// Each one is a Material role plus a fixed colour, weight or letter
/// spacing, so it scales with the platform text size exactly like the role
/// it is built on. Read them through `context.winterText`. Share art keeps
/// its own fixed-size styles (it renders an image, not the screen).
@immutable
class WinterText extends ThemeExtension<WinterText> {
  const WinterText({
    required this.kicker,
    required this.sectionLabel,
    required this.capsLabel,
    required this.statValue,
    required this.bodySecondary,
    required this.celebrationHeading,
  });

  /// Builds the styles from the app's [text] theme and [colors].
  factory WinterText.from(TextTheme text, WinterColors colors) => WinterText(
    kicker: text.labelLarge!.copyWith(
      color: colors.accentSecondary,
      letterSpacing: 3,
    ),
    sectionLabel: text.labelLarge!.copyWith(
      color: colors.accentSecondary,
      letterSpacing: 2,
    ),
    capsLabel: text.labelSmall!.copyWith(
      fontWeight: FontWeight.w800,
      letterSpacing: 1.2,
    ),
    statValue: text.titleMedium!.copyWith(
      fontWeight: FontWeight.w800,
      color: colors.textPrimary,
    ),
    bodySecondary: text.bodySmall!.copyWith(color: colors.textSecondary),
    celebrationHeading: text.titleLarge!.copyWith(
      fontWeight: FontWeight.w900,
      letterSpacing: 3,
    ),
  );

  /// A screen's small caps line above its title ("WINTER ARC").
  final TextStyle kicker;

  /// The label above a group of rows or cards.
  final TextStyle sectionLabel;

  /// A chip or badge label (caller adds the colour).
  final TextStyle capsLabel;

  /// A number that is the point of its tile: a ring, a hero or a stat.
  final TextStyle statValue;

  /// Secondary small text: hints, captions, details.
  final TextStyle bodySecondary;

  /// The heading of a celebration card only.
  final TextStyle celebrationHeading;

  // Value equality: a rebuilt theme with the same styles is the same theme,
  // so MaterialApp's AnimatedTheme never animates between equal themes.
  @override
  bool operator ==(Object other) =>
      other is WinterText &&
      other.kicker == kicker &&
      other.sectionLabel == sectionLabel &&
      other.capsLabel == capsLabel &&
      other.statValue == statValue &&
      other.bodySecondary == bodySecondary &&
      other.celebrationHeading == celebrationHeading;

  @override
  int get hashCode => Object.hash(
    kicker,
    sectionLabel,
    capsLabel,
    statValue,
    bodySecondary,
    celebrationHeading,
  );

  @override
  WinterText copyWith({
    TextStyle? kicker,
    TextStyle? sectionLabel,
    TextStyle? capsLabel,
    TextStyle? statValue,
    TextStyle? bodySecondary,
    TextStyle? celebrationHeading,
  }) => WinterText(
    kicker: kicker ?? this.kicker,
    sectionLabel: sectionLabel ?? this.sectionLabel,
    capsLabel: capsLabel ?? this.capsLabel,
    statValue: statValue ?? this.statValue,
    bodySecondary: bodySecondary ?? this.bodySecondary,
    celebrationHeading: celebrationHeading ?? this.celebrationHeading,
  );

  @override
  WinterText lerp(WinterText? other, double t) {
    if (other == null) return this;
    return WinterText(
      kicker: TextStyle.lerp(kicker, other.kicker, t)!,
      sectionLabel: TextStyle.lerp(sectionLabel, other.sectionLabel, t)!,
      capsLabel: TextStyle.lerp(capsLabel, other.capsLabel, t)!,
      statValue: TextStyle.lerp(statValue, other.statValue, t)!,
      bodySecondary: TextStyle.lerp(bodySecondary, other.bodySecondary, t)!,
      celebrationHeading: TextStyle.lerp(
        celebrationHeading,
        other.celebrationHeading,
        t,
      )!,
    );
  }
}

/// Button styles the theme can't express by component type alone: a 48 dp
/// filled action (secondary weight on a screen, or a dialog's confirm,
/// which must never stretch full width) and the destructive (danger-filled)
/// actions. Read them through `context.buttons`; sizes and colours stay in
/// the theme, never at the call site.
@immutable
class WinterButtonStyles extends ThemeExtension<WinterButtonStyles> {
  const WinterButtonStyles({
    required this.compact,
    required this.destructive,
    required this.destructiveCompact,
  });

  /// A filled button, 48 dp high, as wide as its label.
  final ButtonStyle compact;

  /// A danger-filled button, 56 dp high and full width, like the primary.
  final ButtonStyle destructive;

  /// A danger-filled button, 48 dp high, as wide as its label (dialogs).
  final ButtonStyle destructiveCompact;

  @override
  bool operator ==(Object other) =>
      other is WinterButtonStyles &&
      other.compact == compact &&
      other.destructive == destructive &&
      other.destructiveCompact == destructiveCompact;

  @override
  int get hashCode => Object.hash(compact, destructive, destructiveCompact);

  @override
  WinterButtonStyles copyWith({
    ButtonStyle? compact,
    ButtonStyle? destructive,
    ButtonStyle? destructiveCompact,
  }) => WinterButtonStyles(
    compact: compact ?? this.compact,
    destructive: destructive ?? this.destructive,
    destructiveCompact: destructiveCompact ?? this.destructiveCompact,
  );

  @override
  WinterButtonStyles lerp(WinterButtonStyles? other, double t) {
    if (other == null) return this;
    return WinterButtonStyles(
      compact: ButtonStyle.lerp(compact, other.compact, t)!,
      destructive: ButtonStyle.lerp(destructive, other.destructive, t)!,
      destructiveCompact: ButtonStyle.lerp(
        destructiveCompact,
        other.destructiveCompact,
        t,
      )!,
    );
  }
}

extension WinterTextContext on BuildContext {
  WinterText get winterText => Theme.of(this).extension<WinterText>()!;
  WinterButtonStyles get buttons =>
      Theme.of(this).extension<WinterButtonStyles>()!;
}
