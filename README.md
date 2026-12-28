# NextRep

**A private, local-first Winter Arc: a 92-day self-improvement challenge
for your daily habits.**

> **Status: v1.3.0 is the latest published release** (30 November 2026;
> [GitHub Release](https://github.com/arunachaleswaranms/NextRep/releases/tag/v1.3.0),
> [release notes](docs/releases/v1.3.0.md)). Android APKs are published on
> the
> [GitHub Releases](https://github.com/arunachaleswaranms/NextRep/releases)
> page, which always lists the current release.

## What is NextRep?

NextRep's **Winter Arc** is a 92-day challenge: pick a few daily habits,
show up every day, earn XP, and climb from a frozen trail to a warm summit.
Two kinds of Arc:

- **Rolling 92-Day Arc**: Day 1 is the day you press Start.
- **Seasonal Winter Arc**: 1 October – 31 December. Set it up in
  September, or join the season already in progress. A late join keeps the
  season's day numbers, and the days before it are neutral.

NextRep is **local-first and private**. There's no account, no server, no
analytics and no cloud sync. Everything stays on your phone.

## Features

- **Habits**: a catalogue of templates plus your own custom habits (done /
  not done, counts, minutes, or "before a time"), up to 12 per arc. Goal
  edits apply from the next day.
- **Sleep Before Target**: a morning check-in of last night's bedtime
  against your goal.
- **Today**: check off habits, with streaks, XP, levels and a Perfect Day
  bonus when every habit is done.
- **Minimum Day**: on a hard day, switch today to each habit's minimum and
  keep your streaks. Changed your mind? Return to full targets any time
  that day.
- **Journey**: your 92 days on a mountain path in six chapters, with
  milestones.
- **32 achievements** in six categories, with celebrations. Existing
  history counts toward new ones.
- **Share cards**: share Today's Progress, your Arc's goals or an unlocked
  achievement as an image, through your phone's share sheet. Made on the
  device; nothing is posted automatically. Today's Progress can hide habit
  names, XP and your streak.
- **Journal**: a 20-second nightly reflection (mood, one win, one thing to
  improve).
- **Arc History and summaries**: every finished arc, read-only, with its
  Journey and Journal. Start the next arc from the last one's setup.
- **Insights** across arcs: consistency, Perfect and Minimum Days, XP,
  per-habit completion and moods.
- **Reminders**: an optional daily nudge and an evening reflection prompt,
  scheduled on the device. Off by default.
- **Hydration Coach** (from v1.2.0): optional nudges, paced against your
  Water habit within active hours you choose, in a Gentle, Balanced or
  Supportive style. Off by default.
- **Focus Guard** (Android, from v1.2.0): pick apps and one combined daily
  budget; NextRep shows today's time and sends at most one gentle reminder
  a day when the budget is reached. It never blocks apps, needs Android's
  Usage Access, and keeps usage on the device. Off by default.
- **Backup & restore** to a `.nextrep` file.
- **About NextRep**: the installed version and build, privacy, the official
  source, and on Android a manual **Check for updates** that asks GitHub for
  the latest published release only when you tap it (from v1.2.0).
- A winter scene that respects reduced motion, large-text support and
  screen-reader labels.

**New in v1.3.0:**

- **Weekly Arc Review**: each Arc week's completion, consistency, XP,
  Perfect and Minimum Days, highlights and a short summary. Read-only.
- **Arc Consistency Calendar**: the 92 days as 13 week blocks, beside the
  Journey's path. Read-only.
- **Habit order, saved setup and Confirm & Start**: order your habits
  before an Arc starts, keep a setup for later, and confirm Day 1 on a
  screen that shows it.
- **Pause and Resume** (Rolling Arcs): pause from tomorrow; paused days are
  never missed days; your last day moves later.
- **Restart** with the same setup after typing RESTART; the old Arc stays
  in Arc History as "Ended early", and deleting it is a separate, optional,
  typed DELETE.
- **Completion sounds**: three bundled sets, on by default, quiet on
  silent, vibrate and Do Not Disturb, in **Sound & Feedback**.

All offline, with no new permission. Details: [CHANGELOG.md](CHANGELOG.md)
and the [v1.3.0 release notes](docs/releases/v1.3.0.md).

**In development for v1.4.0 (not in any release yet):**

- **Weekly Focus**: pick one habit to give extra attention for the current
  Arc week, from Today or the week's review; Today marks it and the Weekly
  Review shows how the week went for it. A suggestion is offered, never
  chosen for you. Backups made by v1.4.0 can't be restored into v1.3.0.
- **A refreshed Winter design**, a **Settings hub** (Reminders, Hydration
  Coach, Sound & Feedback, Focus Guard, Data & Backup, About) and **"About
  …" help sheets** on the screens that need explaining. In landscape, the
  Journey's header sits beside the path so the path keeps the full height.

- **Arc Progress widget** (Android): your Arc on the home screen: the day
  ("Day 18 of 92"), the Arc's progress, today's habit count ("4 of 6
  habits today") and the date it was updated. It is read-only: tapping it
  opens NextRep, and it has no buttons.
  - *Add it:* long-press an empty spot on the home screen, choose
    **Widgets**, find **NextRep → Arc Progress** and drag it to the home
    screen. *Resize it:* long-press it and drag its handles: 2×1 shows the
    day and count, a wider widget adds the Arc bar, and 2×2 or larger adds
    the habits bar and a Minimum Day or Perfect Day badge. At large text
    sizes the widget hides lower rows rather than cut them.
  - *What it shows:* counts only: no habit names, Journal, XP or streaks.
    Home screen only (never the lock screen). Anyone who can see your
    home screen can see it; remove it if you don't want that.
  - *Always dated:* NextRep updates it when you use the app, and it moves
    to the next day around midnight. Android may deliver that midnight
    update late (on Android 7–11 by several hours); the widget always shows
    the date it is for. If its information is older than a week, or it
    can't be read, it says "Open NextRep to update" or "Open NextRep"
    instead of guessing.
  - It stores a small file in the app's private storage, excluded from
    backups, and sends nothing anywhere.
- **Quick Hydration widget** (Android): today's Water count with a
  **"+1 glass"** button that logs one glass without opening NextRep.
  - *Add it:* **Widgets → NextRep → Quick Hydration**. It fits a 2×1 cell
    and grows to the side. Tapping the card opens NextRep; only the button
    logs a glass.
  - *What a tap does:* exactly what Today's "+" does for Water: the same
    XP, Minimum Day and Perfect Day rules. A tap counts at most once, and
    only for the day, Arc and count the widget is showing. If anything
    changed in between (you logged in the app, the day ended, the Arc was
    restarted or restored), the tap is refused and nothing is written. No
    sound, vibration or celebration plays from the home screen;
    achievements appear the next time you open NextRep.
  - *When it can't be sure:* if a glass may or may not have been saved
    (for example, Android stopped NextRep mid-save), the widget hides
    the button and says "Open NextRep to check today's Water" rather
    than risk a second glass. Opening NextRep shows the stored count.
  - *Quick taps:* taps faster than the widget can refresh count once: one
    glass per update of the widget. There is no Undo on the widget; use
    Today's "−". A tap from a closed app can take a few seconds to show.
  - *Force-stop:* after **Force stop** in Android's settings, what a tap
    does depends on the Android version: some versions ignore the button
    until NextRep is opened again, others open NextRep in the background
    and log the glass. Either way a tap never logs more than one glass.
  - At large text sizes it shows a read-only card that opens NextRep
    instead of shrinking the button. If you change the text size, the
    widget adapts at its next update (opening NextRep updates it). It shows no habit names, Journal or
    XP, sends nothing anywhere, and adds no permission.

## Download

Android APKs are published on the
[GitHub Releases](https://github.com/arunachaleswaranms/NextRep/releases)
page as `NextRep-v<version>-android.apk`, each with a `.sha256` checksum
file.

The newest release is always at the top of the
[Releases](https://github.com/arunachaleswaranms/NextRep/releases) page.
At the time of writing that is
[v1.3.0](https://github.com/arunachaleswaranms/NextRep/releases/tag/v1.3.0)
([release notes](docs/releases/v1.3.0.md)); v1.2.0
([release notes](docs/releases/v1.2.0.md)) came before it.

**Already using NextRep v1.2.0 or earlier?** Export a backup first, then
install v1.3.0 over your existing official app. **Don't uninstall first**:
uninstalling deletes your NextRep data. See [Updating](#updating).

Only download NextRep from this repository's Releases page. How to check a
download: [docs/DIRECT_DISTRIBUTION.md](docs/DIRECT_DISTRIBUTION.md).

There is no iPhone release. The app builds for iOS from source (below).

## Install on Android

Requires Android 7.0 or newer.

1. Download `NextRep-v<version>-android.apk` from
   [GitHub Releases](https://github.com/arunachaleswaranms/NextRep/releases)
   on your phone.
2. Open the downloaded file. Android may ask you to allow your browser or
   file manager to **install unknown apps**.
3. Allow it **only for the app you used to open the APK** (for example
   your browser or Files).
4. Tap **Install**, then open NextRep.
5. If you like, turn the "install unknown apps" permission off again
   afterwards in Settings.

You don't need to change any other security setting. Leave Google Play
Protect on.

## Updating

From v1.2.0, **About NextRep → Check for updates** tells you whether a
newer release is published and opens its page on GitHub when you tap
**View official release**. It never checks by itself and never downloads
anything. With v1.1.0 and earlier, check the Releases page.

1. Optional but recommended: **Export Backup** first (below).
2. Download the newer NextRep APK from the Releases page.
3. Open it and tap **Update**. It installs over your current NextRep and
   keeps your data.
4. **Don't uninstall first.** Uninstalling deletes the app's data.

Your data stays because every official release is signed with the same
key, and Android only accepts an update signed with it. Before a major
upgrade, export a backup anyway (below). An update that upgrades the
database (v1.3.0 moves from schema v6 to v7) only adds to it.

Going back to an older version isn't supported, and an older version can't
restore a newer backup: v1.2.0 refuses a v1.3.0 backup (format 4) and
changes nothing.

If Android refuses the update or reports a signing or package conflict,
stop. Don't uninstall to force it. Get the APK again from the Releases page
and check its checksum and signer
([docs/DIRECT_DISTRIBUTION.md](docs/DIRECT_DISTRIBUTION.md)).

## Backup & Restore

Open **Data & Backup** from Arc History (or from onboarding on a new
device):

- **Export Backup** writes everything (arcs, habits, history, XP,
  achievements and your Journal reflections) to a
  `nextrep-backup-YYYY-MM-DD.nextrep` file, wherever you choose in the
  system file dialog. If you use Focus Guard, it also holds the package
  names of the apps you chose and your budget, never any usage time.
- **Restore Backup** checks the whole file first, shows what it contains,
  and asks before replacing the data on this device. Reminders, Hydration
  Coach and Focus Guard come back turned off, with their settings kept.
  Turn them on again if you want them.
- Backup formats: v1.0.0 and v1.1.0 write formats 1 and 2, v1.2.0 writes
  format 3, and v1.3.0 writes format 4 (adding pauses, Arcs ended early and
  sound settings). Each version restores its own format and every older
  one; none restores a newer one.

**Backups are not encrypted by NextRep.** Anyone who can open the file can
read your reflections. Keep it somewhere you trust. The file includes a
checksum to detect accidental damage; it isn't a security feature.

## Privacy

No account, no server, no analytics, telemetry, ads or trackers, and no
cloud sync. NextRep works offline and never goes online by itself. v1.0.0
and v1.1.0 don't request the `INTERNET` permission. From v1.2.0 it is
requested for one thing: when you tap **Check for updates** in About, one
HTTPS request reads GitHub's latest public release information, sending
none of your NextRep data (GitHub still sees the request's usual details,
such as your IP address). Focus Guard's app usage stays on the device. A
share card leaves the app only when you tap Share and pick an app in the
system share sheet. It never includes your Journal or moods, and carries no
link in the image or its caption. Reminders are local notifications with
generic text. Your phone's own system backup may include app data if you
have it turned on.

Full details: [PRIVACY.md](PRIVACY.md).

## Build from source

Requires Flutter stable 3.47.x. Android builds need JDK 17–21. iOS builds
use Swift Package Manager, so CocoaPods isn't needed.

```bash
git clone https://github.com/arunachaleswaranms/NextRep.git
cd NextRep
flutter pub get
flutter run            # on a connected device or emulator
flutter test           # run the tests
```

An APK for your own device:

```bash
flutter build apk --debug
```

`flutter build apk --release` without a signing configuration is also
debug-signed. To sign with your own key, see
[docs/ANDROID_SIGNING.md](docs/ANDROID_SIGNING.md#building-your-own-copy).
A self-built APK can't update an official install (and vice versa),
because the signing keys differ. Move data between them with a backup.

Generated Drift code is committed. Only run
`dart run build_runner build` after editing database tables. If your
default `java` is newer than 21, point Gradle at JDK 21, e.g.
`JAVA_HOME=$(/usr/libexec/java_home -v 21) flutter build apk --debug`.

## License

[MIT](LICENSE) © 2026 Arunachaleswaran M S.

---

# Development

The rest of this README is for people working on the code.

## Architecture

```
lib/
  main.dart                 entry point: opens the DB, ProviderScope
  app/                      composition root, router, theme tokens
    dependencies.dart       Riverpod providers wiring infra → services
    arc_status.dart         lifecycle status → router redirect
    router/                 go_router routes, boot location, redirects
    theme/                  WinterColors tokens, spacing, radii, ThemeData
  core/                     framework-agnostic building blocks
    database/               Drift schema, migrations, converters, generated code
    errors/                 AppFailure model, reporter, ActionResult
    time/                   LocalDate, Clock abstraction
    utils/                  SerialQueue
  domain/                   pure Dart business logic (owns truth)
    winter_arc/             session model, arc kinds and seasonal rules,
                            participation, current-arc resolution,
                            setup/start/new arc, arc close-out
    habit/                  Habit, dated config (HabitHistory), edit rules,
                            NightTime, template catalogue, setup rules
    progress/               progress + day rules, streaks, arc history,
                            Minimum Day, tracking service, arc summary
    journey/                Journey day states, milestones, chapters
    achievement/            catalog, rules, reconciliation service
    reflection/             daily reflections (Journal), validation
    reminder/               preferences, pure planner, scheduler interface
    history/                Arc History read model
    backup/                 backup format (codec, checksum), validator,
                            store interface, export / restore service
    update/                 release versions, official source, GitHub
                            release validation, manual update checker
    insights/               pure cross-arc insight rules and service
    xp/                     XP rules, LevelRules
  data/                     Drift repositories, backup store, system file
                            picker adapter, local notification scheduler
  features/                 UI per feature: controller + screen + widgets
    onboarding/  habit_setup/  new_arc/  shell/  today/  habits/  journey/
    journal/  history/  reminders/  achievements/  celebration/  summary/
    backup/  insights/  about/
  shared/                   reusable widgets, formatting, winter_scene/
```

Every change to the current day (habit action, Minimum Day, habit edit)
takes the same path:

```
action → controller (serial queue) → HabitTrackingService (validates)
    → ProgressRepository.commitDay (one SQLite transaction:
      read day → DayRules.settle (pure: progress, completion, XP diff)
      → write progress / mode / revision + XP ledger)
    → controller re-reads persisted state → UI rebuilds
    → haptics / celebration derived from the commit
```

Several arcs can exist, but at most one is unfinished (setup or active).
Use cases resolve the arc explicitly (`CurrentArcService`): writes only reach
the active arc, and history screens load one arc by the id in their route
(`/arc/:sessionId/...`), never "the latest".

Streaks, levels, Perfect Days and Journey states are derived from stored
history, never stored. Achievement unlocks are derived too, then persisted
by an idempotent reconciliation outside the habit transaction. Animations
and haptics only react to persisted results. They never decide completion,
XP or achievements.

**Stack:** Flutter 3.47 / Dart 3.13 · Riverpod 3 (state + DI) · Drift 2
(SQLite) · go_router · intl · flutter_local_notifications (local reminders
only) · file_picker (system document UI for backups) · crypto (SHA-256) ·
http (the manual update check only) · package_info_plus (installed version)
· url_launcher (official pages in the browser).

## Quality gates

```bash
dart format .
flutter analyze
flutter test                     # unit + data + migration + widget tests
flutter test test/data/migration_test.dart test/data/migration_v3_test.dart \
  test/data/migration_v4_test.dart test/data/migration_v5_test.dart \
  test/data/migration_v6_test.dart test/data/migration_v7_test.dart \
  test/data/migration_v8_test.dart test/data/migration_chain_test.dart  # → v8
flutter test test/integration/phase12h_combined_flow_test.dart \
  test/integration/phase12h_metric_reconciliation_test.dart \
  test/integration/phase12h_backup_test.dart \
  test/integration/phase12h_layout_test.dart                         # v1.3 together
flutter test test/integration/phase13h_integration_test.dart \
  test/features/phase13h_midnight_test.dart \
  test/features/phase13h_journey_landscape_test.dart \
  test/integration/phase13h_layout_test.dart                         # v1.4 together
flutter test test/domain/backup_format_test.dart test/domain/backup_v2_test.dart \
  test/data/backup_restore_test.dart test/data/backup_v2_restore_test.dart \
  test/data/backup_v3_test.dart test/data/backup_v4_test.dart \
  test/data/backup_v5_test.dart test/data/phase10c_backup_test.dart \
  test/domain/arc_deletion_test.dart test/domain/insight_rules_test.dart
flutter test test/domain/seasonal_arc_test.dart test/domain/participation_test.dart \
  test/domain/time_before_test.dart test/domain/setup_habits_test.dart  # Phase 6
flutter test test/app/day_change_test.dart test/domain/date_edges_test.dart \
  test/features/phase7_lifecycle_test.dart \
  test/features/phase7_accessibility_test.dart                          # Phase 7
flutter test --coverage
flutter test integration_test -d <device-id> --no-uninstall   # on-device flows
flutter drive --profile --driver=test_driver/integration_test.dart \
  --target=integration_test/phase12h_performance_test.dart -d <device-id>  # timings (disposable device only)
flutter build apk --debug
flutter build apk --release      # debug-signed unless android/key.properties exists
flutter build appbundle --release
flutter build ios --simulator
flutter build ios --release --no-codesign
```

Release signing is documented in
[docs/ANDROID_SIGNING.md](docs/ANDROID_SIGNING.md). Brand assets come
from `flutter test tool/brand_assets/generate_brand_assets.dart`. A
synthetic backup for store screenshots comes from
`SCREENSHOT_DATE=<device date> flutter test tool/screenshots/generate_screenshot_backup.dart`
(see [docs/STORE_METADATA.md](docs/STORE_METADATA.md#screenshots)).

If your default `java` is newer than 21, point Gradle at JDK 21 for the build,
e.g. `JAVA_HOME=$(/usr/libexec/java_home -v 21) flutter build apk --debug`.

## CI

[`.github/workflows/flutter-ci.yml`](.github/workflows/flutter-ci.yml) runs on
every pull request and push to `main`:

- format check and analyze
- migration tests (v1 → v8), backup format tests (writes 5; reads 1, 2, 3,
  4 and 5), Focus Guard tests and manual update check tests
- the v1.3 suites of Phases 12B–12G (Weekly Review, Calendar, setup, Pause
  and Resume, Restart and deletion, completion sounds, with a check that
  the bundled sounds reproduce from source) and Phase 12H's integration
  suites (the features together, cross-screen reconciliation, the
  migration chain, backups, layouts and accessibility)
- the v1.4 suites of Phases 13B–13G and Phase 13H's (the v1.4 features
  together on a real database file, midnight on every screen, the
  landscape Journey, the remaining layout and accessibility scenes)
- the release qualification tests, then all tests
- Android debug and release builds. The CI release APK is debug-signed (CI
  holds no signing secrets). It is a compile and permission check only and
  is never distributed. Official APKs are built and signed on the
  maintainer's machine ([docs/ANDROID_SIGNING.md](docs/ANDROID_SIGNING.md)).
- native Android (JVM) tests of Focus Guard's background check and the
  completion-sound player, and a check that the sounds are stored
  uncompressed in the release APK
- a release permission audit: the APK must request exactly the expected
  permissions (`INTERNET` for the manual update check, notifications,
  vibrate, boot, Usage Access for Focus Guard, WorkManager's wake lock, an
  app-private receiver permission) and fails on exact-alarm, storage, media,
  contacts, accounts, camera, microphone, every-package visibility,
  overlay, install, network-state or foreground-service permissions, on any
  Accessibility, VPN or notification-listener service, and on an in-app
  WebView activity

## Explicitly deferred

Custom seasons or lengths, adding or deleting habits in a running arc, a
Minimum Day policy for clock-time habits, merge-import, encrypted backups,
cloud sync, accounts, social, health integrations, AI, backend, payments,
cancelling or deleting an active arc. See
[docs/PHASE_6.md](docs/PHASE_6.md#phase-7-handoff).

## Project history

NextRep was built in reviewed phases, one pull request each. The
user-facing history is in [CHANGELOG.md](CHANGELOG.md). Per-phase
implementation and qualification records:
[1](docs/PHASE_1.md), [2](docs/PHASE_2.md), [3](docs/PHASE_3.md),
[4](docs/PHASE_4.md), [5](docs/PHASE_5.md), [6](docs/PHASE_6.md),
[7](docs/PHASE_7.md), [8](docs/PHASE_8.md),
[8.5](docs/PHASE_8_5_PHYSICAL_ANDROID.md), [9](docs/PHASE_9.md),
[10A](docs/PHASE_10A.md), [10B](docs/PHASE_10B.md),
[10C](docs/PHASE_10C.md), [10D](docs/PHASE_10D.md),
[11A](docs/PHASE_11A.md), [11B](docs/PHASE_11B.md),
[11C](docs/PHASE_11C.md), [11D](docs/PHASE_11D.md),
[11E](docs/PHASE_11E.md), [11F](docs/PHASE_11F.md),
[12A](docs/PHASE_12A.md), [12A Addendum](docs/PHASE_12A_ADDENDUM.md),
[12E1](docs/PHASE_12E1.md), [12B](docs/PHASE_12B.md),
[12C](docs/PHASE_12C.md), [12D](docs/PHASE_12D.md),
[12E2](docs/PHASE_12E2.md), [12F](docs/PHASE_12F.md),
[12G](docs/PHASE_12G.md), [12H](docs/PHASE_12H.md),
[12I](docs/PHASE_12I.md).
Current status: [PROJECT_STATE.md](PROJECT_STATE.md).

Release documents:

- [docs/DIRECT_DISTRIBUTION.md](docs/DIRECT_DISTRIBUTION.md): official
  APKs and how to check them
- [docs/ANDROID_SIGNING.md](docs/ANDROID_SIGNING.md): the release key
- [docs/RELEASE_CHECKLIST.md](docs/RELEASE_CHECKLIST.md)
- [docs/releases/](docs/releases/): release notes

Google Play and App Store publication is not planned.
[docs/STORE_READINESS.md](docs/STORE_READINESS.md) and
[docs/STORE_METADATA.md](docs/STORE_METADATA.md) are kept as Phase 7–8
history.
