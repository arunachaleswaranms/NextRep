# Phase 13E3 — Interactive Quick Hydration widget (v1.4.0)

**Status: qualified on emulators; independent review corrections F1–F5 and R-W6 done (§ 27); final review concern F1-R disproven, no production change (§ 28); Gate 13E3 APPROVED by the owner for development (§ 29); PR #40 squash-merged as `643f9cc` on 13 Dec 2026, post-merge CI green (§ 30).** Branch `phase/13e3-v1.4-quick-hydration-widget`,
worktree `~/labs/NextRep-13E3`, created from verified `origin/main`
`576a3eb`. Nothing here is a release, a signing or a physical-device
authorization. The governing contract is
[ANDROID_WIDGET_SPEC.md](ANDROID_WIDGET_SPEC.md) revision 5.

## 1. Verified baseline

Verified on 11 December 2026, before any change.

| Item | Expected | Verified |
|---|---|---|
| `origin/main` | `576a3eb30ceb493c98b19a731afa87076178f62b` | same (fetched) |
| PR #39 | merged | merged 2026-12-11 13:18:38 UTC, merge commit `576a3eb`, PR head `3a29176` |
| Merged tree vs final PR tree | identical | `576a3eb^{tree}` = `3a29176^{tree}` = `ac1b00d9…` |
| `f1de0e4` → `3a29176` | docs only | `PROJECT_STATE.md`, `docs/PHASE_13E2.md` only |
| Final PR-head CI | success | [48254469719](https://github.com/arunachaleswaranms/NextRep/actions/runs/48254469719) on `3a29176`: both jobs success |
| Post-merge CI | success | [48790750310](https://github.com/arunachaleswaranms/NextRep/actions/runs/48790750310) on `576a3eb` (push): both jobs success |
| Open PRs | none | none |
| Existing 13E3 branch or worktree | — | none; created fresh |
| Flutter tests | 3,243 | **3,243 passed** |
| JVM tests | 211 | **211 passed**, 0 failures |
| Debug APK | builds | builds |
| Release APK (debug-signed, worktree has no `key.properties`) | 20 components, 4 exported, 7 permissions | `android_component_audit.dart`: **20**, the 4 exported, widget provider as approved; 7 permissions |
| Version / application id / SDK | `1.3.0+4`, `com.nextrep.nextrep`, 24 / 36 | same |
| Schema / backup | v7; writer 4, readers 1–4 | same |
| Latest release | v1.3.0 | v1.3.0, Latest |

The trusted signing checkout `~/labs/NextRep` was used only for
read-only `git` and `gh` queries and `git worktree add`.

## 2. Owner authorization and scope

The Phase 13E3 prompt authorizes the interactive Quick Hydration widget
under ANDROID_WIDGET_SPEC revision 5 and the Gate 13E2 decisions. The
work stays on disposable emulators, with synthetic data and no
production signing. There is no physical phone connection, version
bump, tag, release or publication. Weekly Focus (13F), physical testing
(13H) and the release candidate (13I) are out of scope. No schema or
backup format changes: schema v7, backup writer 4, readers 1–4.

## 3. Architecture and data flow

```
launcher ──tap "+1"──▶ WidgetActionReceiver (not exported, no filter)
                        │ H2: fixed action, exact extras, bound id
                        │ goAsync; guard thread finishes at 8 s
                        ▼
               WidgetCommandCoordinator (one executor, one job at a time)
   C job: marker check (M7) → preflight (bound, token, date, extras)
          → engine (A2, headless if needed) + H9 → preflight again
          → marker written + fsync'd (consumes the token)
          → Dart: HabitTrackingService.perform(water, increment, date,
            sessionId, renderVersion) — H8 checks inside the transaction
          → publish storage with a new token → delete the marker
          → Dart: reminders reconcile, Today re-reads
   P job: publish (launch, resume, pause, Today commit, midnight, …);
          a marker found at its start is recovered (new token, deleted)
   X job: invalidation before a destructive operation
                        ▼
         SerialRenderer: both providers rendered from snapshot.json
```

The only writer of the widget files (`noBackupFilesDir/widgets/`
`snapshot.json`, `command.json`) is the coordinator, through
`AtomicSnapshotStore`: temporary file, write, `fsync`, rename, directory
`fsync`. Kotlin never opens the database. The glass is the same
`perform` call Today makes, so XP, Perfect Day and Minimum Day come
from the same commit (H12).

### 3.1 A2: one shared engine

`NextRepEngine` creates the process's single `FlutterEngine` on the
main thread and caches it. `MainActivity` provides that engine and no
longer destroys it with the activity. A widget command in a process
without an activity starts the engine headless from the coordinator's
worker (`ensureFromWorker`). That start never waits on the main thread.
The headless Dart start (`NextRepRuntime`) runs no UI. It opens the
database only when H9's gate finds the file's `user_version` current,
and otherwise reports `needsUpdate`. A database opened for headless
work refuses to create or migrate. The first activity attach runs the
UI on the same engine. K8 (the A1 hand-over) is **N/A**: there is no
second engine and no hand-over.

### 3.2 H8: eligibility inside the transaction

`ProgressRepository.commitDay` takes a `DayCommitGuard` that runs as
the transaction's first step: Arc, date, Water on, and the render version
`(value, stamp)`. Its reads run inside the transaction (drift routes
them by zone), so a Restart or a Today "+" committed between receipt
and `BEGIN` is seen. `CommitStage` records the first write and the body's
end. An error before the first write is O2 ("Couldn't log a glass"),
and anything later is O6 (unknown). An exception alone never counts as
proof of a rollback.

### 3.3 S3: render tokens and the durable marker

Every published snapshot carries a `renderToken`: 128 bits from
`SecureRandom`, 22 base64url characters. It is set only by the
coordinator, and a builder that sets one is refused. It is kept while
the session, the date and today's Water version are unchanged, and
rotated otherwise. Every publish that follows a command or a recovery
rotates it. "+1" carries `(widgetId, sessionId, date, value, stamp,
renderToken)` in an explicit, immutable
`FLAG_CANCEL_CURRENT` broadcast, request code = the instance id.

A command reaches its transaction only if:
- no marker exists, whatever its date (M7);
- the token equals the current snapshot's;
- its date equals `generatedOn`;
- its extras equal the render's;
- the instance is bound.

The marker is written and `fsync`ed before `BEGIN`, and writing it
consumes the token. It is deleted only after a publish with a new token
succeeded. So one token opens at most one transaction, whatever the
platform delivers (§ 10–§ 12 below).

### 3.4 H1–H14, O1–O6, C1–C8 and M1–M10: where each is built and shown

Kotlin paths are under `android/app/src/main/kotlin/com/nextrep/nextrep/`.

| Items | Implementation | Device evidence |
|---|---|---|
| H1 explicit immutable PendingIntent, request code = id | `widget/QuickHydrationViews.kt` (`getBroadcast`, explicit `WidgetActionReceiver`, `FLAG_IMMUTABLE \| FLAG_CANCEL_CURRENT`) | W19; holder `CANCELED` on supersession (W36) |
| H2 action and extras validation, binding at receipt | `widget/WidgetActionReceiver.kt`, `widget/WidgetCommands.kt` (`WidgetCommand.parse`); the snapshot itself through `widget/StrictJson.kt` | W18 (17 variants, 5 APIs); W51 "not bound" |
| H3 `goAsync`, one coordinator, guard thread | `widget/WidgetActionReceiver.kt`, `widget/WidgetCommandCoordinator.kt` (one executor; C/P/X) | W55, W56 |
| H4 / C1 no repetition | coordinator: no retry, queue or persistence of commands | every K/F/X trace (§ 9–§ 13) |
| H5 / S3 replay guarantee | `widget/AtomicSnapshotStore.kt` (marker `fsync` before `BEGIN`), coordinator token checks | § 7–§ 9, W58 on 5 APIs |
| H6 / R-W2 consecutive taps | a new token per post-commit publish | W2 refreshed taps |
| H7 / H8 stale data, eligibility in the transaction | `lib/domain/progress/progress_repository.dart` (`DayCommitGuard`), `lib/data/drift_progress_repository.dart`, `lib/domain/progress/habit_tracking_service.dart` | W15 (`staleRender` in the transaction), W45/W47 (`staleDay`), X2 |
| H9 headless schema gate | `lib/core/database/schema_gate.dart`, `lib/app/runtime.dart`; persisted `blocked: needsUpdate` | W54 (reboot included) |
| H10 command order (binding again at job start, then marker) | `widget/WidgetCommandCoordinator.kt` | W53 (`widgetNotBound` before the marker) |
| H11 / O2 vs O6 classification | `lib/domain/progress/commit_stage.dart`, `lib/features/arc_widget/quick_hydration_command.dart` | F3 (O2), F4/F5 (O6) |
| H12 XP and Perfect Day from the commit; achievements at the next sync | the same `perform` as Today; no achievement sync in the command | W8, W9 (§ 11.1) |
| H13 no Undo on the widget | no decrement path exists in the receiver or the command | — (by construction; README) |
| H14 Coach-independent | the command never checks reminder settings | W22 (Coach off on 34/31/26/24) |
| O1 refused | coordinator preflight and in-transaction refusals | W18, W49, W53, X1/X3, W36 |
| O2 failed before the first write | "Couldn't log a glass · Open NextRep" | F3, MW (§ 9, § 17.1) |
| O3 committed | publish from storage with a new token | every commit |
| O4 publish failed after commit | "Glass logged · Open NextRep to refresh", marker kept | F1 (§ 9, § 17.1) |
| O5 reminder reconcile failed or killed | the commit stands | K7, F2 (§ 11) |
| O6 unknown | "Open NextRep to check today's Water", recovery from storage | K2–K6, F5, W44, A17 |
| C2 storage first | every display after a command is built from a storage read | traces `C published … token new` after the transaction |
| C3 mark, don't guess | uncertain on both widgets while a marker exists | § 9; A17 (Arc too) |
| C4 explain without inviting a repeat | the three approved wordings | § 17.1 |
| C5 / C8 reminders follow storage; interruption never changes the outcome | `lib/data/local_notification_scheduler.dart` reconcile after commit or recovery | § 11 (ID-by-ID restore) |
| C6 Today re-reads | `arcRefresh` after every command | W11, X1 |
| C7 no expiry by date | any-date marker blocks (M7) | W44, A17 across midnight |
| M1 one owner of the files and tokens | `widget/WidgetJobs.kt`, `widget/AtomicSnapshotStore.kt` (boundary tests) | A15; no other writer in any trace |
| M2 one job at a time; coalesced publishes | coordinator executor | X1: every P after `C end`; `P coalesced` lines |
| M3 / M4 marker owned by its job; deleted only after a publish from storage | coordinator | `recovery published … token new` → `marker deleted` in every recovery |
| M5 across a process death | the first job of a later process recovers | K-kills, W56 kill, A17 launch |
| M6 renders never write | `widget/SerialRenderer.kt` reads only | A16/A17: snapshot and marker bytes unchanged across renders |
| M7 the receiver enforces the uncertain state | C job finding a marker refuses without a transaction | X3 (`markerPresent`), K2–K6 held extras |
| M8 token hygiene | `FLAG_CANCEL_CURRENT`; `onDeleted` cancels | W52, W36 |
| M9 no out-of-order publication | build inside the writing job | W41 (automated), X1 final snapshot = storage |
| M10 13E2 first | P/X jobs unchanged; C added | 13E2 suites green |

## 4. Quick Hydration UI, layouts and states

One widget, "NextRep Quick Hydration" (2×1 target, resizable to 530×300 dp,
home screen only, `updatePeriodMillis` 0, no configuration). Tapping the
card opens NextRep; the separate **"+1 glass"** button (at least 48×48 dp)
logs one glass. Two layouts: **stacked** (label and count above, date, bar
and button below) for about 2×1, and **side by side** for wider cells. At
larger text the decoration (drop mark, then bar) goes first; the button
is never shrunk below 48 dp. Where the button can't fit beside the
essentials, the action is **withheld** (read-only card, the tap opens
NextRep) rather than shrunk.

| State | Status text (exact) | "+1" |
|---|---|---|
| Active | `3 / 8 glasses` (compact `3 / 8`) | yes |
| Minimum Day | `1 / 3 glasses · Minimum Day` | yes |
| Goal reached | `8 / 8 · Goal reached` | no |
| Logging (the tapped instance, until the job's render) | `Logging…` | no |
| Uncertain (a marker exists) | `Open NextRep to check today's Water` | no |
| Committed, publish failed (O4) | `Glass logged · Open NextRep to refresh` | no |
| Failed before the first write (O2) | `Couldn't log a glass · Open NextRep` | no |
| needsUpdate (H9) | `Open NextRep to finish updating` | no |
| Water off | `Water isn't in today's habits` | no |
| Stale (no entry for today) | `Open NextRep to update` + "Updated 8 Dec" | no |
| No Arc / setup saved | `No Arc yet · Open NextRep` / `Setup saved · Open NextRep` | no |
| Paused / not started / complete / ended | `Arc paused today` / `Arc not started` / `Arc complete` / `Arc ended` | no |
| Unavailable (invalid snapshot) | `Open NextRep` | no |

TalkBack: the card reads "NextRep Water. Sat 12 Dec. 3 of 8 glasses
today."; the button reads **"Log one glass of water, 3 of 8 today"** with
the actual values. No token, id, timestamp or other habit appears in any
text or description.

### 4.1 Measured fit (RobotoMetrics, linear text scale)

| Cell (dp) | 1× | 1.3× | 1.5× | 2× |
|---|---|---|---|---|
| 165×95 (API 36 2×1 portrait) | stacked, "+1" | stacked, "+1" | withheld | withheld |
| 294×60 (2×1 landscape) | "+1" | "+1" | withheld, incomplete | withheld, incomplete |
| 346×95 (4×1) | "+1" | "+1" | "+1" | "+1" |
| 165×206 (2×2) | "+1" | "+1" | "+1" | "+1" |
| 142×81 (2×1, Display size Larger) | "+1" | withheld | withheld | incomplete |
| 300×81 (4×1, Display size Larger) | "+1" | "+1" | "+1" | "+1" |
| 134.5×114 (API 26 2×1) | "+1" | "+1" | "+1" | withheld |

"Withheld" keeps the label, count and date in full and drops only the
button: a read-only card whose tap opens NextRep. "Incomplete" is the
last resort, where even the essentials don't fit at that scale. It uses
the most compact style and the shortest wording, with the status
ellipsized (never blank) and no button. **E3-G2 (owner):** accept this
read-only fallback on these cells, or ask for a different layout. The
button is never shrunk.

## 5. Component inventory and release audit

`tool/release/android_component_audit.dart` (run by CI's release job and by
`tool/release/prepare_android_release.sh`) now enforces, on the built APK:

- exactly **22** components: v1.3.0's 19, `ArcProgressWidgetProvider` (13E2),
  `QuickHydrationWidgetProvider` and `WidgetActionReceiver` (13E3). No new
  activity, service, content provider or time-change receiver;
- the unchanged **4** exported components (`MainActivity`, WorkManager's
  `SystemJobService` and `DiagnosticsReceiver`, `ProfileInstallReceiver`);
- the exact **7** permissions (now also in the audit itself, not only the
  separate grep step);
- exactly two widget providers, both receivers, not exported, main process,
  no permission attribute: Arc Progress with `APPWIDGET_UPDATE`, `TIME_SET`
  and `TIMEZONE_CHANGED`; Quick Hydration with `APPWIDGET_UPDATE` only (its
  time-change and midnight re-renders come through Arc Progress's provider
  and the one midnight alarm);
- both infos home screen only (`widgetCategory` 0x1), `updatePeriodMillis`
  0, no configuration activity;
- `WidgetActionReceiver`: a receiver, not exported, main process, no intent
  filter, no meta-data;
- R8 keeps `<init>()` of all three widget receivers (CI and the release
  script).

On the 13E3 release APK (`e12b852` code, debug-signed):

```
Components: 22 (expected 22)
Exported: MainActivity, SystemJobService, DiagnosticsReceiver, ProfileInstallReceiver
Permissions: INTERNET, RECEIVE_BOOT_COMPLETED, VIBRATE, POST_NOTIFICATIONS,
  PACKAGE_USAGE_STATS, WAKE_LOCK, com.nextrep.nextrep.DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION
Widgets: ArcProgressWidgetProvider (3 broadcasts; info res/qu.xml);
  QuickHydrationWidgetProvider (APPWIDGET_UPDATE; info res/vI.xml)
Action receiver: WidgetActionReceiver, not exported, main process, no intent filter
Component audit passed
```

`test/tool/android_component_audit_test.dart` runs the rules against aapt2
dumps of that APK (`test/fixtures/apk_audit/`). Each rule fails its own
mutation (20 tests):

- a third provider;
- a removed provider or action receiver;
- an exported Quick Hydration provider or action receiver;
- the "+1" action in a provider's filter;
- Quick Hydration listening to time changes itself;
- an intent filter on the action receiver;
- the action receiver declared as a provider;
- the action receiver in another process;
- a permission on the action receiver;
- an added or a removed permission;
- an exported library component, or an allowlisted one no longer exported;
- either info on the lock screen, polled or configured.

## 6. Qualification method and builds

All runs use disposable AVDs (`NextRep13E3_API36` emulator-5560,
`NextRep13E3_API34` emulator-5564, `NextRep13E3_API31` emulator-5566,
`NextRep13E3_API26` emulator-5562, `NextRep13E3_API24` emulator-5568), synthetic
Arcs created on the AVD, and an `adb` wrapper that refuses every other serial
(never the physical phone, never another project's emulator). Evidence
stays outside the repository in `~/nextrep-qualification/phase13e3/`
(JSONL records per API, logs, screenshots, the harness and the fault patch).

| Build | Code | Used for |
|---|---|---|
| production debug | `a22a8b5` / `e12b852` (identical app code) | API 36 replay, placement, screenshots; API 34 replay and W58 |
| production debug | `0da0293` (SHA-256 `a9fb1c0bb30d9157…`) | API 36 performance, parity (W8–W12), visual states, W6, TalkBack, later W58; API 31, 26 and 24 replay, W58, § 32 and W18 |
| fault build | `e12b852` + `faults/fault13e3.patch`, then `0da0293` + `fault13e3-0da0293(-v2).patch` | K1–K7, F1–F5, MW, X1–X3, W44–W47, W53, W55, W56, W59; fault-state screenshots; A16/A17 with both widgets (§ 23) |
| release (minified, R8), debug-signed | `0da0293` | minified smoke, zero network, alarms/jobs/bucket (API 34) |

The **fault build** is the branch head plus an uncommitted patch in a separate
detached worktree (`~/labs/NextRep-13E3-fault`). It is never on the branch:
`Fault13E3.kt` and `lib/fault13e3/fault13e3.dart` read a one-shot
`POINT ACTION [s]` file from `no_backup/` (written by `adb root`), delete it,
then kill the process, pause, block the main looper or make the caller fail.
Hooks: K1 before the marker; K2 after the marker and its render, before Dart;
K3 inside `commitDay` after the writes, before `COMMIT`; K4 after the
transaction's reply, before the publish; K5 after the temporary snapshot's
`fsync`, before its rename (only while a marker exists); K6 after the publish,
before the marker's deletion; K7 after the scheduler's cancel-all, before it
schedules; F1 the snapshot write fails while a marker exists; F2 `schedule`
throws; F3 an error before the first write; F4 an error after the writes;
F5 the reply lost (an error after the result) or late (a pause); MW the marker
write fails; W55 the main looper blocked in engine creation or after the
marker. Patch SHA-256s are in `faults/BASE.txt`. § 19 audits the final diff:
no hook, harness or debug path is on the branch.

The **PendingIntent holder** (`holder/`, `com.example.nrhost13e3`, a throwaway
app signed with a throwaway key) is an `AppWidgetHost` bound to Quick Hydration
instances. It captures every `RemoteViews` it receives, keeps each render's
"+1" PendingIntent, and sends any held one on request. That is a real
platform delivery, from another uid, across NextRep's process death,
force-stop and data clear. Its `latest` reports the delivered view (the
card's description and whether that render has "+1"). **App-side** deliveries
of equivalent extras are separate: `am broadcast -n …/.widget.WidgetActionReceiver`
from the root shell, which bypasses the platform's export check, so only
NextRep's own checks decide. Records name which one each step used.

## 7. Replay qualification (§ 29)

| Case | API 36 | API 34 | What happened |
|---|---|---|---|
| W25 one, five and twenty sends of one held PendingIntent, before and after refresh | PASS | PASS | 1 commit for each held render; after the refresh every send `CANCELED`; the same extras app-side `tokenNotCurrent` |
| W2 ten sends in 3 s of one render | PASS | PASS | 1 `sent`, 9 `CANCELED`; 1 commit |
| W26 two instances, one token | PASS | PASS | distinct PendingIntents; A committed; B `CANCELED` by A's post-commit render; 1 commit |
| W36 superseded token | PASS | PASS | after a Today write rotated the token: the held PendingIntent `CANCELED` ×3; its extras app-side `tokenNotCurrent`; no write |
| W51/W52 removed instance | PASS | PASS | the removed instance's PendingIntent `CANCELED` (onDeleted); its extras app-side dropped at receipt ("not bound", H2); the survivor logs 1 |
| W35 V2 clock rollback ABA | PASS | — | after the held render committed, the clock set back to its stamp's second and Today's "−": the snapshot's `(value, stamp)` equals the consumed render's (a version-only check would accept it); the held extras refused `tokenNotCurrent` |
| W58 (§ 30) | see § 8 | see § 8 | |

Invalid runs (not counted, recorded with the reason):
- the first W36: the "supersession" never happened, because a pause publish cancelled the held PendingIntent first;
- the first W58 restore: `bmgr backupnow` on the debug build failed with "Transport quota exceeded" (the 115 MB `kernel_blob.bin`). The restore is re-run with a root copy of the same database, identical ids, values and stamps;
- one W58 V3: the harness sent a PendingIntent that its own refusal's render had replaced;
- the first K2 and F3: harness view checks, both fixed (§ 9).

## 8. W58: force-stop and app data clear (§ 30)

| Token held by the holder | API 36 | API 34 |
|---|---|---|
| Current, unconsumed, across `am force-stop` | platform `CANCELED`; its extras app-side committed **once**; a relaunch's new "+1" logs once | platform **delivered** (process started for the broadcast) and committed **once**; its extras app-side then `tokenNotCurrent`. 3 of 3 runs |
| Consumed (committed, recovered) | `CANCELED`; app-side `tokenNotCurrent` | `CANCELED`; app-side `tokenNotCurrent` |
| Consumed with an outstanding marker | K2–K6 (§ 9): `markerPresent`, recovery publishes with a new token, never executed | — (fault build, API 36) |
| Superseded | (W36) | `CANCELED`; app-side `tokenNotCurrent` |
| Removed instance | (W51) | `CANCELED`; app-side dropped "not bound" |
| After `pm clear` | platform delivered; process started; `noSnapshot`; extras app-side `noSnapshot`; no database | same |
| Restore (same database, identical ids, values and stamps) | the held PendingIntent `CANCELED`; extras `noSnapshot` before launch; after the launch the snapshot's version **equals** the held one's, with a new token; the held extras `tokenNotCurrent`; the fresh "+1" logs once | same |

Force-stop is not a safety barrier: API 34 delivered the current token after a
force-stop, API 36 cancelled it. Either way it logged at most one glass, and
every refusal of an old, consumed, superseded or removed token came from
NextRep's own checks, shown separately by app-side delivery.

## 9. Fault injection (§ 31), API 36

K8 is **N/A**: architecture A2 has one engine and no hand-over (§ 3.1).
Every run is a cold command: the process is killed, then the holder sends the
held "+1". After the fault: the held PendingIntent is sent again, its extras
are delivered app-side twice, and a fresh render's "+1" is sent.

| Point | Runs | Stored after the fault | Marker | Tapped instance's view | Held token afterwards | Fresh "+1" |
|---|---|---|---|---|---|---|
| K1 | 3/3 PASS | unchanged | none | "Logging…" (no "+1") | not consumed: its extras commit **once**, then `tokenNotCurrent` | logs 1 |
| K2 | 3/3 PASS | unchanged | durable | "Logging…"; other instances uncertain | `markerPresent` (recovery: stored value, new token, marker deleted), then `tokenNotCurrent` | logs 1 |
| K3 | 3/3 PASS | unchanged (a hot `-journal` left by the kill; rolled back at the next open) | durable | "Logging…" | as K2 | logs 1 |
| K4 | 3/3 PASS | one glass; at 7→8 its 15 XP once | durable | "Logging…", never "Couldn't" | as K2 | logs 1 (goal reached in run 1) |
| K5 | 3/3 PASS | one glass | durable | "Logging…" | as K2; `snapshot.json` byte-identical to before, `snapshot.json.tmp` left | logs 1 |
| K6 | 3/3 PASS | one glass | durable (the snapshot already new, token rotated) | "Logging…" | as K2; the recovery rotates again | logs 1 |
| F1 | 3/3 PASS | one glass | kept | "Glass logged · Open NextRep to refresh" (no count, no "+1") | `markerPresent` → recovery, then `tokenNotCurrent` | logs 1 |
| F3 | 3/3 PASS | unchanged | deleted after the republish | "Couldn't log a glass · Open NextRep", no "+1" | `tokenNotCurrent` (rotated) | after opening NextRep: logs 1 |
| F4 | 3/3 PASS | unchanged (drift rolled back) | deleted after the publish | the stored value, never "Couldn't" (O6 read from storage) | `tokenNotCurrent` | logs 1 |
| F5 lost reply | 3/3 PASS | one glass | kept (`Lost`) | "Open NextRep to check today's Water" | `markerPresent` → recovery, then `tokenNotCurrent` | logs 1 |
| F5 late reply (8 s) | 3/3 PASS | one glass | deleted after the publish | uncertain after the 4 s soft deadline, then the stored value | `tokenNotCurrent` | logs 1 |
| MW marker write fails | 3/3 PASS | unchanged, no transaction | none | "Couldn't log a glass · Open NextRep", no "+1" | not consumed: commits once, then `tokenNotCurrent` | logs 1 |

No run executed a command twice, and no recovery re-ran one. Every recovery
was a publish from storage with a new token, followed by the marker's deletion.

**Defect found and fixed (`0da0293`).** The first F3 run showed that "Couldn't
log a glass · Open NextRep" outlived opening NextRep. A notice was cleared
only by a publish with a new token, and a launch with an unchanged Water
version keeps the token. So the card stayed read-only until Water or the date
changed. A publish for the app's launch or resume now ends the notice. Other
refreshes keep it, so "+1" never appears beside a failure the user hasn't
looked at (C4). JVM test `aNoticeEndsWhenTheUserOpensNextRepEvenWithTheTokenKept`.
F3, F4, F5 and MW were re-run on the fault build of `0da0293`. F1 and K1–K6
ran on the `e12b852` fault build; the fix doesn't touch their paths (a
recovery always rotates the token).


## 10. Concurrent requests during a held command (X1–X3)

| Case | API | Runs | What happened |
|---|---|---|---|
| X1 publish request during a command held at K2, K4 or K6 (20 s pause) | 36 | 9/9 PASS (3 per point; requests: the app's launch, or Today "+" then home, whose trace also carries `pause` and `arcRefresh`) | the held instance stayed "Logging…" and the others uncertain, with the marker intact, throughout. Every P job started after the C job's end. The final snapshot equals storage, the marker is gone, and the held token is then `tokenNotCurrent`. Totals: launch runs 3→4; Today runs at K4/K6 3→5 (Today's glass and the widget's). At K2 the Today commit landed first, so the widget's transaction refused `staleRender` (H7/H8 inside the transaction) and wrote nothing: 3→4, Today's glass only. That run is also W15 evidence on the device |
| X2 invalidation (Restart) during a held command | 36 | 3/3 PASS (§ 10.1) | the Restart's X job ran after the held command's C job; the held glass landed on its own (old) Arc; the new Arc has no Water row; the old render's token refused twice |
| X3 a superseded view's token delivered while a marker exists | 34 | 3/3 PASS (plus 1 earlier PASS) | a Today "+" superseded render A. Render B's "+1", sent by the holder, was killed at K4 (committed, marker durable). A's extras were then delivered app-side (the platform cancels a superseded PendingIntent, W36): refused `markerPresent` before any transaction. The recovery published with a new token and deleted the marker. A again: `tokenNotCurrent`. One glass from the widget (B's) |

Invalid X runs: two X3 trials sent a render that a pause publish had already
replaced (`CANCELED`, the fault never reached). The harness now waits until no
newer render arrives before taking "+1".

### 10.1 X2: Restart while a command is held

Fault build of `0da0293`, API 36. The held "+1" is sent cold and held at K2
for 25 s (marker durable, before Dart). During the hold the harness opens
NextRep and goes More options → Edit habits → "Restart with this setup",
types RESTART and confirms, as a user would.

| Trial | Order in the trace (device clock) | Water rows after | Sessions | Old render's token, delivered twice app-side | Final card |
|---|---|---|---|---|---|
| 1 | `X queued (restart)` 409.944 while held; `C end: committed` 412.543; `X start (restart)` 412.648; `X deleted; hold on`; `P deferred: invalidation hold`; `hold released (restart)` | old Arc 3→4; new Arc none | 1 → 1, 2 | `tokenNotCurrent`, `tokenNotCurrent` | new Arc, "0 of 8", "+1" |
| 2 | C end 048.617 → X start 048.715 | old Arc 3→4; new Arc none | +1 | `tokenNotCurrent` ×2 | new Arc, "+1" |
| 3 | C end 151.955 → X start 152.056 | old Arc 0→1; new Arc none | +1 | `tokenNotCurrent` ×2 | new Arc, "+1" |

The X job never overlapped the held command (M-ordering): the Restart's
invalidation waited for the C job, deleted the snapshot, held publishes until
the Restart committed, and then published the new Arc with a new token. The
held glass belongs to the Arc its render was for. It never moved to the new
Arc, and the new Arc's day starts at 0.

Recorded, not counted:
- trial 1 was first judged FAIL because the harness's trace filter dropped
  X-job lines. It was re-judged PASS from the raw logcat (record
  `verdictCorrection`);
- two early attempts at trials 2–3 hit harness faults: `water()` met two
  sessions' rows for one date, and the harness waited on the "Your new Arc
  has started" page. They are recorded INVALID; one of them had pressed
  Restart, which is why the session ids run higher.

## 11. Reminder parity and interruption (K7, F2, W59)

The commit's reminder step is the same `reconcile` Today uses: after a widget
commit or an unknown outcome, the hydration plan is recomputed from storage.
Evidence on API 36 (fault build of `0da0293`; Hydration Coach Balanced 8–8,
daily reminder and evening reflection on). Each run compares:
- the notification plugin's pending list (ids);
- the alarms AlarmManager actually holds for its receiver (`dumpsys alarm`);
- the plan a second, clean reconcile computes.

| Case | Runs | Stored | Pending list after the fault | Alarms after the fault | After the next reconcile | Held token |
|---|---|---|---|---|---|---|
| K7, cold widget command: kill after cancel-all, before scheduling | 3/3 PASS | one glass (committed before the reminder step) | the old list (54 ids; the plugin's prefs not yet rewritten) | **0**: cancel-all ran | 53 ids and 53 alarms (the glass moved the plan by one nudge, id 301), identical to a clean reconcile | `tokenNotCurrent` |
| F2, cold widget command: `schedule` throws | 3/3 PASS | one glass | 54 | 54 (the failure came before cancel) | 53 = 53 = the clean plan | `tokenNotCurrent` |
| W59, app cold launch: kill after cancel-all | 3/3 PASS | unchanged | 53 | **0** | 53 ids, 53 alarms, = the clean plan | (a fresh render's "+1" commits) |

So an interrupted reconcile can leave the pending list old or the alarms empty,
never a wrong glass. Reminders stay missing only until the next reconcile, the
app's next launch or resume, or the next widget commit. The commit is never
undone or repeated for it.

**R-W6 (owner risk, unchanged):** with no reconcile between, the user can go a
day without hydration reminders after such a kill. The production result: the
window is real (K7, W59: 0 alarms). It closes at the next launch, resume or
widget commit, and nothing restores it earlier. Physical and minified K7/W59
remain 13H/13I obligations (E3-G7).

### 11.1 Parity with Today (W8–W12)

`parity.py` logs the same 7 → 8 glass twice on the same day state: once from
the widget (holder send, cold process), once from Today's "+" (the control).

| Check | API 36 (Hydration Coach on) | API 31 (Coach off) |
|---|---|---|
| Ledger row | widget and Today identical: `habitCompleted\|15\|water\|<date>\|habit_completed:water:<date>` | identical |
| Achievement stored by the command (W9) | none: the headless command doesn't sync achievements | none |
| First launch after the widget glass | — | "ACHIEVEMENT UNLOCKED · First Rep" shown once and `first_rep` stored; the second launch shows nothing (2 PASS + 3 PASS on reruns; § 25 notes the first run) |
| Sound (W10) | widget: no `soundPlays`, no activity started; Today: `iceCrystal.habit: PLAYED` | same |
| Hydration plan (W12) | today's pending nudge (id 303) removed after the glass that reached the goal; days 1–6 (311–363) unchanged = a reconcile with nothing after the goal | coach off: no reminder work |
| Minimum Day (W6) | "1 of 3 … Minimum Day" → two widget glasses → "3 of 3 · Goal reached · Minimum Day", no "+1" (§ 17.1) | — |

Hydration ids are `300 + 10 × day offset + slot`, so 300–304 are today's.

## 12. Lifecycle: removal, needsUpdate, guards and the freezer (W53–W56)

| Case | API | Runs | What happened |
|---|---|---|---|
| W53 removed while queued (A held at K1 14 s; B queued on another instance, then B's instance removed) | 34 | 3/3 PASS | A committed once. B's job: refused `widgetNotBound` before any marker, token unconsumed. The survivor updated |
| W53 removed after durable acceptance (held at K2; its instance removed) | 34 | 3/3 PASS | the accepted command completed once and published. The surviving instance updated. No repeat |
| W54/W16 persisted needsUpdate (`user_version` lowered by one, as an installed-but-not-launched update) | 34 | 1 PASS (fault build, no hook armed; 2 harness-invalid runs recorded) | the cold command ended before any marker (`needsUpdate` at 3.3 s in run 3; `engineUnavailable` in the counted run). The held token was refused `needsUpdate`: snapshot withdrawn (`renderToken ""`, `blocked: needsUpdate`). Every later render said "Open NextRep to finish updating" with no "+1": the launcher update, a time change and a **reboot**. Database bytes and `user_version` unchanged throughout: no headless migration. Only the app's launch after the version was put back published a token and returned "+1" |
| W55 main looper stalled in engine creation (14 s) | 36 | 3/3 PASS | the worker's 3 s engine wait ended the job `engineUnavailable` before the marker. The broadcast finished at about 3 s, no ANR. "Couldn't log a glass". The held token is unconsumed and committed once afterwards |
| W55 main looper stalled after the marker (14 s) | 36 | 3/3 PASS | "Logging…", then uncertain at the 4 s soft deadline. The guard thread finished the broadcast at 8 s with the main looper still blocked, no ANR. When the looper resumed: committed once, new token. Held token `tokenNotCurrent` |
| W56 guard, then a kill (held at K2 40 s) | 36 | 3/3 PASS | the guard finished the broadcast at 7–8 s and the process went cached (`isPendingFreeze=true`), then was killed. Marker durable, no write. Held extras `markerPresent` → recovery (new token, marker deleted), then `tokenNotCurrent` |
| W56 guard, then waiting (held at K2 40 s) | 36 | 2/2 PASS | the process went pending-freeze after the guard. The held command resumed and committed **once**. The held extras were then `tokenNotCurrent` |
| W56 guard, then the freezer (observed) | 34 | 1 OBSERVED | during a W53 run held 25 s, the platform **froze** the cached process (`cgroup.freeze = 1`) with A held before its marker and B queued. About 75 s later the app's launch thawed it. A resumed, wrote its marker, went uncertain at the soft deadline and committed once with a new token. B was refused `widgetNotBound`. Nothing repeated |

Six W53 runs with a 25 s hold are recorded as harness-invalid: the freezer
stopped them (one of them is the observation above). The counted runs hold
14 s.

## 13. Date boundaries on the device clock (D1–D4, W44–W49)

Real clock and zone changes on API 36 (`cmd alarm set-time` /
`set-timezone`, automatic time off, then restored). There is no debug clock.
Each trial starts from the true time. The app publishes on day D, and the
logcat is saved and cleared first, because lines written while the clock was
ahead carry later epochs.

| Case | Runs | What happened |
|---|---|---|
| W49 / D1 preflight: the current token with another date (next, previous) | 2/2 PASS | both refused `notGenerationDate` before any marker. The token stayed usable: the correct date then committed **once** |
| W45 / D2 zone into the previous date (Honolulu: local 11 Dec, snapshot 12 Dec) | 1/1 PASS | the render went stale ("Last updated Sat 12 Dec. Open NextRep to update"), no "+1". The held token: marker, then refused `staleDay` **inside the transaction**; nothing written; published for 11 Dec with a new token; again `tokenNotCurrent` |
| W45 / D2 zone into the next date (Kiritimati, from 17:00 IST: local 13 Dec) | 1/1 PASS | "Sun 13 Dec. 0 of 8", no "+1" (not generated today: W48). The held 12 Dec token: marker, `staleDay` in the transaction, nothing written, published for 13 Dec; again `tokenNotCurrent` |
| W44 marker across midnight (K4 kill at 23:58 on D, after COMMIT) | 3/3 PASS | the marker (dated D) outlived midnight. With no launch, the midnight render was "Sun 13 Dec. Open NextRep to check today's Water", no "+1" (any-date marker rule, M7). The consumed token: `markerPresent`; recovery published for D+1 with a new token and deleted the marker; again `tokenNotCurrent`. Exactly one glass, on D |
| W47 / D3 command spanning midnight (held at K2 from 23:59 on D) | 3/3 PASS | the marker was durable before midnight. Resuming after midnight, the transaction refused `staleDay`: nothing written on either date. New token; the same token again `tokenNotCurrent` |
| W46 / D4-adjacent clock rollback, forward, back | 2/2 PASS | back two days: "Last updated Sat 12 Dec", no "+1"; the held token refused `staleDay`. Forward a day: no "+1" (W48), nothing offered for a future date. Back to the true date and a launch: the fresh "+1" committed once, and only that date's row changed |

D4 (the date changes after the in-transaction check, so the glass commits for D)
is not reproducible on demand on a device. It is proven by the Dart test
"the date changing after the in-transaction check (D4) commits for D"
(`transactional_eligibility_test.dart`). D2 and D2′ are also covered by the
JVM tests `d2ASnapshotOfAnotherDayConsumesTheTokenAndIsRefusedInTheTransaction`
and `d2PrimeAHeldTokenOfAnEarlierDayAfterTheNewDaysPublishIsRefused`.

Harness-invalid date runs (recorded, not counted): four early W44/W47 trials.
The holder's reply was matched by time after the clock had been set ahead, and
an `APPWIDGET_UPDATE` was sent without ids.

## 14. Security and privacy (§ 32, W17–W19)

**Unauthorized broadcasts** (`security.py`), API 36 and 34 (API 31: § 18).
Two senders:
- the **shell as uid 2000** (not root);
- a separate **unprivileged app** (`com.example.nrprobe13e3`: no permissions, a different signing key).

Targets: both new receivers and the Arc provider. Variants: explicit
component; implicit `-p com.nextrep.nextrep`; with and without the "+1" action;
`APPWIDGET_UPDATE` / `APPWIDGET_DELETED` with ids; the private midnight
action; `startActivity` on the receiver.

| Sender | `WidgetActionReceiver` (+1 action, no action, implicit) | Widget providers, `APPWIDGET_*` | Arc's midnight action | Receiver as activity |
|---|---|---|---|---|
| shell (uid 2000) | "completed", **never delivered**: no receipt line in NextRep | `SecurityException` (protected broadcast) | not delivered | "Activity class … does not exist" |
| unprivileged app | `sendBroadcast` returns, **never delivered** | `SecurityException: Permission Denial` | not delivered | `ActivityNotFoundException` |

On both APIs and from both senders: zero receipts in NextRep's trace, the
database byte-identical, no marker, the snapshot unchanged. The "+1" still
worked afterwards.

**Malformed input (W18)** through the root harness (`w18.py`; uid 0 bypasses
the export check, so only NextRep's validation decides), API 36 and 34, 17
variants:
- **Dropped at receipt (H2)**, with no job, marker or write:
  - wrong action, no action;
  - no extras, missing token;
  - a token of 21 or 23 characters, or with a non-base64url character;
  - `widgetId` as a string, `sessionId` as an int;
  - an impossible date, another date format;
  - a negative or huge value, `stamp` as a string;
  - an unknown extra;
  - an unbound instance ("not bound").
- **Well-formed with a wrong token:** queued, then refused `tokenNotCurrent` before any marker.
- **A valid command afterwards:** committed once.

**Static guarantees** (enforced in CI):
- `android_component_audit` (§ 5): both new receivers private, main process, approved filters only; the action receiver has no filter; both widgets home screen only, not polled, unconfigured; 7 permissions; 4 exported.
- `arc_widget_boundary_test`:
  - explicit immutable PendingIntents only;
  - no widget code opens the database, the network or shared state;
  - only the store writes widget files, and only coordinator jobs touch the marker;
  - tokens come only from the coordinator;
  - one inexact non-wakeup alarm, no service, job or worker;
  - the snapshot lives in `noBackupFilesDir`.
- `network_boundary_test`.
- `QuickHydrationWidgetTest.noPersonalTextReachesTheWidget`.

The receiver's trace logs decisions only, never extras, tokens or counts, and
is silent in release builds. Binding is checked at receipt (H2) and again at job
start before the marker (H10). Any-date marker and token validation come from
durable state (M7, S3).

## 15. Minified release, network and background behavior (API 34)

The CI-equivalent minified release (R8, `0da0293`, debug-signed in the worktree,
not debuggable) on API 34, with a fresh synthetic Arc. Reminders were off on
this AVD, so every alarm or job seen belongs to the widget:

| Check | Result |
|---|---|
| Cold "+1" (process killed, holder send) | committed; seen in storage within 1.38 s; card updated "5 of 8" |
| Warm "+1" | committed; "6 of 8" |
| The consumed render's PendingIntent sent again | `CANCELED`; nothing written |
| Today after widget commits | "Water Intake, 6 of 8 glasses" (the same rows) |
| `FATAL`, `MissingPluginException`, R8 stripping | none: the engine entry point and plugins survive minification |
| Widget trace lines in release | 0 (the tracer is silent when not debuggable) |
| Network, per-UID bytes (`dumpsys netstats`, UID 10192) | **0 rx / 0 tx** for each step: cold "+1", warm "+1", five replays, `APPWIDGET_UPDATE` to both providers, app launch and Today. Lifetime totals 0 / 0 |
| Alarms | exactly one: `RTC` (non-wakeup) `widget.action.MIDNIGHT` at 00:00:01, window +1 h (inexact). No exact, repeating or wakeup alarm |
| Jobs / services | 0 scheduled jobs; no running service; no foreground service |
| Standby bucket | 10 (ACTIVE): a bound widget keeps the app active. This is OS behavior, recorded, not a restriction we rely on |
| Cached-app freezer | `use_freezer=true` on API 34 and 36. A cached NextRep process froze after the guard (§ 12, W56) |

A render-only event (an `APPWIDGET_UPDATE`, a time change, the midnight alarm)
renders from the snapshot and starts no engine. In the saved API 36 logs:
- 20 processes started for a provider broadcast. None created an engine until MainActivity was started in it (`engine created headless=false`, the harness's launches).
- Every headless engine start was for a `WidgetActionReceiver` command (72 processes). On API 36 with reminders on, the 53–54 further
alarms are the existing reminder plugin's (`ScheduledNotificationReceiver`),
not the widget's.

## 16. Performance (§ 35)

The production debug build of `0da0293` on API 36 (`NextRep13E3_API36`,
pixel_5 arm64, swiftshader). The host is a 16 GB Mac running two emulators,
with load average 9.6–12.6 during the runs. Each sample is one real holder
send of the current "+1". **Cold**: the process was killed (`kill -9`) 2 s
before the send, and every sample started a process. **Warm**: the process and
engine were alive, and no sample started a process. Times run from the holder's
send (its clock) to the app's trace (same device clock):
- **commit**: `C transaction: committed`;
- **published**: the snapshot with its new token, written and `fsync`ed;
- **rendered**: both providers' `updateAppWidget`;
- **delivered**: the holder received the new view.

| 30 samples each | Median | p95 | Max | Min |
|---|---|---|---|---|
| cold: send → commit | 1,282 ms | 2,578 ms | 4,089 ms | 884 ms |
| cold: → published | 1,304 ms | 2,637 ms | 4,111 ms | 899 ms |
| cold: → delivered to the host | 1,318 ms | 2,715 ms | 4,126 ms | 909 ms |
| warm: send → commit | 112 ms | 230 ms | 292 ms | 62 ms |
| warm: → published | 128 ms | 278 ms | 336 ms | 72 ms |
| warm: → delivered to the host | 140 ms | 356 ms | 430 ms | 83 ms |

All 60 committed. Overruns: **0** of the 4 s soft deadline (measured from
`C start`), the 8 s guard and the 10 s broadcast limit. Receipt (send →
`C queued`): cold median 445 ms (max 1,123), warm 19 ms (max 59).

The minified release on API 34 committed a cold tap within 1.38 s (one
sample, § 15). These are emulator numbers under load, not phone timings. The
release and debug builds are not compared as equivalent. Cold-start variance
shows in `engineUnavailable` at the 3 s engine wait: 1 of 2 W54 cold commands
on the slow API 34 image, and the deliberate W55 stall. Both were honest
failures before any marker, with the token unconsumed.

Not measured separately: the first cold start after an update (13I signed
rehearsal), and queue saturation on a device. The queue bound and its drop are
JVM-tested (`receiver: DROPPED queue full` path). Simultaneous UI actions are
the X1 and W53 runs.

## 17. Accessibility and rendered evidence (§ 34)

All from real launcher renders (Pixel launcher, API 36; production debug
`0da0293`) and the holder's received views. Screenshots are in
`~/nextrep-qualification/phase13e3/shots/` and `api36/`.

| Check | Result |
|---|---|
| "+1" label | "Log one glass of water, 3 of 8 today" (actual values) on 36, 34, 31 and 26 (uiautomator) |
| Card label | "NextRep Water. Sat 12 Dec. 3 of 8 glasses today." Stale: "… Last updated Sat 12 Dec. Open NextRep to update." needsUpdate: "… Open NextRep to finish updating." Uncertain: "… Open NextRep to check today's Water." All spoken in full, with no ids, tokens or times |
| Target | "+1" ≥ 48×48 dp at every size (JVM `theButtonIsNeverShrunkAndNeverDrawnWithoutTheEssentials`); separate from the card's open-NextRep tap |
| Text scale 1.3× | after the next render: stacked layout, "+1" kept, nothing clipped (`api36-font1.3-after-render.png`) |
| Text scale 2× | after the next render: the read-only card ("Water 3 / 8, Sat 12 Dec", "+1" withheld, tap opens NextRep), nothing clipped (`api36-font2.0-after-render.png`) |
| Display size larger (density ×1.15) | the launcher re-sized the cell and the provider re-rendered: "+1" kept; with 2× text, withheld cleanly |
| Dark / light system theme | the widget keeps its own dark card (no night variant). Contrast is fixed: text 14.8:1 and 17.0:1; secondary 8.7:1 and 10.0:1; "+1" label on the button 8.2:1; the button against the card 7.1:1; progress fill against its track 4.2:1 and against the card 10.1:1. Only the decorative track against the card is 2.4:1; the count is always in text |
| States rendered on the launcher | active, logging, goal reached, stale, needsUpdate, uncertain, "Couldn't log", "Glass logged · Open NextRep to refresh", Minimum Day: § 17.1 |

**Finding: a text-scale change shows the previous fit until the next render.**
Android doesn't notify a widget provider when the font scale changes. The
launcher re-inflates the existing `RemoteViews` at the new scale, so until
NextRep's next render the card is laid out for the old scale. At 1.3× the "+1"
label is cut ("+1 glas"). At 2× the essentials are clipped ("W…", "1") beside a
large "+1" (`api36-font1.3-before-render.png`, `api36-font2.0-before-render.png`).
The control stays correct: its token, extras and label are unchanged and a tap
logs one glass. The next render restores a correct fit. Renders happen on any
publish (opening NextRep, leaving it, a widget tap's job), the midnight alarm,
a time change, a launcher update and a resize. Display-size changes don't have
the gap: the launcher reports new sizes and the provider re-renders. The Arc
widget (13E2) uses the same fit-at-render approach. This is recorded for
**E3-G2**:
- accept the gap until the next render; or
- re-render from the snapshot when a running NextRep process sees a font-scale change (`onConfigurationChanged`, no engine); this covers only a live process; or
- a layout that degrades without a re-render, at the cost of the measured fit.

Not done here.

**TalkBack (emulator, explore-by-touch):** TalkBack 16.0 on API 36, production
debug `0da0293`, on the real launcher. Host touches came through the emulator's
gRPC `sendTouch` (bound to 127.0.0.1, token-authorised, shut down after the run).
TalkBack explores those touches; `adb input` would bypass it. The focused node
was identified by TalkBack's green focus frame matched to the uiautomator bounds:

| Touch | Focused (IoU) | Spoken label (the node's description) | Water |
|---|---|---|---|
| the card's text area | 0.99 | "NextRep Water. Sat 12 Dec. 1 of 3 glasses today. Minimum Day." | 1, unchanged |
| "+1 glass" | 0.98 | "Log one glass of water, 1 of 3 today" | 1, unchanged: focusing never activates; no receiver line |

Screenshot `shots/api36-talkback-button-focus.png`. **NOT RUN:** TalkBack's
double-tap activation and swipe order (gRPC call latency breaks gesture timing
on the emulator), and the audio of the speech. **Physical TalkBack is NOT RUN**
(13H).

### 17.1 States on the real launcher (API 36)

Production debug `0da0293` unless noted; files in `shots/`:

| State | Launcher shows | File |
|---|---|---|
| Active | drop mark, Water, 3 / 8, 12 Dec, "+1 glass" | `api36-1x.png` |
| Minimum Day | "1 / 3 · Minimum Day" (wraps to three lines at 2×1, unclipped), "+1 glass" | `api36-minimum-day.png` |
| Goal reached, Minimum Day | "3 / 3 · Goal reached · Minimum Day", full bar, no button | `api36-minimum-day-goal.png` |
| Stale (day changed, no publish) | "Open NextRep to update", dated | (`states.py stale`, record) |
| needsUpdate | "Open NextRep to finish updating", no button; restored after launch | (`states.py needsupdate`) |
| Uncertain (fault build, K2 hold) | drop mark, Water, Sat 12 Dec, "Open NextRep to check today's Water" | `api36-uncertain.png` |
| Failed before write (fault build, F3) | "Couldn't log a glass · Open NextRep" | `api36-failed.png` |
| Logged, not refreshed (fault build, F1, cold) | "Glass logged · Open NextRep to refresh" | `api36-logged-not-refreshed.png` |
| After opening NextRep (each fault state) | the stored count and "+1" again | `api36-*-after-launch.png` |
| Text 1.3× / 2× before and after a render | § 17 finding | `api36-font*.png` |
| Display size larger, ± 2× text | "+1" kept / withheld cleanly | `api36-display-larger*.png` |
| Dark and light system theme | identical fixed dark card | `api36-night.png`, `api36-day.png` |

In a warm process the F1 state lasted 25 ms: the app's own refresh recovered
it at once (recorded SUPERSEDED, then photographed cold). Earlier placement
and goal screenshots: `api36/01-picker.png` … `08-today-goal.png`.

## 18. Android API, build and host matrix

| API (AVD) | Build | Host | Runs |
|---|---|---|---|
| 36 (`NextRep13E3_API36`, Pixel launcher) | D `a22a8b5`/`e12b852`/`0da0293`, F | the launcher (real placement) and the holder | everything in §§ 7–17 not marked 34; W58 force-stop 3/3; X1–X2; faults; dates; perf; TalkBack; A16/A17 (§ 23) |
| 34 (`NextRep13E3_API34`) | D, F, R | holder (+ launcher for the minified smoke) | replay set, W58 3/3 + superseded/removed + clear/restore, W53, W54, X3, W56 freezer, § 32, W18, minified release (§ 15) |
| 31 (`NextRep13E3_API31`) | D `0da0293` | holder | replay 11/11 (W58 force-stop ×3, superseded/removed, clear/restore V3, W25, W36, W51/W52, W2 rapid, W2 refreshed, W26); § 32 PASS; W18 PASS; parity (W8/W10, Coach off); W9 |
| 26 (`NextRep13E3_API26`) | D `0da0293` | holder | the same replay set 11/11; § 32 PASS; W18 2/2 PASS (re-judged, below) |
| 24 (`NextRep13E3_API24`) | D `0da0293` | holder | the same replay set 11/11; § 32 PASS; W18 PASS |

**Force-stop by API (E15, R-W11), the current unconsumed token held by an
external host:**

| API | Platform send after `am force-stop` | Result |
|---|---|---|
| 36 | `CANCELED` (3/3) | nothing written; its extras delivered app-side committed **once**; a relaunch's new "+1" logs once |
| 34, 31, 26, 24 | delivered: a process started for the broadcast (3/3 each) | committed **once**; the same extras app-side then `tokenNotCurrent` |

Consumed, superseded and removed-instance tokens: `CANCELED` by the platform
and refused app-side (`tokenNotCurrent`, or "not bound") on every API.
`pm clear`: delivered, `noSnapshot`, no database. Restore with kept ids
(V3): the version equals the held render's, and the held token is refused.

**Harness changes for older APIs** (test-side only):
- Before API 31 a host can't read a view's PendingIntent tag, so the holder takes it from `RemoteViews`' click listener by reflection.
- Before API 26 `AppWidgetHost.getAppWidgetIds()` doesn't exist, so the holder remembers the ids it allocated.
- API 26/24 `date` has no `%N`, so the harness uses whole seconds (a wider window).
- API 24 has no `sha256sum`, so files are hashed on the host.
- Flutter button labels on API 26 start with a newline entity, so the harness matches the end of the label.

**API 26 W18 re-judged:** API 26's logd folds consecutive identical lines
from one app ("chatty … identical N lines"). So in each run two or three of
the 16 drop variants left no `DROPPED` line of their own: they followed an
identical one. The record's raw logcat accounts for all 16:
- run 1: 14 lines + 2 folded;
- run 2: 13 + 3.

`C queued` appeared only for the wrong-token variant and the valid send, and a
marker only for the valid send. The database bytes were unchanged after every
variant. Both runs are re-judged PASS, with `verdictAsRecorded: FAIL` and the
reconciliation kept in the record. API 24 folded nothing.

## 19. Test counts, builds and the final diff

On `0da0293` (the code head before the independent review; later commits were docs only). **The review corrections' final head is recorded in § 27.9:** Flutter 3,344, JVM 299, the same audit.

| Check | Result |
|---|---|
| `flutter pub get` | resolved; no dependency change (`pubspec.yaml` and `pubspec.lock` untouched) |
| `dart format --set-exit-if-changed lib test integration_test` | 482 files, 0 changed |
| `flutter analyze` | no issues |
| `flutter test` | **3,308 passed**, 0 failed (baseline 3,243; +65) |
| JVM `:app:testDebugUnitTest` | **280 passed**, 0 failures, 0 errors, 0 skipped (baseline 211; +69) |
| `flutter build apk --debug` | built |
| `flutter build apk --release` (R8; debug-signed, the worktree has no `key.properties`) | built, 68.8 MB, SHA-256 `a51c582f10053115…`; `versionCode` 4, `versionName` 1.3.0, min SDK 24, target 36 |
| `android_component_audit.dart` on it | **22** components, the same **4** exported, the same **7** permissions, two providers and the action receiver as approved: passed |
| `flutter build ios --simulator` | built |

**Existing tests changed, and why** (assertions kept, only adapted to approved H8 and A2 behaviour):
- `day_one_flow_test`, `phase13c_corrections_test`, `phase13c_motion_test`, `review_fakes`: repository fakes accept `commitDay`'s new optional `guard` (H8) and `stage` (H11) and pass them through.
- `completion_sound_boundary_test`: the composition root is now `lib/app/runtime.dart` (A2), and the engine channel `com.nextrep.nextrep/engine` is allowlisted. The sound player is still bound only in the UI runtime.
- `arc_widget_boundary_test`, `network_boundary_test`: extended to the new widget files (one renderer, store-only writes, coordinator-only marker and tokens, no network).
- `WidgetFailureBoundaryTest`: 13E2's "the marker is never touched" became "a marker survives every failure path until a publish succeeds", because the coordinator now owns the marker. Snapshot comparisons drop the coordinator's token.
- `AtomicSnapshotStoreTest`, `WidgetCommandCoordinatorTest`, `SnapshotFixture`: the marker, token and command-job additions.
- `android_component_audit_test` and its `apk_audit` fixtures: 22 components, the second provider, the action receiver.

**Final-diff audit** (`576a3eb..HEAD`, 73 files):
- outside `lib/`, `test/` and `android/app/src/{main,test}/`: only the CI workflow, the release audit and script, and docs;
- `currentSchemaVersion` still 7; backup writer 4, readers 1–4; 32 achievements;
- no new permission, exported component, dependency or signing change;
- every Android log line is behind `FLAG_DEBUGGABLE`;
- `Fault13E3`/`fault13e3`: 0 matches in `lib`, `android/app/src` and `test`, and in both dex files of the release APK;
- no debug receiver, test route or command endpoint;
- the holder, probe and harness live only in `~/nextrep-qualification/phase13e3/`.

## 20. Acceptance matrix W1–W59 (stage I)

"Device" means real emulator runs, counted as listed; "JVM" and "Dart" name
automated tests on the branch. Build key: **D** production debug
(`a22a8b5`/`e12b852`/`0da0293`), **F** fault build (§ 6), **R** minified
release `0da0293`. Stage-I rows; the stage-R (13H/13I) obligations are in § 21 and § 25. "NOT RUN" is never a pass.

| # | Result | Automated | Device (API, build, runs) | Limits |
|---|---|---|---|---|
| W1 one glass through `perform` | PASS | Dart `transactional_eligibility_test` "a matching version commits one glass through the same perform"; `widget_command_bridge_test` "a current render commits one glass"; JVM `aTapOnTheCurrentRenderCommitsOneGlass…` | every committed run on 36/34/31/26/24 (D, F, R): +1 per accepted command, rows read back | — |
| W2 rapid and refreshed taps | PASS | JVM `eightDeliveriesOfOneRenderCommitAtMostOneGlass`, `aTapOnTheNextRenderLogsOneMoreGlass` | 36/34/31/26/24 D: ten sends of one render in 3 s → 1 `sent`, 9 `CANCELED`, 1 commit; ten taps each on the refreshed render (36/31/26/24) → ten commits or stop at the goal | refreshed taps not run on API 34; phone timing is 13H |
| W3 interleaved app and widget | PASS | Dart "a Today increment between the check and the commit refuses the widget command"; "Today carries no version and counts every tap" | 36 F X1 (Today "+" during held commands): final = accepted increments (3→5 at K4/K6; 3→4 at K2 where the widget's was refused `staleRender`) | — |
| W4 new value only from a rebuilt snapshot | PASS | JVM `aTapOnTheCurrentRenderCommitsOneGlassThenPublishesStorageWithANewToken`; Kotlin never opens the database (`arc_widget_boundary_test`) | every run: the count changes only after `C published` (trace order) | — |
| W5 every rejection | PASS | JVM `everyMissingConditionHidesTheButton`, `theStatesSayWhatTheSpecSays`, `lifecycleStatesHaveNoButtonAndNoCount`; Dart eligibility group (paused, not started, Water off, Water revision, Restart, other Arc, new day, goal) | 36/34 device: goal reached, new day (W44–W47), other Arc (X2), version mismatch (X1), token not current, marker present (K2–K6): nothing logged, stored value or state shown | paused/ended/setup states on device: screenshots only for goal, stale, needsUpdate (§ 17) |
| W6 effective target, Minimum Day | PASS | JVM `minimumDayIsTheEffectiveTargetAndCapsTheButton`; Dart "Minimum Day turned on between: the glass commits against the effective target" | 36 D (`w6.py`): Minimum Day switched on in Today → "1 of 3 … Minimum Day"; two widget glasses → "3 of 3 · Goal reached · Minimum Day", no "+1" (§ 11.1, § 17.1) | — |
| W7 renamed Water; custom "Water" never written | PASS (automated) | Dart `transactional_eligibility_test`: commits address the built-in id `water`; JVM `noPersonalTextReachesTheWidget` (fixed "Water" label) | the widget label is fixed "Water"; every device write was `habit_id='water'` | rename on device NOT RUN |
| W8 XP and Perfect Day XP parity | PASS (Water XP and, since the review, Perfect Day on device: F5D, § 27.5) | `perform` is the same call Today makes (H12); Dart bridge test commits through `HabitTrackingService` | 31 D (Coach off), 36 D (Coach on): the widget's glass and Today's "+" write the identical ledger row `habitCompleted\|15\|water\|<date>` (§ 11.1) | — |
| W9 achievements stored and celebrated by the next app sync, once | **PASS** (review F1, § 27.1) | `afterWidgetCommand` doesn't sync achievements (source); 17 Dart tests (`achievement_epoch_celebration_test`); restore integrity F1-R, 11 tests (§ 28) | Before the review: 6 of 7 runs PASS, 1 second showing. **Cause:** the harness read a stale `uiautomator` dump after a cold start's failed dump (demonstrated; for that run, a strong inference). **Real defects D1/D2 fixed** (a card spent unseen in the background; per-epoch queues re-celebrating). After the fix, by trace: API 31 13/13 (quiet host), API 36 (§ 27.1) | the original run's attribution is an inference (no trace in that build) |
| W10 no sound, haptic or celebration | PASS | `completion_sound_boundary_test` (the player is bound only in the UI runtime); the headless command has no widget tree | 31 D, 36 D: the widget command records no sound play and starts no activity; the Today control logs `iceCrystal.habit: PLAYED` | haptics inferred from the code path (no UI), not measured |
| W11 Today re-reads on resume | PASS | Dart bridge test "afterWidgetCommand … arcRefresh +1" for every outcome | 36 D: Today after widget logs showed the stored count (`05-today-after-widget.png`; minified smoke "Water Intake, 6 of 8") | — |
| W12 Hydration Coach re-planned; nothing after the goal | PASS | Dart bridge test: reconcile after commit/unknown, not after refusal | 36 F K7/F2: the plan moved 54→53 after the glass, = a clean reconcile; 36 D parity (Coach on): the goal-reaching widget glass removed today's remaining nudge (id 303); days 1–6 unchanged (§ 11.1) | — |
| W13 yesterday's render after midnight | PASS | Dart "a render of another day is refused (staleDay)"; JVM `d2…` | 36 F W44, W47: nothing written for the new day; today rendered | — |
| W14 old session after restore, Restart, deletion | PASS (restore, Restart on device; deletion automated) | Dart "a render of another arc is refused before any write"; "a Restart between refuses the widget command" | 36/34/31/26/24 D W58 restore: old token never revived; 36 F X2 3/3 (Restart while held): the held glass stayed on its own Arc, the new Arc untouched, the old token refused twice (§ 10.1) | deletion on device NOT RUN (automated) |
| W15 eligibility and version inside the transaction | PASS | Dart H7/H8 groups (Restart and Today "+" interleaved between check and commit) | 36 F X1 K2 run 2: a Today commit during the hold → the widget's transaction refused `staleRender`, nothing written | — |
| W16 no headless migration | PASS | Dart `schema_gate_test` (older file refused before any statement, bytes unchanged) | 34 F W54: `user_version` and database bytes unchanged at every checkpoint | signed upgrade rehearsal is 13I |
| W17 receiver not exported; shell and app broadcasts refused | PASS | `android_component_audit` mutations | 36/34/31/26/24 (§ 14, § 18): zero receipts from shell uid 2000 and an unprivileged app | physical 13H |
| W18 malformed extras dropped | PASS | JVM `anythingElseIsDropped`; Dart `runWidgetCommand` "badArguments" | 36/34/31/26/24 W18: 16 malformed variants dropped at receipt, wrong token refused before the marker | — |
| W19 immutable explicit PendingIntents | PASS | `arc_widget_boundary_test` "PendingIntents are explicit and immutable"; `QuickHydrationViews` builder (FLAG_IMMUTABLE \| FLAG_CANCEL_CURRENT, request code = id) | holder: superseded renders `CANCELED` (W36) | — |
| W20 one engine | PASS | `NextRepEngine` caches one engine; Dart bridge test "relaunch of the UI on a shared engine" | logs: `engine created … count=1` in every process; activity attach reuses it | — |
| W21 no retry or replay | PASS | JVM `o6AnUnknownOutcomeIsNeverRepeated…`, `theSoftDeadlineLeavesLoggingButTheJobWaitsForTheOutcome`; `CommandWaitsTest` "only the first reply counts" | no repeat in any fault, freezer or kill run (§ 9–§ 12) | — |
| W22 coach off | PASS | Dart bridge test (reconcile is a no-op with reminders off) | 34 and 31 D/R: Hydration Coach off; every widget log committed | — |
| W23 zero network | PASS | `network_boundary_test` | 34 R: 0 rx / 0 tx per step (§ 15) | physical 13H |
| W24 TalkBack labels | PASS on the emulator (explore-by-touch); physical NOT RUN | JVM `theStatusReadsAsTheSpecWritesIt`, `theExactApprovedWording` | uiautomator on 36/34/31/26/24: button "Log one glass of water, 3 of 8 today", card "NextRep Water. Sat 12 Dec. 3 of 8 glasses today."; 36 D TalkBack 16 explore-by-touch: the card's summary and the "+1" label focused (IoU 0.99/0.98); focusing never activated (§ 17) | double-tap activation and swipe order NOT RUN on the emulator; physical TalkBack NOT RUN (13H) |
| W25 1, 5, 20 sends before and after refresh | PASS | JVM `theSameTokenSentAgainIsRefusedBeforeAnyMarker` | 36/34/31/26/24 D: one commit per render; later sends `CANCELED`; extras app-side `tokenNotCurrent` | — |
| W26 two instances, one render | PASS | JVM `oneRenderCoversBothProvidersAndEachWaterInstanceGetsItsOwnCommand`, `aRotatedTokenReplacesEveryInstancesCommand` | 36/34/31/26/24 D: distinct PendingIntents; one commit; both show the stored value | — |
| W27 version mismatch | PASS | JVM `aRenderVersionChangedByTodayIsRefusedAfterTheMarkerWithNoClaim`; Dart H7 group | 36 F X1 K2 run 2: refused `staleRender`, republished, no "logged" or "failed" | — |
| W28 K1–K3 | PASS | JVM `aMarkerNotProvenDurableIsNeverFollowedByATransactionAndIsRecovered`, `anEngineLostMidCommand…` | 36 F 9/9 (§ 9) | minified faults 13I |
| W29 K4–K6 | PASS | JVM `o4…`, `o6…` | 36 F 9/9 | minified faults 13I |
| W30 F1 | PASS | JVM `o4ACommitWhosePublishFailsKeepsTheMarkerAndSaysGlassLogged` | 36 F 3/3 | — |
| W31 K7, F2 | PASS | Dart bridge test (a reconcile failure is reported, the outcome unchanged) | 36 F K7 3/3, F2 3/3 (§ 11); review F2: serialized across UI epochs, 13 Dart tests, 36 D′ 3/3 with real alarms (§ 27.2) | minified/physical 13H/13I |
| W32 uncertain state | PASS | JVM `precedenceNeedsUpdateThenLoggingThenLoggedThenMarkerThenFailed`, `aMarkerWithdrawsEveryButtonAndTheArcCounts` | 36 F K2–K6, W44 (marker of D at D+1) | — |
| W33 marker write failure | PASS | JVM `aFailedMarkerWriteRefusesBeforeTheTransaction` | 36 F MW 3/3 | — |
| W34 A1 hand-over | **N/A** (A2: one engine, no hand-over) | — | — | — |
| W35 ABA V1–V3 | PASS (V2, V3 on device; V1 on the production path with a fixed clock, review F5A § 27.5) | JVM `theSameTokenSentAgainIsRefusedBeforeAnyMarker`; Dart "a value matching with another stamp is still stale" (the version alone) | V2 36 D (clock set back + Today "−": version equal, token refused); V3 36/34/31/26/24 D (restore with kept ids: version equal, token refused) | V1 (three writes in one second) not reproducible through the UI's timing: NOT RUN on device |
| W36 stale tokens | PASS | JVM `d2Prime…`, `theTokenIsKeptAcrossUnchangedPublishesAndRotatedByAnyCommand` | 36/34/31/26/24 D W36; midnight W44/W47; Restart X2; restore and clear W58 | — |
| W37 error classification | PASS | Dart H11 group ("an error at the first write statement is after it: never failedBeforeWrite"); JVM `o2…`, `o6…` | 36 F F3 (O2), F4 (O6, stored value), F5 lost/late (O6) | — |
| W38 refresh during a command | PASS | JVM `x1APublishRequestedDuringACommandRunsAfterItAndKeepsItsMarkerIntact` | 36 F X1 9/9 (launch, resume, pause, arcRefresh, Today commit) | midnight/arcResolution/arcsChanged during a hold: JVM only |
| W39 marker deletion only by a post-transaction publish | PASS | JVM `anyMarkerBlocksTheCommandWhichRecoversItAndIsRefused`; boundary test "only coordinator jobs write or delete the command marker" | every recovery trace: `recovery published … token new` then `marker deleted` | — |
| W40 stale views during uncertainty | PASS | JVM `anyMarkerBlocksTheCommand…`, `anUnreadableMarkerStateIsTreatedAsAMarker` | 34 F X3 3/3; 36 F K2–K6 held extras `markerPresent` | — |
| W41 publication order | PASS (automated) | JVM `aRenderThatReadBeforeTheMarkerCantRestoreTheButtonAfterTheMarkersRender`; one serial renderer (boundary test) | X1 traces: P after C, final snapshot = storage | delayed-builder overlap on device NOT RUN |
| W42 invalidations after the job | PASS | JVM `x2AnInvalidationRequestedDuringACommandRunsAfterIt` | 36 F X2 3/3: the Restart's X job, queued during the hold, started after `C end`; publishes held until released (§ 10.1) | — |
| W43 providers never write the snapshot or marker | PASS | boundary test "only the store writes…", "every render and alarm change goes through the one serial renderer" | render-only processes: no engine, no file change (§ 15) | — |
| W44 marker across midnight | PASS | Arc A17 (13E2) | 36 F 3/3 (§ 13) | 13H matrix |
| W45 time zone | PASS | JVM `d2…` | 36 F 1/1, both directions | 13H matrix |
| W46 rollback, forward, back | PASS | Dart D4 test | 36 F 2/2 | — |
| W47 spanning midnight | PASS | Dart "the date changing between (D3) refuses with staleDay" | 36 F 3/3 | — |
| W48 render gate | PASS | JVM `everyMissingConditionHidesTheButton` | 36 F W45/W46: no "+1" off `generatedOn` | — |
| W49 preflight D1 | PASS | JVM `d1AnotherDateWithTheCurrentTokenIsRefusedAndTheTokenStaysUsable` | 36 F 2/2 | — |
| W50 missing stamp | PASS (automated + H2) | JVM `everyMissingConditionHidesTheButton` (null stamp vs 0); `anythingElseIsDropped` | W18 "stamp as string" dropped | null-stamp render on device NOT RUN |
| W51 removed instance, binding at receipt | PASS | JVM `anUnboundInstanceIsRefusedWithoutConsumingTheToken` | 36/34/31/26/24 D: extras of the removed id dropped "not bound"; app-side delivery stands in for cancellation disabled | — |
| W52 onDeleted cancellation | PASS | — | 36/34/31/26/24 D: removed instance `CANCELED`; survivor commits once | — |
| W53 removed while queued / after marker | PASS | JVM `anInstanceRemovedWhileTheEngineStartsIsRefusedBeforeTheMarker` | 34 F 3/3 + 3/3 | — |
| W54 persisted needsUpdate | PASS | JVM `h9NeedsUpdateWithdrawsTheSnapshotAndRefusesWithNoMarker` | 34 F 1 (reboot included); review F5B: a **genuine v1.2.0 schema-6 database** on 34 D′, never rewritten, refused across renders, resize, time change, midnight and reboot, then migrated once (§ 27.5) | signed upgrade 13I |
| W55 worker guard | PASS | boundary/source: guard on its own thread | 36 F 3/3 + 3/3, no ANR | phone timing 13H |
| W56 guard then freezer or kill | PASS | — | 36 F kill 3/3, wait 2/2; 34 freezer observed 1 | phone freezer 13H |
| W57 no premature clearing, no replay | PASS | JVM marker tests | every trace in § 9–§ 13 and W58: markers deleted only by `recovery published … token new` | — |
| W58 force-stop, data clear | PASS (36, 34, 31, 26, 24) | — | force-stop 3/3 on each API; superseded/removed and clear/restore (V3) on each (§ 8, § 18); review F5C: the nine token classes on 26/31/34/36 (§ 27.5) | physical 13H; signed candidate 13I |
| W59 reminder fault injection | PASS | — | 36 F 3/3 cold launch, 3/3 cold widget command | minified/physical 13H/13I |

## 21. Q1–Q15: stage I (13E3) and what remains for stage R

Stage I is this phase on emulators. Stage R is 13H's matrix on the minified
build and phone, and 13I's signed candidate; none of stage R is claimed here.

| # | Criterion | Stage I result | Evidence | Stage R still owed |
|---|---|---|---|---|
| Q1 | One canonical tracking path | **PASS** | W1, W8 (identical ledger row); Kotlin never opens the database (boundary test, A12); the minified release commits through the same engine (§ 15) | minified build in the 13H matrix |
| Q2 | Engine and database lifecycle (A2) | **PASS** | W20: `engine created … count=1` in every process; 20 provider-started processes created no engine; every headless start was a command (§ 15); the database opens on that engine only, refusing to create or migrate headless | cold start on the minified signed build |
| Q3 | Transactional eligibility | **PASS** | H8 (§ 3.2); W15 on device (X1 K2 run 2: `staleRender` inside the transaction); Dart H7/H8 groups | — |
| Q4 | Replay and duplicates (RG) | **PASS** | W2, W25, W26, W36, W35 (V2 and V3 on device, V1 automated), W58 on 5 APIs, K1–K6 (no re-run), data clear; only `FLAG_CANCEL_CURRENT` is used, so no `FLAG_UPDATE_CURRENT` path exists | 13H matrix; minified faults |
| Q5 | Rapid taps | **PASS** | W2 on 36/34/31/26/24 | phone timing (13H) |
| Q6 | Concurrent app and widget | **PASS** | W3, W11, W38 (X1 9/9), W41, X2 3/3 | 13H matrix |
| Q7 | Multiple instances | **PASS** | W26 on 5 APIs; W52 on 5 APIs; W53 3/3 + 3/3 | 13H matrix |
| Q8 | Process death, unknown outcomes, marker ownership | **PASS** | W28–W33, W37, W39, W40, W55–W57 (§ 9, § 12); W34 **N/A** under A2 | minified faults (13H/13I) |
| Q9 | Stale commands | **PASS** | W13, W14 (X2, restore), W27, W44–W49, W53, W58; W50 automated plus the H2 drop | 13H matrix incl. date and force-stop rows |
| Q10 | No unauthorized intent writes | **PASS** | W17–W19, W51, W52; § 32 on 36/34/31/26/24 (shell uid 2000 and an unprivileged app: never delivered); CI audit (A13) | `aapt2` audit of the signed APK |
| Q11 | No headless migration | **PASS** (stage I) | W16, W54 (persisted `needsUpdate` across a launcher update, a time change and a reboot; database bytes unchanged) | **signed upgrade rehearsal (13I)** |
| Q12 | Hydration reminder reconciliation | **PASS** (stage I) | W12, W31 (K7 3/3, F2 3/3), W59 3/3: commits stand; the plan is restored ID by ID at the next reconcile | W59 on the minified build; **R-W6 decision at 13I** |
| Q13 | Lock-screen and hub privacy | **PASS for what an emulator can show**: `home_screen` only (A9, CI audit); counts and "Water" only (A8, `noPersonalTextReachesTheWidget`) | § 5, § 14 | **OxygenOS lock screen and hub (physical, 13H, required): NOT RUN** |
| Q14 | Zero network | **PASS** | W23: 0 rx / 0 tx per step on the minified release (§ 15) | per step on the signed build |
| Q15 | Battery and background limits | **PASS** (stage I) | cold tap → commit max 4.1 s, 0 overruns of 4 s / 8 s / 10 s (§ 16); one inexact RTC alarm, no job, service or exact alarm (§ 15); bucket ACTIVE and freezer recorded (W56) | phone freezer, OEM battery manager (13H) |

All Q criteria needed at stage I are established on the emulator. Q13's
physical part, and every stage-R row, are open obligations, not passes.

## 22. RR1–RR17 (§ 11.1 regression requirements)

| # | Requirement (short) | I criteria | Result (13E3) | R |
|---|---|---|---|---|
| RR1 | Marker across midnight keeps today uncertain | A17, W44 | **PASS**: W44 3/3; A17 with a real marker and both widgets crossed a real midnight, uncertain on both (§ 23) | 13H, minified |
| RR2 | Time zone changes | A16, A17, W45 | **PASS**: W45 both directions; A16/A17 zone forward and back with both widgets | 13H |
| RR3 | Rollback; forward then back | A16, A17, W46 | **PASS**: W46 2/2; A16 two days back (stale, no "+1"); A17 one day back with the marker | 13H |
| RR4 | Command spanning midnight | W47 | **PASS**: 3/3 (`staleDay` in the transaction, marker blocks until recovery) | 13H |
| RR5 | Future entries never authorize logging | W48, W49 | **PASS**: W49 2/2 (`notGenerationDate` before the marker); W48 no "+1" off `generatedOn` | 13H |
| RR6 | `generatedOn` ≠ today: no "+1", nothing written | W48, W49 | **PASS**: as RR5; D2 `staleDay` after the marker (W45) | 13H |
| RR7 | Missing stamp offers no "+1" | W50 | **PASS (automated + H2)**; a null-stamp render on device NOT RUN | 13H |
| RR8 | Removed widget's PendingIntent rejected (binding) | W51 | **PASS** on 36/34/31/26/24: "not bound" at receipt | 13H, minified |
| RR9 | `onDeleted` cancels the instance's PendingIntent | W52 | **PASS** on 5 APIs: `CANCELED` | 13H |
| RR10 | Removed between receipt and execution | W53 | **PASS**: 3/3 queued (`widgetNotBound` before the marker), 3/3 after acceptance (completes once) | 13H |
| RR11 | Persisted `needsUpdate` survives later renders | W54 | **PASS**: 1 counted run (2 harness-invalid recorded), launcher update, time change and reboot | 13I signed upgrade rehearsal |
| RR12 | `goAsync` guard on a worker | W55 | **PASS**: 3/3 + 3/3, no ANR with the main looper blocked 14 s | 13H, phone |
| RR13 | Guard, then freezer or kill | W56 | **PASS**: kill 3/3, wait 2/2; freezer observed 1 (API 34) | 13H, phone freezer |
| RR14 | No premature clearing, no replay | W57, W21, W39, W43 | **PASS**: every K/F/X/W trace, a marker deleted only by `recovery published … token new` | 13H, minified |
| RR15 | Time-change re-render | A16 | **PASS**: § 23, both widgets, cold, no engine, snapshot unchanged | 13H |
| RR16 | Force-stop never a safety mechanism | W58 | **PASS** on 5 APIs, 3/3 each: at most one glass; every refusal from NextRep's own checks (§ 8, § 18) | 13H, physical |
| RR17 | Interrupted reminder reconciliation | W31, W59 | **PASS**: K7, F2, W59 3/3 each, plan restored ID by ID | 13H, minified; **R-W6 at 13I** |

## 23. Arc Progress regression (A1–A17, RO1–RO9)

**Unchanged on the branch:** Arc layouts (`arc_widget_*.xml`), `ArcWidgetSizing`,
`ArcWidgetContent`, the Arc info and the Dart snapshot builder with its
canonical read transaction. So the owner-approved compact 2×1 exception
(Option A, E2-G2) and every Arc wording are exactly as merged.

**Changed, Arc-adjacent:**
- `SerialRenderer` renders both providers under the same lock from one read of the files;
- `MidnightAlarm` is armed while an instance of either widget is bound;
- `ArcSnapshot` carries the coordinator's token;
- `AtomicSnapshotStore` writes the marker too.

Arc ordering is unchanged: one render path, the coordinator the only writer.

| Criteria | Result | Evidence |
|---|---|---|
| A1–A6, A10, A12, A15 (snapshot purity, titles, stale/unavailable, rewrite triggers, destructive deletion first, states, no Kotlin DB, serial jobs) | **PASS** (automated, unchanged tests) | 13E2's Dart and JVM suites inside 3,308 / 280; `TwoProviderRenderTest` (both providers, one read, one alarm) |
| A16 / RR15 time and zone re-render, both widgets | **PASS** (1 counted run; 2 harness-invalid recorded) | `arc.py a16`, API 36, the fault build with no hook armed. Each step started with no process and created no engine, and the snapshot stayed byte-identical. Zone to Kiritimati: Arc "Sun 13 Dec. Day 2 of 92", Water "Sun 13 Dec. 0 of 8", no "+1", midnight re-armed for 14 Dec. Zone back: Sat 12 Dec, "+1", midnight 13 Dec. Two days back: both "Last updated Sat 12 Dec. Open NextRep to update". Restored: normal |
| A17 / RR1–RR3 with a **real** marker, both widgets | **PASS** (1 run) | `arc.py a17`: a K2 kill left a durable marker, nothing written. Both widgets showed uncertain ("Open NextRep to update" / "Open NextRep to check today's Water"): through a zone forward and back, a day back (stale), the restore, and a **real midnight** (`render midnight: UNCERTAIN` on both, Arc Day 2). Marker and snapshot byte-identical throughout, no process. The app's launch recovered: marker deleted, counts back, "+1" back |
| A7 / RO6 backup exclusion, with a live marker | **PASS** | minified release over the fault build's data: `bmgr` local-transport Auto Backup held `nextrep.sqlite`, a resource timestamp, `profileInstalled` and the notification cache only. No `no_backup/`, snapshot or marker. Marker unchanged by the backup. A debug-build leftover (`app_flutter/flutter_assets`, 120 MB) first exceeded the quota and was removed |
| A8, A9 / RO5 (no personal text; home screen only) | **PASS** (stage I) | `noPersonalTextReachesTheWidget`; CI audit `widgetCategory` 0x1 for both infos. Lock screen and hub on OxygenOS: physical 13H, NOT RUN |
| A11 / RO9 accessibility | **PASS** for Arc as 13E2 (no Arc change) | Quick Hydration: § 17 |
| A13 / RO1 audit | **PASS**: 22 components, both providers not exported | § 5, § 19 |
| A14 / RO7, RO8 zero network, one alarm | **PASS** | § 15: 0/0 per step; one inexact RTC alarm for both widgets |
| RO2–RO4 | **PASS** (automated, unchanged) | 13E2 tests; snapshot deletion before Restart seen live in X2 (`X deleted; hold on`) |

## 24. Owner-accepted risks (Gate 13E1) and their 13E3 results

| # | Residual (short) | 13E3 production result |
|---|---|---|
| R-W1 | A host that re-sends after every update adds one glass per update | unchanged by design; bounded by the target and one XP per habit and date |
| R-W2 | Rapid taps collapse to one glass per update | W2 on 5 APIs: 1 commit per render; the user sees the stored value |
| R-W3 | The render version can recur (V1–V3) | V2 and V3 on device: the version recurred, the token refused; not a replay path under S3 |
| R-W4 | An interrupted command stays uncertain until recovery | K1–K6, F1, F5, W44, A17: uncertain or "Logging…", never wrong, never "+1", until a launch or later job |
| R-W5 | A render one action older after an app-side failure | refused `staleRender`/`tokenNotCurrent` (X1, W36); republished on the next launch, resume or pause |
| R-W6 / **E14** | A killed reconcile can leave reminders empty until the next reconcile | **production W59 result:** 3/3 runs left 0 alarms after the kill; the next launch restored 53 ids = 53 alarms = a clean plan. No upper bound without a reconcile. Accepted for development (E14); **reassess at Gate 13I** |
| R-W7 | Launcher-specific token handling | Pixel launcher (36) and an `AppWidgetHost` on 36/34/31/26/24: RG held. OxygenOS launcher NOT RUN (13H) |
| R-W8 | Physical and OEM behaviour | **NOT RUN** (no device authorized in 13E3) |
| R-W9 | A command dying after its marker may lose the tap | K2/K3 runs: nothing written, never two; the user taps the new render |
| R-W10 | A job outliving the broadcast limit may be frozen or killed | W56: kill 3/3, wait 2/2, freezer observed 1: marker held, nothing repeated |
| R-W11 / **E15** | Force-stop differs by API | § 18: API 36 cancels the PendingIntent; 34/31/26/24 deliver it and commit once. Force-stop is never relied on |
| R-W12 | A command accepted just before its instance is removed completes | W53 3/3 after acceptance: completed once, survivors re-rendered |

## 25. Limitations, NOT RUN and open items

**Open (reported, not waived):** updated by the review, § 27.10. W9 is
closed (§ 27.1); the text-scale gap is reduced to cached and dead processes,
which keep the dp-sized fit with nothing clipped (§ 27.4, E3-G2); the Minimum
Day 2×1 wrap is now one line beside "+1" at 1× (§ 27.4).

**NOT RUN in 13E3 (never counted as PASS):**
- every physical-device check (no device authorized): OxygenOS launcher, lock screen and hub (Q13), phone timing and freezer, OEM battery manager, physical TalkBack, physical transfer;
- signed upgrade rehearsal (W54/Q11 stage R, 13I); minified fault injection (13H/13I); W59 on the minified build;
- emulator TalkBack double-tap activation and swipe order (not drivable), and speech audio;
- W35 V1 on device (three writes in one second; covered on the production path with a fixed clock, § 27.5); W50 null-stamp render on device (automated + H2); W7 rename on device; Arc deletion with a held token on device (automated);
- delayed-builder overlap for W41 on device (automated); W38 during midnight/arcResolution/arcsChanged (JVM only);
- W2 refreshed taps on API 34; X1–X3, faults and dates on 31/26/24 (API 36/34 only);
- performance on a phone; first cold start after an update.

**Harness-invalid runs** are recorded in the JSONL with their reasons and never
counted: § 7, § 10, § 12, § 13, § 18 and § 23. That includes one operator-stopped
W58 run on API 36, after which the synthetic Arc's Minimum Day row was deleted
with the app killed (noted in the record).

**Method limits:**
- emulator timings under host load are not phone timings;
- the holder is an `AppWidgetHost`, not each OEM launcher;
- release builds are debug-signed in the worktree, never production-signed.

## 26. Gate 13E3: owner decisions (approved, § 29; updated by § 27.11)

| # | Decision | Recommendation and evidence |
|---|---|---|
| E3-G1 | Visual design and responsive interaction | the fixed dark card, stacked 2×1 and side-by-side layouts, the separate "+1 glass" (§ 4, § 17.1) |
| E3-G2 | Compact accessibility; measured fallback | approve the read-only "withheld" fallback where "+1" can't fit at ≥ 48 dp (§ 4.1). Decide on the text-scale gap until the next render (§ 17), and on the Minimum Day 2×1 wrap. Separate from the Arc Option A exception, which is unchanged |
| E3-G3 | One glass per render update; no widget Undo | as built: rapid taps on one render log one glass; Undo is Today's "−" |
| E3-G4 | A2 single engine and H8 transactional eligibility | § 3.1, § 3.2, Q2, Q3 |
| E3-G5 | S3 replay protection and marker durability: **at most once per render, not exactly once** | § 3.3, § 7–§ 9, Q4, Q8; a tap killed after its marker can be lost (R-W9), never doubled |
| E3-G6 | Honest outcomes, recovery and date gating | § 9, § 13, § 23 (A17), RR1–RR6 |
| E3-G7 | Reminder parity; interim acceptance of R-W6 for development | W12, W31, W59 (§ 11, § 24); the final R-W6 decision stays at 13I |
| E3-G8 | Security boundary and the exact 22-component inventory | § 5, § 14, § 18, § 19 |
| E3-G9 | Performance, emulator qualification and remaining release obligations | § 16, § 18, § 21 stage-R column, § 25 |
| E3-G10 | Interactive stage-I GO or NO-GO | the evidence supports **GO for stage I**: every mandatory stage-I safety criterion passes. Open: W9's unexplained repeat (cosmetic, no data effect) and E3-G2's layout decisions. Stage R stays mandatory before release |
| E3-G11 | Weekly Focus in v1.4.0 | **owner decision required before Phase 13F**; nothing of Weekly Focus is built |
| E3-G12 | Next phase | only after independent review and merge of this PR |

Gate 13E3 is not a release, signing or physical-device authorization. v1.3.0
stays the published release.

## 27. Independent review corrections (F1–F5, R-W6)

The independent review of PR #40 at `caa74a0` (base `576a3eb`, CI
48965503897 green) held the merge for five findings and one risk
clarification. This section records each one: what was found, the cause, the
change and its tests, the device evidence, and what remains. The rules of
§ 6 still apply: synthetic data, emulators 5560–5568 only, harness-invalid
runs recorded and never counted, NOT RUN never a pass.

**Builds used for the review** (all in worktrees without `key.properties`):

| Build | What | SHA-256 (prefix) |
|---|---|---|
| **D′** production debug of the corrections | every device row below unless noted | `82a38aa4b992a1e3…` |
| **T′** trace build of the corrections | D′ plus temporary `NRT` traces (celebration queue, overlay, sync, lifecycle); never committed, in a separate worktree | `990062bb93fa9473…` |
| T trace build of `caa74a0` | the review's original behaviour with the same traces | (recorded in `review/`) |
| v1.2.0 debug | `v1.2.0` tag, schema 6: the genuine older-schema fixture (F5B) | `16f0695b…` |
| **D″** production debug after the bottom-row fix | the F4 Minimum Day 2×1 and cached rows, F5C on API 36 | `26a1948895f2ab27…` |
| **R′** minified release of the final head | § 27.9 | `06a53d1297e723e1…` |

Harness, JSONL records, logs and screenshots: `~/nextrep-qualification/phase13e3/review/`.

### 27.1 F1: the W9 second First Rep celebration

**Cause of the reported second showing: a harness artifact.** The W9 harness
(`parity.py` → `celebration_seen` → `ui_nodes`) ran `uiautomator dump
/sdcard/ui.xml`, then read the file. During a cold start, while the new
activity has no window yet, the dump fails with `ERROR: null root node
returned by UiTestAutomationBridge.` and **leaves the previous file in
place**. The harness then read the first launch's card from the old file and
reported a "second launch" card.

Shown directly on API 31: the first dump after a cold launch failed and the file kept its earlier contents
(`marker-old`). With the trace build, the review's harness reproduced
"secondLaunch card" twice (fix build, trials 2 and 3). In both, the new
process had logged only `runtime start` when the harness saved its log
(19:36:00.54 vs 00.94); its Dart UI had not started, so it could not have
shown anything. The original W9 run 1 (`faults/api31.jsonl`, 2026-12-12
13:08:44, production debug `0da0293`) used the identical path and recorded the
identical string. It has no trace, so for that run this is strong
inference, not direct proof.

**Fix to the harness:** `ui_nodes()` deletes the file first, and a dump that
fails is "nothing seen", never the last screen. F1 runs are now judged from the
trace: exactly one First Rep celebration enqueued and one presented on a
visible UI, the unlock stored once, and a fresh process that completed its
sync without enqueuing it. The UI poll is kept as `verdictByUi`.

**Real defects found on the way (fixed):** with the stale-dump artifact set
aside, the trace build showed two genuine ways a once-only achievement
celebration could go wrong under A2's cached engine:

- **D1, a card "spent" unseen.** After Back or Home, the Dart UI keeps running
  with no activity showing it. A widget glass then triggers Today's background
  refresh, the sync stores First Rep, and the overlay "presents" the card. Its
  3.2 s hold and its haptic then ran with nothing on screen, and the card was
  gone before the user returned.
- **D2, two epochs' syncs re-celebrate.** `AchievementService` and
  `ReminderService` each had a **per-instance** `SerialQueue`. A relaunch
  rebuilds the epoch's providers while the previous instance may still be
  reconciling. An older run that read the history before the glass's commit
  could then **revoke** the unlock that a newer run had just stored, and the
  next run stored and celebrated it again. In tests the per-epoch queue
  reproduces exactly that (test 8, both modes).

**Changes** (`fix: preserve once-only achievements across cached-engine relaunch`):

- `achievementWorkQueueProvider`: one `SerialQueue` for the engine's whole
  run, shared by every `AchievementService` instance. Not tied to the
  epoch, deliberately.
- `CelebrationOverlay`: a card is presented only while the app is visible
  (`resumed`, or no lifecycle report yet) and no new launch is attaching.
  Otherwise it waits in the queue with no hold timer and no haptic. On
  `detached` (Back finished the activity), what that activity showed is
  marked seen. The haptic plays once per card (`markShown`/`wasShown`), even
  if the UI is rebuilt under it.
- `AppEpoch.relaunch` drops only celebrations an ended activity already
  showed (`dropFinished`). It no longer clears ones never seen.
  `beginRelaunch`/`cancelRelaunch` bracket a launch's attach, so the
  previous UI, briefly resumed, shows nothing meanwhile.
- `AchievementSync.run`: an ended epoch's instance starts nothing. A run
  that crossed a **restore** (`dataGeneration` changed) celebrates nothing
  derived from the replaced data.
- No schema change and no persistent shown-achievement table. Feedback is not
  disabled: sound, haptic and overlay behave exactly as before for a card
  the user sees.

**Tests** (`test/app/achievement_epoch_celebration_test.dart`, 17 tests; the
brief's 12 scenarios, numbered):

1. a widget glass earns First Rep but stores nothing;
2. the command and its `afterCommand` neither sync nor celebrate;
3. opening the app stores it once and celebrates it once;
4. a cached engine, then Back or Home, then a widget glass: the card waits
   unseen (no hold, no haptic) and is shown once on return. This is run for
   both Back and Home, plus 4b, where the previous UI resumes before the
   attach is known (one card, one haptic);
5. a fresh process after it was celebrated: nothing celebrated again;
6. Back before dismissal, then a relaunch: the card never comes back;
7. Back after dismissal, then a relaunch: nothing;
8. a relaunch while a sync that read the history before the commit is still
   running: one celebration with the engine-wide queue. The per-epoch queue
   (the old wiring) reproduces the double;
9. the app opens while a widget command is finishing: one celebration;
10. many triggers across two epochs: one celebration;
11. a restore: nothing from the replaced data is shown, and a later
    legitimate unlock is celebrated once;
12. undo and re-earn, unchanged.

Also tested: a restore drops a card that was waiting unseen, and an ended
epoch's sync after the relaunch.

**Device** (T′, the corrections with traces; verdict from the trace; INVALID =
no committed glass or no "+1" held, recorded with its reason, never counted):

| API | Cases (runs) | PASS | FAIL | INVALID |
|---|---|---|---|---|
| 31, quiet host | w9orig 3, cached_back 2, cached_home 2, back_before 2, back_after 2, fresh_after_back 2 | **13** | 0 | 0 |
| 31, loaded host (4 emulators + the Flutter suite, load ≈ 30) | the same 13 | 4 | 0 | 9 (7 `engineUnavailable`, 2 no "+1" held) |
| 36 | w9orig 2, cached_back 2, cached_home 1, back_before 1, back_after 1, fresh_after_back 1 | 3 | 0 | 5 (4 `engineUnavailable`, 1 Water not at 7) |
| 36, quiet host | w9orig 2, cached_back 1, cached_home 1, back_before 1, back_after 1, fresh_after_back 1 | **7** | 0 | 2 (precondition: First Rep already earned, after F5D left three habits complete; reclassified, `verdictAsRecorded: FAIL`) |

In every counted run the trace shows **one** First Rep celebration enqueued and
**one** presented on a visible UI. The unlock was stored once. A fresh
process (`fresh_after_back`, w9orig's second launch) finished its sync and
enqueued nothing.

Three counted runs (all API 31) were `verdictByUi: FAIL` with trace PASS. In each, the UI poll
missed the first card: the cold launch's sync came 14 s after the launch, beyond
the poll's 10 s, while the trace shows the card presented. Earlier runs on
the harness before the stale-dump fix are kept in the JSONL as superseded.

The original review build `caa74a0` with traces (T) on API 31 showed D1 directly: the
card was presented while the activity was gone. With T′ the trace shows it
waiting with `visible=false` and presented once on return.

### 27.2 F2: reminder reconciliation across UI epochs

**Reproduced deterministically, then fixed.** `ReminderService` had a
per-instance queue (D2 above), and the scheduler is one per process with its
own `_scheduled` diff. A relaunch or restore created a second service while
the first's reconciliation was held mid-`zonedSchedule`. The older plan could
then finish after the newer one. With the real `LocalNotificationScheduler`
over the plugin's channel (ids, titles and scheduled instants recorded), the
per-epoch wiring ends with the wrong reminders. Examples: a goal-reached
hydration reminder left scheduled, the old time after a Settings change,
reminders back after a restore, reminders on after "off".

**Change** (`fix: serialize reminder reconciliation across app epochs`):
`reminderWorkQueueProvider` is one `SerialQueue` for the engine's whole run,
passed to every `ReminderService`. A restore's `cancelAll` also runs on it.
This is not a new scheduler, worker, poll or permission.

No deadlock is possible: nothing inside a queued reminder operation waits for
another queued operation or for the achievement queue. A Water command is
never repeated: the queue orders reconciliation only, and the glass commits
before it.

**Tests** (`test/app/reminder_epoch_serialization_test.dart`, 13 tests).
Five scenarios run under both wirings (10 tests): the old per-epoch wiring
reproduces the older plan landing last, and the engine-wide queue ends equal
to a clean reconciliation from storage, with the glass committed exactly
once. The five:

- a relaunch while a widget reconciliation is held, then Today reaches the
  goal;
- a cold widget command as the process's first reconciliation, then a
  Settings time change after a relaunch (same ids, different times);
- a restore (epoch restart);
- reminders turned off after a relaunch;
- an unknown outcome.

Three more run on the engine-wide queue only: a scheduler failure in the
held reconciliation; several commands, a resume and a relaunch while the
first is held; and a same-epoch resume (already serialized before).

**Device** (API 36, D′; `f2.py`, 3 runs). Reminders (daily, reflection,
hydration 14:00–23:59) were set as synthetic preferences. The app was opened,
then Home. A widget glass took Water 7 → 8, the goal, which removes today's
remaining hydration reminder. NextRep was launched at once on the same
process (A2 relaunch). The plugin's pending list, the real AlarmManager
alarms and Water were compared with a clean reconciliation from storage
(a fresh process's launch):

- **3/3 PASS:** the same process; 52 pending ids = 52 real alarms at exactly
  the planned instants; equal to the clean plan; id 303 (today's last
  hydration reminder) removed by the glass; Water 8 once.
- This is the no-regression check on the device. The race window itself is
  timing-dependent, so the deterministic reproduction is the Dart suite
  above.
- The plugin's list stores naive UTC instants; the first comparison read
  them as local time, and the record was recomputed (noted in it).

### 27.3 F3: engine termination and transaction quiescence

**Finding:** the coordinator recovered a marker (publish, then delete) in the
same process after `CommandReply.Lost`, and `Lost` covered two cases:

- an error reply (Dart ended the transaction);
- an engine released mid-command, where no reply ever came, so the
  transaction may still be running on the database isolate.

**Invariant and change** (`fix: enforce transaction quiescence before widget recovery`):

- **NextRep never destroys its engine.** A source-boundary test checks that:
  - there is no `.destroy()` and no `FlutterEngineGroup`;
  - `shouldDestroyEngineWithHost()` returns `false`;
  - there is exactly one `FlutterEngine(app)`.
- **If an engine is destroyed anyway, the process fails closed.**
  `WidgetChannel.dispose()` calls `coordinator.engineDestroyed()` before it
  releases any waiting build or command. From then on:
  - no job in the process recovers a marker (traced `recovery quarantined`);
  - commands are refused `markerPresent`;
  - renders show today as uncertain;
  - only a new process recovers.
- **A command released without a reply** returns
  `Lost(engineGone = true)` and quarantines the same way. A reply-based
  `Lost` (an error from Dart) still allows a later same-process recovery.
  That is proven safe below.
- **Waits:** `BuildWaits.command` uses a 4 s soft deadline, then waits with
  no limit. The wait is uninterruptible (the interrupt flag is restored
  afterwards), and a failing soft-timeout callback can't end it.
- **Dart side** (`test/app/command_reply_quiescence_test.dart`): on a drift
  background-isolate database, as on the device, `runCommand`'s reply
  (committed, and an error) is sent only after COMMIT or ROLLBACK. A build
  on the same connection reads only after the transaction ends.

**The nine scenarios** (JVM `EngineQuiescenceTest`, 10 tests):

| # | Scenario (review numbering) | Test and result |
|---|---|---|
| 1, 2 | engine destroyed before or during the writes | `f3_1and2_…`: `UNKNOWN`, no Dart call after, marker kept; recovered only by a new process |
| 3 | destroyed after COMMIT, before the reply | `f3_3_…`: the glass stands once and is never repeated; recovered only by a new process |
| 4 | the destroy callback while the isolate is still in the transaction, on real `BuildWaits` and a real thread | `f3_4_…`: `UNKNOWN`; a queued publish runs and deletes nothing; the late COMMIT reply reaches nobody; a new engine in the same process publishes and the marker stays |
| 5 | a new engine in the same process | (inside 1–4) launch publishes with a new token, `P recovery withheld: quarantined`, today uncertain |
| 6 | a command or publish queued behind the held command | (inside 1–4) the command is refused `markerPresent` with no transaction; the publish runs after the command and recovers nothing |
| 7 | a channel error or malformed reply | `f3_7_…`: a reply, so the transaction had ended; a later job in this process recovers; the old token is never reopened |
| 8 | a late reply after the soft deadline | `f3_8_…`: awaited and counted (`COMMITTED`, marker deleted) |
| 9 | an exception in the build after the reply, or in the render during the wait | `f3_9_…` (2): the marker is kept and a later job recovers it; a render exception never ends the wait |
| — | interrupt; disposal; source boundary | an interrupt doesn't end the wait (flag restored); disposal releases a wait as `engineGone`; NextRep never destroys its engine, and dispose quarantines before releasing waits |

Preserved: marker durability (fsync before BEGIN), the any-date marker rule,
one commit per token, no replay, one engine, H8, SerialRenderer.

### 27.4 F4: interactive widget text scale

**Change** (`fix: improve hydration widget configuration-change handling`):

- **Configuration re-render (live process).** `ConfigurationRerender`
  registers `ComponentCallbacks` on the application, once per process. A
  change of font scale, density or font weight queues one coalesced
  `renderAll("configuration")` on a daemon thread, through the process's
  `SerialRenderer`. It is render only:
  - no engine start;
  - no snapshot, marker or tracking write;
  - no coordinator job;
  - no polling;
  - no new permission or component.
- **Text sized in dp at render.** Quick Hydration's six text sizes are
  converted with `TypedValue.applyDimension(COMPLEX_UNIT_SP, …)` at render
  and set as `COMPLEX_UNIT_DIP`. The real (non-linear, API 34+) font scale
  is applied, and a launcher that re-inflates the last views at a new
  scale keeps the measured fit instead of clipping. Arc Progress is
  unchanged (still SP; Option A unaffected).
- **Stacked bottom row (found on the device, fixed).** The narrow layout
  always lays out the bar (invisible when not drawn) with its 8 dp start
  margin. The fitter didn't count that margin, so where the date, the bar
  margin and the button fitted within 8 dp of the width, `LinearLayout`
  squeezed "+1 glass". The API 36 launcher showed this at 2×1 (165 × 104 dp,
  1×, Minimum Day): the pill was cut on the right beside "Sat 12 Dec". The
  fitter now counts it. The usual 2×1 at 1.3× now goes side by side (still
  complete, with "+1"). JVM `f4_theStackedBottomRowNeverSqueezesTheButton`
  checks the bottom row against every size, scale and state. The existing
  test `theUsualTwoByOneStacksTheButtonUnderWaterAndTheCount` was adapted:
  at 1.3× it had asserted the squeezed stacked layout.
- **Minimum Day 2×1.** Wordings are tried fewest lines first. "Goal reached"
  and "Minimum Day" are bound with no-break spaces. At 2×1 (165×95 dp) the
  status is now one line, "1 / 3 · Minimum Day", beside "+1 glass"; it
  wrapped to three before. Where "+1" can't keep 48×48 dp, it is still
  withheld with the date and count kept.

**Dead and cached processes (owner decision E3-G2).** With no NextRep
process, nothing hears the change. **Also measured: Android defers a
configuration change to a cached process** (`curProcState` ≥ 16, behind
other apps) until it leaves the cached state, on API 31, 34 and 36 alike:
no re-render while cached, then `render configuration` as soon as NextRep
is opened. In both cases the launcher shows the last render, sized in dp:
nothing is clipped and "+1" keeps its 48 dp, but the text isn't larger
until the next render. That next render is any publish, opening NextRep,
midnight, a time change, a launcher update or a resize. Android offers no
provider callback for font scale. Waking or starting a process for it would
need a new background mechanism, which the brief forbids.

**For the owner (E3-G2):** accept this limit for stage I (recommended; it
is safe and legible), or require a different approach in a later phase.

**Device** (API 36, Pixel launcher, D′, then D″ for the bottom-row fix;
`f4.py`, `f4states.py`). Each step changed the font scale (or display size)
and photographed the home screen with **no** render requested. Per step it
recorded the launcher's nodes, the renders logged, engine starts and C jobs,
the snapshot, marker and database bytes, and the process id and state:

| Group | Steps | Result |
|---|---|---|
| App foreground, 2×1 | 1.0 → 1.3 → 2.0 → 1.3 → 1.0 | `render configuration` on each of the 4 changes, same process; 1.3×: side by side with "+1"; 2×: "Water 7 / 8 · Sat 12 Dec", "+1" withheld (read only) |
| Cached after Home (`procState` 15), 2×1 and wide | the same cycle | 4/4 re-rendered (2×1 on D′ and D″; wide on D′) |
| Truly cached (behind other apps, `procState` 16, then frozen) | the same cycle, then the app opened | no re-render while cached; the deferred change rendered when NextRep opened. Meanwhile the launcher kept the previous dp-sized fit: whole "+1 glass", nothing clipped (`api36-2x1-cached-true-font2.0-no-render.png`) |
| Killed (no process), 2×1 and wide | the same cycle, then a launcher update | no process, no render, nothing clipped; the next render (a launcher update) fitted 2× |
| Display size larger (density × 1.15), cached | larger, then 1.3 → 2.0 → 1.3 → 1.0, then default | re-rendered at each change; "7 / 8 glasses" at 1×, "+1" withheld at 2× |
| States at 2× and 1×, wide: goal reached, stale (device clock two days back), uncertain (a real marker: kill at `C marker written`), needsUpdate (the genuine v6 database copied in, a held "+1" refused `needsUpdate`, then the device's own database restored), Minimum Day | each state rendered at 2.0 and 1.0 | each legible, never clipped, never ambiguous: "Goal reached", "Updated 12 Dec · Open NextRep to update", "Open NextRep to check today's Water", "Open NextRep to finish updating", "1 / 3 · Minimum Day" with "+1 glass" |
| Minimum Day, 2×1, D″ | 1.0, 1.3, 2.0 | 1×: "1 / 3 · Minimum Day" on one line, "12 Dec" beside a whole "+1 glass"; 1.3×: two lines, "+1" withheld; 2×: "Water 12 Dec / 1 / 3 · Minimum Day", "+1" withheld, nothing cut |

Throughout: no engine start, no C job, and the snapshot, marker and database
bytes were unchanged by every configuration step. Screenshots:
`review/shots-f4/`. One early cached run is **NOT JUDGED**: the process state
wasn't recorded yet and it didn't re-render, consistent with the cached
deferral found later.

### 27.5 F5

**F5A, W35 V1 same-second ABA** (automated, production path):

- Dart `w35_v1_same_second_aba_test.dart` (2), with a fixed clock: the
  value and stamp go (3, s) → widget commit (4, s) → Today "−" → (3, s).
  The version-only H8 guard **accepts** the consumed render again, and a
  stamp one second later is refused `staleRender`.
- JVM `W35SameSecondAbaTest` (1): the consumed token is refused
  `tokenNotCurrent` with the version identical. **S3, not H8, prevents the
  replay.**

**F5B, W54 with a genuine older-schema database** (API 34, D′): a v1.2.0
debug build was installed, onboarded through its own UI and given 2 glasses.
Its schema-6 database was copied aside (`user_version` 6, SHA-256
`7a982517…`, 1 session / 7 habits / 1 progress row). D′ was then installed
over it with `-r`, never launched.

- **Part A:** the bound widget shows "NextRep Water. Open NextRep." with no
  "+1", after bind, a launcher update and a resize. No engine started, and
  the database bytes were unchanged.
- **Part B:** a token held from a migrated launch, then the genuine v6 file
  copied back (never a `user_version` rewrite):
  - The held "+1" (cold, headless) was refused `needsUpdate`, and the
    snapshot's token was withdrawn (`blocked: needsUpdate`).
  - "Open NextRep to finish updating", with no "+1", was shown after a
    launcher update, a resize, a time change, **midnight** (00:00:15,
    still `needsUpdate`, no token) and a **reboot**.
  - The held token again: refused `needsUpdate`.
  - `user_version` stayed 6 and the bytes were unchanged throughout.
  - A normal launch migrated to 7, with data intact (1|7|1|0; Water row
    2026-12-12 = 2). It published a new token; a fresh "+1" committed one
    glass. The old token stayed `CANCELED` by the platform and was refused
    `tokenNotCurrent` app-side.
  - **PASS** (1 run each part; `f5b-api34.jsonl`).

**F5C, W58 token-class matrix** (`replay.py`, D′ on 26/31/34, D″ on 36;
a separate `AppWidgetHost` app holding real PendingIntents). Each case
separates:
- the platform's answer to `PendingIntent.send` (`sent` / `CANCELED`);
- the app-side delivery of the same extras (root shell, explicit);
- the coordinator's decision (`C end: …`);
- the transaction and ledger outcome (Water value and stamp, XP rows).

| # | Token class | Case | 26 | 31 | 34 | 36 |
|---|---|---|---|---|---|---|
| 1 | current, unconsumed, then force-stop | `w58stop` | PASS | PASS | PASS (re-judged) | PASS |
| 2 | consumed, marker outstanding (process SIGKILLed at `C marker written`) | `w58marker` | PASS | PASS | PASS | PASS |
| 3 | consumed after recovery | `w58stop`, `w58marker` | PASS | PASS | PASS | PASS |
| 4 | superseded | `w58sr` | PASS | PASS | PASS | PASS |
| 5 | cancelled (goal reached) | `w58cancelled` | PASS | PASS | PASS | PASS |
| 6 | removed instance | `w58sr` | PASS | PASS | PASS | PASS |
| 7 | current, held across `pm clear` | `w58clear` | PASS | PASS | PASS | PASS |
| 8 | restore with identical ids, values and stamps (version recurs) | `w58clear` | PASS | PASS | PASS | PASS |
| 9 | newly published | every case's last step | PASS | PASS | PASS | PASS |

What the runs showed:
- **Platform delivery:**
  - a cancelled, superseded or consumed token's `send` is `CANCELED` on every API;
  - after force-stop, 36 cancelled the current token's `send` (its extras then
    committed once app-side), while 26/31/34 still delivered it
    (a process started for the broadcast). On 26 that cold command was
    refused `engineUnavailable` before any write, and the app-side extras
    then committed once.
- **Receiver and coordinator:** every app-side delivery of an old token is
  refused:
  - `tokenNotCurrent` (consumed, superseded, cancelled, restored);
  - `markerPresent` (marker outstanding: no transaction opened);
  - `noSnapshot` (after `pm clear`).
- **Ledger:** the current token committed **exactly once** in total.
  Consumed, superseded, cancelled, removed and restored tokens wrote
  nothing. In class 8 the restored version recurred and was still refused.
  The marker was recovered by the next launch, and a newly published token
  committed one glass.

**Invalid runs (recorded, not counted):**
- **API 26:** 1 harness error. adbd wasn't root after the boot, so the
  database reads failed.
- **API 34:** 8 runs, from cascading state after the first `w58clear`
  harness error. That error ran `pm clear` before a held render was ready,
  and the restore never ran, leaving no snapshot until the next launch.
  The 8 runs:
  - `KeyError`s and `TypeError`s;
  - a marker detected under the wrong file name;
  - one force-stop run whose "consumed" token was never consumed (refused
    `engineUnavailable` under load), reclassified **INVALID**.
- **API 34, re-judged PASS (`verdictAsRecorded: FAIL`):** one force-stop
  run. After the force-stop the platform delivered the current token, and
  its cold command (queued at 303.341, before the root broadcast at
  303.817) committed at 306.019. That was after the 10 s settle window,
  so the commit fell in the next window. The log shows the current token
  committed once and the consumed one refused `tokenNotCurrent`.
- **API 36:** 1 operator-stopped run, before Minimum Day was turned back
  off; no record. Its one Water glass is in the data.
- **Harness fixes:**
  - the W58 cases wait for a "+1" render with extras;
  - force-stop requires two distinct tokens;
  - tracebacks are recorded.

**F5D, Perfect Day through the widget vs Today** (API 36, D′, `f5d.py`, 1 run, **PASS**):
- **Setup:** Workout, Learning and No Junk Food were completed in Today, and
  Water was left at 7 of 8. The app was then killed, and the widget's
  "+1" (cold, headless) completed the day.
- **Ledger:** `habitCompleted|15|water` and `perfectDay|30` (one each),
  identical to Today's own path (Today "−" then "+"). No duplicate.
- **Arc widget:** 3 of 4, then 4 of 4.
- **Widget path:** no completion sound, no vibration, no activity started,
  no Perfect Day or level overlay.
- **Next app open:** the sync stored `first_perfect` and celebrated
  "Clean Sweep" once. A second open showed nothing.
- **Control:** Today's glass played `iceCrystal.perfectDay`, vibrated, and
  showed the Perfect Day overlay, as before.
- **Re-judged PASS** (`verdictAsRecorded: FAIL`): the first judge matched
  "Perfect Day" inside the Clean Sweep achievement text.

**F5E, marker `startedAt`:** now Unix **seconds**
(`floorDiv(nowMillis, 1000)`). Exact-unit test
`theMarkersStartIsInUnixSecondsExactly` (1 765 180 812 999 ms →
1 765 180 812). `aMarkersStartIsNeverUsedForExpiry`: a marker dated
far in the past still blocks, and nothing reads `startedAt`.

### 27.6 R-W6 (documentation)

Three different things share the word "reminders":

- the **plugin's pending entries** (`flutter_local_notifications`' own
  saved list);
- the **real AlarmManager alarms** (`dumpsys alarm`, `ScheduledNotificationReceiver`);
- the **computed plan** (what `ReminderService` would schedule from storage now).

The W59 interrupted reconciliation (kill between `cancelAll` and scheduling)
left **0 real alarms**; the plugin list and the plan disagreed until the next
reconcile.

The risk covers **every** daily, reflection and hydration reminder, and
there is **no upper time bound**: nothing restores them until the app's next
launch or resume, or the next widget commit (§ 11). It stays **open
for Gate 13I** (E14), distinct from F2: F2 is two reconciliations racing
inside one process (fixed); R-W6 is one reconciliation interrupted by
process death (accepted for development, not fixed). No scheduler redesign
was made.

### 27.7 Effect on W1–W59, Q1–Q15 and RR1–RR17

Rows not listed are unchanged: their tests still pass in the counts below,
and no change touched their path.

| Row | Before the review | Now |
|---|---|---|
| W8 / Q1 | Perfect Day XP through the widget automated only | **PASS on device** (F5D): identical ledger rows, one Perfect Day |
| W9 | OPEN (one unexplained second showing) | **PASS**. The cause: the harness read a stale UI dump (demonstrated; for the original run, a strong inference). Real defects D1 and D2 were fixed, with 17 Dart tests. API 31 quiet host 13/13, API 36 quiet host 7/7, by trace (§ 27.1) |
| W10 | PASS | PASS, re-checked with Perfect Day (F5D): no widget sound, haptic or overlay |
| W12, W31, Q12, RR17 | PASS | PASS, plus F2: reconciliation is serialized across epochs (13 Dart tests; device 3/3 with real alarms) |
| W35 / Q4 | V1 automated (version only) | V1 on the production path with a fixed clock (Dart 2, JVM 1): the version recurs and the token refuses. On device still **NOT RUN** (three writes in one second) |
| W54 / Q11 / RR11 | `user_version` lowered by one | plus a **genuine v1.2.0 schema-6 database**, never rewritten: refused across renders, resize, a time change, midnight and a reboot; then migrated once (§ 27.5). The signed upgrade rehearsal stays 13I |
| W58 / Q4 / Q9 / RR16 | force-stop, superseded/removed and clear/restore on 5 APIs | plus the **nine token classes** on 26/31/34/36, each layer separated (§ 27.5) |
| Q8 / RR14 | marker recovered after any reply or later job | plus **quiescence**: never recovered in a process whose engine went away without a reply (F3) |
| A11 / text scale (§ 17) | clipped at 2× until the next render | dp text sizing, never clipped; live-process re-render; cached and dead processes keep the previous fit until the next render (F4) |

### 27.8 Arc Progress regression

The Arc layouts, `ArcWidgetSizing`, `ArcWidgetContent` and the Arc text
units (SP) are unchanged, so Option A (E2-G2) and every Arc wording are as
merged. The only Arc-adjacent change: a configuration change in a live
process now also re-renders Arc Progress through the same `renderAll`
(`render configuration: ACTIVE to 1 of 1` beside the Water render). Arc's
13E2 tests and `TwoProviderRenderTest` pass inside the counts below. The F5D
run showed the Arc widget moving 3 of 4 → 4 of 4 after the widget's glass.
The F4 state runs re-rendered both widgets.

### 27.9 Regression, builds and audit (final head)

| Check | Result |
|---|---|
| `dart format --set-exit-if-changed lib test integration_test` | 0 changed (486 files) |
| `flutter analyze` | No issues found |
| `flutter test` | **3,344** passed, 0 failed (3,308 before the review; +36) |
| JVM `:app:testDebugUnitTest` | **299** passed, 0 failed (280 before the review; +19) |
| `flutter build apk --debug` | built |
| `flutter build apk --release` (R8; debug-signed, worktree without `key.properties`) | built, 68.8 MB, SHA-256 `06a53d1297e723e1…` (R′) |
| `android_component_audit.dart` on it | passed: 22 components (expected 22), 4 exported (MainActivity, SystemJobService, DiagnosticsReceiver, ProfileInstallReceiver), 7 permissions; both widget providers and the action receiver not exported, main process, home screen only, no polling, no configuration |
| `flutter build ios --simulator` | built (`Runner.app`) |
| Trace and fault code | none: 0 matches for the T′ trace tag and fault hooks in `lib`, `android/app/src/main`, `ios/Runner`; T′ was built only in a separate worktree |
| Unchanged | version `1.3.0+4`, schema v7, backup writer 4 / readers 1–4, 32 achievements, 7 permissions, 22 components (4 exported), the allowlist, dependencies (`pubspec.yaml`/`pubspec.lock` untouched), signing |

**Existing tests changed, and why:**
- `arc_widget_boundary_test`: the expected widget file set includes
  `ConfigurationRerender.kt`. A new test pins it to render only, with no
  engine, coordinator, store, marker, alarm, handler or schedule, and to
  installation by the two render paths.
- `CommandJobTest`: the "Lost" test now names a reply-based `Lost` (an
  error from Dart), and the dead-process test uses
  `Lost(engineGone = true)`. Two marker-unit tests were added.
- `WaterWidgetSizingTest.theUsualTwoByOneStacksTheButtonUnderWaterAndTheCount`:
  at 1.3× it expected the stacked layout that squeezed "+1" by 8 dp. It now
  expects the complete side-by-side fit (§ 27.4).

### 27.10 Limitations, NOT RUN and open items after the review

- **Open, for the owner (E3-G2):** a text-scale change reaches a widget only
  through a live, non-cached NextRep process. Cached processes (deferred by
  Android) and dead ones keep the previous dp-sized fit, never clipped, until
  the next render.
- **R-W6 open for Gate 13I** (§ 27.6). Not changed.
- **W35 V1 on device NOT RUN** (three writes within one second; covered on
  the production path with a fixed clock).
- **Physical devices, the signed upgrade rehearsal, minified fault injection,
  OxygenOS:** NOT RUN, as before (§ 25).
- **Harness limits:**
  - F1 is judged from temporary traces in T′, which is never committed;
    T′ doesn't include D″'s bottom-row fit, which F1 doesn't touch.
  - The race in F2 is deterministic only in the Dart tests; the device run
    shows no regression.
  - Emulator cold starts under host load produce `engineUnavailable`
    refusals (safe, nothing written). They are counted INVALID.

### 27.11 Gate 13E3 after the review (since approved, § 29)

As written before the owner's approval (§ 29). The decisions of § 26 stand, with these changes:

| # | Change from the review |
|---|---|
| E3-G2 | Decide: the text-scale behaviour of § 27.4 (live-process re-render; cached or dead processes keep the dp-sized fit until the next render); the Minimum Day 2×1 layout (now one line beside "+1" at 1×; read only at 1.3× and 2×); the read-only fallback. Arc Option A is unchanged and doesn't authorize Quick Hydration's fallback |
| E3-G5 | Add F3's quiescence rule: no same-process recovery after an engine loss without a reply |
| E3-G7 | F2 fixed; R-W6 (process death mid-reconcile) stays the 13I decision |
| E3-G10 | W9 is no longer open. The evidence supports **GO for stage I**; stage R stays mandatory before release |
| E3-G11 | **Weekly Focus in v1.4.0: owner decision, unchanged** |
| E3-G12 | Next phase only after the independent review of these corrections and the merge of PR #40 |

## 28. Final review: achievement restore integrity (F1-R)

The independent review of `32c72fd` (CI 48993631432 green) accepted F1–F5's
corrections and held the merge for one source-level concern. It was not a
reproduced device failure.

**The concern:** `BackupService.restore` runs `_store.replaceAll` outside the
engine-wide achievement queue, and `AchievementSync` checks
`dataGeneration` only after reconciliation wrote. The review's interleaving:
1. an older sync derives its earned list from the old history;
2. it is held before `reconcileUnlocks` writes;
3. a restore replaces the data with a backup holding "the same Arc ID" and
   a different history;
4. the older sync is released and writes into the restored Arc.

The review also noted that test 11 ran a healing sync before it checked the
stored rows.

### 28.1 Result: disproven, with the guarantee named

The interleaving was run with the app's own providers:
- a real drift database opened as the app opens it (`PRAGMA foreign_keys = ON` in `beforeOpen`);
- the real `DriftBackupStore`, `BackupService` and `AchievementService`;
- the real `DriftAchievementRepository`, wrapped only to hold
  `reconcileUnlocks` after the earned list was derived and the arc resolved.

The stored rows were read **immediately** after the release, before any
other sync. On the unchanged production code nothing reached the restored
data, in every scenario.

**Why (the mechanism, and its limits).** The review's premise, a restored
Arc keeping its id, doesn't hold. Two parts of the existing design keep a
stale write out:

- **Ids are never reused.** `DriftBackupStore.replaceAll` shifts every
  restored arc id past every id the database has ever used:
  `_idOffset() = max(sqlite_sequence, MAX(id))`, and the arc table is
  `AUTOINCREMENT`. Its documentation names this case ("nothing still holding
  an old id … a reconcile in flight … can read or write a restored arc by
  mistake: it finds no arc instead"). Only a database that never had an arc
  keeps a backup's ids, and there no older sync has an arc to reconcile.
- **Every read and write in a sync is keyed by the arc id it resolved first.**
  `_reconcile(session, …)` reads history, reflections and unlocks by
  `session.id` and writes by it. Wherever an older sync is held, any step
  after the restore therefore names an arc that no longer exists:
  - **its insert** is refused by the `achievement_unlocks.session_id`
    foreign key, and the transaction rolls back (`PersistenceFailure`,
    reported locally like any failed sync; nothing celebrated);
  - **its revocation** finds no rows of that arc and deletes nothing;
  - **its reads** find no history.

A sync that only *starts* after the restore resolves the restored arcs and
reconciles them under the ordinary rules, exactly as the new epoch's launch
sync does. `AchievementSync`'s `dataGeneration` check keeps an ended epoch's
run from celebrating.

**Change:** no production code changed for F1-R. No coordination boundary
was added, because the stale write can't happen. Adding a lock would have
been a redesign the brief rules out.

### 28.2 Tests

New file `test/app/achievement_restore_integrity_test.dart`, 11 tests (commit `65ab8e9`). Each
scenario's final assertions read every stored unlock (arc id, key, date and
time) **before** any healing sync.

| # (brief) | Scenario | Immediate result |
|---|---|---|
| 1–4 | Old sync earns First Rep **today**; restore a backup at 7 of 8; release | rows `[]`; the sync refused (`PersistenceFailure`, the replaced arc gone); restored Water 7; restored id > old id |
| 5 | Old sync earns First Rep dated **day 1**, run on day 2 (a historical unlock no later sync could revoke); restore; release | rows `[]`; refused; still `[]` after the app's sync |
| 7, 8 | Old history no longer earns today's First Rep (would **revoke** it); restore a backup holding it; release | the restored unlock is unchanged (key, date, `unlocked_at`): not revoked, not re-dated |
| 8 | A restored **historical** unlock (day 1), restore on day 2 | exactly as supplied, before and after the app's sync |
| 6 | Restore an **ended** Arc over a live copy whose old sync earns First Rep | rows `[]`, status ended; refused; still `[]` after a sync |
| — | A sync queued behind the held one | runs after the restore on the restored arc only; nothing changes |
| — | The guarantees | `PRAGMA foreign_keys` = 1; a restore never reuses an id (again on a second restore); a write naming the replaced arc is refused and changes nothing |
| 9 | Same-engine relaunch with a held sync | one unlock, one celebration (the engine-wide queue, unchanged) |
| 10 | After a restore, a widget glass completes Water | stored once and celebrated once |
| 11 | Failures: a restore whose store fails (nothing replaced) while a sync is held; a refused stale write | the restore reports the failure and the held sync completes normally on the unchanged data; after the refusal the achievement and reminder queues run at once; an ended epoch's sync starts nothing |
| 12 | Deadlock: a restore through the Data & Backup controller while the Arc widget invalidation is held, the reminder queue is held, an achievement sync is held and a widget command is in flight | all complete (10 s bound); one widget hold released; the backup restored as supplied (Water 6, no unlock); both queues run afterwards |

**Existing test 11 tightened**
(`achievement_epoch_celebration_test.dart`): the stored unlocks are now
asserted empty right after the held sync and the restore finish, before
the next sync.

**Sensitivity (mutation probe, not committed).** `_idOffset` was made to
return 0 (ids reused, the review's premise), and both files were run:
**9 tests failed**. The failures included:
- the stale First Rep inserted into the restored arc, today and dated day 1;
- today's restored unlock revoked (`revoked (first_rep)`);
- an unlock inserted into the restored ended arc;
- tightened test 11.

The probe was reverted; `lib/` has no diff.

### 28.3 Preserved

Unchanged, and untouched by this step:
- F1–F5's corrections, including the engine-wide achievement and reminder
  queues and `dataGeneration`;
- the achievement rules (past unlocks permanent; today's provisional; ended
  arcs never reconciled);
- F3's invariant (a process with an unresolved engine-loss marker never
  clears it by any recovery path; no Kotlin change);
- A2, S3, canonical tracking, H8, H9, the RemoteViews layouts, Arc Option A
  and the notification scheduling policy;
- permissions, components, dependencies, version, schema and backup format.

### 28.4 Regression (final head)

| Check | Result |
|---|---|
| `dart format --set-exit-if-changed lib test integration_test` | 0 changed (487 files) |
| `flutter analyze` | No issues found |
| `flutter test` | **3,355** passed, 0 failed (3,344 + the 11 above) |
| JVM `:app:testDebugUnitTest` | **299** passed, 0 failed |
| `flutter build apk --debug` | built |
| `flutter build apk --release` (R8; worktree without `key.properties`) | built, 68.8 MB, SHA-256 `06a53d1297e723e1…`: **identical** to § 27.9, as expected with no production change |
| `android_component_audit.dart` on it | passed: 22 components (expected 22), the same 4 exported, the same 7 permissions |
| `flutter build ios --simulator` | built |

### 28.5 Acceptance status and owner decisions

- **Accepted by the review:**
  - W9 closure (F1);
  - F2's engine-wide reminder serialization;
  - F3's fail-closed recovery quarantine;
  - F5A–F5E;
  - F4, subject to E3-G2.
- **F1-R:** closed as disproven, by the tests above and the mechanism named.
- **Gate 13E3** (as written before the owner's approval, recorded in § 29):
  - **E3-G2:** accept the text-scale limitation (§ 27.4);
  - **E3-G11:** whether Weekly Focus is in v1.4.0 (an explicit owner
    decision);
  - the rest of § 26 and § 27.11.
- **R-W6** stays open for Gate 13I.
- No physical-device work, signing or publication. v1.3.0 is unchanged.

## 29. Gate 13E3 outcome: owner approval

**Final independent technical review.** The review of PR #40 at `caa74a0`
held the merge for F1–F5 and R-W6 (§ 27). At `32c72fd` it accepted:
- the W9 achievement celebration closure;
- F2's engine-wide reminder serialization;
- F3's fail-closed marker recovery quarantine;
- F5A–F5E;
- F4's configuration-change handling, subject to the owner accepting the
  documented text-scale limitation.

It held the merge for one source-level concern, F1-R, which was disproven
with no production change (§ 28). The final independent technical review
then covered head **`78523eae9048223e433042390926c30efb00a7e8`** (CI
49005111460: "Format, analyze and test" and "Android builds and
permission audit" both succeeded). The owner approved Gate 13E3 following
it.

**Owner decisions (12 Dec 2026), for development:**

| # | Decision |
|---|---|
| E3-G1–E3-G12 | **Approved for development** |
| E3-G2 | **Accepted:** the documented cached/dead-process text-scale limitation (§ 27.4), the Minimum Day layout, and the safe read-only fallback |
| E3-G5 | **Accepted:** the fail-closed marker recovery quarantine (F3, § 27.3) |
| E3-G7 | **Accepted** the reminder interruption risk for continued development only. **R-W6 remains open** for final reconsideration at Gate 13I |
| E3-G10 | **Interactive widget stage-I GO approved** |
| E3-G11 | **Weekly Focus is included in v1.4.0**, subject to the approved specification and separate Phase 13F qualification |

**Still required (retained, not waived):**
- physical-device qualification (13H), including the OxygenOS lock screen
  and hub (Q13);
- accessibility on physical devices, including TalkBack;
- privacy checks;
- minified fault injection;
- the signed upgrade rehearsal (13I);
- every stage-R column of § 21 and § 22.

**What the approval is not:**
- not a merge: PR #40 stays open and unmerged;
- not a release, signing or publication authorization;
- not a physical-device authorization;
- not a start of Phase 13F, which this phase doesn't begin (E3-G12: the
  next phase only after this PR is merged).

v1.3.0 stays the published release. This record is documentation only: the
implementation at `78523ea` is unchanged.

## 30. Merge record (PR #40)

Recorded in Phase 13F's first commit (documentation only), from the
repository and GitHub as verified on 13 December 2026.

| Item | Record |
|---|---|
| Owner approval | "Phase 13E3 independent repository verification completed. Approved for merge" (13 Dec 2026), with the stale `main` reference in PROJECT_STATE.md corrected first |
| Correction before the merge | `68f52ea` (documentation only): PROJECT_STATE.md's `## Repo` line named `576a3eb` as Phase 13E2's merge with its final PR-head and post-merge CI runs |
| PR | #40, "Phase 13E3: Interactive Quick Hydration Widget", **squash-merged** 13 December 2026 05:19:28 UTC through the protected `main` (ruleset "Protect main": PR required, "Format, analyze and test" required; no bypass) |
| Merge commit on `main` | `643f9ccee0028dc921c54c39f0228177713c97ca`, single parent `576a3eb` |
| PR head at merge | `68f52eaf07f4d9eb76ef1dfc0462e724e8b8eb66` (the merge was pinned to it with `--match-head-commit`) |
| Final PR-head CI | [49068049140](https://github.com/arunachaleswaranms/NextRep/actions/runs/49068049140) on `68f52ea`: "Format, analyze and test" and "Android builds and permission audit" both success |
| Post-merge CI | [49071039025](https://github.com/arunachaleswaranms/NextRep/actions/runs/49071039025) on `643f9cc` (push): "Format, analyze and test" and "Android builds and permission audit" both success |
| Merged-tree integrity | `643f9cc^{tree}` = `68f52ea^{tree}` = `9c8c7d35…`; `git diff 68f52ea 643f9cc` empty; `576a3eb..643f9cc`: 91 files |
| Authorization | **Phase 13F** (Weekly Focus persistence) authorized by the owner after successful post-merge verification, strictly within the approved specification |

**What carries forward unchanged.** R-W6 stays open for final
reconsideration at Gate 13I (E3-G7). Every outstanding physical-device and
release-stage requirement of § 29 is retained, not run and not waived by
the merge:
- physical-device qualification (13H), including the OxygenOS lock screen
  and hub (Q13);
- accessibility on physical devices, including TalkBack;
- privacy checks;
- minified fault injection;
- the signed upgrade rehearsal (13I);
- every stage-R column of § 21 and § 22.

The merge is not a release, a signing, a version bump or a physical-device
authorization. v1.3.0 stays the published release.
