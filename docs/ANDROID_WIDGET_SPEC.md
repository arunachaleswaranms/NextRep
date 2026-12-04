# Android home-screen widgets specification (NextRep v1.4.0)

Two separate widgets:

1. **Arc Progress** (read-only): the current Arc day, progress through
   the Arc and today's habits done. Tap to open NextRep.
2. **Quick Hydration** (interactive): today's Water against its
   effective target, and one **+1 glass** action that logs through the
   same tracking path as Today. **Conditional** on the 13E1 probe.

Nothing here is implemented. It replaces the deferred outline of
[PHASE_12A.md § J](PHASE_12A.md#j-feature-d-android-home-screen-widget-feasibility--defer),
re-evaluated against the shipped v1.3.0 lifecycle (pauses, ended Arcs).
Decisions and the owner gate: [PHASE_13A.md](PHASE_13A.md); phases:
[V1_4_ROADMAP.md](V1_4_ROADMAP.md).

Labels: **CONFIRMED** (verified in the source at `main` `6cfec77`),
**PROPOSED** (a decision of this spec), **UNRESOLVED** (needs the 13E1
probe, device qualification or the owner). Everything is PROPOSED unless
it says otherwise. `T` is the device's local date.

---

## 1. Scope and status

| Widget | Phase | Status |
|---|---|---|
| Arc Progress | 13E2 | **GO, conditional on 13E1's launcher and component findings** (no headless code needed) |
| Quick Hydration | 13E3 | **CONDITIONAL** on Gate 13E1. If NO-GO: a labelled fallback (§ 6.9) or v1.5 |

Out of scope: editing or completing any habit from the Arc Progress
widget; any widget control besides "+1 glass"; XP, Journal, Focus Guard
or other habits on a widget; a widget configuration activity (it would
be a new exported activity); lock-screen or hub widgets; iOS WidgetKit.

## 2. What exists (CONFIRMED)

| Fact | Source |
|---|---|
| No widget, no `AppWidgetProvider`, no headless Dart entry point (`@pragma('vm:entry-point')`), no workmanager / `home_widget` / `shared_preferences` package | `AndroidManifest.xml`; `pubspec.yaml`, `pubspec.lock`; `grep` over `lib/` and `android/` |
| One Flutter engine, MainActivity's. Its method channels (`focus_guard`, `completion_sound`) are created per activity | `android/app/src/main/kotlin/com/nextrep/nextrep/MainActivity.kt:14-28` |
| The database is opened **once**, in `main()`, through `drift_flutter` 0.3.1 (`driftDatabase`, a background isolate owning one bundled-SQLite connection), `PRAGMA busy_timeout = 3000`, rollback journal (DELETE), not WAL | `lib/main.dart:79`; `lib/core/database/app_database.dart:43-64`; `docs/PHASE_12I.md` (journal mode on device) |
| `shareAcrossIsolates` is off, and `drift_flutter` documents that its sharing "does not work across databases opened by independent Flutter engines" | `app_database.dart:49-52`; `drift_flutter-0.3.1/lib/src/connect.dart:53-68` |
| Drift starts transactions with `BEGIN IMMEDIATE` | `drift-2.35.1/lib/src/sqlite3/database.dart:66-73` |
| Drift's SQLite and Android's SQLite must never open the file in the same process; Focus Guard's native reader runs in `:focus_guard` | `FocusGuardDatabase.kt:16-20`; [PHASE_11C.md](PHASE_11C.md#why-a-separate-process-for-the-database) |
| The only tracking write: `HabitTrackingService.perform(habitId, action, date, sessionId?)` → `ProgressRepository.commitDay` (one transaction that re-reads the day and settles it with `DayRules`) | `lib/domain/progress/habit_tracking_service.dart:146-189`; `lib/data/drift_progress_repository.dart:56-85` |
| Its eligibility check (`_trackableSession`: active Arc, the given `sessionId`, `date == today`, a participating date) runs **just before** the commit transaction, not inside it | `habit_tracking_service.dart:153`, `:368-391` |
| Rejections: `noActiveSession`, `arcCompleted` (closed, ended, or another Arc active), `staleDay`, `arcNotRunningToday` (paused, before joining, after the end), `habitNotFound`, `habitDisabled` | `lib/domain/winter_arc/current_arc_service.dart:101-130`; `habit_tracking_service.dart:159-174`, `:377-388` |
| **Increments stop at the effective target**: `value >= target ? value : (value + step).clamp(0, target)`. "+1" at the goal is a no-op that writes nothing. Today disables its "+" at the goal | `lib/domain/progress/habit_progress_rules.dart:47-53`, `:87-88`; `drift_progress_repository.dart:69-76`; `lib/features/today/widgets/habit_progress_tile.dart:201-234` |
| An increment builds on the value read inside the transaction, so a stale screen can't cause a lost update | `drift_progress_repository.dart:56-85` |
| XP is a function of the day's state, keyed `habit_completed:<habit>:<date>` and `perfect_day:<date>`, inserted with insert-or-ignore on a unique key: re-settling writes nothing | `lib/domain/progress/day_rules.dart:144-157`, `:243-285`; `lib/core/database/tables.dart:185-186` |
| **No command id or idempotency key.** A replayed "+1" adds a glass until the cap | `habit_tracking_service.dart:146-189` |
| Achievements are not part of the commit: Today queues `AchievementSync.run()` after a successful action; the app also syncs at launch | `lib/features/today/today_controller.dart:111-123`; `lib/app/app.dart:106-108` |
| Undo appears only when a commit granted a completion award ("Water complete · +15 XP", 4 s); a plain "+1" has no Undo, the user taps "−" | `lib/features/today/today_screen.dart:108-136`, `:298-310` |
| Sounds play only from Today with an active `SoundOrigin` (Today on top, foreground, same epoch), at most 1 s after the tap | `lib/features/sound/sound_origin_scope.dart:8-28`; `lib/domain/feedback/completion_feedback.dart:84-89` |
| Hydration Coach is reconciled after every Today commit through `arcRefreshProvider` → `_syncReminders()`, a UI-layer hook | `today_controller.dart:111`; `lib/app/app.dart:97`, `:176-185` |
| The reminder plugin caches what one engine scheduled; its first schedule in an engine replaces everything; the plugin stores pending notifications in one SharedPreferences JSON string with an unsynchronised read-modify-write | `lib/data/local_notification_scheduler.dart:20-23`, `:74-107`; `flutter_local_notifications-22.3.1/…/FlutterLocalNotificationsPlugin.java:538-556` |
| On resume the app reconciles Arcs, reminders and Focus Guard but **does not** re-read Today (`arcRefreshProvider` is bumped by commits and midnight only) | `lib/app/app.dart:98-104`, `:137-154` |
| The built-in Water habit is `water` ("Water Intake", count, target 8, minimum 3, glasses); Hydration Coach finds it by id; a custom "Water" (`custom_<hex>`) never counts | `lib/domain/habit/habit_template_catalog.dart:37-48`; `lib/domain/reminder/hydration_planner.dart:10-45` |
| A running Arc's habits can't be deleted, only switched off from the next challenge day; Water can be absent only if deleted during setup | `lib/domain/winter_arc/winter_arc_service.dart:340-348`; `habit_tracking_service.dart:284-290` |
| The day number can't be derived from the start date once pauses exist; `positionOn(date)` gives `ArcNotStarted`, `ArcInProgress`, `ArcFinished`, `ArcPaused`, `ArcEnded`; `dayTitle` renders them ("Day 18 of 92", "Paused after Day 18 of 92", "Ended early · Day 40 of 92", "Winter Arc complete") | `lib/domain/winter_arc/winter_arc_session.dart:315-334`, `:352-479`; `lib/shared/formatting/arc_labels.dart:14-24` |
| Today's completion is `DayCompletion(completed, total)` over the habits on that date, at that date's effective targets (Minimum Day included) | `lib/domain/progress/day_record.dart:7-33`; `lib/domain/progress/day_summary.dart` |
| Android Auto Backup is on (no `allowBackup` / `dataExtractionRules`); a device backup contains `app_flutter/nextrep.sqlite` and the notification plugin's SharedPreferences | `AndroidManifest.xml:31`; [PRIVACY.md](../PRIVACY.md#your-devices-own-backups) |
| `MainActivity` is exported; Flutter deep linking is on by default, so another app can open a route (the router's redirect still applies) | `AndroidManifest.xml:34-55` (no `flutter_deeplinking_enabled` meta-data); v1.3.0 security assessment |
| minSdk 24, targetSdk 36; AGP 9.1.0, Kotlin 2.4.0; WorkManager 2.10.1 is the only AndroidX runtime dependency added by the app | `android/app/build.gradle.kts`; `android/settings.gradle.kts:22-23`; [PHASE_12I.md](PHASE_12I.md#x-publication-outcome-gate-p) |
| CI checks the exact 7 permissions and a few named components, but has **no exported-component allowlist and no component count**: a new receiver would pass CI unnoticed. The "19 components identical" check is a manual `aapt2` diff at release | `.github/workflows/flutter-ci.yml:232-306`; `tool/release/prepare_android_release.sh`; [RELEASE_CHECKLIST.md](RELEASE_CHECKLIST.md) |
| Expedited WorkManager work below API 31 needs a foreground service, which the manifest removes and CI forbids | `AndroidManifest.xml:79-81`; `flutter-ci.yml:242`, `:275-278` |

Two Phase 12A § J statements no longer hold:

- "The day number is pure date arithmetic from the snapshot's start
  date": false since v1.3.0's pauses. The snapshot carries the day title
  for each date instead (§ 5).
- "The provider is an **exported receiver**": not necessarily. Android's
  system server delivers widget broadcasts with the system uid, which is
  allowed to reach non-exported components. Whether both providers can be
  `exported="false"` on every supported launcher is **UNRESOLVED**, the
  first question of the 13E1 probe (§ 9).

## 3. Technology (PROPOSED, owner decision G8)

| Option | Dependency | Android versions | Components added | Assessment |
|---|---|---|---|---|
| **Hand-written `AppWidgetProvider` + `RemoteViews` in Kotlin** | none | all (minSdk 24); responsive size maps on API 31+, size buckets from widget options below | the providers and one action receiver, all chosen by us | **Recommended.** The same approach as Focus Guard's native code: small, auditable, JVM-testable, no new library in the release audit |
| Jetpack Glance | `androidx.glance:glance-appwidget` + the Compose compiler plugin (a build change) | 23+ | Glance's own receiver base classes and its internal session receiver / worker | Not justified for two small layouts; a larger dependency and component surface to audit; Compose runtime in the APK |
| `home_widget` (Flutter plugin) | a new pub dependency | 21+ | its background receiver and service (exported status in its documented setup **not verified**: the package isn't in the local pub cache and was not fetched) | Still needs native RemoteViews layouts; stores data in SharedPreferences (in Auto Backup by default); doesn't solve the single-writer question (§ 6.3). **Not recommended** |

Flutter can't draw a home-screen widget: whatever the option, the layout
is native and fed with data.

## 4. Arc Progress widget (PROPOSED)

### 4.1 Content

| Element | Source | Notes |
|---|---|---|
| NextRep name / icon | static | |
| Day line | `dayTitle(positionOn(T))` from the snapshot | "Day 18 of 92", "Paused after Day 18 of 92", "Ended early · Day 40 of 92", "Winter Arc complete" |
| Progress through the Arc | the day number / 92 | a thin bar; not shown when paused before Day 1 data exists |
| Today | `completed / total` habits on today | "4 of 6 habits today"; with "Minimum Day" or "Perfect Day ✓" as text when they apply |
| Date stamp | the snapshot entry's date | "Thu 3 Dec": a stale render can always be recognised |
| Tap | opens NextRep (MainActivity, explicit, immutable PendingIntent, no data URI) | lands wherever the router sends a normal launch |

No habit name, no journal text, no XP, no streak, by default (G9).

### 4.2 Layouts

```
2×1 (min)                          4×2
┌───────────────────────┐          ┌──────────────────────────────────────┐
│ ❄ Day 18 of 92        │          │ ❄ NextRep                  Thu 3 Dec │
│ ▓▓▓░░░░░░  4/6 today  │          │ Day 18 of 92                          │
└───────────────────────┘          │ ▓▓▓▓▓░░░░░░░░░░░░░░░░░░░  20% of Arc  │
                                   │ 4 of 6 habits today                   │
                                   │ ▓▓▓▓▓▓▓▓▓▓▓▓▓░░░░░░░                  │
                                   └──────────────────────────────────────┘
```

- `widgetCategory="home_screen"` only. Resizable horizontally and
  vertically; `targetCellWidth/Height` on API 31+, `minWidth/minHeight`
  below; size buckets: narrow (2×1), wide (3–5×1), large (≥ 3×2).
- Text in `sp`; at large font scales the 2×1 layout drops the bar, never
  the numbers. Colours from the Winter palette with ≥ 4.5:1 text
  contrast; works on light and dark wallpapers (solid background).
- No animation.

### 4.3 States

| State | Shown | Counts |
|---|---|---|
| Active, challenge day | "Day N of 92", Arc bar, today's habits | yes |
| Active, pause scheduled for tomorrow | as above + "Pause starts tomorrow" | yes |
| Paused | "Paused after Day N of 92", "Resume in NextRep" | no |
| Seasonal Arc before its participation start | "Starts 1 Oct" / the `ArcNotStarted` title | no |
| Completed (or over, before close-out) | "Winter Arc complete" | no |
| Ended early | "Ended early · Day N of 92", "Open NextRep to start again" | no |
| Setup in progress | "Your setup is saved", "Open NextRep to start" | no |
| No Arc at all | "Start your Winter Arc" | no |
| **Stale**: no snapshot entry for `T` (unopened for longer than the horizon, clock moved back before the snapshot, time zone change) | "Open NextRep to update" + "Last updated Tue 1 Dec" | no |
| **Unavailable**: no snapshot, unreadable or unknown format, app data cleared | "Open NextRep" | no |

## 5. Snapshot contract (PROPOSED)

### 5.1 Rule

Dart computes **everything**; Kotlin only stores the file and picks the
entry for today. The widget never opens SQLite, never computes an Arc
day, a target or a completion, and never implements `DayRules` or
`HabitHistory` (a second progress engine, rejected in Phase 12A § J).

### 5.2 Content (format 1)

```json
{
  "format": 1,
  "generatedOn": "2026-12-03",
  "sessionId": 42,
  "home": "active",
  "days": [
    {
      "date": "2026-12-03",
      "state": "inProgress",
      "title": "Day 18 of 92",
      "dayNumber": 18,
      "totalDays": 92,
      "habitsDone": 4,
      "habitsTotal": 6,
      "minimumDay": false,
      "perfect": false,
      "pauseScheduled": false,
      "water": { "value": 3, "target": 8, "unit": "glasses", "reached": false }
    }
  ]
}
```

- `home`: `none` / `setup` / `active` / `completed` / `ended` (the
  router's home resolution); `state` per date mirrors `ArcDayPosition`
  (`notStarted`, `inProgress`, `paused`, `finished`, `ended`).
- `days`: **today and the next 6 dates**, each computed by Dart from the
  stored data with the same read models Today uses
  (`DaySummary.fromHistory` / `positionOn` / `DayRules.recordFor` /
  `HydrationDay.of`). Future dates are fully determined by stored data
  until the next write: pauses and goal revisions are stored ahead,
  Minimum Day exists only for today, and every write rewrites the
  snapshot. Entries after an open pause carry `paused` and no counts.
- `water` is null when the Arc has no built-in Water habit or Water is
  off that date. Its label on the widget is the fixed word "Water", not
  the habit's (possibly renamed, possibly personal) title.
- Size cap 8 KB; anything larger, malformed, of another `format`, or
  with dates out of order is treated as **unavailable**.

### 5.3 Storage

- `Context.noBackupFilesDir/widgets/snapshot.json`: app-private, **not
  in Auto Backup or device transfer**, so a snapshot can never arrive
  from another device or an old install. Removed with app data.
- Written by Kotlin through a new method channel
  (`com.nextrep.nextrep/widgets`, `publishSnapshot(json)`): write to a
  temporary file, `fsync`, rename; then ask `AppWidgetManager` to update
  every instance of both providers.
- **Invalidated before** every operation that replaces or removes Arc
  data (restore, Restart, Arc deletion, Cancel Setup): the file is
  deleted first and rewritten after, so a process death in between shows
  "Open NextRep", never the old Arc.

### 5.4 When Dart rewrites it

Next to the existing `_syncReminders` hooks in `_RoutedAppState`
(`lib/app/app.dart`), so no domain service learns about widgets:

| Trigger | Existing hook |
|---|---|
| Launch, and the relaunch after a restore (app epoch) | `initState` |
| Arc resolution changes (start, close-out, Restart) | `arcResolutionProvider` listener |
| Every persisted change to the active Arc (habit actions, Minimum Day, habit edits, pause / cancel / resume) | `arcRefreshProvider` listener |
| Resume | `onResume` |
| Local midnight with the app open | `DayChangeTicker` → `_onDayChanged` |
| Arc deletion | `arcsChangedProvider` |
| A widget command (§ 6) | the command's own completion |

A process death between a commit and its snapshot write leaves the
previous (one action older) snapshot; the next launch or resume corrects
it. Accepted residual (R-W5).

### 5.5 Rendering

- On every render the provider reads the file and picks the entry whose
  `date == LocalDate.now()` (java.time with core library desugaring,
  which the app already enables). A string comparison, not lifecycle
  arithmetic. No entry → **stale**.
- Re-render at the next local midnight with one inexact, non-wakeup
  `AlarmManager.set(RTC, …)` (no exact-alarm permission) targeting the
  provider; plus the launcher's own `onUpdate`. `updatePeriodMillis` = 0
  (no periodic wake-ups). Whether the system re-sends `APPWIDGET_UPDATE`
  after a reboot, and how a force-stop behaves, is probe item P7.
- Every render shows its entry's date (§ 4.1), so even a frozen
  render after a force-stop never claims to be "today" silently.

## 6. Quick Hydration widget (CONDITIONAL)

### 6.1 Content

```
2×1                                   3×1 / 4×1
┌──────────────────────────┐          ┌──────────────────────────────────────┐
│ 💧 Water        3 / 8    │          │ 💧 Water  3 / 8 glasses   [ +1 glass ]│
│ ▓▓▓▓░░░░░░  [ +1 glass ] │          │ ▓▓▓▓▓▓▓░░░░░░░░░░░░    Thu 3 Dec      │
└──────────────────────────┘          └──────────────────────────────────────┘
```

- The fixed label "Water", today's value, the **effective target** from
  the snapshot (Minimum Day included: "3 / 3 · Minimum Day"), a bar, the
  date, and one **+1 glass** button (≥ 48 × 48 dp).
- Goal reached: "8 / 8 · Goal reached ✓" and **no +1 button**, matching
  Today's disabled "+" (the existing cap; the widget adds no rule).
- The rest of the widget opens NextRep.

### 6.2 When "+1 glass" is offered

Only when the snapshot entry for `T` exists, the home Arc is active,
`T` is a challenge date (not paused, not before joining, not after the
end), the built-in Water habit is on today, and `value < target`.
Otherwise the widget shows the state's text (as § 4.3; "Water isn't in
today's habits" when Water is off or absent) and the tap opens NextRep.

### 6.3 The command path: one writer

The canonical command is the existing
`HabitTrackingService.perform(habitId: 'water', action: increment,
date: <entry date>, sessionId: <snapshot sessionId>)`: the same code,
validation, settlement and XP as Today. No Kotlin logic decides anything
about habits.

Two writers on one file are lock-safe here (`BEGIN IMMEDIATE`, busy
timeout, re-read inside the transaction), but a **second Flutter
engine** brings real hazards (§ 2): two migrations racing after an
update, the reminder plugin's per-engine cache and its unsynchronised
SharedPreferences write, Today stale until resume, and per-engine
achievement and sound state. So the design requires **exactly one engine
doing NextRep work at a time**. Candidate architectures for the probe:

| | Architecture | One writer | Cost / risk |
|---|---|---|---|
| **(A1)** | A process-level Kotlin `WidgetCommandCoordinator`: **forward** the command over a channel to MainActivity's engine when it is alive; otherwise start **one** headless `FlutterEngine` running a `@pragma('vm:entry-point')` widget entry point, and refuse new MainActivity work until it finishes (or hand the command over if MainActivity starts) | yes, if the hand-over is correct | Two engine kinds to keep consistent; the race when the user opens the app during a headless run must be proven safe |
| **(A2)** | One cached engine per process (`FlutterEngineCache`): MainActivity and widget commands share it; the coordinator creates it when a command arrives with no UI | yes, by construction | Changes how MainActivity gets its engine for the whole app; every plugin must work before an activity attaches; `main()`'s launch work must not do UI-only things without a view |
| (A3) | A transparent activity that boots Flutter | same issues as A1 | A visible flash; little gain |

**Recommendation:** probe **A2 first**, because it removes the
two-engine hazards by construction; fall back to A1 if a plugin or the
launch path can't run headless. The probe's evidence decides (Gate
13E1).

### 6.4 Command rules

| # | Rule |
|---|---|
| H1 | The `+1` PendingIntent: `getBroadcast`, an **explicit** component (`WidgetActionReceiver`, `exported="false"`), `FLAG_IMMUTABLE`, a unique request code per widget id, extras `{widgetId, sessionId, date}` only. It never carries a count, target, goal or XP. |
| H2 | The receiver checks the action and the extras' types and lengths (an int, an int, an ISO date of 10 characters); anything else is dropped and the widget re-rendered. |
| H3 | The receiver calls `goAsync()` and hands the command to the coordinator, which runs commands **one at a time, in order**, from an in-memory queue (bounded; beyond the bound, the widget shows the failure state). |
| H4 | **At most once.** A command is never retried, persisted or re-queued. A process death mid-command either committed (one glass) or didn't (none); the snapshot written afterwards shows which. This is the replay guarantee: there is no path that runs a tap twice. |
| H5 | **Deliberate taps are distinct.** Each tap is its own broadcast and its own `increment` on the value read inside the transaction; two quick taps log two glasses, as two taps on Today's "+" do, capped at the target. |
| H6 | An `expectedValue` compare-and-set is **not** used: two deliberate taps before the widget re-renders would carry the same value and the second would be lost. Rejected for that reason (recorded for review). |
| H7 | **Old widget data never writes to the wrong Arc or day.** `sessionId` ≠ the active Arc → `arcCompleted`; `date` ≠ today → `staleDay` (a tap on yesterday's render after midnight logs nothing and re-renders today's state with "New day: tap again"). Restore (shifted ids), Restart (new id) and deletion all change or remove the session id. |
| H8 | **Eligibility re-checked inside the transaction** (13E3 domain change): `_trackableSession`'s Arc and date checks move into the `commitDay` transaction, so a Restart, close-out or restore committed by another path between check and commit can't let a widget command write to an ended Arc. Today benefits too. |
| H9 | Before opening the database, the headless path compares the file's `user_version` with the app's `schemaVersion`; if they differ (an update not yet launched), it **doesn't migrate and doesn't log**: "Open NextRep to finish updating". Only the app's normal launch migrates. |
| H10 | After a successful commit: write the snapshot (the widget then shows the committed value), reconcile reminders (Hydration Coach parity: nudges re-planned, remaining ones cancelled at the goal), and set a "widget wrote" flag so the app's next resume bumps `arcRefreshProvider` and Today re-reads. |
| H11 | **Failure is never shown as success.** The success display is the re-rendered snapshot, written only after the commit returned. On any rejection or error: the snapshot is unchanged and the widget shows "Couldn't log a glass · Open NextRep" until the next render. Rejection reasons are not displayed beyond that sentence plus the state (paused, new day, goal reached). |
| H12 | XP and Perfect Day come from the commit itself, identical to Today. Achievements are **not** synced by the widget command: the next app launch or Today load syncs and celebrates them, as it does for unlocks earned from history. No sound and no in-app celebration for a widget log; the launcher's own touch feedback only. |
| H13 | **No Undo on the widget.** A mistaken glass is removed with "−" on Today, as a plain "+1" on Today is today. |
| H14 | The widget command doesn't require Hydration Coach to be on; logging Water and coaching are independent, as in the app. |

### 6.5 Concurrency

- App and widget: one engine at a time (§ 6.3) and one transaction at a
  time; each increment builds on the committed value. No overwrite.
- Several widget instances: one coordinator queue; every instance is
  re-rendered from the same snapshot.
- The `:focus_guard` process: unchanged (it touches only Focus Guard's
  tables; cross-process locking as today).

### 6.6 Lifecycle cases

| Case | Result |
|---|---|
| No active Arc / setup | no +1; "Open NextRep" |
| Water absent from the Arc | no +1; "Water isn't in today's habits" |
| Water off today (revision) | no +1; same text. Service would refuse (`habitDisabled`) anyway |
| Water renamed | works (id `water`); the widget still says "Water" |
| Custom habit titled "Water" | never touched (only id `water` is used) |
| Paused / pause scheduled | paused: no +1. Scheduled: today is still a challenge day, +1 works |
| Ended / completed | no +1 |
| Minimum Day | target = the minimum; the cap applies at it |
| Goal reached | no +1 |
| Perfect Day reached by the widget's glass | Perfect Day XP from the commit; "Perfect Day ✓" on the Arc Progress widget; no in-app celebration |
| Midnight / time zone / clock rollback | the render picks today's entry or none; a tap carries its date; `staleDay` refuses a mismatch |
| Restore, Restart, deletion | snapshot invalidated first; old `sessionId` refused |
| Force-stop | Android delivers nothing to a stopped app: taps do nothing until NextRep is opened. The widget's date stamp shows its age |
| Reboot | the launcher shows the last render; P7 decides how it refreshes |
| Offline | no network at any point |

### 6.7 Concurrency with Today's screen open

If the app is in the foreground and the user taps the widget (split
screen, or a launcher overlay), A2 runs the command in the same engine;
A1 forwards it. Today re-reads on the `arcRefreshProvider` bump that the
command triggers, exactly as after its own actions.

### 6.8 Battery and background limits

A command runs only when the user taps. No periodic work, no job, no
foreground service, no exact alarm, no wake-up. The probe measures the
cold-start time from tap to committed snapshot against the receiver's
`goAsync` budget (P3).

### 6.9 Fallback if 13E1 is NO-GO (labelled)

**"Open Water"**: the widget shows today's Water from the snapshot and a
button labelled **"Open Water"**, which opens NextRep on Today scrolled
to the Water card (an explicit-action intent to MainActivity, like Focus
Guard's nudge tap; no data URI). **It doesn't log.** The user taps "+"
in the app, through the existing path, with Undo, sound and
celebrations unchanged. Because MainActivity is exported, that entry
must only navigate, never write. It is never described as background
logging.

## 7. Security threat model

**Assets:** habit, XP and achievement integrity; the privacy of what the
user tracks; the integrity of the snapshot shown on the home screen.

**Actors:** other installed apps (may send any intent to exported
components); the launcher (holds our PendingIntents); anyone who sees the
unlocked home screen; device backup and transfer.

| # | Threat | Entry point | Mitigation | Residual |
|---|---|---|---|---|
| T1 | Another app forges "+1" | the action receiver | `exported="false"`: only NextRep's own PendingIntents (which run with NextRep's identity) reach it. No intent filter | none known |
| T2 | Another app forges broadcasts to a provider | the providers | Prefer `exported="false"` (P1). If a provider must stay exported: it handles **only** rendering broadcasts, never writes; optionally `android:permission="android.permission.BIND_APPWIDGET"` (P2). A forged update only re-renders the same snapshot | a re-render |
| T3 | The launcher or another app alters the PendingIntent's extras | `+1` PendingIntent | `FLAG_IMMUTABLE`; explicit component | none |
| T4 | Crafted or malformed extras | receiver | type / length checks (H2); values are only `sessionId` and `date`, both re-validated by the domain against the database; no count, target or XP accepted | none |
| T5 | Replay to farm XP or achievements | any | no retries (H4); XP keyed by habit and date (insert-or-ignore); increments capped at the target; no decrement on the widget | none |
| T6 | Stale widget writes to the wrong Arc or day | widget instance | H7, H8 | none |
| T7 | Deep link writes data | `MainActivity` (exported, deep linking on) | the fallback and every widget tap only navigate; no route performs a write on open (an existing rule to keep, tested in 13E3) | none new |
| T8 | Unintended background activity launch | PendingIntents | the +1 path never starts an activity; only an explicit tap on the widget body opens NextRep (an allowed user-initiated launch) | none |
| T9 | Snapshot tampering | the file | app-private storage; another app can't read or write it without root; malformed → unavailable | root only |
| T10 | Snapshot leaks off the device | backups | `noBackupFilesDir`: not in Auto Backup or transfer | none |
| T11 | Lock-screen exposure | widget category | `home_screen` only, never `keyguard`; probe confirms it isn't offered for the lock screen or hub on the test devices (P8) | OEM behaviour |
| T12 | Shoulder-surfing the home screen | display | counts and the fixed word "Water"; no habit names, journal, XP or streak (G9) | counts visible |
| T13 | A second database writer corrupts data | headless path | one engine at a time (§ 6.3); never Android SQLite in the main process; no native writes | probe-dependent |
| T14 | New permission or network | manifest | none needed: `AppWidgetProvider` needs no permission; CI's exact 7-permission check stays | none |
| T15 | A component slips in unaudited | build | CI gains an exported-component allowlist and asserts each widget component's exported flag (§ 12) | none |

## 8. Lifecycle and stale states (both widgets)

| Event | Snapshot | Widgets |
|---|---|---|
| Install / update without launch | none / the previous one | unavailable / last render (with its date) |
| App launch | rewritten | re-rendered |
| Commit in app | rewritten | re-rendered |
| Midnight, app closed | unchanged | alarm → next entry, or stale after 7 days |
| Clock moved back before `generatedOn` | unchanged | stale |
| Time zone change | unchanged | entry of the new local date, or stale |
| Restore / Restart / deletion | deleted first, rewritten after | "Open NextRep", then the new state |
| App data cleared / uninstall | removed | unavailable / removed by the launcher |
| Force-stop | unchanged | last render until the app is opened |
| Reboot | unchanged | last render; refresh per P7 |

## 9. Feasibility probe (13E1)

A temporary, debug-only probe in a debug source set, removed before the
phase's final commit (the Phase 11A model). Disposable emulators; the
owner's OnePlus only with explicit authorization. No release signing.

| # | Question | Pass condition |
|---|---|---|
| P1 | Do both providers work `exported="false"` (placement, update, resize, tap) on API 24/26 (if an image is available), 31, 34, 36 and the OxygenOS launcher? | updates and taps work everywhere |
| P2 | If not: does `android:permission="android.permission.BIND_APPWIDGET"` on an exported provider still receive the system's updates? | yes on all tested launchers |
| P3 | Cold process, A2 then A1: time from tap to committed snapshot; under `goAsync`'s budget with margin | p95 well under the budget on the emulator and the phone |
| P4 | A2: can every plugin NextRep registers initialise with no activity attached, and does `main()`'s launch work behave without a view? | no crash, no UI-only side effect |
| P5 | A1: user opens the app during a headless command; two engines never run NextRep work at once | the coordinator's hand-over holds under a scripted race |
| P6 | Headless start right after an app update (old `user_version`) | H9: no migration, no log, honest message |
| P7 | After reboot and after force-stop: does the provider get an update; how stale is the render | documented per launcher; the date stamp keeps it honest |
| P8 | Lock screen / hub: is the widget offered anywhere but the home screen? | no |
| P9 | Crafted intents: `am broadcast` to the receiver from shell and from a second test app; malformed extras | refused (not exported) / dropped |
| P10 | Reminder parity: a widget log re-plans Hydration Coach and cancels remaining nudges at the goal, with no lost pending notification | `dumpsys notification` / alarm list identical to the same log made on Today |
| P11 | Battery: no wake-ups beyond the midnight alarm (`dumpsys alarm`, `batterystats`) | as stated |
| P12 | Zero network (per-UID `netstats`) | zero bytes |

**Verdict rule:** GO for 13E3 only if P1 or P2, P3, P5 or P4, P6, P9 and
P10 pass. Otherwise NO-GO with the evidence, and the owner chooses the
fallback (§ 6.9) or v1.5.

## 10. Qualification matrix (13E2, 13E3, 13H)

| Area | Cases | Where |
|---|---|---|
| App state | app open; background; process killed; force-stopped; after reboot | emulator; phone (authorized) |
| Instances | one; several of each widget; both widgets together | emulator |
| Taps | single; rapid (10 in 3 s); concurrent with Today's "+" | emulator |
| Day | midnight with app closed and open; time zone change; clock rollback | emulator |
| Data | restore (formats 1–4/5); Restart; deletion; Cancel Setup | emulator |
| Lifecycle | Pause scheduled, paused, Resume; Minimum Day on / off; Seasonal before join; completed; ended | emulator |
| Water | absent; off today; renamed; custom "Water" present; goal reached; Perfect Day by a widget glass | emulator |
| Reminders | Hydration Coach on: re-plan after a widget log; nothing left at the goal | emulator |
| Security | shell and test-app intents; malformed extras; exported audit | emulator, CI |
| Launchers | Pixel Launcher (API 34, 36); OxygenOS launcher (the owner's OnePlus, authorized) | emulator, phone |
| API | 24 or 26 (if available), 31, 34, 36 | emulator |
| Accessibility | TalkBack labels, 48 dp, font scale 1.3× and 2×, display size, dark / light wallpaper contrast | emulator; phone (authorized) |
| Privacy | lock screen / hub; no backup of the snapshot (`bmgr` local transport) | emulator |
| Network | zero bytes per step | emulator |

## 11. Acceptance criteria

**Arc Progress (13E2)**

| # | Criterion |
|---|---|
| A1 | The snapshot is a pure function of the stored data and `T`; a test compares every field with Today's read model for generated Arcs (rolling, seasonal, late join, paused, ended, completed, Minimum Day) |
| A2 | Day titles equal `dayTitle(positionOn(date))` for every horizon date, including across a scheduled pause |
| A3 | No entry for `T` → stale text, never counts |
| A4 | Malformed, oversized or other-format snapshot → unavailable |
| A5 | The snapshot is rewritten on every trigger of § 5.4 (widget tests over `_RoutedAppState`) |
| A6 | Restore, Restart, deletion and Cancel Setup delete it before changing data |
| A7 | The file is in `noBackupFilesDir`; a `bmgr` local-transport backup doesn't contain it |
| A8 | No habit name, journal text, XP or streak appears on the widget |
| A9 | `home_screen` category only |
| A10 | Every state of § 4.3 rendered (JVM tests of the RemoteViews builder + emulator) |
| A11 | Contrast ≥ 4.5:1; 48 dp tap area; content description summarises the widget; font scale 2× keeps the numbers |
| A12 | No database access from Kotlin outside `:focus_guard` (a source test, like Focus Guard's) |
| A13 | CI's exported-component allowlist and the widget assertions pass; the permission set is still the 7 |
| A14 | Zero network; no wake-ups beyond the midnight alarm |

**Quick Hydration (13E3, if GO)**

| # | Criterion |
|---|---|
| W1 | One tap logs exactly one glass through `HabitTrackingService.perform` |
| W2 | Ten rapid taps log ten glasses or stop at the target; never more, never a lost committed tap shown as logged |
| W3 | Widget and Today taps interleaved: the final value equals the number of accepted increments, capped |
| W4 | The widget shows the new value only after the commit |
| W5 | Every rejection (no Arc, setup, paused, ended, completed, new day, other Arc, Water off, Water absent, goal reached) logs nothing and shows the failure or state text |
| W6 | The effective target equals Today's, Minimum Day included |
| W7 | Renamed Water works; a custom "Water" is never written |
| W8 | XP and Perfect Day XP equal the same log on Today (ledger rows compared) |
| W9 | Achievements unlocked by a widget log are stored and celebrated by the next app sync, once |
| W10 | No sound, no haptic from the app, no in-app celebration for a widget log |
| W11 | Today re-reads on the next resume after a widget log |
| W12 | Hydration Coach is re-planned; nothing left after the goal |
| W13 | Tap on yesterday's render after midnight → nothing logged, today's state rendered |
| W14 | Old `sessionId` after restore / Restart / deletion → nothing logged |
| W15 | Eligibility is checked inside the commit transaction (a test interleaves a Restart between check and commit) |
| W16 | Headless start on an un-migrated file → no migration, no log |
| W17 | The action receiver is not exported; shell and test-app broadcasts are refused |
| W18 | Malformed extras are dropped |
| W19 | PendingIntents are immutable and explicit (JVM test over the builder) |
| W20 | Exactly one engine does NextRep work at a time (probe architecture test) |
| W21 | No retry, persistence or re-queue of commands (source test + kill test) |
| W22 | Works with Hydration Coach off |
| W23 | Zero network |
| W24 | TalkBack: "+1 glass" labelled "Log one glass of water, 3 of 8 today"; result readable after the update |

## 12. Release audit and documentation changes (13E2)

- CI "Release permission audit": add an **exported-component allowlist**
  (the four exported components of v1.3.0, plus the providers only if P1
  fails), assert each widget component by name with its exported flag,
  assert `WidgetActionReceiver` `exported="false"`, and keep the exact 7
  permissions. The same checks in `tool/release/prepare_android_release.sh`.
- [RELEASE_CHECKLIST.md](RELEASE_CHECKLIST.md): the component baseline
  becomes 19 + the approved widget components, listed by name for the
  first time.
- [PRIVACY.md](../PRIVACY.md): what each widget shows, where the snapshot
  lives (not in backups), that the home screen is visible to anyone who
  sees the phone, and that nothing leaves the device.
- README: the widgets and how to add them.

## 13. Open decisions

| # | Question | Recommendation | Gate |
|---|---|---|---|
| G6 | Arc Progress widget in v1.4.0 | GO, after 13E1 | 13A |
| G7 | Quick Hydration widget | CONDITIONAL on 13E1; fallback "Open Water" or v1.5 | 13A, 13E1 |
| G8 | Technology | RemoteViews + AppWidgetProvider in Kotlin; no new dependency | 13A |
| G8a | Headless architecture | probe A2 first, then A1 | 13E1 |
| G9 | Privacy | counts and the fixed "Water" label only; `home_screen` only; no setting in v1.4 | 13A |
| G9a | Snapshot horizon | today + 6 dates | 13A |
| — | Widget Undo | none (use "−" on Today) | 13A |
| — | In-app celebration after a widget log | none | 13A |
