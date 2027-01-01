# Android home-screen widgets specification (NextRep v1.4.0)

> **v1.4.0 ships the read-only fallback of § 6.10** (owner decision OW-1
> to OW-7, checkpoint 13I-B). The Water widget is "NextRep Water": it shows
> today's Water and has an **Open Water** button that only opens NextRep.
> Everything below about "+1 glass", commands, tokens, markers and the
> headless engine describes the interactive design that was built in 13E3
> and removed in 13I-B. It is kept as the record, and as the starting point
> if a later version takes it up again. RR16, F3 and F5 stay FAIL for it.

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

**Revision 3** (re-review of revision 2): the render version is a
staleness check, not a command identity, because it can recur (§ 6.5).
The replay guarantee now rests on a render token that the command
marker consumes (H5, § 6.5), and Gate 13E1 must demonstrate it (Q4). A
commit outcome is unknown unless it is established (O2, O6). The marker
has one owner, a serial coordinator, so no refresh and no stale launcher
view can bypass it (§ 6.6.1).

**Revision 4** (Phase 13E1 probe evidence,
[PHASE_13E1.md](PHASE_13E1.md)): only evidence-driven corrections,
each marked **(13E1)** where it appears. The approved wording failed
mandatory conditions A and B and the removed-widget case on the
emulator; the corrected rules below were proven there. In summary:

- **any** command marker, whatever its date, makes today uncertain and
  refuses every command until a job's recovery publish deletes it; the
  date-based expiry (old C7) is withdrawn;
- "+1" is offered only when the snapshot's `generatedOn` is today and
  today's Water entry carries a stamp; future entries are display-only;
  a command dated other than `generatedOn` is refused before its marker
  (`notGenerationDate`). **(re-probe)** That is case D1 only: a genuine
  held token from another day is refused by the token check, or after
  its marker by the date checks (§ 6.4.1);
- H2 also requires the widget id to be a bound Quick Hydration instance,
  and M8 cancels a removed instance's "+1" in `onDeleted`;
- H9 is a persisted state (the snapshot withdrawn), not a transient
  notice;
- the `goAsync()` guard runs on its own thread, never the main looper;
- force-stop doesn't block widget taps (§ 6.8; **(re-probe)** API
  dependent: API 31 delivers a held current token, API 36 cancels every
  NextRep PendingIntent); the cached-app freezer,
  standby-bucket pinning, the narrow layout below API 31 and the K7
  pending-list behaviour are recorded;
- P1, P17 and P20 are resolved (§ 2, § 2.1).

**Revision 4, review corrections** (the independent review of PR #36,
findings F1–F3; each marked **(13E1 review)** where it appears). These
are documentation corrections only. No probe was re-run, and no result
of [PHASE_13E1.md](PHASE_13E1.md) was changed except where its own
records didn't support it (§ 29 there).

- Every 13E1 correction now has an explicit production regression
  requirement, mapped to its 13E2, 13E3 and release gates (§ 11.1; new
  criteria A16, A17 and W44–W59). A probe log is never accepted in
  place of the production test.
- Force-stop is described per token. It doesn't disable the widget and
  is never a safety mechanism (§ 6.8). Cases the probe didn't establish
  are mandatory regressions (W58).
- A command whose instance is removed after its receipt has a defined
  rule: the binding is checked again at the start of the command's job,
  before its marker (H2, H10, § 6.5).
- An interrupted reminder reconciliation is described as observed. The
  commit stands. The widget may stay uncertain until a safe refresh. The
  plugin's pending list may be old, new or empty until the next
  reconcile, never corrupt (§ 6.6 C8, R-W6, W31, W59).
- Physical-device checks are stage R evidence only (§ 9.1).

**Revision 5, targeted Q4 re-probe** (the re-review of PR #36 authorized
a narrow, debug-only re-probe on disposable emulators; marked
**(re-probe)** where it appears; evidence in
[PHASE_13E1.md § 30](PHASE_13E1.md#30-targeted-q4-re-probe-13e1-re-review)):

- **Force-stop, by token, on API 31 and 36** (§ 2.1, § 6.8, R-W11,
  W58, RR16). Run with a real `am force-stop` and a separate holder
  package.
  - Consumed, superseded, cancelled and removed-instance tokens wrote
    nothing, whether the platform cancelled them or delivered them.
  - The current token wrote at most once.
  - **PLATFORM:** API 31 kept NextRep's PendingIntents across the
    force-stop. API 36 removed them all, so a visible "+1" does nothing
    after a force-stop there until NextRep renders again.
- **Data clear** (§ 6.8, W58). Run with a real `pm clear`.
  - The current PendingIntent wasn't cancelled by the platform. It was
    delivered and refused (`noSnapshot`).
  - No old token wrote anything, and a restore revived none.
  - A new token logged one glass.
- **P21 V1 under both flags** (§ 6.5). A held PendingIntent under
  `FLAG_UPDATE_CURRENT` delivers the **current** token (a new logical
  command), never the consumed one. The consumed token is refused.
  `FLAG_CANCEL_CURRENT` stays the flag.
- **Date gating** (new § 6.4.1). It defines which check decides each
  date case, and that the date is guaranteed as of the in-transaction
  check, not as of `COMMIT`.
  - Corrected: W45, W46 and W49, and RR2, RR3, RR5 and RR6, which
    attributed held-token refusals to `notGenerationDate`.
  - Transactional revalidation and the any-marker rule are unchanged.

---

## 1. Scope and status

**(Phase 13I-B, 28–29 December 2026)** NextRep Water is read-only.
`WidgetActionReceiver`, the command path, the render token, the marker
writer and the headless engine start are deleted, not switched off.
Release baseline: **21 components, 4 exported, 7 permissions**. Evidence:
[PHASE_13I_QUALIFICATION.md](PHASE_13I_QUALIFICATION.md).

| Widget | Phase | Status |
|---|---|---|
| Arc Progress | 13E2 | **GO, conditional on 13E1's launcher and component findings** (no headless code needed) |
| Quick Hydration | 13E3 | **CONDITIONAL** on Gate 13E1 (criteria Q1–Q15, § 9.4) and on a replay mechanism that meets the required guarantee (G7a, § 6.5). If NO-GO: a labelled fallback (§ 6.10) or v1.5 |

**(Phase 13H, 24 December 2026)** Stage R on the minified (R8),
debug-signed build: the emulator matrix (API 24, 26, 31, 34, 36), the
fault points of § 6.6 and § 11.1 on API 36 and 34, and the component
audit (22 components, 4 exported, 7 permissions) were run
([PHASE_13H.md § 10–§ 12](PHASE_13H.md#10-widget-release-stage-results)).
R-W11 is now measured on API 34: it behaves like API 24, 26 and 31 (a
force-stopped current render's "+1" is delivered and counts once); API
36 cancels it. A valid cold "+1" was refused (nothing written) 7 times
under heavy emulator host load (finding 13H-W-1, owner decision). On the
OnePlus (OxygenOS 16, isolated QA package, 24 Dec), **Q13 passed**: the
OxygenOS lock-screen widget picker doesn't offer either widget and
nothing appears on the locked keyguard; placement, Q5, Q8, RR16 (force
stop commits 0; the launcher then opens the app), reboot recovery and
zero network passed, and all 8 valid taps committed; that is evidence
from the QA package, not release readiness. Physical TalkBack (RO9
speech), resize and several instances were not run there and are
deferred by the owner.

**(Phase 13H corrections F1–F5, 25 December 2026)** The remaining
emulator rows were run on the R8 build: Pixel Launcher placement,
resize, three instances, removal and reboot; contrast, target size,
descriptions and TalkBack explore-by-touch (RO9 on the emulator);
snapshot tampering (RO3, RR5–RR7); in-app restore of formats 1–5 with
held tokens (RO4, Q9); natural midnight with the app closed (RO8, A17);
rapid taps, bursts and ABA (Q4, Q5, Q7); the delayed builder (W41) and
RR1, RR4, RR10 on the fault build; and on API 34 the fault points F2,
F5, X1–X3, W55, W56 and K5 (integrity held throughout; the F3 and F5
rows each keep one refused recovery tap from the 13H run, so both are
FAIL). API 24 and 26 launcher screenshots, API 31 placement and reboot
recovery on API 24–36 passed; on API 24 a live process keeps the time
zone it started with (13H-TZ-1, owner decision). The 3 s / 6 s / 10 s fail-closed timeouts were
kept. 100 valid commands up to host load 32 committed once each, but the
seven refusals at load 20–99 stand, so availability (RR16) stays FAIL
([PHASE_13H.md § 23](PHASE_13H.md#23-independent-review-corrections-f1f5-2425-december-2026)).
All mandatory interactive release criteria must be satisfied. Only
requirements explicitly eligible for owner acceptance as NOT RUN may be
deferred through that documented mechanism. Remaining mandatory
failures or incomplete qualification prevent interactive production
inclusion. No fallback has been selected or implemented. The
signed-candidate rows (Q10 signed audit, Q11, RR11, W54) belong to 13I.

**(Phase 13H final corrections H1–H3, 27 December 2026)** 13H-TZ-1 is
closed. The app's clock now re-reads the time zone on every reading,
including in the headless widget engine. The widget protocol, timeouts,
markers and replay protection are unchanged. On the final R8 build, API 24
and API 36 passed A16/RR15 (re-render on time and zone changes), RR2 (a
zone into the next and the previous date with a held token) and RR3
(clock rollback and forward). On API 24 and API 25, held, fresh, duplicate
and queued tokens across a live zone change are refused or committed by
the existing rules and dated by the device's current date. Before the fix,
API 24 and 25 wrote them to the old zone's date. RR16 availability stays
FAIL, and the F5 wording above still applies
([PHASE_13H.md § 24](PHASE_13H.md#24-final-targeted-corrections-h1h3-27-december-2026)).

**(Phase 13H final corrections H4, F6 and F7, 28 December 2026)** These
corrections did not change the widget code, protocol, timeouts or
markers.

- **Clock cost (F7).** The re-read adds 16–22 ns per clock reading. A
  headless Quick Hydration command reads the clock 4 times, so that is
  about 0.15 µs per command, against `GUARD_MS` 8 s and the coordinator's
  3–10 s timeouts. After a zone change on API 24/25, the first reading
  reloads the zone file: up to 8.5 ms measured, once.
- **Fallback (F6).** The headless engine was qualified on API 24, 25 and
  36: 30 of 30 commands committed per run in the profile harness. If the
  lookup failed with an unexpected error, the command would report
  `failedBeforeWrite` with nothing written.
- **Unchanged.** RR16 availability stays FAIL, the F3 and F5
  recovery-availability rows stay FAIL, and the F5 wording above still
  applies. R-W6 and R-W11 are carried to Gate 13I
  ([PHASE_13H.md § 25](PHASE_13H.md#25-final-targeted-corrections-h4-f6-and-f7-2728-december-2026)).

**(Gate 13E1, 6 December 2026)** PR #36 merged: Arc Progress **GO** for
13E2; Quick Hydration **GO** for 13E3 on this spec's revision 5. Building
needs each phase's own authorization; shipping needs every stage I and R
criterion and § 11.1 ([PHASE_13E1.md § 31](PHASE_13E1.md#31-gate-13e1-outcome-merge-record)).

**(13E1)** Proposed verdicts awaiting Gate 13E1 ([PHASE_13E1.md § 22](PHASE_13E1.md#22-separate-go--no-go-verdicts)):

- **Arc Progress: GO** (RO1, RO2, RO3, RO5, RO6, RO7 and RO8 PASS at
  stage E).
- **Quick Hydration: GO** for the design as corrected in revision 4
  (Q1–Q15 PASS at stage E). It is NO-GO for the unrevised wording,
  which fails conditions A and B.

Neither is production qualification.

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
  allowed to reach non-exported components. **(13E1)** Both providers
  worked `exported="false"` (discovery, placement, update, resize,
  several instances, removal, taps, reboot) on API 24 (Launcher3) and
  API 26, 31, 34 and 36 (Pixel Launcher); the OxygenOS launcher is NOT
  RUN (P1; P2 not needed).

### 2.1 What a widget tap delivers (PLATFORM)

| Behaviour | Status |
|---|---|
| A `PendingIntent` is a reusable token. The widget host (the launcher) holds it and may `send()` it any number of times until it is cancelled. Every send delivers the same Intent | PLATFORM (Android `PendingIntent` reference) |
| `FLAG_IMMUTABLE` stops the sender from changing the Intent (fill-in data is ignored). It doesn't stop the sender from **repeating** it | PLATFORM |
| So nothing per tap reaches the receiver: two taps on one render and one tap sent twice are the same Intent | PLATFORM (consequence of the two rows above) |
| The creator can replace the token's extras (`FLAG_UPDATE_CURRENT`, allowed with `FLAG_IMMUTABLE`) or invalidate it (`FLAG_CANCEL_CURRENT`); `FLAG_ONE_SHOT` allows a single send | PLATFORM |
| Whether a launcher ever dispatches one tap twice, keeps sending a token after it was replaced or cancelled, or how it handles a spent one-shot token | **(13E1)** Pixel Launcher (API 26–36) and Launcher3 (API 24): no tap arrived twice; a cancelled or spent one-shot token returns `CANCELED` for every later send; one instance's refresh doesn't affect another's (P20). Other launchers untested |
| Whether Android redelivers a broadcast whose process died during `goAsync()` | **(13E1)** not redelivered on API 31 or 36 (12 deaths, no second delivery within 40 s; P17). The design stays safe either way (§ 6.5) |
| A widget tap's broadcast is a **foreground** broadcast (`flg=0x10000010`): with `goAsync()` the receiver has 10 s before a "bg anr" kill, not 60 s | **(13E1)** observed on API 31–36 |
| A removed instance's `PendingIntent` stays deliverable after `onDeleted` | **(13E1)** observed (it committed under the approved rules; corrected by H2 and M8) |
| A widget's `PendingIntent` after `am force-stop` of NextRep | **(13E1)** The current render's PendingIntent, which carried the current, unconsumed token, was still delivered on API 24, 26 and 31. That was one launcher tap per API. The process started, the stopped state cleared and the glass committed (P7). Force-stop is therefore no barrier to a tap (§ 6.8). **(13E1 review)** Not run on API 34 or 36. Not run with a consumed, superseded or cancelled token (W58). **(re-probe, [PHASE_13E1.md § 30](PHASE_13E1.md#30-targeted-q4-re-probe-13e1-re-review))** A real `am force-stop`, with the PendingIntents held by a separate test package. **API 31:** NextRep's PendingIntent records survived. The held current token was delivered and committed once (3 of 3); a consumed token (with M8 off) and a removed instance's token (with M8 in `onDeleted` off) were delivered and refused. **API 36:** force-stop **removed every NextRep PendingIntent record**, and every held copy, the current one included, returned `CANCELED` (4 of 4). Consumed, superseded, cancelled and removed-instance tokens: 0 transactions on both APIs. API 24, 26 and 34 weren't re-probed. **PLATFORM:** whether a held "+1" still works after a force-stop depends on the Android version; nothing relies on either behaviour |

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
- **(13E1)** Below API 31 there are no responsive size maps; Pixel
  Launcher OMR1 (API 26) and Launcher3 (API 24) placed the widget at
  about 2×2 / 2×1 cells (`minW` 141–225 dp), where a single wide layout
  wraps. The provider picks the narrow layout from
  `OPTION_APPWIDGET_MIN_WIDTH` in `onAppWidgetOptionsChanged` and on
  every render.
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
| **Today uncertain**: a Quick Hydration command marker present, whatever its date (§ 6.6; **(13E1)**: was "dated `T`") | the day line; "Open NextRep to update" instead of today's habits | no |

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
  "renderToken": "q3Vx9mT0bR2kLw8yZc4aEg",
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
  yet. With `water.value` it forms the **render version**, a staleness
  precondition that a "+1" carries (H7, H8). It is not an identity: the
  same pair can recur (§ 6.5). It is never displayed.
- `renderToken` (13E3; null without Quick Hydration): 128 random bits
  from `SecureRandom`, in base64url, generated by the coordinator for
  the publish (§ 6.6.1). A "+1" carries it, and a command can commit
  only with the current, unconsumed token (H5). It identifies a render,
  not a tap, and is never displayed. It isn't secret: the receiver isn't
  exported (T1), so only NextRep's own PendingIntents can deliver it.
- Size cap 8 KB; anything larger, malformed, of another `format`, or
  with dates out of order is treated as **unavailable**.

### 5.3 Storage

- `Context.noBackupFilesDir/widgets/snapshot.json`: app-private, **not
  in Auto Backup or device transfer**, so a snapshot can never arrive
  from another device or an old install. Removed with app data.
- Written only by the process-level coordinator (§ 6.6.1). Dart's
  triggers call `requestPublish()` on a new method channel
  (`com.nextrep.nextrep/widgets`). Inside one of its serial jobs, the
  coordinator asks the engine doing NextRep work to build the snapshot
  from the database, and writes it: a temporary file, `fsync`, rename,
  then `fsync` of the directory. It then asks `AppWidgetManager` to
  update every instance of both providers. Dart never writes the file,
  so a slow build can't overwrite a newer one.
- **Invalidated before** every operation that replaces or removes Arc
  data (restore, Restart, Arc deletion, Cancel Setup): the file is
  deleted first and rewritten after, so a process death in between shows
  "Open NextRep", never the old Arc. The deletion is a coordinator job
  (§ 6.6.1), which never deletes a command marker.
- **Command marker** (Quick Hydration only, § 6.6):
  `noBackupFilesDir/widgets/command.json`, `{"date": "2026-12-03",
  "jobId": "<random>", "startedAt": <Unix seconds>}`.
  - A command's job creates it **before** the transaction: a temporary
    file, `fsync`, rename, then `fsync` of the directory. Creating it
    **consumes** the render token the command carried (H5).
  - Only a coordinator job deletes it, right after that job has
    published a snapshot rebuilt from the database with a new token
    (§ 6.6.1).
  - `jobId` only lets a job recognise its own marker. It isn't a replay
    identity.
  - It is display-only: nothing ever reads it to run, retry or resume a
    command.
  - Not in Auto Backup or device transfer; removed with app data.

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
| A widget command (§ 6) | the command's own job, from the database (§ 6.6.1) |

Every trigger only **requests** a publish. The coordinator runs it as a
job after any command in progress (§ 6.6.1), so no trigger can clear an
active command's marker or overwrite its result.

A publication failure, or a process death between an **in-app** commit
and its snapshot write, leaves the previous render, one action older and
dated. It is never a basis for a write: a "+1" from it carries the old
render version and is refused (H7), and that command republishes the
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
  **(13E1)** After a reboot every tested API delivered `APPWIDGET_ENABLED`
  and `APPWIDGET_UPDATE` to both providers. Re-render also on
  `ACTION_TIME_CHANGED` and `ACTION_TIMEZONE_CHANGED`: after a clock
  rollback a launcher otherwise keeps a later-dated render (taps on it
  are refused) until the next render. To be proven in 13E2.
- Every render shows its entry's date (§ 4.1), so even a frozen
  render after a force-stop never claims to be "today" silently.
- **Marker present → today's counts are uncertain** (**(13E1)**: any
  marker, whatever its date). Quick Hydration shows the uncertain state
  of § 6.6 (no "+1"); Arc Progress keeps its day line (a Water log can't
  change it) and replaces today's habit count with "Open NextRep to
  update". The approved rule ignored a marker dated before `T`; the
  probe showed why that's unsafe: after midnight the snapshot's token was
  still the one the marker had consumed, so the next day's render
  offered "+1" with it and the tap committed (condition A). A marker is
  removed only by a job's recovery publish, which rotates the token. A
  render never writes or deletes either file (§ 6.6.1).
- **(13E1)** "+1" is rendered only when `generatedOn` equals
  `LocalDate.now()` and today's Water entry has a non-null `stamp`
  (written by the build for the generation date only). Entries for later
  dates are display-only (condition B).
- **(13E1)** A snapshot withdrawn by H9 (`renderToken` empty,
  `blocked: needsUpdate`) renders "Open NextRep to finish updating" on
  both widgets, with no "+1".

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

Only when the snapshot entry for `T` exists, the snapshot was generated
on `T` and that entry carries a Water stamp (**(13E1)**), no command
marker is present (§ 6.6; **(13E1)**: whatever its date), the home Arc is active, `T` is a challenge date (not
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
| H1 | The `+1` PendingIntent: `getBroadcast`, an **explicit** component (`WidgetActionReceiver`, `exported="false"`), `FLAG_IMMUTABLE`, a unique request code per widget id, extras `{widgetId, sessionId, date, value, stamp, renderToken}` only: the ids and date of the render, its **render version** (`value`, `stamp`) and its **render token** (§ 5.2). Version and token are preconditions, never values to write: no extra is a count to set, a target, a goal or XP. Proposed: created with `FLAG_CANCEL_CURRENT`, so a token's extras never change after creation and a superseded view's button delivers nothing. Probes P20 and P22 decide this per launcher, and whether `FLAG_ONE_SHOT` adds anything (§ 6.5). |
| H2 | The receiver checks the action and every extra's type and range (integer ids, an ISO date of 10 characters, a value from 0 to the largest allowed target, a stamp ≥ 0, a render token of 22 base64url characters); anything else is dropped, nothing runs, and the widget is re-rendered from the snapshot. **(13E1)** The `widgetId` must also be a bound Quick Hydration instance (`AppWidgetManager.getAppWidgetIds`): a removed instance's PendingIntent stays deliverable and, without this check, committed a glass (every run: 5 of 5 records). **(13E1 review)** A queued command can outlive its instance. The coordinator therefore checks the binding again at the start of the command's job, immediately before the marker (H10). "Removal during a command" in § 6.5 gives the full rule. |
| H3 | The receiver calls `goAsync()` and hands the command to the coordinator, which owns it from then on and runs it as a job. Every widget job (commands, publications, invalidations) runs **one at a time, in arrival order** (§ 6.6.1), from a bounded in-memory queue (beyond the bound: dropped, re-rendered, nothing written). On receipt, the tapped instance is partially updated to "Logging…" without the button. That reduces accidental double taps; nothing relies on it. |
| H4 | **No automatic repetition.** A command is never retried, re-queued, persisted for later execution, or run again after a timeout, an engine hand-over or a process death. A hand-over between engines (A1) is a move, not a copy; if its outcome isn't reported back, the outcome is **unknown** (§ 6.6), never "failed, so run it again". H4 alone doesn't bound repeated deliveries, because the launcher can deliver the same PendingIntent again (§ 2.1). H5 does. |
| H5 | **Replay guarantee: at most one commit per render token** (RG, § 6.5). A command reaches its transaction only if no marker exists (**(13E1)**: whatever its date), its `renderToken` equals the current snapshot's, and its `date` equals the snapshot's `generatedOn` (**(13E1)**). **(re-probe)** Which check decides each date case, and the boundary up to which the date is guaranteed, are defined in § 6.4.1. Writing the marker, made durable before `BEGIN`, **consumes** that token. While the marker exists, every command is refused before its transaction (M7), and the marker is deleted only after a publish with a new token. So one token opens at most one transaction, however many deliveries arrive: repeated sends, duplicate deliveries, replays, other instances of the same render, a redelivery after a process death, or a render version that recurred. **Conditions:** the coordinator is the only writer of the widget files and runs one job at a time in the app's one process (Q2, Q8); the files are app-private (root excluded, T9). **Limits:** a command that dies after its marker may log nothing, and the tap is then lost (never doubled; R-W9). A host that sends the newest token after every update isn't bounded (R-W1). Owner decision G7a. |
| H6 | **Consecutive taps.** A tap on a render published after the previous commit carries the new token and version, and logs one more glass. Taps on the **same** render, faster than the widget updates, can't be told apart from a replay (§ 2.1): the first commits and the rest are refused. Rapid taps therefore log **one glass per widget update**, and Today's "+" stays the way to log several glasses quickly. This replaces the first revision's rules (every tap counted; compare-and-set rejected because it would drop a second deliberate tap): without a per-render token, a replay and a deliberate tap are the same Intent, and nothing would bound repeated sends. Owner decision G7a. |
| H7 | **Old widget data never writes to the wrong Arc or day.** `sessionId` ≠ the active Arc → `arcCompleted`; `date` ≠ today → `staleDay` (a tap on yesterday's render after midnight logs nothing and re-renders today's state). **(re-probe)** "Today" is the device's local date as read by the service's check and by H8's check inside the transaction, before the write; it isn't re-read at `COMMIT` (§ 6.4.1, D4). Restore (shifted ids), Restart (new id) and deletion all change or remove the session id. **A render older than a Water change is refused.** Inside the transaction, the stored Water row of `(sessionId, date)` must still have the render's `value`, and its `updated_at` second must equal `stamp` (no row ⇔ `0` / `0`). This render version is a staleness check only. It can recur (§ 6.5), so nothing relies on it to bound repeats. A mismatch writes nothing, republishes the snapshot from the database and claims neither a log nor a failure (§ 6.6). |
| H8 | **Eligibility and version checked inside the transaction** (13E3 domain change): `_trackableSession`'s Arc and date checks and the render version check (H7) run inside the `commitDay` transaction, which reads the row's `updated_at` there (the domain's `DailyHabitProgress` doesn't carry it today). A Restart, close-out, restore or Today action committed by another path between receipt and commit can't let a widget command write. Today gains the in-transaction Arc and date check; its own taps carry no version and keep counting each tap. |
| H9 | Before opening the database, the headless path compares the file's `user_version` with the app's `schemaVersion`; if they differ (an update not yet launched), it **doesn't migrate and doesn't log**: "Open NextRep to finish updating". Only the app's normal launch migrates. **(13E1)** This is a persisted state, not a transient notice: the coordinator rewrites the snapshot with no render token and `blocked: needsUpdate`, so every later render keeps the text and no "+1" (a transient notice was replaced by the old render's "+1" at the next update). The app's normal launch publishes normally. |
| H10 | **Order of a command** (one coordinator job, § 6.6.1): (1) H2's checks. (2) If a marker exists (**(13E1)**: whatever its date): recovery and refusal, with no transaction (M7). **(13E1 review)** If the `widgetId` is no longer bound to the Quick Hydration provider: refusal (`widgetNotBound`) before any marker, so the token isn't consumed. If the token isn't the current snapshot's: refusal and a republish request. **(13E1)** If the command's `date` isn't the snapshot's `generatedOn`: refusal (`notGenerationDate`) before any marker, so the token isn't consumed. **(re-probe)** This is case D1 of § 6.4.1. A genuine render always carries `date = generatedOn`, so a held token of another day reaches the token check (D2′) or step (4) (D2), never this one. (3) Write the marker, which consumes the token, and make it durable; if that fails, refuse before the transaction (nothing written). (4) The transaction: H7, H8, then the increment through `perform`. (5) Once its result is established, or the transaction can no longer change (§ 6.6), rebuild the snapshot from the database (never from the command's own result), publish it with a new token, then delete the marker. (6) After a commit or an unknown outcome, reconcile reminders (best effort; Hydration Coach parity: nudges re-planned, the rest cancelled at the goal). (7) Mark Today for a re-read on the next resume. Steps 5–7 never repeat step 4. |
| H11 | **Honest outcomes** (§ 6.6). A failure established as happening before the transaction's first write (O2), or a refusal caused by an error (O1), is shown as "Couldn't log a glass · Open NextRep". Other refusals show the state (paused, new day, goal reached) or only the stored value. **An exception alone never establishes a rollback.** Any other error is an unknown outcome (O6). It is shown as unknown ("Open NextRep to check today's Water"), never as a failure or a success and never with a "+1" button, until a read from storage replaces it with the stored value. A commit is never shown as a failure, whatever happens after it. Every count shown comes from a snapshot rebuilt from the database. |
| H12 | XP and Perfect Day come from the commit itself, identical to Today. Achievements are **not** synced by the widget command: the next app launch or Today load syncs and celebrates them, as it does for unlocks earned from history. No sound and no in-app celebration for a widget log; the launcher's own touch feedback only. |
| H13 | **No Undo on the widget.** A mistaken glass is removed with "−" on Today, as a plain "+1" on Today is today. |
| H14 | The widget command doesn't require Hydration Coach to be on; logging Water and coaching are independent, as in the app. |

#### 6.4.1 Date gating: where each date is checked (13E1 re-probe)

H5, H7, H8, H10, W45, W46 and W49 use three different dates. This
subsection defines which check decides each case, and the exact point
up to which the date is guaranteed. **The transactional revalidation
(H7, H8) stays the authority.** The preflight checks only avoid
consuming a token when that is safe to decide early.

- **The render's date.** A render offers "+1" only when the snapshot's
  `generatedOn` equals the device's local date at that render, and
  today's entry is stamped (W48). The PendingIntent carries
  `date = generatedOn` of that render. **A genuine render therefore
  never carries `date ≠ generatedOn`.**
- **Preflight** (H10 step 2): checked in the coordinator job before the
  marker. A refusal here writes nothing and doesn't consume the token.
- **The service's date check, then the in-transaction check** (H7,
  H8). After the marker, `perform`'s own Arc and date check runs before
  `BEGIN`. Inside the transaction, H8 compares `date` with the device's
  local date read **before the write**. A refusal at either point writes
  nothing. The token is already consumed by the marker, and the recovery
  publish rotates it.

| Case | Decided by | Outcome | Token | Re-probe evidence (API 31 and 36, 3 runs each) |
|---|---|---|---|---|
| **D1.** The command's `date` ≠ the snapshot's `generatedOn`, with the current token | preflight (`notGenerationDate`) | nothing written, no marker. The same token correctly dated still commits once | not consumed | `a-next`, `a-prev`: 12 of 12 `notGenerationDate`, no marker, then the same token committed once |
| **D2.** `date` = `generatedOn`, but `generatedOn` ≠ the device's date. The snapshot is from another day: midnight passed with no publish; a time zone change; the clock moved forward or back | after the marker: the service's date check before `BEGIN` (`staleDay`), or the in-transaction check | marker written, refused, nothing written, recovery publish with a new token. The same token sent again: `tokenNotCurrent` | consumed | `b-future`, `b-past` (snapshot generated for D+1 or D−1): 12 of 12 marker, `staleDay` before `BEGIN`, no row for that date, then `tokenNotCurrent` |
| **D2′.** A held token from an earlier day's render, after a publish for the new day | preflight (`tokenNotCurrent`) | nothing written, no marker | already not current | the token check itself: rotated tokens refused in P13 and FS3–FS5 (§ 30.3); not re-run with a day change specifically |
| **D3.** The device's date changes after the preflight, before the in-transaction check (including between the marker and `BEGIN`) | the in-transaction check (`staleDay`), or the service's check if the change comes before it | nothing written. The marker blocks every other command until recovery (W47) | consumed | `c` (latch before `BEGIN`, NextRep's clock moved to D+1): 6 of 6 `staleDay` with `events=[BEGIN, in-txn checks]`, D's row unchanged, no row for D+1; S14 A5 earlier with the device clock, 6 of 6 |
| **D4.** The device's date changes after the in-transaction check, before `COMMIT` | nothing re-checks it | the glass is committed **for the command's date**, the day the user saw and the date that was validated. Nothing is written for the new date | consumed | `d` (latch after the in-transaction checks, the clock moved to D+1, then released): 6 of 6 committed once, the row dated D, none for D+1. The row's `updated_at` is the D+1 second the clock read at the write |

In `c` and `d` the day change is simulated by pinning NextRep's `Clock`
(the one H8 reads) to D+1 while the command is held at a debug latch.
The device clock isn't moved. S14 A5 moved the device clock for D3.

**The guarantee, precisely:** a widget command writes only for its own
`date`. That `date` equals the device's local date as read by the
in-transaction check (H8), which runs inside the transaction before the
write. It isn't re-checked at `COMMIT`, so it is **not** "the device's
date at the commit": a midnight between the check and `COMMIT` (D4)
commits for the validated day.

**What this corrects.** W45 and W49 (and § 6.8's midnight row) said a
held token for an old date is refused `notGenerationDate` before its
marker. That holds only for D1. By the render rule above, a genuine held
token reaches D2 (or D2′), never D1. Midnight with the app closed, a
time zone change and a moved clock are D2 or D2′ cases, decided as
listed. W46's "the device's date at the commit" becomes "at the
in-transaction check" (D4). The any-marker rule (M7) is unchanged: a
marker of any date blocks every command until a recovery publish
deletes it.

### 6.5 Invocation, replay and duplicates

**What NextRep can and can't tell apart.** The receiver sees only the
render's extras (§ 2.1). Under H4, H5 and H7:

| Case | Example | Distinguishable? | Outcome |
|---|---|---|---|
| Consecutive taps, each after the widget updated | tap, see 4 / 8, tap | yes: a new token and version | each logs one glass, up to the target |
| Taps faster than the update | a quick double tap | no: one render, one token | the first logs; the others write nothing |
| Repeated sends of one PendingIntent | the launcher sends it again | no | at most one glass per token |
| Duplicate delivery of one send | a platform redelivery (P17); an internal double run | no | at most one glass: H4 forbids internal re-runs; H5 refuses a consumed token |
| Accidental replay of an old render | a render kept across a force-stop whose token was since consumed or rotated; yesterday's render; a render older than a Today change | yes: the token, version, date or session differs | refused; the snapshot is republished |
| **(13E1 review)** A render kept across a force-stop that is still current | the launcher shows the last render; the user taps it after `am force-stop` | yes: its token is current and unconsumed | a legitimate tap: it logs one glass (P7). Force-stop isn't a barrier (§ 6.8). **(re-probe)** That holds where the platform keeps the PendingIntent (API 24, 26, 31). On API 36 force-stop cancelled it: the tap does nothing until NextRep renders again. Either way, at most one glass |
| **(13E1 review)** A removed instance's PendingIntent | a launcher or a stale view keeps the button of a deleted instance | yes: its widget id isn't bound | cancelled in `onDeleted` (M8); if still delivered, dropped at receipt (H2) or refused at the job's start (H10) |
| A superseded view | the launcher kept an old view after an update | depends on the token flag (below) | nothing is delivered (`FLAG_CANCEL_CURRENT`), or the newest render's extras are (`FLAG_UPDATE_CURRENT`); at most one glass per token either way |
| Another app's broadcast | `am broadcast`, a third-party app | never delivered: the receiver isn't exported (P9) | none |
| Malformed extras | wrong types, missing fields | yes | dropped (H2) |
| A host that sends again after every update | a misbehaving launcher | no: it looks like the user tapping each update | one glass per update, up to the target (R-W1) |
| Process death before the marker | — | yes: the token isn't consumed | nothing written; a resend of the token can log one glass |
| Process death after the marker | — | through the marker | at most one glass; uncertain until a read from storage; the token stays consumed (§ 6.6) |

**Required replay guarantee (RG).** Gate 13E1 approves direct logging
only with a mechanism that meets it (Q4):

> A "+1" token commits at most one glass, however many times and
> whenever it is delivered. That holds under every condition NextRep
> can't exclude without root: repeated sends, duplicate delivery, a
> process death at any point, rapid taps, several instances, Today
> increments and decrements in between, wall-clock changes in either
> direction (manual or automatic), extras replaced through
> `FLAG_UPDATE_CURRENT`, a restore, and app data cleared.

RG doesn't cover a host that sends the newest token after every update
(R-W1): each update is a new render, which can't be told apart from a
tap. RG is per token. It never promises exactly once per tap.

**Render version reuse (ABA).** The render version `(value, updated_at
second)` says whether the row is still as it was rendered. It isn't an
identity. A version consumed by one commit can become current again,
and a command carrying it would then pass the version check. Only a
decrement (Today's "−") can bring the value back
(`habit_progress_rules.dart:87-89`). Progress rows are deleted only with
their Arc or by a restore (`drift_winter_arc_repository.dart:384-389`;
`drift_backup_store.dart:254-265`). A consumed version `(v, s)` becomes
current again when any of these holds:

| # | Condition | Example (a render of 3 / 8 written at second `s`; a widget commit makes it 4) |
|---|---|---|
| V1 | **Same-second writes**: the version's write, the widget commit and a decrement fall in one wall-clock second | Today "+" sets 3 at `s`; publish; the widget commit sets 4 at `s`; Today "−" sets 3 at `s` |
| V2 | **Clock moved back**: the wall clock returns to the version's second (set manually, or by an automatic time correction) before a decrement | the widget commit sets 4 at `s + 60`; the clock is corrected back; Today "−" lands at `s` and sets 3 at `s` |
| V3 | **Restore with kept ids**: a restore into a database that never had an Arc keeps the backup's ids and copies `updated_at` from the backup (`drift_backup_store.dart:436-459`, `:332`) | app data cleared, then a backup from earlier today restored: any old token the launcher still holds carries a matching version |

The version check alone prevents a repeated commit only while V1, V2
and V3 can't happen, and NextRep can't guarantee that. V1 needs only
three writes in one second, V2 a clock correction, and V3 a restore.
**S1 alone doesn't meet RG.** It stays as a staleness check (H7), where
a recurrence is harmless: a render whose version is current again shows
the stored value, so a tap on it logs one glass on what the user saw.
The render version is never described or used as a command identity.

**Strategies considered** (none implemented):

| Strategy | Mechanism | Rapid taps | Meets RG? | Process death | New persistence | Verdict |
|---|---|---|---|---|---|---|
| S0. Per-tap counting (first revision) | none | every delivery counts | no: each repeat adds a glass, up to the target | only internal retries excluded | none | **Rejected** |
| S1. Render version, checked in the transaction | the row's `(value, updated_at)` compared inside `commitDay` (H7) | one glass per update | **no**: V1–V3 bring back a consumed version | atomic with the commit | none | Kept as the staleness check; **not** the replay mechanism |
| S1+. Strictly increasing `updated_at` | every progress write stores `max(now, previous + 1 s)` | one glass per update | V1 and V2 closed; **V3 open** (a restore copies old stamps) | atomic | no new column, but an existing column changes meaning: Hydration Coach reads it as the last-log instant (`reminder_service.dart:155-166`), and backups copy it | Not recommended: ties replay protection to a shared column, and still conditional |
| S2. Time-window debounce | ignore a second command within N ms | drops fast deliberate taps | no | in memory only | none | Rejected (a heuristic) |
| **S3. Render token consumed by the marker** (the documented file ledger, reduced to one current token) | a random 128-bit token per render, kept in the snapshot; the command's marker consumes it before `BEGIN`; the marker is deleted only after a publish with a new token (H5, § 6.6.1) | one glass per update | **yes**, whatever the clock or the row's history: a consumed token never becomes current again (128 random bits) | a death after the marker can lose that tap (shown as uncertain, then the stored value), never double it | none in the database or the backup format: one field in the snapshot and the marker, both in `noBackupFilesDir` (not backed up, removed with app data) | **Recommended** (G7a), subject to Q4, Q5, Q7 and Q8 |
| S4. Command table in the database | a unique token row inserted in the commit transaction | one glass per update | **yes**, atomically with the commit | atomic: no lost tap | **schema v8**: a migration in v1.4.0 even without Weekly Focus (shared with its v8), the Focus Guard native gate moved, the table carried by Auto Backup, excluded from the JSON backup and pruned to today | Meets RG; not recommended (a migration for one widget); needs separate owner approval |
| S5. `FLAG_ONE_SHOT` per render | the system refuses a second send of a token | one glass per update | no: depends on the launcher; a spent token leaves the button dead | — | none | Defence in depth at most (P20) |

**Why S3 meets RG.**

1. The coordinator checks the token and writes the marker in one job,
   with no other job running (§ 6.6.1).
2. The marker is durable before `BEGIN`, so a commit can't exist
   without it.
3. While a marker exists, whatever its date (**(13E1)**), no command
   opens a transaction (M7).
4. Every publish that deletes a marker carries a new token. A publish
   that finds no marker rotates the token whenever the session, date or
   Water version changes.
5. Restore, Restart, deletion and Cancel Setup delete the snapshot
   first, leaving no current token. Clearing app data removes both
   files.

A consumed token is therefore never current again. S3 doesn't give
exactly once per tap: a death after the marker can lose the tap
(R-W9). Nor does it protect against a host that sends the newest token
after each update (R-W1).

**Token lifetime under S3.** A render token is accepted from the
publish that created it until the first of: a command consumes it (its
marker), the next publish rotates it, the snapshot is invalidated, or
app data is cleared. The render's version and date are still checked
(H7).

**Stale and superseded tokens.** Each instance has one "+1" token, under
its own request code.

- **`FLAG_CANCEL_CURRENT` (proposed):** every render that offers "+1"
  creates a new token and cancels the previous one. Every render that
  hides "+1" (logging, uncertain, goal, stale, unavailable) cancels it.
  A token's extras never change after creation, and a view the launcher
  didn't update sends nothing, because the system refuses a cancelled
  token.
- **`FLAG_UPDATE_CURRENT`:** a re-render replaces the extras of the same
  token, so a superseded view sends the **newest** render's extras. The
  version check then compares against the newest render, not the one
  the user saw, and a tap on an outdated view can log one glass on the
  stored value. RG still holds (the newest token is consumed once), but
  the view the user tapped was out of date. Use this flag only if P22
  shows that `FLAG_CANCEL_CURRENT` breaks taps on up-to-date views on a
  tested launcher; the probe report records the choice and its
  consequence.
- Either way, a token delivered while a marker exists runs no
  transaction (M7), so no superseded view can log through an uncertain
  state.
- **(13E1)** P22 showed `FLAG_CANCEL_CURRENT` works on every tested
  launcher, and `FLAG_UPDATE_CURRENT` really does deliver the newest
  extras from a superseded view. **`FLAG_CANCEL_CURRENT` is chosen.**
  `onDeleted` also cancels the removed instances' tokens (M8).

**Several instances.** Every instance renders the same snapshot and
carries the same token and version. Across instances a token commits
once, and every instance is then re-rendered from the republished
snapshot with the new token. P20 confirms that refreshing one
instance's token doesn't break another's.

**Removal during a command (13E1 review).** A command is **accepted**
when its job has passed the binding check and written its marker, in
that order and in the same job, with nothing else running in between.

- **Removed before acceptance.** This covers removal while the command
  waits in the queue, is held before its job starts, or before its job
  has checked the binding. The job refuses it (`widgetNotBound`, O1)
  before any marker. Nothing is written, and the token isn't consumed.
  The remaining instances keep their render.
- **Removed after acceptance.** The command completes, or is recovered,
  exactly as § 6.6 describes. That means at most one glass, never
  repeated, and the outcome is shown on the remaining instances by its
  publish. The tap was made on a bound instance, and the transaction may
  already have committed. Aborting it would turn a possible commit into
  an unknown outcome without making anything safer. If no Quick
  Hydration instance remains, the job still publishes and deletes its
  marker, and the Arc widget renders from that snapshot.
- **Stale deliveries can't bypass the check.** Every delivery passes H2
  at receipt, including the binding. Every C job checks the binding
  again before its marker. No path, whether a queued command, a
  redelivery or a superseded view, reaches a marker without that job
  check. `onDeleted` cancels the removed instance's token (M8), so most
  later sends aren't even delivered. `onDeleted` never touches the
  queue, the marker or the snapshot (M1, M6).
- **Not probed in 13E1.** Removal between receipt and execution wasn't
  run. W53 makes it a mandatory test at 13E3.

**Limitations (stated, not hidden):**

1. Rapid taps on one render collapse to one glass per update (R-W2): a
   deliberate second tap and a replay are the same Intent.
2. A host that sends the newest token after every update adds one glass
   per update until the target, and Water's XP once per habit and date
   (R-W1). An app that can tap the screen (an accessibility service)
   has the same power on Android; NextRep can't prevent either.
3. A tap whose command dies after its marker logs nothing or exactly
   one glass, never two. If it logged nothing, the tap is lost (R-W9).
4. RG means at most one commit per token, not exactly once per tap. A
   tap can be refused or interrupted, and is then shown as the stored
   value or as uncertain (§ 6.6), never as logged.
5. S3 depends on the coordinator's serial jobs and on files only
   NextRep can write (root excluded). Q2 and Q8 must show the first; T9
   covers the second.

**Conclusion.** The render version (S1) can't meet RG and is no longer
claimed to. With S3, NextRep can claim two things. First, no internal
repetition (H4). Second, at most one commit per render token, whatever
the clock or the row's history, and across a process death (H5). It
can't claim exactly-once taps, or protection from a host that sends
after each update. Gate 13E1 approves direct logging only if the probe
shows RG with the approved mechanism (Q4: P13, P17, P18, P21, P22).
Direct logging stays out of v1.4.0, and the recommendation is the
labelled "Open Water" fallback (§ 6.10), in either of two cases:

- the owner approves neither S3 nor S4 (G7a);
- the probe can't show RG.

### 6.6 Command outcomes and recovery

The command marker (§ 5.3) is written before the transaction. It is
removed only by a coordinator job, after a snapshot rebuilt from the
database is published (§ 6.6.1). A render that finds a marker
(**(13E1)**: whatever its date) therefore never presents today's counts
as confirmed.

**Established and unknown results.** The command path (the 13E3 domain
change of H8) returns a typed result, set by the code that ran each
step:

- **committed**: the transaction returned, and the reply reached the
  coordinator.
- **refused**: a check decided it before the first write (H7, H8, the
  version, goal reached).
- **failed before its first write**: the error was raised while `BEGIN`
  or a read was running. A flag set just before the first write
  statement is issued records which side of that line an error fell on.

Everything else is **unknown**:

- an error at or after the first write (a statement, `COMMIT`, an I/O
  error);
- an error whose stage wasn't recorded;
- a lost or late reply from the engine (a channel error, a timeout, a
  detached engine);
- a process death after the marker.

**An exception alone never establishes a rollback.** SQLite may or may
not have rolled back, and a reply can be lost after a commit.

| # | Outcome | Database | What the widget knows | Widget shows | Recovery |
|---|---|---|---|---|---|
| O1 | Rejected: by H2 or H9; a widget no longer bound at the job's start (**(13E1 review)**, H10); a marker present (M7; **(13E1)**: any date); a command date other than `generatedOn` (**(13E1)**); a token not current; queue full; the marker write failed; or refused inside the transaction before any write (H7, H8, version mismatch, goal reached) | unchanged (definite: no write was issued) | the refusal | the republished state; "Couldn't log a glass · Open NextRep" only for errors; nothing extra for a stale token or version, or a marker present (the stored value is shown) | none needed; a marker the command wrote is deleted after the republish |
| O2 | Failed before its first write (established, as above) | unchanged (definite: no write was issued) | the error and its stage | "Couldn't log a glass · Open NextRep", after a read from storage when possible | a read-only rebuild republishes with a new token and deletes the marker; if that fails, the marker stays and the render is uncertain |
| O3 | Committed (`commitDay` returned and the reply arrived) | one glass more (or unchanged at the goal) | the commit | the snapshot rebuilt from the database | — |
| O4 | Snapshot publication failed after the commit | one glass more | the commit, and the publish error | "Glass logged · Open NextRep to refresh", rendered directly to the instances with no count and no "+1"; the marker stays | the next coordinator job (any trigger, or a tap) publishes from the database with a new token and deletes the marker |
| O5 | Reminder reconciliation failed (F2) or was interrupted by a process death (K7) after the commit | one glass more | the commit | the published snapshot, **once the launcher has received its render**. The log is the outcome. **(13E1 review)** If the process dies after the publish but before that render reaches the launcher, the tapped instance keeps its last view until the next render. That view is "Logging…" or the uncertain text: no "+1" from the consumed token, and never "failed". The widget doesn't claim the glass as logged before that render | `reconcile` rebuilds the plan from storage at the next launch, resume, midnight with the app open, preference change, or widget job that reconciles. Until then the plugin's pending list is the old plan, the new plan or **empty** (K7), never corrupt (C8, R-W6) |
| O6 | Outcome unknown (as above) | unchanged or one glass more | the marker, and at most an error | "Open NextRep to check today's Water" with its date; no "+1"; never "failed", never the old value as current | see "Recovering from O6" below |

**Recovering from O6.** The increment is never repeated.

- **Live process:** the job waits until the transaction can no longer
  change: the engine reports that it ended, or the engine is destroyed
  with its database connection closed. The job then reads storage,
  publishes the stored value with a new token, deletes its marker and
  reconciles reminders. The widget shows the stored value and makes no
  claim about the tap.
- **Process died, or the read failed:** the marker stays. The first job
  of a later process recovers the same way (M5).
- Either way, the consumed token is refused afterwards (H5).

**Recovery rules.**

| # | Rule |
|---|---|
| C1 | **Never repeat.** No path runs an increment again whose outcome is unknown (H4). The token a command carried is consumed by its marker and refused afterwards, whatever the outcome (H5). |
| C2 | **Storage first.** Every recovery and every success display reads the stored value through the normal snapshot builder (the read models of § 5.2), never the command's own result and never "old value + 1". O4 is the one display built without a database read, and it shows no count. |
| C3 | **Mark, don't guess.** While a marker exists (**(13E1)**: whatever its date), both widgets show today's counts as uncertain (§ 5.5), with no "+1", and the receiver refuses every command (M7). |
| C4 | **Explain without inviting a repeat.** Uncertain: "Open NextRep to check today's Water". Committed but not refreshed: "Glass logged · Open NextRep to refresh". Definite failure: "Couldn't log a glass · Open NextRep". After an unknown outcome is read from storage, and after a refusal for an out-of-date render or token: only the stored value, with no claim and no prompt to tap again. |
| C5 | **Reminders follow storage.** After any recovery, `ReminderService.reconcile` rebuilds Hydration Coach's plan from the stored Water value and its `updated_at`. It is idempotent, so running it again is harmless. A reconciliation failure never changes the command's outcome. |
| C6 | **Today re-reads** on the next resume or launch after any widget command, whatever its outcome. |
| C7 | **No expiry by date (13E1).** The approved rule ("a marker dated before `T` no longer affects any render") let a consumed token become usable after midnight (condition A) and is withdrawn. A marker of any date is removed only by a job's recovery publish, which reads storage once the original transaction can no longer change, publishes with a new token and then deletes it (M4, M5). |
| C8 | **Reminder interruption (13E1 review; K7, F2).** A failed or interrupted reconciliation never changes the command's outcome. A committed glass stays committed. Nothing shows a failure, and the increment isn't retried or replayed. The widget shows the published value only once the launcher has received that render; until a safe refresh (the next render from the snapshot), it may stay uncertain. The next `reconcile` rebuilds the whole plan from storage. Until then the plugin's pending list may be the old plan, the new plan or empty, never corrupt or unparseable. An empty list means no NextRep reminder fires until that reconcile (R-W6). |

**Fault points** (probe P18, P23 and P24 in debug-only code; criteria
W28–W34 and W37–W43 in 13E3). K points kill the process, F points
inject an error without a death, and X points run a concurrent request
against a command held by a debug latch.

| Point | Kill or fault at | Expected database | Expected display | Expected recovery |
|---|---|---|---|---|
| K1 | after receipt, before the marker (the token check included) | unchanged | "Logging…" (no "+1") until the next render, then the stored value (no marker) | none needed; the token wasn't consumed, so a tap on the next render logs one glass |
| K2 | after the marker, before `BEGIN` | unchanged | uncertain (O6) | the first job of the next process: stored value, new token, marker deleted. The tapped token is refused (consumed); a tap on the new render logs one glass |
| K3 | inside the transaction, before `COMMIT` | unchanged (rolled back) | uncertain (O6) | as K2 |
| K4 | right after `COMMIT`, before the snapshot write | one glass more | uncertain (O6), never "failed" | stored value with a new token; the tapped token is refused; reminders re-planned |
| K5 | during the snapshot write (temporary file written, before the rename) | one glass more | uncertain (O6); the old snapshot intact | as K4 |
| K6 | after the publish, before the marker is deleted | one glass more | uncertain (O6), conservatively, although the snapshot is right | the next job deletes the marker and rotates the token again |
| K7 | during reminder reconciliation (the plugin's pending-list write), after the publish and the marker's deletion | one glass more | **(13E1 review)** the published value if its render reached the launcher. Otherwise the instance's last view ("Logging…" or the uncertain text; no "+1"; never "failed") stays until the next render: the app's launch, a launcher update, the midnight alarm or the next job. It is never claimed as logged before that render | The marker is already deleted, so the next render shows the stored value with a new, unconsumed token. The consumed token is refused. The next `reconcile` re-plans from storage (C8). Until then the plugin's pending list is its old form, its new form or **empty**, never corrupt. **(13E1)** A process's first `schedule` cancels everything, then schedules. A kill between the two left the list empty (1 of 3 runs) until the next `reconcile` re-planned it. No automatic repeat, and no failure shown. |
| K8 | A1 only: after forwarding to MainActivity's engine, with no reply (kill or timeout) | unchanged or one glass more | uncertain (O6) | the job stays open until that engine reports or is destroyed (M3); never run again in another engine; then as K4 |
| F1 | an I/O error on the snapshot write after a commit | one glass more | O4 | as O4 |
| F2 | an error from `reconcile` | one glass more | the published value | as O5 |
| F3 | an error before the first write (`BEGIN` busy, a read error) | unchanged | O2: "Couldn't log a glass", after a read | the marker deleted after the republish |
| F4 | an error at or after the first write (a statement inside `_apply`, at `COMMIT`) | unchanged or one glass more | O6, never "Couldn't log" | read once the transaction ended: the stored value, a new token; the tapped token refused; no repeat |
| F5 | the engine's reply lost or late after a commit (a channel error, a timeout) | one glass more | O6, then the stored value | the job waits for the transaction's end (M3); no repeat |
| X1 | a publish request (launch, resume, pause, a Today commit, midnight, Arc resolution, Arc deletion) while a command is held at any point from K2 to K6 | as the held point | uncertain throughout; the marker intact | the P job runs after the C job; the final snapshot equals storage |
| X2 | an invalidation (restore, Restart, deletion, Cancel Setup) requested during a held command | the command's outcome, then the operation's | uncertain, then "Open NextRep" | the X job runs after the C job; afterwards no old token or session id writes |
| X3 | a superseded view's token delivered while a marker exists (**(13E1)**: any date) | unchanged by it | uncertain, then the stored value | no transaction (M7); recovery; refused |

After a kill, the tapped instance keeps "Logging…" (no "+1") until the
next render: the app's launch, a launcher update or the midnight alarm.
Every render from then on follows the marker (R-W4).

#### 6.6.1 Ownership and serialization of the widget files

One process-level Kotlin `WidgetCommandCoordinator` (§ 6.3) owns the
snapshot, the marker and the render token. It runs **jobs** on one
serial executor in the app's main process. A job runs to completion
before the next starts.

| Job | Started by | Steps | Marker |
|---|---|---|---|
| **C** command | a "+1" delivery (H3) | H10: checks; refusal on a marker or a stale token; write the marker; the transaction, in the engine doing NextRep work; wait for an established result or until the transaction can no longer change; read storage; publish with a new token; delete the marker; reconcile | creates it, owns it while the job runs, deletes it after its own publish |
| **P** publish | every trigger of § 5.4, through `requestPublish()`; a refused C job; the app's launch | read storage in the engine; publish (with a new token if the session, date or Water version changed, or a marker is present); if a marker was present, delete it, then reconcile reminders (C5) | deletes only a marker present at its start (an ended job's, or a dead process's) |
| **X** invalidate | restore, Restart, Arc deletion, Cancel Setup, before they change data (§ 5.3) | delete the snapshot (no current token remains) | never deletes it |

| # | Rule |
|---|---|
| M1 | **One owner.** Only the coordinator writes or deletes `snapshot.json` or `command.json`, or generates a render token. Dart only makes requests (`requestPublish()`, the invalidation) and builds snapshot content when a job asks for it. Providers, launcher updates and the midnight alarm only read the files. |
| M2 | **One job at a time.** C, P and X jobs run serially, in arrival order. Publish requests that arrive while a job runs coalesce into one P job. A refresh trigger (launch, resume, pause, a Today commit, `arcResolutionProvider`, `arcsChangedProvider`, midnight) therefore can't run during a command. |
| M3 | **A command's job owns its marker for as long as it runs, and doesn't end while its transaction could still change.** It ends after an established result (refused, failed before its first write, committed). For an unknown outcome, it ends only after the engine that ran the transaction has reported its end or been destroyed with its database connection closed. If the process dies first, M5 applies. Under A1, a hand-over without a reply (K8) keeps the job open until that engine reports or is destroyed. |
| M4 | **Deletion.** A marker is deleted only by a job that has just published a snapshot built from a read of storage made inside that same job. By M2 and M3, a marker found at a job's start belongs to an ended job or a dead process. Its command's transaction can no longer change, so the read is final. |
| M5 | **Across a process death.** A marker left by a dead process is recovered by the first job of a later process: P on the app's launch, or a C job, which refuses its own command. SQLite rolls back a hot journal before the first read, so that read is final. The coordinator carries nothing across processes; `jobId` exists only in memory and in the marker. |
| M6 | **Renders never write.** A render never deletes or rewrites either file, and never offers "+1" while a marker exists (**(13E1)**: whatever its date) (§ 5.5, § 6.2). |
| M7 | **The receiver enforces the uncertain state, not the view.** A C job that finds a marker (**(13E1)**: whatever its date) opens no transaction: it recovers (M4), refuses its own command and shows the stored value. A launcher still showing an old "+1" (a superseded `RemoteViews`) therefore can't log during an uncertain state, whatever its token carries. Its token was consumed anyway (H5). |
| M8 | **Token hygiene** (defence in depth; P20, P22). A render that hides "+1" cancels that instance's token, and tokens are created with `FLAG_CANCEL_CURRENT` (§ 6.5). **(13E1)** `onDeleted` also cancels every removed instance's "+1" token. |
| M9 | **No out-of-order publication.** Every snapshot is built inside the job that writes it, from a read made in that job, so an older build can't overwrite a newer one. An in-app commit made after a P job's read is followed by its own P job (§ 5.4). |
| M10 | **13E2 first.** The read-only widget ships the same coordinator with P and X jobs only, so 13E3 adds C jobs without changing any trigger. |

### 6.7 Concurrency

- App and widget: one engine at a time (§ 6.3) and one transaction at a
  time; each increment builds on the committed value. No overwrite. A
  Today action changes the Water version, so a widget render older than
  it is refused and republished (H7).
- With the app in the foreground and the user tapping the widget (split
  screen, or a launcher overlay), A2 runs the command in the same engine
  and A1 forwards it. Today re-reads on the `arcRefreshProvider` bump that
  the command triggers, exactly as after its own actions.
- Rapid taps and several instances: § 6.5. The coordinator's queue
  serialises them, and the render token decides which one commits (H5).
- Refresh triggers and commands are serial coordinator jobs (§ 6.6.1):
  a refresh never runs during a command and never clears its marker.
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
| Midnight / time zone / clock rollback | the render picks today's entry or none; a tap carries its date; `staleDay` refuses a mismatch. **(13E1)** "+1" only when `generatedOn` is today and today's entry is stamped; a command dated other than `generatedOn` is refused before its marker (`notGenerationDate`); **(re-probe)** a held token of an earlier or later render is refused by the token check or, if still current, after its marker (`staleDay`, which consumes it): § 6.4.1; a marker of any date keeps today uncertain. **(13E1 review)** Re-render on time and time zone changes (A16); regressions A17 and W44–W50 |
| Restore, Restart, deletion | snapshot invalidated first; old `sessionId` refused |
| Interrupted command | uncertain until a coordinator job recovers it from the database (§ 6.6, § 6.6.1) |
| Force-stop | **(13E1, corrected; re-probe)** The approved text ("Android delivers nothing to a stopped app: taps do nothing until NextRep is opened") is wrong as a general rule. Force-stop doesn't reliably disable the widget, and it is **never** a safety mechanism: nothing relies on the stopped state. Every write check (H2 including the binding, the marker, the token, `generatedOn`, H7, H8) is enforced by the receiver and the coordinator from durable state, the same as after any process death. **PLATFORM, by API.** On API 24, 26 and 31 a live PendingIntent survives a force-stop, and a tap is delivered, starts NextRep and clears the stopped state (P7; re-probe on 31). On API 36 force-stop **removes every NextRep PendingIntent**: a "+1" shown before the stop does nothing, without "Logging…", until NextRep renders again. Force-stop also removes the midnight alarm, and a stopped package receives no broadcasts, so in practice that render comes at the next launch. API 34 wasn't measured. Renders still show their date. **By token** (re-probe, real `am force-stop`, external holder, API 31 and 36, 3 runs each): (a) **current, unconsumed:** delivered and logs **exactly one** glass (API 31); `CANCELED` by the platform (API 36), and the same token sent app-side logs exactly one. (b) **consumed** (marker outstanding, or after recovery): **0 transactions**. `CANCELED` where M8 or a later render cancelled it; where still live (M8 off, API 31) delivered and refused (`markerPresent`, then `tokenNotCurrent` after recovery). (c) **superseded or cancelled:** `CANCELED`; app-side `tokenNotCurrent`; 0 transactions. (d) **removed instance:** `CANCELED` (M8 in `onDeleted`); if still live, delivered and `DROPPED (H2) … not bound`; 0 transactions. (e) **data clear (`pm clear`):** no snapshot, marker or database remains. The platform did **not** cancel the current PendingIntent on either API: it was delivered to the cleared app and refused (`noSnapshot`); 0 transactions. Restoring a backup doesn't revive any old token, and a new render's token logs one glass. W58 is the production test |
| Force-stop, read-only widgets | **(13I-B, corrects the row above for API 36)** Two different things were tested. A PendingIntent *held* from before the stop is cancelled on API 36: sending it does nothing. A *real tap on the launcher's widget* isn't inert: Android has replaced the widget with a grey icon, and the tap wakes NextRep and redraws both widgets without opening the app; the next tap opens it. On API 24 to 34 the first tap opens NextRep. No tap writes anything, on any version. The midnight alarm and the reminders are gone until then. User wording: "Force-stopping NextRep may interrupt reminders and widget updates. Open NextRep again to restore normal operation." |
| Reboot | the launcher shows the last render; P7 decides how it refreshes |
| Offline | no network at any point |

### 6.9 Battery and background limits

A command runs only when the user taps. No periodic work, no job, no
foreground service, no exact alarm, no wake-up. The probe measures the
cold-start time from tap to committed snapshot against the broadcast's
time limit under `goAsync` (P3), and records how standby buckets, the
cached-app freezer and OEM battery managers treat the receiver (Q15).
If a command's job outlives the broadcast's time limit, the receiver
finishes its broadcast and the job continues. If the system then
freezes or kills the process, the marker stays and the next process
recovers (M5, R-W10).

**(13E1) findings:**

- A tap's broadcast is a foreground broadcast: 10 s under `goAsync()`.
- **The guard that finishes the broadcast runs on its own thread.**
  Engine creation must run on the main thread and blocks it (on a debug
  build's first start after an update, about 7 s of asset extraction);
  a guard posted to the main looper couldn't fire, and the process was
  killed for a "bg anr" (P6). `PendingResult.finish()` is thread-safe.
- After `finish()`, the cached-app freezer can suspend the process
  mid-job (`cgroup.freeze=1` on API 36). Safety holds through the
  marker; the job resumes only when the app is unfrozen, so the widget
  can stay uncertain until then (R-W10).
- An app with a bound widget is pinned to the ACTIVE standby bucket;
  `set-standby-bucket rare` / `restricted` was ignored while bound.

### 6.10 Fallback if 13E1 is NO-GO (labelled)

**(13I-B) This is what v1.4.0 ships.** As built:

- Picker name "NextRep Water"; description "Today's Water at a glance. Open
  Water takes you to it in NextRep." The provider class keeps its name,
  because launchers store it.
- **Open Water** is offered only beside today's count, goal reached
  included, and only where a 48 dp button fits unclipped. Everywhere else
  the whole widget opens NextRep.
- Where the smallest cell and 2× text leave no room, the widget tightens
  its text to 12 sp, drops extra words, shows the drop instead of "Water",
  then uses one row. **The count and the whole date always stay.**
- One immutable activity PendingIntent: `MainActivity`, action
  `com.nextrep.nextrep.action.OPEN_WATER`, no data URI, **no extras**, no
  new intent filter. It carries no session, date, value or token, so an old
  render has no stale authority.
- NextRep takes the request once per tap, resolves everything from storage
  and scrolls to the Water card when Today has loaded. With no Water card
  to go to (Water off, paused, no Arc) it opens that state's own screen. It
  never turns Water on or starts anything.
- **It never takes the user away from unsaved input or a save in flight.**
  NextRep then comes to the front as it was, and the request is dropped:
  nothing is saved, discarded or kept for later
  ([PHASE_13I_OPEN_WATER.md § 10](PHASE_13I_OPEN_WATER.md#10-unsaved-input-b-f1)).
- "It needs no marker" means **no marker is ever created** (OW-7). A
  `command.json` left by a development build is still honoured: whatever
  its date or content, today's Water is uncertain and no button shows,
  until NextRep's next publish deletes it. `renderToken` in the snapshot is
  always `null`, and a value left by a development build is ignored.
- The shared engine is kept (OW-6). Only an activity creates it.

The original text:

**"Open Water"**: the widget shows today's Water from the snapshot and a
button labelled **"Open Water"**, which opens NextRep on Today scrolled
to the Water card (an explicit-action intent to MainActivity, like Focus
Guard's nudge tap; no data URI). **It doesn't log.** The user taps "+"
in the app, through the existing path, with Undo, sound and
celebrations unchanged. Because MainActivity is exported, that entry
must only navigate, never write. It is never described as background
logging. It needs no command path, no marker, no token and no version,
and is qualified with the read-only criteria (§ 9.3) plus T7.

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
| T4 | Crafted or malformed extras | receiver | type and range checks (H2); the extras are ids, a date, a render version and a render token, checked by the coordinator before the transaction and by the domain against the database inside it; the version and the token are only preconditions; no count to set, target or XP is accepted | none |
| T5 | Repeated sends or replay of the "+1" PendingIntent (to inflate Water, complete it, or farm XP) | the launcher (holds the token); a platform redelivery | no internal repetition (H4); at most one commit per render token, consumed by the marker before the transaction (H5, RG, § 6.5); the render version refuses stale renders but isn't relied on, because it can recur (H7); date and session checks (H7); increments capped at the target; XP keyed by habit and date (insert-or-ignore); no decrement on the widget | a host that sends again after **every** update adds one glass per update, up to the target, and Water's completion XP once (R-W1); not preventable on Android |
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
| T17 | An uncertain or misreported outcome leads the user to log the same glass again | display | a commit is never shown as a failure; an error at or after the first write is unknown, never "failed" (O6); an unknown outcome is shown as unknown, without "+1", until read from storage (H11, C3, C4); the tapped token is consumed (H5) | the user can still add a glass on Today after checking (their choice) |
| T18 | Stale progress presented as current | snapshot, marker | every render is dated; no entry for `T` → stale; a marker → uncertain (§ 5.5; **(13E1)**: any date); a "+1" from an old render is refused (H5, H7) | an in-app commit followed by a process death before its publish (R-W5) |
| T19 | A refresh clears an active command's uncertain state, or an older snapshot overwrites a newer one | app triggers (launch, resume, pause, midnight); background publication | one serial owner; refreshes wait for a command's job; a marker deleted only after a publish from storage in the deleting job (M1–M4, M9) | none known (Q6, Q8) |
| T20 | A superseded launcher view logs through an uncertain state, or with outdated extras | the launcher's `RemoteViews` | the receiver refuses every command while a marker exists (M7; **(13E1)**: any date); `FLAG_CANCEL_CURRENT` makes superseded buttons send nothing (M8); a consumed token is refused (H5) | with `FLAG_UPDATE_CURRENT` (only if P22 requires it), a tap on an outdated view logs one glass on the stored value (R-W7) |

### 7.1 Residual risks

Accepted only with the owner's decision; none of them is shown to the
user as solved.

| # | Residual | Bound | Where decided |
|---|---|---|---|
| R-W1 | A host that sends the "+1" token again after every update adds one glass per update | the target; XP once per habit and date; the same power as an app that can tap the screen | G7a |
| R-W2 | Rapid taps on one render collapse to one glass per update | visible: the widget shows the stored value; Today's "+" logs quickly | G7a |
| R-W3 | The render version can recur (V1–V3, § 6.5) | staleness detection only: a render that is accurate again is accepted. Not a replay path under S3, because a consumed token is never current again. Under S1 alone it would be one, which is why S1 alone isn't offered | G7a |
| R-W4 | An interrupted command keeps today's counts uncertain until the app is opened or a later coordinator job recovers it. After a process death, the tapped instance shows "Logging…" until the next render | uncertain or "Logging…", never wrong and never with "+1"; **(13E1)** a marker no longer expires by date (C7): it stays until recovery | G7b |
| R-W5 | An in-app commit followed by a process death or publish failure, before its snapshot write, leaves a render one action older (dated) | the next launch, resume, pause or widget command republishes; a "+1" from it is refused (H7) | G6, G7b |
| R-W6 | A failed reminder reconciliation after a widget commit (F2) leaves the earlier plan until the next reconcile. **(13E1)** A process death inside `reconcile` (K7) can leave the plugin's pending list **empty** until then. **(13E1 review)** A process's first `schedule` cancels everything, then schedules the plan (`local_notification_scheduler.dart`), and a cold widget command always runs in a new process. While the list is empty, **no NextRep reminder fires**, including after a reboot (the plugin restores from that list). That means no daily reminder and no reflection reminder (planned 14 days ahead) and no Hydration Coach nudge (planned 7 days ahead). The same window exists for the app's own cold launch, which is v1.3.0 behaviour. The widget adds cold reconciles and the freezer path (R-W10) | The glass, its XP and the widget's data are unaffected, and the list is never corrupt. Reminders return at the next reconcile: the app's launch or resume, midnight with the app open, a preference change, or the next widget command that commits or recovers. **There is no upper bound** if none of these happens: a user who relies on reminders and doesn't open NextRep can miss all of them. Observed in 1 of 3 K7 runs; the plan was restored within about 14 s of the next launch (3 of 3) | G7b; **explicit acceptance at Gate 13E1 (E14) and again at Gate 13I** with the production fault-injection result (W59) **(13I-B)** Corrected for the app's cold start: the first `schedule` of a process now schedules the new plan **before** it cancels what is obsolete, so an interruption no longer empties the list. It isn't atomic: until the next reconcile the pending reminders can be a **mix** of the old and the new plan, so a reminder may repeat, be missing or be out of date ([PHASE_13I_QUALIFICATION.md § 4](PHASE_13I_QUALIFICATION.md#4-r-w6-reminders-survive-an-interruption)). The widget path no longer exists. **The owner accepted what remains for v1.4.0** on 30 December 2026, subject to final release qualification ([record](PHASE_13I_RISKS.md#r-w6-acceptance-record-30-december-2026)) |
| R-W7 | Launcher-specific token handling (double dispatch, stale tokens, one-shot) | P20 and P22 per tested launcher; RG holds whatever the launcher does (H5, M7). With `FLAG_UPDATE_CURRENT`, an outdated view can log one glass on the stored value | 13E1 |
| R-W8 | Physical-device and OEM behaviour (OxygenOS launcher, lock screen, hub, battery manager) | NOT RUN until the owner authorizes each device; never recorded as PASS. **(13E1 review)** Stage R evidence only (§ 9.1) | 13E1 (authorization), 13H (run), 13I (accepted or required) |
| R-W9 | A command that dies after its marker consumed the token logs nothing or one glass; if nothing, the tap is lost | never two; shown as uncertain, then as the stored value; the user taps the new render again | G7a |
| R-W10 | A command's job that outlives the broadcast's time limit may be frozen or killed by the system | the marker stays; uncertain until recovery (M5); never repeated. **(13E1)** observed: soft timeout → guard → freeze (API 36) or kill (API 34, contended host); no write lost or doubled | 13E1 (P3) |
| R-W11 | **(13E1 review; re-probe)** Force-stop doesn't reliably disable the widget, and its effect depends on the Android version. Where the platform keeps the PendingIntent (API 24, 26, 31), a tap on an up-to-date render after a force-stop starts NextRep and logs one glass. On API 36 the platform cancels every NextRep PendingIntent at force-stop, so the visible "+1" does nothing until NextRep renders again (in practice its next launch) | a deliberate tap on a current render, with every write check enforced as after any process death. Consumed, superseded, cancelled and removed-instance tokens are refused or not delivered (W58; re-probe: 0 transactions in every such run). A user who expects force-stop to freeze the widget is surprised on older versions. On API 36 a tap after a force-stop silently does nothing. No data is wrong in either case | G7b; Gate 13E1 (E15) **(13I-B)** The logging half doesn't apply to a read-only widget. The rest is accepted by the owner as an Android platform limitation. "Does nothing until NextRep renders again" holds for a held PendingIntent on API 36, not for a real tap: § 6.8 |
| R-W12 | **(13E1 review)** A command accepted (its marker written) just before its instance is removed still completes (§ 6.5) | at most one glass, from a tap made on a bound instance; never repeated; the remaining instances re-render | G7b |

## 8. Lifecycle and stale states (both widgets)

| Event | Snapshot | Widgets |
|---|---|---|
| Install / update without launch | none / the previous one | unavailable / last render (with its date) |
| App launch | rewritten | re-rendered |
| Commit in app | rewritten | re-rendered |
| Midnight, app closed | unchanged | alarm → next entry, or stale after 7 days |
| Clock moved back before `generatedOn` | unchanged | stale |
| Time zone change | unchanged | entry of the new local date, or stale. **(13H H3)** On API 24/25 a running process now follows the change too (13H-TZ-1 closed) |
| Restore / Restart / deletion | deleted first, rewritten after | "Open NextRep", then the new state |
| App data cleared / uninstall | removed | unavailable / removed by the launcher. **(re-probe)** After `pm clear` the launcher's last "+1" PendingIntent may still be delivered (it was, on API 31 and 36); it is refused (`noSnapshot`) and writes nothing |
| Force-stop | unchanged | last render; **(13E1)** a tap on the current render still logs one glass where the platform keeps its PendingIntent; **(re-probe)** on API 36 force-stop cancels it, and the "+1" does nothing until the next render; force-stop is no barrier and no safety mechanism (§ 6.8) |
| Reboot | unchanged | last render; refresh per P7 |
| Widget command interrupted (process death) | unchanged or rewritten; marker present | uncertain until a coordinator job recovers it from the database (§ 6.6.1) |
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
- **(13E1 review) Where physical checks belong.** Physical-device checks
  are **stage R** evidence only:
  - They are planned in 13H, on the release-stage build, and for the
    signed in-place upgrade in 13I.
  - Each needs the owner's authorization for that device.
  - They aren't part of stage E (13E1 ran none) or stage I. The 13E2 and
    13E3 gates are decided on emulator and automated evidence.
  - A physical check that the owner authorizes earlier is information
    only. It is repeated at R.
  - A physical check not run by Gate 13I is NOT RUN in the release
    record.
  - Q13's OxygenOS lock-screen and hub check is **required** before
    interactive logging ships. Every other physical item (RO1 and RO5 on
    OxygenOS, Q5, Q8 and Q15 on the phone, the OEM battery manager,
    TalkBack, the physical freezer and timing) needs either that run or
    the owner's explicit acceptance of NOT RUN at Gate 13I.
- **(13E1 review)** A probe log is never accepted in place of a
  production test. Every 13E1 correction has its own criterion at I and
  R (§ 11.1).
- Categories: **S** security, **D** data integrity, **P** privacy,
  **O** operations (time, battery, launcher behaviour).

### 9.2 Probe questions

**(13E1 review)** The phone and OxygenOS parts of P1, P3 and P8 weren't
authorized in 13E1 and were NOT RUN. Under § 9.1 they belong to stage R
(13H), not to this probe.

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
| P13 | Repeated sends: the probe's harness sends the tapped PendingIntent again (1, 5 and 20 times) before and after the re-render | at most one commit per render token; refused sends write nothing and claim nothing |
| P14 | Rapid taps on the launcher: 10 taps in 3 s on the button, cold and warm process | committed glasses ≤ tokens consumed; the final render equals the stored value; nothing shown as logged without a commit |
| P15 | Two and three Quick Hydration instances, taps alternating between them | one commit per token across instances; every instance re-renders to the stored value |
| P16 | Today's "+" and widget taps interleaved (split screen; scripted) | final value = committed commands, capped; one engine; no lost update |
| P17 | Process killed during `goAsync()` before the commit: does Android redeliver the broadcast? | recorded; either answer leaves at most one commit (H4, H5) |
| P18 | Fault points K1–K8, F1, F2 (§ 6.6), each at least three times | database, display and recovery exactly as § 6.6; a send of the tapped token after K2–K6 is refused |
| P19 | Stale commands: after midnight, Restart, restore, deletion, Cancel Setup, and after Today changed Water | nothing written; the snapshot republished from the database |
| P20 | Token handling per launcher: does one instance's refresh affect another's; does one tap ever arrive twice; how a spent `FLAG_ONE_SHOT` token behaves | documented per launcher; no case breaks H5 |
| P21 | **Render version reuse (ABA).** The harness brings back a consumed render version by V1 (three writes in one second, with a fake clock), V2 (the clock set back to the version's second before a Today "−") and V3 (app data cleared, then a backup from before the commit restored into the fresh database), then sends the consumed token again | refused by the token in all three cases. The version check alone is recorded as accepting it: the expected result, and the reason S1 isn't the replay mechanism |
| P22 | **Stale and superseded tokens**, with `FLAG_CANCEL_CURRENT` and with `FLAG_UPDATE_CURRENT`. A view the launcher didn't update (a second host, or an update dropped by the harness) is tapped after a re-render, after an uncertain render and after a goal render. A token held across force-stop and across a data clear is sent | `FLAG_CANCEL_CURRENT`: nothing delivered. `FLAG_UPDATE_CURRENT`: the newest extras are delivered (the replaced extras are recorded), and at most one commit per token. During a marker: no transaction. After force-stop and data clear: nothing written. The probe report records the flag chosen, with its evidence. **(13E1 review)** "Nothing written" applies to consumed, superseded and cancelled tokens and to any token from before a data clear. A **current, unconsumed** token held across a force-stop is a legitimate tap and logs one glass (P7). 13E1 sent no held token across a real force-stop or `pm clear` ([PHASE_13E1.md § 9](PHASE_13E1.md#9-s3-replay-and-durability-evidence)); those cases are mandatory at I and R (W58). **(re-probe)** Now run on API 31 and 36 with a separate holder, a real `am force-stop` and a real `pm clear`: no consumed, superseded, cancelled, removed-instance or pre-clear token wrote anything; the current token committed at most once; `FLAG_CANCEL_CURRENT` stays the flag ([PHASE_13E1.md § 30](PHASE_13E1.md#30-targeted-q4-re-probe-13e1-re-review)) |
| P23 | **Refresh during a command.** With a command held by a debug latch at each point from the marker to its deletion, trigger the app's launch, resume, pause, a Today commit, midnight, Arc resolution, Arc deletion and an invalidation | every P and X job runs after the command's job; the marker survives until its own job deletes it; the widgets render uncertain throughout; the final snapshot equals storage |
| P24 | **Error classification.** Inject errors before the first write (`BEGIN` busy, a read), at and after the first write (a statement, `COMMIT`), and a lost or late engine reply after a commit | O2 only for the first group; O6 for the rest, never "Couldn't log"; no repeat; the stored value after the read once the transaction ended |

### 9.3 Arc Progress widget (read-only)

| # | Cat | Criterion | E (13E1) | I (13E2) | R (13H / 13I) |
|---|---|---|---|---|---|
| RO1 | S | The provider works `exported="false"`, or exported with `BIND_APPWIDGET` | P1, P2 on the emulator | A13 | matrix; OxygenOS launcher (physical, 13H: NOT RUN until authorized) |
| RO2 | D | Renders only from the snapshot: no database, no day arithmetic, no rule in Kotlin | probe source inspection | A1, A2, A12 | — |
| RO3 | D | Honest staleness: dated renders; no entry for `T` → stale; malformed → unavailable; a marker (**(13E1)**: any date) → today's count uncertain; snapshots written only by serial jobs | midnight re-render and stale state on the emulator | A3, A4, A10, A15, **A16, A17** | matrix, including the date-boundary rows of § 11.1 on the minified build |
| RO4 | D | The snapshot is deleted before restore, Restart, deletion and Cancel Setup | — | A5, A6 | matrix |
| RO5 | P | `home_screen` only; never offered on the lock screen or hub | P8 on the emulator | A8, A9 | OxygenOS (physical, 13H: NOT RUN until authorized) |
| RO6 | P | Snapshot and marker are not in a device backup | `bmgr` local transport | A7 | — |
| RO7 | P | Zero network | P12 | A14 | per step on the release build |
| RO8 | O | No wake-ups beyond the midnight alarm; reboot and force-stop behaviour documented; **(13E1 review)** time and time zone changes re-render without a write | P7, P11 | A14, **A16** | matrix |
| RO9 | O | Accessibility | — | A11 | emulator; phone (physical, 13H: NOT RUN until authorized) |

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
| Q4 | D, S | **Replay and duplicates (RG, § 6.5)**: at most one commit per render token under repeated sends, duplicate delivery, a send after a process death, a recurring render version (V1–V3), superseded tokens (`FLAG_CANCEL_CURRENT` and `FLAG_UPDATE_CURRENT`) and a data clear; no internal re-run. The render version alone doesn't satisfy Q4 | P13, P17, P18, P21, P22 | W21, W25, W27, W35, W36; **(13E1 review)** W44, W47, W49, W51–W53, W57, W58 | matrix, including the § 11.1 rows on the minified build |
| Q5 | D | **Rapid taps**: one glass per update; the stored value equals the committed commands; nothing shown as logged without a commit | P14 | W2 | matrix; phone (physical, 13H) |
| Q6 | D | **Concurrent app and widget operations**: no lost update; one engine; Today re-reads; no refresh runs during a command or clears its marker; no older snapshot overwrites a newer one | P16, P23 | W3, W11, W38, W41 | matrix |
| Q7 | D | **Multiple widget instances**: one commit per token across instances; all re-render alike; tokens independent | P15, P20, P22 | W26; **(13E1 review)** W52, W53 | matrix |
| Q8 | D | **Process death, unknown outcomes and marker ownership**: the outcomes of § 6.6; an error at or after the first write is unknown, never "failed"; never repeated; recovery from storage; the marker created and deleted only as § 6.6.1 says; a superseded view can't log through an uncertain state | P18, P23, P24 | W28–W34, W37, W39, W40, W42, W43; **(13E1 review)** W44, W47, W55–W57, W59 | matrix, with the faults on the minified build; phone (physical, 13H) |
| Q9 | D | **Stale commands** after Restart, restore, deletion, midnight and a Today change: nothing written; republished | P19 | W13, W14, W27; **(13E1 review)** W44–W50, W53, W58 | matrix, including the date-boundary and force-stop rows of § 11.1 |
| Q10 | S | **No unauthorized intent writes**: receiver not exported; shell and second-app broadcasts never reach it; malformed extras dropped; immutable, explicit PendingIntents; no deep link or "Open Water" route writes | P9 | W17, W18, W19, A13, T7 test; **(13E1 review)** W51, W52 | `aapt2` audit of the signed APK; W51 and W52 on the minified build |
| Q11 | D | **No headless migration**: an old `user_version` → no migration, no log, honest text | P6 | W16; **(13E1 review)** W54 | signed upgrade rehearsal: widget tapped before the first launch after the update, and the `needsUpdate` state kept across a launcher update and a reboot (W54) |
| Q12 | D | **Hydration reminder reconciliation**: parity with Today; a reconciliation failure never turns a commit into a failure; recovery re-plans from storage; the plugin's pending list never corrupt | P10; P18 (K7, F2) | W12, W31; **(13E1 review)** W59 | matrix with Hydration Coach on, including W59 on the minified build; R-W6 accepted or rejected again at Gate 13I |
| Q13 | P | **Lock-screen and hub privacy**: home screen only; counts and "Water" only; no "+1" anywhere but an unlocked home screen | P8 | A8, A9 | OxygenOS launcher (physical, 13H, **required**) |
| Q14 | P | **Zero network** | P12 | W23 | per step on the release build |
| Q15 | O | **Battery and background limits**: tap to commit within the broadcast's time limit with margin from a cold process; no wake-up, job, foreground or expedited work, or exact alarm; behaviour under standby buckets and the cached-app freezer recorded | P3, P11 | source test: no service, job or alarm besides the midnight alarm; **(13E1 review)** W55, W56, W58 | `batterystats`; the first cold tap after an update on the minified build (W55); OEM battery manager, freezer and timing on the phone (physical, 13H) |

**Verdicts at Gate 13E1** (for the interactive path only; the
read-only widget has its own verdict, § 9.3):

- **GO** (build the interactive path in 13E3): every Q criterion is PASS
  at stage E on the emulator, and the owner has approved:
  - G7a, a replay mechanism that meets RG (S3 recommended, or S4 with
    its schema approval);
  - G7b, uncertain outcomes and marker ownership.

  The probe exercises the approved mechanism. The render version alone
  can't pass Q4: P21 is expected to show the reuse.
- **NO-GO**: any Q criterion FAILs or can't be shown at stage E, G7a
  approves no mechanism that meets RG, or G7b isn't approved. The owner
  chooses the labelled fallback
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

**(13E1 review)** Further conditions on shipping:

- Every regression requirement of § 11.1 is PASS at its I and R stages.
- R-W6 (an interrupted reconciliation can leave no reminder pending) and
  R-W11 (force-stop doesn't disable the widget) are operational risks,
  not data-integrity risks. Interactive logging ships only if the owner
  accepts them **again at Gate 13I**, given the W58 and W59 results on
  the release-stage build. Their acceptance at Gate 13E1 (E14, E15)
  covers building only.

## 10. Qualification matrix (13E2, 13E3, 13H)

Stages I and R of § 9.3 and § 9.4. Every "phone" cell is **NOT RUN**
until the owner authorizes that device, and is recorded as NOT RUN,
never as PASS. **(13E1 review)** "Phone" cells are stage R only (13H;
the signed upgrade in 13I, § 9.1). The 13E2 and 13E3 gates use the
emulator cells. Rows marked § 11.1 are the 13E1 regression
requirements.

| Area | Cases | Where |
|---|---|---|
| App state | app open; background; process killed; force-stopped; after reboot. **§ 11.1:** force-stopped with a current, a consumed, a superseded and a cancelled token held, and data cleared with a held token (W58) | emulator; phone (authorized, 13H) |
| Instances | one; several of each widget; both widgets together; taps alternating between instances of one render. **§ 11.1:** an instance removed with its PendingIntent held; removed while its command is queued, held before its marker, and after its marker (W51–W53) | emulator |
| Taps | single; rapid (10 in 3 s) on one render; taps each after an update; concurrent with Today's "+" | emulator; phone (authorized, 13H) |
| Replay | the tapped token sent again before and after the update; a recurring render version (V1–V3); superseded views under the chosen flag; after midnight, Restart, restore, deletion, a data clear and a Today change | emulator (test harness) |
| Faults | K1–K8, F1–F5 and X1–X3 of § 6.6 on the minified build. **§ 11.1:** the guard with the main thread blocked past its deadline (W55); the guard, then the freezer or a kill (W56); K7 in the scheduler's cancel-to-schedule window (W59); marker deletion and replay traced across all of them (W57) | emulator |
| Day | midnight with app closed and open; time zone change; clock rollback. **§ 11.1:** midnight with an unresolved marker (W44); a time zone change into the next and the previous date (W45); a clock rollback, and forward then back (W46); a command held across midnight (W47); a snapshot generated on another date, a future entry, a missing Water stamp (W48–W50); the time-change re-render (A16, A17) | emulator |
| Data | restore (formats 1–4/5); Restart; deletion; Cancel Setup | emulator |
| Update | **§ 11.1:** an app update not yet launched: a headless tap leaves `needsUpdate`, kept across launcher updates, the midnight alarm, time changes and a reboot (W54) | emulator; the signed upgrade rehearsal (13I) |
| Lifecycle | Pause scheduled, paused, Resume; Minimum Day on / off; Seasonal before join; completed; ended | emulator |
| Water | absent; off today; renamed; custom "Water" present; goal reached; Perfect Day by a widget glass | emulator |
| Reminders | Hydration Coach on: re-plan after a widget log; nothing left at the goal; recovery after K7 / F2. **§ 11.1:** the pending list old, new or empty after K7, never corrupt, and restored by the next reconcile; the widget uncertain until a safe refresh (W31, W59) | emulator |
| Security | shell and test-app intents; malformed extras; exported audit | emulator, CI |
| Launchers | Pixel Launcher (API 34, 36); OxygenOS launcher (the owner's OnePlus, authorized) | emulator, phone |
| API | 24 or 26 (if available), 31, 34, 36 | emulator |
| Accessibility | TalkBack labels, 48 dp, font scale 1.3× and 2×, display size, dark / light wallpaper contrast | emulator; phone (authorized, 13H) |
| Privacy | lock screen / hub; no backup of the snapshot or the marker (`bmgr` local transport) | emulator; OxygenOS phone (authorized, 13H; required for interactive logging, § 9.4) |
| Network | zero bytes per step | emulator |

## 11. Acceptance criteria

**Arc Progress (13E2)**

| # | Criterion |
|---|---|
| A1 | The snapshot is a pure function of the stored data and `T`; a test compares every field with Today's read model for generated Arcs (rolling, seasonal, late join, paused, ended, completed, Minimum Day) |
| A2 | Day titles equal `dayTitle(positionOn(date))` for every horizon date, including across a scheduled pause |
| A3 | No entry for `T` → stale text, never counts; a marker → today's count replaced by "Open NextRep to update" (**(13E1)**: any date; a marker dated before `T` is no longer ignored) |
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
| A15 | Every snapshot write and deletion goes through the coordinator's serial jobs (M1, M2, M9, M10): a slow build never overwrites a newer snapshot, and Dart never writes the file |
| A16 | **(13E1 review) Time and time zone changes re-render.** Recommended in 13E1 but not probed. `ACTION_TIME_CHANGED` and `ACTION_TIMEZONE_CHANGED` trigger a render of every instance from the existing snapshot, with no write and no deletion of either file (M6). After a clock rollback before `generatedOn`, the next render is stale, never the later-dated entry. After a time zone change it shows the new local date's entry, or stale. Proven on the emulator (API 24 or 26, 31, 34 and 36), whichever receiver is chosen ([PHASE_13E1.md § 23](PHASE_13E1.md#23-final-proposed-component-inventory)). The receiver is covered by the exported-component allowlist and the exact count (A13). In 13E3 the Water widget follows the same rule and also hides "+1" (W45, W46) |
| A17 | **(13E1 review) Date boundaries on the Arc widget.** JVM tests over the renderer, and the emulator, cover: midnight with the app closed (the next entry, or stale); a time zone change into the next and the previous date; a clock rollback before `generatedOn` (stale); and the clock moved forward then back (each render shows the entry for the displayed date, never an earlier render's "today"). With a marker present, dated today or any earlier date, today's count stays "Open NextRep to update" across all of these until a recovery publish. 13E2 uses a fixture marker, because markers are written only from 13E3. 13E3 repeats the tests with real markers (W44) |

**Quick Hydration (13E3, if GO)**

| # | Criterion |
|---|---|
| W1 | One tap logs exactly one glass through `HabitTrackingService.perform` |
| W2 | Ten taps on one render, faster than the update, commit exactly one glass; ten taps each made after the widget updated commit ten glasses or stop at the target; the stored value always equals the committed commands; nothing is shown as logged without a commit |
| W3 | Widget and Today taps interleaved: the final value equals the number of accepted increments, capped |
| W4 | The widget shows a new value only from a snapshot rebuilt from the database after the commit |
| W5 | Every rejection (no Arc, setup, paused, ended, completed, new day, other Arc, Water off, Water absent, goal reached, version mismatch, a token not current, a marker present) logs nothing and shows the state, the failure text or (version mismatch, token, marker) only the stored value |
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
| W21 | No command is retried, re-queued, persisted for later execution, or run again after a timeout, hand-over or process death (source test and the kill and fault tests of W28–W34 and W37) |
| W22 | Works with Hydration Coach off |
| W23 | Zero network |
| W24 | TalkBack: "+1 glass" labelled "Log one glass of water, 3 of 8 today"; result readable after the update; the uncertain and "Glass logged" states are spoken in full |
| W25 | The same PendingIntent sent 1, 5 and 20 times (test harness), before and after the re-render, commits at most one glass per render token; refused sends write nothing and claim nothing |
| W26 | Taps on two instances of one render commit one glass; both instances then show the stored value |
| W27 | A version mismatch (Today changed Water, or an earlier widget command committed) writes nothing, republishes from the database, and shows neither "logged" nor "failed" |
| W28 | K1–K3: nothing stored; K2–K3 render uncertain, never "failed"; after recovery the stored value shows with a new token. After K1, a tap on the next render logs one glass (the token wasn't consumed); after K2–K3 a send of the tapped token is refused (consumed), and a tap on the recovered render logs one glass |
| W29 | K4–K6: exactly one glass stored; never "Couldn't log"; uncertain until recovered; a send of the tapped token afterwards commits nothing |
| W30 | F1 (snapshot write error after a commit): "Glass logged · Open NextRep to refresh", no count, no "+1", marker kept; the next coordinator job clears it with the stored value |
| W31 | **K7 and F2** (reminder reconciliation interrupted or failing after a commit; **(13E1 review)**, C8). The glass stays committed: one glass stored and its XP once. Nothing shows "Couldn't log" or any other failure. The increment isn't retried or replayed, and the consumed token is refused. The widget shows the published value **only once the launcher has received that render**. A test kills the process after the publish and before the render reaches the launcher. It asserts that the instance keeps "Logging…" or the uncertain text, with no "+1", until the next render, and that this render shows the stored value. The test doesn't require a logged display that the launcher never received. The next reconcile (launch or resume) makes the pending list equal the plan computed from storage, compared id by id. The list is never corrupt or unparseable |
| W32 | The uncertain state hides "+1", names no failure and only opens NextRep; **(13E1)** a marker of any date keeps today uncertain until recovery |
| W33 | A marker write failure refuses the command before the transaction; nothing is stored |
| W34 | A1 only: a hand-over without a reply is an unknown outcome; its job stays open until that engine reports or is destroyed, and the command never runs in another engine |
| W35 | **ABA.** After a widget commit, a consumed render version is brought back by V1 (three writes in one second, fake clock), V2 (clock set back to the version's second, then Today "−") and V3 (a restore with kept ids). The consumed token sent again commits nothing; a companion test shows that the version check alone would have accepted it |
| W36 | **Stale tokens.** Under the chosen flag, a superseded view's token delivers nothing (`FLAG_CANCEL_CURRENT`) or the newest extras (`FLAG_UPDATE_CURRENT`, with the replaced extras asserted), and either way at most one glass per token. Tokens from before midnight, Restart, restore, deletion and a data clear write nothing |
| W37 | **Error classification.** Errors before the first write → O2 ("Couldn't log a glass", nothing stored). Errors at or after the first write, at `COMMIT`, or a lost or late engine reply → O6: never "Couldn't log", never repeated, the stored value after the read once the transaction ended |
| W38 | **Refresh during a command.** Publish requests from launch, resume, pause, `arcRefreshProvider`, `arcResolutionProvider`, `arcsChangedProvider` and midnight, issued while a command is held at each point from its marker to its deletion, run only after the command's job ends. They never delete its marker, and the widgets stay uncertain meanwhile; the final snapshot equals storage |
| W39 | A marker is deleted only by a job that published a snapshot built from a read made in that job after the marker's transaction ended (event-order trace). Every publish that deletes a marker carries a new token, and a P job that deletes one reconciles reminders |
| W40 | **Stale views during uncertainty.** Any token delivered while a marker exists (**(13E1)**: any date) opens no transaction, recovers from storage and writes nothing |
| W41 | **Publication order.** A slow snapshot build overlapped by a command and a Today commit never overwrites the newer snapshot (delayed builder) |
| W42 | Invalidations requested during a command run after its job; afterwards no old token or session id writes |
| W43 | Providers, launcher updates and the midnight alarm never write or delete the snapshot or the marker (JVM test over the provider) |
| W44 | **(13E1 review) Marker across midnight.** A command dies after `COMMIT` (K4), leaving a marker dated D. After midnight, with no app launch, every D+1 render (the alarm, a launcher update, a reboot's update) shows today uncertain on both widgets, with no "+1". The consumed token, sent again, is refused (`markerPresent`) before any transaction. Only a recovery job deletes the marker, after publishing the stored value with a new token. The consumed token is then refused (`tokenNotCurrent`). Exactly one glass is stored, dated D |
| W45 | **(13E1 review) Time zone change.** Changes into the next and the previous local date, with and without a marker. No "+1" unless `generatedOn` equals the new local date and today's entry is stamped. **(re-probe, corrected)** A held token for the old date writes nothing. It is refused `tokenNotCurrent` before any marker if a publish has rotated it (D2′). If it is still the current token, it is refused `staleDay` after its marker, which consumes it (D2). `notGenerationDate` applies only to D1 (§ 6.4.1). A marker of any date keeps today uncertain. The re-render follows the change (A16) |
| W46 | **(13E1 review) Clock rollback, and forward then back.** After a rollback before `generatedOn`: stale, no "+1", and a held token refused without a write. With the clock forward by one or more days: no "+1" from a future entry, and nothing written for a future date. With the clock back to the true date: the current render offers "+1" and logs one glass, on that date only. No progress row is ever written for a date other than the command's `date`, which equals the device's date as read by the in-transaction check. **(re-probe, corrected)** It is not "at the commit": a date change between that check and `COMMIT` commits for the validated date (D4, § 6.4.1). The test covers D4 with a latch |
| W47 | **(13E1 review) A command spanning midnight.** A command's marker is written on D, and a test latch holds the command before `BEGIN` until after midnight. The transaction refuses it (`staleDay`) with no write. Its marker blocks every other command until recovery, and the recovery publishes with a new token. Nothing retries the command on D+1 |
| W48 | **(13E1 review) Render gating (condition B).** "+1" is rendered only when `generatedOn` equals the device's local date and today's Water entry has a non-null `stamp`. A snapshot generated on another date offers no "+1": an earlier date (midnight with the app closed) or a later one (after a rollback). Entries for later dates are display-only on both widgets. Covered by JVM tests over the builder and on the emulator |
| W49 | **(13E1 review) Receiver gating (condition B).** A command whose `date` differs from the snapshot's `generatedOn` is refused (`notGenerationDate`) before any marker. Nothing is written, no marker exists and the token isn't consumed, so a later tap on the current render logs one glass. **(re-probe, corrected)** This is case D1 of § 6.4.1. A genuine render can't produce it ("+1" carries `date = generatedOn`), so the test sends extras inconsistent with the snapshot through a debug harness. Midnight with the app closed, a time zone change, a moved clock and a launcher holding an earlier render's token are D2 and D2′ cases (W45–W47), not D1 |
| W50 | **(13E1 review) Missing Water stamp.** Today's entry with a null or absent `stamp`, as distinct from `0` (no row yet), offers no "+1". A command without a valid stamp is dropped by H2. Nothing is written |
| W51 | **(13E1 review) Removed instance, binding check (H2).** A removed instance's PendingIntent is sent after `onDeleted`, from a holder that kept a copy as a launcher might. It is dropped by H2, because its `widgetId` isn't bound to the Quick Hydration provider: no job, no marker, the token not consumed, nothing written. Tested with the binding check alone (M8 disabled in a test build) and with both |
| W52 | **(13E1 review) `onDeleted` cancellation (M8).** `onDeleted` cancels the "+1" PendingIntent of every removed instance, so a send returns `CANCELED`. It cancels only those: the remaining instances' tokens still deliver and commit once |
| W53 | **(13E1 review) Removed between receipt and execution** (§ 6.5). An instance removed while its command is queued, or held before its marker: the job's binding check refuses the command (`widgetNotBound`) before the marker. Nothing is written, and the token isn't consumed. An instance removed after its command's marker was written: the command completes or is recovered under § 6.6, with at most one glass and no repeat, and the remaining instances re-render. A source test and an event-order trace show that no C job reaches a marker without the job-start binding check |
| W54 | **(13E1 review) Persisted `needsUpdate` (H9).** After a headless start on an un-migrated file, the withdrawn snapshot (`renderToken` empty, `blocked: needsUpdate`) keeps both widgets on "Open NextRep to finish updating", with no "+1". This holds across every later render: a launcher update, a resize, the midnight alarm, a time change (A16) and a reboot's `APPWIDGET_UPDATE`. A command meanwhile is refused with no migration and no write. Only the app's normal launch, after its migration, publishes normally (extends W16) |
| W55 | **(13E1 review) Worker-thread guard.** A source test shows that the `goAsync()` guard runs on its own thread, never on the main looper. A test hook stalls engine creation so the main thread stays blocked past the guard's deadline. The guard still finishes the broadcast before the 10 s limit, with no "bg anr". The job continues, and its marker covers the outcome. At R: the first cold tap after an update, on the minified build |
| W56 | **(13E1 review) Guard, then freezer or kill.** The guard finishes the broadcast while the job still runs. Freezing the process, then unfreezing or killing it, leaves: the marker in place; both widgets uncertain, with no "+1"; no failure and no logged claim; nothing repeated after unfreezing or in the next process; and recovery from storage by the next job (M5) |
| W57 | **(13E1 review) No premature marker clearing, no replay.** Across W44–W56, W58 and W59, an event-order trace shows two things. First, a marker is deleted only by M4's recovery publish: never by a render, the midnight alarm, a time change, `onDeleted`, the `needsUpdate` render, the guard, unfreezing or a process restart. Second, no command is retried, re-queued or run again (extends W21, W39 and W43) |
| W58 | **(13E1 review; re-probe) Force-stop and data clear** (§ 6.8), with the PendingIntents held by a separate host, so that the holder survives. **After `am force-stop`:** the current, unconsumed token logs **at most one** glass, exactly one where the platform delivers it. Where the platform cancels it (API 36), nothing is delivered, and the next render offers a working "+1". A consumed token (marker outstanding, and after recovery), a superseded, a cancelled and a removed instance's token write **nothing**, whether `CANCELED` by the platform or delivered and refused. **After `pm clear`:** every held token writes nothing, including a delivered current one (no snapshot means no current token). Restoring a backup revives no old token, and a new render's token logs one glass. The test records, per token, whether the platform delivered it and the token the receiver got. No test passes because of the stopped state or a platform cancellation alone: each token class is also refused when delivered. Run on API 24 or 26, 31, 34 and 36 |
| W59 | **(13E1 review) Reminder fault injection.** This uses the same fault-injection mechanism as W28–W34: test-only, never product behaviour. A process death is injected between the scheduler's cancel and its schedule, in a cold widget command and in the app's cold launch. Afterwards: the pending list is the old plan, the new plan or empty, never corrupt; the glass stays committed; no failure is shown; nothing is retried; and the widget stays uncertain until a safe refresh, if its render didn't reach the launcher. The next reconcile restores exactly the plan computed from storage, compared id by id. Run at I (a test scheduler, and the emulator) and at R (the minified build). The result informs the R-W6 decision at Gate 13I |

### 11.1 Regression requirements from 13E1 (13E1 review)

Each correction and observation that 13E1 drove into this spec, with
its production requirement. Every row is **mandatory**. It passes at its
implementation gate (I) and again at release qualification (R: the 13H
matrix on the minified build, 13I's signed candidate). The E column is
the feasibility evidence only. It never replaces the I and R tests, and
"NOT RUN" there means that the I test is the first proof.

| # | Requirement | E (13E1 evidence) | I: criteria (gate) | R |
|---|---|---|---|---|
| RR1 | An unresolved command marker across midnight keeps today uncertain and refuses every command until a recovery publish rotates the token (C7 withdrawn) | condition A1: the approved rule FAILED 3 of 3; the correction passed 3 of 3 | A17 (13E2, fixture marker); W44 (13E3) | 13H matrix, minified |
| RR2 | Time zone changes: "+1" only for `generatedOn` = the new local date; held tokens write nothing (**(re-probe)** refused before the marker if rotated, otherwise after it by `staleDay`: § 6.4.1) | condition A2 (both rules observed) | A16, A17 (13E2); W45 (13E3) | 13H matrix |
| RR3 | Clock rollback, and forward then back: no write for a date other than the command's validated date (**(re-probe)** § 6.4.1 D4); no "+1" from a future entry | conditions A3, A4 (the approved rule committed a future-dated glass; the correction passed) | A16, A17 (13E2); W46 (13E3) | 13H matrix |
| RR4 | A command spanning a date boundary is refused in the transaction, and its marker blocks others until recovery | condition A5 | W47 (13E3) | 13H matrix |
| RR5 | Future-dated snapshot entries never authorize interactive logging | condition B, 3 of 3 refused (`notGenerationDate`, harness-direct commands dated D+1). **(re-probe)** D1 12 of 12; D2 with a snapshot for D+1 and for D−1, 12 of 12 refused after the marker (§ 6.4.1) | W48, W49 (13E3) | 13H matrix |
| RR6 | A snapshot whose `generatedOn` differs from the current date offers no "+1" and its commands write nothing (**(re-probe)** `notGenerationDate` before the marker only for D1; a current token of such a snapshot is refused `staleDay` after its marker, D2: § 6.4.1) | condition B | W48, W49 (13E3) | 13H matrix |
| RR7 | A missing Water stamp offers no "+1" | condition B (a future entry without a stamp) | W50 (13E3) | 13H matrix |
| RR8 | A removed widget's PendingIntent is rejected (H2 binding) | removed-widget runs: the approved design committed in every run; the binding check dropped 3 of 3 valid runs | W51 (13E3) | 13H matrix, minified |
| RR9 | `onDeleted` cancels that instance's PendingIntent (M8) | 3 of 3 `CANCELED` | W52 (13E3) | 13H matrix |
| RR10 | A widget removed after receipt but before execution: refused before acceptance; an accepted command completes; no stale delivery bypasses the binding check (§ 6.5) | **NOT RUN** | W53 (13E3) | 13H matrix |
| RR11 | The persisted `needsUpdate` state survives later provider renders (H9) | P6: persisted for the render after the job (3 of 3), then normal after a launch; later renders **NOT RUN** | W54 (13E3) | 13I signed upgrade rehearsal |
| RR12 | The `goAsync()` guard runs on a worker thread | P6: the main-looper guard ANR'd; the worker guard passed 3 of 3 | W55 (13E3) | 13H: the first cold tap after an update, minified; phone timing (physical, 13H) |
| RR13 | Guard completion followed by cached-app freezing or a kill: the marker holds, nothing repeats, uncertain until recovery | X2 (2 of 6 holds froze), HANG records; observed, not induced on demand | W56 (13E3) | 13H matrix; phone freezer (physical, 13H) |
| RR14 | No premature marker clearing and no automatic command replay | § 12 (no repeat in any fault run), P23 24 of 24 | W57, with W21, W39, W43 (13E3) | 13H matrix, minified |
| RR15 | Time-change and time-zone-change re-render | **NOT RUN** (recommended only) | A16 (13E2, must be proven there) | 13H matrix |
| RR16 | Force-stop is never a safety mechanism: behaviour by token (§ 6.8) | P7: the current token, 3 runs (API 24, 26, 31), committed. **(re-probe)** API 31 and 36, real `am force-stop`, external holder: 48 of 48 valid runs. The current token committed at most once (API 31 delivered; API 36 cancelled every PendingIntent). Consumed, superseded, cancelled and removed-instance tokens: 0 transactions. `pm clear`: 6 of 6 valid, old tokens 0 transactions, a new token 1 | W58 (13E3) | 13H matrix; phone (physical, 13H); R-W11 accepted at Gate 13I |
| RR17 | An interrupted reminder reconciliation: the commit stands, no false failure, no retry, uncertain until a safe refresh, and the plan rebuilt by the next reconcile; the pending list old, new or empty, never corrupt | K7 (empty in 1 of 3), K7recoveryEmpty (restored 3 of 3), F2 3 of 3 | W31, W59 (13E3) | 13H matrix, minified; R-W6 accepted at Gate 13I |

## 12. Release audit and documentation changes (13E2)

**(13I-B)** The baseline is 21 components by exact name, 4 exported, 7
permissions; the audit fails if `WidgetActionReceiver` exists, if
`MainActivity` filters on anything but MAIN, or if any name is unexpected
or missing. CI also searches the dex files and `libapp.so` for the
interactive path. The 13E2 text:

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
| G7a | Command semantics (replay) | **S3**: a random render token per render, consumed by the command's marker before the transaction; the marker deleted only after a publish with a new token; at most one commit per token, whatever the clock (RG, § 6.5). The render version is kept as a staleness check only. Rapid taps log one glass per update. No database or backup-format change: one field in two files in `noBackupFilesDir`. Alternatives: S4 (database table, schema v8; separate approval; not recommended). S1 alone doesn't meet RG. If no mechanism that meets RG is approved, or 13E1 can't show it: no direct logging in v1.4.0, the fallback instead | 13A, 13E1 |
| G7b | Uncertain outcomes and marker ownership | the display-only command marker in `noBackupFilesDir`; outcomes unknown unless established (an exception alone isn't a rollback); one serial coordinator owns the snapshot, marker and token; refreshes wait for a command; a marker deleted only after a publish from storage; the receiver refuses commands during an uncertain state; recovery only by reading storage; never an automatic repeat (§ 6.6, § 6.6.1) | 13A, 13E1 |
| G8 | Technology | RemoteViews + AppWidgetProvider in Kotlin; no new dependency | 13A |
| G8a | Headless architecture | probe A2 first, then A1 | 13E1 |
| G9 | Privacy | counts and the fixed "Water" label only; `home_screen` only; no setting in v1.4 | 13A |
| G9a | Snapshot horizon | today + 6 dates | 13A |
| — | Widget Undo | none (use "−" on Today) | 13A |
| — | In-app celebration after a widget log | none | 13A |
