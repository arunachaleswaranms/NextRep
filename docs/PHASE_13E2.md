# Phase 13E2: NextRep v1.4.0 Android Arc Progress widget

**Status: IMPLEMENTED AND EMULATOR-QUALIFIED ON THE BRANCH; PR open, not
merged. Gate 13E2 (E2-G1–E2-G11) pending the owner.**

Branch `phase/13e2-v1.4-arc-progress-widget`, worktree
`~/labs/NextRep-13E2`, based on `main` `aaf2d7d`. A production,
read-only Arc Progress home-screen widget for Android, and the snapshot
and coordinator foundation Phase 13E3 extends. Nothing here is a release:
version `1.3.0+4`, no signing, no publication.

Results use PASS, FAIL, NOT RUN or N/A only, each with its evidence.
"Observed" means seen on an emulator, in a test run or in a file;
"assumed" means reasoned but not observed. Evidence paths are relative to
`~/nextrep-qualification/phase13e2/` (local, not in the repository; no
personal data: a synthetic backup and synthetic fixtures only).

Contents: 1 baseline · 2 authorization · 3 design · 4 layouts · 5 states
· 6 snapshot builder · 7 format and validation · 8 storage and backup ·
9 coordinator · 10 triggers · 11 destructive ordering · 12 provider ·
13 time and midnight · 14 A16/A17 · 15 markers · 16 multiple instances ·
17 API matrix · 18 threat model · 19 unauthorized intents ·
20 components · 21 CI and release audit · 22 accessibility · 23 battery
and network · 24 performance · 25 visual evidence · 26 A1–A17 ·
27 RO and RR · 28 regression · 29 limitations · 30 13E3 handoff ·
31 Gate 13E2.

## 1. Verified baseline

Observed on 8 December 2026 before and during the phase:

| Item | Expected | Observed |
|---|---|---|
| `main` | `aaf2d7d3c4c791f7341a85fc23853059ae730b3a` | `origin/main` = `aaf2d7d3c4c7…0b3a` |
| Phase 13D reviewed head, PR #38 | `5d4e54d`, merged | merged |
| Final PR CI 47996186646 | success | head `5d4e54d`, success; both jobs success |
| Post-merge CI 48002916524 | success | head `aaf2d7d`, success; both jobs success |
| Open PRs | none | 0 |
| Flutter / JVM tests | 3,175 / 93 | the baseline counts of the Phase 13D record |
| Version, app ID, min API | `1.3.0+4`, `com.nextrep.nextrep`, 24 | unchanged (`pubspec.yaml`, Gradle) |
| Schema, backup writer / readers, achievements | v7, 4 / 1–4, 32 | unchanged (no Dart domain or data change in this phase) |
| Permissions, components | 7, 19 | 7, 19 in the `aaf2d7d` release APK (`baseline/permissions-aaf2d7d.txt`, `baseline/manifest-aaf2d7d.txt`) |
| Latest release | v1.3.0 | tag `v1.3.0` → `bba684b`; asset `NextRep-v1.3.0-android.apk`, 68,142,073 bytes, digest `sha256:a706759703f8894c2ef33772bb7d48a04e23fb0685b0e0639ffce8997754ec7f` |

The published APK, its checksum asset and the tag were only read, never
changed. The signer fingerprint was not re-derived (no signing material
was touched in this phase).

## 2. Owner authorization

The owner merged Phase 13D and authorized Phase 13E2 only: the read-only
Arc Progress widget and the production snapshot and coordinator
foundation. Not authorized, and not implemented: the Quick Hydration
widget, `WidgetActionReceiver`, interactive +1 Water, a headless engine,
transaction guards, production marker creation, render-token generation,
widget Undo, Weekly Focus, a new schema or backup format, signing and
publication.

Isolation: all work in the worktree; the trusted checkout `~/labs/NextRep`
untouched. Emulators: disposable AVDs `NextRep13E2_API24`, `_API26`,
`_API31`, `_API34` and `_API36`, with a `.qualification` application-ID
suffix added by a script at build time and never committed. No physical
device was used.

## 3. Design and product rationale

The widget brings the Arc journey to the home screen without opening the
app: the day ("Day 18 of 92"), the Arc's progress, today's habit count
and a date stamp, in the Phase 13B Winter palette (a dark navy card, a
mountain mark, a static ridge on the large layout). It is read-only: a
tap opens NextRep; there are no buttons.

Design rules carried from the specification:

- **Honest:** every render is visibly dated. The widget never shows a day
  the app hasn't computed: outside the snapshot's seven dates it says
  "Last updated …" and "Open NextRep to update".
- **Private:** no habit names, journal text, XP, streaks or reflections on
  the home screen (A8). Counts only.
- **Cheap:** no polling, no `updatePeriodMillis`, one inexact midnight
  alarm, no network.
- **No second engine:** Dart builds everything; Kotlin only validates the
  file and picks the entry whose date is today (A12).

## 4. Widget layouts

Three layouts (`android/app/src/main/res/layout/arc_widget_{narrow,wide,large}.xml`),
chosen by `ArcWidgetSizing`:

| Layout | Used for | Rows (in priority order) |
|---|---|---|
| Narrow | 2×1 and other small sizes | mark + title, Arc bar, detail ("1/4 today"), date |
| Wide | 3–4 columns × 1 row | mark, title and date on one row; Arc bar with "20% of Arc"; detail ("1 of 4 habits today") |
| Large | 2×2 and larger, at least two rows | header (mark, "NextRep", date); title; Arc row; detail; habits bar; badge ("Minimum Day", "Perfect Day ✓", "Pause starts tomorrow"); ridge |

- **API 31+:** a size map (`RemoteViews(Map<SizeF, RemoteViews>)`); the
  launcher picks the view for each size, including landscape (Pixel
  launcher reports 2×1 as 165×94.9 dp, and 294×60 in landscape).
- **API 24–30:** the provider reads `OPTION_APPWIDGET_MIN/MAX_WIDTH/HEIGHT`
  in `onAppWidgetOptionsChanged` and renders one layout.
- **Fitting at large text:** `ArcWidgetSizing.fit` estimates the height of
  each row at the device's font scale and shows rows in this order: the
  date (always; the short form "Updated 20 Nov" where the full one won't
  fit), the title's first line, its further lines (up to three), the
  detail, then the optional rows only when everything above is shown in
  full. Rows are hidden, never clipped. The spoken label always carries
  the title, date and detail.

## 5. Complete state-rendering table

Every state of ANDROID_WIDGET_SPEC § 4.3, as rendered by
`ArcWidgetContent.present` (`ArcWidgetPresenterTest` covers each), and
observed on API 36 (`api36/states/*.png`, `api36/states/states.txt`):

| State | When | Title | Detail / hint | Date | Observed |
|---|---|---|---|---|---|
| Unavailable | no file, unreadable or invalid | "Open NextRep" | — | — | `unavailable.png` (truncated JSON); `02-added-before-first-launch.png` |
| Stale | today outside `generatedOn … +6` | "Open NextRep to update" | — | "Last updated Tue 8 Dec" / "Updated 8 Dec" | `stale.png`; A16 steps 02, 03 |
| No Arc | `home = none` | "Start your Winter Arc" | — | today | `no-arc.png` (also on API 34) |
| Setup | `home = setup` | "Your setup is saved" | "Open NextRep to start" | today | `setup.png` |
| Active | a challenge date with counts | "Day N of 92" | "n of m habits today", Arc % | the entry's date | `03-active-1-of-4.png` |
| Minimum Day | counts, `minimumDay` | as Active | badge "Minimum Day" | ✓ | `minimum.png` |
| Perfect Day | counts, `perfect` | as Active | badge "Perfect Day ✓" | ✓ | `perfect.png` |
| Pause scheduled | counts, `pauseScheduled` | as Active | badge "Pause starts tomorrow" | ✓ | `pause-scheduled.png` |
| Paused | `state = paused` | the paused title | "Resume in NextRep" | ✓ | `paused.png` |
| Not started / not participating | before the start, or a season joined before it starts | the entry's title | "Open NextRep" where not participating | ✓ | `seasonal-before-start.png` |
| Completed | a finished Arc | the finished title | — | ✓ | `completed.png` |
| Ended | an ended Arc | the ended title | "Open NextRep to start again" | ✓ | `ended.png` |
| Uncertain | counts, and a command marker exists (any date) | as Active | "Open NextRep to update" replaces the count | ✓ | `minimum-uncertain-marker.png`; A17 |
| Needs update | `needsUpdate` set (13E3 writes it; 13E2 only renders it) | — | "Open NextRep to finish updating" | ✓ | `needs-update.png` (fixture) |

The needs-update and uncertain states were produced by synthetic fixture
files written with `run-as` (13E2 never creates a marker or sets
`needsUpdate`).

## 6. Snapshot builder and parity evidence

`lib/features/arc_widget/arc_widget_snapshot.dart`:
`ArcWidgetSnapshot.build` is a pure function of stored data and
`generatedOn`; `ArcWidgetSnapshotService` reads storage and the clock once
and calls it. Every value comes from the read models Today uses
(`CurrentArcService.resolve`, `WinterArcSession.positionOn`, `dayTitle`,
`ArcHistory.recordOn`, `HydrationDay.of`); no domain service knows about
widgets, and no rule is new.

Parity (A1, A2), `test/features/arc_widget/arc_widget_snapshot_parity_test.dart`:
Day 1; partial progress then a Perfect Day; a Minimum Day; goal revisions
effective tomorrow; Water turned off from tomorrow; a pause scheduled from
tomorrow then paused dates; a pause in effect; a resumed pause moving later
day numbers; the horizon crossing the last challenge day; a season joined
before it starts; no Arc; setup; completed; ended. Each compares every
entry with what Today's read models give for that date. Also: the same
storage and date give the same bytes; building only reads (storage
unchanged); an oversized snapshot is refused. Contract fixtures
(`test/fixtures/widget/*.json`) are parsed by the Kotlin parser
(`ArcSnapshotContractTest`), so Dart and Kotlin agree on one file.

Observed on devices: the snapshot built from the same synthetic backup was
byte-identical on API 24, 31 and 34 (SHA-256 `128b7218…f68713`).

## 7. Snapshot format and validation

Format 1 (documented field by field in `arc_widget_snapshot.dart`):
`format`, `generatedOn`, `home` (`setup`/`active`/`completed`/`ended`/`none`),
`sessionId`, `renderToken` (always null in 13E2), `needsUpdate`, `days`
(empty for `none`/`setup`, else exactly seven consecutive dates from
`generatedOn`). Per day: `date`, `state`, `title`, `dayNumber`,
`totalDays`, counts (`habitsDone`, `habitsTotal`, `minimumDay`,
`perfect`) only on a challenge date the active Arc participates in,
`pauseScheduled`, and `water` (kept for 13E3; the Arc widget never shows
it). Limit 8 KiB; observed size about 1.9 KB.

Validation (`ArcSnapshotParser`, Kotlin) refuses as **unavailable**:
oversized or non-UTF-8 bytes, malformed JSON, another format, unknown or
missing fields, wrong types, unknown words, invalid or out-of-order dates,
duplicates, a broken horizon, counts where the state has none, and
out-of-range numbers (`ArcSnapshotParserTest`). It never judges whether a
count or title is right. A refused file renders "Open NextRep" and is
never shown in part. The entry is chosen **by date**, never by position.

## 8. Storage and backup exclusion

- Files: `noBackupFilesDir/widgets/snapshot.json` (and, for 13E3,
  `command.json`). App-private; excluded from Auto Backup and device
  transfer by the platform; never external storage, SharedPreferences or
  a database (source scan in `arc_widget_boundary_test.dart`).
- Observed (API 36, release build, `bmgr` local transport,
  `security/backup-bmgr-release.txt`): the backup tar held only
  `nextrep.sqlite`, `res_timestamp`, profile files and shared prefs: no
  widget file.
- Observed: NextRep's own exported backup (synthetic, 2,214 bytes) holds no
  widget files or fields (`security/user-export-check.txt`).
- Observed: `pm clear` removed both files and the alarm; a restore from
  the local transport brought back nothing from `no_backup`; the app then
  republished (`security/data-clear-restore.txt`).
- Not observed: device-to-device transfer (NOT RUN; no second device).

## 9. Coordinator architecture

`WidgetCommandCoordinator` (Kotlin, one per process) owns `snapshot.json`
through `AtomicSnapshotStore`, the only writer (M1).

- **P, publish:** asks the Flutter engine already doing NextRep's work to
  build the snapshot (`WidgetChannel`), validates it, writes it
  atomically (temporary file, `fsync`, rename, directory `fsync`) and
  re-renders every instance. The build happens inside the job that writes
  it, so an older build can never overwrite a newer one (M9).
- **X, invalidate:** deletes the snapshot (never the marker) before a
  destructive operation and holds publications until that operation's
  release.
- **One job at a time, in arrival order** (M2), on one executor thread.
  Requests that arrive while a publish is queued coalesce into it.
- **No retry, no polling.** A failed job writes nothing more; the old
  snapshot stays, dated; the next trigger asks again.
- **Nothing blocks the main thread:** requests only enqueue; the engine's
  reply needs no lock.
- **Markers:** never created, deleted or used for decisions in 13E2; any
  marker keeps today uncertain on every render.

JVM evidence (`WidgetCommandCoordinatorTest`, `AtomicSnapshotStoreTest`):
ordering, coalescing, holds and their release, every failing filesystem
step (the old snapshot stays exactly; a failed directory `fsync` reports
failure), engine timeouts and absence, and renders after X and P.

## 10. Publication trigger matrix

Every trigger is a request (`requestPublish(reason)`); the coordinator
builds inside its job.

| Trigger | Where | Test | Observed on a device |
|---|---|---|---|
| Launch (and the relaunch after a restore) | `app.dart` init | lifecycle test "launch registers the builder…" | `P queued (launch)` (API 36, 26, 24) |
| Arc resolution change | `arcResolution` listener | lifecycle test "every persisted change…" | — |
| Every persisted change to the active Arc | `arcRefreshProvider` | same | completing a habit → 2/4 on both instances (`videos/02-…mp4`) |
| Arc deleted | `arcsChangedProvider` | same | — |
| App resumed / backgrounded | lifecycle | same | `P queued (resume)`, `(pause)` (`perf/coordinator-trace.txt`) |
| Local midnight while open | `DayChangeTicker` | same | P at 00:00:01 with `generatedOn` Dec 10 (`api36/a16/a17-midnight-app-open-rearmed.txt`) |
| Release of an invalidation | `release` | lifecycle tests | `P(release:restore)` (`security/restore-invalidation-trace.txt`) |

Renders without a publish: APPWIDGET_UPDATE, options changes, TIME_SET,
TIMEZONE_CHANGED and the midnight alarm read the existing file only.

## 11. Destructive-operation ordering

`withArcWidgetInvalidated` wraps Restore, Restart, Arc deletion and Cancel
Setup: X first (the snapshot is gone before the operation starts); if the
deletion can't be established, the operation does not run and the failure
is shown; publications are held meanwhile; afterwards, on success or
failure, the hold ends and a publish republishes storage as it now is.

Tests: `arc_widget_lifecycle_test.dart` (each operation, and each refused
when the snapshot can't be deleted; failed operations still release;
timeouts fail closed). Observed on API 36 (`restore-invalidation-trace.txt`):
X queued → deleted, hold on → restore (about 357 ms) → release →
`P(release:restore)` → `P(launch)`.

## 12. Native provider

`ArcProgressWidgetProvider`: `exported="false"`, main process, filters
APPWIDGET_UPDATE, TIME_SET and TIMEZONE_CHANGED only. `onUpdate`,
`onAppWidgetOptionsChanged`, the time broadcasts and the midnight alarm
render from the file, and every render schedules the next midnight while
an instance is bound; `onDeleted` (when no instance is left) and
`onDisabled` cancel the alarm. The tap is an
explicit, immutable `PendingIntent` for `MainActivity`. No action, no
service, job or worker, no database access (source tests). Widget info:
home screen only (`widgetCategory="home_screen"`), `updatePeriodMillis=0`,
2×1 by default (min 110×40 dp), resizable both ways up to 530×300 dp, a
preview layout, no configuration activity.

## 13. Time-change and midnight behaviour

- **TIME_SET / TIMEZONE_CHANGED:** re-render from the existing snapshot
  (picking today's entry by date) and reschedule the next local midnight.
  No publish.
- **Midnight:** one `AlarmManager.set(RTC, nextLocalMidnight + 1 s)` with an
  explicit immutable `PendingIntent`; no exact-alarm permission, no
  RTC_WAKEUP, no repeat. Scheduled only while an instance is bound;
  cancelled with the last instance. On delivery: re-render, schedule the
  following midnight.
- **Inexact by design:** Android may deliver it late. Observed windows:
  API 31, 34, 36: at most +1 h (+23 s when set seconds before midnight).
  **API 24 and 26: 75 % of the time to the trigger** (for example
  +10 h 30 m when set at 10:00, +18 h when set at midnight). Until it is
  delivered, a widget can show the previous day, still dated (see § 29).

## 14. A16 and A17 evidence

Method: on each API, the app's process was killed (`am kill`, not
force-stop), then the system clock or zone changed through the platform
(API 31+: `cmd alarm set-time` / `set-timezone`; API 24 and 26 have no
`cmd alarm`, so `adb root` and the `IAlarmManager` binder calls
`setTime` (2) and `setTimeZone` (3), which send the real TIME_SET and
TIMEZONE_CHANGED). Each step records: no pid before, `Start proc … for
broadcast` (a cold process), the rendered text, the snapshot hash and the
rescheduled alarm. Synthetic Arc: Day 1 = Tue 8 Dec 2026.

| Step | 24 | 26 | 31 | 34 | 36 |
|---|---|---|---|---|---|
| Forward to Dec 10 → "Thu 10 Dec, Day 3, 0/4" | PASS | PASS | PASS | PASS | PASS |
| Past the horizon (Dec 16) → stale "Last updated Tue 8 Dec" | PASS | PASS | PASS | PASS | PASS |
| Before generation (Dec 7) → stale | PASS | PASS | PASS | PASS | PASS |
| Back to Dec 8 → Day 1 | PASS | PASS | PASS | PASS | PASS |
| Kiritimati (next date) → "Wed 9 Dec, Day 2" | PASS | PASS | PASS | PASS | PASS |
| Honolulu (previous date) → Day 1 | PASS | PASS | PASS | PASS | PASS |
| Back to Kolkata → Day 1 | PASS | PASS | PASS | PASS | PASS |
| Yesterday's marker → uncertain, both files unchanged (A17) | PASS | PASS | PASS | PASS | PASS |
| Natural midnight, app closed → next day, next alarm armed | PASS (00:00:02) | PASS (00:00:04) | PASS (00:00:14) | PASS (00:00:27) | PASS (00:00:42) |
| Snapshot unchanged by every step | PASS | PASS | PASS | PASS | PASS |

API 36 also ran (`api36/a16/a17-marker*.txt`): markers dated today,
across midnight, across a zone change, after a rollback to Dec 8, before
generation (stale wins) and across a reboot — every one uncertain, both
hashes unchanged; opening the app with a marker publishes and leaves the
marker in place. Midnight with the app open: P at 00:00:01, coalesced.

Evidence: `api{24,26,31,34,36}/a16/*.txt` and a screenshot per step.
API 26 has a first run labelled `a16-api26-warm-process.txt` in which
`am kill` (running as root) did not kill the process, so it tested the
warm path only; the cold run is `a16-api26.txt`. Its first marker attempt
(`a17-midnight-api26-run1.txt`) wrote no marker (no `exec-in` on API 26)
and is not counted; the valid run is `a17-marker-api26.txt`. On API 24,
`run-as sha256sum` is unavailable: the hash was taken from the file read
as root, and every listing during the run shows one write (the
post-restore publish).

## 15. Marker uncertainty and recovery boundaries

- Any marker, of any date or content, or an unreadable marker state,
  makes today's counted entry uncertain ("Open NextRep to update"). Stale
  and unavailable states take precedence (they show no counts).
- 13E2 never creates, deletes, rotates or interprets a marker. Recovery
  (deleting a marker with a new render token and a reminder reconcile) is
  13E3 (M4, M5).
- Providers, midnight alarms, launcher refreshes and time broadcasts never
  clear markers (observed: A17 rows above; source test "the command marker
  is never created or deleted").
- Opening the app publishes but leaves a marker in place (observed API 36).

## 16. Multiple-instance behaviour

One alarm for all instances. Every publish and render updates every bound
Arc Progress instance. Observed on API 36: 2×1 and 2×2 together, both
refreshed by one completion and one undo
(`25-two-instances-2x1-2x2.png`, `videos/02-…mp4`); removing the last
instance cancelled the alarm (`Reason=alarm_cancelled`), re-adding re-armed
it (`lifecycle-removal.txt`); API 26 the same (`lifecycle-tap-removal.txt`).

## 17. Android API matrix

| Check | 24 | 26 | 31 | 34 | 36 |
|---|---|---|---|---|---|
| Picker and placement | PASS | PASS | PASS | PASS | PASS |
| Before first launch: "Open NextRep" | PASS | PASS | PASS | — | PASS |
| Synthetic restore → active render | PASS | PASS | PASS | PASS | PASS |
| Sizing: 2×1, 4×1, 4×2 (and 2×2) | PASS (options) | PASS (options) | PASS (size map) | PASS | PASS |
| Large ridge inside the rounded corners | PASS (after `a00c911`) | PASS (after `a00c911`) | PASS | PASS | PASS |
| 2× text | — | PASS (2×2) | — | — | PASS (all sizes, 1.0/1.3/2.0) |
| A16 / A17 (§ 14) | PASS | PASS | PASS | PASS | PASS |
| Unauthorized intents (§ 19) | PASS | PASS | PASS | PASS | PASS |
| Force-stop: alarm cancelled; relaunch re-arms | PASS | PASS | PASS | PASS | PASS |
| Force-stop display | keeps last dated render | keeps last dated render | keeps last dated render | keeps last dated render | launcher masks it |
| Tap opens NextRep | — | PASS | — | — | PASS |
| Zero app network (netstats) | PASS | PASS | PASS | PASS | PASS |
| Backup exclusion, restore invalidation, performance | — | — | — | restore | PASS |

"—" = not run on that API (covered on another). Physical OxygenOS: NOT RUN.

## 18. Security threat model

| Threat | Control | Evidence |
|---|---|---|
| Another app triggers a render or a publish | provider not exported; protected system actions | § 19 |
| Another app reads the snapshot | app-private `no_backup`; no provider, no shared storage | intruder reads: FileNotFoundException |
| A forged or corrupt file shows wrong data | strict parser, unavailable on any doubt | `ArcSnapshotParserTest` |
| The PendingIntent is redirected | explicit component, `FLAG_IMMUTABLE` | source test |
| The snapshot leaks through backup | `noBackupFilesDir` | § 8 |
| Private data on the home screen | counts only; no names, journal, XP, streaks | A8 tests, screenshots |
| Old Arc shown after a destructive operation | X before the operation, held publications | § 11 |
| Interactive writes | none exist; no receiver, token or marker writer | source tests, component audit |
| Lock screen / hub exposure | `home_screen` only | widget info; audit |

## 19. Unauthorized-intent results

On every API (`api*/security*.txt`, `api36/security/unauthorized-intents.txt`):
shell and a separate intruder app (`dev.qualification.intruder`):
explicit APPWIDGET_UPDATE, TIME_SET and TIMEZONE_CHANGED → `Permission
Denial` (protected); explicit and package-targeted MIDNIGHT and LOG_WATER →
not delivered (`BroadcastQueue: Permission Denial` on 24/26; no process
start anywhere; the app stayed dead); reads of `snapshot.json` and
`command.json` through `/data/data` and `/data/user/0` →
FileNotFoundException. **PASS** on 24, 26, 31, 34, 36.

## 20. Exact component inventory

20 components (19 before, plus `ArcProgressWidgetProvider`, not
exported). The exported allowlist is unchanged; seven permissions,
unchanged. Fixture `test/fixtures/apk_audit/manifest.txt`; the audit of
the release APK in § 28.

## 21. CI and release-script audit

`tool/release/android_component_audit.dart` reads the built APK with
`aapt2` and fails on: a component count other than 20; an exported widget
provider; a provider in another process; a missing or extra broadcast
action; a second widget provider (an interactive receiver); a removed
provider; a newly exported component; an allowlisted component no longer
exported; widget info with another category, polling or a configuration
activity. Its mutations are tested (`test/tool/android_component_audit_test.dart`).
It runs in CI ("Release component and widget audit") and in
`tool/release/prepare_android_release.sh`.

## 22. Accessibility

- One spoken label for the whole widget, e.g. "NextRep. Tue 8 Dec. Day 1
  of 92. 1% of Arc. 0 of 4 habits today." Children are hidden from
  accessibility; the label carries the title, date and detail and only
  the optional rows the size shows.
- Tap target: the whole card (≥ 48 dp at every size).
- Text scale: 1.0, 1.3 and 2.0 at 2×1, 4×1, 4×2 and 2×2 (API 36),
  2× at 2×2 (API 26): rows hidden, never clipped
  (`api36/09–12-*.png`, `api36/states/states-scales-181e1fc.txt`). Display size
  "larger" (density 520): PASS (`27-display-size-larger.png`).
- Contrast (`api36/contrast.txt`): text ≥ 8.07:1 on every surface; bar
  fills 6.57–11.6:1 against the surface; the habits fill against its track
  2.97:1 (the bar is redundant with the text count).
- TalkBack: emulator NOT RUN; physical TalkBack NOT RUN.

## 23. Battery and network measurements

- Alarms (`api36/battery-alarms-jobs.txt`): one RTC, non-wakeup alarm;
  no jobs, no workers, no services. On 24, 26, 31, 34 one live alarm while
  an instance is bound, none after removal or force-stop.
- Network: `dumpsys netstats detail` showed **zero entries** for the app's
  UID on every API across all steps (control UIDs non-zero):
  `api36/network-netstats.txt`, `api31/network-netstats.txt`,
  `api{24,26,34}/security-forcestop-network.txt`. No new permission, no
  network code (source test).

## 24. Performance measurements

API 36 emulator (`api36/perf/`):

| Measure | Result |
|---|---|
| Cold launch with a widget / without (release, median of 9) | 561 ms / 540 ms |
| Resume with / without | 154 ms / 159 ms |
| Publish (Dart build + validate + atomic write + `fsync`), 36 jobs, debug | median 81, p95 207, max 291 ms |
| Render all instances after a publish (2 instances) | median 14, p95 44, max 57 ms |
| Snapshot size | 1,922–1,923 bytes |
| 20 rapid changes (10 × add Water, 10 × decrease, about 100 ms apart) | the final render matched the final data; no crash (`rapid-commits.txt`) |

Nothing runs on the main thread beyond enqueueing a request.

## 25. Visual evidence paths

- Screenshots: `api36/01–27-*.png`, `api36/states/*.png`,
  `api{24,26,31,34}/*.png`, and one per A16 step under each `a16/`.
- Videos: `api36/videos/01-add-and-resize.mp4`,
  `02-log-undo-two-instances-refresh.mp4`,
  `03-date-and-zone-change-render.mp4`.
- Light wallpaper: NOT RUN (no shell setter; the picker failed on the
  emulator). The card is opaque; it was seen over light and dark parts of
  the default wallpaper.

## 26. A1–A17

| # | Criterion | Result | Evidence |
|---|---|---|---|
| A1 | Canonical snapshot parity | **PASS** | § 6 parity tests; identical bytes across APIs |
| A2 | Correct day titles across the full horizon | **PASS** | parity tests (pauses, revisions, horizon end, season start); A16 Day 1–3 on devices |
| A3 | Stale and any-marker uncertainty | **PASS** | presenter tests; A16 stale steps; A17 markers on five APIs |
| A4 | Invalid snapshot rejection | **PASS** | `ArcSnapshotParserTest`; truncated-JSON render on API 36 |
| A5 | All publication triggers | **PASS** | § 10 |
| A6 | Pre-mutation invalidation | **PASS** | § 11 |
| A7 | Snapshot and marker backup exclusion | **PASS** (Auto Backup, NextRep export, data clear); device transfer NOT RUN | § 8 |
| A8 | No habit names, journal, XP or streak exposure | **PASS** | format has no such field; screenshots |
| A9 | Home-screen-only widget | **PASS** | widget info; audit; OxygenOS NOT RUN |
| A10 | All approved widget states | **PASS** | § 5 |
| A11 | Accessibility | **PASS** for label, target, text scale, display size, contrast; TalkBack NOT RUN | § 22 |
| A12 | No Kotlin progression database access | **PASS** | source tests |
| A13 | Exact exported-component and permission audit | **PASS** | §§ 20, 21, 28 |
| A14 | Zero network and approved alarm behaviour | **PASS** | § 23; § 13 |
| A15 | Serial coordinator ownership and ordered publication | **PASS** | § 9 JVM tests; device traces |
| A16 | Time and time-zone re-render | **PASS** on 24, 26, 31, 34, 36 | § 14 |
| A17 | Date-boundary and marker behaviour | **PASS** on 24, 26, 31, 34, 36 (fixture markers) | §§ 14, 15 |

## 27. RO1–RO9 and RR mapping

Stage E is the 13E1 feasibility evidence; I is this implementation; R is
release qualification (not done).

| # | Criterion | E (13E1) | I (13E2) | R |
|---|---|---|---|---|
| RO1 | provider works `exported="false"` | PASS | **PASS** (A13, five APIs) | OxygenOS NOT RUN |
| RO2 | renders only from the snapshot | PASS | **PASS** (A1, A2, A12) | — |
| RO3 | honest staleness | PASS | **PASS** (A3, A4, A10, A15) | — |
| RO4 | snapshot deleted before destructive operations | not an E criterion | **PASS** (A5, A6) | — |
| RO5 | home screen only | PASS | **PASS** (A9) | OxygenOS NOT RUN |
| RO6 | snapshot and marker not backed up | PASS | **PASS** (A7) | — |
| RO7 | zero network | PASS | **PASS** (A14; per step on five APIs) | — |
| RO8 | no extra wake-ups; reboot and force-stop documented | PASS | **PASS** (one non-wakeup alarm; force-stop by API in § 17; reboot with a marker on API 36) | physical NOT RUN |
| RO9 | accessibility | not an E criterion | **PASS** except TalkBack (NOT RUN) | physical TalkBack NOT RUN |

RR (Arc widget portions proven here; the interactive portions remain
mandatory for 13E3 and are **not** claimed):

| RR | 13E2 (read-only part) | Still owed |
|---|---|---|
| RR1 marker uncertainty across date changes | **PASS**: fixture markers across midnight, zones, rollback, reboot keep today uncertain (A17) | W44 command refusal and recovery (13E3) |
| RR2 time-zone rendering | **PASS** (A16 zone steps, five APIs) | W45 token handling (13E3) |
| RR3 clock rollback, forward then back | **PASS** (A16 forward/back/before-generation) | W46 no write for another date (13E3) |
| RR15 time-change re-render | **PASS** (A16) | 13H matrix |
| RR16 force-stop is not a safety mechanism | observed: force-stop cancels the alarm on all APIs; display differs by API | W58 by token (13E3) |
| RR4–RR14, RR17 | N/A in 13E2 (no command path exists) | W47–W57, W59 (13E3) |

W1–W59 are not marked passed by this phase.

## 28. Full regression results

On the final code head (see the PR for the exact head and its CI):

Local, on `a00c911` (the last code commit; the docs commit after it
changes no code). Logs: `regression/full-a00c911.txt`,
`tests-a00c911.txt`, `jvm-a00c911.txt`.

| Step | Result |
|---|---|
| `flutter pub get` | resolved; no dependency change (`pubspec.yaml`, `pubspec.lock` identical to `main`) |
| `dart format --set-exit-if-changed .` | **PASS**: 479 files, 0 changed |
| `flutter analyze` | **PASS**: no issues |
| `flutter test` (all) | **PASS**: **3,234** passed, 0 failed (baseline 3,175; net +59 in this phase: snapshot parity, lifecycle and invalidation, source boundaries, component audit) |
| JVM `./gradlew :app:testDebugUnitTest --rerun` | **PASS**: **167** tests in 13 classes, 0 failures (baseline 93; net +74 widget tests: parser, contract, presenter, sizing, alarm, atomic store, coordinator) |
| `flutter build apk --debug` | **PASS** |
| `flutter build apk --release` (CI-compatible, debug-signed) | **PASS** (68.7 MB) |
| Permission audit (`aapt2 dump permissions`) | **PASS**: the same seven |
| Component audit (`tool/release/android_component_audit.dart`) | **PASS**: 20 components; exported: `MainActivity`, `SystemJobService`, `DiagnosticsReceiver`, `ProfileInstallReceiver` (unchanged); widget not exported, main process, three actions, home screen only, `updatePeriodMillis` 0, no configuration |
| `flutter build ios --simulator --debug --no-codesign` | **PASS** |
| Identity | `com.nextrep.nextrep`, versionCode 4, versionName 1.3.0; schema 7; `lib/domain`, `lib/core/database` and the backup format unchanged |

The existing suites (domain, repository, migration v1→v7, backup 1–4,
Phase 13C UI and motion, Phase 13D Settings, reminders and Hydration
Coach, Focus Guard) all run inside the full `flutter test` above. CI
results for the exact PR head are in the PR and the final report.

Changed test expectations: `test/app/completion_sound_boundary_test.dart`
(the method-channel uniqueness check now also lists the widget channel
`com.nextrep.nextrep/widgets`; nothing removed). Test support:
`test/support/review_app.dart` gains `reviewScope`, the same providers
around any child, so the destructive-operation tests can run actions from
a bare `WidgetRef` (`reviewApp` unchanged in behaviour). No existing
coverage was removed. The historical phase 3–6 iOS integration smokes were not touched
(unrelated to the widget).

## 29. Explicit limitations

Observed:

1. **Inexact midnight, worse before Android 12.** The alarm may be late;
   on API 24–30 the window is 75 % of the time to midnight (up to about
   18 h). The widget shows the previous day, dated, until it arrives, a
   time change, a launcher update or the app opens. Accepted by the spec
   (§ 24: "may be delayed by Android"; every render dated).
2. **Force-stop differs by API.** It always cancels the alarm and blocks
   broadcasts until the next launch; API 36's launcher masks the widget,
   API 24–34 keep showing the last dated render.
3. **Text-scale changes re-fit at the next render** (resume, a time
   change, midnight), not immediately; Android sends no widget broadcast
   for a font change.
4. **Large text at small sizes hides rows.** At 2× text: 2×1 shows the
   date and title; 4×1 hides the detail (the estimate needs 97 dp of
   94.9); a stale 2×2 cuts its title to "Open N…". The spoken label
   still carries title, date and detail.
5. **Launcher orphan after a data clear and restore** (API 36 Pixel
   launcher): the old instance stopped displaying until re-added;
   launcher behaviour, not the app's.
6. **Pre-31 ridge corners** were square on the large layout before
   `a00c911` (found on API 26, fixed and re-verified on 26 and 24).
7. **Dart's midnight ticker** is a monotonic timer: an emulator clock jump
   while the app is open doesn't fire it (re-armed on resume). Real
   midnights fired (observed).
8. Deep links are on by default (pre-existing; unchanged here).

Not run: physical OxygenOS (lock screen, hub, launcher), physical
TalkBack, emulator TalkBack, device-to-device transfer, light wallpaper,
app reinstall over a bound widget.

Assumed (not observed): launchers other than Pixel/Launcher3 honour
size maps and options the same way; real devices deliver the inexact
alarm within the windows observed on emulators.

## 30. Phase 13E3 handoff

13E3 extends, without changing 13E2's triggers or files:

- **C (command) jobs** in the same `WidgetCommandCoordinator` queue
  (M10), serialized with P and X.
- **Render tokens:** generated in the native coordinator at publish
  (random, one commit per token, S3); `renderToken` stops being null for
  the Quick Hydration snapshot.
- **Marker ownership and recovery:** the coordinator creates the marker
  before a command, deletes it only in a recovery publish that rotates the
  token and reconciles reminders (M4, M5); the any-date outstanding-marker
  rule stays.
- **Canonical command path:** `HabitTrackingService` through the existing
  engine (A2 cached-engine architecture), transactional eligibility, no
  new rule.
- **`WidgetActionReceiver`** (not exported) and
  **`QuickHydrationWidgetProvider`**: component count and audit updated
  together; `FLAG_CANCEL_CURRENT`; H2 bound-widget validation; stale-render
  checks; replay protection; uncertain-outcome rendering; H9 persisted
  `needsUpdate`; the worker-thread `goAsync()` guard; no command replay or
  retry.
- Retained obligations: W1–W59, RR1–RR17, E14 reminder-interruption
  reassessment, E15 force-stop semantics, and the mandatory physical
  OxygenOS lock-screen and hub qualification before any interactive
  shipping. No interactive shipping decision is made here.

## 31. Gate 13E2 decisions

All pending the owner. Implementation success is not release
authorization.

| # | Decision | Recommendation | Status |
|---|---|---|---|
| E2-G1 | Arc Progress visual design | accept (§ 3, § 25) | PENDING |
| E2-G2 | Narrow, wide and large layouts | accept, with § 29 items 3–4 | PENDING |
| E2-G3 | Visible content and privacy | accept (A8) | PENDING |
| E2-G4 | Seven-date horizon | accept (§ 7) | PENDING |
| E2-G5 | Honest stale and unavailable behaviour | accept (A3, A4) | PENDING |
| E2-G6 | Time-change and midnight behaviour | accept, noting the pre-31 window (§ 29.1) | PENDING |
| E2-G7 | Coordinator and atomic storage | accept (§ 9) | PENDING |
| E2-G8 | Components and exported boundary | accept (20, allowlist unchanged) | PENDING |
| E2-G9 | Accessibility and performance | accept, TalkBack outstanding | PENDING |
| E2-G10 | Remaining physical obligations | schedule OxygenOS and TalkBack before release | PENDING |
| E2-G11 | Authorization to begin 13E3 | owner's decision | PENDING |
