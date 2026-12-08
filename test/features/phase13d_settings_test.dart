import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nextrep/app/app.dart';
import 'package:nextrep/app/dependencies.dart';
import 'package:nextrep/app/router/app_router.dart';
import 'package:nextrep/app/theme/winter_theme.dart';
import 'package:nextrep/core/errors/action_result.dart';
import 'package:nextrep/core/errors/app_failure.dart';
import 'package:nextrep/core/time/local_date.dart';
import 'package:nextrep/data/drift_feedback_preferences_repository.dart';
import 'package:nextrep/data/drift_focus_guard_settings_repository.dart';
import 'package:nextrep/data/drift_reminder_preferences_repository.dart';
import 'package:nextrep/data/github_release_feed.dart';
import 'package:nextrep/domain/feedback/feedback_preferences.dart';
import 'package:nextrep/domain/focus_guard/focus_guard_platform.dart';
import 'package:nextrep/domain/focus_guard/focus_guard_service.dart';
import 'package:nextrep/domain/focus_guard/focus_guard_settings.dart';
import 'package:nextrep/domain/reminder/reminder_preferences.dart';
import 'package:nextrep/domain/update/installed_app.dart';
import 'package:nextrep/domain/winter_arc/winter_arc_service.dart';
import 'package:nextrep/features/about/about_screen.dart';
import 'package:nextrep/features/backup/data_backup_screen.dart';
import 'package:nextrep/features/focus_guard/focus_guard_settings_screen.dart';
import 'package:nextrep/features/habit_setup/saved_setup_screen.dart';
import 'package:nextrep/features/history/arc_history_screen.dart';
import 'package:nextrep/features/reminders/active_hours_sheet.dart';
import 'package:nextrep/features/reminders/hydration_coach_screen.dart';
import 'package:nextrep/features/reminders/notification_rationale.dart';
import 'package:nextrep/features/reminders/reminder_settings_screen.dart';
import 'package:nextrep/features/settings/settings_hub_screen.dart';
import 'package:nextrep/features/sound/sound_settings_screen.dart';
import 'package:nextrep/features/summary/summary_screen.dart';
import 'package:nextrep/features/today/today_screen.dart';
import 'package:nextrep/shared/widgets/contextual_help.dart';
import 'package:nextrep/shared/widgets/settings_rows.dart';

import '../support/arcs.dart';
import '../support/fakes.dart';
import '../support/pause_support.dart';
import '../support/review_db.dart';
import '../support/sound_fakes.dart';
import '../support/ui.dart';
import '../support/updates.dart';

/// Phase 13D (D1–D11): the Settings hub and its entry points, the
/// notification rationale, Hydration Coach and its active-hours sheet,
/// and Focus Guard's guided setup (J1–J5), over the real router, services
/// and Drift. All data is synthetic; every platform service is a fake that
/// records what was asked of it.

final _day1 = LocalDate(2028, 1, 5);
LocalDate _d(int n) => _day1.addDays(n - 1);
const _video = 'org.example.video';

/// The conditional rationale (F1): never a promise of a prompt.
const _askRationale = NotificationCopy.rationaleAndroid;

/// No wording on screen promises that the system will ask.
void _expectNoPromise() {
  expect(find.textContaining('will ask'), findsNothing);
  expect(find.textContaining('will be asked'), findsNothing);
}

/// The fakes behind one launch: each records what the app asked of it.
final class _Env {
  _Env(this.app);

  final TestApp app;
  final scheduler = FakeReminderScheduler(granted: false, grant: false);
  FocusGuardPlatform focusGuard = FakeFocusGuardPlatform(
    access: UsageAccess.notGranted,
  )..nudges = false;
  final background = FakeFocusGuardBackgroundScheduler();
  final github = FakeGitHubClient();
  FakeSystemSettings settings = FakeSystemSettings();
  final player = FakeSoundPlayer();
  final haptics = <Object?>[];

  FakeFocusGuardPlatform get fakeFocusGuard =>
      focusGuard as FakeFocusGuardPlatform;

  Widget widget(String route) => ProviderScope(
    overrides: [
      appDatabaseProvider.overrideWithValue(app.db),
      clockProvider.overrideWithValue(app.clock),
      ambientMotionProvider.overrideWithValue(false),
      reminderSchedulerProvider.overrideWithValue(scheduler),
      focusGuardPlatformProvider.overrideWithValue(focusGuard),
      focusGuardSchedulerProvider.overrideWithValue(background),
      releaseFeedProvider.overrideWithValue(
        GitHubReleaseFeed(client: () => github),
      ),
      installedAppSourceProvider.overrideWithValue(FakeInstalledAppSource()),
      externalLinksProvider.overrideWithValue(FakeExternalLinks()),
      systemSettingsProvider.overrideWithValue(settings),
      soundPlayerProvider.overrideWithValue(player),
      bootLocationProvider.overrideWith((ref) async => route),
    ],
    retry: (_, _) => null,
    child: const NextRepApp(),
  );
}

TestApp _newApp() {
  final db = memoryDatabase();
  addTearDown(db.close);
  return TestApp(db, FakeClock(DateTime(2028, 1, 5, 9)));
}

void _phone(WidgetTester tester) {
  tester.view
    ..physicalSize = const Size(1080, 2400)
    ..devicePixelRatio = 3;
  addTearDown(tester.view.reset);
}

Future<_Env> _launch(WidgetTester tester, _Env env, String route) async {
  tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
    SystemChannels.platform,
    (call) async {
      if (call.method == 'HapticFeedback.vibrate') env.haptics.add(call);
      return null;
    },
  );
  addTearDown(
    () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      null,
    ),
  );
  await tester.pumpWidget(env.widget(route));
  await tester.pumpAndSettle();
  await clearCelebrations(tester);
  return env;
}

Future<void> _close(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 5));
}

Future<void> _back(WidgetTester tester) async {
  await tester.binding.handlePopRoute();
  await tester.pumpAndSettle();
}

Future<void> _resume(WidgetTester tester) async {
  for (final state in [
    AppLifecycleState.inactive,
    AppLifecycleState.hidden,
    AppLifecycleState.paused,
    AppLifecycleState.hidden,
    AppLifecycleState.inactive,
    AppLifecycleState.resumed,
  ]) {
    tester.binding.handleAppLifecycleStateChanged(state);
  }
  await tester.pumpAndSettle();
}

/// The hub's row for [title], inside the hub.
Finder _row(String title) => find.descendant(
  of: find.byType(SettingsHubScreen),
  matching: find.text(title),
);

/// The status line under the hub's row for [title] (its last text), or
/// null when the row has only its title (and, for Focus Guard, its
/// description).
String? _statusOf(WidgetTester tester, String title) {
  final row = find.ancestor(
    of: _row(title),
    matching: find.byType(SettingsNavRow),
  );
  final texts = [
    for (final t in tester.widgetList<Text>(
      find.descendant(of: row.first, matching: find.byType(Text)),
    ))
      t.data,
  ];
  return texts.length > 1 ? texts.last : null;
}

Future<void> _storeReminders(
  TestApp app,
  ReminderPreferences Function(ReminderPreferences p) change,
) async {
  final store = DriftReminderPreferencesRepository(app.db);
  await store.save(change(await store.load()), at: app.clock.now());
}

Future<void> _storeFocusGuard(TestApp app, FocusGuardSettings settings) =>
    DriftFocusGuardSettingsRepository(app.db)
        .save(settings, at: app.clock.now());

void main() {
  group('D1: the Settings hub', () {
    // Each origin: how to get there, and what Back must return to.
    final origins =
        <
          String,
          ({
            Future<String> Function(TestApp app) seed,
            Future<void> Function(WidgetTester tester) open,
            Type screen,
          })
        >{
          'active Today': (
            seed: (app) async {
              await startRolling(app, _day1);
              return AppRoutes.today;
            },
            open: openSettingsHub,
            screen: TodayScreen,
          ),
          'paused Today': (
            seed: (app) async {
              final arc = await startRolling(app, _day1);
              await liveDays(app, _d(1), _d(2));
              await pauseServiceOf(app)
                  .pause(sessionId: arc.id, frozenFrom: _d(3));
              at(app, _d(4));
              return AppRoutes.today;
            },
            open: openSettingsHub,
            screen: TodayScreen,
          ),
          'Arc History (History tab)': (
            seed: (app) async {
              await startRolling(app, _day1);
              return AppRoutes.history;
            },
            open: openSettingsHub,
            screen: ArcHistoryScreen,
          ),
          'home Summary (a finished Arc, none running)': (
            seed: (app) async {
              final arc = await runFirstArc(app, start: DateTime(2027, 7, 1));
              return AppRoutes.arc(arc.id);
            },
            open: openSettingsHub,
            screen: SummaryScreen,
          ),
          'historical Summary (from Arc History, another Arc running)': (
            seed: (app) async {
              final first = await runFirstArc(app, start: DateTime(2027, 7, 1));
              await app.winterArc.startNewArc(NewArcBaseline.reuseLast);
              await app.winterArc.startWinterArc();
              return AppRoutes.arc(first.id);
            },
            open: openSettingsHub,
            screen: SummaryScreen,
          ),
          'saved setup (its one Settings row)': (
            seed: (app) async {
              await app.winterArc.beginSetup();
              return AppRoutes.savedSetup;
            },
            open: (tester) async {
              await tapShown(tester, find.text('Settings'));
              expect(find.byType(SettingsHubScreen), findsOneWidget);
            },
            screen: SavedSetupScreen,
          ),
        };

    for (final MapEntry(key: name, value: origin) in origins.entries) {
      testWidgets('$name: one tap opens the hub; Back returns', (tester) async {
        _phone(tester);
        final env = _Env(_newApp());
        final route = await origin.seed(env.app);
        await _launch(tester, env, route);
        expect(find.byType(origin.screen), findsOneWidget, reason: name);
        await origin.open(tester);
        expect(find.text('About NextRep'), findsWidgets);
        await _back(tester);
        expect(find.byType(origin.screen), findsOneWidget, reason: name);
        expect(find.byType(SettingsHubScreen), findsNothing);
        await _close(tester);
      });
    }

    testWidgets('History has one Settings action (its four header buttons '
        'are gone) and keeps Insights', (tester) async {
      _phone(tester);
      final env = _Env(_newApp());
      await startRolling(env.app, _day1);
      await liveDays(env.app, _d(1), _d(2));
      at(env.app, _d(3));
      await _launch(tester, env, AppRoutes.history);
      expect(find.byTooltip('Settings'), findsOneWidget);
      for (final gone in [
        'Data & Backup',
        'Focus Guard',
        'Sound & Feedback',
        'About NextRep',
      ]) {
        expect(find.byTooltip(gone), findsNothing, reason: gone);
      }
      expect(find.text('Insights'), findsWidgets);
      await _close(tester);
    });

    testWidgets('the Journal bell stays a shortcut to Reminders', (
      tester,
    ) async {
      _phone(tester);
      final env = _Env(_newApp());
      await startRolling(env.app, _day1);
      await _launch(tester, env, AppRoutes.journal);
      await tester.tap(find.byTooltip('Reminders'));
      await tester.pumpAndSettle();
      expect(find.byType(ReminderSettingsScreen), findsOneWidget);
      await _close(tester);
    });

    testWidgets('six rows in five groups, in order; each opens its own '
        'screen on its existing route', (tester) async {
      _phone(tester);
      final env = _Env(_newApp())
        ..focusGuard = FakeFocusGuardPlatform(access: UsageAccess.granted);
      await startRolling(env.app, _day1);
      await _launch(tester, env, AppRoutes.settings);
      final order = [
        'REMINDERS',
        'Reminders',
        'Hydration Coach',
        'FOCUS',
        'Focus Guard',
        'FEEDBACK',
        'Sound & Feedback',
        'YOUR DATA',
        'Data & Backup',
        'NEXTREP',
        'About NextRep',
      ];
      final tops = <double>[];
      for (final label in order) {
        final finder = _row(label);
        await showIn(tester, finder);
        final offset = Scrollable.of(tester.element(finder)).position.pixels;
        tops.add(tester.getTopLeft(finder).dy + offset);
      }
      expect(tops, orderedEquals([...tops]..sort()));

      final screens = <String, Type>{
        'Reminders': ReminderSettingsScreen,
        'Hydration Coach': HydrationCoachScreen,
        'Focus Guard': FocusGuardSettingsScreen,
        'Sound & Feedback': SoundSettingsScreen,
        'Data & Backup': DataBackupScreen,
        'About NextRep': AboutScreen,
      };
      for (final MapEntry(key: label, value: screen) in screens.entries) {
        await tapShown(tester, _row(label));
        expect(find.byType(screen), findsOneWidget, reason: label);
        await _back(tester);
        expect(find.byType(SettingsHubScreen), findsOneWidget, reason: label);
      }
      await _close(tester);
    });

    testWidgets('Focus Guard is left out (with its group) where the '
        'platform has none', (tester) async {
      _phone(tester);
      final env = _Env(_newApp())
        ..focusGuard = const UnsupportedFocusGuardPlatform();
      await startRolling(env.app, _day1);
      await _launch(tester, env, AppRoutes.settings);
      await showIn(tester, _row('About NextRep'));
      expect(find.text('Focus Guard'), findsNothing);
      expect(find.text('FOCUS'), findsNothing);
      await _close(tester);
    });

    testWidgets('opening it, resuming over it and leaving asks for nothing, '
        'writes nothing, schedules, plays and sends nothing', (tester) async {
      _phone(tester);
      final env = _Env(_newApp())
        ..focusGuard = FakeFocusGuardPlatform(
          access: UsageAccess.granted,
          apps: const [
            LaunchableAppCandidate(packageName: _video, label: 'Video'),
          ],
        );
      await startRolling(env.app, _day1);
      // Everything on, notifications not allowed: the most a careless
      // screen could ask for.
      await _storeReminders(
        env.app,
        (p) => p.copyWith(
          dailyEnabled: true,
          reflectionEnabled: true,
          hydrationEnabled: true,
        ),
      );
      await _storeFocusGuard(
        env.app,
        const FocusGuardSettings(
          enabled: true,
          dailyBudgetMinutes: 30,
          selectedPackages: [_video],
        ),
      );
      await _launch(tester, env, AppRoutes.today);
      final before = await snapshotAll(env.app.db);
      final scheduled = env.scheduler.scheduleCalls;
      final cancelled = env.scheduler.cancelCalls;
      final backgroundCalls = (
        env.background.scheduleCalls,
        env.background.cancelCalls,
      );
      final haptics = env.haptics.length;
      // Today warms its sounds up when it opens; the hub must add nothing.
      final prepares = env.player.prepares;

      await openSettingsHub(tester);
      await showIn(tester, _row('About NextRep'));
      await _back(tester);

      expect(await snapshotAll(env.app.db), before);
      expect(env.scheduler.permissionRequests, 0);
      expect(env.scheduler.scheduleCalls, scheduled);
      expect(env.scheduler.cancelCalls, cancelled);
      expect((
        env.background.scheduleCalls,
        env.background.cancelCalls,
      ), backgroundCalls);
      expect(env.fakeFocusGuard.settingsOpened, 0);
      expect(env.settings.notificationPages, 0);
      expect(env.settings.appPages, 0);
      expect(env.player.plays, isEmpty);
      expect(env.player.prepares, prepares, reason: 'no sound warmed up');
      expect(env.github.requests, isEmpty);
      expect(env.haptics, hasLength(haptics));

      // A resume over the hub does exactly what a resume over Today does
      // (the app's one reconciliation per resume): the hub adds nothing.
      Future<(int, int)> resumeCost() async {
        final calls = (env.scheduler.scheduleCalls, env.scheduler.cancelCalls);
        await _resume(tester);
        return (
          env.scheduler.scheduleCalls - calls.$1,
          env.scheduler.cancelCalls - calls.$2,
        );
      }

      final overToday = await resumeCost();
      await openSettingsHub(tester);
      expect(await resumeCost(), overToday);
      expect(env.scheduler.permissionRequests, 0);
      expect(env.github.requests, isEmpty);
      await _close(tester);
    });

    testWidgets('statuses: what is stored and what the platform allows, '
        'read again on resume', (tester) async {
      _phone(tester);
      final focusGuard = FakeFocusGuardPlatform(access: UsageAccess.notGranted)
        ..nudges = false;
      final env = _Env(_newApp())..focusGuard = focusGuard;
      await startRolling(env.app, _day1);
      await _storeReminders(
        env.app,
        (p) => p.copyWith(
          dailyEnabled: true,
          dailyTime: const ReminderTime(20, 0),
          hydrationEnabled: true,
        ),
      );
      await _storeFocusGuard(
        env.app,
        const FocusGuardSettings(
          enabled: true,
          dailyBudgetMinutes: 30,
          selectedPackages: [_video],
        ),
      );
      await DriftFeedbackPreferencesRepository(env.app.db).save(
        const FeedbackPreferences(
          soundsEnabled: true,
          soundTheme: SoundTheme.warmEmber,
        ),
        at: env.app.clock.now(),
      );
      await _launch(tester, env, AppRoutes.settings);
      final mode = HydrationCopy.modeLabel(
        (await DriftReminderPreferencesRepository(
          env.app.db,
        ).load()).hydrationMode,
      );
      expect(
        _statusOf(tester, 'Reminders'),
        'Daily 8:00 PM · Notifications off',
      );
      expect(
        _statusOf(tester, 'Hydration Coach'),
        '$mode · On · Notifications off',
      );
      expect(_statusOf(tester, 'Focus Guard'), 'On · Needs Usage Access');
      await showIn(tester, _row('About NextRep'));
      expect(
        _statusOf(tester, 'Sound & Feedback'),
        '${SoundCopy.name(SoundTheme.warmEmber)} · On',
      );
      expect(_statusOf(tester, 'About NextRep'), 'Version 1.1.0');
      // Data & Backup claims nothing.
      expect(_statusOf(tester, 'Data & Backup'), isNull);

      // Allowed in system settings meanwhile: read again on return.
      focusGuard
        ..access = UsageAccess.granted
        ..nudges = true;
      env.scheduler.granted = true;
      await _resume(tester);
      await showIn(tester, _row('Reminders'));
      expect(_statusOf(tester, 'Reminders'), 'Daily 8:00 PM');
      expect(_statusOf(tester, 'Focus Guard'), 'On');
      await _close(tester);
    });

    test('status lines: nothing claimed while loading; a failed read says '
        'so; every Focus Guard state in words', () {
      FocusGuardStatus fg({
        bool enabled = true,
        UsageAccess access = UsageAccess.granted,
        bool apps = true,
        bool nudges = true,
      }) => FocusGuardStatus(
        settings: FocusGuardSettings(
          enabled: enabled,
          dailyBudgetMinutes: 30,
          selectedPackages: apps ? const [_video] : const [],
        ),
        access: access,
        nudgesAllowed: nudges,
      );
      expect(SettingsStatus.focusGuard(const AsyncLoading()), isNull);
      expect(
        SettingsStatus.focusGuard(
          AsyncError(StateError('x'), StackTrace.empty),
        ),
        SettingsStatus.unavailable,
      );
      expect(SettingsStatus.focusGuard(AsyncData(fg(enabled: false))), 'Off');
      expect(
        SettingsStatus.focusGuard(
          AsyncData(fg(access: UsageAccess.notGranted)),
        ),
        'On · Needs Usage Access',
      );
      expect(
        SettingsStatus.focusGuard(AsyncData(fg(apps: false))),
        'On · No apps chosen',
      );
      expect(SettingsStatus.focusGuard(AsyncData(fg())), 'On');
      expect(
        SettingsStatus.focusGuard(AsyncData(fg(nudges: false))),
        'On · Notifications off',
      );
      expect(SettingsStatus.sound(const AsyncLoading()), isNull);
      expect(
        SettingsStatus.sound(
          const AsyncData(
            FeedbackPreferences(
              soundsEnabled: false,
              soundTheme: SoundTheme.iceCrystal,
            ),
          ),
        ),
        'Off',
      );
      expect(SettingsStatus.version(const AsyncLoading()), isNull);
      expect(
        SettingsStatus.version(
          AsyncError<InstalledApp>(StateError('x'), StackTrace.empty),
        ),
        'Version unavailable',
      );
    });
  });

  group('D7 / F1: notification rationale', () {
    Future<_Env> openReminders(
      WidgetTester tester, {
      bool prompt = true,
      bool granted = false,
      bool grant = false,
      FakeSystemSettings? settings,
      TestApp? app,
    }) async {
      _phone(tester);
      final env = _Env(app ?? _newApp());
      if (settings != null) env.settings = settings;
      env.settings.prompt = prompt;
      env.scheduler
        ..granted = granted
        ..grant = grant;
      if (app == null) await startRolling(env.app, _day1);
      await _launch(tester, env, AppRoutes.reminders);
      return env;
    }

    final daily = find.descendant(
      of: find.widgetWithText(SwitchListTile, 'Daily reminder'),
      matching: find.byType(Switch),
    );
    const denied =
        "Notifications weren't allowed, so the reminder stays off. "
        'You can allow them in system settings at any time.';

    testWidgets('1. first request (Android 13+): the conditional rationale '
        'and the settings route beside each reminder that is off; nothing '
        'is asked until a switch is turned on', (tester) async {
      final env = await openReminders(tester, grant: true);
      expect(
        _askRationale,
        'NextRep needs notification permission to show this reminder. '
        'Android may ask you to allow it. You can also enable notifications '
        'in system settings.',
      );
      expect(find.text(_askRationale), findsNWidgets(2));
      // The settings route is there even while a prompt may still come.
      expect(find.text(NotificationCopy.openSettings), findsNWidgets(2));
      _expectNoPromise();
      expect(env.scheduler.permissionRequests, 0);
      expect(env.settings.notificationPages, 0);

      // The user's tap asks; allowed: the reminder is on, no rationale.
      await tapShown(tester, daily);
      expect(env.scheduler.permissionRequests, 1);
      expect(tester.widget<Switch>(daily).value, isTrue);
      expect(find.text(_askRationale), findsNothing);
      expect(find.text(NotificationCopy.openSettings), findsNothing);
      await _close(tester);
    });

    testWidgets('2. denied: the reminder stays off, the wording leads with '
        "system settings (J3); opening them proves nothing", (tester) async {
      final env = await openReminders(tester);
      await tapShown(tester, daily);
      expect(env.scheduler.permissionRequests, 1);
      expect(tester.widget<Switch>(daily).value, isFalse);
      expect(find.text(denied), findsOneWidget);
      expect(find.text(_askRationale), findsNothing);
      expect(find.text(NotificationCopy.settingsRequired), findsNWidgets(2));
      _expectNoPromise();
      await tapShown(tester, find.text(NotificationCopy.openSettings).first);
      expect(env.settings.notificationPages, 1);
      // Nothing was stored as allowed: still off, still explained.
      expect(tester.widget<Switch>(daily).value, isFalse);
      expect(find.text(NotificationCopy.settingsRequired), findsWidgets);
      expect(
        (await DriftReminderPreferencesRepository(
          env.app.db,
        ).load()).dailyEnabled,
        isFalse,
      );

      // Allowed there: the screen reads it on return; nothing turns on.
      env.scheduler.granted = true;
      await _resume(tester);
      expect(find.text(NotificationCopy.settingsRequired), findsNothing);
      expect(find.text(_askRationale), findsNothing);
      expect(tester.widget<Switch>(daily).value, isFalse);
      expect(env.scheduler.permissionRequests, 1);
      await _close(tester);
    });

    testWidgets('3. repeated refusal: each turn-on is the user\'s own '
        'request; the wording never comes back to a prompt', (tester) async {
      final env = await openReminders(tester);
      for (var attempt = 1; attempt <= 3; attempt++) {
        await tapShown(tester, daily);
        expect(env.scheduler.permissionRequests, attempt);
        expect(tester.widget<Switch>(daily).value, isFalse);
        expect(find.text(NotificationCopy.settingsRequired), findsNWidgets(2));
        expect(find.text(_askRationale), findsNothing);
        expect(find.text(NotificationCopy.openSettings), findsWidgets);
        _expectNoPromise();
        await tester.pump(const Duration(seconds: 6)); // the snack goes
        await tester.pumpAndSettle();
      }
      await _close(tester);
    });

    testWidgets('4. permanently denied in an earlier session (Android shows '
        'no prompt, NextRep can\'t know): the first wording already names '
        'system settings and offers them; the turn-on is refused safely', (
      tester,
    ) async {
      // The platform still reports a prompt as possible; the request
      // returns "not allowed" at once, as for USER_FIXED.
      final env = await openReminders(tester);
      expect(find.text(_askRationale), findsNWidgets(2));
      expect(find.text(NotificationCopy.openSettings), findsNWidgets(2));
      _expectNoPromise();
      await tapShown(tester, daily);
      expect(env.scheduler.permissionRequests, 1);
      expect(tester.widget<Switch>(daily).value, isFalse);
      expect(find.text(denied), findsOneWidget);
      expect(find.text(NotificationCopy.settingsRequired), findsNWidgets(2));
      await tapShown(tester, find.text(NotificationCopy.openSettings).first);
      expect(env.settings.notificationPages, 1);
      await _close(tester);
    });

    testWidgets('5. a fresh app session after a denial: the in-memory '
        'refusal is gone, so the wording is the conditional one again, '
        'which still promises nothing and still offers settings', (
      tester,
    ) async {
      final first = await openReminders(tester);
      await tapShown(tester, daily);
      expect(find.text(NotificationCopy.settingsRequired), findsNWidgets(2));
      await _close(tester);

      // A new launch over the same data (nothing about the refusal is
      // stored).
      final second = await openReminders(tester, app: first.app);
      expect(second.scheduler.permissionRequests, 0);
      expect(find.text(_askRationale), findsNWidgets(2));
      expect(find.text(NotificationCopy.openSettings), findsNWidgets(2));
      expect(find.text(NotificationCopy.settingsRequired), findsNothing);
      _expectNoPromise();
      expect(tester.widget<Switch>(daily).value, isFalse);
      await _close(tester);
    });

    testWidgets('6. Android 7–12 (no runtime prompt): the settings wording '
        'from the start, with the settings route', (tester) async {
      final env = await openReminders(tester, prompt: false);
      expect(find.text(_askRationale), findsNothing);
      expect(find.text(NotificationCopy.settingsRequired), findsNWidgets(2));
      expect(find.text(NotificationCopy.openSettings), findsNWidgets(2));
      _expectNoPromise();
      // The switch still only asks on the user's tap, and stays off.
      await tapShown(tester, daily);
      expect(env.scheduler.permissionRequests, 1);
      expect(tester.widget<Switch>(daily).value, isFalse);
      expect(find.text(NotificationCopy.settingsRequired), findsNWidgets(2));
      await _close(tester);
    });

    testWidgets('7. allowed: no rationale at all', (tester) async {
      await openReminders(tester, granted: true);
      expect(find.text(_askRationale), findsNothing);
      expect(find.text(NotificationCopy.settingsRequired), findsNothing);
      expect(find.text(NotificationCopy.openSettings), findsNothing);
      await _close(tester);
    });

    testWidgets('8a. a settings page that cannot open says where to go', (
      tester,
    ) async {
      final env = await openReminders(tester);
      env.settings.opens = false;
      await tapShown(tester, find.text(NotificationCopy.openSettings).first);
      expect(env.settings.notificationPages, 1);
      expect(find.text(NotificationCopy.settingsUnavailable), findsOneWidget);
      expect(find.text(_askRationale), findsNWidgets(2));
      await _close(tester);
    });

    testWidgets('8b. where no settings page can be opened at all, no button '
        'is offered; the wording still names system settings', (tester) async {
      final env = await openReminders(
        tester,
        settings: FakeSystemSettings(supported: false),
      );
      expect(find.text(_askRationale), findsNWidgets(2));
      expect(find.text(NotificationCopy.openSettings), findsNothing);
      await tapShown(tester, daily);
      expect(find.text(NotificationCopy.settingsRequired), findsNWidgets(2));
      expect(find.text(NotificationCopy.openSettings), findsNothing);
      expect(env.settings.notificationPages, 0);
      await _close(tester);
    });

    testWidgets('9. Hydration Coach: the same rationale and settings route '
        'beside its switch; a refusal keeps it off; E54 once on', (
      tester,
    ) async {
      _phone(tester);
      final env = _Env(_newApp());
      await startRolling(env.app, _day1);
      await _launch(tester, env, AppRoutes.hydrationCoach);
      expect(find.byType(HydrationCoachScreen), findsOneWidget);
      expect(find.text(_askRationale), findsOneWidget);
      expect(find.text(NotificationCopy.openSettings), findsOneWidget);
      expect(find.byTooltip('About Hydration Coach'), findsOneWidget);
      // E56 (class C) stays on the screen.
      expect(find.text(HydrationCopy.description), findsOneWidget);
      expect(env.scheduler.permissionRequests, 0);
      _expectNoPromise();

      final coach = find.descendant(
        of: find.widgetWithText(SwitchListTile, HydrationCopy.title),
        matching: find.byType(Switch),
      );
      await tapShown(tester, coach);
      expect(env.scheduler.permissionRequests, 1);
      expect(tester.widget<Switch>(coach).value, isFalse);
      expect(find.text(NotificationCopy.settingsRequired), findsOneWidget);
      expect(find.text(_askRationale), findsNothing);
      await tapShown(tester, find.text(NotificationCopy.openSettings));
      expect(env.settings.notificationPages, 1);
      await _close(tester);

      // Stored on with notifications off (turned off in settings later):
      // E54, unchanged.
      final again = _Env(env.app);
      await _storeReminders(env.app, (p) => p.copyWith(hydrationEnabled: true));
      await _launch(tester, again, AppRoutes.hydrationCoach);
      expect(find.text(NotificationCopy.offWhileOn), findsOneWidget);
      expect(find.text(_askRationale), findsNothing);
      expect(again.scheduler.permissionRequests, 0);
      await _close(tester);
    });

    testWidgets('11. iOS: "iOS may ask you…", no settings button (none can '
        'be opened), and a refusal is handled as on Android', (tester) async {
      final env = await openReminders(
        tester,
        settings: FakeSystemSettings(supported: false),
      );
      expect(
        NotificationCopy.rationaleIOS,
        'NextRep needs notification permission to show this reminder. '
        'iOS may ask you to allow it. You can also enable notifications in '
        'the Settings app.',
      );
      expect(find.text(NotificationCopy.rationaleIOS), findsNWidgets(2));
      expect(find.text(_askRationale), findsNothing);
      expect(find.text(NotificationCopy.openSettings), findsNothing);
      _expectNoPromise();
      await tapShown(tester, daily);
      expect(env.scheduler.permissionRequests, 1);
      expect(tester.widget<Switch>(daily).value, isFalse);
      expect(find.text(denied), findsOneWidget);
      expect(find.text(NotificationCopy.settingsRequired), findsNWidgets(2));
      expect(find.text(NotificationCopy.rationaleIOS), findsNothing);
      await _close(tester);
    }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));

    testWidgets('12. a failed prompt check (unknown) neither takes the '
        'screen down nor promises a prompt: the conditional wording and '
        'the settings route', (tester) async {
      final env = await openReminders(
        tester,
        settings: FakeSystemSettings()..failPromptCheck = true,
      );
      expect(env.settings.promptChecks, greaterThan(0));
      expect(find.byType(ReminderSettingsScreen), findsOneWidget);
      expect(find.text(_askRationale), findsNWidgets(2));
      expect(find.text(NotificationCopy.openSettings), findsNWidgets(2));
      _expectNoPromise();
      expect(env.scheduler.permissionRequests, 0);
      await _close(tester);
    });
  });

  group('D6: active hours as one change', () {
    const initial = HydrationWindow.defaults;
    final start = find.byKey(const ValueKey('active-hours-start'));
    final end = find.byKey(const ValueKey('active-hours-end'));
    final handle = find.byKey(const ValueKey('active-hours-drag-handle'));
    final nineToEight = HydrationWindow.tryCreate(
      const ReminderTime(9, 0),
      const ReminderTime(20, 0),
    );

    /// The drag handle's screen-reader "Dismiss" action.
    VoidCallback handleDismiss(WidgetTester tester) => tester
        .widget<Semantics>(
          find.ancestor(of: handle, matching: find.byType(Semantics)).first,
        )
        .properties
        .onTap!;

    Future<void> pickTime(WidgetTester tester, int hour, int minute) async {
      await tester.tap(find.byIcon(Icons.keyboard_outlined));
      await tester.pumpAndSettle();
      final fields = find.descendant(
        of: find.byType(Dialog),
        matching: find.byType(TextField),
      );
      // The picker is in 12-hour input mode here: hour, minute, AM / PM.
      final twelve = hour % 12 == 0 ? 12 : hour % 12;
      await tester.enterText(fields.at(0), twelve.toString());
      await tester.enterText(fields.at(1), minute.toString().padLeft(2, '0'));
      await tester.tap(
        find.descendant(
          of: find.byType(Dialog),
          matching: find.text(hour < 12 ? 'AM' : 'PM'),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
    }

    /// Opens the sheet over a bare page. [answer] decides what each save
    /// returns (by default: stored).
    Future<({List<HydrationWindow> saves, List<HydrationWindow?> closed})> open(
      WidgetTester tester, {
      Future<ActionResult<Object?>> Function()? answer,
      bool reduceMotion = false,
      bool settle = true,
    }) async {
      final saves = <HydrationWindow>[];
      final closed = <HydrationWindow?>[];
      await tester.pumpWidget(
        MaterialApp(
          theme: buildWinterTheme(),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(disableAnimations: reduceMotion),
            child: child!,
          ),
          home: Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: TextButton(
                  onPressed: () async => closed.add(
                    await ActiveHoursSheet.show(
                      context,
                      initial: initial,
                      save: (window) async {
                        saves.add(window);
                        return await answer?.call() ??
                            const ActionSuccess<Object?>(null);
                      },
                    ),
                  ),
                  child: const Text('Open'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open'));
      if (settle) await tester.pumpAndSettle();
      return (saves: saves, closed: closed);
    }

    testWidgets('Start, End, Save and Cancel; the rule is stated', (
      tester,
    ) async {
      await open(tester);
      expect(start, findsOneWidget);
      expect(end, findsOneWidget);
      expect(find.text('Save'), findsOneWidget);
      expect(find.text('Cancel'), findsOneWidget);
      expect(find.text(ActiveHoursCopy.rule), findsOneWidget);
      expect(find.text('8:00 AM'), findsOneWidget);
      expect(find.text('8:00 PM'), findsOneWidget);
    });

    final dismissals = <String, Future<void> Function(WidgetTester tester)>{
      'Cancel': (tester) => tester.tap(find.text('Cancel')),
      'Escape': (tester) => tester.sendKeyEvent(LogicalKeyboardKey.escape),
      'system Back': (tester) => tester.binding.handlePopRoute(),
      'a tap outside': (tester) => tester.tapAt(const Offset(10, 10)),
      'a drag down': (tester) =>
          tester.drag(find.text(ActiveHoursCopy.title), const Offset(0, 600)),
      'a drag down on the drag handle': (tester) =>
          tester.drag(handle, const Offset(0, 600)),
      "the drag handle's Dismiss action": (tester) async =>
          handleDismiss(tester)(),
    };
    for (final MapEntry(key: how, value: dismiss) in dismissals.entries) {
      testWidgets('$how after changing Start stores nothing', (tester) async {
        final sheet = await open(tester);
        await tester.tap(start);
        await tester.pumpAndSettle();
        await pickTime(tester, 9, 0);
        expect(find.text('9:00 AM'), findsOneWidget, reason: 'the draft');
        await dismiss(tester);
        await tester.pumpAndSettle();
        expect(find.byType(ActiveHoursSheet), findsNothing, reason: how);
        expect(sheet.saves, isEmpty, reason: how);
        expect(sheet.closed, [null], reason: how);
      });
    }

    testWidgets('Save stores both times once; a second tap while saving '
        'does nothing and the sheet cannot be dismissed meanwhile', (
      tester,
    ) async {
      final pending = Completer<ActionResult<Object?>>();
      final sheet = await open(tester, answer: () => pending.future);
      await tester.tap(start);
      await tester.pumpAndSettle();
      await pickTime(tester, 9, 0);
      await tester.tap(end);
      await tester.pumpAndSettle();
      await pickTime(tester, 21, 30);
      await tester.tap(find.text('Save'));
      await tester.pump();
      expect(find.text('Saving…'), findsOneWidget);
      await tester.tap(find.text('Saving…'), warnIfMissed: false);
      await tester.pump();
      await tester.binding.handlePopRoute();
      await tester.pump();
      expect(find.byType(ActiveHoursSheet), findsOneWidget);
      expect(sheet.saves, [
        HydrationWindow.tryCreate(
          const ReminderTime(9, 0),
          const ReminderTime(21, 30),
        ),
      ]);
      pending.complete(const ActionSuccess<Object?>(null));
      await tester.pumpAndSettle();
      expect(find.byType(ActiveHoursSheet), findsNothing);
      expect(sheet.saves, hasLength(1));
      expect(sheet.closed.single, sheet.saves.single);
    });

    // F2: every way out while the one save is in flight. None may close
    // the sheet, start a second save or report a Cancel.
    Finder inSheet(String text) => find.descendant(
      of: find.byType(ActiveHoursSheet),
      matching: find.text(text),
    );
    final inFlight = <String, Future<void> Function(WidgetTester tester)>{
      'a second Save': (tester) =>
          tester.tap(inSheet('Saving…'), warnIfMissed: false),
      'Cancel': (tester) => tester.tap(inSheet('Cancel'), warnIfMissed: false),
      'system Back': (tester) => tester.binding.handlePopRoute(),
      'Escape': (tester) => tester.sendKeyEvent(LogicalKeyboardKey.escape),
      'a tap outside': (tester) => tester.tapAt(const Offset(10, 10)),
      'a drag down on the content': (tester) =>
          tester.drag(inSheet(ActiveHoursCopy.title), const Offset(0, 600)),
      'a fling down': (tester) => tester.fling(
        inSheet(ActiveHoursCopy.rule),
        const Offset(0, 400),
        3000,
      ),
      'a drag down on the drag handle': (tester) =>
          tester.drag(handle, const Offset(0, 600)),
      "the drag handle's Dismiss action": (tester) async =>
          handleDismiss(tester)(),
    };

    /// Opens the sheet, changes Start to 9:00 AM and taps Save, whose write
    /// waits for [pending].
    Future<({List<HydrationWindow> saves, List<HydrationWindow?> closed})>
    saveHeld(
      WidgetTester tester,
      Future<ActionResult<Object?>> Function() pending, {
      bool held = true,
    }) async {
      final sheet = await open(tester, answer: pending);
      await tester.tap(start);
      await tester.pumpAndSettle();
      await pickTime(tester, 9, 0);
      await tester.tap(find.text('Save'));
      await tester.pump();
      if (held) expect(find.text('Saving…'), findsOneWidget);
      return sheet;
    }

    for (final MapEntry(key: how, value: attempt) in inFlight.entries) {
      testWidgets('F2, in flight: $how keeps the sheet; the save\'s own '
          'result closes it', (tester) async {
        final pending = Completer<ActionResult<Object?>>();
        final sheet = await saveHeld(tester, () => pending.future);
        final top = tester.getTopLeft(find.byType(ActiveHoursSheet));
        await attempt(tester);
        await tester.pumpAndSettle();
        expect(find.byType(ActiveHoursSheet), findsOneWidget, reason: how);
        expect(
          tester.getTopLeft(find.byType(ActiveHoursSheet)),
          top,
          reason: '$how: the sheet did not move',
        );
        expect(find.text('Saving…'), findsOneWidget, reason: how);
        expect(sheet.saves, [nineToEight], reason: 'one save, whole window');
        expect(sheet.closed, isEmpty, reason: '$how: no Cancel outcome');

        pending.complete(const ActionSuccess<Object?>(null));
        await tester.pumpAndSettle();
        expect(find.byType(ActiveHoursSheet), findsNothing, reason: how);
        expect(sheet.saves, [nineToEight], reason: how);
        expect(sheet.closed, [nineToEight], reason: '$how: the saved window');
      });
    }

    testWidgets('F2, in flight then failed: every way out was held; the '
        'draft and the error stay; Save can be retried; afterwards the '
        'sheet dismisses normally again', (tester) async {
      var answers = <Completer<ActionResult<Object?>>>[];
      final sheet = await saveHeld(tester, () {
        final c = Completer<ActionResult<Object?>>();
        answers.add(c);
        return c.future;
      });
      for (final MapEntry(key: how, value: attempt) in inFlight.entries) {
        await attempt(tester);
        await tester.pumpAndSettle();
        expect(find.byType(ActiveHoursSheet), findsOneWidget, reason: how);
      }
      expect(sheet.saves, [nineToEight]);
      answers.single.complete(
        const ActionFailure<Object?>(PersistenceFailure('disk full')),
      );
      await tester.pumpAndSettle();
      expect(find.byType(ActiveHoursSheet), findsOneWidget);
      expect(sheet.closed, isEmpty);
      expect(find.text('9:00 AM'), findsOneWidget, reason: 'draft kept');
      expect(find.byIcon(Icons.error_outline_rounded), findsOneWidget);
      expect(find.text('Save'), findsOneWidget);

      // Retry: a second, separate save of the same whole window.
      answers = [];
      await tester.tap(find.text('Save'));
      await tester.pump();
      expect(find.text('Saving…'), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.drag(handle, const Offset(0, 600));
      await tester.pumpAndSettle();
      expect(find.byType(ActiveHoursSheet), findsOneWidget);
      expect(sheet.saves, [nineToEight, nineToEight]);
      answers.single.complete(const ActionSuccess<Object?>(null));
      await tester.pumpAndSettle();
      expect(find.byType(ActiveHoursSheet), findsNothing);
      expect(sheet.closed, [nineToEight]);
    });

    testWidgets('F2: after a failed save nothing is in flight, so a drag '
        'down dismisses (storing nothing more)', (tester) async {
      final sheet = await saveHeld(
        tester,
        () async =>
            const ActionFailure<Object?>(PersistenceFailure('disk full')),
        held: false,
      );
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.error_outline_rounded), findsOneWidget);
      await tester.drag(handle, const Offset(0, 600));
      await tester.pumpAndSettle();
      expect(find.byType(ActiveHoursSheet), findsNothing);
      expect(sheet.saves, hasLength(1));
      expect(sheet.closed, [null]);
    });

    testWidgets('unchanged: Save closes without storing', (tester) async {
      final sheet = await open(tester);
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(sheet.saves, isEmpty);
      expect(find.byType(ActiveHoursSheet), findsNothing);
    });

    testWidgets('an invalid window is refused inline (live region) and '
        'nothing is stored', (tester) async {
      final handle = tester.ensureSemantics();
      final sheet = await open(tester);
      await tester.tap(start);
      await tester.pumpAndSettle();
      await pickTime(tester, 21, 0);
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(sheet.saves, isEmpty);
      expect(find.byType(ActiveHoursSheet), findsOneWidget);
      final error = find.byIcon(Icons.error_outline_rounded);
      expect(error, findsOneWidget);
      final live = find.ancestor(
        of: error,
        matching: find.byWidgetPredicate(
          (w) => w is Semantics && (w.properties.liveRegion ?? false),
        ),
      );
      expect(live, findsOneWidget);
      handle.dispose();
    });

    testWidgets('a failed write keeps the sheet and the draft and says so', (
      tester,
    ) async {
      final sheet = await open(
        tester,
        answer: () async =>
            const ActionFailure<Object?>(PersistenceFailure('disk full')),
      );
      await tester.tap(start);
      await tester.pumpAndSettle();
      await pickTime(tester, 9, 0);
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(sheet.saves, hasLength(1));
      expect(find.byType(ActiveHoursSheet), findsOneWidget);
      expect(find.text('9:00 AM'), findsOneWidget, reason: 'draft kept');
      expect(find.byIcon(Icons.error_outline_rounded), findsOneWidget);
      // It can be tried again.
      expect(
        tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
        isNotNull,
      );
    });

    testWidgets('reduced motion: the sheet is in place on its first frame', (
      tester,
    ) async {
      await open(tester, reduceMotion: true, settle: false);
      await tester.pump();
      final first = tester.getTopLeft(find.byType(ActiveHoursSheet));
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(find.byType(ActiveHoursSheet)), first);
    });

    testWidgets('the heading takes focus when it opens (keyboard and '
        'screen reader start there)', (tester) async {
      await open(tester);
      final focused = FocusManager.instance.primaryFocus?.context;
      expect(focused, isNotNull);
      expect(
        find.descendant(
          of: find.byWidget(focused!.widget),
          matching: find.text(ActiveHoursCopy.title),
        ),
        findsOneWidget,
      );
    });

    testWidgets('in the app: Hydration Coach\'s row opens it and shows '
        'the stored window after a save', (tester) async {
      _phone(tester);
      final env = _Env(_newApp());
      await startRolling(env.app, _day1);
      await _launch(tester, env, AppRoutes.hydrationCoach);
      await tapShown(tester, find.text('Active hours'));
      expect(find.byType(ActiveHoursSheet), findsOneWidget);
      await tester.tap(start);
      await tester.pumpAndSettle();
      await pickTime(tester, 9, 0);
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      final stored = await DriftReminderPreferencesRepository(env.app.db)
          .load();
      expect(stored.hydrationWindow.start, const ReminderTime(9, 0));
      expect(stored.hydrationWindow.end, const ReminderTime(20, 0));
      expect(find.text('9:00 AM – 8:00 PM'), findsOneWidget);
      await _close(tester);
    });
    testWidgets('F2 in the app: while the write is in flight every way '
        'out is held, over Hydration Coach too; one settings operation '
        'stores the whole window; the row shows it', (tester) async {
      _phone(tester);
      final env = _Env(_newApp());
      env.scheduler.granted = true;
      await startRolling(env.app, _day1);
      // A reminder is on, so the reconciliation schedules (and can wait).
      await _storeReminders(env.app, (p) => p.copyWith(dailyEnabled: true));
      await _launch(tester, env, AppRoutes.hydrationCoach);
      await tapShown(tester, find.text('Active hours'));
      await tester.tap(start);
      await tester.pumpAndSettle();
      await pickTime(tester, 9, 0);

      final gate = Completer<void>();
      env.scheduler.scheduleGate = gate.future;
      final scheduledBefore = env.scheduler.scheduleCalls;
      await tester.tap(find.text('Save'));
      await tester.pump();
      expect(find.text('Saving…'), findsOneWidget);
      for (final MapEntry(key: how, value: attempt) in inFlight.entries) {
        await attempt(tester);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));
        expect(find.byType(ActiveHoursSheet), findsOneWidget, reason: how);
        expect(find.byType(HydrationCoachScreen), findsOneWidget, reason: how);
      }
      // Never half a window: the stored one is the old or the new one
      // whole (the settings write precedes the reconciliation).
      final during = await DriftReminderPreferencesRepository(env.app.db)
          .load();
      expect(during.hydrationWindow, nineToEight);

      gate.complete();
      env.scheduler.scheduleGate = null;
      await tester.pumpAndSettle();
      expect(find.byType(ActiveHoursSheet), findsNothing);
      expect(find.byType(HydrationCoachScreen), findsOneWidget);
      expect(env.scheduler.scheduleCalls - scheduledBefore, 1);
      final stored = await DriftReminderPreferencesRepository(env.app.db)
          .load();
      expect(stored.hydrationWindow, nineToEight);
      expect(stored.dailyEnabled, isTrue, reason: 'nothing else changed');
      expect(find.text('9:00 AM – 8:00 PM'), findsOneWidget);
      // Saved and scheduled: nothing to report, and no Cancel.
      expect(find.byType(SnackBar), findsNothing);
      await _close(tester);
    });

    testWidgets('F2 in the app: a stored window whose reminders could not '
        'be scheduled closes the sheet and says exactly that', (tester) async {
      _phone(tester);
      final env = _Env(_newApp());
      env.scheduler.granted = true;
      await startRolling(env.app, _day1);
      await _storeReminders(env.app, (p) => p.copyWith(dailyEnabled: true));
      await _launch(tester, env, AppRoutes.hydrationCoach);
      await tapShown(tester, find.text('Active hours'));
      await tester.tap(start);
      await tester.pumpAndSettle();
      await pickTime(tester, 9, 0);
      env.scheduler.failSchedule = true;
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(find.byType(ActiveHoursSheet), findsNothing);
      expect(
        find.text(
          "Saved. Reminders couldn't be scheduled just now; NextRep will "
          'try again the next time it opens.',
        ),
        findsOneWidget,
      );
      final stored = await DriftReminderPreferencesRepository(env.app.db)
          .load();
      expect(stored.hydrationWindow, nineToEight);
      expect(find.text('9:00 AM – 8:00 PM'), findsOneWidget);
      await _close(tester);
    });
  });

  group('J1–J5: Focus Guard guided setup', () {
    Future<_Env> openFocusGuard(
      WidgetTester tester, {
      UsageAccess access = UsageAccess.notGranted,
      bool apps = false,
      bool enabled = false,
      bool nudges = false,
      bool prompt = true,
      bool supportedSettings = true,
    }) async {
      _phone(tester);
      final env = _Env(_newApp())
        ..focusGuard = (FakeFocusGuardPlatform(
          access: access,
          apps: const [
            LaunchableAppCandidate(packageName: _video, label: 'Video Stream'),
          ],
        )..nudges = nudges);
      env.settings.prompt = prompt;
      env.scheduler.granted = nudges;
      await startRolling(env.app, _day1);
      await _storeFocusGuard(
        env.app,
        FocusGuardSettings(
          enabled: enabled,
          dailyBudgetMinutes: 45,
          selectedPackages: apps ? const [_video] : const [],
        ),
      );
      await _launch(tester, env, AppRoutes.focusGuard);
      return env;
    }

    final switchTile = find.descendant(
      of: find.widgetWithText(SwitchListTile, 'Focus Guard'),
      matching: find.byType(Switch),
    );

    testWidgets('J2: the four steps in order, each with its state in '
        'words, then the switch; the privacy sentence in step 1 (class C)', (
      tester,
    ) async {
      await openFocusGuard(tester);
      final order = [
        find.text('1 · Usage Access'),
        find.text('2 · Apps'),
        find.text('3 · Daily budget'),
        find.text('4 · Notifications'),
        switchTile,
      ];
      final tops = <double>[];
      for (final finder in order) {
        await showIn(tester, finder);
        final offset = Scrollable.of(tester.element(finder)).position.pixels;
        tops.add(tester.getTopLeft(finder).dy + offset);
      }
      expect(tops, orderedEquals([...tops]..sort()));
      await showIn(tester, find.text('1 · Usage Access'));
      expect(find.text('Not allowed'), findsOneWidget);
      expect(find.text(FocusGuardCopy.privacy), findsOneWidget);
      await showIn(tester, find.text('2 · Apps'));
      expect(find.text('None chosen'), findsOneWidget);
      await showIn(tester, find.text('4 · Notifications'));
      expect(find.text('Off'), findsOneWidget);
      // No "How it works" card; the eyebrow is gone.
      expect(find.text('How it works'), findsNothing);
      expect(find.text('FOCUS GUARD'), findsNothing);
      await _close(tester);
    });

    // Every combination of the two prerequisites (and notifications, which
    // are not one): whether the switch can be turned on, and what it says.
    for (final access in [UsageAccess.notGranted, UsageAccess.granted]) {
      for (final apps in [false, true]) {
        for (final nudges in [false, true]) {
          final granted = access == UsageAccess.granted;
          testWidgets('off; Usage Access ${granted ? 'on' : 'off'}, '
              '${apps ? 'an app' : 'no apps'}, notifications '
              '${nudges ? 'on' : 'off'}', (tester) async {
            await openFocusGuard(
              tester,
              access: access,
              apps: apps,
              nudges: nudges,
            );
            await showIn(tester, switchTile);
            final canEnable = granted && apps;
            expect(
              tester.widget<Switch>(switchTile).onChanged != null,
              canEnable,
            );
            final expected = switch ((granted, apps)) {
              (true, true) => 'Off.',
              (false, false) =>
                'Allow Usage Access and choose at least one app to turn '
                    'Focus Guard on.',
              (false, true) => 'Allow Usage Access to turn Focus Guard on.',
              (true, false) =>
                'Choose at least one app to turn Focus Guard on.',
            };
            expect(find.text(expected), findsOneWidget);
            expect(find.text(FocusGuardCopy.reliability), findsOneWidget);
            // Notifications never gate the switch; only before a prompt
            // can appear is the prompt explained.
            expect(
              find.text(_askRationale),
              canEnable && !nudges ? findsOneWidget : findsNothing,
            );
            await _close(tester);
          });
        }
      }
    }

    testWidgets('revoked while on: paused, said in the step and by the '
        'switch; the switch can still turn it off', (tester) async {
      final env = await openFocusGuard(
        tester,
        access: UsageAccess.granted,
        apps: true,
        enabled: true,
        nudges: true,
      );
      await showIn(tester, switchTile);
      expect(find.text('On. Checking in the background.'), findsOneWidget);
      env.fakeFocusGuard
        ..access = UsageAccess.notGranted
        ..nudges = false;
      env.scheduler.granted = false;
      await _resume(tester);
      await showIn(tester, switchTile);
      expect(find.text('On, but paused: Usage Access is off.'), findsOneWidget);
      expect(tester.widget<Switch>(switchTile).onChanged, isNotNull);
      await showIn(tester, find.text('1 · Usage Access'));
      expect(find.text('Not allowed'), findsOneWidget);
      await showIn(tester, find.text('4 · Notifications'));
      expect(find.text(FocusGuardCopy.notificationsOff), findsOneWidget);
      await _close(tester);
    });

    testWidgets('J3: "Open notification settings" in the Notifications '
        'step opens NextRep\'s page once; nothing is taken as allowed', (
      tester,
    ) async {
      final env = await openFocusGuard(
        tester,
        access: UsageAccess.granted,
        apps: true,
        enabled: true,
      );
      await tapShown(tester, find.text(NotificationCopy.openSettings));
      expect(env.settings.notificationPages, 1);
      expect(env.fakeFocusGuard.settingsOpened, 0);
      await showIn(tester, find.text('4 · Notifications'));
      expect(find.text(FocusGuardCopy.notificationsOff), findsOneWidget);
      // Allowed there: read on return.
      env.fakeFocusGuard.nudges = true;
      await _resume(tester);
      await showIn(tester, find.text('4 · Notifications'));
      expect(find.text(FocusGuardCopy.notificationsOn), findsOneWidget);
      expect(find.text(NotificationCopy.openSettings), findsNothing);
      await _close(tester);
    });

    testWidgets('F1 case 10: the rationale under the switch is the '
        'conditional one; the settings route is step 4\'s single button; a '
        'refusal turns Focus Guard on without nudges, as before', (
      tester,
    ) async {
      final env = await openFocusGuard(
        tester,
        access: UsageAccess.granted,
        apps: true,
      );
      await showIn(tester, switchTile);
      expect(find.text(_askRationale), findsOneWidget);
      _expectNoPromise();
      // Offered once on the screen (step 4), not repeated under the switch.
      expect(find.text(NotificationCopy.openSettings), findsOneWidget);
      expect(env.scheduler.permissionRequests, 0);

      await tapShown(tester, switchTile);
      expect(env.scheduler.permissionRequests, 1);
      expect(tester.widget<Switch>(switchTile).value, isTrue);
      expect(
        find.text(
          "Focus Guard is on. Notifications are off, so it can measure but "
          "can't send its reminder.",
        ),
        findsOneWidget,
      );
      expect(find.text(_askRationale), findsNothing);
      expect(find.text(NotificationCopy.openSettings), findsOneWidget);
      await _close(tester);
    });

    testWidgets('F1 case 12: a failed prompt check on Focus Guard reads as '
        'the conditional wording', (tester) async {
      _phone(tester);
      final env = _Env(_newApp())
        ..focusGuard = (FakeFocusGuardPlatform(
          access: UsageAccess.granted,
          apps: const [
            LaunchableAppCandidate(packageName: _video, label: 'Video Stream'),
          ],
        )..nudges = false)
        ..settings = (FakeSystemSettings()..failPromptCheck = true);
      await startRolling(env.app, _day1);
      await _storeFocusGuard(
        env.app,
        const FocusGuardSettings(
          enabled: false,
          dailyBudgetMinutes: 45,
          selectedPackages: [_video],
        ),
      );
      await _launch(tester, env, AppRoutes.focusGuard);
      await showIn(tester, switchTile);
      expect(env.settings.promptChecks, greaterThan(0));
      expect(find.text(_askRationale), findsOneWidget);
      _expectNoPromise();
      await _close(tester);
    });

    testWidgets('J4: "Open NextRep\'s app settings" opens the app details '
        'page; if none opens it says where to go', (tester) async {
      final env = await openFocusGuard(tester);
      await showIn(tester, find.text(FocusGuardCopy.background));
      await tapShown(tester, find.text(FocusGuardCopy.openAppSettings));
      expect(env.settings.appPages, 1);
      env.settings.opens = false;
      await tapShown(tester, find.text(FocusGuardCopy.openAppSettings));
      expect(env.settings.appPages, 2);
      expect(find.text(FocusGuardCopy.appSettingsUnavailable), findsOneWidget);
      await _close(tester);
    });

    testWidgets('J5 and E63: "About Focus Guard" holds the old "How it '
        'works", the battery guidance and the privacy sentence', (
      tester,
    ) async {
      await openFocusGuard(tester);
      await tester.tap(find.byTooltip('About Focus Guard'));
      await tester.pumpAndSettle();
      for (final point in [
        'about 15 minutes apart',
        'force-stopped',
        'At most one reminder a day',
        "allow NextRep to run in the background in your phone's battery "
            'settings',
        'It never blocks or closes an app.',
        FocusGuardCopy.privacy,
      ]) {
        expect(
          find.descendant(
            of: find.byType(ContextualHelpSheet),
            matching: find.textContaining(point),
          ),
          findsOneWidget,
          reason: point,
        );
      }
      // The privacy sentence also stays visible on the screen itself.
      expect(find.textContaining(FocusGuardCopy.privacy), findsNWidgets(2));
      await _close(tester);
    });

    testWidgets('the budget editor saves with a filled button; Cancel '
        'stores nothing', (tester) async {
      final env = await openFocusGuard(tester);
      await tapShown(tester, find.text('Combined daily budget'));
      expect(find.text('One budget, shared by all chosen apps.'), findsOne);
      expect(find.widgetWithText(FilledButton, 'Save'), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(
        (await DriftFocusGuardSettingsRepository(
          env.app.db,
        ).load()).dailyBudgetMinutes,
        45,
      );
      await tapShown(tester, find.text('Combined daily budget'));
      await tester.tap(find.text('1 h'));
      await tester.pump();
      await tester.tap(find.widgetWithText(FilledButton, 'Save'));
      await tester.pumpAndSettle();
      expect(
        (await DriftFocusGuardSettingsRepository(
          env.app.db,
        ).load()).dailyBudgetMinutes,
        60,
      );
      await _close(tester);
    });

    testWidgets('where no settings page can be opened (iOS, tests), the J3 '
        'and J4 buttons are not offered', (tester) async {
      _phone(tester);
      final env = _Env(_newApp())
        ..focusGuard = FakeFocusGuardPlatform(access: UsageAccess.notGranted);
      await startRolling(env.app, _day1);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appDatabaseProvider.overrideWithValue(env.app.db),
            clockProvider.overrideWithValue(env.app.clock),
            ambientMotionProvider.overrideWithValue(false),
            reminderSchedulerProvider.overrideWithValue(env.scheduler),
            focusGuardPlatformProvider.overrideWithValue(env.focusGuard),
            focusGuardSchedulerProvider.overrideWithValue(env.background),
            bootLocationProvider.overrideWith(
              (ref) async => AppRoutes.focusGuard,
            ),
          ],
          retry: (_, _) => null,
          child: const NextRepApp(),
        ),
      );
      await tester.pumpAndSettle();
      await showIn(tester, find.text(FocusGuardCopy.reliability));
      expect(find.text(NotificationCopy.openSettings), findsNothing);
      expect(find.text(FocusGuardCopy.openAppSettings), findsNothing);
      await _close(tester);
    });
  });

  test('the hub reads nothing that plays or warms a sound', () {
    // A source check beside the runtime one above: the hub only reads the
    // stored sound setting.
    final source = File('lib/features/settings/settings_hub_screen.dart')
        .readAsStringSync();
    for (final api in ['completionFeedbackProvider', 'warmUp', 'preview(']) {
      expect(source, isNot(contains(api)), reason: api);
    }
  });
}
