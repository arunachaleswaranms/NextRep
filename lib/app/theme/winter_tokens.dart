import 'package:flutter/material.dart';

/// Semantic colour tokens for the Winter Arc look.
///
/// Widgets read colours through `context.winter` and never use raw colour
/// literals, so the palette can evolve (glass cards, glows) in one place.
@immutable
class WinterColors extends ThemeExtension<WinterColors> {
  const WinterColors({
    required this.background,
    required this.backgroundTop,
    required this.surface,
    required this.surfaceElevated,
    required this.outline,
    required this.controlOutline,
    required this.textPrimary,
    required this.textSecondary,
    required this.accent,
    required this.accentSecondary,
    required this.success,
    required this.warning,
    required this.danger,
    required this.recovery,
    required this.celebration,
    required this.glass,
    required this.glassBorder,
    required this.skyTop,
    required this.skyHorizon,
    required this.mountainFar,
    required this.mountainMid,
    required this.mountainNear,
    required this.snow,
    required this.fog,
    required this.auroraGreen,
    required this.auroraViolet,
    required this.warmLight,
    required this.ember,
  });

  static const night = WinterColors(
    background: Color(0xFF070B18),
    backgroundTop: Color(0xFF0E1A33),
    surface: Color(0xFF111A2E),
    surfaceElevated: Color(0xFF1A2642),
    outline: Color(0xFF26355A),
    controlOutline: Color(0xFF63769E),
    textPrimary: Color(0xFFF2F6FF),
    textSecondary: Color(0xFF8D9BB8),
    accent: Color(0xFF4C9BFF),
    accentSecondary: Color(0xFF3DE0FF),
    success: Color(0xFF3DDC97),
    warning: Color(0xFFFFB547),
    danger: Color(0xFFFF5C8A),
    recovery: Color(0xFFFF9F5A),
    celebration: Color(0xFFFFD166),
    glass: Color(0xB3101A30),
    glassBorder: Color(0x3DA9C7FF),
    skyTop: Color(0xFF04070F),
    skyHorizon: Color(0xFF1C365E),
    mountainFar: Color(0xFF1E3157),
    mountainMid: Color(0xFF142342),
    mountainNear: Color(0xFF0A1326),
    snow: Color(0xFFE3EDFF),
    fog: Color(0xFF9DBDEB),
    auroraGreen: Color(0xFF4DF2C4),
    auroraViolet: Color(0xFF8A7CFF),
    warmLight: Color(0xFFFFB45C),
    ember: Color(0xFFFF7A3D),
  );

  /// The palette when the platform asks for more contrast
  /// (`MediaQuery.highContrastOf`; spec § 4.1): glass surfaces become the
  /// opaque [surface], and card borders and outlines become a colour of at
  /// least 3:1 on both [surface] and [background] (3.81:1 and 4.31:1), the
  /// calendar's rule extended. Everything else is [night], unchanged.
  ///
  /// [controlOutline] is already 3:1 in [night], so it is the same here.
  static final highContrast = night.copyWith(
    glass: night.surface,
    glassBorder: const Color(0xFF63769E),
    outline: const Color(0xFF63769E),
  );

  /// App background (deep navy / near-black).
  final Color background;

  /// Top of the background gradient.
  final Color backgroundTop;

  /// Cards and list rows.
  final Color surface;

  /// Surfaces raised above [surface] (sheets, pressed states).
  final Color surfaceElevated;

  /// Decorative hairlines: badge rims, the Journey's not-reached days.
  /// Nothing needs it to be seen to work out what a control is.
  final Color outline;

  /// The edge a control can't be told apart without (spec § 10 X2): an
  /// unselected switch's track, an outlined text field, the segmented
  /// button, the time picker's AM/PM box. At least 3:1 on everything a
  /// control sits on: 4.31:1 on [background], 3.81:1 on [surface], 3.48:1 on
  /// a glass card over the horizon and 3.30:1 on [surfaceElevated]. The
  /// theme gives it to Material as `ColorScheme.outline` (Phase 13B, F2).
  final Color controlOutline;
  final Color textPrimary;
  final Color textSecondary;

  /// Primary accent (bright winter blue).
  final Color accent;

  /// Secondary accent (cyan) used for progress.
  final Color accentSecondary;
  final Color success;
  final Color warning;
  final Color danger;

  /// Warm accent for Minimum Day (recovery, not failure).
  final Color recovery;

  /// Perfect Day and level-up highlights.
  final Color celebration;

  // Winter scene and glass surfaces.

  /// Translucent glass surface for cards over the scene.
  final Color glass;

  /// Hairline border of glass surfaces.
  final Color glassBorder;

  /// Night sky at the zenith.
  final Color skyTop;

  /// Night sky at the horizon (cold blue glow).
  final Color skyHorizon;

  /// Distant mountain range.
  final Color mountainFar;

  /// Middle ridge.
  final Color mountainMid;

  /// Foreground hills and forest.
  final Color mountainNear;

  /// Snowcaps, snowfall and the frozen trail.
  final Color snow;

  /// Atmospheric fog (used translucent).
  final Color fog;

  /// Aurora, main band.
  final Color auroraGreen;

  /// Aurora, upper fringe.
  final Color auroraViolet;

  /// Warm amber light of camps and the summit shelter.
  final Color warmLight;

  /// Campfire embers.
  final Color ember;

  @override
  WinterColors copyWith({
    Color? background,
    Color? backgroundTop,
    Color? surface,
    Color? surfaceElevated,
    Color? outline,
    Color? controlOutline,
    Color? textPrimary,
    Color? textSecondary,
    Color? accent,
    Color? accentSecondary,
    Color? success,
    Color? warning,
    Color? danger,
    Color? recovery,
    Color? celebration,
    Color? glass,
    Color? glassBorder,
    Color? skyTop,
    Color? skyHorizon,
    Color? mountainFar,
    Color? mountainMid,
    Color? mountainNear,
    Color? snow,
    Color? fog,
    Color? auroraGreen,
    Color? auroraViolet,
    Color? warmLight,
    Color? ember,
  }) => WinterColors(
    background: background ?? this.background,
    backgroundTop: backgroundTop ?? this.backgroundTop,
    surface: surface ?? this.surface,
    surfaceElevated: surfaceElevated ?? this.surfaceElevated,
    outline: outline ?? this.outline,
    controlOutline: controlOutline ?? this.controlOutline,
    textPrimary: textPrimary ?? this.textPrimary,
    textSecondary: textSecondary ?? this.textSecondary,
    accent: accent ?? this.accent,
    accentSecondary: accentSecondary ?? this.accentSecondary,
    success: success ?? this.success,
    warning: warning ?? this.warning,
    danger: danger ?? this.danger,
    recovery: recovery ?? this.recovery,
    celebration: celebration ?? this.celebration,
    glass: glass ?? this.glass,
    glassBorder: glassBorder ?? this.glassBorder,
    skyTop: skyTop ?? this.skyTop,
    skyHorizon: skyHorizon ?? this.skyHorizon,
    mountainFar: mountainFar ?? this.mountainFar,
    mountainMid: mountainMid ?? this.mountainMid,
    mountainNear: mountainNear ?? this.mountainNear,
    snow: snow ?? this.snow,
    fog: fog ?? this.fog,
    auroraGreen: auroraGreen ?? this.auroraGreen,
    auroraViolet: auroraViolet ?? this.auroraViolet,
    warmLight: warmLight ?? this.warmLight,
    ember: ember ?? this.ember,
  );

  @override
  WinterColors lerp(WinterColors? other, double t) {
    if (other == null) return this;
    return WinterColors(
      background: Color.lerp(background, other.background, t)!,
      backgroundTop: Color.lerp(backgroundTop, other.backgroundTop, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      surfaceElevated: Color.lerp(surfaceElevated, other.surfaceElevated, t)!,
      outline: Color.lerp(outline, other.outline, t)!,
      controlOutline: Color.lerp(controlOutline, other.controlOutline, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      accent: Color.lerp(accent, other.accent, t)!,
      accentSecondary: Color.lerp(accentSecondary, other.accentSecondary, t)!,
      success: Color.lerp(success, other.success, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      danger: Color.lerp(danger, other.danger, t)!,
      recovery: Color.lerp(recovery, other.recovery, t)!,
      celebration: Color.lerp(celebration, other.celebration, t)!,
      glass: Color.lerp(glass, other.glass, t)!,
      glassBorder: Color.lerp(glassBorder, other.glassBorder, t)!,
      skyTop: Color.lerp(skyTop, other.skyTop, t)!,
      skyHorizon: Color.lerp(skyHorizon, other.skyHorizon, t)!,
      mountainFar: Color.lerp(mountainFar, other.mountainFar, t)!,
      mountainMid: Color.lerp(mountainMid, other.mountainMid, t)!,
      mountainNear: Color.lerp(mountainNear, other.mountainNear, t)!,
      snow: Color.lerp(snow, other.snow, t)!,
      fog: Color.lerp(fog, other.fog, t)!,
      auroraGreen: Color.lerp(auroraGreen, other.auroraGreen, t)!,
      auroraViolet: Color.lerp(auroraViolet, other.auroraViolet, t)!,
      warmLight: Color.lerp(warmLight, other.warmLight, t)!,
      ember: Color.lerp(ember, other.ember, t)!,
    );
  }
}

/// Spacing scale (logical pixels): 2, 4, 8, 12, 16, 24, 32 and 48.
abstract final class WinterSpacing {
  /// Hairline gaps, e.g. between a title and its subtitle.
  static const double xxs = 2;
  static const double xs = 4;
  static const double sm = 8;

  /// Between [sm] and [md] (the old `sm + 2` and the ring's inset).
  static const double smd = 12;
  static const double md = 16;
  static const double lg = 24;
  static const double xl = 32;
  static const double xxl = 48;

  /// Side gutter of the four tab screens (spec § 4.3).
  static const double gutterDense = md;

  /// Side gutter of pushed screens: settings, forms, flows and sheets.
  static const double gutterComfortable = lg;
}

/// Layout constants shared by every screen.
abstract final class WinterLayout {
  /// The widest a column of content grows on tablets and in landscape.
  static const double contentMaxWidth = 600;

  /// Above this text scale, side-by-side rows stack (one rule everywhere).
  static const double largeTextScale = 1.3;

  /// Whether the platform text scale is above [largeTextScale].
  static bool isLargeText(BuildContext context) =>
      MediaQuery.textScalerOf(context).scale(1) > largeTextScale;
}

/// Corner radii: named steps, with the original names kept as aliases.
abstract final class WinterRadii {
  static const double xs = 8;
  static const double sm = 12;
  static const double md = 16;
  static const double lg = 20;

  /// The Today hero.
  static const double xl = 24;

  /// Bottom sheets and dialogs (the Material 3 value, made explicit).
  static const double sheet = 28;

  /// Glass cards ([lg]).
  static const double card = lg;

  /// Buttons ([md]).
  static const double button = md;
  static const double pill = 999;
}

/// Opacity steps for tints over the scene and glass (spec § 4.1). The
/// scene and share art keep their own values.
abstract final class WinterOpacity {
  /// A quiet tinted fill, e.g. behind a status chip.
  static const double tintFill = 0.14;

  /// A selected tinted fill.
  static const double tintSelected = 0.28;

  /// The faint accent wash over a completed card's glass (Phase 13C motion
  /// addendum). Low enough that every text colour keeps its contrast.
  static const double completionWash = 0.08;

  /// A coloured border on a tinted fill.
  static const double accentBorder = 0.7;

  /// A dark scrim behind text over the scene.
  static const double scrim = 0.55;

  /// The navigation bar's selected pill ([WinterColors.accentSecondary]):
  /// 3.22:1 on the bar, with the selected icon 3.96:1 on it (F2).
  static const double selectedIndicator = 0.45;
}

/// Component sizes (logical pixels).
abstract final class WinterSizes {
  /// The smallest touch target (Android's guideline).
  static const double minTarget = 48;

  /// A primary (filled) action.
  static const double primaryAction = 56;

  /// The icon of an empty, loading or failure state.
  static const double stateIcon = 40;

  /// A spinner inside a button.
  static const double buttonSpinner = 20;

  /// A spinner that stands for an area (a sheet, a section).
  static const double areaSpinner = 32;

  /// Stroke of every spinner.
  static const double spinnerStroke = 2.4;

  /// Height of a linear progress bar.
  static const double progressBar = 6;

  /// Width of the keyboard focus ring ([WinterFocus]).
  static const double focusRing = 2;
}

/// The keyboard focus ring (spec § 10 X2, X7; Phase 13B, F2).
///
/// Material shows keyboard focus as a 10–12 % tint, about 1.2–1.6:1 on
/// these dark surfaces. The ring is [WinterColors.textPrimary], 2 dp:
/// 16:1 on [WinterColors.surface] and at least 13.8:1 on anything a
/// control sits on. It shows only while a hardware keyboard drives focus,
/// like Material's own highlight; touch never shows it.
abstract final class WinterFocus {
  /// Whether focus is being shown (a keyboard is in use).
  static bool get showing =>
      FocusManager.instance.highlightMode == FocusHighlightMode.traditional;

  /// The ring drawn on a control's edge (inside it).
  static BorderSide ring(WinterColors colors) =>
      BorderSide(color: colors.textPrimary, width: WinterSizes.focusRing);

  /// The ring drawn just outside a control's edge, so it sits on what is
  /// around the control (a filled button's own colour can't carry 3:1 with
  /// both the button and its background).
  static BorderSide outerRing(WinterColors colors) =>
      ring(colors).copyWith(strokeAlign: BorderSide.strokeAlignOutside);
}

/// Habit accent colours, keyed by `Habit.iconKey`: colourful but
/// restrained, used for a habit's icon and progress.
abstract final class WinterHabitAccents {
  static const Map<String, Color> _byIconKey = {
    'workout': Color(0xFFFF8A6B),
    'water': Color(0xFF5CC8FF),
    'learning': Color(0xFFB4A2FF),
    'english': Color(0xFF4FD8C6),
    'no_junk_food': Color(0xFF86E3A6),
    'sleep': Color(0xFF8FA2FF),
    'meditation': Color(0xFFF59AC0),
    'journal': Color(0xFFFFC37A),
    'walk': Color(0xFF7FD4A0),
    'music': Color(0xFFE59BFF),
    'code': Color(0xFF7FB8FF),
    'nature': Color(0xFF9BD67F),
    'heart': Color(0xFFFF8FA3),
    'star': Color(0xFFFFD66B),
    'hair_care': Color(0xFFD9A6FF),
    'skin_care': Color(0xFFFFB3A1),
    'fruit': Color(0xFFFF9F7A),
    'nuts_seeds': Color(0xFFE0B98A),
    'mobility': Color(0xFF6FE0D0),
    'reading': Color(0xFF9DB8FF),
  };

  /// Whether [iconKey] has its own accent (anything else gets the primary
  /// accent).
  static bool hasAccent(String iconKey) => _byIconKey.containsKey(iconKey);

  /// The accent of [iconKey], or the primary accent for unknown keys.
  static Color of(String iconKey) =>
      _byIconKey[iconKey] ?? WinterColors.night.accent;
}

/// Animation durations, by purpose. Read them through [WinterMotion] so
/// they collapse to zero when the platform asks for reduced motion.
///
/// Phase 13C (motion addendum) groups them against the motion guidance:
/// press feedback 80–120 ms, small state changes 150–250 ms (here 150 and
/// 300 ms, kept from v1.3), progress 250–450 ms, scene and major content
/// 300–500 ms, celebration effects 600–1,200 ms.
abstract final class WinterDurations {
  /// Press feedback: a card or button settling under a finger (80–120 ms).
  static const Duration press = Duration(milliseconds: 100);

  /// Micro feedback: a check, a counter step (100–180 ms).
  static const Duration micro = Duration(milliseconds: 150);

  /// Standard state changes: progress, badges, colour (200–350 ms).
  static const Duration standard = Duration(milliseconds: 300);

  /// A habit badge filling towards its target (250–450 ms).
  static const Duration progress = Duration(milliseconds: 400);

  /// One part of Today's opening reveal (300–500 ms).
  static const Duration entrance = Duration(milliseconds: 450);

  /// How much later the content below the hero starts its reveal.
  static const Duration entranceStagger = Duration(milliseconds: 150);

  /// Celebrations: Perfect Day warmth, level up, badge reveal (400–700 ms).
  static const Duration celebration = Duration(milliseconds: 600);

  /// A reward moment: the "+XP" rise after a completion, a celebration
  /// card's burst (600–1,200 ms). Plays once per event; never loops.
  static const Duration reward = Duration(milliseconds: 900);

  /// How long a celebration card stays up unless dismissed.
  static const Duration celebrationHold = Duration(milliseconds: 3200);

  /// One loop of the ambient scene (snowfall, aurora drift). Multi-second
  /// and seamless; never needed to understand anything.
  static const Duration ambientLoop = Duration(seconds: 24);
}

/// The app's easing curves, by purpose (Phase 13C motion addendum). The
/// values are the ones v1.3 already used; naming them keeps every screen's
/// motion alike.
abstract final class WinterCurves {
  /// Something arriving or growing: fast, then settling.
  static const Curve enter = Curves.easeOutCubic;

  /// Something leaving or shrinking.
  static const Curve exit = Curves.easeInCubic;

  /// A move from one place to another (the Summary trail reveal).
  static const Curve move = Curves.easeInOutCubic;

  /// A small overshoot for a meaningful arrival (a check, a badge).
  static const Curve emphasized = Curves.easeOutBack;

  /// A plain ease for counters and a press.
  static const Curve gentle = Curves.easeOut;
}

/// Motion settings for the current context.
final class WinterMotion {
  const WinterMotion._(this.reduced);

  factory WinterMotion.of(BuildContext context) =>
      WinterMotion._(MediaQuery.maybeDisableAnimationsOf(context) ?? false);

  /// The user asked the platform to remove or reduce animations. State
  /// changes then apply immediately, decorative motion (Today's reveal, the
  /// "+XP" rise, a celebration's burst, press feedback) doesn't play and
  /// ambient scene motion stops. Nothing needs an animation to be
  /// understood or completed.
  final bool reduced;

  Duration get press => reduced ? Duration.zero : WinterDurations.press;
  Duration get micro => reduced ? Duration.zero : WinterDurations.micro;
  Duration get standard => reduced ? Duration.zero : WinterDurations.standard;
  Duration get progress => reduced ? Duration.zero : WinterDurations.progress;
  Duration get celebration =>
      reduced ? Duration.zero : WinterDurations.celebration;
  Duration get reward => reduced ? Duration.zero : WinterDurations.reward;

  /// Whether purely decorative, one-off motion may play.
  bool get decorative => !reduced;

  /// Whether looping ambient motion may run.
  bool get ambient => !reduced;
}

extension WinterThemeContext on BuildContext {
  WinterColors get winter => Theme.of(this).extension<WinterColors>()!;
  WinterMotion get motion => WinterMotion.of(this);
}
