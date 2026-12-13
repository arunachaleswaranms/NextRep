# Phase 13E2: NextRep v1.4.0 Android Arc Progress widget

**Status: IMPLEMENTED AND EMULATOR-QUALIFIED ON THE BRANCH, FINAL
INDEPENDENT REVIEW CORRECTIONS F1–F4 APPLIED (§ 32), COMPACT WIDGET
ACCESSIBILITY CLOSURE APPLIED (§ 33). Gate 13E2 (E2-G1–E2-G11)
APPROVED BY THE OWNER on 9 December 2026, with Option A for E2-G2: the
§ 33.5 large-text cell is an accepted documented limitation, the fallback
wording is approved, and every outstanding physical-device qualification
requirement is retained (§ 34). PR #39 open, not merged, on the owner's
instruction; Phase 13E3 not begun.**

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
31 Gate 13E2 · 32 final review corrections · 33 compact widget
accessibility closure · 34 Gate 13E2 outcome (each supersedes earlier
sections where they differ).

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

As first qualified at `e002a62`. **Superseded by § 32.8** (A11 in
particular is not PASS for the cells of § 32.1).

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

As first qualified. Item 4 and the "not run" list are **superseded by
§ 32.10**.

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

E2-G2 now includes the explicit large-text deviation of § 32.1 (cells,
measurements and options), narrowed by § 33 to the single cell and
options of § 33.5; E2-G9 includes § 32.5 and § 32.7.

Decided by the owner on 9 December 2026: all approved (§ 34).
Implementation success is not release authorization.

| # | Decision | Recommendation | Status |
|---|---|---|---|
| E2-G1 | Arc Progress visual design | accept (§ 3, § 25) | **APPROVED** |
| E2-G2 | Narrow, wide and large layouts | accept, with § 29 items 3–4 | **APPROVED, Option A** (§ 33.5 cell accepted as a documented limitation) |
| E2-G3 | Visible content and privacy | accept (A8) | **APPROVED** |
| E2-G4 | Seven-date horizon | accept (§ 7) | **APPROVED** |
| E2-G5 | Honest stale and unavailable behaviour | accept (A3, A4) | **APPROVED** |
| E2-G6 | Time-change and midnight behaviour | accept, noting the pre-31 window (§ 29.1) | **APPROVED** |
| E2-G7 | Coordinator and atomic storage | accept (§ 9) | **APPROVED** |
| E2-G8 | Components and exported boundary | accept (20, allowlist unchanged) | **APPROVED** |
| E2-G9 | Accessibility and performance | accept, TalkBack outstanding | **APPROVED** (TalkBack still outstanding) |
| E2-G10 | Remaining physical obligations | schedule OxygenOS and TalkBack before release | **APPROVED; obligations retained** |
| E2-G11 | Authorization to begin 13E3 | owner's decision | **APPROVED** (13E3 not begun, § 34) |

## 32. Final independent review corrections (F1–F4, § 7)

The final independent review of PR #39 at `e002a62` found four required
corrections (F1–F4) and asked for coherent snapshot reads (its § 7).
This section records them. **Where it differs from §§ 1–31, this section
supersedes them**; the earlier sections stay as the record of the first
qualification. HOLD MERGE remains in effect; Gate 13E2 stays pending.

Commits on the same branch (no new PR):

1. `fix: preserve essential arc widget information at large text` (F1)
2. `fix: enforce ordered widget rendering across lifecycle events` (F2, § 7)
3. `test: qualify widget invalidation and failure boundaries` (F3)
4. `test: complete widget accessibility and visual qualification` (F4)
5. `docs: record final Phase 13E2 review corrections`

Unchanged: the visual style, the three layouts and their buckets, the
snapshot format 1, the seven-date horizon, the coordinator and its
holds, the non-exported provider, read-only behaviour, `1.3.0+4`,
schema 7, backup writer 4 and readers 1–4, 32 achievements, 7
permissions, 20 components, the 4-component exported allowlist,
dependencies and signing. Nothing from 13E3 was built.

Evidence paths in this section are relative to
`~/nextrep-qualification/phase13e2/corrections/` (synthetic data only).

### 32.1 F1: essential information at large text

**Found.** At 2× text the reviewed head hid the date on 2×1, the habit
count on 4×1, and cut a stale 2×2 title to "Open N…"; § 26 still marked
A11 PASS.

**Fix.** The fit is now priority-ordered: **date > Arc day and total >
habit count > state indicators > decoration**. For each layout the
renderer measures the real text with Android's `TextPaint` at the
device's own scale (never overridden) and walks a ladder of styles:

- type steps down to a **12 sp floor**, never below;
- then a **compact layout** (`res/layout/arc_widget_compact.xml`): the
  rows stacked with no mark and no gaps, padding 10 × 4 dp instead of
  14 × 12 dp; same colours and card;
- then **compact wording that changes notation only, never meaning**:

| Full | Compact | Used for |
|---|---|---|
| Day 18 of 92 | Day 18/92 | title |
| 4 of 6 habits today | 4/6 habits | habit count |
| Tue 8 Dec | 8 Dec | date |
| Last updated Wed 25 Nov | Updated 25 Nov | stale date |
| Open NextRep to update | Out of date (title) · Open app to update / Open app (detail) | stale, uncertain |
| Open NextRep to finish updating | Open app to finish updating | needs update |

- the fuller wording is restored row by row wherever it fits again;
- a row that can't be shown whole is hidden whole: no row is clipped or
  ellipsized, and decoration (mark, wordmark, bars, badge, ridge) is
  never shown while a more essential row is missing;
- the spoken summary on the card always carries the full wording and
  every value, at every size.

Stale and uncertain never show a count (unchanged rule, now tested at
every size). A defect found while qualifying this: the wordmark's height
was not counted in the large layout's header, so on a 2×2 at 2× the
needs-update title lost its last word on the device. Fixed; the two tests
that cover it fail without the fix (`f1/header-test-before-fix.txt`).

**Tests** (`ArcWidgetSizingTest`, 15; `RobotoMetrics` models Roboto at
linear scales and AOSP's non-linear 2× curve): every state keeps its
essentials on every Pixel size at 1×, 1.3× and 2×; a larger display
size up to 1.3×; the measured limit of the one-row cells at 2×; compact
forms only where full ones don't fit; no decoration while meaning is
missing; no scale reduction and nothing under 12 sp; stale and uncertain
never counted; paused, setup, completed, ended and unavailable readable
without speech; large layouts' rows fit including the header at 1, 1.15,
1.3, 1.5, 2 and non-linear 2. Matrix of every state × size × scale from
the final code: `f1/sizing-matrix-final.txt` (952 rows).

**Device evidence** (real `RemoteViews`, Pixel launcher):

| Where | Sizes | Text | Result |
|---|---|---|---|
| API 36, default display | 2×1, 2×2, 4×1, 4×2 | 1×, 1.3×, 2× | every state (13) whole and complete: `api36/states-narrow/`, `api36/states-wide/` |
| API 36, display size Larger | 2×1 142 × 81 dp, 2×2 142 × 178 dp | 1.3× | complete: `api36/display-larger/` |
| API 36, display size Larger | 2×2 | 2× | complete |
| API 36, display size Larger | 2×1 | 2× | **incomplete** (below) |
| API 26 (pre-31) | 2×1 ≈ 134.5 × 114 dp, 2×2 134.5 × 244 dp | 1×, 1.3×, 2× | 2×2 complete at 2× (`api26/states-2x2/`); 2×1 complete at 1× and 1.3×, **incomplete** for six states at 2× (below) |
| API 24 (pre-31) | 4×2 291 × 225 dp | 1×, 2× | complete: `api24/states/` |

(Pre-31 sizes are the root view's on-screen bounds at the AVD's density.)

#### Owner decision required (E2-G2): sizes that cannot hold everything

**This is a deviation from the approved large-text requirement. It is
presented for owner acceptance and is not assumed approved; A11 is not
marked PASS for these cells.**

| Cell | Text | What is shown | What is missing |
|---|---|---|---|
| 2×1 with display size Larger (142 × 81 dp, API 36) | 2× | counted states: "Day 18/92" and "8 Dec" | the habit count |
| same | 2× | stale: "Updated 25 Nov" (two lines) | "Out of date / Open app" |
| same | 2× | paused, setup, no Arc, completed, ended, not started: the date only | the state line |
| same | 2× | needs update: **nothing** | everything (blank card) |
| 4×1 with display size Larger (≈ 296 × 80 dp; model only, not placed on the device) | 2× (non-linear and linear) | counted states: "Day 18/92" and "8 Dec" | the habit count |
| 2×1 before Android 12 (API 26, ≈ 134.5 × 114 dp) | 2× | paused, setup, no Arc, completed, ended: the date only; stale: "Updated 25 Nov" | the state line; "Open app" |
| declared minimum 110 × 40 dp | any | — | no launcher produced it; not a real placement |

Measured from the device dumps and the model (`f1/sizing-matrix-final.txt`,
`api36/display-larger/`, `api26/states-2x1/`). In every case the card
still speaks its full summary, the date is never dropped while anything
else shows, and nothing is clipped. Options for the owner, none
implemented:

1. **Accept** these cells as documented limits (recommended only with
   option 2 or 3 for the blank needs-update card).
2. A **fallback line** where the state line can't fit: "Open app" for
   needs update, unavailable and stale, "Paused" for paused (meaning
   kept, wording shorter than approved). Needs approval because it adds
   wording.
3. A **larger minimum**: declare 2×2 the minimum size (`minResizeHeight`
   ≥ two cells), so 2×1 cannot be chosen. Removes the narrow layout as an
   option for everyone.

### 32.2 F2: ordered rendering across lifecycle events

**Found.** Renders could run concurrently from the coordinator's thread
(after a publication or invalidation) and from the provider on the main
thread (launcher update, resize, time or zone change, midnight). An
older read could be delivered after a newer one, so old progress could
reappear after an invalidation, and an alarm could be left armed after
the last instance was removed.

**Fix.** One render path: `SerialRenderer`. Every render holds one lock
from reading the files to the last `updateAppWidget`, so delivery order
is read order. The alarm is scheduled and cancelled under the same lock;
after scheduling, the render checks again that instances are still bound
(the last removal can land meanwhile). Instance removal cancels under the
lock. Renders never write, rename or delete a file; a render that throws
is reported in its outcome and never escapes. The lock is held for
milliseconds (two small reads and the hand-off to the system); nothing
under it waits for Flutter, the coordinator or the main thread, so it
can't deadlock; the main thread can wait for at most one render already
in progress. Build replies: the first reply wins, a late reply after a
timeout writes nothing and completes no later build, and detaching the
engine ends a pending build without a write. No new progression engine,
no new component, no polling.

**Tests** (`RenderOrderingTest`, 14, deterministic latches): an old
provider render can't overwrite the invalidation render or a newer
publication; a resize can't restore progress after an invalidation;
midnight and time-zone renders can't overwrite a later publication; every
instance gets the same render from one read; removing the last instance
during a render leaves no alarm; re-adding renders and arms again; a
throwing render is reported; renders never write or delete; engine
detach; late reply; first reply only. Without the lock 5 of 14 fail
(`f2/ordering-tests-without-lock.txt`), including the reviewed path's own
race and alarm leak, which two tests reproduce explicitly. Source
boundary (`test/app/arc_widget_boundary_test.dart`): every render and
alarm change goes through the serial renderer.

**Device traces** (API 36 debug build, `NextRepWidget` log):

- `api36/f2/overlap-trace-3.txt`: 5 Water changes during 30 back-to-back
  launcher updates. Each publication is followed by its own render, in
  order, between main-thread renders; the final snapshot (Water 7) and
  both instances match the app. `api36/f2/overlap-trace.txt` adds two time-zone
  changes (Dubai is still the previous date, before the snapshot's
  generation: STALE; back to Kolkata: ACTIVE). `api36/f2/overlap-trace-2.txt` is a
  partial run (one change registered).
- Multiple instances: both instances carry the same label after every
  run (`api36/perf/multi-instance-labels.txt`).
- Last instance removed (API 34, `api34/last-instance/removal.txt`):
  the launcher defers the deletion behind "Undo"; when it lands the trace
  shows "alarm cancelled (deleted)" and "(disabled)", and the live alarm
  count is 0. Re-added: one render, one alarm.
- Exactly one alarm while bound: one `RTC` (non-wakeup) record, window
  +1 h, no exact flag, on API 24, 26, 31, 34 and 36
  (`api*/a16/alarm-record.txt`). (On 24 and 26 WorkManager's own
  `ACTION_FORCE_STOP_RESCHEDULE` wakeup alarm, ten years out, belongs to
  the existing reminder stack, not the widget.)
- Natural midnight on API 36: rendered at 00:00:01.014, next alarm armed
  for the following midnight (`api36/a16/natural-midnight-dec09.txt`).

### 32.3 § 7: coherent snapshot reads

The snapshot builder reads the Arc, its records and Water's stamp in
**one read transaction** (`ArcWidgetSnapshotService(together: …)`, wired
to `appDatabaseProvider.transaction`). A Water tap that commits during a
build is wholly in the snapshot or wholly out of it; value and stamp are
never from different states. Read only: no write, no marker created or
deleted in production (unchanged). An invalid snapshot still renders
"Open NextRep" (unavailable); an unreadable marker is still treated as
present (uncertain). Tests: `arc_widget_snapshot_coherence_test.dart`
(4): with the transaction the interleaved tap waits and the snapshot is
the state before it; without it (the reviewed builder) the same
interleaving pairs the old value with the new stamp; one transaction per
build, row counts unchanged; concurrent builds and a tap all complete.

### 32.4 F3: invalidation and failure boundaries

The approved policy is kept: if the snapshot's deletion can't be
established, the destructive operation doesn't run; no retries; no new
transaction architecture.

**JVM** (`WidgetFailureBoundaryTest`, 14): the destructive sequence in
order; a failed operation republishes the unchanged data; a render that
throws after the deletion still answers once and keeps the queue; an
undelivered render is traced, not hidden; an unexpected storage error
answers false and takes no hold; a deletion without a durable directory
sync is not established; each filesystem step of a publication fails
safely; a build that throws ends only its job; an answer that can't be
delivered leaves the hold to Dart's release; a timed-out invalidation that
completes late is released after it; overlapping holds defer publication
until the last release; engine detach drops holds and the next engine
publishes; the marker is never touched on any failure path; an I/O error
while reading is unavailable, never an old value. 7 of 14 fail on the
reviewed coordinator (`f2/failure-boundary-tests-on-reviewed-coordinator.txt`).

**Dart** (`arc_widget_lifecycle_test.dart`): Cancel Setup, finished-Arc
deletion, Restart and Restore each failing after the invalidation (a
temporary SQLite trigger aborts the write): failure reported, no false
success, data unchanged, the hold released and the unchanged data
republished.

**Process death on a disposable emulator** (API 36; an uncommitted,
qualification-only hook in `withArcWidgetInvalidated` waited 20 s in the
chosen window and the process was SIGKILLed; reverted afterwards):

| Operation | After deletion, before the operation | During the mutation (before commit) | After commit, before publish |
|---|---|---|---|
| Restart | data unchanged; widget "Open NextRep"; relaunch republishes Day 2 | rolled back; same | new Arc committed; widget "Open NextRep" (never the old Arc); relaunch publishes Day 1 |
| Delete finished Arc | unchanged; "Open NextRep"; relaunch republishes | rolled back; same | Arc 1 gone; "Open NextRep"; relaunch republishes |
| Cancel Setup | unchanged; "Open NextRep"; relaunch "setup saved" | rolled back; same | setup gone; "Open NextRep"; relaunch shows the ended Arc |
| Restore | unchanged; "Open NextRep"; relaunch republishes | rolled back; same | data replaced; "Open NextRep"; relaunch publishes the restored Arc |

12 of 12: no false success, no old content after the deletion, no stuck
hold (every relaunch published at once), one alarm throughout
(`api36/f3/SUMMARY.txt` and one file per run). Three earlier Restore runs
never reached the operation (an unhandled second confirmation) and prove
nothing; they are kept under `api36/f3/void-restore-runs/`.

### 32.5 F4: accessibility, visuals and lifecycle

- **Light and dark wallpaper** (API 36, solid wallpapers set through the
  system picker): the opaque card reads the same over both at 1× and 2×
  (`api36/wallpaper/sheet-light-dark.png`).
- **Emulator TalkBack** (API 36, explore by touch through the emulator's
  touch API): touching any row focuses the whole card once; children are
  not focusable; the label per state has the right values, no counts when
  stale or uncertain, no identifiers or stamps
  (`api36/talkback/talkback-explore.txt`). Not drivable: the spoken audio
  itself and double-tap activation under TalkBack (NOT RUN).
  `ArcWidgetAccessibilityTest` (3) now holds every layout to one
  focusable root with every child hidden, and every summary free of ISO
  dates, long numbers and internal words.
- **Update without launch** (`api36/lifecycle/update-without-launch.txt`):
  installing over a bound widget re-rendered every instance with no
  launch, alarm kept.
- **Data clear** (`api36/lifecycle/data-clear.txt`): files and alarm
  gone; the next render shows "Open NextRep" and re-arms, without a
  launch. Limitation: Android sends the app nothing on a data clear, so
  the launcher keeps the last (dated) views until the next render.
- **Uninstall and reinstall** (`api36/lifecycle/uninstall-reinstall.txt`):
  uninstall removed the instances and the alarm; after reinstall the
  Pixel launcher bound one instance of its own (not on the home screen),
  which the provider rendered as "Open NextRep" with one alarm.
- **Physical OxygenOS and device transfer**: release obligations, NOT RUN
  (no personal phone in this phase).

### 32.6 A16/A17 repeated (§ 9 of the review)

`a16.sh` per API: the app publishes on Tue 8 Dec; the process is
SIGKILLed before every step, so each render is a cold broadcast start;
steps: forward to 10 Dec, past the horizon (16 Dec), before generation
(7 Dec), back to 8 Dec, Kiritimati (next date), Honolulu (previous date),
back to Kolkata, a fixture marker for yesterday (uncertain), marker
removed.

| API | Result | Evidence |
|---|---|---|
| 24 | **PASS**: every step correct, cold start each time, snapshot bytes unchanged, marker unchanged, one alarm | `api24/a16/` |
| 26 | **PASS** (same) | `api26/a16/` |
| 31 | **PASS** (same) | `api31/a16/` |
| 34 | **PASS** (same; re-run with the strict alarm count) | `api34/a16/` |
| 36 | **PASS** (same) | `api36/a16/` |

The first runs counted alarms with a pattern that also matched API 34's
alarm history; the counts were re-taken with a strict pattern on every
API (`alarm-record.txt`); API 34's first run is kept as
`api34/a16-loose-alarm-count/`.

### 32.7 Performance (§ 12 of the review)

API 36 emulator (`api36/perf/`):

| Measure | Result |
|---|---|
| Publish (one read transaction + validate + atomic write + `fsync`), 36 single changes, debug | median 34, p95 59, max 106 ms (was 81 / 207 / 291) |
| Render all instances after a publish (3 bound) | median 19, p95 31, max 58 ms (was 14 / 44 / 57) |
| Provider render, broadcast to render line, warm / cold process | 18–36 ms / 273–304 ms (cold includes process start) |
| Cold launch, release, median of 9 | 668 ms; A/B in the same session: reviewed `a00c911` 671 and 655, final 712 and 655 (`launch-ab.txt`): no regression; the 561 ms of § 24 was another session |
| Resume, release, median of 9 | 111 ms |
| 20 rapid changes (100 ms apart) | 20 serial publish-and-render cycles; final render = final data; no skipped frames, no ANR |
| Main thread | only enqueues and provider renders (milliseconds); no ANR, no `Choreographer` skips in any run |
| Alarms | one `RTC` non-wakeup per API while bound; none after removal |
| Network | 0 `netstats` entries for the app's UID after all runs (14 other UIDs had traffic) |

### 32.8 A1–A17 after the corrections

| # | Result | Change |
|---|---|---|
| A1–A5 | **PASS** | § 7 coherence adds to A1 |
| A6 | **PASS** | F3: JVM, Dart and 12 process-death runs |
| A7 | **PASS** (Auto Backup, export, data clear); device transfer NOT RUN | — |
| A8–A10 | **PASS** | — |
| A11 | **PASS** at every default-display size and scale, Larger display to 1.3×, pre-31 2×2 and 4×2 at 2×, emulator TalkBack summary; **NOT PASS (owner decision E2-G2)** for the cells of § 32.1; TalkBack audio and physical TalkBack NOT RUN | F1, F4 |
| A12–A14 | **PASS** | A14: strict alarm count on five APIs |
| A15 | **PASS** | F2: serial renderer, 14 ordering tests, device traces |
| A16 | **PASS** on 24, 26, 31, 34, 36 (repeated) | § 32.6 |
| A17 | **PASS** on 24, 26, 31, 34, 36 (repeated, fixture markers) | § 32.6 |

RO1–RO8: unchanged results, now on the corrected code (RO3 strengthened
by F2 and § 7, RO4 by F3). **RO9** (accessibility): PASS except the
§ 32.1 cells (owner decision) and TalkBack audio/physical (NOT RUN). RR1,
RR2, RR3, RR15: PASS again on five APIs (§ 32.6); RR16 unchanged; RR4–RR14
and RR17 N/A (no command path). W1–W59 are not marked passed.

### 32.9 Regression on the final head

Local, on the tree of `aa18bcf` (the last code commit; the docs commit
changes no code; tree identity checked by hash). Logs:
`regression/final-tree.txt`, `regression/per-commit.txt`,
`regression/component-audit-final-candidate.txt`,
`regression/permissions-final-candidate.txt`.

| Step | Result |
|---|---|
| `flutter pub get` | resolved; no dependency change |
| `dart format --set-exit-if-changed lib test tool` | **PASS**: 468 files, 0 changed |
| `flutter analyze` | **PASS**: no issues |
| `flutter test` (all) | **PASS**: **3,243** passed, 0 failed (reviewed head 3,234; net +9: snapshot coherence 4, lifecycle failure after invalidation 4, render boundary 1) |
| JVM `./gradlew :app:testDebugUnitTest` | **PASS**: **197** tests, 0 failures (reviewed head 167; net +30: ordering 14, failure boundaries 14, accessibility 3, sizing −1 after the rewrite) |
| Each intermediate commit | **PASS**: analyze clean and JVM green on each: `badc6dd` 166, `6aa328a` 180, `68de8b2` 194, `aa18bcf` 197 (`regression/per-commit.txt`) |
| `flutter build apk --debug` (qualification suffix) | **PASS** |
| `flutter build apk --release` (R8, debug-signed) | **PASS** (68.7 MB); smoke: 18 launches, 0 crashes, 0 ANR, widgets rendered, one alarm (`api36/perf/launch-release.txt`) |
| Permission audit (`aapt2 dump permissions`) | **PASS**: identical to `aaf2d7d` (7) |
| Component audit (`tool/release/android_component_audit.dart`) | **PASS**: 20 components; exported unchanged (4); provider not exported, main process, three actions, home screen only, `updatePeriodMillis` 0 |
| Identity | versionCode 4, versionName 1.3.0, minSdk 24, targetSdk 36; debug certificate (no production signing) |
| `flutter build ios --simulator --debug --no-codesign` | **PASS** (`regression/ios-simulator-build.txt`) |

The new tests catch the original defects: without the serial renderer's
lock 5 of 14 ordering tests fail; on the reviewed coordinator 7 of 14
failure-boundary tests fail; without the header fix 2 sizing tests fail;
the coherence suite reproduces the reviewed builder's mixed read. The F1
sizing tests have no counterpart in the reviewed code (it had no notion
of a complete fit); the reviewed head's own § 29 item 4 records the
defects they now forbid. No assertion was weakened; the replaced sizing
tests were the ones that accepted missing counts.

CI for the exact final head: see the PR.

### 32.10 Limitations after the corrections

Supersedes § 29 items 4 and the "not run" list:

1. **The § 32.1 cells** can't hold every row at 2× text; owner decision.
2. **Data clear** leaves the launcher's last views until the next render
   (Android sends no broadcast to the app).
3. **Launcher-owned binding after reinstall** (Pixel launcher, API 36): an
   instance not on the home screen keeps one alarm armed while it exists.
4. Items 1–3 and 5–8 of § 29 still apply.
5. NOT RUN: physical OxygenOS, physical TalkBack, TalkBack audio and
   double-tap on the emulator, device-to-device transfer.

### 32.11 13E3 handoff additions

13E3 renders through `SerialRenderer` (no second render path), keeps the
alarm rule under its lock, and adds C jobs to the same coordinator; the
fault-window method of § 32.4 (deleted after use) is the template for
command-path process-death qualification. The § 32.1 decision applies to
the Quick Hydration widget's sizes too.

## 33. Compact widget accessibility closure (F1, § 32.1)

The final independent review accepted F2, F3, F4 and § 7 and left one
item open: the cells of § 32.1 where large text still lost essential
information (missing habit counts; date-only paused, setup, no Arc,
completed, ended and not-started cards; stale without an update message;
a **blank** needs-update card). This section closes what can be closed
and records, with measurements, the one cell that physically can't hold
everything. **Where it differs from § 32.1 and § 32.8, this section
supersedes them.** HOLD MERGE remains in effect; Gate 13E2 stays pending.

Commits on the same branch (no new PR):

1. `a4799e2` fix: keep a visible state in the compact arc widget at large text
2. `be43127` test: qualify the compact arc widget fallback at large text
3. docs: record the Phase 13E2 compact widget accessibility closure

Unchanged: the 2×1 minimum footprint (`minWidth` 110 dp, `minHeight`
40 dp, `targetCellWidth` 2 × `targetCellHeight` 1), every normal-size
layout and the styles that fit them (the fallback runs only where no
style holds the essentials, § 33.4), the premium styling, the 12 sp
floor, the user's text scale (never overridden), the full spoken
summary, `SerialRenderer`, ordered delivery, the midnight alarm, the
coordinator and its holds, atomic storage, the snapshot read transaction,
publication triggers, marker uncertainty, the 20 components, the
exported allowlist, dependencies, permissions, schema, backup, version
`1.3.0+4`. No interactive Water logging, Quick Hydration widget,
headless engine or Weekly Focus; nothing from 13E3. No physical phone,
signing or publication; the published v1.3.0 is untouched.

Evidence paths in this section are relative to
`~/nextrep-qualification/phase13e2/compact-closure/` (synthetic data
only).

### 33.1 The compact fallback

`ArcWidgetSizing.fit` first tries the existing styles exactly as before.
Only when none holds a state's essentials does it use a final **tight
fallback** (`ArcWidgetSizing.TIGHT`): the existing compact layout, 12 sp
(the floor) at the device's own scale measured with `TextPaint`, side
padding 6 dp instead of 10 dp (top and bottom unchanged, 4 dp), and **no
decoration at all** (no mark, bar, badge, ridge or wordmark). It tries,
in order, and draws the first form whose every row fits whole:

1. **The state's own wordings**, fullest first (the date kept full
   longest, then the title, then the counts), each stacked, then with
   **the date on the counts' line** (`4/6 habits · Tue 8 Dec`, the date
   in its own secondary colour by a `ForegroundColorSpan`). This is the
   horizontal arrangement for the very short wide cells.
2. **A short state label over the date** (`ArcWidgetContent.fallbacks`,
   full date first, then "8 Dec").
3. On a one-row size, the **label alone** (never a bare date while a
   label fits); a day is never shown without its date (F1: date first).
4. The date alone, or for undated states the action "Open".

A form that gives up an essential (§ 33.2) marks the render incomplete.
Rows are never clipped or ellipsized: every row's lines are measured and
the TextView's `maxLines` is set to exactly that count.

Fallback labels (**approved by the owner on 9 December 2026**, § 34;
each says the state the full message says, in fewer words):

| State | Full message | Fallback labels, roomiest first |
|---|---|---|
| Counted (active, Minimum or Perfect Day, pause scheduled, no habits) | Day 18 of 92 · 4 of 6 habits today · Tue 8 Dec | own wordings: "Day 18/92", "4/6 habits", "8 Dec"; then "Day 18/92" over the date (counts given up: incomplete) |
| Uncertain | Day 18 of 92 · Open NextRep to update · Tue 8 Dec | own wordings ("Open app to update", "Open app"); then **"Open app"** over the date (the day given up: incomplete); then the day over the date |
| Paused | Paused after Day 18 of 92 | **Paused** |
| Setup saved | Your setup is saved | **Setup saved**, **Not started** |
| No Arc | Start your Winter Arc | **No Arc yet**, **No Arc** |
| Completed | Winter Arc complete | **Arc complete**, **Completed** |
| Ended | Ended early · Day 40 of 92 | **Ended early**, **Ended** |
| Not started | Starts in 3 days | **Not started** |
| Stale | Open NextRep to update · Last updated Wed 25 Nov | own wordings ("Out of date", "Updated 25 Nov"); then **Out of date** over "25 Nov" (the label says the date isn't today's; a stale date never stands alone) |
| Needs update | Open NextRep to finish updating | own wordings; then **Open app to update**, **Open app** |
| Unavailable | Open NextRep | own wording; then **Open app** |
| Below every real placement (declared 110 × 40 dp at 2×) | | **Open** (undated states and stale) |

The spoken summary (the root's content description) keeps the full
wording and every value at every size, as before: e.g. the 2×1 Larger
at 2× reads "NextRep. Tue 8 Dec. Day 18 of 92. 4 of 6 habits today."
while it shows "Day 18/92 / Tue 8 Dec".

### 33.2 What each state must show

From the review's mandatory guarantees: counted states, the Arc day and
total, today's counts and the date; stale, an update message and the
date it was last updated; uncertain, the update action and the date,
never a count; needs-update and unavailable, an action; every other
state, its state label and the date. No size may show a blank card, or
only a date while a label fits. A render that falls short of its state's
guarantee is recorded **incomplete** (`ArcFit.complete = false`).

### 33.3 Results on the constrained cells (actual RemoteViews)

Before = the reviewed head `eea081f` (built from a temporary worktree);
after = this fix. Same synthetic snapshots, same AVDs, same instances,
real Pixel / Launcher3 rendering, read back from `uiautomator` dumps and
screenshots. Contact sheets: `{before,after}/api36-larger/sheet-2.0.png`,
`{before,after}/api26-2x1/sheet-2.0.png`.

**API 36, display size Larger (density 440 → 520), 2× text, 2×1
(462 × 264 px = 142 × 81 dp):**

| State | Before | After |
|---|---|---|
| Active, Perfect/Minimum Day, pause scheduled | Day 18/92 / 9 Dec | Day 18/92 / Wed 9 Dec (**counts not shown**, § 33.5) |
| No habits | Day 18/92 / 9 Dec | Day 18/92 / Wed 9 Dec (§ 33.5) |
| Uncertain | Day 18/92 / 9 Dec | **Open app** / Wed 9 Dec (day in speech only) |
| Paused | 9 Dec | **Paused** / Wed 9 Dec |
| Setup saved | 9 Dec | **Not started** / Wed 9 Dec |
| No Arc | 9 Dec | **No Arc yet** / Wed 9 Dec |
| Completed | 9 Dec | **Completed** / Wed 9 Dec |
| Ended | 9 Dec | **Ended early** / Wed 9 Dec |
| Not started | 9 Dec | **Not started** / Wed 9 Dec |
| Stale | Updated 25 Nov | **Out of date** / 25 Nov |
| Needs update | **blank** | **Open app to update** (two lines) |
| Unavailable | Open NextRep | Open NextRep (unchanged) |

Flagged by `check.py` (blank, date-only, counted without counts, stale or
uncertain without an action or state): **16 of 39 instances before, 3
after** (the three counted-state captures on the 2×1).

**API 36, display size Larger, 2× text, a real 4×1** (placed and resized
on the device this time: 976 × 264 px = **300 × 81 dp**; § 32.1 had only
modelled it):

| State | Before | After |
|---|---|---|
| Counted | Day 18/92 / 9 Dec | **Day 18 of 92 / 4/6 habits · Wed 9 Dec** |
| No habits | Day 18/92 / 9 Dec | Day 18 of 92 / No habits · Wed 9 Dec |
| Uncertain | Day 18/92 / 9 Dec | Day 18 of 92 / **Open app · Wed 9 Dec** |
| Every other state | complete | identical |

All complete.

**API 26 (pre-31), 2× text, 2×1 (370 × 314 px = 134.5 × 114 dp):**

| State | Before | After |
|---|---|---|
| Paused | 9 Dec | **Paused** / Wed 9 Dec |
| Setup saved | 9 Dec | **Your setup is saved** / Wed 9 Dec |
| No Arc | 9 Dec | **Start your Winter Arc** / Wed 9 Dec |
| Completed | 9 Dec | **Winter Arc complete** / Wed 9 Dec |
| Ended | 9 Dec | **Ended early** / Wed 9 Dec |
| Stale | Updated 25 Nov | **Out of date** / Updated 25 Nov |
| Counted, uncertain, needs update, unavailable, not started | complete | identical |

All 13 states complete (6 of 13 flagged before, 0 after). The 6 dp side
padding alone gives the full wording back for setup, no Arc and
completed.

### 33.4 Regression on unchanged cells

- **Model:** the sizing matrix (`matrix/sizing-matrix-before.txt` vs
  `matrix/sizing-matrix-final.txt`; Pixel default and Larger cells,
  measured API 36 and pre-31 cells, the declared minimum; 1×, 1.3×,
  linear and non-linear 2×; 17 states): **all 859 cells that were
  complete are byte-identical**; incomplete cells at real sizes 98 → 28,
  all on the 2×1 Larger at 2× (§ 33.5); no cell shows a blank card
  (`matrix/diff-summary.txt`).
- **Device, API 36 default display** (density 440): 2×1 165 × 95, 2×2
  165 × 206, 4×1 346 × 95 dp (`after/api36-default/`) and a 4×2
  346 × 206–208 dp (`after/api36-default-4x2/`), at 1×, 1.3× and 2×:
  every state complete, 0 flagged, the normal layouts as before.
- **Device, API 36 Larger** (density 520): 2×2 142 × 178 dp at 1×, 1.3×
  and 2×, a 4×2 300 × 178 dp at 2× (`after/api36-larger-4x2/`): every
  state complete. 2×1 and 4×1 at 1× and 1.3×: complete.
- **Device, API 26** 2×1 at 1× and 1.3×: complete. One 1.3× capture read
  the previous state's views (the launcher was still re-binding after
  the font change); re-run alone, correct (`after/api26-2x1/rerun/`).
- Two 4×2 capture passes were started while an earlier pass was still
  switching states on the same emulator; their interleaved results are
  void (kept apart in `void-overlapping-runs/`, not counted) and the
  4×2 at 2× was captured again alone, with the result above.
- **Final build.** The debug build of `be43127` was installed and the
  constrained cells re-captured at 2× (`final/api36-larger`,
  `final/api26-2x1`): every row and bound identical to the pre-commit
  captures. The R8 release build of `be43127` drew the fallback on the
  2×1 Larger at 2× ("Not started / Wed 9 Dec") with no crash in logcat;
  switching states on it is NOT RUN, because snapshots are injected with
  `run-as`, which a non-debuggable build refuses
  (`final/api36-larger-release/README.txt`).

### 33.5 The one remaining constrained cell: owner decision E2-G2

**2×1 with display size Larger at 2× text (142 × 81 dp; API 36 measured):
counted states show the Arc day and the date, not today's habit counts;
uncertain shows the action and the date, not the Arc day.** Every other
state there is complete. Presented for the owner's decision; **the owner chose
Option A on 9 December 2026** (§ 34).

Measured (Roboto from the API 36 image at 24 dp, which is 12 sp at
Android 14+'s 200 %; the same as linear 2× at 12 sp; widths include the
fitter's 2 % margin):

| Quantity | Value |
|---|---|
| Inner width (142 − 2 × 6 dp) | 130 dp |
| Inner height (81 − 2 × 4 dp) | 73 dp |
| One line at 12 sp, 200 % (ascent + descent, no font padding) | 28.5 dp |
| Rows that fit | 2 (57 dp); 3 need 85.5 dp, more than the whole 81 dp cell |
| "Day 18/92" (bold) / "Tue 8 Dec" / "4/6 habits" | 112.8 / 108.8 / 111.3 dp: each fits alone |
| "4/6 habits · 8 Dec" | 191.1 dp |
| "Day 18/92 · 8 Dec" (bold) | 194.4 dp |
| "Day 18/92 · 4/6 habits" (bold) | 243.7 dp |
| "Open app · 8 Dec" | 184.2 dp |
| "4/6 · 8 Dec" | 117.8 dp: fits |

Three essentials need three rows, or two of them on one line, and no
such line fits at 12 sp. Rendered: `after/api36-larger/active-2.0.png`
(and the contact sheet). Not attempted, and why: type below 12 sp (the
floor); reducing the user's scale (forbidden); line spacing under the
font's own ascent + descent (descenders would collide or be clipped, and
large-text users need more leading, not less); a larger declared minimum
(not to be changed silently, and launchers aren't bound by it).

Options (none implemented beyond A; **A approved by the owner**, § 34):

- **A (implemented). Accept as a documented exception**: "Day 18/92 /
  Tue 8 Dec"; the counts in the spoken summary and the app; recorded
  incomplete. Uncertain: "Open app / Tue 8 Dec".
- **B. Bare figures**: "Day 18/92 / 4/6 · 8 Dec" (117.8 dp, fits): every
  number visible, the word "habits" only spoken. Risk: "4/6" beside a
  date can be read as a date. A small change if approved.
- **C. Counts instead of the date**: "Day 18/92 / 4/6 habits": not
  recommended; it drops the date, the only sign that a render is today's
  (F1).

My recommendation: B if the owner accepts the bare fraction, otherwise
A. Either way the 2×1 footprint stays; the Larger 4×1, the default
display and pre-31 sizes need no exception.

Also below every real placement: the declared 110 × 40 dp (no launcher
produced it, § 32.1) holds one row at 1.3× and 2×; there it shows the
state label alone, the date alone (counted, uncertain) or "Open", never
a blank card (tested).

### 33.6 Tests

`ArcWidgetCompactFallbackTest` (JVM, 14; `RobotoMetrics` at 1, 1.15,
1.3, 1.5, 2 and non-linear 2× on 15 measured or modelled sizes plus the
declared minimum):

- no state is ever blank at any size or scale;
- no real size shows only a date while a state label exists;
- the 2×1 Larger at 2× shows each state's label and date (exact rows);
- the 2×1 Larger exception, **measured**: three rows don't fit, each row
  alone does, and no combined line does;
- the Larger 4×1 (modelled and measured) keeps every count beside the
  date;
- the API 26 2×1 at 2× is complete in every state;
- counts are shown wherever the size holds them (every real size but the
  exception);
- stale and uncertain never show a count, always show a reason, and a
  stale date never stands alone;
- needs-update and unavailable always show an action;
- the spoken summary keeps the full wording in the fallback;
- the fallback never replaces a fit that was complete (all default and
  two-row cells at every scale);
- no decoration in the fallback, 12 sp, the user's scale kept;
- every fallback row fits whole (an independent re-wrap: no clipping, no
  ellipsis);
- the fallback labels say the same state in fewer words; a day never
  without its date.

`ArcWidgetSizingTest`: the one test that asserted the 4×1 Larger was
incomplete now asserts it is complete and the 2×1 is the measured limit.
**With the fallback and the joined line disabled, 9 of the 14 new tests
fail** (including the blank-card test) and 2 sizing tests fail
(`regression/mutation-no-fallback.txt`).

### 33.7 A11 and RO9

| | Result |
|---|---|
| **A11** accessibility | **PASS** at every default-display size and scale, display size Larger at 1×, 1.3× and at 2× for 2×2, 4×1 (real, 300 × 81 dp) and 4×2, pre-31 2×1, 2×2 and 4×2 at 2×, every state, emulator TalkBack summary. **Not PASS for one cell, accepted by the owner as a documented limitation (E2-G2 Option A, § 34):** 2×1 Larger at 2×, counted states (counts not drawn) and uncertain (day not drawn); there no card is blank or date-only. TalkBack audio, double-tap and physical TalkBack NOT RUN. |
| **RO9** | PASS except the § 33.5 cell (owner-accepted limitation, not PASS) and TalkBack audio/physical (NOT RUN). |

A1–A10 and A12–A17 unchanged from § 32.8.

### 33.8 Regression on the final head

Local, on the code of `be43127` (the docs commit changes no code). Logs
in `regression/`.

| Step | Result |
|---|---|
| `dart format --set-exit-if-changed lib test tool` | **PASS**: 468 files, 0 changed |
| `flutter analyze` | **PASS**: no issues |
| `flutter test` (all) | **PASS: 3,243** passed, 0 failed (unchanged: no Dart change) |
| JVM `./gradlew :app:testDebugUnitTest` | **PASS: 211** tests, 0 failures (197 + 14) |
| Intermediate commit `a4799e2` | JVM **197**, 0 failures (`regression/per-commit.txt`) |
| `flutter build apk --debug` (qualification suffix) | **PASS** |
| `flutter build apk --release` (R8, debug-signed) | **PASS_RELEASE_SIZE** |
| Permission audit (`aapt2 dump permissions`) | **PASS**: identical (7) |
| Component audit (`tool/release/android_component_audit.dart`) | **PASS**: 20 components; exported allowlist unchanged (4); provider not exported, main process, three actions, home screen only, `updatePeriodMillis` 0 |
| Identity | versionCode 4, versionName 1.3.0, minSdk 24, targetSdk 36; debug certificate |

CI for the exact final head: see the PR.

### 33.9 Limitations after the closure

Supersedes § 32.10 item 1:

1. **The § 33.5 cell** (2×1 Larger, 2× text): counts (counted states)
   and the day (uncertain) not drawn; accepted by the owner as a
   documented limitation (E2-G2 Option A, § 34).
2. **The fallback labels** (§ 33.1) are approved by the owner (§ 34).
   Setup reads "Not started" on the 2×1
   Larger at 2× because "Setup saved" (135.3 dp) is wider than the row
   (130 dp); stale there shows "Out of date" over "25 Nov" without
   "Open app" (two rows hold two of the three).
3. The declared 110 × 40 dp minimum is not a real placement; at 1.3×
   and 2× it holds one row (§ 33.5).
4. § 32.10 items 2–5 still apply.

## 34. Gate 13E2 outcome (owner approval)

Recorded on the same branch as a documentation-only commit. Nothing in
the implementation, tests or evidence changed for this record.

| Item | Record |
|---|---|
| Date | 9 December 2026 |
| PR | #39, "Phase 13E2: Android Arc Progress Widget", open |
| Head approved | `f1de0e498b39b8a7db4f2bb2f6d0aa43e5991f41` (code of `be43127`; § 33.8) |
| PR-head CI on that head | [48229737911](https://github.com/arunachaleswaranms/NextRep/actions/runs/48229737911): "Format, analyze and test" and "Android builds and permission audit" both success |
| Owner | approved Gate 13E2, E2-G1–E2-G11, including **Option A** for E2-G2 |

### 34.1 Decisions

1. **E2-G1–E2-G11: approved** as listed in § 31.
2. **E2-G2: Option A** (§ 33.5). The compact 2×1 widget at 200 % text
   scale with display size Larger (142 × 81 dp, two 12 sp rows) is an
   **accepted documented limitation**: counted states show the Arc day
   and the date, with today's habit counts in the spoken summary and the
   app only; uncertain shows "Open app" and the date. No card is blank or
   date-only. Options B and C are not adopted. A11 for that cell stays
   **not PASS**, recorded as owner-accepted; it is not converted to PASS.
3. **Fallback wording: approved** as listed in § 33.1, including
   "Not started" for setup on the § 33.5 cell, "Out of date" over the
   date for stale, and "Open" below every real placement.
4. **Physical-device qualification: every outstanding requirement is
   retained** (E2-G10). Still NOT RUN and still required before a release
   carries the widget: physical OxygenOS placement, resize, launcher,
   lock-screen and hub, force-stop and reboot behaviour on the owner's
   phone; physical TalkBack (spoken label and tap action); TalkBack audio
   and double-tap; device transfer; and the obligations carried forward
   in § 30, § 32.10 and § 33.9, and in the Phase 13E2 section of
   `docs/RELEASE_CHECKLIST.md`. This approval is not release
   authorization.
5. **E2-G11: approved.** Phase 13E3 has not been begun; the owner's
   instruction recording this approval said not to begin it in this
   step.

### 34.2 State after the approval

- PR #39 stays **open and unmerged** on the owner's instruction; this
  record does not merge it.
- No implementation change: the widget, the compact fallback, the
  tests and the evidence are those of `f1de0e4` (§ 33). Version
  `1.3.0+4`; no signing or publication; the published v1.3.0 is
  untouched.
- CI for this record's commit: see the PR.

## 35. Merge record (PR #39)

Recorded in Phase 13E3's first commit (documentation only), from the
repository and GitHub as verified on 11 December 2026.

| Item | Record |
|---|---|
| PR | #39, "Phase 13E2: Android Arc Progress Widget", **merged** 11 December 2026 13:18:38 UTC |
| Merge commit on `main` | `576a3eb30ceb493c98b19a731afa87076178f62b` (squash) |
| Reviewed implementation head | `f1de0e498b39b8a7db4f2bb2f6d0aa43e5991f41` |
| Owner-approval head (PR head at merge) | `3a29176ef9ae8fd44eef3059dd88b54f790eb36f` |
| Final PR-head CI | [48254469719](https://github.com/arunachaleswaranms/NextRep/actions/runs/48254469719) on `3a29176`: "Format, analyze and test" and "Android builds and permission audit" both success |
| Post-merge CI | [48790750310](https://github.com/arunachaleswaranms/NextRep/actions/runs/48790750310) on `576a3eb` (push): both jobs success |
| Final independent review | complete. The reviewer compared whole Git trees: `f1de0e4` → `3a29176` changed only `PROJECT_STATE.md` and this file (§ 34), and the merged `main` tree equals the final PR tree (`ac1b00d9…`, verified again here) |
| Owner decisions | E2-G1–E2-G11 approved (§ 34.1), **Option A** for E2-G2, the § 33.1 fallback wording approved, every physical-device obligation retained |
| Authorization | **Phase 13E3 authorized** by the owner after the merge |

**What carries forward unchanged.**

- The owner-accepted exception is **specific to the Arc Progress
  widget**: at 2×1 with display size Larger and 200 % text, it may omit
  visible habit counts while keeping the Arc day and the date (counted
  states), and keeps the action and the date in the uncertain state. A11
  and RO9 stay **qualified exceptions for that configuration**, not
  unconditional passes. It is **not** inherited by the interactive Quick
  Hydration widget, whose large-text behaviour is measured and decided
  on its own in Phase 13E3. § 32.11's note that "the § 32.1 decision
  applies to the Quick Hydration widget's sizes too" means the § 32.1
  method (measured text; decoration given up before meaning), not the
  § 33.5 exception.
- Every outstanding physical-device obligation of § 30, § 32.10, § 33.9
  and § 34.1 item 4: OxygenOS placement, resize, launcher, lock screen
  and hub, force-stop and reboot; physical TalkBack (spoken label, tap
  action, audio, double-tap); device-to-device transfer. None is run or
  waived by the merge.
