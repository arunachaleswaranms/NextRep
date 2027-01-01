import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../domain/focus_guard/focus_guard_service.dart';
import '../../domain/reminder/reminder_plan.dart';
import '../../domain/winter_arc/current_arc_service.dart';
import '../../domain/winter_arc/winter_arc_session.dart';
import '../../features/about/about_screen.dart';
import '../../features/arc_restart/delete_arc_screen.dart';
import '../../features/arc_restart/restart_screen.dart';
import '../../features/achievements/achievements_screen.dart';
import '../../features/backup/data_backup_screen.dart';
import '../../features/focus_guard/focus_guard_app_picker_screen.dart';
import '../../features/focus_guard/focus_guard_settings_screen.dart';
import '../../features/habit_setup/confirm_start_screen.dart';
import '../../features/habit_setup/habit_setup_screen.dart';
import '../../features/habit_setup/review_setup_screen.dart';
import '../../features/habit_setup/saved_setup_screen.dart';
import '../../features/habits/habits_screen.dart';
import '../../features/history/arc_history_screen.dart';
import '../../features/insights/insights_screen.dart';
import '../../features/journal/journal_screen.dart';
import '../../features/journey/journey_screen.dart';
import '../../features/new_arc/new_arc_screen.dart';
import '../../features/onboarding/onboarding_screen.dart';
import '../../features/reminders/hydration_coach_screen.dart';
import '../../features/reminders/reminder_settings_screen.dart';
import '../../features/review/weekly_review_screen.dart';
import '../../features/settings/settings_hub_screen.dart';
import '../../features/shell/active_shell.dart';
import '../../features/shell/unknown_page_screen.dart';
import '../../features/sound/sound_settings_screen.dart';
import '../../features/summary/summary_screen.dart';
import '../../features/today/today_screen.dart';
import '../app_restart.dart';
import '../arc_status.dart';
import '../dependencies.dart';
import '../open_water.dart';

abstract final class AppRoutes {
  static const onboarding = '/onboarding';

  /// Habit Setup: the editor of the arc in setup.
  static const habitSetup = '/setup';

  /// The saved-setup hub: the home of an arc in setup (launch, restore,
  /// Save for Later).
  static const savedSetup = '/setup/saved';

  /// Review Setup: read-only. Opened from the hub, or from Habit Setup
  /// ([reviewFromEditor], whose Edit Setup returns to the editor beneath).
  static const reviewSetup = '/setup/review';
  static const reviewFromEditor = '$reviewSetup?from=editor';

  /// Confirm & Start: the only screen that starts an arc in setup.
  static const confirmStart = '/setup/confirm';
  static const newArc = '/new-arc';

  // The active arc's tabs.
  static const today = '/today';
  static const habits = '/today/habits';
  static const journey = '/journey';
  static const journal = '/journal';
  static const history = '/history';

  /// The active arc's achievements.
  static const achievements = '/achievements';

  /// Arc History when no arc is running (outside the tab shell).
  static const arcs = '/arcs';

  /// The Settings hub (Phase 13D, spec § 7.2): every setting in one place,
  /// reachable in every state. Opening it changes nothing.
  static const settings = '/settings';

  static const reminders = '/settings/reminders';

  /// Hydration Coach's own screen (Phase 13D, spec § 2.23): on / off,
  /// style, active hours. The Reminders screen keeps a row to it.
  static const hydrationCoach = '/settings/hydration';

  /// Data & Backup: export, restore. Reachable in every state, including
  /// before the first arc (to restore on a new device).
  static const dataBackup = '/settings/data';

  /// Focus Guard (Android): application-level settings, reachable in every
  /// state, and its app picker.
  static const focusGuard = '/settings/focus-guard';
  static const focusGuardApps = '/settings/focus-guard/apps';

  /// Sound & Feedback (Phase 12G): completion sounds on or off and which
  /// set. App-level, reachable in every state; opening it writes nothing.
  static const soundSettings = '/settings/sound';

  /// About NextRep, with the manual update check. Reachable in every state;
  /// opening it contacts nothing.
  static const about = '/settings/about';

  /// On-device insights across every started arc.
  static const insights = '/insights';

  /// Restart with this setup (Phase 12F): the active arc ends early and a
  /// new Rolling arc starts on Day 1. Needs an active arc.
  static const restart = '/restart';

  /// [restart] for arc [sessionId], the arc the user was looking at.
  static String restartArc(int sessionId) => '$restart?arc=$sessionId';

  /// The typed-DELETE screen of finished arc [sessionId] (spec § 9.11);
  /// [afterRestart] when it follows a restart that chose "Delete my old
  /// Arc…" (Back and Keep it then go to Today).
  static String deleteArc(int sessionId, {bool afterRestart = false}) =>
      '/arc/$sessionId/delete${afterRestart ? '?after=restart' : ''}';

  /// A started arc by id: its summary, read-only. The home of a completed
  /// arc.
  static String arc(int sessionId) => '/arc/$sessionId';
  static String arcJourney(int sessionId) => '/arc/$sessionId/journey';
  static String arcJournal(int sessionId) => '/arc/$sessionId/journal';
  static String arcAchievements(int sessionId) =>
      '/arc/$sessionId/achievements';

  /// The active arc's Weekly Review of [week] (`1..13`), over Journey on
  /// the root navigator.
  static const journeyReview = '/journey/review';
  static String activeReview(int week) => '$journeyReview?week=$week';

  /// A started arc's Weekly Review of [week], read-only, bound to that arc.
  static String arcReview(int sessionId, int week) =>
      '/arc/$sessionId/review?week=$week';

  /// The `week` a review location asks for, or null when it is missing or
  /// not a plain number of one or two digits. A number outside `1..13`,
  /// or a week that can't be opened, is settled by the review itself
  /// (`ArcWeeks.resolve`): it never leads to an error page.
  static int? reviewWeekOf(Uri uri) {
    final String? raw;
    try {
      raw = uri.queryParameters['week'];
    } on FormatException {
      return null; // malformed percent-encoding
    }
    if (raw == null || !RegExp(r'^\d{1,2}$').hasMatch(raw)) return null;
    return int.parse(raw);
  }

  /// Where the app should open:
  ///
  /// 1. an arc in setup → the saved-setup hub (whatever else exists)
  /// 2. an active arc → Today
  /// 3. otherwise, after any finished (completed or ended) arc → the
  ///    latest one's summary
  /// 4. a first install → onboarding
  static String home(ArcResolution resolution) {
    if (resolution.setup != null) return savedSetup;
    if (resolution.active != null) return today;
    if (resolution.latestCompleted case final done?) return arc(done.id);
    return onboarding;
  }

  /// Where [session] opens, by its status.
  static String forSession(WinterArcSession? session) =>
      switch (session?.status) {
        null => onboarding,
        WinterArcStatus.setup => savedSetup,
        WinterArcStatus.active => today,
        // Finished history: read-only, opened on its summary.
        WinterArcStatus.completed || WinterArcStatus.ended => arc(session!.id),
      };

  /// Where a tapped reminder leads. Reminders only ever point at the active
  /// arc; a stale one (the arc has since completed, or a new one is in
  /// setup) falls back to [home] instead of a writable screen. A hydration
  /// nudge opens Today, where Water is logged; an unknown payload does too.
  /// Focus Guard's nudge ([focusGuardTapPayload]) opens Today as well, or
  /// [home] without an active arc, and so does the widget's "Open Water"
  /// ([openWaterTapPayload]).
  static String forReminder(String? payload, ArcResolution resolution) {
    if (resolution.active == null) return home(resolution);
    if (payload == focusGuardTapPayload || payload == openWaterTapPayload) {
      return today;
    }
    return switch (ReminderKind.fromPayload(payload)) {
      ReminderKind.reflection => journal,
      ReminderKind.daily || ReminderKind.hydration || null => today,
    };
  }

  /// Keeps the location consistent with the arcs:
  ///
  /// * the active-arc screens (tabs, achievements) need an active arc
  /// * onboarding, setup and New Arc aren't reachable while an arc runs
  /// * the hub, Review Setup and Confirm & Start need an arc in setup
  /// * the current arc is never shown as history (`/arc/:id`)
  /// * onboarding is only for a first install
  static String? redirect(ArcResolution? resolution, String location) {
    if (resolution == null) return null;
    bool under(String path) =>
        location == path || location.startsWith('$path/');

    final inActiveArc =
        under(today) ||
        under(journey) ||
        under(journal) ||
        under(history) ||
        under(achievements) ||
        under(restart);
    final viewedArc = _arcIdIn(location);
    if (location.startsWith('/arc/') && viewedArc == null) {
      return home(resolution); // malformed arc id
    }

    if (resolution.active != null) {
      if (under(onboarding) || under(habitSetup) || under(newArc)) {
        return today;
      }
      if (under(arcs)) return history;
      if (viewedArc == resolution.active!.id) return today;
      return null;
    }
    if (inActiveArc) return home(resolution);
    if (viewedArc != null && viewedArc == resolution.current?.id) {
      return home(resolution);
    }
    // Just after choosing an Arc: into the editor, not the hub.
    if (resolution.setup != null && (under(onboarding) || under(newArc))) {
      return habitSetup;
    }
    if (resolution.setup == null &&
        (under(savedSetup) || under(reviewSetup) || under(confirmStart))) {
      return home(resolution);
    }
    if (resolution.current == null &&
        !resolution.isEmpty &&
        (under(onboarding) || under(habitSetup))) {
      return home(resolution);
    }
    return null;
  }

  static int? _arcIdIn(String location) {
    final segments = Uri.parse(location).pathSegments;
    if (segments.length < 2 || segments.first != 'arc') return null;
    return int.tryParse(segments[1]);
  }
}

/// The payload of the tap that opened this run of the app's UI, or null.
///
/// A restart (after a restore) resolves the boot location again, but the
/// tap that cold-started the app only counts for the first launch. A
/// relaunch on the same engine (13E3) carries its own payload.
final launchPayloadProvider = Provider<String?>((ref) {
  final epoch = ref.watch(appEpochProvider);
  return epoch == 0
      ? ref.read(reminderLaunchPayloadProvider)
      : ref.read(appEpochProvider.notifier).launchPayloadFor(epoch);
});

/// The launch location, resolved once at startup after closing out an arc
/// that ended while the app was away. A reminder that cold-started the app
/// leads to its own (arc-checked) destination.
final bootLocationProvider = FutureProvider<String>((ref) async {
  final payload = ref.watch(launchPayloadProvider);
  ref.watch(appEpochProvider);
  final resolution = await ref.read(arcResolutionProvider.notifier).reconcile();
  return payload == null
      ? AppRoutes.home(resolution)
      : AppRoutes.forReminder(payload, resolution);
});

/// Onboarding, setup, New Arc and the history pages are plain routes. An
/// active arc lives in a [StatefulShellRoute] with one branch per
/// bottom-navigation tab. Full-screen flows opened from a tab (habit
/// editing, achievements, an arc from History) use the root navigator so
/// they cover the navigation bar. Every history page takes the arc's id
/// from its path and reloads that arc from storage. [resolution] drives the
/// lifecycle redirect.
GoRouter buildAppRouter({
  required String initialLocation,
  required ValueListenable<ArcResolution?> resolution,
}) {
  final rootKey = GlobalKey<NavigatorState>(debugLabel: 'root');
  int sessionIdOf(GoRouterState state) =>
      int.parse(state.pathParameters['sessionId']!);
  return GoRouter(
    navigatorKey: rootKey,
    initialLocation: initialLocation,
    refreshListenable: resolution,
    redirect: (context, state) =>
        AppRoutes.redirect(resolution.value, state.uri.path),
    // An unknown location (never a link the app builds itself) gets a
    // calm page with a way home, never go_router's exception text.
    errorBuilder: (context, state) => const UnknownPageScreen(),
    routes: [
      GoRoute(
        path: AppRoutes.onboarding,
        builder: (context, state) => const OnboardingScreen(),
      ),
      GoRoute(
        path: AppRoutes.habitSetup,
        builder: (context, state) => const HabitSetupScreen(),
      ),
      // Top-level, not nested under /setup: the hub is a home (back leaves
      // the app), and Review / Confirm are pushed over whatever opened them.
      GoRoute(
        path: AppRoutes.savedSetup,
        builder: (context, state) => const SavedSetupScreen(),
      ),
      GoRoute(
        path: AppRoutes.reviewSetup,
        builder: (context, state) => ReviewSetupScreen(
          fromEditor: state.uri.queryParameters['from'] == 'editor',
        ),
      ),
      GoRoute(
        path: AppRoutes.confirmStart,
        builder: (context, state) => const ConfirmStartScreen(),
      ),
      GoRoute(
        path: AppRoutes.newArc,
        builder: (context, state) => const NewArcScreen(),
      ),
      GoRoute(
        path: AppRoutes.achievements,
        builder: (context, state) => const AchievementsScreen(),
      ),
      GoRoute(
        path: AppRoutes.arcs,
        builder: (context, state) => const ArcHistoryScreen(standalone: true),
      ),
      GoRoute(
        path: AppRoutes.settings,
        builder: (context, state) => const SettingsHubScreen(),
      ),
      GoRoute(
        path: AppRoutes.reminders,
        builder: (context, state) => const ReminderSettingsScreen(),
      ),
      GoRoute(
        path: AppRoutes.hydrationCoach,
        builder: (context, state) => const HydrationCoachScreen(),
      ),
      GoRoute(
        path: AppRoutes.soundSettings,
        builder: (context, state) => const SoundSettingsScreen(),
      ),
      GoRoute(
        path: AppRoutes.dataBackup,
        builder: (context, state) => const DataBackupScreen(),
      ),
      GoRoute(
        path: AppRoutes.focusGuard,
        builder: (context, state) => const FocusGuardSettingsScreen(),
        routes: [
          GoRoute(
            path: 'apps',
            builder: (context, state) => const FocusGuardAppPickerScreen(),
          ),
        ],
      ),
      GoRoute(
        path: AppRoutes.about,
        builder: (context, state) => const AboutScreen(),
      ),
      GoRoute(
        path: AppRoutes.insights,
        builder: (context, state) => const InsightsScreen(),
      ),
      GoRoute(
        path: '/arc/:sessionId',
        builder: (context, state) =>
            SummaryScreen(sessionId: sessionIdOf(state)),
        routes: [
          GoRoute(
            path: 'journey',
            builder: (context, state) =>
                JourneyScreen(sessionId: sessionIdOf(state)),
          ),
          GoRoute(
            path: 'journal',
            builder: (context, state) =>
                JournalScreen(sessionId: sessionIdOf(state)),
          ),
          GoRoute(
            path: 'achievements',
            builder: (context, state) =>
                AchievementsScreen(sessionId: sessionIdOf(state)),
          ),
          GoRoute(
            path: 'review',
            builder: (context, state) => WeeklyReviewScreen(
              sessionId: sessionIdOf(state),
              requestedWeek: AppRoutes.reviewWeekOf(state.uri),
            ),
          ),
          GoRoute(
            path: 'delete',
            builder: (context, state) => DeleteArcScreen(
              sessionId: sessionIdOf(state),
              afterRestart: state.uri.queryParameters['after'] == 'restart',
            ),
          ),
        ],
      ),
      GoRoute(
        path: AppRoutes.restart,
        builder: (context, state) => RestartScreen(
          // The arc the entry point showed; without one, the active arc
          // (the redirect guarantees there is one when this opens).
          sessionId:
              int.tryParse(state.uri.queryParameters['arc'] ?? '') ??
              resolution.value?.active?.id ??
              -1,
        ),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) =>
            ActiveShell(navigationShell: navigationShell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.today,
                builder: (context, state) => const TodayScreen(),
                routes: [
                  GoRoute(
                    path: 'habits',
                    parentNavigatorKey: rootKey,
                    builder: (context, state) => const HabitsScreen(),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.journey,
                builder: (context, state) => const JourneyScreen(),
                routes: [
                  GoRoute(
                    path: 'review',
                    parentNavigatorKey: rootKey,
                    builder: (context, state) => WeeklyReviewScreen(
                      requestedWeek: AppRoutes.reviewWeekOf(state.uri),
                    ),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.journal,
                builder: (context, state) => const JournalScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.history,
                builder: (context, state) => const ArcHistoryScreen(),
              ),
            ],
          ),
        ],
      ),
    ],
  );
}
