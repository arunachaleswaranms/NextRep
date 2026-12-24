# Phase 13H — v1.4.0 integration, accessibility, reliability and regression hardening

**Status: complete for Gate 13H, PR open, not merged** — branch
`phase/13h-v1.4-integration-hardening` (worktree `~/labs/NextRep-13H`).
Not a release, a version bump, a signing or a publication. Version stays
`1.3.0+4`; schema v8; backup writer 5, readers 1–5.

## 1. Owner authorization and verified baseline

### 1.1 Authorization (as given by the owner)

The owner merged Phase 13G PR #42 following independent technical
verification and authorized Phase 13H for:

- automated tests, disposable emulators and iOS simulators;
- physical OnePlus / OxygenOS accessibility and UI testing;
- physical widget launcher, lock-screen and privacy testing;
- physical performance, battery-management and reliability testing.

Not authorized: physical audio, headphone and vibration testing;
production signing; the signed upgrade rehearsal; a physical signed
in-place upgrade; a version bump; destructive testing on personal data;
publication; Phase 13I. Automated audio regression tests and safe
synthetic emulator audio checks stay within the automated scope.

The owner's merge of PR #42 is recorded. The individual Gate 13G
decisions (the copy of [PHASE_13G.md § 6](PHASE_13G.md#6-copy-for-owner-approval),
the interpretations I1–I8 and G13G-1) were not separately stated by the
owner and are **not** recorded as approved; no independent visual
inspection by the owner is claimed.

### 1.2 Preflight (23 December 2026, before any 13H change)

| Check | Result |
|---|---|
| Remote fetched | `origin/main` = `732c8fd94d76b81f1e33fc3e5c27879558e1611e`; no commit after it |
| PR #42 | MERGED 23 Dec 2026 14:34:59 UTC, squash `732c8fd`, head `84fc7206d62f836d8c9dcde6b6ed490f77fcfd29` |
| Merge commit shape | one parent, `dee43a2` (the Phase 13F merge); `84fc720` descends from `dee43a2` |
| Tree identity | `732c8fd^{tree}` = `84fc720^{tree}` = `36a2b2ae5eb30279b286ac9f9c3af8246bd014ec` |
| Final PR-head CI [50205266559](https://github.com/arunachaleswaranms/NextRep/actions/runs/50205266559) | success on `84fc720`: "Format, analyze and test" success, "Android builds and permission audit" success |
| Post-merge CI [51357584092](https://github.com/arunachaleswaranms/NextRep/actions/runs/51357584092) | push on `732c8fd`; still running at the first check, so the worktree was created only after it completed: "Format, analyze and test" success (14:35:19–14:55:18 UTC), "Android builds and permission audit" success (14:55:25–15:04:22 UTC) |
| Signing checkout | `~/labs/NextRep` clean, untouched; all 13H work in `~/labs/NextRep-13H` (no `android/key.properties`) |
| Baseline facts | version `1.3.0+4`; package `com.nextrep.nextrep`; schema v8; backup writer 5, readers 1–5; latest published release v1.3.0 |
| Baseline counts (from the 13G record, re-counted on this host in § 17) | Flutter 3,593; dedicated Phase 13G suites 149; JVM 300 |

### 1.3 Owner decisions taken during Phase 13H

| Date | Question | Owner's answer |
|---|---|---|
| 23 Dec 2026 | Landscape Journey viewport (Phase 13C § 24, § 29; 13D § 23), with renders of options | **Option C**: header beside the path on short, wide screens |
| 23 Dec 2026 | TalkBack U-1 (speech vs the completion sound: needs physical audio) | **NOT RUN** in 13H (physical audio not authorized) |
| 23 Dec 2026 | When to run the physical OnePlus session | Later |
| 24 Dec 2026 | Physical OnePlus session, once it was the only open qualification work | **Not in 13H**: every physical row is NOT RUN (owner deferred) |
| 24 Dec 2026, after PR #43 was opened | The owner connected the phone over USB debugging and asked to continue with the physical tests | session held 18:57–19:42 IST (§ 6, § 7) |
| 24 Dec 2026 ~19:00 | Temporary settings and actions for the session | **Yes:** screen timeout 10 min; one reboot near the end; force-stop, kill and battery modes of the QA package. **No:** TalkBack; font, bold and display size; Do Not Disturb for the lock-screen check. **Skip:** Focus Guard (no Usage Access for the QA app) |
| 24 Dec 2026 ~19:38 | Brief landscape rotation for the Journey | **Yes, briefly** |

No other owner decision is recorded; nothing else is claimed as approved.

## 2. Governing specifications

Read in full before any change: PROJECT_STATE.md, V1_4_ROADMAP.md,
PHASE_13A–PHASE_13G, UI_UX_V1_4_SPEC.md, ANDROID_WIDGET_SPEC.md,
WEEKLY_FOCUS_SPEC.md, ARC_MOMENTUM_SPEC.md, ARC_CONTROL_SPEC.md,
RELEASE_CHECKLIST.md, DIRECT_DISTRIBUTION.md, PHASE_12H.md and
PHASE_12I.md (the prior qualification records). Their requirements were
extracted into the consolidated matrix (§ 3); duplicates were merged
into single rows (164 entries in the dedup log, `matrix/MATRIX_NOTES.md`)
and every deferred item was kept.

Contradictions found between them (for the owner; none was resolved by
reinterpreting a requirement):

1. RELEASE_CHECKLIST's Arc Progress line said "exactly **20**
   components"; the Quick Hydration line and the audit tool say 22.
   **Corrected** in 13H (20 with the Arc widget alone, 22 since Quick
   Hydration).
2. ANDROID_WIDGET_SPEC gives RO2, RO6 and Q3 an R cell of "—", while
   § 9.3/§ 9.4 require every RO and Q row at stages I and R. 13H ran them
   at R anyway (§ 10).
3. PHASE_13E3 § 20 places the W28/W29 minified faults in 13I; § 21 Q8
   says "13H/13I". 13H ran the minified faults (§ 11).
4. Q2 and Q14 say "minified"/"release" build in the spec and "signed"
   in 13E3 § 21. 13H ran them on the minified, debug-signed build; the
   signed repetition stays with 13I.
5. Spec § 9.1 allows physical rows other than Q13 to be owner-accepted
   as NOT RUN; 13E2 § 34.1 item 4 says they are "still required before a
   release carries the widget". Owner decision at Gate 13H/13I.
6. V1_4_ROADMAP calls OxygenOS launcher evidence required; the spec
   makes only Q13 (lock screen and hub) mandatory.

## 3. Consolidated qualification matrix

252 requirements (the ten columns the brief asks for: id, origin,
previous result, environment, authorization, method, actual, evidence,
limitation, blocking), deduplicated from every governing document. The
full matrix is in the evidence package (`matrix/matrix.tsv`, and
`matrix/matrix.md` grouped by stream); `actual` was filled only from
recorded evidence, and a row whose method was only partly run is
INCONCLUSIVE, never PASS.

| actual | all | BLOCKING (release) | BLOCKING (interactive logging) | BLOCKING (13I) | OWNER DECISION | NON-BLOCKING |
|---|---|---|---|---|---|---|
| PASS | 122 | 43 | 49 | 2 | 5 | 23 |
| FAIL | 1 | 0 | 1 | 0 | 0 | 0 |
| NOT RUN (owner declined in the physical session) | 8 | 1 | 0 | 0 | 1 | 6 |
| NOT RUN (not authorized) | 13 | 0 | 0 | 0 | 3 | 10 |
| NOT RUN (Phase 13I) | 20 | 0 | 0 | 20 | 0 | 0 |
| NOT RUN (not performed in 13H) | 38 | 9 | 10 | 0 | 3 | 16 |
| INCONCLUSIVE | 30 | 9 | 5 | 0 | 6 | 10 |
| N/A | 3 | 0 | 0 | 0 | 0 | 3 |
| OWNER DECISION | 17 | 1 | 0 | 0 | 11 | 5 |
| **total** | **252** | **63** | **65** | **22** | **29** | **73** |

The release CI row (13H-RC-42) is satisfied by this PR's CI run on its
final head (§ 17). **Blocking rows that are not PASS** (release and
interactive logging):

| Row | Blocks | Actual |
|---|---|---|
| 13H-RM-03 | (release) | OWNER DECISION — 13H-A11Y-1 (time picker help text overlapped at 800×360 1.3×, pre-existing since v1.0.0; copy or input-mode change); every other scene PASS |
| 13H-RC-31 | (release) | INCONCLUSIVE — partial: on the QA package: onboarding, Today, Settings hub, Sound & Feedback, Reminders, Hydration Coach, Journey (both views), widgets; Weekly Focus pic… |
| 13H-RC-36 | (release) | INCONCLUSIVE — partial: landscape Journey PASS; large text and reduced motion not run (owner declined font/display changes; animator scales not asked) |
| 13H-RC-37 | (release) | NOT RUN — owner chose to skip Focus Guard (Usage Access not granted to the QA app) |
| 13H-AWS-01 | (interactive logging) | NOT RUN — launcher screenshots of the lifecycle states not taken (widgets bound only in the holder host) |
| 13H-AWS-02 | (interactive logging) | NOT RUN — rename of built-in Water and a custom "Water" not driven on the R8 build |
| 13H-E1-01 | (release) | NOT RUN — no API 24/26 launcher screenshots (widgets bound in the holder only) |
| 13H-RC-23 | (release) | NOT RUN — full minified smoke checklist not run; partial R8 coverage only |
| 13H-RC-25 | (release) | NOT RUN — dumpsys audio playback events not captured on the 13H R8 build |
| 13H-RC-26 | (release) | INCONCLUSIVE — partial: zero app bytes per UID PASS; the single "Check for updates" request and its answer text not recorded |
| 13H-RCW-10 | (release) | NOT RUN — widget screenshot matrix (4 cells × 3 text scales + display size) not captured; holder only |
| A7 (device transfer) | (release) | NOT RUN — D2D simulation (is_device_transfer=true) not run; the backup-exclusion part is PASS under RO6 |
| A8 | (release) | NOT RUN — snapshot.json content and Water-rename privacy check not run on the R8 build |
| A17 | (release) | NOT RUN — Arc widget fixture-marker check across midnight / zones / rollback not run on R8 |
| Q4 | (interactive logging) | INCONCLUSIVE — partial: 1/5/20× bursts, V2/V3 ABA and restore- / deletion-era tokens not run on R8; consumed, superseded, cancelled, pre-midnight, pre-Restart and data-c… |
| Q5 | (interactive logging) | NOT RUN — rapid-tap runs (10 taps / 3 s, refreshed renders) not run in the 13H R8 matrix |
| Q6 | (interactive logging) | NOT RUN — Today interleave and delayed-builder overlap (W41) not run |
| Q9 | (interactive logging) | INCONCLUSIVE — partial: yesterday's render after midnight and the old session after Restart write nothing (API 26/36); tokens after restore, Arc deletion and Cancel Setu… |
| Q12 | (interactive logging) | INCONCLUSIVE — partial: after K7 / F2 / W59 the next reconcile equals the clean plan id by id (API 34/36); re-plan after a normal widget log and "nothing at goal" not re… |
| Q15 | (interactive logging) | INCONCLUSIVE — partial: one inexact RTC alarm and no jobs / services PASS (API 24–36); am set-standby-bucket rare/restricted and batterystats not run |
| RO1 | (release) | INCONCLUSIVE — partial: removal, several instances and taps PASS in the holder (API 24–36); launcher placement / resize and reboot not run |
| RO3 | (release) | INCONCLUSIVE — partial: stale and uncertain renders PASS (A16/RR15, RR3 rollback, K2–K6 uncertain); malformed / oversized snapshot → unavailable not run on R8 |
| RO4 | (release) | INCONCLUSIVE — partial: Restart (W14, API 26/36) and pm clear + sqlite restore stand-in PASS; in-app restore (formats 1–5), Arc deletion and Cancel Setup not driven |
| RO8 | (release) | INCONCLUSIVE — partial: one inexact non-wakeup RTC alarm, updatePeriodMillis 0, no jobs / services PASS (API 24–36); natural midnight with the app closed and reboot per … |
| RO9 | (release) | NOT RUN — contrast, 48 dp "+1", content descriptions and TalkBack explore-by-touch not run on the 13H R8 build |
| RR1 | (interactive logging) | NOT RUN — K4 then midnight without launch not in the fault subset |
| RR4 | (interactive logging) | NOT RUN — latch before BEGIN across midnight not in the fault subset |
| RR5 | (interactive logging) | NOT RUN — future-dated entries / stamp check not run on R8 |
| RR6 | (interactive logging) | NOT RUN — notGenerationDate (D1) and D2 snapshot cases not run |
| RR7 | (interactive logging) | NOT RUN — null-stamp snapshot injection not run |
| RR10 | (interactive logging) | NOT RUN — removal between receipt and execution (timing race) not run |
| RR16 | (interactive logging) | FAIL (2 FAIL records: valid cold current-token "+1" refused in the API 36 marker-outstanding and API 26 pm-clear runs, host load 55–99, 13H-W-1); every token-class safet… |
| W10 | (interactive logging) | INCONCLUSIVE — partial: automated no-sound / no-haptic tests green; emulator vibrator_manager history and audio capture after widget taps not run |
| T9 | (release) | INCONCLUSIVE — partial: snapshot in app-private no_backup/widgets (arc_widget_boundary_test; observed on R8); malformed → unavailable not exercised on R8 (host tests onl… |
| T12 | (release) | INCONCLUSIVE — partial: renders seen show counts and "Water" only; A8 snapshot-content / rename check not run on R8 |

## 4. Integration architecture and findings

The new integration suite
([test/integration/phase13h_integration_test.dart](../test/integration/phase13h_integration_test.dart),
11 tests) runs the real services on a real SQLite **file**
(`NativeDatabase` with `AppDatabase.configureConnection`), reopening it
to stand in for process death. Each test compares whole-table snapshots
before and after, and refusals are checked by reason, not only by "not
written":

| Scenario | Verified |
|---|---|
| Widget "+1" vs Today "+" | the same rows (progress, XP by source key, Perfect Day), Arc Progress snapshot, Weekly Review and ledger; a stale render refused; reopen keeps it |
| Weekly Focus | touches only `weekly_focus`; a scheduled pause still allows it; while paused it is refused with reason `paused`; Resume brings the same week's focus back |
| Pause | widget, Today and focus writes all refused on a paused day; nothing written |
| Restart | the new Arc carries no focus and no widget authority |
| Restore | no pre-restore request writes into restored data (held render refused; a focus request for the replaced Arc id finds no session); the restored rows equal the exported ones |
| Widget command racing a restore | either order: at most one glass, never into the restored data |
| Concurrent widget, Today and focus writes | serialized; totals exact |
| Midnight at a week boundary | stale day refused (`staleDay`); focus for the old week refused with reason `weekChanged` |
| Minimum Day | target, goal cap, XP once |
| Seasonal late join | the week before joining refused; the first joined week written |

The midnight sweep
([test/features/phase13h_midnight_test.dart](../test/features/phase13h_midnight_test.dart),
17 tests) crosses 23:59:30 → 00:00:02 with each of 15 screens or sheets
open (Settings hub, Reminders, Hydration Coach and its help, Focus
Guard, Data & Backup, Journey path, calendar and help, Journal,
Achievements, Insights, the current and a past Weekly Review, Habits):
no write, no sound, no exception. A Weekly Focus draft held across
midnight writes nothing until Save, and a Today control rolls to the
next day.

**Findings:** no product defect in the integrated behaviour. One weak
assertion in the new suite was found by mutation (§ 5) and corrected.

## 5. Regression tests and mutation probes

New automated tests (all in CI, step "Phase 13H tests"):

| File | Tests | Covers |
|---|---|---|
| `test/integration/phase13h_integration_test.dart` | 11 | § 4 |
| `test/features/phase13h_midnight_test.dart` | 17 | § 4 |
| `test/features/phase13h_journey_landscape_test.dart` | 11 | the layout rule; 800 × 360 at 1×, 1.3×, 2×; an ended Arc at 2×; 568 × 320 stacked; portrait unchanged; rotation keeps view and scroll positions; screen-reader order |
| `test/integration/phase13h_layout_test.dart` | 157 (156 pass, 1 skipped = finding 13H-A11Y-1) | the scenes no earlier sweep covered (§ 8) |

The four stale iOS smokes were refreshed (§ 13). No existing test was
removed, retitled or weakened.

Mutation probes (one product line changed, the suite run, the file
restored; not counted as tests):

| Probe | Result |
|---|---|
| Journey: never side by side / no state key on the views / stacked cap always half | each killed by the landscape tests |
| Widget: render-version check removed | killed by the integration suite |
| Widget: in-transaction trackable re-check removed | survives the 13H suite; killed by the existing `test/domain/transactional_eligibility_test.dart` (H8) |
| Weekly Focus: paused-date blocker disabled | first survived (a second guard still refuses, with reason `notChallengeDay`); the test now asserts the reason, and the probe is killed |
| A11Y-2: the four sheets without the heading | killed by the sweep's heading test |

## 6. Physical-device safety protocol
Written before any device contact
(`~/nextrep-qualification/13h/device/PHYSICAL_DEVICE_PLAN.md`) and
followed:

- Read-only identification first. The owner's installed NextRep
  (`com.nextrep.nextrep` 1.3.0 (4), installed 8 Oct 2026, updated 29 Nov
  2026, holding real data) was never opened, installed over, cleared,
  stopped, read or extracted; the only commands that named it were
  `pm list packages` and `dumpsys package … versionName / lastUpdateTime`,
  identical before and after.
- An isolated qualification app: `com.nextrep.nextrep.qualification`,
  label "NextRep QA", widgets "NextRep QA · Arc progress" / "NextRep QA ·
  Water"; built from the PR head with four **uncommitted** lines in a
  throwaway worktree (since reverted and removed); minified (R8),
  debug-signed (`5317210b…`, not the production certificate); its
  identity was checked with `aapt2` and `apksigner` before install.
  Synthetic data only (the template habits, a Rolling Arc from 24 Dec).
- Every temporary setting was agreed with the owner first and its
  original recorded (`device/original_settings.txt`,
  `device/settings_changes.log`); the owner unlocked the phone each time
  (no PIN requested, no lock-screen change).
- No fault injection, database corruption or audio check on the phone.
  The QA app's completion sounds were switched off; the app has no
  in-app haptics switch (system touch feedback, unchanged), and
  vibration was not assessed.
- Screenshots: status bar cropped off, home-screen shots cropped to the
  QA widgets; no screenshot of a screen listing other apps. UI was read
  through dumps filtered to the QA package (or, on launcher and system
  screens, to NextRep entries and generic controls). One early
  screenshot was saved uncropped (status-bar icons); it was deleted at
  once and the cropping fixed before any other capture. A
  `dumpsys notification` read spilled into other apps' notification
  records; nothing of it was kept, and later reads matched the QA key
  line only.
- Cleanup: both QA widgets removed, the QA app uninstalled (its alarms,
  widget records and notification permission with it), device dumps
  deleted, every setting restored to the recorded original (§ 7).

## 7. Physical-device environment
| Item | Value |
|---|---|
| Device | OnePlus CPH2707, Android 16 (SDK 36), OxygenOS V16.0.0, build CPH2707_16.0.5.1302(EX01), security patch 2026-11-01 |
| Display | 1272 × 2800, 560 dpi, up to 120 Hz; SurfaceFlinger ran the app at 60 Hz throughout (OxygenOS choice, not forced) |
| Launcher / widget picker | `com.android.launcher`; picker and widget host service `com.coloros.assistantscreen` 17.16.21 |
| Connection | USB debugging; serial not recorded |
| Session | 24 Dec 2026, 18:57–19:42 IST, one owner-approved reboot at 19:32 |
| QA build | `qa_r8_ad3a008.apk`, SHA-256 `5fa774fc…932e` (evidence `device/builds/`) |

Settings restored at the end: screen timeout 15 000 ms (raised to 10 min
for the session); auto-rotate off and rotation 0. Auto-rotate read 0 at
18:57 but 1 at 19:39, before the landscape check: the change happened
between the reboot and the rotation request, origin not determined (the
settings history keeps only the last write); it was restored to the
18:57 value. Font scale, density, accessibility, navigation, Do Not
Disturb, lock-screen notification and automatic time settings were never
changed and read identical at the end.

## 8. Accessibility results

Automated (widget tests with the test font, and real-font renders where
the result depends on glyph widths):

- Every Phase 13B–13G screen and sheet is covered by a layout sweep on
  the seven layouts of the Phase 13B matrix (360 × 800 at 1× and 2×,
  320 × 568 at 1.5×, both landscapes, a tablet, 1.3× with reduced
  motion), with the tap-target, label and contrast guidelines at
  360 × 800 for 1×, 2×, bold text and **harness** high contrast
  (Flutter's `highContrast` flag set in the test: Android's high-contrast
  text setting does not reach Flutter, so no emulator high-contrast
  claim is made).
- Phase 13H added the remaining scenes: the Unknown page; the Minimum
  Day sheet and its return dialog; the custom habit form (40-character
  name, validation error); achievement details (and that a locked
  achievement opens nothing); the share choice; the bedtime card, its
  time picker and explanation dialog; both failure views; and Data &
  Backup's export, file-pick, bad-file and restore failures. Each:
  no overflow or sideways scroll, actions reachable and ≥ 48 dp, no
  clipped text, closable, no animation left under reduced motion,
  keyboard Tab to every action and Esc to close, named route, title and
  labelled actions.
- **13H-A11Y-2 (corrected):** the Minimum Day, custom habit form,
  achievement detail and share sheets' titles were plain text, not
  headings (TalkBack's heading navigation found none), unlike the Pause,
  Resume, Active hours and Weekly Focus sheets. Now
  `Semantics(header: true)`; regression test added (fails on the old
  code).
- **13H-A11Y-1 (owner decision):** at 800 × 360 with 1.3× text the
  bedtime time picker's question "When did you go to bed last night?"
  wraps to two lines and Material's landscape header draws the hour and
  minute over the second line. Confirmed with the real Roboto font
  (`a11y/a11y1_timepicker_800x360_1.3x_roboto.png`). Pre-existing: the
  question has been the picker's `helpText` since Phase 6 (v1.0.0).
  Every correction changes copy (a shorter question) or interaction
  (keyboard entry in landscape), so it waits for the owner; its test is
  skipped, not removed.
- **Landscape Journey (owner's Option C):** on a body under 480 dp tall
  with room for two 320 dp columns, the header scrolls in a left column
  with the Path / Calendar switch pinned below it, and the path takes the
  full height: 88 → 280 dp at 800 × 360 (test), and on the emulator
  (914 × 411 dp) a 500 × 279 dp pane at font scale 1.0 and 2.0. Narrower
  short screens stay stacked with the header capped at a third: 68 →
  108 dp at 568 × 320. Portrait unchanged. A rotation keeps the chosen
  view and both scroll positions; a font-size change keeps the pixel
  offset rather than returning to Today (observation, no error). A draft
  that overflowed by 5 px at 568 × 320 on past Arcs was caught by the
  existing calendar layout test before commit.
- **On the OnePlus (§ 6, § 7):** the owner's landscape Journey decision
  works on the real phone (2800 × 1272 px ≈ 800 × 363 dp): header column
  on the left with the Path / Calendar switch pinned below it, path and
  week rows on the right, the header column scrolling to reveal the stats
  card (`device/shots/p07–p09`). Widget content descriptions are present
  (Arc "NextRep. Thu 24 Dec. Day 1 of 92. 0 of 4 habits today."; Water
  "NextRep Water. Thu 24 Dec. 0 of 8 glasses today."; "+1 glass" "Log one
  glass of water, 0 of 8 today") and "+1" measures about 75 × 48 dp.
- **Not run on the phone:** TalkBack (U-2, RO9 speech, the help-topic and
  Weekly Focus announcements) and the large-text, bold and display-size
  checks: the owner declined those settings. U-1: physical audio not
  authorized.

## 9. Performance measurements
Measured on the OnePlus with the minified QA build (`device/`):

| Measure | Result |
|---|---|
| Cold launch (`am start -W` after `am kill`, 5 runs, both widgets placed) | 308, 278, 284, 265, 269 ms (median **278 ms**) |
| Hot launch (5 runs) | 67, 64, 78, 65, 65 ms (median **65 ms**) |
| Frames (SurfaceFlinger frame timeline on the app's Flutter surface; last 63–64 frames per sample) | Journey scroll (three samples), tab switches, Today scroll: every frame presented, **0 janky** |
| Memory, cached after use | PSS 91 MB, RSS 229 MB (Java heap 2 MB, native heap 14 MB, graphics 5 MB) |
| Widget tap to visible render (cold, warm, cached, Restrict, after reboot; poll includes 1–2 s of UI-dump cost) | ≤ 2.48–2.80 s |

`am start -W` times Android's first frame (the splash), not Flutter's
first content frame. Android's `gfxinfo` does not see Flutter frames
(0 rendered), so the frame timeline was used; its per-frame present
times are relative and were not turned into intervals. Not run: profile
builds and FrameTiming (M9), 30 + 30 launches (RR12), fresh-install
first reveal (13H-UI-09), ambient-animation GC (13H-UI-10), battery
drain.

The emulator timings recorded earlier on a heavily loaded host (cold /
second-cold 969 / 611 ms on API 24 … 2677 / 2251 ms on API 36) are not
performance evidence.

## 10. Widget release-stage results

Build: `r8_unsuffixed_732c8fd.apk` (minified, debug-signed, SHA-256
`366629bc…5459`) on disposable AVDs (Pixel 5, Google APIs arm64) for API
24, 26, 31, 34 and 36, widgets bound in a throwaway holder app. Judged
by durable effect (database rows read as root, snapshot hash and token,
marker file, PendingIntent send result, process starts, the widget view),
because the release build's widget trace is silent. 182 run records; the
lead re-derived every verdict from the raw records: 9 raw FAIL records,
7 voided by a specific re-judgement (parser formats on API 24, a
database read while the app held it, a missing `awk`, watcher timing, a
W9 precondition), **2 real FAILs** (13H-W-1).

| Criterion | 24 | 26 | 31 | 34 | 36 |
|---|---|---|---|---|---|
| Smoke (install, onboarding, Today, no FATAL) | PASS | PASS | PASS | PASS | PASS |
| W58/RR16 every token class after Force stop (§ 12) | PASS | PASS | PASS | PASS | PASS |
| W58 marker outstanding | PASS | PASS | PASS | PASS | PASS ×2, **FAIL ×1** (13H-W-1) |
| W58 `pm clear` + restore | PASS | PASS ×2, **FAIL ×1** (13H-W-1) | PASS | PASS | PASS |
| A16/RR15 time and zone re-render | NOT RUN | PASS | PASS | PASS | PASS |
| RR2 zone across dates, RR3 clock back/forward, held token | NOT RUN | PASS | PASS | PASS | PASS |
| Q10/T1/T2 shell uid 2000 and a second app never deliver | PASS | PASS | PASS | PASS | PASS |
| W18/T4 18 malformed extras | PASS | PASS | PASS | PASS | PASS |
| W51/W52 removed instance, survivor | PASS | PASS | PASS | PASS | PASS |
| T3/W19 explicit, immutable PendingIntents | PASS | PASS | PASS | PASS | PASS |
| T7/T8 MainActivity with arbitrary data writes nothing | PASS | PASS | PASS | PASS | PASS |
| RO7/Q14/W23 zero network bytes | PASS | PASS | PASS | PASS | PASS |
| RO6/A7 `bmgr` backup holds no `widgets/` or `no_backup` | PASS | PASS | PASS | PASS | PASS |
| RO8/REL-6 one inexact RTC midnight alarm, `updatePeriodMillis` 0, no jobs | PASS | PASS | PASS | PASS | PASS |
| W9, Q7/W26, W8, W5 goal, Q9/W13, W14 | — | PASS | — | — | PASS |
| W5 paused | — | — | PASS | — | — |

Not run on the minified build in 13H (each listed in § 3 with its
reason): widget launcher screenshots and the screenshot matrix (RCW-10,
E1-01, AWS-01; widgets were bound in a holder app, not a launcher);
RO9 accessibility on the build; snapshot content and the Water rename
(A8, T12, AWS-02); a malformed snapshot (RO3, T9); in-app restore, Arc
deletion and Cancel Season with a widget (RO4, Q9); bursts, rapid taps
and Today interleaving (Q4, Q5, Q6); RR1, RR4–RR7, RR10; standby
buckets and batterystats (Q15); the D2D transfer simulation (A7); a
natural midnight with the app closed (RO8); W5 Water off / ended /
completed / absent (covered by 13E3 JVM and Dart tests). The first
launch after an update is covered by the dev-key upgrade's Q11
stand-in (§ 15). Physical rows: § 10.1.

Upgrade stand-in (Q11, § 15): installed over v1.3.0 and never launched,
the Quick Hydration widget shows "Water · Open NextRep" with no "+1",
the database stays byte-identical and no widget file is written.

### 10.1 On the OnePlus (OxygenOS 16), QA package

| Check | Result |
|---|---|
| Widget picker | lists exactly "NextRep QA · Arc progress" ("Your Arc day and today's habits done. Tap to open NextRep.") and "NextRep QA · Water", 2 × 1 |
| Placement (RO1 part) | both added to the home screen, bound to `com.android.launcher` (ids 398, 399); the system records `widgetCategory=1` (home screen) and no keyguard layout; Arc "Day 1 of 92 · 0 of 4 habits today · Thu 24 Dec", Water "Water 0 / 8 · 24 Dec" with "+1 glass" |
| **Q13 / RO5 lock screen and hub** | OxygenOS's lock screen does take widgets: its editor's "Add widget" picker, scrolled to the end, **does not offer NextRep QA**. On the locked keyguard after the reboot, 46 SystemUI nodes, **none from NextRep and no "+1"**. The QA widgets were hosted only by the launcher; the picker service has no reachable shelf or hub surface. **PASS** (Always-On Display not examined separately; no AOD widget host exists) |
| Warm "+1" | 0 → 1, rendered ≤ 2.48 s |
| Cold "+1" after `am kill` (Q8, Q15) | process started for the broadcast; 1 → 2 ≤ 2.80 s |
| Rapid taps (Q5) | 10 taps in 2.29 s from 2 / 8: 6 commits to 8 / 8; stored value = widget "8 / 8 · Goal reached" = Today; the completed widget's body tap then opened the app; nothing shown as logged without a commit |
| Force stop (W58 / RR16 / R-W11) | the current render's "+1" committed **0**; the OxygenOS launcher then opened NextRep QA (`MAIN/LAUNCHER`), the app re-published, and the next tap committed exactly once (5 → 6) |
| Battery: "Restrict background activity" (OxygenOS; AOSP `RUN_ANY_IN_BACKGROUND` unchanged) | cold "+1" committed 6 → 7 ≤ 2.43 s; mode restored to "Smart mode (Recommended)" |
| Cached process (pending freeze) | tap committed 7 → 8 on the same process ≤ 2.50 s; frozen flag at the tap not confirmed |
| Reminders (QA app) | 39 alarms: one inexact non-wakeup RTC widget midnight alarm (00:00:01, 1 h window; RO8) and 38 notification alarms; no jobs or services. The 19:20 daily reminder was delivered at about 19:21:10 with the app backgrounded |
| Reboot (J15) | QA process started for the widget broadcast 27 s after boot; 38 alarms back within 36 s, identical (type, tag, time, window); widgets showed 7 / 8 with "+1"; one tap 7 → 8 |
| Network (RO7 / Q14) | the QA UID absent from `netstats detail`; App info "Data usage 0 B" |
| Parity | after the burst and after the reboot, Today matched both widgets |

Every valid tap on the phone committed (8 of 8); none was refused.

## 11. Fault-injection results

Fault build: `732c8fd` plus the **uncommitted** fault patch (rebased
from 13E3; three hunks adapted at the same points), minified, debug
signed, on disposable AVDs API 36 (86 records) and API 34 (35). The
lead re-derived the counts from the raw records and reviewed all 17
recorded verdict corrections (judge expectations aligned with § 6.6 and
the 13E3 record, e.g. X1 at K2 "launch runs 3→4"; harness faults such
as the keyboard covering "Restart Arc").

| Point | API 36 | API 34 |
|---|---|---|
| K1–K6 | 3 PASS each | K1–K4 3 PASS each; K6 3 PASS (+1 INVALID) |
| K7 cold command / W59 cold launch (R-W6) | 3 PASS each | 3 PASS each |
| K8 | N/A under A2 | N/A |
| F1, F3, F4, MW | 3 PASS each | 3 PASS each; F3 +1 FAIL (13H-W-1) |
| F2 (reconcile throws) | 3 PASS | NOT RUN |
| F5 lost reply / late reply | 3 PASS (+1 FAIL 13H-W-1, +1 INVALID) / 3 PASS (+1 INVALID) | NOT RUN |
| X1 at K2, K4, K6 | 3 PASS each | NOT RUN |
| X2 Restart during a held command | 6 PASS, 2 INCONCLUSIVE (screen not captured), 3 INVALID (harness) | NOT RUN |
| X3 | 3 PASS | NOT RUN |
| W55 worker guard, main-thread stall, first cold tap after an update | 3 PASS each | NOT RUN |
| W56 guard then kill / then wait | 3 PASS each | NOT RUN |
| W57 marker deletion and replay | 0 issues across all records | 0 issues |

X2 shows a designed fail-safe: a Restart waits behind a held widget
command for at most 15 s; past that it shows "Couldn't restart. Nothing
was changed." with Retry, sessions unchanged, the glass counted once.

**Clean-build hook audit:** the release APK built from the clean tree
(`7f6d9966…fc23`) and the final branch APK (`7e9c4e9e…e2e9`) contain
`Fault13E3`, `fault13e3`, `NextRepFault`, `injected F` and `mainstall`
**0** times; the fault APK contains them (positive control).

## 12. R-W6 and R-W11 evidence

**R-W6** (identical on API 34 and 36, 3 trials each): a kill at K7
during a widget command, or during an app cold launch (W59), leaves the
pending-notification list intact (54 entries) but **0 real alarms**;
the next reconcile (an app launch, 1.8–5.8 s later in the harness)
restores alarms identical to a clean reconcile (ids, times, `origWhen`)
within 3.3–6.9 s. F2 keeps the old plan (54 alarms). How long reminders
stay lost when nothing triggers a reconcile was **not** measured: the
harness always triggered one. R-W6 remains unbounded as documented;
owner reconsideration at Gate 13I.

**R-W11** (W58/RR16 by token class, ≥ 3 current-token Force-stop runs
per API):

| Token class | API 24 / 26 / 31 / **34** | API 36 |
|---|---|---|
| Current, unused, after Force stop | platform send delivered, **+1 once**, token rotated | platform send **CANCELED** (Force stop cancels PendingIntents); app-side current +1 once |
| Consumed, superseded, cancelled, cancelled by re-render, removed instance | refused, 0 | same |
| Consumed with the marker outstanding | 0; recovery publish rotates the token | same |
| `pm clear` with held tokens | 0; no database created | same |
| **OnePlus, OxygenOS 16 (physical, QA package)** | — | current token after a shell force-stop: **0 commits**; the launcher falls back to opening the app; the next render commits once (§ 10.1) |

API 34, never measured before, behaves like 24/26/31. The current token
never committed more than once on any API. R-W11 stays API-dependent;
owner reconsideration at Gate 13I.

## 13. iOS simulator results

iPhone 17 simulator, iOS 27.0. Baseline at `732c8fd`: day_one, phase2,
phase7_release, phase11d_about and phase11e_ios PASS; phase3–phase6
FAIL (stale). Refreshed in 13H (labels, navigation, the catalogue's 32
achievements; every behavioural assertion kept; added database checks
for Arc 1's 9 unlocks, one Arc left after deletion, and the late-join
copy). Final head: `flutter build ios --simulator` succeeds and **all
nine smokes PASS**. Note for the version bump (13I): phase11e_ios
expects "Version 1.3.0" / "Build 4".

## 14. Security and privacy audit

Final branch APK (`r8_unsuffixed_9ea05e3.apk`, minified, debug-signed
CN=Android Debug, `com.nextrep.nextrep` 1.3.0 (4)):

- `tool/release/android_component_audit.dart`: **passed**: 22
  components (22 expected); exported exactly MainActivity,
  SystemJobService, DiagnosticsReceiver, ProfileInstallReceiver; both
  widget providers not exported, main process, home screen only,
  `updatePeriodMillis` 0, no configuration; WidgetActionReceiver not
  exported, no intent filter.
- Permissions exactly: INTERNET, RECEIVE_BOOT_COMPLETED, VIBRATE,
  POST_NOTIFICATIONS, PACKAGE_USAGE_STATS, WAKE_LOCK,
  `com.nextrep.nextrep.DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION`.
- No fault-hook string in the dex or `libapp.so` (§ 11).
- Emulator security rows (§ 10): unauthorized broadcasts never
  delivered; malformed extras ignored; PendingIntents explicit and
  immutable; MainActivity with arbitrary data writes nothing; zero
  network for the app's UID on every API and every upgrade step; widget
  files never in `bmgr` backups.
- Catalogue invariants unchanged: 32 achievements, 92 challenge days, 13
  Arc weeks (tests, and the refreshed smokes).
- No schema, backup-format or migration change; no new permission,
  exported component, foreground service, battery exemption or
  background mechanism.
- Pre-existing, unchanged: no `allowBackup` attribute (Android's
  default), the app data being covered by `bmgr` except `no_backup`.

## 15. Data integrity and the dev-key upgrade

Disposable AVD (API 36, Pixel 7, 411 × 914 dp), debug key only: this is
an **unsigned dev-key upgrade**, not the signed upgrade rehearsal (not
authorized; 13I). v1.3.0 debug build from `bba684b` → the 13H minified
build from `277f5cb` (same Android debug certificate):

| Row | Result |
|---|---|
| Install over v1.3.0, not launched | database byte-identical (`user_version` 7); `shared_prefs` unchanged |
| First launch: v7 → v8 | all 13 v7 tables identical row for row; `weekly_focus` added, empty; `integrity_check` ok; `foreign_key_check` empty; 44 reminder alarms and 1 job unchanged |
| Natural run (no forced job) | Focus Guard worker ran on schedule; nothing changed |
| Genuine v1.3.0 format-4 export restored on 13H | equal after keying Arcs by kind and start date (ids 1, 2 → 3, 4); reminders and Focus Guard return off with their settings |
| v1.3.0 restoring a 13H format-5 file (WF-A13) | refused, "made by a newer version… Nothing was changed"; database hash identical |
| Q11 stand-in | § 10 |
| Midnight with Today open (WF-A18) | Today moved to the next day by itself; same process; no write |
| Pause from tomorrow, reboot with the clock moved (13H-AC-01) | one `arc_freezes` row; reminders cut to today's; after reboot "Arc paused"; 0 alarms; database unchanged by the reboot |
| Network | 0 bytes at every step |

Automated: every CI suite passes on the final head, including the
migration (v1 → v8), backup (writes 5, reads 1–5), the seven 13F F1
clock tests and the eleven 13E3 F1-R restore tests (§ 17).

## 16. Findings and corrections

| ID | Severity | Origin | Status |
|---|---|---|---|
| Landscape Journey viewport | usability, pre-existing since v1.3 | 13C § 24, § 29 | **Corrected** (owner's Option C), 11 tests |
| 13H-A11Y-2 sheet titles not headings | accessibility, minor | 13H sweep | **Corrected**, regression test |
| 13H-A11Y-1 bedtime picker question overlapped in landscape at 1.3× | visual/accessibility, minor, pre-existing (v1.0.0) | 13H sweep | **Owner decision** (copy or interaction) |
| 13H-W-1 valid cold "+1" refused under heavy host load | reliability, safe (nothing written, never twice) | 13H widget matrix (2 of 92 valid cold sends at load 55–99) and fault runs (5 at load 20–90); 0 of ~80 at load 7–9 | **Owner decision**: accept as a residual or tune the engine/host timeouts (3 s / 6 s, inside the 10 s broadcast budget); on the phone 0 of 8 valid taps refused (§ 10.1) |
| RELEASE_CHECKLIST "exactly 20 components" | documentation | 13H brief | **Corrected** to 22 |
| README quality gates at v7 / format 4 | documentation | 13H | **Corrected** to v8 / format 5 |
| Four stale iOS smokes | test maintenance | 12H / 13C | **Refreshed** |
| Weak refusal assertion in the new suite | test quality | 13H mutation | **Corrected** |

Observations (no change made): reminders re-armed by a reboot on the
day before a pause fire late if the clock then jumps into the paused
day, and delivered notifications are not withdrawn on launch (a
clock-jump artifact on the emulator); a font-size change on the Journey
keeps the pixel offset rather than returning to Today; the 13H build and
its exports still say 1.3.0 (no version bump authorized). On the phone:
after a force-stop the OxygenOS launcher opens the app when the widget's
cancelled "+1" can't be delivered (no write; a reasonable fallback, not
NextRep's code); the app has no in-app haptics switch.

## 17. Test-count reconciliation

Counts are automated tests only (no physical check, mutation probe or
screenshot is counted). Raw JSON results:
`~/nextrep-qualification/13h/reports/`.

| Suite | Baseline `732c8fd` (re-counted here) | Final head | Change |
|---|---|---|---|
| Flutter (`flutter test`) | 3,593 passed, 0 failed, 0 skipped | **3,789**: 3,788 passed, 0 failed, **1 skipped** | +196 (11 integration, 17 midnight, 11 landscape Journey, 157 layout/accessibility; the skipped one is finding 13H-A11Y-1's test, skipped pending the owner, not passed) |
| Dedicated Phase 13G suites | 149 | **149** | none |
| Dedicated Phase 13H suites (CI step) | — | **196** (195 passed, 1 skipped) | new |
| JVM (`:app:testDebugUnitTest`) | 300 | **300** | none |
| iOS simulator smokes | 9 (5 pass, 4 stale FAIL) | **9 PASS** | 4 refreshed |

No test was removed, retitled or excluded; the only file-level changes
to existing tests are the four refreshed iOS smokes (§ 13) and a
corrected comment in the phase 7 smoke. The first JVM baseline attempt
failed with zero tests run (two Gradle builds raced in the shared
Flutter SDK's Kotlin cache); the re-run gave 300.

Every CI suite step on the final code: migration 97, backup 157,
lifecycle 72, Weekly Review 169, Calendar 96, 12D 166, 12E2 146, 12F
220, 12G 127, 12H 125, Focus Guard 104, manual update check 198, release
qualification 71, design system 249, 13D 323, 13E2 79, 13E3 90, 13F 103
(the seven F1 clock tests among them), 13G 149, 13H 196 (1 skipped), all
passing; the eleven F1-R restore tests pass in the full run. `dart
format` clean; `flutter analyze` no issues. Builds on the final code:
debug APK, minified release APK (non-signing worktree, debug-signed),
`flutter build ios --simulator`.

## 18. Visual and evidence index

Evidence is kept outside the repository in
`~/nextrep-qualification/13h/` (README, HTML index and a ZIP for
independent review). It contains synthetic data only: no personal
database, owner identifier, device serial, private notification, key or
credential, and no raw synthetic database (only hashes and table
dumps).

| Folder | Contents |
|---|---|
| `matrix/` | the matrix (TSV and Markdown), dedup notes |
| `reports/` | Flutter and JVM results (JSON), per-CI-step suites, mutation probes |
| `shots/journey_landscape/` | before, options and final renders (real fonts) |
| `a11y/` | 13H-A11Y-1 render |
| `upgrade/` | dev-key upgrade: table dumps and diffs, screenshots, landscape Journey on the emulator |
| `widgets/` | the five-API matrix: per-run records, helper apps, harness |
| `faults/` | fault patch, per-trial records, screenshots, hook audit |
| `ios/` | baseline, refreshed and final smoke logs |
| `security/` | component audits, badging, manifest |
| `builds/` | APK identities |
| `device/` | the physical-device plan; the session's results (`RESULTS.md`), recorded original settings and change log, QA alarm sets before and after the reboot, startup and frame measurements, cropped screenshots (picker, widgets, landscape Journey), the QA APK |

## 19. Remaining limitations

- Debug-signed builds throughout: none stands in for the production
  signed candidate (13I).
- The physical session lasted about an hour on one OxygenOS build with
  a freshly installed QA package (ACTIVE standby bucket, label "NextRep
  QA"); it can't stand in for the long-installed production app, for
  days of OEM battery management, or for the production signer.
- The release build's widget trace is silent; event order is inferred
  from durable state.
- Emulator timings come from a heavily loaded host.
- Harness high contrast is Flutter's flag in tests, not Android's
  setting.
- WF S1/S6 (a clock set back with nothing stored to contradict it) and
  R-W6/R-W11 remain as documented; no trusted clock, network dependency
  or extra persistent high-water mark was added.

## 20. Explicit NOT RUN items
| Item | Reason |
|---|---|
| TalkBack U-2, widget speech (RO9), help-topic and Weekly Focus announcements (UI-02, UI-06, UI-07, WF-A17); large text, bold, display size (RC-36 part, UI-08, E3-G2, E2-G2 part) | owner declined those settings in the physical session |
| Focus Guard on the phone (RC-37) | owner chose to skip (no Usage Access for the QA app) |
| Widget resize and several instances (RO1 part, R-W7); shell broadcasts on the phone (W17); 3-button navigation (X8 part); keyboard (X7); colour contrast (X9); update check on the phone (RC-38); fresh-install timing, profile builds, 30 + 30 launches; natural midnight; days-long kill observation (R-W6 on the phone); closed 1–3 h reminder runs | not done in the one-hour session |
| U-1, the Perfect Day sound, wired headphones, the 1 s cutoff, vibration | physical audio not authorized |
| Q10 signed-APK audit, Q11/RR11/W54 signed rehearsal, signed upgrade, version bump, publication | Phase 13I / not authorized |
| On API 34: F2, F5, X1–X3, W55, W56; on API 24: A16, RR2, RR3 | outside the planned emulator subset (run on API 36, or 26/31/34/36) |
| W5 Water off / ended / completed / absent on a device; W14 after restore or deletion | not driven on the emulators (covered by 13E3 automated tests) |
| Unbounded R-W6 window without a reconcile | the harness always triggered one |

## 21. Release blockers
For a v1.4.0 release (none of which 13H may resolve):

1. Version bump, production signing, the signed upgrade rehearsal and
   the signed-candidate rows (Q10, Q11, RR11, W54): Phase 13I.
2. The release-stage widget rows still NOT RUN or INCONCLUSIVE (§ 3,
   § 10), and RR16's two refused valid taps on the emulators (13H-W-1);
   the full minified smoke checklist (RC-23), the playback events
   (RC-25) and the recorded update-check request (RC-26).
3. Physical rows not run or only partly run (TalkBack U-2, RO9 speech,
   large text, Focus Guard on the phone, widget resize, the 13D § 26.3
   table): run, or explicitly accepted by the owner as NOT RUN
   (contradiction 5, § 2).
4. U-1 and the physical audio rows: authorization or a new waiver.
5. Owner decisions: 13H-A11Y-1, 13H-W-1, R-W6 and R-W11 (Gate 13I), the
   pending Gate 13G copy, I1–I8 and G13G-1, and Gate 13C C13/M10 and 13D
   D12 as recorded.

**Q13 is no longer a blocker:** it passed on the OxygenOS phone
(§ 10.1). No security, privacy or data-integrity defect is open.

## 22. Gate 13H verdicts and owner decisions
| Area | Verdict | Basis |
|---|---|---|
| Integrated application reliability | **PASS** | § 4, § 15; all suites green |
| Data integrity | **PASS** | § 15; migration and backup suites; no schema/format change |
| Accessibility | **PASS (automated)**; physical **INCONCLUSIVE**: labels, target size and landscape checked on the phone, TalkBack and large text declined | § 8; one owner decision (13H-A11Y-1) |
| Visual quality | **PASS for app screens** (automated renders, emulator, and the landscape Journey on the phone); owner visual acceptance of Option C pending; widget screenshot matrix **NOT RUN** | § 8, § 10, § 18 |
| Physical performance | **INCONCLUSIVE**: measured on the phone (cold 278 ms, hot 65 ms medians; 0 janky frames in every sample; widget render ≤ 2.8 s), but the M9 / RR12 / U-8 protocols only partly run | § 9 |
| Arc Progress widget | **INCONCLUSIVE for release**: every criterion run passed on the five emulator APIs and on the phone (placement, content, labels, reboot, never on the lock screen); RO1, RO3, RO4, RO8 partly run; RO9 speech **NOT RUN** | § 3, § 10 |
| Interactive Quick Hydration widget | **INCONCLUSIVE for release**: never more than one glass and never an unauthorized write on any API, fault point or on the phone; **Q13 PASS** on OxygenOS; on the phone every valid tap committed (8 of 8) and Q5, Q8, RR16 passed; on the emulators RR16 **FAIL** on availability (13H-W-1); Q4, Q9, Q12, Q15 partial; Q6, RR1, RR4–RR7, RR10 **NOT RUN** | § 3, § 10–§ 12 |
| OxygenOS privacy (Q13) | **PASS** | § 10.1 |
| Minified fault-injection qualification | **PASS** for every fault point run (K1–K7, F1–F5, X1–X3, W55–W57, W59 on API 36; a subset on API 34): never a double count or a write outside the authorized path; 13H-W-1 availability noted; the § 11.1 RR rows not in the subset are counted under the widget verdict | § 11 |
| Focus Guard and reminder reliability | **PASS** for reminders (emulators, and on the phone: delivered on time in Smart mode, alarms restored identically after a reboot); Focus Guard **PASS** on emulators, physical **NOT RUN** (owner skipped); R-W6 open as documented | § 10.1, § 12, § 15 |
| iOS simulator qualification | **PASS** | § 13 |
| Security audit | **PASS** | § 14; zero network for the QA app on the phone |
| Development merge readiness | **Recommended**, with the release-stage obligations of § 21 documented | |
| Production release readiness | **NOT READY**: production GO is not inferred | § 21 |

**Recommendation on interactive widget inclusion:** Q13, the one
mandatory physical criterion, passed on the OxygenOS phone, so the "+1"
no longer has to fall back to "Open Water" on that ground. Recommend
**including the interactive Quick Hydration widget** in v1.4.0 **if**
the owner accepts 13H-W-1 as a residual (a valid cold tap refused, with
nothing written, only under heavy emulator host load; 0 refusals in 8
taps on the phone) or approves a timeout change, and the remaining
INCONCLUSIVE / NOT RUN interactive rows (§ 3) are completed in 13I or
explicitly accepted. Otherwise ship the owner-chosen "Open Water"
fallback.

**Decisions requested from the owner at Gate 13H:** visual acceptance of
the landscape Journey (Option C, now also seen on the phone);
13H-A11Y-1; 13H-W-1; whether the physical rows declined or not run
(§ 20) may be accepted as NOT RUN for v1.4.0 (§ 2, item 5); and the
inclusion recommendation above. R-W6 and R-W11 stay for Gate 13I.
