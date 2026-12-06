import 'package:flutter/material.dart';

import '../../app/theme/winter_tokens.dart';

/// The keyboard focus ring ([WinterFocus]) for a control that Material
/// shows focused only as a faint tint: a row or a tappable card (spec § 10
/// X2, X7; Phase 13B, F2).
///
/// [builder] gets the [FocusNode] to give the control (`ListTile.focusNode`,
/// `InkWell.focusNode`) and, while that node itself has focus and a
/// keyboard is in use, the ring to draw as the control's own edge (inside
/// it, on the control's surface); otherwise null. Focus on something inside
/// the control (a button in a card) doesn't ring the whole control. It adds
/// nothing to the widget's layout or semantics.
///
/// Draw the ring where it takes no space: as a [Material]'s shape side, in
/// a [DecoratedBox], or with [WinterRingOverlay]. A [ListTile]'s `shape`
/// and a [Container]'s border are laid out as padding, so the control would
/// grow when it gains focus and push what follows it (Phase 13C).
class WinterFocusRing extends StatefulWidget {
  const WinterFocusRing({super.key, required this.builder});

  final Widget Function(
    BuildContext context,
    FocusNode focusNode,
    BorderSide? ring,
  )
  builder;

  @override
  State<WinterFocusRing> createState() => _WinterFocusRingState();
}

class _WinterFocusRingState extends State<WinterFocusRing> {
  late final FocusNode _node = FocusNode(debugLabel: 'WinterFocusRing')
    ..addListener(_changed);

  @override
  void initState() {
    super.initState();
    FocusManager.instance.addHighlightModeListener(_modeChanged);
  }

  @override
  void dispose() {
    FocusManager.instance.removeHighlightModeListener(_modeChanged);
    _node.dispose();
    super.dispose();
  }

  void _changed() => setState(() {});

  void _modeChanged(FocusHighlightMode _) => setState(() {});

  @override
  Widget build(BuildContext context) => widget.builder(
    context,
    _node,
    _node.hasPrimaryFocus && WinterFocus.showing
        ? WinterFocus.ring(context.winter)
        : null,
  );
}

/// The [WinterFocus] ring for a control that owns its focus node and
/// doesn't take one: a [PopupMenuItem], a [NavigationDestination], a
/// [SegmentedButton] segment (spec § 10 X2; Phase 13C, R1, R3, R4).
///
/// Placed **inside** the control, it reads the nearest enclosing [Focus],
/// which is the control's own, and gives [builder] the ring while that node
/// itself has focus and a keyboard is in use; otherwise null. The builder
/// draws it on whatever part of the control it decorates. It adds nothing
/// to the widget's layout or semantics.
class WinterEnclosingFocusRing extends StatefulWidget {
  const WinterEnclosingFocusRing({super.key, required this.builder});

  final Widget Function(BuildContext context, BorderSide? ring) builder;

  @override
  State<WinterEnclosingFocusRing> createState() =>
      _WinterEnclosingFocusRingState();
}

class _WinterEnclosingFocusRingState extends State<WinterEnclosingFocusRing> {
  @override
  void initState() {
    super.initState();
    FocusManager.instance.addHighlightModeListener(_modeChanged);
  }

  @override
  void dispose() {
    FocusManager.instance.removeHighlightModeListener(_modeChanged);
    super.dispose();
  }

  void _modeChanged(FocusHighlightMode _) => setState(() {});

  @override
  Widget build(BuildContext context) {
    // A dependency on the enclosing node: this rebuilds when it gains or
    // loses focus.
    final node = Focus.maybeOf(context);
    return widget.builder(
      context,
      node != null && node.hasPrimaryFocus && WinterFocus.showing
          ? WinterFocus.ring(context.winter)
          : null,
    );
  }
}

/// Paints a [WinterFocus] ring over [child]'s edge without taking space
/// (Phase 13C): for a control whose own edge is laid out as padding (a
/// [ListTile]'s shape, a [Container]'s border). The ring is drawn inside
/// the child's bounds, or [outset] beyond them where the child's content
/// reaches its edge. [child] keeps its place in the tree whether or not
/// the ring shows, so it keeps its focus and state.
class WinterRingOverlay extends StatelessWidget {
  const WinterRingOverlay({
    super.key,
    required this.ring,
    this.borderRadius = BorderRadius.zero,
    this.outset = EdgeInsets.zero,
    required this.child,
  });

  /// The ring from [WinterFocusRing] or [WinterEnclosingFocusRing]; null
  /// draws nothing.
  final BorderSide? ring;
  final BorderRadius borderRadius;
  final EdgeInsets outset;
  final Widget child;

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.passthrough,
    clipBehavior: Clip.none,
    children: [
      child,
      if (ring case final ring?)
        Positioned(
          left: -outset.left,
          top: -outset.top,
          right: -outset.right,
          bottom: -outset.bottom,
          child: IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: borderRadius,
                border: Border.fromBorderSide(ring),
              ),
            ),
          ),
        ),
    ],
  );
}
