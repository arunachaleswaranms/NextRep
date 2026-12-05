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
