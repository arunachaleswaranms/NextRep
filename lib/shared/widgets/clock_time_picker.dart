import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../app/draft_guard.dart';
import '../../app/theme/winter_text.dart';
import '../../app/theme/winter_tokens.dart';

/// The app's time picker, sized to the screen it opens on. Phase 13H
/// corrections H1–H2 (findings 13H-A11Y-1 and 13H-A11Y-3) made it for
/// Today's bedtime check-in; the final corrections (H4, finding
/// 13H-A11Y-4) moved it here from `features/today` and use it on every
/// screen that asks for a time: the habit editor, habit setup, the
/// reminder times and Hydration Coach's active hours.
///
/// [heading] is the caller's own heading, measured as it will be drawn.
/// Without one, the dial shows Material's own ("Select time", or "Enter
/// time" in its keyboard entry) and the compact picker shows Material's
/// "Enter time", the heading Material gives typing a time.
///
/// An open picker keeps "Open Water" away, touched or not: the dial can't
/// say whether a time is being chosen ([DraftWhileOpen]).
///
/// Where Material's dial picker fits it is used, unchanged, with its
/// keyboard toggle. Where it doesn't (a short landscape screen, a narrow
/// window, large text), [CompactClockPicker] asks for the hour and
/// minute in two labelled fields instead. Either way the result is the
/// picked time of day, or null when the user cancels; the caller checks
/// and saves it exactly as before.
///
/// The choice is made once, when the picker opens, from the window it
/// opens in ([clockPickerModeFor]). It isn't changed while the picker is
/// open: Material's dial doesn't report a time the user is still
/// choosing, so a switch would lose it.
Future<TimeOfDay?> showClockTimePicker({
  required BuildContext context,
  required TimeOfDay initialTime,
  String? heading,
}) {
  final mode = clockPickerModeOf(context, heading);
  return switch (mode) {
    ClockPickerMode.dial => showTimePicker(
      context: context,
      initialTime: initialTime,
      helpText: heading,
      builder: (context, child) =>
          DraftWhileOpen(child: _KeyboardRoom(child: child!)),
    ),
    ClockPickerMode.compact => showDialog<TimeOfDay>(
      context: context,
      builder: (context) => DraftWhileOpen(
        child: CompactClockPicker(initialTime: initialTime, heading: heading),
      ),
    ),
  };
}

/// Which picker [showClockTimePicker] opens.
enum ClockPickerMode { dial, compact }

/// [clockPickerModeFor] with the window and text settings the picker opens
/// in (the root navigator's) and the heading style of [context]. Without a
/// [heading], the dial's own is measured.
ClockPickerMode clockPickerModeOf(BuildContext context, [String? heading]) {
  // The window the picker opens in: both pickers are shown on the root
  // navigator, above any sheet. A modal sheet takes the status bar out of
  // its own padding, so measured from inside one the window would look
  // taller than the picker gets (found on the emulator in H4).
  final shownIn = Navigator.maybeOf(context, rootNavigator: true)?.context;
  final media = MediaQuery.of(shownIn ?? context);
  final shown =
      heading ?? MaterialLocalizations.of(context).timePickerDialHelpText;
  var style = clockPickerHeadingStyle(Theme.of(context));
  // As Text does: bold text from the platform goes on last.
  if (media.boldText) {
    style = style.merge(const TextStyle(fontWeight: FontWeight.bold));
  }
  final use24h = media.alwaysUse24HourFormat;
  return clockPickerModeFor(
    media,
    use24h: use24h,
    headingHeight: (maxWidth) {
      final painter = TextPainter(
        text: TextSpan(text: shown, style: style),
        textDirection: Directionality.maybeOf(context) ?? TextDirection.ltr,
        textScaler: media.textScaler,
        locale: Localizations.maybeLocaleOf(context),
      )..layout(maxWidth: maxWidth);
      final height = painter.height;
      painter.dispose();
      return height;
    },
  );
}

/// The style the dial picker's heading is drawn in, and the compact
/// picker's: the dialog's body text with the theme's help-text style on
/// top. (Flutter 3.47: Material's own default help-text style is
/// resolved per state, which a plain Text doesn't do, so the heading
/// shows in the body style, 14 sp. Measured that way; if Material starts
/// using its smaller label style, the heading only gets shorter than
/// measured.)
TextStyle clockPickerHeadingStyle(ThemeData theme) {
  // ThemeData always fills bodyMedium from its typography.
  final body = theme.textTheme.bodyMedium ?? const TextStyle();
  final themed = theme.timePickerTheme.helpTextStyle;
  return (themed == null ? body : body.merge(themed)).copyWith(
    color: theme.colorScheme.onSurfaceVariant,
  );
}

/// Material 3's time picker geometry (Flutter 3.47,
/// `material/time_picker.dart`), the numbers [clockPickerModeFor] checks
/// against. Measured with the real Roboto font in the Phase 13H H1–H2
/// probes; `test/integration/phase13h_bedtime_picker_test.dart` sweeps
/// windows and text sizes and fails if the dial is ever chosen where its
/// heading runs into the time or its buttons can't be reached, so a
/// Flutter change that moves these numbers is caught.
abstract final class _M3Picker {
  /// The dialog's inset from the window: 16 at each side, 24 above and
  /// below in dial mode.
  static const insetSide = 16.0;
  static const insetDialVertical = 24.0;

  /// The picker's own padding, each side.
  static const padding = 24.0;

  /// Cancel and OK.
  static const actionsHeight = 48.0;

  /// Landscape: the header column (heading over the hour and minute) is
  /// this wide; the dial's content is at least 416 × 248 and at most 342
  /// high (times the text scale, up to 1.1).
  static const landscapeHeaderWidth = 216.0;
  static const landscapeMinWidth = 416.0;
  static const landscapeMinHeight = 248.0;
  static const landscapeMaxHeight = 342.0;

  /// Landscape: the hour and minute (80 high), and in 12-hour time the
  /// AM / PM below them (11 apart, 48 high), centred in the header; the
  /// heading sits at the header's top.
  static const controls24h = 80.0;
  static const controls12h = 139.0;

  /// Portrait: the dial's content is at least 238 × 326 with a one-line
  /// heading and is never wider than 310.
  static const portraitMinWidth = 238.0;
  static const portraitMinHeight = 326.0;
  static const portraitMaxWidth = 310.0;

  // The keyboard entry the dial's toggle opens is 312 wide plus the 16
  // side insets: 344 (its OK is cut off in a narrower window). Every
  // window the dial is chosen for is wider: 500 or more in landscape, and
  // a portrait window must turn into a landscape one at least 348 high.
}

/// Room to spare on every check, so rounding never decides a case.
const double _slack = 4;

/// The tallest gesture navigation bar: one this size stays at the bottom
/// in landscape; a taller (button) bar moves to the side.
const double _gestureBar = 24;

/// Whether Material's dial picker fits [media]'s window, given how tall
/// the heading is at a width ([headingHeight], at the current text size
/// and weight) and whether the time is 24-hour ([use24h]).
///
/// The dial is chosen only if, in this window and in the same window
/// turned on its side, the dialog fits inside the safe area above any
/// keyboard without scrolling and the heading clears the hour and
/// minute. The second window is checked because the picker stays the same
/// while open: a dial opened in portrait must still work after a turn to
/// landscape. (The keyboard entry its toggle opens then has room too.)
ClockPickerMode clockPickerModeFor(
  MediaQueryData media, {
  required bool use24h,
  required double Function(double maxWidth) headingHeight,
}) {
  final size = media.size;
  final safe = media.padding;
  final keyboard = media.viewInsets.bottom;
  final here = Size(
    size.width - safe.horizontal,
    size.height - safe.vertical - keyboard,
  );
  final landscape = size.width > size.height;
  // Turned: the status bar stays at the top. The navigation bar (the
  // largest other inset) goes to the bottom in portrait; in landscape a
  // button bar moves to the side and a gesture bar (24 or less) stays at
  // the bottom.
  final nav = math.max(safe.bottom, math.max(safe.left, safe.right));
  final turned = landscape
      ? Size(size.height, size.width - safe.top - nav)
      : Size(
          size.height - (nav > _gestureBar ? nav : 0),
          size.width - safe.top - (nav > _gestureBar ? 0 : nav),
        );
  final textFactor = math.min(media.textScaler.scale(14) / 14, 1.1);
  bool fits(Size window, {required bool landscape}) => _dialFits(
    window,
    landscape: landscape,
    use24h: use24h,
    textFactor: textFactor,
    headingHeight: headingHeight,
  );
  return fits(here, landscape: landscape) && fits(turned, landscape: !landscape)
      ? ClockPickerMode.dial
      : ClockPickerMode.compact;
}

bool _dialFits(
  Size window, {
  required bool landscape,
  required bool use24h,
  required double textFactor,
  required double Function(double maxWidth) headingHeight,
}) {
  final width = window.width - 2 * _M3Picker.insetSide - 2 * _M3Picker.padding;
  final height =
      window.height - 2 * _M3Picker.insetDialVertical - 2 * _M3Picker.padding;
  if (landscape) {
    if (width < _M3Picker.landscapeMinWidth + _slack ||
        height < _M3Picker.landscapeMinHeight + _slack) {
      return false;
    }
    final header =
        math.min(height, _M3Picker.landscapeMaxHeight * textFactor) -
        _M3Picker.actionsHeight;
    final controls = use24h ? _M3Picker.controls24h : _M3Picker.controls12h;
    // The controls are centred in the header, so the heading has half of
    // what they leave.
    final heading = headingHeight(_M3Picker.landscapeHeaderWidth);
    return header >= controls + 2 * heading + _slack;
  }
  if (width < _M3Picker.portraitMinWidth + _slack) return false;
  final heading = headingHeight(math.min(width, _M3Picker.portraitMaxWidth));
  return height >= _M3Picker.portraitMinHeight + heading + _slack;
}

/// Material's keyboard entry (the dial's toggle) asks for 216 dp or more
/// of height and stops laying out when a landscape keyboard leaves less
/// (Flutter 3.47). While a keyboard is up this gives the picker its own
/// height again, in a scroll view that ends at the keyboard, so the fields
/// and buttons can be scrolled to. With no keyboard it changes nothing.
class _KeyboardRoom extends StatelessWidget {
  const _KeyboardRoom({required this.child});

  final Widget child;

  /// Enough for Material's keyboard entry at any text size.
  static const _height = 360.0;

  // The same widgets with or without a keyboard, so the picker's state (the
  // time being chosen, the entry mode, focus) survives the keyboard
  // opening and closing.
  @override
  Widget build(BuildContext context) {
    final keyboard = MediaQuery.viewInsetsOf(context).bottom;
    return LayoutBuilder(
      builder: (context, constraints) => MediaQuery.removeViewInsets(
        context: context,
        removeBottom: true,
        // The scroll view ends at the keyboard, so a field it reveals is
        // shown above the keyboard, not behind it.
        child: Padding(
          padding: EdgeInsets.only(bottom: keyboard),
          child: SingleChildScrollView(
            child: SizedBox(
              height: keyboard > 0
                  ? math.max(constraints.maxHeight - keyboard, _height)
                  : constraints.maxHeight,
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}

/// The compact time picker: the heading, the hour and minute as two
/// labelled number fields, AM / PM in 12-hour time, Cancel and OK.
///
/// It scrolls as one, above the keyboard, so nothing is out of reach at
/// any window size or text scale. Text keeps the user's size and weight.
/// OK completes with the time; Cancel, Back, Esc and a tap outside
/// complete with null. A missing or impossible hour or minute is refused
/// in place with Material's own "Enter a valid time"; any real time of
/// day is returned for the caller to check, as Material's picker does.
class CompactClockPicker extends StatefulWidget {
  const CompactClockPicker({
    super.key,
    required this.initialTime,
    this.heading,
  });

  final TimeOfDay initialTime;

  /// The caller's heading; Material's "Enter time" when null.
  final String? heading;

  @override
  State<CompactClockPicker> createState() => _CompactClockPickerState();
}

class _CompactClockPickerState extends State<CompactClockPicker> {
  /// How far a field's floating label reaches above its caret at 1× text.
  static const _labelRoom = 22.0;

  final _hour = TextEditingController();
  late final _minute = TextEditingController(
    text: widget.initialTime.minute.toString().padLeft(2, '0'),
  );
  late DayPeriod _period = widget.initialTime.period;
  final _minuteFocus = FocusNode();
  bool _invalid = false;

  /// Whether the dialog asks for a 12-hour time: set once, when it opens,
  /// with the hour field's text (null until then).
  bool? _twelveHourOrNull;
  bool get _twelveHour => _twelveHourOrNull!;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_twelveHourOrNull != null) return;
    final localizations = MaterialLocalizations.of(context);
    final format = localizations.timeOfDayFormat(
      alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(context),
    );
    final twelveHour = _twelveHourOrNull =
        hourFormat(of: format) == HourFormat.h;
    final initial = widget.initialTime;
    _hour.text = twelveHour
        ? '${initial.hourOfPeriod == 0 ? 12 : initial.hourOfPeriod}'
        : initial.hour.toString().padLeft(2, '0');
  }

  @override
  void dispose() {
    _hour.dispose();
    _minute.dispose();
    _minuteFocus.dispose();
    super.dispose();
  }

  /// The time in the fields, or null when either isn't a real hour or
  /// minute.
  TimeOfDay? get _time {
    final hour = int.tryParse(_hour.text.trim());
    final minute = int.tryParse(_minute.text.trim());
    if (hour == null || minute == null || minute < 0 || minute > 59) {
      return null;
    }
    if (_twelveHour) {
      if (hour < 1 || hour > 12) return null;
      final base = hour % 12;
      return TimeOfDay(
        hour: _period == DayPeriod.am ? base : base + 12,
        minute: minute,
      );
    }
    if (hour < 0 || hour > 23) return null;
    return TimeOfDay(hour: hour, minute: minute);
  }

  void _confirm() {
    final time = _time;
    if (time == null) {
      setState(() => _invalid = true);
      return;
    }
    Navigator.of(context).pop(time);
  }

  void _edited(String _) {
    if (_invalid) setState(() => _invalid = false);
  }

  @override
  Widget build(BuildContext context) {
    final localizations = MaterialLocalizations.of(context);
    final theme = Theme.of(context);
    final text = theme.textTheme;
    final colors = context.winter;
    final fieldStyle = text.titleLarge;
    final actionsGap = MediaQuery.textScalerOf(context).scale(WinterSpacing.sm);
    final widths = _Widths.of(context, fieldStyle: fieldStyle);
    final scaler = MediaQuery.textScalerOf(context);
    Widget field({
      required TextEditingController controller,
      required String label,
      FocusNode? focusNode,
      required TextInputAction action,
      required ValueChanged<String> onSubmitted,
    }) => TextField(
      controller: controller,
      focusNode: focusNode,
      keyboardType: TextInputType.number,
      textInputAction: action,
      style: fieldStyle,
      textAlign: TextAlign.center,
      inputFormatters: [
        FilteringTextInputFormatter.digitsOnly,
        LengthLimitingTextInputFormatter(2),
      ],
      // Room around the caret when the field is scrolled into view above
      // the keyboard, so the whole field shows: above it, its floating
      // label (which grows with the text); below, the underline. Kept
      // small enough for the shortest window to show it all at once.
      scrollPadding: EdgeInsets.fromLTRB(
        WinterSpacing.xl,
        scaler.scale(_labelRoom) + WinterSpacing.xs,
        WinterSpacing.xl,
        WinterSpacing.md,
      ),
      decoration: InputDecoration(
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: _Widths.fieldPadding,
          vertical: WinterSpacing.smd,
        ),
        labelText: label,
        // The field turns to the error colour; the reason is said once,
        // below both fields.
        error: _invalid ? const SizedBox.shrink() : null,
      ),
      onChanged: _edited,
      onSubmitted: onSubmitted,
    );
    final period = _twelveHour
        ? SegmentedButton<DayPeriod>(
            showSelectedIcon: false,
            segments: [
              ButtonSegment(
                value: DayPeriod.am,
                label: Text(localizations.anteMeridiemAbbreviation),
              ),
              ButtonSegment(
                value: DayPeriod.pm,
                label: Text(localizations.postMeridiemAbbreviation),
              ),
            ],
            selected: {_period},
            onSelectionChanged: (selection) => setState(() {
              _period = selection.single;
              _invalid = false;
            }),
          )
        : null;
    final actions = OverflowBar(
      alignment: MainAxisAlignment.end,
      overflowAlignment: OverflowBarAlignment.end,
      spacing: actionsGap,
      overflowSpacing: actionsGap,
      children: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(localizations.cancelButtonLabel),
        ),
        FilledButton(
          style: context.buttons.compact,
          onPressed: _confirm,
          child: Text(localizations.okButtonLabel),
        ),
      ],
    );
    // Cancel and OK stay in view below the rest, which scrolls if the
    // window is short. With a keyboard up they scroll with the rest
    // instead, so the field being typed in keeps the room above the
    // keyboard. Only trailing children come and go, so the fields keep
    // their place in the tree: the focus and the typed draft stay.
    final keyboardUp = MediaQuery.viewInsetsOf(context).bottom > 0;
    return Dialog(
      insetPadding: const EdgeInsets.all(WinterSpacing.md),
      // Follow the keyboard as it moves (it animates itself), so a field
      // scrolled into view is measured against the dialog's real height.
      insetAnimationDuration: Duration.zero,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Flexible(
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(
                WinterSpacing.lg,
                WinterSpacing.lg,
                WinterSpacing.lg,
                keyboardUp ? WinterSpacing.lg : 0,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // The same heading style as the dial picker's.
                  Semantics(
                    header: true,
                    child: Text(
                      widget.heading ?? localizations.timePickerInputHelpText,
                      style: clockPickerHeadingStyle(theme),
                    ),
                  ),
                  const SizedBox(height: WinterSpacing.md),
                  // The hour and minute side by side when both fit (else one
                  // above the other), and AM / PM beside them when it fits too
                  // (else below). Measured at the user's text size and weight,
                  // so nothing is cut short. The same Flex widgets in every
                  // arrangement, so a resize keeps the fields and the focus.
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final width = constraints.maxWidth;
                      final pair = widths.pair;
                      final inRow = width >= pair;
                      final beside =
                          period == null ||
                          (inRow &&
                              width >= pair + WinterSpacing.md + widths.period);
                      return Flex(
                        direction: beside ? Axis.horizontal : Axis.vertical,
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: beside
                            ? CrossAxisAlignment.center
                            : CrossAxisAlignment.stretch,
                        children: [
                          Flexible(
                            flex: beside ? 1 : 0,
                            child: Flex(
                              direction: inRow
                                  ? Axis.horizontal
                                  : Axis.vertical,
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: inRow
                                  ? CrossAxisAlignment.center
                                  : CrossAxisAlignment.stretch,
                              children: [
                                Flexible(
                                  flex: inRow ? 1 : 0,
                                  child: field(
                                    controller: _hour,
                                    label: localizations.timePickerHourLabel,
                                    action: TextInputAction.next,
                                    onSubmitted: (_) =>
                                        _minuteFocus.requestFocus(),
                                  ),
                                ),
                                // ":" between side-by-side fields, a gap between
                                // stacked ones.
                                ExcludeSemantics(
                                  child: SizedBox(
                                    width: inRow ? widths.separator : null,
                                    height: inRow ? null : WinterSpacing.md,
                                    child: Visibility(
                                      visible: inRow,
                                      child: Center(
                                        child: Text(':', style: fieldStyle),
                                      ),
                                    ),
                                  ),
                                ),
                                Flexible(
                                  flex: inRow ? 1 : 0,
                                  child: field(
                                    controller: _minute,
                                    focusNode: _minuteFocus,
                                    label: localizations.timePickerMinuteLabel,
                                    action: TextInputAction.done,
                                    onSubmitted: (_) => _confirm(),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (period != null) ...[
                            const SizedBox(
                              width: WinterSpacing.md,
                              height: WinterSpacing.md,
                            ),
                            period,
                          ],
                        ],
                      );
                    },
                  ),
                  if (_invalid) ...[
                    const SizedBox(height: WinterSpacing.sm),
                    Semantics(
                      liveRegion: true,
                      child: Text(
                        localizations.invalidTimeLabel,
                        style: text.bodyMedium?.copyWith(color: colors.danger),
                      ),
                    ),
                  ],
                  if (keyboardUp) ...[
                    const SizedBox(height: WinterSpacing.md),
                    actions,
                  ],
                ],
              ),
            ),
          ),
          if (!keyboardUp)
            Padding(
              padding: const EdgeInsets.fromLTRB(
                WinterSpacing.lg,
                WinterSpacing.md,
                WinterSpacing.lg,
                WinterSpacing.lg,
              ),
              child: actions,
            ),
        ],
      ),
    );
  }
}

/// How wide the compact picker's parts need to be, measured with the
/// user's text size and weight.
final class _Widths {
  const _Widths({
    required this.field,
    required this.separator,
    required this.period,
  });

  /// The fields' side padding.
  static const fieldPadding = 12.0;

  /// One hour or minute field: the wider of its label and two digits,
  /// with padding and the outline.
  final double field;

  /// The ":" between the fields, with room either side.
  final double separator;

  /// AM / PM.
  final double period;

  /// Both fields and the ":" in a row.
  double get pair => 2 * field + separator;

  factory _Widths.of(BuildContext context, {required TextStyle? fieldStyle}) {
    final media = MediaQuery.of(context);
    final theme = Theme.of(context);
    final localizations = MaterialLocalizations.of(context);
    double measure(String value, TextStyle? style) {
      var effective = style ?? const TextStyle();
      if (media.boldText) {
        effective = effective.merge(
          const TextStyle(fontWeight: FontWeight.bold),
        );
      }
      final painter = TextPainter(
        text: TextSpan(text: value, style: effective),
        textDirection: Directionality.maybeOf(context) ?? TextDirection.ltr,
        textScaler: media.textScaler,
        maxLines: 1,
      )..layout();
      final width = painter.width;
      painter.dispose();
      return width;
    }

    // Material's floating label: the theme's, else body large.
    final label =
        theme.inputDecorationTheme.labelStyle ?? theme.textTheme.bodyLarge;
    final words = math.max(
      measure(localizations.timePickerHourLabel, label),
      measure(localizations.timePickerMinuteLabel, label),
    );
    final field =
        math.max(words, measure('00', fieldStyle)) +
        2 * fieldPadding +
        // The outline, and the room Material keeps beside a floating label.
        WinterSpacing.sm;
    final segment = theme.textTheme.labelLarge;
    final period =
        2 *
            math.max(
              WinterSizes.minTarget,
              math.max(
                    measure(localizations.anteMeridiemAbbreviation, segment),
                    measure(localizations.postMeridiemAbbreviation, segment),
                  ) +
                  2 * WinterSpacing.md,
            ) +
        WinterSpacing.xs;
    final separator = measure(':', fieldStyle) + 2 * WinterSpacing.sm;
    return _Widths(field: field, separator: separator, period: period);
  }
}
