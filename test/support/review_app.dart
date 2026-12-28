import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:nextrep/app/app.dart';
import 'package:nextrep/app/dependencies.dart';
import 'package:nextrep/app/router/app_router.dart';
import 'package:nextrep/core/database/app_database.dart';
import 'package:nextrep/data/github_release_feed.dart';
import 'package:nextrep/domain/achievement/achievement_repository.dart';
import 'package:nextrep/domain/focus_guard/focus_guard_platform.dart';
import 'package:nextrep/domain/progress/progress_repository.dart';
import 'package:nextrep/domain/winter_arc/winter_arc_repository.dart';

import 'fakes.dart';
import 'updates.dart';

/// The whole app (real router, real Drift repositories over [db]) opened
/// at [route], with platform services faked as in the Phase 11E layout
/// sweep: no notification, Focus Guard or network access. All synthetic.
/// A test that needs another Focus Guard platform (Phase 13C: Focus Guard
/// on, or unsupported) passes it as [focusGuard]; one that counts what is
/// scheduled (Phase 13H H4) passes its own [reminders].
Widget reviewApp(
  AppDatabase db,
  FakeClock clock,
  String route, {
  ProgressRepository? progress,
  WinterArcRepository? sessions,
  AchievementRepository? achievements,
  FocusGuardPlatform? focusGuard,
  FakeReminderScheduler? reminders,
  List<Override> overrides = const [],
}) => reviewScope(
  db,
  clock,
  progress: progress,
  sessions: sessions,
  achievements: achievements,
  focusGuard: focusGuard,
  reminders: reminders,
  overrides: [
    bootLocationProvider.overrideWith((ref) async => route),
    ...overrides,
  ],
  child: const NextRepApp(),
);

/// [reviewApp]'s providers around [child] (Phase 13E2: actions run from a
/// bare `WidgetRef`, without the router).
Widget reviewScope(
  AppDatabase db,
  FakeClock clock, {
  required Widget child,
  ProgressRepository? progress,
  WinterArcRepository? sessions,
  AchievementRepository? achievements,
  FocusGuardPlatform? focusGuard,
  FakeReminderScheduler? reminders,
  List<Override> overrides = const [],
}) => ProviderScope(
  overrides: [
    appDatabaseProvider.overrideWithValue(db),
    clockProvider.overrideWithValue(clock),
    ambientMotionProvider.overrideWithValue(false),
    reminderSchedulerProvider.overrideWithValue(
      reminders ?? FakeReminderScheduler(granted: false),
    ),
    focusGuardPlatformProvider.overrideWithValue(
      focusGuard ??
          (FakeFocusGuardPlatform(access: UsageAccess.notGranted)
            ..nudges = false),
    ),
    focusGuardSchedulerProvider.overrideWithValue(
      FakeFocusGuardBackgroundScheduler(),
    ),
    releaseFeedProvider.overrideWithValue(
      GitHubReleaseFeed(client: FakeGitHubClient.new),
    ),
    installedAppSourceProvider.overrideWithValue(FakeInstalledAppSource()),
    externalLinksProvider.overrideWithValue(FakeExternalLinks()),
    if (progress != null)
      progressRepositoryProvider.overrideWithValue(progress),
    if (sessions != null)
      winterArcRepositoryProvider.overrideWithValue(sessions),
    if (achievements != null)
      achievementRepositoryProvider.overrideWithValue(achievements),
    ...overrides,
  ],
  retry: (_, _) => null,
  child: child,
);
