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
**PLATFORM** (documented Android behaviour, not NextRep code),
**PROPOSED** (a decision of this spec), **UNRESOLVED** (needs the 13E1
probe, device qualification or the owner). Everything is PROPOSED unless
it says otherwise. `T` is the device's local date.

**Revision 2** (independent review of PR #34): the command rules no
longer claim at-most-once execution without a mechanism. Invocation,
replay and duplicates (§ 6.5), commit versus refresh outcomes and
recovery (§ 6.6), the threat model and residual risks (§ 7), separate
GO / NO-GO criteria for each widget (§ 9) and the acceptance criteria
(§ 11) were rewritten.

---

## 1. Scope and status

| Widget | Phase | Status |
|---|---|---|
| Arc Progress | 13E2 | **GO, conditional on 13E1's launcher and component findings** (no headless code needed) |
| Quick Hydration | 13E3 | **CONDITIONAL** on Gate 13E1 (criteria Q1–Q15, § 9.4) and on the command semantics of G7a (§ 6.5). If NO-GO: a labelled fallback (§ 6.10) or v1.5 |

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
| Every write of a progress row sets its `updated_at` to the commit's clock reading (`insertOnConflictUpdate`). Instants are stored as Unix seconds. The domain's `DailyHabitProgress` doesn't carry `updated_at`; the repository reads it separately (`progressUpdatedAt`) | `drift_progress_repository.dart:186-199`, `:95-109`; `lib/domain/progress/daily_habit_progress.dart:24-28`; `lib/data/drift_arc_activity_repository.dart:54-58` |
| Achievements are not part of the commit: Today queues `AchievementSync.run()` after a successful action; the app also syncs at launch | `lib/features/today/today_controller.dart:111-123`; `lib/app/app.dart:106-108` |
| Undo appears only when a commit granted a completion award ("Water complete · +15 XP", 4 s); a plain "+1" has no Undo, the user taps "−" | `lib/features/today/today_screen.dart:108-136`, `:298-310` |
| Sounds play only from Today with an active `SoundOrigin` (Today on top, foreground, same epoch), at most 1 s after the tap | `lib/features/sound/sound_origin_scope.dart:8-28`; `lib/domain/feedback/completion_feedback.dart:84-89` |
| Hydration Coach is reconciled after every Today commit through `arcRefreshProvider` → `_syncReminders()`, a UI-layer hook | `today_controller.dart:111`; `lib/app/app.dart:97`, `:176-185` |
| `ReminderService.reconcile` is idempotent: it rebuilds the complete plan from stored state (preferences, the active Arc, the Water row and its `updated_at`). `_syncReminders` is best effort: a failure is reported and the next launch, resume, midnight or change reconciles again | `lib/domain/reminder/reminder_service.dart:43-50`, `:124-170`; `lib/app/app.dart:174-185` |
| A Hydration Coach nudge has one constant text, with no count | `lib/domain/reminder/reminder_plan.dart:139` |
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

### 2.1 What a widget tap delivers (PLATFORM)

| Behaviour | Status |
|---|---|
| A `PendingIntent` is a reusable token. The widget host (the launcher) holds it and may `send()` it any number of times until it is cancelled. Every send delivers the same Intent | PLATFORM (Android `PendingIntent` reference) |
| `FLAG_IMMUTABLE` stops the sender from changing the Intent (fill-in data is ignored). It doesn't stop the sender from **repeating** it | PLATFORM |
| So nothing per tap reaches the receiver: two taps on one render and one tap sent twice are the same Intent | PLATFORM (consequence of the two rows above) |
| The creator can replace the token's extras (`FLAG_UPDATE_CURRENT`, allowed with `FLAG_IMMUTABLE`) or invalidate it (`FLAG_CANCEL_CURRENT`); `FLAG_ONE_SHOT` allows a single send | PLATFORM |
| Whether a launcher ever dispatches one tap twice, keeps sending a token after it was replaced or cancelled, or how it handles a spent one-shot token | **UNRESOLVED**, launcher-specific (probe P20) |
| Whether Android redelivers a broadcast whose process died during `goAsync()` | **UNRESOLVED** (believed not; probe P17). The design must be safe either way (§ 6.5) |

Consequence: the immutable PendingIntent of H1 protects **what** a
command says, not **how often** it arrives. Any guarantee about
repetition has to come from NextRep's own state (§ 6.5).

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
| **Today uncertain**: a Quick Hydration command marker dated `T` (§ 6.6) | the day line; "Open NextRep to update" instead of today's habits | no |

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
      "water": { "value": 3, "target": 8, "unit": "glasses", "reached": false, "stamp": 1764750000 }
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
- `water.stamp` (today's entry only; null on later dates): the stored
  Water row's `updated_at` in Unix seconds, or `0` when there is no row
  yet. With `water.value` it forms the **render version** that a "+1"
  carries as a precondition (H1, H5, § 6.5). It is never displayed.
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
- **Command marker** (Quick Hydration only, § 6.6):
  `noBackupFilesDir/widgets/command.json`, `{"date": "2026-12-03",
  "startedAt": <Unix seconds>}`. Written (temporary file, `fsync`,
  rename) **before** a widget command's transaction; deleted only after
  a snapshot rebuilt from the database has been published. It is
  display-only: nothing ever reads it to run, retry or resume a command.
  Not in Auto Backup or device transfer; removed with app data.

### 5.4 When Dart rewrites it

Next to the existing `_syncReminders` hooks in `_RoutedAppState`
(`lib/app/app.dart`), so no domain service learns about widgets:

| Trigger | Existing hook |
|---|---|
| Launch, and the relaunch after a restore (app epoch) | `initState` |
| Arc resolution changes (start, close-out, Restart) | `arcResolutionProvider` listener |
| Every persisted change to the active Arc (habit actions, Minimum Day, habit edits, pause / cancel / resume) | `arcRefreshProvider` listener |
| Resume | `onResume` |
| The app goes to the background | `onPause` (13E2 addition: narrows R-W5) |
| Local midnight with the app open | `DayChangeTicker` → `_onDayChanged` |
| Arc deletion | `arcsChangedProvider` |
| A widget command (§ 6) | the command's own completion, from the database (§ 6.6) |

A publication failure, or a process death between an **in-app** commit
and its snapshot write, leaves the previous render, one action older and
dated. It is never a basis for a write: a "+1" from it carries the old
render version and is refused (H5), and that command republishes the
snapshot from the database. Widget commands don't have this gap: their
marker makes the render uncertain instead (§ 6.6). Residual R-W5
(§ 7.1).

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
- **Marker dated `T` present → today's counts are uncertain.** Quick
  Hydration shows the uncertain state of § 6.6 (no "+1"); Arc Progress
  keeps its day line (a Water log can't change it) and replaces today's
  habit count with "Open NextRep to update". A marker dated before `T` is
  ignored: the interrupted command was for an earlier date, so it can't
  change today's entry. The next publish deletes it.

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

Only when the snapshot entry for `T` exists, no command marker dated `T`
is present (§ 6.6), the home Arc is active, `T` is a challenge date (not
paused, not before joining, not after the end), the built-in Water habit
is on today, and `value < target`.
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
| H1 | The `+1` PendingIntent: `getBroadcast`, an **explicit** component (`WidgetActionReceiver`, `exported="false"`), `FLAG_IMMUTABLE`, a unique request code per widget id, extras `{widgetId, sessionId, date, value, stamp}` only: the ids and date of the render, and its **render version** (`value`, `stamp`; § 5.2). The version is a precondition, never a value to write: no extra is a count to set, a target, a goal or XP. Whether a re-render refreshes the token with `FLAG_UPDATE_CURRENT` or `FLAG_CANCEL_CURRENT`, and whether `FLAG_ONE_SHOT` adds anything, is decided by probe P20. |
| H2 | The receiver checks the action and every extra's type and range (integer ids, an ISO date of 10 characters, a value from 0 to the largest allowed target, a stamp ≥ 0); anything else is dropped, nothing runs, and the widget is re-rendered from the snapshot. |
| H3 | The receiver calls `goAsync()` and hands the command to the coordinator, which owns it from then on and runs commands **one at a time, in arrival order**, from a bounded in-memory queue (beyond the bound: dropped, re-rendered, nothing written). On receipt, the tapped instance is partially updated to "Logging…" without the button. That reduces accidental double taps; nothing relies on it. |
| H4 | **No automatic repetition.** A command is never retried, re-queued, persisted for later execution, or run again after a timeout, an engine hand-over or a process death. A hand-over between engines (A1) is a move, not a copy; if its outcome isn't reported back, the outcome is **unknown** (§ 6.6), never "failed, so run it again". H4 alone doesn't make a tap at-most-once, because the launcher can deliver the same PendingIntent again (§ 2.1). H5 does that. |
| H5 | **At most one commit per render version.** Inside the commit transaction, the command proceeds only if the stored Water row of `(sessionId, date)` still has the render's `value` and its `updated_at` second equals `stamp` (no row ⇔ `0` / `0`). Every committed increment changes `updated_at`, so a command commits at most once per version, however many deliveries arrive: repeated sends, duplicate deliveries, replays, a second widget instance of the same render, or a redelivery after a process death. A mismatch writes nothing; the command republishes the snapshot from the database and claims neither a log nor a failure (§ 6.6). Limitations: § 6.5. |
| H6 | **Consecutive taps.** A tap on a render published after the previous commit carries the new version and logs one more glass. Taps on the **same** render, faster than the widget updates, can't be told apart from a replay (§ 2.1): the first commits and the rest are refused. Rapid taps therefore log **one glass per widget update**, and Today's "+" stays the way to log several glasses quickly. This replaces the first revision's rules (every tap counted; compare-and-set rejected because it would drop a second deliberate tap): without a version, a replay and a deliberate tap are the same Intent, and nothing at all would bound repeated sends. Owner decision G7a. |
| H7 | **Old widget data never writes to the wrong Arc or day.** `sessionId` ≠ the active Arc → `arcCompleted`; `date` ≠ today → `staleDay` (a tap on yesterday's render after midnight logs nothing and re-renders today's state). Restore (shifted ids), Restart (new id) and deletion all change or remove the session id. A Water change made on Today changes the version (H5). |
| H8 | **Eligibility and version checked inside the transaction** (13E3 domain change): `_trackableSession`'s Arc and date checks and H5's version check run inside the `commitDay` transaction, which reads the row's `updated_at` there (the domain's `DailyHabitProgress` doesn't carry it today). A Restart, close-out, restore or Today action committed by another path between receipt and commit can't let a widget command write. Today gains the in-transaction Arc and date check; its own taps carry no version and keep counting each tap. |
| H9 | Before opening the database, the headless path compares the file's `user_version` with the app's `schemaVersion`; if they differ (an update not yet launched), it **doesn't migrate and doesn't log**: "Open NextRep to finish updating". Only the app's normal launch migrates. |
| H10 | **Order of a command:** (1) H2's checks; (2) write the command marker (§ 5.3) and `fsync` it; if that fails, refuse before the transaction (nothing written); (3) the transaction: H7, H8, H5, then the increment through `perform`; (4) after a commit **or** a refusal, rebuild the snapshot from the database (never from the command's own result) and publish it, then delete the marker; (5) after a commit, reconcile reminders (best effort; Hydration Coach parity: nudges re-planned, the rest cancelled at the goal); (6) mark Today for a re-read on the next resume. Steps 4–6 never repeat step 3. |
| H11 | **Honest outcomes** (§ 6.6). A definite rejection or rollback is shown as "Couldn't log a glass · Open NextRep" (or as the state: paused, new day, goal reached). A commit is never shown as a failure, whatever happens after it. An unknown outcome is shown as unknown ("Open NextRep to check today's Water"), never as a failure or a success, and never with a "+1" button. The success display is a snapshot rebuilt from the database after the commit. |
| H12 | XP and Perfect Day come from the commit itself, identical to Today. Achievements are **not** synced by the widget command: the next app launch or Today load syncs and celebrates them, as it does for unlocks earned from history. No sound and no in-app celebration for a widget log; the launcher's own touch feedback only. |
| H13 | **No Undo on the widget.** A mistaken glass is removed with "−" on Today, as a plain "+1" on Today is today. |
| H14 | The widget command doesn't require Hydration Coach to be on; logging Water and coaching are independent, as in the app. |

### 6.5 Invocation, replay and duplicates

**What NextRep can and can't tell apart.** The receiver sees only the
render's extras (§ 2.1). Under H4 and H5:

| Case | Example | Distinguishable? | Outcome |
|---|---|---|---|
| Consecutive taps, each after the widget updated | tap, see 4 / 8, tap | yes: a new version | each logs one glass, up to the target |
| Taps faster than the update | a quick double tap | no: one render, one version | the first logs; the others write nothing |
| Repeated sends of one PendingIntent | the launcher sends it again | no | at most one glass per version |
| Duplicate delivery of one send | a platform redelivery (P17); an internal double run | no | at most one glass: H4 forbids internal re-runs, H5 backstops |
| Accidental replay of an old render | a frozen render after a force-stop; yesterday's render; a render older than a Today change | yes: version, date or session differs | refused; the snapshot is republished |
| Another app's broadcast | `am broadcast`, a third-party app | never delivered: the receiver isn't exported (P9) | none |
| Malformed extras | wrong types, missing fields | yes | dropped (H2) |
| A host that sends again after every update | a misbehaving launcher | no: it looks like the user tapping each update | one glass per update, up to the target (R-W1) |
| Process death before the commit | — | through the marker | nothing written; uncertain until a database read (§ 6.6) |
| Process death after the commit | — | through the marker | one glass; uncertain until a database read; a later send of the same token is refused (H5) |

**Strategies considered** (none implemented):

| Strategy | Mechanism | Rapid taps | Replays and duplicates | Process death | New persistence | Verdict |
|---|---|---|---|---|---|---|
| S0. Per-tap counting (first revision) | none | every delivery counts | each repeat adds a glass, up to the target | only internal retries excluded | none | **Rejected**: no replay protection, so no at-most-once claim is possible |
| **S1. Render version, checked in the transaction** | the Water row's `(value, updated_at)` carried by the render and compared inside `commitDay` (H5) | one glass per update | at most one commit per version | atomic with the commit: a send after a committed death is refused | none in the database; the snapshot gains `stamp`; the display-only marker (§ 6.6) | **Recommended** (G7a), subject to criteria Q4, Q5 and Q7 |
| S2. Time-window debounce | ignore a second command within N ms | drops fast deliberate taps | only inside the window | in memory only | none | Rejected (a heuristic, not a guarantee) |
| S3. Per-render token ledger in a file | a random token per render, consumed (with `fsync`) before the commit | one per update | at most once per token, without S1's one-second limit | a death between consumption and commit loses the tap, never doubles it | a file in `noBackupFilesDir` (not backed up, no schema change) | Alternative; more native code; needs separate owner approval |
| S4. Command table in the database | a unique token row inserted in the commit transaction | one per update | at most once per token, atomically | atomic | **schema v8**: a migration in v1.4.0 even without Weekly Focus, shared with Weekly Focus's v8, the Focus Guard native gate moved, the table carried by Auto Backup and excluded from the JSON backup | Not recommended; needs separate owner approval |
| S5. `FLAG_ONE_SHOT` per render | the system refuses a second send of a token | one per update | the system drops repeats of the same token | the token is spent even when the commit didn't happen: the button stays dead until a re-render | none | Defence in depth at most, if P20 shows launchers handle it; never the guarantee |

**Token lifetime under S1.** A render version is valid from the publish
that rendered it until the next write to that Water row (from the widget
or Today), local midnight (`date`), or a Restart, restore or deletion
(`sessionId`). With `FLAG_UPDATE_CURRENT`, each publish also replaces
the extras of the one token per widget instance, so a host can only send
the latest render's version (P20 confirms per launcher).

**Several instances.** Every instance renders the same snapshot and
carries the same version. Across instances, a version commits once and
every instance is re-rendered from the republished snapshot. Each
instance has its own request code, and P20 confirms that refreshing one
instance's token doesn't break another's.

**Limitations of S1 (stated, not hidden):**

1. It can't tell a deliberate second tap on the same render from a
   replay: rapid taps collapse to one glass per update (R-W2).
2. It doesn't bound a host that sends again after every update: one
   glass per update until the target, XP once per habit and date (R-W1).
   An app that can tap the screen (an accessibility service) has the
   same power on Android; NextRep can't prevent either.
3. `updated_at` has one-second resolution. Three writes to the same row
   within one second, or a clock set back to the exact second of an
   earlier write, could make an older version current again
   (theoretical; still capped at the target) (R-W3).
4. The guarantee is **at most one commit per version**, not exactly
   once per tap: a tap can be refused or interrupted, and is then shown
   as the stored value or as uncertain (§ 6.6), never as logged.

**Conclusion.** With S1, NextRep can claim: no internal repetition (H4),
and at most one committed glass per render version, decided atomically
with the commit and holding across a process death (H5). It can't claim
exactly-once taps, nor protection from a host that keeps sending after
each update. If the owner rejects S1's rapid-tap behaviour (G7a), no
replay protection remains within the approved constraints: direct
logging then stays out of v1.4.0 and the recommendation is the labelled
"Open Water" fallback (§ 6.10).

### 6.6 Command outcomes and recovery

The command marker (§ 5.3) is written before the transaction and removed
only after a snapshot rebuilt from the database is published. A render
that finds a marker dated `T` therefore never presents today's counts as
confirmed.

| # | Outcome | Database | What the widget knows | Widget shows | Recovery |
|---|---|---|---|---|---|
| O1 | Rejected before commit (H2, H7, H8, H9, version mismatch, goal reached, queue full, marker write failed) | unchanged (definite) | the refusal | the republished state; "Couldn't log a glass · Open NextRep" only for errors, nothing extra for a version mismatch (the stored value is shown) | none needed; the marker is deleted after the republish |
| O2 | Transaction failed (an error from `commitDay` before it returned) | unchanged: SQLite's atomic commit rolls back, and a hot rollback journal is rolled back on the next open (P18 confirms) | the error | "Couldn't log a glass · Open NextRep", after a database read when possible | a read-only rebuild republishes; if it fails, the marker stays and the render is uncertain (O6) |
| O3 | Committed (`commitDay` returned) | one glass more (or unchanged at the goal) | the commit | the snapshot rebuilt from the database | — |
| O4 | Snapshot publication failed after the commit | one glass more | the commit, and the publish error | "Glass logged · Open NextRep to refresh", rendered directly to the instances with no count, no "+1"; the marker stays | the next app launch or resume publishes from the database and deletes the marker |
| O5 | Reminder reconciliation failed after the commit | one glass more | the commit | the published snapshot: the log is the outcome | `reconcile` rebuilds the plan from storage at the next launch, resume, midnight with the app open, or command; until then today's earlier plan stands (constant text, no count) (R-W6) |
| O6 | Process died; the widget doesn't know the outcome | unchanged or one glass more | the marker, nothing else | "Open NextRep to check today's Water" with its date; no "+1"; never "failed", never the old value as current | the app's launch publishes from the database, deletes the marker and reconciles reminders; a send of the tapped token is refused if the commit happened (H5) |

**Recovery rules.**

| # | Rule |
|---|---|
| C1 | **Never repeat.** No path runs an increment again whose outcome is unknown (H4); a send of the same token after a committed death is refused (H5). |
| C2 | **Storage first.** Every recovery and every success display reads the stored value through the normal snapshot builder (the read models of § 5.2), never the command's own result and never "old value + 1". O4 is the one display built without a database read, and it shows no count. |
| C3 | **Mark, don't guess.** While a marker dated `T` exists, both widgets show today's counts as uncertain (§ 5.5), with no "+1". |
| C4 | **Explain without inviting a repeat.** Uncertain: "Open NextRep to check today's Water". Committed but not refreshed: "Glass logged · Open NextRep to refresh". Definite failure: "Couldn't log a glass · Open NextRep". A refusal for an out-of-date render shows the stored value only, with no claim and no prompt to tap again. |
| C5 | **Reminders follow storage.** After any recovery, `ReminderService.reconcile` rebuilds Hydration Coach's plan from the stored Water value and its `updated_at`; it is idempotent, so running it again is harmless. A reconciliation failure never changes the command's outcome. |
| C6 | **Today re-reads** on the next resume or launch after any widget command, whatever its outcome. |
| C7 | **Expiry.** A marker dated before `T` no longer affects any render (§ 5.5) and is deleted by the next publish. |

**Fault points** (probe P18 in debug-only code; criteria W28–W34 in
13E3):

| Point | Kill or fault at | Expected database | Expected display | Expected recovery |
|---|---|---|---|---|
| K1 | after receipt, before the marker | unchanged | the previous render (no marker) | none needed |
| K2 | after the marker, before `BEGIN` | unchanged | uncertain (O6) | app launch: stored value; marker deleted; a send of the tapped token commits one glass, because nothing was committed |
| K3 | inside the transaction, before `COMMIT` | unchanged (rolled back) | uncertain (O6) | as K2 |
| K4 | right after `COMMIT`, before the snapshot write | one glass more | uncertain (O6), never "failed" | app launch: stored value; a send of the tapped token is refused (H5); reminders re-planned |
| K5 | during the snapshot write (temporary file written, before the rename) | one glass more | uncertain (O6); the old snapshot intact | as K4 |
| K6 | after the publish, before the marker is deleted | one glass more | uncertain (O6), conservatively, although the snapshot is right | the next publish deletes the marker |
| K7 | during reminder reconciliation (the plugin's pending-list write) | one glass more | the published value | the next `reconcile` re-plans from storage; the plugin's pending list is intact (its old or new form, never corrupt) |
| K8 | A1 only: after forwarding to MainActivity's engine, with no reply (kill or timeout) | unchanged or one glass more | uncertain (O6) | never run again in another engine; as K4 |
| F1 | an injected I/O error on the snapshot write, no death | one glass more | O4 | as O4 |
| F2 | an injected error from `reconcile`, no death | one glass more | the published value | as O5 |

### 6.7 Concurrency

- App and widget: one engine at a time (§ 6.3) and one transaction at a
  time; each increment builds on the committed value. No overwrite. A
  Today action changes the Water version, so a widget render older than
  it is refused and republished (H5, H7).
- With the app in the foreground and the user tapping the widget (split
  screen, or a launcher overlay), A2 runs the command in the same engine
  and A1 forwards it. Today re-reads on the `arcRefreshProvider` bump that
  the command triggers, exactly as after its own actions.
- Rapid taps and several instances: § 6.5. The coordinator's queue
  serialises them; the version decides which commit.
- The `:focus_guard` process: unchanged (it touches only Focus Guard's
  tables; cross-process locking as today).

### 6.8 Lifecycle cases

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
| Interrupted command | uncertain until the app publishes from the database (§ 6.6) |
| Force-stop | Android delivers nothing to a stopped app: taps do nothing until NextRep is opened. The widget's date stamp shows its age |
| Reboot | the launcher shows the last render; P7 decides how it refreshes |
| Offline | no network at any point |

### 6.9 Battery and background limits

A command runs only when the user taps. No periodic work, no job, no
foreground service, no exact alarm, no wake-up. The probe measures the
cold-start time from tap to committed snapshot against the broadcast's
time limit under `goAsync` (P3), and records how standby buckets, the
cached-app freezer and OEM battery managers treat the receiver (Q15).

### 6.10 Fallback if 13E1 is NO-GO (labelled)

**"Open Water"**: the widget shows today's Water from the snapshot and a
button labelled **"Open Water"**, which opens NextRep on Today scrolled
to the Water card (an explicit-action intent to MainActivity, like Focus
Guard's nudge tap; no data URI). **It doesn't log.** The user taps "+"
in the app, through the existing path, with Undo, sound and
celebrations unchanged. Because MainActivity is exported, that entry
must only navigate, never write. It is never described as background
logging. It needs no command path, no marker and no version, and is
qualified with the read-only criteria (§ 9.3) plus T7.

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
| T4 | Crafted or malformed extras | receiver | type and range checks (H2); the extras are ids, a date and a render version, all re-checked by the domain against the database inside the transaction; the version is only a precondition; no count to set, target or XP is accepted | none |
| T5 | Repeated sends or replay of the "+1" PendingIntent (to inflate Water, complete it, or farm XP) | the launcher (holds the token); a platform redelivery | no internal repetition (H4); at most one commit per render version, checked in the transaction (H5, § 6.5); date and session checks (H7); increments capped at the target; XP keyed by habit and date (insert-or-ignore); no decrement on the widget | a host that sends again after **every** update adds one glass per update, up to the target, and Water's completion XP once (R-W1); not preventable on Android |
| T6 | Stale widget writes to the wrong Arc or day | widget instance | H7, H8 | none |
| T7 | Deep link writes data | `MainActivity` (exported, deep linking on) | the fallback and every widget tap only navigate; no route performs a write on open (an existing rule to keep, tested in 13E3) | none new |
| T8 | Unintended background activity launch | PendingIntents | the +1 path never starts an activity; only an explicit tap on the widget body opens NextRep (an allowed user-initiated launch) | none |
| T9 | Snapshot tampering | the file | app-private storage; another app can't read or write it without root; malformed → unavailable | root only |
| T10 | Snapshot leaks off the device | backups | `noBackupFilesDir`: not in Auto Backup or transfer | none |
| T11 | Lock-screen exposure | widget category | `home_screen` only, never `keyguard`; probe confirms it isn't offered for the lock screen or hub on the test devices (P8) | OEM behaviour |
| T12 | Shoulder-surfing the home screen | display | counts and the fixed word "Water"; no habit names, journal, XP or streak (G9) | counts visible |
| T13 | A second database writer corrupts data | headless path | one engine at a time (§ 6.3); never Android SQLite in the main process; no native writes | probe-dependent (Q2) |
| T14 | New permission or network | manifest | none needed: `AppWidgetProvider` needs no permission; CI's exact 7-permission check stays | none |
| T15 | A component slips in unaudited | build | CI gains an exported-component allowlist and asserts each widget component's exported flag (§ 12) | none |
| T16 | NextRep runs one command twice (a retry after a timeout, an A1 hand-over that also runs headless) | coordinator | a command has one owner and is never re-run (H4); an unreported hand-over is an unknown outcome (O6, K8); H5 backstops | none known (Q4, Q8) |
| T17 | An uncertain or misreported outcome leads the user to log the same glass again | display | a commit is never shown as a failure; an unknown outcome is shown as unknown, without "+1" (H11, C3, C4); a send of a render older than the commit is refused (H5) | the user can still add a glass on Today after checking (their choice) |
| T18 | Stale progress presented as current | snapshot, marker | every render is dated; no entry for `T` → stale; marker dated `T` → uncertain (§ 5.5); a "+1" from an old render is refused (H5) | an in-app commit followed by a process death before its publish (R-W5) |

### 7.1 Residual risks

Accepted only with the owner's decision; none of them is shown to the
user as solved.

| # | Residual | Bound | Where decided |
|---|---|---|---|
| R-W1 | A host that sends the "+1" token again after every update adds one glass per update | the target; XP once per habit and date; the same power as an app that can tap the screen | G7a |
| R-W2 | Rapid taps on one render collapse to one glass per update | visible: the widget shows the stored value; Today's "+" logs quickly | G7a |
| R-W3 | One-second `updated_at` resolution, or a clock set back to the exact second of an earlier write, could make an older version current again | theoretical; the target | G7a |
| R-W4 | An interrupted command keeps today's counts uncertain until the app is opened | uncertain, never wrong; a marker dated before `T` expires (C7) | G7b |
| R-W5 | An in-app commit followed by a process death or publish failure, before its snapshot write, leaves a render one action older (dated) | the next launch, resume, pause or widget command republishes; a "+1" from it is refused (H5) | G6, G7b |
| R-W6 | A failed reminder reconciliation after a widget commit leaves today's earlier Hydration Coach plan until the next reconcile | today only; constant text with no count; the next launch, resume or command re-plans from storage | G7b |
| R-W7 | Launcher-specific token handling (double dispatch, stale tokens, one-shot) | P20 per tested launcher; H5 holds whatever the launcher does | 13E1 |
| R-W8 | Physical-device and OEM behaviour (OxygenOS launcher, lock screen, hub, battery manager) | NOT RUN until the owner authorizes each device; never recorded as PASS | 13E1, 13H, 13I |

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
| Widget command interrupted (process death) | unchanged or rewritten; marker present | uncertain until the app publishes from the database (§ 6.6) |
| Snapshot write failed after a widget commit | unchanged; marker present | "Glass logged · Open NextRep to refresh", then uncertain (O4) |

## 9. Feasibility probe and GO / NO-GO criteria (13E1)

### 9.1 Rules of evidence

- A temporary, debug-only probe in a debug source set, removed before
  the phase's final commit (the Phase 11A model). Disposable emulators.
  The owner's OnePlus **only with explicit authorization**. No release
  signing. The fault points of § 6.6 exist only in the probe's debug
  code, never in product code.
- Every criterion is recorded as **PASS**, **FAIL**, **NOT RUN** or
  **N/A**, with its evidence (command, log, `dumpsys` output). A
  physical-device check that wasn't authorized is **NOT RUN**, never
  PASS, and is never inferred from an emulator result.
- **A 13E1 GO is a feasibility decision** about a design on debug
  builds. It is **not production qualification**, and is never reported
  as one. Every criterion is proven again on product code at its later
  stages:
  - **E**: the early probe (13E1), emulator, debug build. Mandatory for
    the GO decision.
  - **I**: the implementation gate (the 13E2 or 13E3 PR): unit, widget,
    JVM and source tests, and the emulator matrix of § 10.
  - **R**: release qualification (13H matrix; 13I's signed, minified
    candidate). R8 can strip a headless entry point or a plugin
    registrant that a debug probe kept, so the interactive path is
    re-run on the minified build.
- Categories: **S** security, **D** data integrity, **P** privacy,
  **O** operations (time, battery, launcher behaviour).

### 9.2 Probe questions

| # | Question | Pass condition |
|---|---|---|
| P1 | Do both providers work `exported="false"` (placement, update, resize, tap) on API 24/26 (if an image is available), 31, 34, 36 and the OxygenOS launcher? | updates and taps work everywhere |
| P2 | If not: does `android:permission="android.permission.BIND_APPWIDGET"` on an exported provider still receive the system's updates? | yes on all tested launchers |
| P3 | Cold process, A2 then A1: time from tap to committed snapshot, against the broadcast's time limit under `goAsync` | p95 well under the limit on the emulator (and on the phone if authorized) |
| P4 | A2: can every plugin NextRep registers initialise with no activity attached, and does `main()`'s launch work behave without a view? | no crash, no UI-only side effect |
| P5 | A1: user opens the app during a headless command; two engines never run NextRep work at once | the coordinator's hand-over holds under a scripted race |
| P6 | Headless start right after an app update (old `user_version`) | H9: no migration, no log, honest message |
| P7 | After reboot and after force-stop: does the provider get an update; how stale is the render | documented per launcher; the date stamp keeps it honest |
| P8 | Lock screen / hub: is the widget offered anywhere but the home screen? The hub only where an emulator image supports it; otherwise NOT RUN | no |
| P9 | Crafted intents: `am broadcast` to the receiver from shell and from a second test app; malformed extras | refused (not exported) / dropped |
| P10 | Reminder parity: a widget log re-plans Hydration Coach and cancels remaining nudges at the goal, with no lost pending notification | `dumpsys notification` / alarm list identical to the same log made on Today |
| P11 | Battery: no wake-ups beyond the midnight alarm (`dumpsys alarm`, `batterystats`) | as stated |
| P12 | Zero network (per-UID `netstats`) | zero bytes |
| P13 | Repeated sends: the probe's harness sends the tapped PendingIntent again (1, 5 and 20 times) before and after the re-render | at most one commit per render version; refused sends write nothing and claim nothing |
| P14 | Rapid taps on the launcher: 10 taps in 3 s on the button, cold and warm process | committed glasses = versions consumed; the final render equals the stored value; nothing shown as logged without a commit |
| P15 | Two and three Quick Hydration instances, taps alternating between them | one commit per version across instances; every instance re-renders to the stored value |
| P16 | Today's "+" and widget taps interleaved (split screen; scripted) | final value = committed commands, capped; one engine; no lost update |
| P17 | Process killed during `goAsync()` before the commit: does Android redeliver the broadcast? | recorded; either answer leaves at most one commit (H4, H5) |
| P18 | Fault points K1–K8, F1, F2 (§ 6.6), each at least three times | database, display and recovery exactly as § 6.6; a send of the tapped token after K4–K6 is refused |
| P19 | Stale commands: after midnight, Restart, restore, deletion, Cancel Setup, and after Today changed Water | nothing written; the snapshot republished from the database |
| P20 | Token handling per launcher: `FLAG_UPDATE_CURRENT` vs `FLAG_CANCEL_CURRENT` (and `FLAG_ONE_SHOT`); does a stale view send the new extras or nothing; does one instance's refresh affect another's; does one tap ever arrive twice | documented per launcher; the flag chosen; no case breaks H5 |

### 9.3 Arc Progress widget (read-only)

| # | Cat | Criterion | E (13E1) | I (13E2) | R (13H / 13I) |
|---|---|---|---|---|---|
| RO1 | S | The provider works `exported="false"`, or exported with `BIND_APPWIDGET` | P1, P2 on the emulator | A13 | OxygenOS launcher (physical: NOT RUN until authorized) |
| RO2 | D | Renders only from the snapshot: no database, no day arithmetic, no rule in Kotlin | probe source inspection | A1, A2, A12 | — |
| RO3 | D | Honest staleness: dated renders; no entry for `T` → stale; malformed → unavailable; marker dated `T` → today's count uncertain | midnight re-render and stale state on the emulator | A3, A4, A10 | matrix |
| RO4 | D | The snapshot is deleted before restore, Restart, deletion and Cancel Setup | — | A5, A6 | matrix |
| RO5 | P | `home_screen` only; never offered on the lock screen or hub | P8 on the emulator | A8, A9 | OxygenOS (physical: NOT RUN until authorized) |
| RO6 | P | Snapshot and marker are not in a device backup | `bmgr` local transport | A7 | — |
| RO7 | P | Zero network | P12 | A14 | per step on the release build |
| RO8 | O | No wake-ups beyond the midnight alarm; reboot and force-stop behaviour documented | P7, P11 | A14 | matrix |
| RO9 | O | Accessibility | — | A11 | emulator; phone (NOT RUN until authorized) |

**Verdict.** GO for 13E2 when RO1, RO2, RO3, RO5, RO6, RO7 and RO8 are
PASS at stage E on the emulator, each physical item recorded as NOT RUN
if unauthorized. A FAIL of RO1 (no export path at all) or of any
privacy criterion is NO-GO for this widget. The read-only widget depends
on no Quick Hydration criterion. Before release, every RO criterion is
PASS at I and R on the emulator; a physical item still NOT RUN at 13I is
listed as NOT RUN in the release record, and the owner either authorizes
it or explicitly accepts it at Gate 13I.

### 9.4 Quick Hydration widget (interactive)

Every row is mandatory. "Physical" names checks that only a phone can
give; they are NOT RUN until the owner authorizes them.

| # | Cat | Criterion | E (13E1) | I (13E3) | R (13H / 13I) |
|---|---|---|---|---|---|
| Q1 | D | **One canonical tracking path**: the glass is `HabitTrackingService.perform(water, increment, date, sessionId)` in NextRep's engine; no Kotlin habit rule; no native database access | probe trace and source inspection | W1, W8, A12 | minified build |
| Q2 | D | **Safe database and engine lifecycle**: exactly one engine does NextRep work; the database is opened once per process and released with its engine; plugins start without an activity (A2) or the hand-over holds (A1) | P3, P4 or P5 | W20 | cold start on the minified build |
| Q3 | D | **Transactional eligibility**: Arc, date, Water on and the render version checked inside the commit transaction | a probe-only repository variant refuses inside the transaction, including a Restart committed between receipt and commit | H8 implemented; W15 | — |
| Q4 | D, S | **Replay and duplicates**: at most one commit per render version under repeated sends, duplicate delivery and a send after a process death; no internal re-run | P13, P17, P18 | W21, W25, W27 | matrix |
| Q5 | D | **Rapid taps**: one glass per update; the stored value equals the committed commands; nothing shown as logged without a commit | P14 | W2 | matrix; phone (physical) |
| Q6 | D | **Concurrent app and widget operations**: no lost update; one engine; Today re-reads | P16 | W3, W11 | matrix |
| Q7 | D | **Multiple widget instances**: one commit per version across instances; all re-render alike; tokens independent | P15, P20 | W26 | matrix |
| Q8 | D | **Process death and uncertain commit recovery**: the outcomes of § 6.6; never repeated; never "failed" after a commit; recovery from storage | P18 | W28–W34 | matrix; phone (physical) |
| Q9 | D | **Stale commands** after Restart, restore, deletion, midnight and a Today change: nothing written; republished | P19 | W13, W14, W27 | matrix |
| Q10 | S | **No unauthorized intent writes**: receiver not exported; shell and second-app broadcasts never reach it; malformed extras dropped; immutable, explicit PendingIntents; no deep link or "Open Water" route writes | P9 | W17, W18, W19, A13, T7 test | `aapt2` audit of the signed APK |
| Q11 | D | **No headless migration**: an old `user_version` → no migration, no log, honest text | P6 | W16 | signed upgrade rehearsal: widget tapped before the first launch after the update |
| Q12 | D | **Hydration reminder reconciliation**: parity with Today; a reconciliation failure never turns a commit into a failure; recovery re-plans from storage; the plugin's pending list never corrupt | P10; P18 (K7, F2) | W12, W31 | matrix with Hydration Coach on |
| Q13 | P | **Lock-screen and hub privacy**: home screen only; counts and "Water" only; no "+1" anywhere but an unlocked home screen | P8 | A8, A9 | OxygenOS launcher (physical, **required**) |
| Q14 | P | **Zero network** | P12 | W23 | per step on the release build |
| Q15 | O | **Battery and background limits**: tap to commit within the broadcast's time limit with margin from a cold process; no wake-up, job, foreground or expedited work, or exact alarm; behaviour under standby buckets and the cached-app freezer recorded | P3, P11 | source test: no service, job or alarm besides the midnight alarm | `batterystats`; OEM battery manager on the phone (physical) |

**Verdicts at Gate 13E1** (for the interactive path only; the
read-only widget has its own verdict, § 9.3):

- **GO** (build the interactive path in 13E3): every Q criterion is PASS
  at stage E on the emulator, and the owner has approved G7a (the
  command semantics) and G7b (uncertain outcomes).
- **NO-GO**: any Q criterion FAILs or can't be shown at stage E, or G7a
  or G7b isn't approved. The owner chooses the labelled fallback
  (§ 6.10) or v1.5. There is no "conditional GO" for the interactive
  path: a criterion left unresolved at stage E is a NO-GO (it can be
  probed again in a later cycle).
- A GO authorizes **building** the path. It qualifies nothing.

**Shipping rule (13E3 to 13I).** Interactive logging ships only if every
Q criterion is PASS at its I and R stages. Any FAIL, any open security,
data-integrity or privacy finding, or a NOT RUN on an S, D or P
criterion's **required** evidence blocks shipping it; v1.4.0 then ships
the fallback (§ 6.10) or no Quick Hydration widget. Q13's OxygenOS
check is required evidence, so without the owner's authorization for
that phone test, the interactive path doesn't ship. Other physical
checks (Q5, Q8, Q15 on the phone) are recorded as NOT RUN and need the
owner's explicit acceptance at Gate 13I, as for v1.3.0's deferrals. No
conditional or NOT RUN result is ever presented as qualification.

## 10. Qualification matrix (13E2, 13E3, 13H)

Stages I and R of § 9.3 and § 9.4. Every "phone" cell is **NOT RUN**
until the owner authorizes that device, and is recorded as NOT RUN,
never as PASS.

| Area | Cases | Where |
|---|---|---|
| App state | app open; background; process killed; force-stopped; after reboot | emulator; phone (authorized) |
| Instances | one; several of each widget; both widgets together; taps alternating between instances of one render | emulator |
| Taps | single; rapid (10 in 3 s) on one render; taps each after an update; concurrent with Today's "+" | emulator; phone (authorized) |
| Replay | the tapped token sent again before and after the update; after midnight, Restart, restore, deletion and a Today change | emulator (test harness) |
| Faults | K1–K8, F1, F2 of § 6.6 on the minified build | emulator |
| Day | midnight with app closed and open; time zone change; clock rollback | emulator |
| Data | restore (formats 1–4/5); Restart; deletion; Cancel Setup | emulator |
| Lifecycle | Pause scheduled, paused, Resume; Minimum Day on / off; Seasonal before join; completed; ended | emulator |
| Water | absent; off today; renamed; custom "Water" present; goal reached; Perfect Day by a widget glass | emulator |
| Reminders | Hydration Coach on: re-plan after a widget log; nothing left at the goal; recovery after K7 / F2 | emulator |
| Security | shell and test-app intents; malformed extras; exported audit | emulator, CI |
| Launchers | Pixel Launcher (API 34, 36); OxygenOS launcher (the owner's OnePlus, authorized) | emulator, phone |
| API | 24 or 26 (if available), 31, 34, 36 | emulator |
| Accessibility | TalkBack labels, 48 dp, font scale 1.3× and 2×, display size, dark / light wallpaper contrast | emulator; phone (authorized) |
| Privacy | lock screen / hub; no backup of the snapshot or the marker (`bmgr` local transport) | emulator; OxygenOS phone (authorized; required for interactive logging, § 9.4) |
| Network | zero bytes per step | emulator |

## 11. Acceptance criteria

**Arc Progress (13E2)**

| # | Criterion |
|---|---|
| A1 | The snapshot is a pure function of the stored data and `T`; a test compares every field with Today's read model for generated Arcs (rolling, seasonal, late join, paused, ended, completed, Minimum Day) |
| A2 | Day titles equal `dayTitle(positionOn(date))` for every horizon date, including across a scheduled pause |
| A3 | No entry for `T` → stale text, never counts; a marker dated `T` → today's count replaced by "Open NextRep to update"; a marker dated before `T` ignored |
| A4 | Malformed, oversized or other-format snapshot → unavailable |
| A5 | The snapshot is rewritten on every trigger of § 5.4 (widget tests over `_RoutedAppState`) |
| A6 | Restore, Restart, deletion and Cancel Setup delete it before changing data |
| A7 | The snapshot and the marker are in `noBackupFilesDir`; a `bmgr` local-transport backup contains neither |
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
| W2 | Ten taps on one render, faster than the update, commit exactly one glass; ten taps each made after the widget updated commit ten glasses or stop at the target; the stored value always equals the committed commands; nothing is shown as logged without a commit |
| W3 | Widget and Today taps interleaved: the final value equals the number of accepted increments, capped |
| W4 | The widget shows a new value only from a snapshot rebuilt from the database after the commit |
| W5 | Every rejection (no Arc, setup, paused, ended, completed, new day, other Arc, Water off, Water absent, goal reached, version mismatch) logs nothing and shows the state, the failure text or (version mismatch) only the stored value |
| W6 | The effective target equals Today's, Minimum Day included |
| W7 | Renamed Water works; a custom "Water" is never written |
| W8 | XP and Perfect Day XP equal the same log on Today (ledger rows compared) |
| W9 | Achievements unlocked by a widget log are stored and celebrated by the next app sync, once |
| W10 | No sound, no haptic from the app, no in-app celebration for a widget log |
| W11 | Today re-reads on the next resume after a widget log |
| W12 | Hydration Coach is re-planned; nothing left after the goal |
| W13 | Tap on yesterday's render after midnight → nothing logged, today's state rendered |
| W14 | Old `sessionId` after restore / Restart / deletion → nothing logged |
| W15 | Eligibility and the render version are checked inside the commit transaction (tests interleave a Restart, and a Today "+", between receipt and commit) |
| W16 | Headless start on an un-migrated file → no migration, no log |
| W17 | The action receiver is not exported; shell and test-app broadcasts are refused |
| W18 | Malformed extras are dropped |
| W19 | PendingIntents are immutable and explicit (JVM test over the builder) |
| W20 | Exactly one engine does NextRep work at a time (probe architecture test) |
| W21 | No command is retried, re-queued, persisted for later execution, or run again after a timeout, hand-over or process death (source test and the kill tests of W28–W34) |
| W22 | Works with Hydration Coach off |
| W23 | Zero network |
| W24 | TalkBack: "+1 glass" labelled "Log one glass of water, 3 of 8 today"; result readable after the update; the uncertain and "Glass logged" states are spoken in full |
| W25 | The same PendingIntent sent 1, 5 and 20 times (test harness) commits at most one glass per render version, before and after the re-render |
| W26 | Taps on two instances of one render commit one glass; both instances then show the stored value |
| W27 | A version mismatch (Today changed Water, or an earlier widget command committed) writes nothing, republishes from the database, and shows neither "logged" nor "failed" |
| W28 | K1–K3: nothing stored; K2–K3 render uncertain, never "failed"; after the app's launch the stored value shows and a send of the tapped token commits one glass |
| W29 | K4–K6: exactly one glass stored; never "Couldn't log"; uncertain until the app publishes; a send of the tapped token afterwards commits nothing |
| W30 | F1 (snapshot write error after a commit): "Glass logged · Open NextRep to refresh", no count, no "+1", marker kept; the next launch clears it with the stored value |
| W31 | K7 and F2 (reminder reconciliation interrupted or failing after a commit): the log stands and is shown as logged; the next launch or resume re-plans Hydration Coach from storage (the pending list equals the plan computed from storage); the plugin's pending list is never corrupt |
| W32 | The uncertain state hides "+1", names no failure and only opens NextRep; a marker dated before `T` doesn't affect today's render |
| W33 | A marker write failure refuses the command before the transaction; nothing is stored |
| W34 | A1 only: a hand-over without a reply is an unknown outcome and is never run in another engine |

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
  and the command marker live (not in backups), that the home screen is
  visible to anyone who sees the phone, and that nothing leaves the
  device.
- README: the widgets and how to add them.

## 13. Open decisions

| # | Question | Recommendation | Gate |
|---|---|---|---|
| G6 | Arc Progress widget in v1.4.0 | GO, after 13E1 | 13A |
| G7 | Quick Hydration widget | CONDITIONAL on 13E1 (Q1–Q15, § 9.4) and on G7a / G7b; fallback "Open Water" or v1.5 | 13A, 13E1 |
| G7a | Command semantics | S1: at most one commit per render version, checked in the transaction; rapid taps log one glass per update; no new persistence. If not approved: no direct logging in v1.4.0, the fallback instead. S3 (file ledger) and S4 (database table, schema change) need separate approval and aren't recommended | 13A, 13E1 |
| G7b | Uncertain outcomes | the display-only command marker in `noBackupFilesDir`; uncertain state without "+1"; recovery only by reading storage; never an automatic repeat (§ 6.6) | 13A, 13E1 |
| G8 | Technology | RemoteViews + AppWidgetProvider in Kotlin; no new dependency | 13A |
| G8a | Headless architecture | probe A2 first, then A1 | 13E1 |
| G9 | Privacy | counts and the fixed "Water" label only; `home_screen` only; no setting in v1.4 | 13A |
| G9a | Snapshot horizon | today + 6 dates | 13A |
| — | Widget Undo | none (use "−" on Today) | 13A |
| — | In-app celebration after a widget log | none | 13A |
