import 'package:flutter/material.dart';

import '../../app/theme/winter_tokens.dart';

/// Where an inline spinner stands, which sets its size (spec § 4.4).
enum LoadingSize {
  /// Inside a button: 20 dp.
  button,

  /// For an area such as a sheet or a section: 32 dp.
  area,
}

/// A screen (or section) that is still reading from storage. Labelled, so
/// a screen reader announces it instead of an unnamed progress bar.
class LoadingView extends StatelessWidget {
  /// Centred in the space it is given, in the theme's default size.
  const LoadingView({super.key, this.label = 'Loading'}) : size = null;

  /// A spinner of a fixed size for sheets, sections and buttons: 20 dp in
  /// a button, 32 dp for an area, with the app's one stroke width.
  const LoadingView.inline({
    super.key,
    this.label = 'Loading',
    LoadingSize this.size = LoadingSize.area,
  });

  /// What is loading, spoken by screen readers.
  final String label;

  /// The inline spinner's size; null for the centred, default-size one.
  final LoadingSize? size;

  @override
  Widget build(BuildContext context) {
    final size = this.size;
    if (size == null) {
      return Center(child: CircularProgressIndicator(semanticsLabel: label));
    }
    return SizedBox.square(
      dimension: switch (size) {
        LoadingSize.button => WinterSizes.buttonSpinner,
        LoadingSize.area => WinterSizes.areaSpinner,
      },
      child: CircularProgressIndicator(
        strokeWidth: WinterSizes.spinnerStroke,
        semanticsLabel: label,
      ),
    );
  }
}
