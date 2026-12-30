import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Whether the user is in the middle of something that navigating away
/// would lose: input not saved yet, or a save that hasn't settled.
///
/// Asked by the widget's "Open Water" only (Phase 13I-B, finding B-F1),
/// when it arrives. While something is held the request is **dropped**: the
/// editor stays as it is, nothing is saved or discarded, and nothing is
/// left waiting to navigate later. The user finishes or cancels as usual
/// and taps Open Water again if they still want it.
///
/// In memory only. An editor holds by being on screen ([KeepsDraft]), so
/// what it holds goes with it.
final class DraftGuard {
  final _drafts = <bool Function()>{};
  int _saves = 0;

  /// Asked once per "Open Water"; nothing watches or polls it.
  bool get isHeld => _saves > 0 || _drafts.any((unsaved) => unsaved());

  /// Holds until [save] settles, for a save whose editor has already closed
  /// or that has none. Only for work that always settles by itself, never
  /// for one that waits for the user in another app or a system prompt.
  Future<T> during<T>(Future<T> save) async {
    _saves++;
    try {
      return await save;
    } finally {
      _saves--;
    }
  }
}

final draftGuardProvider = Provider<DraftGuard>((ref) => DraftGuard());

/// Gives the app's [DraftGuard] to the editors below it.
class DraftGuardScope extends InheritedWidget {
  const DraftGuardScope({super.key, required this.guard, required super.child});

  final DraftGuard guard;

  @override
  bool updateShouldNotify(DraftGuardScope oldWidget) =>
      guard != oldWidget.guard;
}

/// Mixed into the state of an editor whose input is lost if its screen
/// goes. [unsaved] says whether there is any, or a save in flight; it is
/// asked only when "Open Water" arrives, so typing costs nothing.
///
/// A closed sheet or dialog holds nothing while it animates away.
mixin KeepsDraft<T extends StatefulWidget> on State<T> {
  bool get unsaved;

  /// For an editor in a tab, which keeps its input while another tab or a
  /// page over it is shown: only the one the user is looking at holds.
  bool get holdsOnlyWhileShown => false;

  DraftGuard? _guard;
  ModalRoute<Object?>? _route;

  bool _held() =>
      (_route?.isActive ?? true) &&
      (!holdsOnlyWhileShown ||
          TickerMode.getValuesNotifier(context).value.enabled) &&
      unsaved;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _route = ModalRoute.of(context);
    final guard = context
        .dependOnInheritedWidgetOfExactType<DraftGuardScope>()
        ?.guard;
    if (guard == _guard) return;
    _guard?._drafts.remove(_held);
    _guard = guard?.._drafts.add(_held);
  }

  @override
  void dispose() {
    _guard?._drafts.remove(_held);
    super.dispose();
  }
}

/// Holds for as long as [child] is open, for a dialog that can't say
/// whether its input was touched.
class DraftWhileOpen extends StatefulWidget {
  const DraftWhileOpen({super.key, required this.child});

  final Widget child;

  @override
  State<DraftWhileOpen> createState() => _DraftWhileOpenState();
}

class _DraftWhileOpenState extends State<DraftWhileOpen> with KeepsDraft {
  @override
  bool get unsaved => true;

  @override
  Widget build(BuildContext context) => widget.child;
}
