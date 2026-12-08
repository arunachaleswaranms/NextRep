import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../shared/widgets/winter_focus_ring.dart';

/// Bottom navigation for an active Winter Arc. Each tab keeps its own
/// navigation stack and state while another tab is shown.
class ActiveShell extends StatelessWidget {
  const ActiveShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  void _select(BuildContext context, int index) {
    // Feedback such as "+15 XP · Undo" belongs to the tab that showed it.
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    navigationShell.goBranch(
      index,
      // Tapping the current tab again returns it to its first page.
      initialLocation: index == navigationShell.currentIndex,
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: navigationShell,
    bottomNavigationBar: NavigationBar(
      selectedIndex: navigationShell.currentIndex,
      onDestinationSelected: (index) => _select(context, index),
      // Each tab shows keyboard focus as a ring round its indicator (R3);
      // the bar's own focus tint is about 1.3:1.
      destinations: const [
        NavigationDestination(
          icon: _TabIcon(Icons.today_outlined),
          selectedIcon: _TabIcon(Icons.today_rounded),
          label: 'Today',
        ),
        NavigationDestination(
          icon: _TabIcon(Icons.terrain_outlined),
          selectedIcon: _TabIcon(Icons.terrain_rounded),
          label: 'Journey',
        ),
        NavigationDestination(
          icon: _TabIcon(Icons.edit_note_outlined),
          selectedIcon: _TabIcon(Icons.edit_note_rounded),
          label: 'Journal',
        ),
        NavigationDestination(
          icon: _TabIcon(Icons.history_outlined),
          selectedIcon: _TabIcon(Icons.history_rounded),
          label: 'History',
        ),
      ],
    ),
  );
}

/// A tab's icon in a box the size of the bar's indicator (64 × 32, the
/// Material 3 value), ringed while its tab has keyboard focus (R3). The
/// box is the same size focused or not, so nothing moves.
class _TabIcon extends StatelessWidget {
  const _TabIcon(this.icon);

  final IconData icon;

  static const Size indicator = Size(64, 32);

  @override
  Widget build(BuildContext context) => WinterEnclosingFocusRing(
    builder: (context, ring) => SizedBox.fromSize(
      size: indicator,
      child: DecoratedBox(
        decoration: ShapeDecoration(
          shape: StadiumBorder(side: ring ?? BorderSide.none),
        ),
        child: Center(child: Icon(icon)),
      ),
    ),
  );
}
