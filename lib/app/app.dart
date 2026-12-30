import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/errors/app_failure.dart';
import '../core/errors/error_reporter.dart';
import '../domain/winter_arc/current_arc_service.dart';
import '../features/achievements/achievements_controller.dart';
import '../features/arc_widget/arc_widget_platform.dart';
import '../features/arc_widget/arc_widget_snapshot.dart';
import '../features/celebration/celebration_overlay.dart';
import '../shared/widgets/failure_view.dart';
import '../shared/widgets/loading_view.dart';
import '../shared/widgets/winter_background.dart';
import 'app_restart.dart';
import 'arc_refresh.dart';
import 'arc_status.dart';
import 'day_change.dart';
import 'dependencies.dart';
import 'draft_guard.dart';
import 'open_water.dart';
import 'router/app_router.dart';
import 'theme/winter_theme.dart';
import 'theme/winter_tokens.dart';

/// The themes, built once. A theme holds state-resolving closures, so two
/// builds are never equal; rebuilding it on every app rebuild would make
/// MaterialApp's AnimatedTheme animate between identical-looking themes.
final _theme = buildWinterTheme();
final _highContrastTheme = buildWinterTheme(WinterColors.highContrast);

class NextRepApp extends ConsumerWidget {
  const NextRepApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final epoch = ref.watch(appEpochProvider);
    final boot = ref.watch(bootLocationProvider);
    // While the boot location is (re)computed nothing is routed: after a
    // restore the old router and its screens are gone before the new ones
    // read the restored data.
    if (boot.isLoading) {
      return const _StatusApp(child: LoadingView());
    }
    return switch (boot) {
      AsyncData(:final value) => _RoutedApp(
        key: ValueKey(epoch),
        initialLocation: value,
      ),
      AsyncError(:final error, :final stackTrace) => _StatusApp(
        child: _BootFailure(failure: toAppFailure(error, stackTrace)),
      ),
      _ => const _StatusApp(child: LoadingView()),
    };
  }
}

/// Owns the router for the app's lifetime. The boot location is only used
/// as the initial location; later navigation is driven by the features, by
/// the arc resolution (a close-out redirects to the summary), and by tapped
/// reminders.
///
/// It also keeps the pending reminders in line with the arcs: after launch,
/// on resume, whenever the active arc changes (started, closed, or a new
/// one) and after every persisted change to it (Water logged or undone,
/// Minimum Day on or off, a habit edit), which is what Hydration Coach
/// paces against. While the app is in the foreground it moves every screen
/// to the new day at local midnight.
///
/// Focus Guard's background check is reconciled after launch (including
/// the relaunch after a restore) and on resume, when Usage Access may have
/// been granted or revoked in system settings. Settings changes reconcile
/// it themselves.
///
/// Beside those hooks it asks the Arc Progress widget's coordinator to
/// republish its snapshot (ANDROID_WIDGET_SPEC § 5.4): at launch (and the
/// relaunch after a restore), on every arc resolution change, after every
/// persisted change to the active arc (`arcRefreshProvider`), after an arc
/// is deleted (`arcsChangedProvider`), on resume, when the app goes to the
/// background, and at local midnight while open. Each is only a request;
/// the coordinator builds the snapshot inside its own job by calling the
/// builder registered here, which reads storage through the same read
/// models as Today. No domain service knows about widgets.
class _RoutedApp extends ConsumerStatefulWidget {
  const _RoutedApp({super.key, required this.initialLocation});

  final String initialLocation;

  @override
  ConsumerState<_RoutedApp> createState() => _RoutedAppState();
}

class _RoutedAppState extends ConsumerState<_RoutedApp> {
  late final _resolution = ValueNotifier<ArcResolution?>(
    ref.read(arcResolutionProvider),
  );
  late final GoRouter _router = buildAppRouter(
    initialLocation: widget.initialLocation,
    resolution: _resolution,
  );
  late final AppLifecycleListener _lifecycle;
  late final DayChangeTicker _dayChange = DayChangeTicker(
    clock: ref.read(clockProvider),
    onDayChanged: _onDayChanged,
  );
  final _messenger = GlobalKey<ScaffoldMessengerState>();
  late final ArcWidgetPlatform _widgets = ref.read(arcWidgetPlatformProvider);
  StreamSubscription<String?>? _taps;

  @override
  void initState() {
    super.initState();
    ref.listenManual(arcResolutionProvider, (previous, next) {
      _resolution.value = next;
      if (previous?.active?.id != next?.active?.id) _syncReminders();
      _widgets.requestPublish('arcResolution');
    });
    ref.listenManual(arcRefreshProvider, (_, _) {
      _syncReminders();
      _widgets.requestPublish('arcRefresh');
    });
    ref.listenManual(
      arcsChangedProvider,
      (_, _) => _widgets.requestPublish('arcsChanged'),
    );
    _lifecycle = AppLifecycleListener(
      onResume: () {
        _dayChange.start();
        unawaited(_onResume());
      },
      onPause: () {
        _dayChange.stop();
        _widgets.requestPublish('pause');
      },
    );
    _taps = ref.read(reminderTapsProvider).listen(_openReminder);
    _revealWater(ref.read(launchPayloadProvider), widget.initialLocation);
    _dayChange.start();
    _syncReminders();
    _syncFocusGuard();
    // The coordinator asks this app for snapshots from now on; the newest
    // routed app (after a restore) replaces an older one.
    _widgets.builder = _buildWidgetSnapshot;
    _widgets.requestPublish('launch');
    // Backfills achievements a newer catalog added, for every started arc,
    // even when no screen that reconciles (Today, Journey) opens first.
    unawaited(ref.read(achievementSyncProvider).run());
    WidgetsBinding.instance.addPostFrameCallback((_) => _showNotice());
  }

  /// Shows the message left by the action that restarted the app (e.g. a
  /// restore), once.
  void _showNotice() {
    if (!mounted) return;
    final notice = ref.read(appNoticeProvider.notifier).take();
    if (notice == null) return;
    _messenger.currentState?.showSnackBar(SnackBar(content: Text(notice)));
  }

  /// The Arc Progress widget's snapshot, built from storage when the
  /// coordinator's publish job asks for it.
  Future<String> _buildWidgetSnapshot() async => ArcWidgetSnapshot.encode(
    await ref.read(arcWidgetSnapshotServiceProvider).build(),
  );

  @override
  void dispose() {
    // A restore's relaunch mounts the next routed app before this one is
    // disposed: only detach the builder if it is still this one's.
    if (_widgets.builder == _buildWidgetSnapshot) _widgets.builder = null;
    unawaited(_taps?.cancel());
    _dayChange.stop();
    _lifecycle.dispose();
    _router.dispose();
    _resolution.dispose();
    super.dispose();
  }

  /// Closes out an arc that ended while the app was in the background, on
  /// any screen, then re-plans reminders (the date or time zone may have
  /// changed).
  Future<void> _onResume() async {
    try {
      await ref.read(arcResolutionProvider.notifier).reconcile();
    } catch (error, stackTrace) {
      ErrorReporter.report(toAppFailure(error, stackTrace), context: 'resume');
    }
    if (mounted) await _syncReminders();
    if (mounted) await _syncFocusGuard();
    if (mounted) _widgets.requestPublish('resume');
  }

  /// Local midnight passed with the app open: close out an arc that has
  /// just ended, then have every screen re-read the new day.
  Future<void> _onDayChanged() async {
    await _onResume();
    if (!mounted) return;
    ref.read(arcRefreshProvider.notifier).changed();
    ref.read(dayChangedProvider.notifier).changed();
    _widgets.requestPublish('midnight');
  }

  /// A reminder, a Focus Guard nudge or the widget's "Open Water" was
  /// tapped while the app was running. Its destination is resolved against
  /// the arcs as they are now, so a stale one never opens a writable screen
  /// of an arc that has closed.
  ///
  /// "Open Water" never takes the user away from unsaved input or a save in
  /// flight ([DraftGuard]): it is dropped, not kept for later. Asked again
  /// after the arcs are read, as an editor can open meanwhile.
  Future<void> _openReminder(String? payload) async {
    if (_keepsEditor(payload)) return;
    try {
      final resolution = await ref
          .read(arcResolutionProvider.notifier)
          .reconcile();
      if (!mounted || _keepsEditor(payload)) return;
      final location = AppRoutes.forReminder(payload, resolution);
      _router.go(location);
      _revealWater(payload, location);
    } catch (error, stackTrace) {
      ErrorReporter.report(
        toAppFailure(error, stackTrace),
        context: 'reminders',
      );
    }
  }

  bool _keepsEditor(String? payload) =>
      payload == openWaterTapPayload && ref.read(draftGuardProvider).isHeld;

  /// "Open Water" that leads to Today brings its Water card into view, once.
  /// Without an active arc it leads home, and nothing is left waiting.
  void _revealWater(String? payload, String location) {
    if (payload == openWaterTapPayload && location == AppRoutes.today) {
      ref.read(waterRevealProvider).request();
    }
  }

  /// Best effort: reminders are secondary, so a failure is reported and
  /// the next launch, resume or change tries again.
  Future<void> _syncReminders() async {
    try {
      await ref.read(reminderServiceProvider).reconcile();
    } catch (error, stackTrace) {
      ErrorReporter.report(
        toAppFailure(error, stackTrace),
        context: 'reminders',
      );
    }
  }

  /// Best effort, like reminders: never prompts or opens settings, and the
  /// background check re-reads everything on each run anyway.
  Future<void> _syncFocusGuard() async {
    try {
      await ref.read(focusGuardServiceProvider).reconcile();
    } catch (error, stackTrace) {
      ErrorReporter.report(
        toAppFailure(error, stackTrace),
        context: 'focus_guard',
      );
    }
  }

  @override
  Widget build(BuildContext context) => MaterialApp.router(
    title: 'NextRep',
    debugShowCheckedModeBanner: false,
    theme: _theme,
    // The platform's high-contrast setting: opaque cards and ≥ 3:1
    // borders (spec § 4.1). Dark in both slots: the app is dark only.
    highContrastTheme: _highContrastTheme,
    highContrastDarkTheme: _highContrastTheme,
    routerConfig: _router,
    scaffoldMessengerKey: _messenger,
    // Perfect Day, level-up and achievement cards, one at a time, above
    // every route.
    builder: (context, child) => DraftGuardScope(
      guard: ref.read(draftGuardProvider),
      child: CelebrationOverlay(child: child!),
    ),
  );
}

class _StatusApp extends StatelessWidget {
  const _StatusApp({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'NextRep',
    debugShowCheckedModeBanner: false,
    theme: _theme,
    highContrastTheme: _highContrastTheme,
    highContrastDarkTheme: _highContrastTheme,
    home: Scaffold(body: WinterBackground(child: child)),
  );
}

class _BootFailure extends ConsumerStatefulWidget {
  const _BootFailure({required this.failure});

  final AppFailure failure;

  @override
  ConsumerState<_BootFailure> createState() => _BootFailureState();
}

class _BootFailureState extends ConsumerState<_BootFailure> {
  @override
  void initState() {
    super.initState();
    ErrorReporter.report(widget.failure, context: 'boot');
  }

  @override
  Widget build(BuildContext context) => FailureView(
    failure: widget.failure,
    onRetry: () => ref.invalidate(bootLocationProvider),
  );
}
