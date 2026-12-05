import 'package:flutter/material.dart';

import '../../app/theme/winter_tokens.dart';
import 'winter_background.dart';

/// The frame of a pushed screen (spec § 4.3): one transparent app bar with
/// one title, the Winter scene behind, and a scrolling column of
/// [children] kept to the content width, with the screen's gutter, the
/// system insets on every side (portrait and landscape) and room at the
/// bottom for the navigation bar.
///
/// It is a foundation for Phases 13C and 13D; it changes no screen by
/// itself.
class WinterPageScaffold extends StatelessWidget {
  const WinterPageScaffold({
    super.key,
    required this.title,
    required this.children,
    this.actions = const [],
    this.dense = false,
    this.controller,
  });

  /// The screen's one title (no repeated eyebrow above the content).
  final String title;
  final List<Widget> children;

  /// App bar actions, e.g. a `ContextualHelpButton`.
  final List<Widget> actions;

  /// The tab screens' 16 dp gutter instead of the pushed screens' 24 dp.
  final bool dense;
  final ScrollController? controller;

  @override
  Widget build(BuildContext context) {
    final gutter = dense
        ? WinterSpacing.gutterDense
        : WinterSpacing.gutterComfortable;
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: Text(title),
        actions: actions,
      ),
      body: WinterBackground(
        child: SafeArea(
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: WinterLayout.contentMaxWidth,
              ),
              child: ListView(
                controller: controller,
                padding: EdgeInsets.fromLTRB(
                  gutter,
                  WinterSpacing.sm,
                  gutter,
                  WinterSpacing.lg,
                ),
                children: children,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
