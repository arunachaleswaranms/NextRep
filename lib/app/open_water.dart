import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The payload an "Open Water" tap on the NextRep Water widget travels
/// with inside the app (Phase 13I-B), beside the reminders' and Focus
/// Guard's. The widget's intent itself carries nothing.
const openWaterTapPayload = 'open_water';

/// Asks Today to bring its Water card into view, once.
///
/// Requested only by an "Open Water" that led to Today, and taken by the
/// first Today that has its day (whether or not Water is there), so a tab
/// change, a rebuild, a refresh or a rotation never scrolls again. It only
/// scrolls: nothing is logged, enabled or changed. In memory only.
final class WaterReveal extends ChangeNotifier {
  bool _requested = false;

  void request() {
    _requested = true;
    notifyListeners();
  }

  /// Whether a reveal is waiting; true once per [request].
  bool take() {
    final requested = _requested;
    _requested = false;
    return requested;
  }
}

final waterRevealProvider = Provider<WaterReveal>((ref) {
  final reveal = WaterReveal();
  ref.onDispose(reveal.dispose);
  return reveal;
});
