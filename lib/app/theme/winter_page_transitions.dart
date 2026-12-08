import 'package:flutter/material.dart';

/// Route transitions that follow the platform's reduced-motion setting
/// (Phase 13C motion addendum).
///
/// Each platform keeps Flutter's own default transition, unchanged: this
/// builder only delegates to it. When the user has asked the platform to
/// remove animations, a new page appears in place instead of sliding,
/// fading or zooming in. Nothing else changes: the route, its duration, its
/// back behaviour and the manifest (predictive back stays as configured,
/// off) are the defaults.
class WinterPageTransitionsBuilder extends PageTransitionsBuilder {
  const WinterPageTransitionsBuilder(this.platform);

  final TargetPlatform platform;

  /// Flutter's default transition for [platform].
  PageTransitionsBuilder get _default =>
      const PageTransitionsTheme().builders[platform] ??
      const ZoomPageTransitionsBuilder();

  /// The default builders, each wrapped.
  static Map<TargetPlatform, PageTransitionsBuilder> get all => {
    for (final platform in TargetPlatform.values)
      platform: WinterPageTransitionsBuilder(platform),
  };

  static bool _reduced(BuildContext context) =>
      MediaQuery.maybeDisableAnimationsOf(context) ?? false;

  @override
  Duration get transitionDuration => _default.transitionDuration;

  @override
  Duration get reverseTransitionDuration => _default.reverseTransitionDuration;

  @override
  DelegatedTransitionBuilder? get delegatedTransition {
    final delegated = _default.delegatedTransition;
    if (delegated == null) return null;
    return (context, animation, secondaryAnimation, allowSnapshotting, child) =>
        _reduced(context)
        ? child
        : delegated(
            context,
            animation,
            secondaryAnimation,
            allowSnapshotting,
            child,
          );
  }

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) => _reduced(context)
      ? child
      : _default.buildTransitions(
          route,
          context,
          animation,
          secondaryAnimation,
          child,
        );
}
