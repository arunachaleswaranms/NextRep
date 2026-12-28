# Phase 13H — v1.4.0 integration, accessibility, reliability and regression hardening

**Status: complete for Gate 13H, PR open, not merged** — branch
`phase/13h-v1.4-integration-hardening` (worktree `~/labs/NextRep-13H`).
The review corrections F1–F5 (§ 23), the final targeted corrections
H1–H3 (§ 24: 13H-A11Y-1, 13H-A11Y-3 and 13H-TZ-1 closed) and H4, F6 and
F7 (§ 25: 13H-A11Y-4 closed, the `tzset` fallback and the refresh's cost
qualified, H5 deferred to Gate 13I) are applied.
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
- **13H-A11Y-1 (partly corrected in F1, § 23.3):** at 800 × 360 with
  1.3× text the bedtime time picker's question "When did you go to bed
  last night?" wrapped to two lines and Material's landscape header drew
  the hour and minute over the second line. Confirmed with the real
  Roboto font (`a11y/a11y1_timepicker_800x360_1.3x_roboto.png`).
  Pre-existing: the question had been the picker's `helpText` since
  Phase 6 (v1.0.0).
  - The owner approved shorter copy. The heading is now "Last night's
    bedtime", which clears the time at 1×, 1.3× and 568 × 320.
  - It still overlaps at 800 × 360 with 2× text.
  - A separate pre-existing finding, 13H-A11Y-3: the 568 × 320 action
    row is clipped.
  - Both are reported to the owner; their tests are skipped, not removed.
  - **(H1–H2, § 24.2)** Both are closed by the adaptive bedtime picker.
    The two finding tests run and pass.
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
| Reminders (QA app) | 39 alarms: one inexact non-wakeup RTC widget midnight alarm (00:00:01, 1 h window; RO8) and 38 notification alarms; no jobs or services. The 19:20 daily reminder was delivered at about 19:21:10 with the app backgrounded: about 70 s after its slot, inside the alarm's inexact window (`window=+3m7s`, to 19:23:07). That is within the platform's tolerance, not "on time" (corrected in F4, § 23.6) |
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
| 13H-A11Y-1 bedtime picker question overlapped in landscape at 1.3× | visual/accessibility, minor, pre-existing (v1.0.0) | 13H sweep | **Partly corrected** (F1: owner-approved heading "Last night's bedtime"); **closed by H1** (adaptive picker, § 24.2) |
| 13H-A11Y-3 bedtime picker action row clipped at 568 × 320 | accessibility, pre-existing | F1 real-font sweep | **Closed by H2** (§ 24.2); the finding test runs and passes |
| 13H-TZ-1 a live process keeps its start-up time zone (API 24/25) | data integrity, pre-existing | F3 emulator run | **Closed by H3** (`SystemClock` re-reads the zone, § 24.3) |
| 13H-A11Y-4 Material's picker unusable at 568 × 320 on four other screens | accessibility, pre-existing | H1–H2 measurement | **Closed by H4** (the shared adaptive picker, § 25.2) |
| 13H-REM-1 reminders follow a zone change only at the next launch or resume | reminders, pre-existing (Phase 4 design) | H3 lifecycle run | **DEFERRED TO GATE 13I** (owner, § 25.6); not corrected |
| 13H-PICK-PORTRAIT compact picker in portrait on 393 dp phones and the iPhone 17 | behaviour, follows from the accepted opening-time rule | H4 emulator and probe | **Owner question** (§ 25.2) |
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
| ~~On API 34: F2, F5, X1–X3, W55, W56; on API 24: A16, RR2, RR3~~ | run in F1–F5 (§ 23.5) |
| ~~W5 Water off / ended / completed / absent on a device; W14 after restore or deletion~~ | run in F1–F5 on the emulators (§ 23.5); "ended" as a home state is N/A |
| Unbounded R-W6 window without a reconcile | a 60-minute bounded observation ran in F1–F5 (§ 23.5.4); longer windows not run |

## 21. Release blockers
For a v1.4.0 release (none of which 13H may resolve):

1. Version bump, production signing, the signed upgrade rehearsal and
   the signed-candidate rows (Q10, Q11, RR11, W54): Phase 13I.
2. Interactive Quick Hydration availability and recovery: RR16, F3 and
   F5 are FAIL (13H-W-1; seven refused valid taps, nothing written).
   RC-23, RC-25, RC-26 and the emulator widget rows ran in F1–F5 (§ 23).
3. Physical rows not run or only partly run (TalkBack U-2, RO9 speech,
   large text, Focus Guard on the phone, widget resize, the 13D § 26.3
   table): run, or explicitly accepted by the owner as NOT RUN
   (contradiction 5, § 2).
4. U-1 and the physical audio rows: authorization or a new waiver.
5. Owner decisions: 13H-PICK-PORTRAIT (§ 25.2; 13H-A11Y-1, 13H-A11Y-3,
   13H-TZ-1 and 13H-A11Y-4 are closed), 13H-W-1, 13H-REM-1 (H5), R-W6 and
   R-W11 (Gate 13I), the
   pending Gate 13G copy, I1–I8 and G13G-1, and Gate 13C C13/M10 and 13D
   D12 as recorded.

Q13 passed on the OxygenOS phone as QA-package evidence only (§ 10.1,
§ 23.6); it is not release readiness. No security or privacy defect is
open. 13H-TZ-1 (on API 24/25, writes after a live time-zone change were
dated by the old zone until the process restarted) is closed by H3
(§ 24.3).

## 22. Gate 13H verdicts and owner decisions
| Area | Verdict (corrected in F1–F5, § 23.6) |
|---|---|
| Integrated application reliability | **PASS** (suites re-run at the F1–F5 head, § 23.8, the H1–H3 head, § 24.5, and the H4/F6/F7 head, § 25.9) |
| Data integrity | **PASS**; 13H-TZ-1 closed by H3 (§ 24.3): writes follow the device's current date after a live zone change on API 24/25 |
| Accessibility | **INCONCLUSIVE** (§ 25.2): no automated or emulator finding remains open (13H-A11Y-1, -3 and -4 closed; every automated scene PASS); physical TalkBack and large text NOT RUN (deferred by the owner), so not a release PASS; live picker configuration is an OWNER ACCEPTED LIMITATION |
| Visual quality | **INCONCLUSIVE**: app screens, RCW-10 and E1-01 PASS on emulators; Option C accepted by the owner (decision 1); physical large-text and display-size visuals NOT RUN; OBS-13H-C3 |
| Physical performance | **INCONCLUSIVE**: observations on the QA package's R8 build only (cold 278 ms and hot 65 ms medians by `am start -W` after `am kill`; 0 janky frames in the SurfaceFlinger samples); M9 profile protocol NOT RUN; RR12 / U-8 partial |
| Arc Progress widget | **INCONCLUSIVE**: RO1, RO3, RO4, RO8, RO9 contrast PASS on emulators (API 24–36); the phone rows RO1 [phone] and RO9 [phone] partial; RO9 speech NOT RUN |
| Interactive Quick Hydration widget | **FAIL** on availability and recovery (axes above); integrity PASS; Q13 PASS as QA-package evidence |
| OxygenOS privacy (Q13) | **PASS, QA-package evidence only**: one OxygenOS 16 build, the QA package (`com.nextrep.nextrep.qualification`, debug-signed); Always-On Display not examined separately; not production readiness |
| Minified fault-injection qualification | **FAIL**: integrity held at every fault point, but the F3 and F5 rows each carry one recovery refusal (13H-W-1); coverage now complete on API 34 and 36; the clock-boundary cases RR1 and RR4 repeated on the fault build of the H1–H3 head: 6 of 6 PASS (§ 24.3) |
| Focus Guard and reminder reliability | **INCONCLUSIVE**: emulators PASS; on the phone one reminder delivered about 70 s after its slot, within the inexact window, and alarms restored identically after a reboot; closed 1–3 h, force-stop and battery-mode rows NOT RUN; Focus Guard on the phone NOT RUN; R-W6 owner decision |
| iOS simulator qualification | **PASS** (§ 23.8; § 24.5; § 25.9: nine smokes and the time-zone device test at the final head) |
| Security audit | **PASS** for the PR head (component and permission audit, clean-build hook audit with a positive control); "zero network on the phone" is QA-package evidence; the production signed-APK audit (Q10) is Phase 13I |
| Development merge readiness | **OWNER DECISION**: independent review and Gate 13H; never self-merged |
| Production release readiness | **NOT READY** |

**Interactive widget inclusion:** All mandatory interactive release
criteria must be satisfied. Only requirements explicitly eligible for
owner acceptance as NOT RUN may be deferred through that documented
mechanism. Remaining mandatory failures or incomplete qualification
prevent interactive production inclusion. Q13 is QA-package evidence
only. No fallback has been selected or implemented.

**Decisions requested from the owner at Gate 13H:** 13H-PICK-PORTRAIT
(§ 25.2); 13H-REM-1 (H5, deferred by the owner to Gate 13I, § 25.6);
13H-W-1 (availability, carried to Gate 13I); whether the physical rows deferred by
the owner (§ 20) may be accepted as NOT RUN where the documented
mechanism allows it (§ 2, item 5); the pending Gate 13G copy, I1–I8 and
G13G-1. R-W6 and R-W11 stay for Gate 13I. The landscape Journey Option C
was accepted by the owner in the F1–F5 authorization (§ 23.1).


## 23. Independent review corrections F1–F5 (24–25 December 2026)

### 23.1 Authorization, owner decisions and preflight
The owner authorized "Phase 13H — Independent Review Corrections F1–F5"
on this branch and PR. Owner decisions approved in it:

1. Accept the landscape Journey Option C.
2. Correct the bedtime picker overlap with shorter heading copy, keeping
   the interaction.
3. Keep the existing Quick Hydration fail-closed timeouts.
4. Defer every further physical-device check.
5. Complete the remaining authorized emulator qualification.
6. Correct the evidence classifications.
7. Keep every mandatory release gate.

These decisions authorize F1–F5 only. They are not risk acceptance, a
waiver or a release approval.

Preflight matched the brief: main `732c8fd94d76b81f1e33fc3e5c27879558e1611e`,
reviewed head `37cca20f6a40ea6be0ca538f652c542a78046d55`, reviewed CI
51602871668 (both jobs green), Flutter 3,789 (3,788 pass, 1 skipped),
dedicated 13H 196 (195 pass, 1 skip), 13G 149, JVM 300, iOS smokes 9.

Not done, as instructed: no contact with the owner's phone (no
reconnection, inspection, install or change), no physical testing of any
kind, no production signing or signing-key access, no signed upgrade, no
version bump, no publication, no Phase 13I work, no self-merge, no
upload of the evidence package. Temporary fault instrumentation stayed
in a throwaway worktree (§ 23.5.3). Synthetic data only.

### 23.2 Verdict definitions (F4)
| Verdict | Meaning here |
|---|---|
| PASS | every mandatory subcriterion of the row was run in its required environment and met |
| FAIL | at least one mandatory subcriterion was run and not met (a FAIL record is never averaged away) |
| NOT RUN | not executed; the reason is stated (not authorized, owner deferred, Phase 13I, not performed) |
| INCONCLUSIVE | executed only in part, or the oracle could not decide; the missing part is named |
| INVALID | a trial that did not test the product (harness or precondition failure); kept, explained, never counted as PASS, and a replacement is labelled as one |
| N/A | the requirement cannot apply to this architecture or build, with the reason |
| OWNER DECISION | a decision the owner has not yet given |

A row whose parts have different verdicts takes the weakest one; an
aggregate PASS never hides a FAIL, NOT RUN or INCONCLUSIVE part.


### 23.3 F1 — 13H-A11Y-1, the bedtime picker heading: PARTIALLY CLOSED
Change (`b8bf3b0`): the bedtime check-in's time picker heading is now
exactly "Last night's bedtime"
(`TimeBeforeTile.bedtimePickerQuestion`). Nothing else changed: the same
Material time picker, the same dial and keyboard modes, the same
validation, Save / Cancel, persistence and date semantics. No forced
keyboard entry, no reduced font, no text-scale clamp, no clipping or
ellipsis. Other time-before habits keep "What time was it?".

Evidence (real Roboto fonts, `test/integration/phase13h_bedtime_picker_test.dart`):

| Configuration | Question bottom vs hour top, before | After |
|---|---|---|
| 800 × 360, 1.3× (the reported case) | 100 vs 86.5: **overlaps** | 74: clear |
| 800 × 360, 1× | 88: overlaps | 68: clear |
| 568 × 320, 1× | 88 vs 78.5: overlaps | 68: clear |
| 800 × 360, 2× | 168: overlaps | **128: still overlaps** |
| portrait 360 × 800 at 1× and 2× | clear | clear |

- The failing test ran before the fix (`f1/before_unskipped_test.log`).
  The old skip was removed: the finding test now runs and passes for
  every configuration except the 2× landscape dial, which stays a
  skipped residual test.
- Mutation: putting the old question back fails 8 tests
  (`f1/mutation_old_heading.log`).
- Interaction tests pass: Cancel and Esc, keyboard entry 22:40,
  semantics, dial OK, and 14:00 refused as a bedtime.
- Before/after renders are in `f1/renders/`.
- **Remaining defects, reported and not worked around (the brief's stop
  condition):**
  - At 800 × 360 with 2× text the heading still runs under the hour and
    minute in dial mode.
  - **13H-A11Y-3** (pre-existing, separate): at 568 × 320 the keyboard
    toggle, Cancel and OK are clipped off the bottom of the dialog. Its
    finding test is skipped, not removed.
  - Both need an owner decision. No other copy or interaction was chosen.
- Suites: dedicated 13H 227 (225 pass, 2 skipped: the 2× landscape
  residual and 13H-A11Y-3); format and analyze clean. The old skipped
  13H-A11Y-1 test in `phase13h_layout_test.dart` was moved, not removed:
  its assertion now runs in the picker file with the real Roboto font, for
  every layout and text scale (a loaded font would change every later test
  in the layout file).

### 23.4 F2 — 13H-W-1, cold-command availability: integrity PASS, availability FAIL (not requalified)
Nothing in the command path changed. The engine readiness timeout (3 s),
host response timeout (6 s), 10 s broadcast budget, marker ordering,
BEGIN boundary, token validation, canonical path, quarantine, replay
protection, stale validation and worker guards are all as before. No
retry was added.

The trials followed a plan fixed before the first one ran
(`f3/PLAN.md`), on the R8 build `r8_b8bf3b0.apk`. Every trial is kept:

| Set | Environment and load | Trials | Outcome |
|---|---|---|---|
| N36 | API 36 alone, dead process, load 2.9–5.8 | 30 | 30 committed once |
| N34 | API 34 alone, dead process, load 2.5–7.6 | 30 | 30 committed once |
| E36 | API 36, second AVD and 8 host CPU burners, load 10–32 | 15 | 15 committed once |
| E34 | API 34, the same elevated load | 15 | 15 committed once |
| C36 | API 36, cached process | 10 | 10 committed once |
| S36 | API 36, consumed and superseded tokens (5 each) | 10 | 10 refused, nothing written |

For every valid trial the process was dead before the tap (except C36),
ActivityManager started it for the broadcast, the token was current, and
there was no ANR or crash.

- **Integrity: PASS.** Never more than one glass per valid command;
  stale commands wrote nothing.
- **Availability: FAIL, not requalified.**
  - 0 refusals in 100 valid commands up to host load 32.
  - The seven historical refusals stay recorded: 2 in the widget matrix
    at load 55–99 and 5 in the fault runs at load 20–90.
  - This plan didn't reach those loads, so it can't show that refusals
    don't happen there.
  - RR16 stays FAIL.
- The residual risk (a valid cold "+1" refused, visibly and with nothing
  written, when the device is heavily loaded) is carried to Gate 13I.


### 23.5 F3 — the remaining emulator qualification
#### 23.5.1 Categories
Every row that wasn't PASS at `37cca20` was put in one category before
any trial ran (`f3/PLAN.md`):

| Category | Meaning | Rows |
|---|---|---|
| A | executable now on disposable emulators, automated tests or the iOS simulator | the rows listed in the brief's § 7 and § 8 (run, below) |
| B | physical, deferred by the owner (decision 4) | every `[phone]` / `[device]` row, TalkBack U-2, RC-31, RC-36, RC-37, 13A-01, 13A-03, 13E3-01 and the physical audio rows |
| C | Phase 13I (signed candidate, version bump, publication) | the 20 13I rows, Q10/Q11/RR11/W54 and the signed rows |
| D | owner decisions | Gate 13G copy, I1–I8, G13G-1, C13, D12, M10, E11, J6/J7, R-W6, R-W11, 13H-A11Y-1's remainder, 13H-A11Y-3, 13H-W-1 |
| E | blocked | 13H-13D-01 (nine AVD system images not installed, non-blocking), U-5 and E3-02 / E3-04 (optional) |

#### 23.5.2 Results on the R8 build
Build `r8_b8bf3b0.apk`: R8, debug-signed `5317210b…`, SHA-256 `142348f9…f6ad661`,
version 1.3.0 (4), package `com.nextrep.nextrep`. It ran on disposable
AVDs: API 36 and API 34 with the Pixel Launcher, API 31 with the Pixel Launcher, and API 24 and API 26 with the image launcher (Launcher3, driven by `sendevent`).
Synthetic data only. The full log is `f3/RESULTS_LOG.md`, with one record
per step in `f3/api3x/records.jsonl` and screenshots in `f3/shots/`.

| Row(s) | Result | Where |
|---|---|---|
| RC-23 full minified smoke (non-signing items) | **PASS**, run in parts: install, setup ordering, saved setup across process death, Confirm & Start, Minimum / Perfect Day, Weekly Focus, Weekly Review, Calendar, Journey, Journal, Insights, pause / cancel pause / resume, Restart, ended history, typed DELETE, Sound & Feedback, reminders, Hydration Coach, Focus Guard, Data & Backup, widgets, update check | API 36, API 34 |
| RC-25 playback events / RC-26 update-check request | **PASS** (SoundPool `event:started` at completions and the preview, none at Undo; one request on the manual check, 0 B otherwise) | API 36 |
| A8 / T12 snapshot content; AWS-02 renamed and custom "Water"; W5 invalid identity; W10 | **PASS** | API 36 |
| AWS-01 launcher lifecycle states | **PASS** (not started, active, Minimum Day, pause scheduled, paused, cancel pause, resume, Water off, setup saved, Seasonal before participation, completed, after Cancel Setup); "ended" as a home state **N/A**: no path leaves an ended Arc with nothing open | API 36, API 34 |
| RO1 placement, resize, instances, removal, reboot | **PASS**; reboot on API 24, 26, 31, 34 and 36 re-rendered every instance without opening NextRep and re-armed the midnight alarm; the next real tap committed once (24, 26, 31, 34) | API 24–36 |
| 13H-E1-01 API 24 / 26 launcher screenshots | **PASS** (default 2 × 1, then Arc 4 × 1 and Water 4 × 2; real tap one glass) | API 24, 26 |
| 13H-RCW-10 widget matrix | **PASS**: both widgets, 4 cells × text 1.0 / 1.3 / 2.0 plus display size Larger; "+1" 76–121 × 48 dp, withheld only at 2.0 in 2 × 1 | API 34 |
| RO3 / T9 / RR5 / RR6 / RR7 snapshot tampering | **PASS** (malformed, oversized, future, mixed, past, null stamp, missing; positive control) | API 36 |
| RO4 / Q9 restore (formats 1–5), Restart, deletion, Cancel Setup with widgets placed | **PASS**: every held token wrote nothing; the new render's "+1" one glass | API 36, API 34 |
| RO8 / A17 natural midnight, app closed | **PASS** (dead and cached process; no "+1" while the snapshot was yesterday's) | API 36 |
| RO9 contrast and target size on the launcher | **PASS** on the emulator (lowest 8.15:1; "+1" ≥ 48 dp) | API 34, 36 |
| Q4, Q5, Q7, Q12, Q15 (reachable part) | **PASS** | API 36 |
| Q6 Today interleaving incl. the W41 delayed builder | **PASS** (W41 on the fault build, below) | API 36 |
| RR10 removal race | **PASS**: 0 / 100 ms refused before the marker with the token kept; 250–2000 ms completed once; never two glasses | API 34, 36 |
| A7 device transfer | **PASS** | API 34, 36 |
| A16 / RR15 / RR2 / RR3 on API 24 | **PASS** | API 24 |
| 13H-UI-01, UI-03, UI-04 | **PASS** (new day-detail guideline scene; app bar classified; Weekly Review captures) | tests, API 36 |
| 13H-UI-05 accepted limitations | **PASS**: all eight unchanged in code and still disclosed (`f3/ui05_limitations.md`) | source and docs |
| 13H-13A-02 stock-Pixel OEM rows (closed 65 min, battery modes, reboot, force-stop) | **PASS** (observations): with Optimized or Unrestricted battery the daily reminder came within its inexact window (+1 to +5 min) and Focus Guard within ~16 min of the budget; with Restricted nothing ran while NextRep was closed (on API 36 the missed reminder appeared at the next boot, ~33 min late); reboot restored alarms without a launch; force-stop cleared them until the next launch. 1-hour windows only; emulators, not Pixels | API 34, 36 |
| **13H-TZ-1 (new finding)** | **FAIL**: on API 24 a live NextRep process keeps the time zone it started with until it restarts (Today and the published snapshot stayed on the old date); API 26 follows at once. Cold widget paths unaffected. API 25 not run; no fix authorized: owner decision | API 24, 26 |

Observations (recorded, not changed in F1–F5):

| ID | Observation | Severity |
|---|---|---|
| OBS-13H-C1 | Edit habits left open across a day change keeps yesterday's labels until reopened; seen only after `cmd alarm set-time` jumps | low, possibly a clock-jump artefact |
| OBS-13H-C2 | taps ≤ 100 ms apart open NextRep after the first glass: the second tap lands on the widget body while the in-flight render hides "+1" | low, UX |
| OBS-13H-C3 | at 2× text in the 2 × 2 cell the Arc widget's last line sits on the decorative ridge; legible, not clipped | low, visual |

#### 23.5.3 Minified fault injection
Fault build `fault_b8bf3b0.apk` (SHA-256 `88af7aaf…52f186`): `b8bf3b0` with
the 13H fault patch (`fault13h-732c8fd.patch`, applied cleanly) and one
temporary hook, PB, which holds a launch publication right after its
snapshot build (for W41's delayed builder). It was built in a throwaway
worktree; the full diff is `f3/faults/fault13h-b8bf3b0-pb.patch` (SHA-256
`c14538e9…9d07e`). Nothing from it is committed. Each trial follows the
13H method (§ 11) with the same recorded fields: fault, environment,
build SHA, precondition, trigger, expected outcome, database effect,
marker and token, view, recovery and verdict.

| Case | API 34 | API 36 (F1–F5) |
|---|---|---|
| F2 reconcile throws | PASS 3 (101–103); INVALID 3 (reminders off on the AVD) | 13H run PASS 3 |
| F5 lost / late reply | PASS 3 / 3 | PASS 1 / 1 |
| X1 hold at K2 / K4 / K6 | PASS 3 / 3 / 3 | 13H run |
| X2 Restart during a held command | X after C 2, "Couldn't restart. Nothing was changed." 4; INVALID 3 (hold ended before the press) | X after C 2; INVALID 4 (Seasonal labels unknown to the harness) |
| X3 superseded token, marker present | PASS 3 | 13H run |
| W55 engine stall / main-thread stall; W55-R first cold tap after an update | PASS 3 / 3; PASS 3 | 13H run |
| W56 guard then kill / then wait | PASS 3 / 3 ("wait" judged by the total only) | 13H run |
| K5 | PASS 3 | 13H run |
| RR1 K4 kill then midnight, no launch | — | PASS 3; INVALID 1 (HOME pressed) |
| RR4 K2 latch before BEGIN across midnight | — | PASS 3 |
| W41 delayed builder (PB) with Today and the widget | — | snapshot-file oracle PASS 3 (104–106); INVALID 3 (sampler ended early); render-order 1–3 INCONCLUSIVE |

Totals of the F1–F5 fault records: 80 (API 34 51, API 36 29): PASS 58,
INVALID 16, INCONCLUSIVE 3, R-W6 observations 3, FAIL 0. Five judge
corrections (X1 K2 ×2, W55 main-thread ×3) and the X2 trial 2 and 3
corrections each cite their values.

INVALID trials are kept with their reason, and each replacement is
labelled (101+). A judge correction is a separate record citing the
values that prove it (`verdict-corrections.jsonl`); the original verdict
stays in the record.

- The W57 event-order check over every new record found 0 issues.
- No environmental cold-start refusal occurred in these runs.
- Clean-build hook audit, with a positive control:

  - Searched for `fault13e3`, `NextRepFault`, `injected F1` and `mainstall`.
  - The clean `r8_b8bf3b0.apk` has 0 hits in its manifest, both dex
    files and all three `libapp.so`.
  - The fault APK, as the positive control, hits in `classes.dex` (each
    string once) and in every `libapp.so` (`fault13e3` 4, `NextRepFault` 1).
  - `git grep` on the committed tree finds no code hit
    (`f3/hook-audit/audit.txt`).

#### 23.5.4 R-W6 and R-W11
R-W6 bounded observation, on the fault build (API 36). The 60-minute
duration was fixed in advance, with no launch, tap, clock change or other
trigger:

- After the K7 kill, NextRep's real reminder alarms stayed **0 in all 13
  samples** (device clock +3602 s), while the plugin's pending list kept 27.
- No NextRep process started and **nothing recovered on its own**.
- About 45 minutes after the window the alarms were still 0 (observed
  outside the window).
- The next launch restored 26 alarms (= 26 pending) in 6.9 s.
- Trial 1 is INVALID: the host slept, so only about 11 device-minutes
  passed. A device-elapsed guard now enforces the window.
- The first post-window launch record is INVALID: the screen was asleep.
- Sixty minutes doesn't bound the gap. Whether to accept R-W6 stays an
  owner decision for Gate 13I.

R-W11 is preserved as documented. A force-stopped current render's "+1"
is delivered and counts once on API 24, 26, 31 and 34; API 36 cancels it.
On the phone, a force-stop committed 0. Both risks stay for Gate 13I and
no approval is implied.


### 23.6 F4 — corrected verdicts
**Quick Hydration widget, reported on separate axes** (no single verdict
hides another):

| Axis | Verdict | Basis |
|---|---|---|
| Integrity (no write without a valid command, never more than one glass, no write outside the canonical path) | **PASS** | every valid fault, RR, Q and F2 trial on API 24–36 (13H run 121 fault records; F1–F5 fault build 80 records, 58 PASS and 0 FAIL; RR10 13; F2 110 trials): no double count, nothing written by a stale, forged or refused command; 8 of 8 valid taps on the phone (QA package) |
| Availability (a valid cold "+1" commits) | **FAIL** | 7 refusals at host load 20–99 (13H-W-1) stand; F2 committed 100 of 100 valid commands up to load 32, below those loads (§ 23.4) |
| Recovery (marker cleared with a token rotation; the next valid tap commits once) | **FAIL** | the marker cleared and the token rotated in every valid trial (RR1 / RR4 across midnight, restore, Restart included), but in two 13H-run records the next valid tap was refused with nothing written (F3 API 34 trial 1, F5 lost reply API 36 trial 3: two of the seven availability refusals). Reminders recover only on the next reconcile, which has no bound without a trigger (R-W6, § 23.5.4) |
| Protocol coverage (fault points K1–K7, F1–F5, X1–X3, W55–W57, W59, PB; RR1–RR16) | **PASS** for the specified fault points: every point in the brief's § 8 list (F2, F5 lost / late, X1–X3, W55, W56, the inconclusive X2, and the API 34 combinations of the 13H subset) now has valid minified trials on API 34 as well as API 36; the other § 11 points (K1–K7, W57, W59) ran on API 36 in the 13H run; RR1 / RR4 / W41 on API 36. The F3 and F5 rows themselves are FAIL on recovery | § 23.5.3 |
| Environment coverage | **INCONCLUSIVE** | emulators API 24, 26, 31, 34, 36 (Pixel Launcher on 34 / 36, the image launcher on 24 / 26); one OxygenOS phone with the QA package; physical TalkBack, large text, resize, Focus Guard and battery modes deferred by the owner |
| Evidence completeness | **INCONCLUSIVE** | owner-deferred physical rows; Phase 13I signed-candidate rows NOT RUN |

**Gate 13H areas, corrected** (the § 22 table as it now reads):

| Area | At `37cca20` | Now |
|---|---|---|
| Integrated application reliability | PASS | **PASS** (suites re-run at the F1–F5 head, § 23.8) |
| Data integrity | PASS | **PASS**; 13H-TZ-1 (an in-app log dated by the old zone on API 24 after a zone change, until the process restarts) is recorded as a separate finding |
| Accessibility | PASS (automated); physical INCONCLUSIVE | **FAIL**: 13H-A11Y-1 only partly corrected (800 × 360 at 2× still overlaps) and 13H-A11Y-3 open; every other automated scene PASS; physical TalkBack and large text NOT RUN (deferred by the owner) |
| Visual quality | PASS for app screens; widget matrix NOT RUN | **INCONCLUSIVE**: app screens, RCW-10 and E1-01 PASS on emulators; Option C accepted by the owner (decision 1); physical large-text and display-size visuals NOT RUN; OBS-13H-C3 |
| Physical performance | INCONCLUSIVE | **INCONCLUSIVE**: observations on the QA package's R8 build only (cold 278 ms and hot 65 ms medians by `am start -W` after `am kill`; 0 janky frames in the SurfaceFlinger samples); M9 profile protocol NOT RUN; RR12 / U-8 partial |
| Arc Progress widget | INCONCLUSIVE | **INCONCLUSIVE**: RO1, RO3, RO4, RO8, RO9 contrast PASS on emulators (API 24–36); the phone rows RO1 [phone] and RO9 [phone] partial; RO9 speech NOT RUN |
| Interactive Quick Hydration widget | INCONCLUSIVE | **FAIL** on availability and recovery (axes above); integrity PASS; Q13 PASS as QA-package evidence |
| OxygenOS privacy (Q13) | PASS | **PASS, QA-package evidence only**: one OxygenOS 16 build, the QA package (`com.nextrep.nextrep.qualification`, debug-signed); Always-On Display not examined separately; not production readiness |
| Minified fault-injection qualification | PASS | **FAIL**: integrity held at every fault point, but the F3 and F5 rows each carry one recovery refusal (13H-W-1); coverage now complete on API 34 and 36 |
| Focus Guard and reminder reliability | PASS ("delivered on time") | **INCONCLUSIVE**: emulators PASS; on the phone one reminder delivered about 70 s after its slot, within the inexact window, and alarms restored identically after a reboot; closed 1–3 h, force-stop and battery-mode rows NOT RUN; Focus Guard on the phone NOT RUN; R-W6 owner decision |
| iOS simulator qualification | PASS | **PASS** (§ 23.8) |
| Security audit | PASS | **PASS** for the PR head (component and permission audit, clean-build hook audit with a positive control); "zero network on the phone" is QA-package evidence; the production signed-APK audit (Q10) is Phase 13I |
| Development merge readiness | Recommended | **OWNER DECISION**: independent review and Gate 13H; never self-merged |
| Production release readiness | NOT READY | **NOT READY** |

**"Delivered on time" corrected.** On the phone the 19:20 daily reminder
was delivered at about 19:21:10, about 70 s after its slot. That is
inside the alarm's inexact window (`window=+3m7s`, so by 19:23:07;
`device/qa_alarms_1916.txt`). It wasn't on time: it was late by about
70 s, within the platform's tolerance for an inexact alarm. § 10.1,
§ 22 and the 13H-13A-01 row now say this.

**Physical QA artifact identity**, reconciled from the existing evidence
only (the stored APK, `device/RESULTS.md` and
`device/PHYSICAL_DEVICE_PLAN.md`; nothing new was built or installed):

| Property | Value |
|---|---|
| File | `device/builds/qa_r8_ad3a008.apk` |
| SHA-256 | `5fa774fce95fc717d0fa27fdf5bc0455279d5a71a585ae249ba60073ba1f932e` |
| Build mode | release, R8 minified (classes renamed: `StrictJson`, `SerialRenderer`, `AtomicSnapshotStore`, `WidgetCommandCoordinator` absent from the dex by name; the manifest-referenced receiver and providers keep theirs) |
| Signing | debug key, `CN=Android Debug`, certificate SHA-256 `5317210b…167d`; not the production certificate |
| Application ID | `com.nextrep.nextrep.qualification` (label "NextRep QA"); version 1.3.0 (4), compile SDK 36 |
| Source | PR head `ad3a008` plus a 4-line uncommitted patch (`applicationIdSuffix ".qualification"` and the "NextRep QA" app and widget labels), in a throwaway worktree since removed |
| Permissions | the production 7, with the dynamic-receiver permission renamed for the suffix |

The phone's startup and frame numbers come from this R8 build, not from
a profile build: M9 [phone] stays NOT RUN.

### 23.7 F5 — interactive inclusion wording
Every status statement now reads:

> All mandatory interactive release criteria must be satisfied. Only
> requirements explicitly eligible for owner acceptance as NOT RUN may
> be deferred through that documented mechanism. Remaining mandatory
> failures or incomplete qualification prevent interactive production
> inclusion.

It replaces the earlier "include … if the owner accepts 13H-W-1"
recommendation in § 22, PROJECT_STATE, ANDROID_WIDGET_SPEC, V1_4_ROADMAP
and the PR description.

- Q13 is QA-package evidence only, not readiness.
- No fallback ("Open Water") has been selected or implemented.
- Today the criterion isn't met: RR16 (availability) is FAIL, and rows
  remain INCONCLUSIVE or NOT RUN (§ 23.8).

### 23.8 Matrix reconciliation, evidence and qualification
The F4 matrix is reconciled by a script, not by hand
(`matrix/reconcile.py`, with the rows in `matrix/changes_spec.py`). Fault
rows are counted from the raw records with the corrections applied. Each
changed row lists its previous verdict, new verdict, source,
environment, build, evidence, reason, limitation and blocking class
(`matrix/changes.md`, `changes.tsv`).

Before (reviewed head `37cca20`, 252 rows):

| Verdict | all | BLOCKING (release) | BLOCKING (interactive logging) | BLOCKING (13I) | OWNER DECISION | NON-BLOCKING |
|---|---|---|---|---|---|---|
| PASS | 122 | 43 | 49 | 2 | 5 | 23 |
| FAIL | 1 | 0 | 1 | 0 | 0 | 0 |
| NOT RUN | 79 | 10 | 10 | 20 | 7 | 32 |
| INCONCLUSIVE | 30 | 9 | 5 | 0 | 6 | 10 |
| INVALID | 0 | 0 | 0 | 0 | 0 | 0 |
| N/A | 3 | 0 | 0 | 0 | 0 | 3 |
| OWNER DECISION | 17 | 1 | 0 | 0 | 11 | 5 |
| **total** | **252** | **63** | **65** | **22** | **29** | **73** |

After F1–F5 (254 rows: two new findings, 13H-A11Y-3 and 13H-TZ-1):

| Verdict | all | BLOCKING (release) | BLOCKING (interactive logging) | BLOCKING (13I) | OWNER DECISION | NON-BLOCKING |
|---|---|---|---|---|---|---|
| PASS | 157 | 58 | 62 | 2 | 6 | 29 |
| FAIL | 6 | 1 | 3 | 0 | 2 | 0 |
| NOT RUN | 57 | 2 | 0 | 20 | 7 | 28 |
| INCONCLUSIVE | 16 | 2 | 0 | 0 | 6 | 8 |
| INVALID | 0 | 0 | 0 | 0 | 0 | 0 |
| N/A | 3 | 0 | 0 | 0 | 0 | 3 |
| OWNER DECISION | 15 | 0 | 0 | 0 | 10 | 5 |
| **total** | **254** | **63** | **65** | **22** | **31** | **73** |

70 rows changed; the transitions are in `matrix/counts.md` and every row is in `matrix/changes.md`. 13H-RC-42 stays NOT RUN in this matrix only because exact-head CI runs on the commit that carries it; the run is recorded in the PR description.

Remaining, outside Phase 13I:

- **FAIL:** 13H-RM-03 (13H-A11Y-1 remainder) and 13H-A11Y-3; RR16, F3 and
  F5 (13H-W-1 availability and recovery); 13H-TZ-1.
- **Release-blocking INCONCLUSIVE or NOT RUN:** RC-31, RC-36 and RC-37
  (physical, deferred by the owner).
- **Owner-decision INCONCLUSIVE:** the phone rows RO1, RO8, RO9, RR12,
  RR13 and Q15.
- **Owner decisions:** R-W6, R-W11, Gate 13G § 6 copy, G13G-1, I1–I8, C13,
  D12, M10, E11, RC-43 (Gate 13H), and the non-blocking ones listed in
  `matrix/counts.md`.

Phase 13I keeps its 20 NOT RUN rows.

**Evidence package:** `~/nextrep-qualification/13h/corrections-f1-f5/`,
with an HTML index (`index.html`) and a sanitized ZIP. It contains no APK,
keystore, serial, user name, host name or private database, and was not
uploaded.

**Invariants (unchanged):**

- 1.3.0+4, `com.nextrep.nextrep`, schema v8, backup writer 5 / readers 1–5.
- 32 achievements, 92 days, 13 weeks.
- 22 components, 4 exported (MainActivity, SystemJobService,
  DiagnosticsReceiver, ProfileInstallReceiver).
- The same 7 permissions.

Nothing new was added: no dependency, permission, exported component,
service, exact alarm, battery exemption, polling, telemetry, endpoint,
persistent state or migration.

**Final qualification** (working tree = `b8bf3b0` plus the docs, test and
CI changes, then committed; `suites/` in the evidence):

| Suite | Reviewed head `37cca20` | F1–F5 head | Change |
|---|---|---|---|
| Flutter (`flutter test`) | 3,789 (3,788 pass, 1 skipped) | **3,827** (3,825 pass, 0 failed, 2 skipped) | +32 bedtime picker file, +7 day-detail guideline scenes, −1 A11Y-1 finding test moved into the picker file |
| Dedicated Phase 13H (CI step) | 196 (195 pass, 1 skipped) | **227** (225 pass, 2 skipped) | the picker file added to the step |
| Dedicated Phase 13G | 149 | **149** | none |
| JVM (`:app:testDebugUnitTest`) | 300 | **300** | none |
| iOS simulator smokes | 9 | **9 PASS** | none |

Every other CI suite step passes with its 13H count (migration 97, backup
157, lifecycle 72, Weekly Review 169, Calendar 103 (+7), 12D 166, 12E2
146, 12F 220, 12G 127, 12H 125, Focus Guard 104, manual update check 198,
release qualification 71, design system 249, 13D 323, 13E2 79, 13E3 90,
13F 103). The two skips are the 2× landscape residual and 13H-A11Y-3.
No test was removed or weakened.

- `dart format` clean; `flutter analyze` reports no issues.
- Builds: debug APK, minified release APK (debug-signed, SHA-256
  identical to `r8_b8bf3b0.apk`), `flutter build ios --simulator` and
  `--release --no-codesign`.
- Component audit of the release APK: 22 / 4 / 7, version 1.3.0 (4).

**Exact-head CI:** runs on the commit that carries this section, both jobs; the run id and result are in the PR
description (recording them here would change the head).

**Backups made by v1.4.0 can't be restored into v1.3.0. Keep a backup
made before updating if you might go back.**

**Closure:**

| Item | Status |
|---|---|
| F1 13H-A11Y-1 | **PARTIALLY CLOSED**: corrected for every required configuration but 800 × 360 at 2×; 13H-A11Y-3 recorded |
| F2 13H-W-1 | **PARTIALLY CLOSED**: integrity PASS; availability FAIL, not requalified; residual risk carried to Gate 13I |
| F3 emulator qualification | **CLOSED**: every category A row run; the remaining rows are categories B–E |
| F4 verdict corrections | **CLOSED** |
| F5 inclusion wording | **CLOSED** |

## 24. Final targeted corrections H1–H3 (27 December 2026)

### 24.1 Authorization and preflight
The owner authorized "Phase 13H — Final Targeted Corrections H1–H3" on
this branch and PR:

- **H1** (13H-A11Y-1 residual) and **H2** (13H-A11Y-3): an adaptive
  bedtime picker, keeping Material's dial where it fits and a compact
  numeric picker where it doesn't.
- **H3** (13H-TZ-1): the smallest safe correction for a live Android
  process that keeps its start-up time zone.
- Keep landscape Journey Option C, the Quick Hydration fail-closed
  timeouts and every mandatory release gate.
- Defer all physical testing. Carry R-W6 and R-W11 to Gate 13I.

This authorizes H1–H3 only. It is not risk acceptance, a waiver or a
release approval. The owner did not decide, and nothing here assumes,
the pending Gate 13G copy, I1–I8, G13G-1, R-W6, R-W11, physical-check or
mandatory interactive release waivers, or a production release.

Preflight matched the brief:

- main `732c8fd94d76b81f1e33fc3e5c27879558e1611e`, head
  `37f72eedeea83ec2ebb65a7af38dd56bce04f580`;
- Flutter 3,827 (3,825 pass, 2 skipped); dedicated 13H 227 (225 pass,
  2 skipped); 13G 149; JVM 300; iOS smokes 9;
- matrix 254 rows (PASS 157, FAIL 6, NOT RUN 57, INCONCLUSIVE 16, OWNER
  DECISION 15, N/A 3).

Not done, as instructed: no physical device used or contacted, no
production signing or signing-key access, no signed upgrade, no version
bump, no publication, no Phase 13I work, no widget timeout change, no
Open Water fallback, no self-merge, no upload. Temporary probes and
harnesses ran only in disposable apps, emulators and throwaway test
files; none is committed. Synthetic data only.

### 24.2 H1 and H2 — the adaptive bedtime picker: CLOSED
**Defects.**

- **H1:** at 800 × 360 with 2× text, the heading "Last night's bedtime"
  wrapped under the hour and minute of Material's landscape dial.
- **H2:** at 568 × 320, Material's picker was taller than the window, so
  its keyboard toggle, Cancel and OK could not be tapped.

Both finding tests failed at `37f72ee`
(`h12/before_unskipped_findings.log`).

**Root cause.** Material 3's landscape dial gives its header
`min(height − 96, 342 × min(text scale, 1.1)) − 48` points. The controls
and the heading need more than that at large text or in a short window.
Material's input mode needs a dialog at least 216 points high, and below
that it fails to lay out.

**Implementation** (`7971c12`,
`lib/features/today/widgets/clock_time_picker.dart`):
`showClockTimePicker` decides when it opens.

- **Material's dial** (with its own keyboard mode), wherever its header
  holds the time controls plus the heading measured at the user's text
  size and weight, in the current window and in the window after a
  rotation. System bars, cut-outs and an open keyboard are subtracted.
- **A compact picker** everywhere else:
  - the heading (a semantic header);
  - two-digit Hour and Minute fields;
  - AM/PM where the locale uses a 12-hour clock;
  - an inline error ("Enter a valid time");
  - Cancel and OK.

  The layout is measured at the user's text size and weight, side by side
  where it fits and stacked otherwise, and nothing is cut short. With the
  keyboard up, the content scrolls inside the space above the keyboard,
  and the focused field and both actions stay reachable.

The picker returns the same `TimeOfDay` to the unchanged save path. Copy,
validation, persistence and date semantics are as before. Other
time-before habits keep "What time was it?".

**Alternatives considered.**

| Alternative | Why not |
|---|---|
| Shorter copy | Already tried in F1; it doesn't fit at 2× |
| Forcing keyboard entry | Material's input mode breaks below 216 points high |
| Clamping text size | Defeats the user's setting |
| Clipping or scrolling Material's dialog | Its actions would stay out of reach |
| Always the compact picker | Loses the owner-approved dial where it fits |

**Decisions not prescribed by the owner** (recorded):

- the mode is chosen when the picker opens and does not switch while it
  is open (rotation is checked in advance);
- the compact picker scrolls with the keyboard up rather than resizing
  its fields;
- a 4-point safety margin in the dial check;
- error copy taken from Material's localizations.

**Regression coverage.**

- `test/integration/phase13h_bedtime_picker_test.dart` has 110 tests,
  all passing, none skipped. Both former finding tests run and pass.
- Every 13H layout plus split-screen halves, at 1×, 1.3×, 1.5×, 2×, bold,
  harness high contrast and reduced motion: the expected mode opens, the
  heading clears the controls, every action is reachable, and nothing is
  cut short.
- The keyboard-up checks: the whole compact field, or the dial's caret,
  stays visible above the keyboard, and Cancel and OK stay reachable.
- Also covered:
  - validation: an empty hour or minute, 0 and 13 in 12-hour time,
    minute 60, and letters, each refused in place with nothing written;
  - AM/PM conversion, and the 24-hour layout (hours 0–23);
  - OK and Done; Cancel, Esc and system Back;
  - rotation and lifecycle with the draft kept and nothing written;
  - screen-reader order and header semantics;
  - writes counted on the real Drift database (Cancel writes nothing;
    OK writes once).
- `phase13h_layout_test.dart`: 156 pass.

**Mutations.** All 15 were killed (`h12/mutations/`), including:

- forced dial at 2× and at 568 × 320;
- the old heading;
- always dial, or always compact;
- no heading term, no height check, no rotation check;
- keyboard ignored, or keyboard room removed;
- actions always pinned;
- heading not a header;
- PM not converted;
- OK returning the initial time;
- the viewport behind the keyboard.

**Runtime evidence.**

- Real-font renders before and after (`h12/renders/`). The keyboard is a
  labelled simulated area in those.
- The final R8 build on an emulator with the real soft keyboard
  (`h12/emulator/`): on API 24 and API 36, the compact picker opens at 2× landscape and at
  568 × 320 dp. With the soft keyboard up, the focused field stays above it,
  and a typed time is saved as one row. On API 36, a drag inside the picker
  with the keyboard up brings Cancel and OK into view, and Cancel closes it
  with nothing written. On API 24 that drag could not be driven: `adb input`
  injects tool type UNKNOWN there, which Flutter treats as a non-touch pointer
  and closes the keyboard; the actions were then reachable. Three harness runs
  that failed are kept and labelled.

**Security.** No change: the picker's input goes through the existing
perform path. No new storage, permission or dependency.

**Limitations.**

- The mode is chosen when the picker opens: a text-size, bold or window
  change while the dial is open is not re-evaluated.
- Physical TalkBack and large text remain NOT RUN (owner deferral).

**New finding 13H-A11Y-4** (pre-existing, outside H1–H2): Material's
picker on four other screens has the same defect at 568 × 320 (every text
size). OK, Cancel and the keyboard toggle draw on screen but don't accept
taps. The screens are habit edit, habit setup, reminder settings and
active hours. 640 × 360 and 800 × 360 pass. The bedtime heading run as a
control reproduces 13H-A11Y-3 (`h12/other_pickers/`). Applying the
adaptive picker there needs owner authorization.

### 24.3 H3 — 13H-TZ-1, the live-process time zone: CLOSED
**Defect.** On API 24, after a time-zone change made while NextRep was
running, Today kept the previous date until the process restarted.

**Root cause** (`h3/inventory.md`):

- Dart's local time asks the C library for the zone on every call
  (`DateTime_timeZoneOffsetInSeconds` → `localtime_r`).
- On Android 7.0/7.1 (API 24/25), bionic's `localtime_r` loads the zone
  once per process. `tzset()` re-reads it. API 26+ re-read it
  themselves.
- Java's `TimeZone` was always current.

A disposable probe app showed this:

| | Plain Dart reads after a live change | After one `tzset()` | Java |
|---|---|---|---|
| API 24 | 1/7 correct (the one match is Colombo → Kolkata, both +05:30) | 7/7 | 23/23 |
| API 25 | 1/7 | 7/7 | 23/23 |
| API 26, 34, 36 | 7/7 | 7/7 | 23/23 |

The process id was the same throughout. Host libcs (macOS, glibc 2.41)
re-read `TZ` themselves, so host tests cannot show the defect.

**Actual pre-fix impact** (pre-fix R8 build, synthetic data, API 24 and
25):

- Today kept the old date across foreground, resume and a cached
  process.
- Every Water tap, a fresh widget token and a widget command queued
  across the change were written to the old zone's date. On API 24, six
  writes were dated 28 Dec while the device was on 27 Dec, and they
  stayed there after a restart.
- A held token from the stale snapshot was accepted onto the old date.
- Near midnight, writes landed on the previous day.
- Across the week boundary, a write landed on 1 Jan (Week 2) while the
  device was on 31 Dec (Week 1).
- The daily 20:00 reminder was re-planned for 04:30 local.

There were no duplicate writes, XP or achievements, and existing records
were never moved. A restart, cold start or reboot was always correct.

**Implementation** (`1cbf356`): `SystemClock.now()` calls POSIX `tzset()`
before `DateTime.now()`. `LocalTimeZone` looks `tzset` up once through
`DynamicLibrary.process()`. If it can't be found, the clock behaves
exactly as before (`ArgumentError` and `UnsupportedError` only; other
errors are rethrown).

- Every Dart reading goes through this one clock, including the headless
  widget engine, Weekly Focus's in-transaction read, reminders, the
  day-change timer and the Focus Guard day window.
- There is still one clock: no hard-coded offset, UTC fallback, second
  clock, stored state, polling, service, restart, dependency, permission,
  component, schema or protocol change.
- The transaction-time guards are unchanged. A stale shown date is still
  refused inside the transaction (`staleDay`, `weekChanged`).

**Alternatives considered.**

| Alternative | Why not |
|---|---|
| A Java-side clock over a platform channel | Asynchronous; would change every synchronous clock caller and the headless engine |
| Restarting the process on `TIMEZONE_CHANGED` | Forced restart (forbidden) and new broadcast handling |
| Caching the offset ourselves | A second clock, with DST errors |
| A UTC fallback | Wrong local dates |
| Polling | Forbidden |

`tzset()` fixes the cause at the boundary Dart already uses, with no
change for callers.

**Decisions not prescribed by the owner** (recorded):

- The zone is refreshed on every reading. There is no zone-change
  listener, so there is no new broadcast path.
- The fix lives in `SystemClock`, the single production clock, rather
  than at each caller.
- It uses the process's own C library through `dart:ffi`, an SDK library
  and not a package.
- If `tzset` can't be found, the clock silently keeps the previous
  behaviour. A device test asserts it is found on every tested Android
  level and on iOS.
- The cost of a `tzset()` call per reading was not measured. The clock is
  read on user actions, launches, resumes and timers, not in a loop.

**Regression coverage.**

- `test/core/local_time_zone_test.dart` (8, host) pins the contract:
  lookup and its failure handling; offsets and dates across eight zones
  including +05:30 and +05:45; same-date changes; DST in New York and
  Sydney; past readings and instants unchanged.
- `integration_test/phase13h_time_zone_test.dart` (6, on a device) runs
  through the real `SystemClock`:
  - dates back and forth in one process;
  - the next local midnight;
  - real-database habit writes (a stale shown date refused; new writes
    on the new date; the earlier date untouched);
  - reminder plans at the new local time;
  - Weekly Focus `weekChanged` and the new current week.

  It passes on API 24, 25, 26, 34, 36 and the iOS simulator. Without the
  refresh, 5 of its 6 tests fail on API 24 and on API 25.
- The seven Phase 13F F1 clock tests, the Weekly Focus and widget
  security suites and every other suite pass.

**Mutations** (`h3/mutations/`):

| Mutant | Result |
|---|---|
| Refresh removed | killed on API 24/25 (5 device failures each) |
| `tzset` never found | killed (2 host, 6 device) |
| Tracking compares with `DateTime.now()` instead of the clock | killed (17 host) |
| Weekly Focus clock read moved before the transaction | killed (7 host) |
| Stale shown week allowed | killed (4 host, 1 device) |
| Refresh after the read | **equivalent** — survived |

The refresh-after-the-read mutant survives because a Dart local
`DateTime` works its fields out on first use, after the refresh. On the
iOS simulator the refresh-removed mutant passes all 6 device tests:
Apple's libc re-reads the zone, so iOS is not exposed.

**Runtime requalification** on the final R8 build `r8_1cbf356_final`
(SHA-256 `1daf207b…7391b`):

- **API 24** (the affected level), lifecycle run (`tz_app2.py`):
  - **Cached process, then resume:** Today shows the new date, the
    snapshot and the Arc widget follow, and the tap is written to the
    device's date.
  - **Same-date zone change:** the held token is accepted once and the
    duplicate refused, as the existing rules require.
  - **Rotation:** no tap landed in landscape in either build (harness
    limitation).
  - **Queued command across the change:** refused, nothing written.
  - **Dead process:** correct.
  - **Into the next date near midnight:** the stale tap is refused and
    Today refreshed; the write lands on 29 Dec.
  - **Back across the Week 1/2 boundary:** the stale tap is refused; the
    write and the "Week 1" label follow the device.
  - **Reminders:** re-planned at 20:00 local after every resume.
  - **Reboot:** correct.
  - **Throughout:** XP 0 and achievements 0, so nothing was duplicated.
- **The original reproduction** (`tz_app.py`): stale taps refused with
  "It's a new day — Today has been refreshed.", every write on the
  device's date, and nothing moved:
  - API 24 and 25: development build;
  - API 26, 34 and 36: unchanged by the fix (control);
  - API 36: final build.
- **RR2, RR3, A16 and RR15** (`a16.py`), final build:
  - API 36: 5 of 5 PASS;
  - API 24: 5 of 5 PASS.
- **The clock-boundary fault cases** (brief § 33): RR1 (K4 kill, then
  midnight with no launch) and RR4 (K2 kill, then midnight) were repeated
  on `fault_1cbf356.apk`, which is `1cbf356` plus the unchanged F1–F5
  fault patch, never committed. They ran on API 36: **6 of 6 PASS** (`h3/faults/SUMMARY.md`). In each trial:

  - the D+1 renders offered no "+1" while the marker was outstanding;
  - a resend of the held PendingIntent wrote nothing;
  - the launch recovered, and the held token was refused afterwards;
  - RR1 left exactly one glass dated D, and RR4 none;
  - nothing from the old command reached D+1;
  - a fresh D+1 "+1" committed once;
  - there was no duplicate XP or achievement.

**Clock-consumer assessment:** see `h3/inventory.md`. Native widgets,
MidnightAlarm and the Focus Guard check use Java time and were always
correct.

**Security.** One FFI lookup of a libc symbol in the app's own process.
No new permission, component, IPC, file or network use. The widget
protocol, timeouts, marker ordering, BEGIN boundary, replay protection
and quarantine are unchanged.

**Limitations.**

- No physical device was used (owner deferral). API 27–33 and 35 were
  not run (no AVDs, as before).
- The rotation case could not land a tap: the Water button was
  off-screen in landscape in the harness, in both builds. A rotation
  keeps the same process, and the zone is re-read at each clock reading
  in one process, which the device test checks. A tap after a rotation
  was not observed on the device.
- Focus Guard across a live zone change was assessed from the code, not
  run on an emulator. Its usage window (`LocalDayWindow.endingAt`) takes
  `now` from the corrected clock, and the native check uses Java's zone,
  which was always current. Its 104 host tests pass at the head. Physical
  Focus Guard stays NOT RUN (owner deferral).
- With NextRep left untouched in front after a zone change, Today shows
  the previous date until the next tap, resume or midnight. This is the
  existing design on every API level. A tap in that window is refused,
  not misdated.
- **13H-REM-1** (new, pre-existing on every API level, owner decision):
  reminders are planned as instants at launch, resume and arc changes
  (Phase 4 design). After a zone change they keep the previous zone's
  local time until the next launch or resume. This is not changed here
  and is related to R-W6's missing reconciliation trigger.

All ten § 27 closure criteria are met:

1. API 24 reproduced.
2. Root cause proven.
3. Minimal correction implemented.
4. The API 24 reproduction passes after the fix.
5. Durable writes use the correct date.
6. Transaction-time guards intact.
7. Widget integrity intact.
8. History unchanged.
9. API 26+ and iOS valid within the coverage run.
10. The new tests detect the original defect.

API 25 (§ 27) was qualified on its own emulator:

- the pre-fix reproduction with durable misdating, and the corrected run
  on the development build;
- the device test, 6 of 6 with the fix and 5 failures without it;
- the refresh-removed and `tzset`-never-found mutants, killed.

The lifecycle and widget-token runs on the final build were done on API 24,
the other affected level.

### 24.4 Unchanged
- **F2:** 100 of 100 valid commands committed once and 10 of 10 stale
  controls refused. The seven historical availability refusals stand,
  RR16 availability stays FAIL, and interactive production inclusion
  stays conditional.
- **R-W6 and R-W11:** carried to Gate 13I with their evidence.
- **Physical checks:** every unexecuted physical check stays NOT RUN or
  INCONCLUSIVE.
- **F5 wording:** All mandatory interactive release criteria must be
  satisfied. Only requirements explicitly eligible for owner acceptance
  as NOT RUN may be deferred through that documented mechanism.
  Remaining mandatory failures or incomplete qualification prevent
  interactive production inclusion.
- **Q13** remains QA-package evidence. No fallback was selected or
  implemented.

### 24.5 Requalification, matrix and qualification
**Impact-based plan:** `REQUALIFICATION_PLAN.md` in the evidence.

| Class | What it covers |
|---|---|
| A | Retained with original builds: native widget, command protocol and fault rows, backup and schema, physical evidence |
| B | H1–H2 picker, executed |
| C | H3 date, lifecycle, widgets, reminders, Weekly Focus; executed on the final R8 build |
| D | Physical, deferred |
| E | Phase 13I signing |
| F | R-W6, R-W11, RR16 availability, 13H-A11Y-4 and 13H-REM-1 (owner decisions) |

**Matrix:** reconciled by script (`matrix/reconcile.py`,
`matrix/changes_spec.py`), starting from the 254-row F1–F5 matrix. It now
has 256 rows; the two new findings, 13H-A11Y-4 and 13H-REM-1, are the
only denominator change.

Before (F1–F5 matrix, 254 rows) and after (256 rows):

| Verdict | before | after | BLOCKING (release) | BLOCKING (interactive logging) | BLOCKING (13I) | OWNER DECISION | NON-BLOCKING |
|---|---|---|---|---|---|---|---|
| PASS | 157 | **160** | 59 | 62 | 2 | 8 | 29 |
| FAIL | 6 | **4** | 0 | 3 | 0 | 1 | 0 |
| NOT RUN | 57 | 57 | 2 | 0 | 20 | 7 | 28 |
| INCONCLUSIVE | 16 | 16 | 2 | 0 | 0 | 6 | 8 |
| INVALID | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| N/A | 3 | 3 | 0 | 0 | 0 | 0 | 3 |
| OWNER DECISION | 15 | **16** | 0 | 0 | 0 | 11 | 5 |
| **total** | **254** | **256** | **63** | **65** | **22** | **33** | **73** |

21 rows changed:

- **FAIL → PASS:** 13H-RM-03 (13H-A11Y-1), 13H-A11Y-3 and 13H-TZ-1.
- **Two new rows:** 13H-A11Y-4 (FAIL, owner decision) and 13H-REM-1 (owner
  decision).
- **16 PASS rows re-run or refreshed on the H1–H3 builds:**
  - RR2, RR3 and RR15 (A16), computed from the final-build records on API
    24 and 36;
  - RR1 and RR4 on the fault build;
  - 13F F1, Q12, WF-A18 [device], 13H-RM-01 and 13H-RM-02;
  - the suite, build, audit and iOS rows.

No historical FAIL was converted without requalification, and no failed or
invalid trial was removed. The only denominator change is the two new
rows.

Remaining, outside Phase 13I:

- **FAIL:** RR16, F3 and F5 (13H-W-1 availability and recovery), and
  13H-A11Y-4.
- **Release-blocking INCONCLUSIVE or NOT RUN:** RC-31, RC-36 and RC-37
  (physical, deferred by the owner).
- **Owner decisions:** R-W6, R-W11, 13H-A11Y-4, 13H-REM-1, Gate 13G § 6
  copy, G13G-1, I1–I8, C13, D12, M10, E11 and RC-43 (Gate 13H), plus the
  non-blocking ones in `matrix/counts.md`.

13H-RC-42 (exact-head CI) stays NOT RUN in the committed matrix only
because CI runs on the commit that carries it. Phase 13I keeps its 20 NOT
RUN rows.

**Final qualification** (`suites/`):

Run on `1cbf356` plus the uncommitted docs and CI step edits; no Dart,
Kotlin or test file differed.

| Suite | F1–F5 head `37f72ee` | H1–H3 head | Change |
|---|---|---|---|
| Flutter (`flutter test`) | 3,827 (3,825 pass, 2 skipped) | **3,913** (3,913 pass, 0 failed, 0 skipped) | +78 bedtime picker file (both finding skips now run and pass), +8 `local_time_zone_test` |
| Dedicated Phase 13H (CI step) | 227 (225 pass, 2 skipped) | **313** (313 pass) | the picker file's net +78; `local_time_zone_test.dart` added to the step |
| Dedicated Phase 13G | 149 | **149** | none |
| JVM (`:app:testDebugUnitTest --rerun`) | 300 | **300** (fresh run) | none |
| iOS simulator smokes | 9 | **9 PASS** | none; plus the new time-zone device test, 6 of 6 |

Every other CI suite step passes with an unchanged count:

- data: migration 97, backup 157, lifecycle 72;
- Arc Momentum: Weekly Review 169, Calendar 103;
- Phase 12: 12D 166, 12E2 146, 12F 220, 12G 127, 12H 125;
- other: Focus Guard 104, manual update check 198, release qualification
  71, design system 249, 13D 323;
- v1.4 phases: 13E2 79, 13E3 90, 13F 103.

- `dart format` is clean, and `flutter analyze` reports no issues.
- Builds:
  - debug APK;
  - R8 release APK (debug-signed), byte-identical to `r8_1cbf356_final.apk`
    (SHA-256 `1daf207b…7391b`);
  - `flutter build ios --simulator` and `--release --no-codesign`.
- **Component audit:** 22 components, 4 exported, 7 permissions, 1.3.0 (4).
  The merged manifest is identical to the `37f72ee` build's.
- **Fault-hook scan:** 0 hits in every dex, `libapp.so` and the manifest of
  the final APK. The positive controls `fault_b8bf3b0.apk` and
  `fault_1cbf356.apk` show hits. `git grep` of the source finds none.
- **Scope:** the only production files changed are the four named in § 24.2
  and § 24.3 (`suites/scope_check.txt`). Nothing changed under
  `android/`, `ios/`, `pubspec.*`, `lib/core/database` or `lib/data`.

**Test reconciliation** (`reports/test_reconciliation.md`): 3,827 → 3,913,
net +86.

- **27 retitled,** all in the bedtime picker file, the two former finding
  tests among them. Each old title maps to a new test that covers the same
  layout with stronger assertions (picker mode, heading, reachability).
- **113 added:** 105 in the picker file (net +78) and 8 in
  `test/core/local_time_zone_test.dart`. The new file is also in the
  dedicated 13H CI step.

No coverage was dropped. No assertion was weakened. No test is skipped,
and there are no CI exclusions. The on-device time-zone test
(`integration_test/`) runs on emulators and the simulator, not in CI, like
the other integration tests.

**Invariants (unchanged):**

- 1.3.0+4, `com.nextrep.nextrep`, schema v8, backup writer 5 / readers 1–5.
- 32 achievements, 92 days, 13 weeks.
- 22 components, 4 exported, the same 7 permissions.

Nothing new was added: no dependency, permission, component, service,
exact alarm, battery exemption, polling, telemetry, endpoint, persistent
state or migration.

**Evidence:** `~/nextrep-qualification/13h/corrections-h1-h3/`, with an
HTML index and a sanitized ZIP. It contains no APK, keystore, serial,
user name, host name or private database, and was not uploaded.

**Exact-head CI:** runs on the commit that carries this section; the run
id is in the PR description.

**Backups made by v1.4.0 can't be restored into v1.3.0. Keep a backup
made before updating if you might go back.**

**Closure:**

| Finding | Status |
|---|---|
| H1 13H-A11Y-1 residual | **CLOSED** |
| H2 13H-A11Y-3 | **CLOSED** |
| H3 13H-TZ-1 | **CLOSED** (API 24 and 25 qualified on emulators; no physical device) |
| F2 availability | unchanged: FAIL, carried to Gate 13I |

## 25. Final targeted corrections H4, F6 and F7 (27–28 December 2026)

### 25.1 Authorization and preflight
The owner authorized "Phase 13H — Final Targeted Corrections H4, F6 and
F7, and Owner Decision Reconciliation" on this branch and PR:

1. **H4 (13H-A11Y-4):** reuse the adaptive picker on the four remaining
   affected screens.
2. **Live picker configuration:** opening-time mode selection is accepted
   as an **OWNER ACCEPTED LIMITATION**. Live switching is not implemented.
3. **F6:** qualify `tzset` availability, with an explicitly justified
   fallback policy.
4. **F7:** measure and qualify the refresh's overhead.
5. **H5 (13H-REM-1):** **DEFERRED TO GATE 13I**, not implemented.
6. Keep landscape Journey Option C, the Quick Hydration timeouts and every
   mandatory release gate.
7. Defer all physical testing. Carry R-W6 and R-W11 to Gate 13I.

This is not a production release approval. The owner did not decide,
and nothing here assumes, any of the following:

- the pending Gate 13G copy, G13G-1, I1–I8, C13, D12, M10, E11 or RC-43;
- permanent acceptance of R-W6, R-W11 or H5;
- physical-check or mandatory interactive release waivers;
- a production release.

Preflight matched the brief:

- main `732c8fd`, head `edc2f69`;
- 19 commits and 40 files, PR open;
- Flutter 3,913, 13H 313, 13G 149, JVM 300, iOS smokes 9;
- matrix 256 rows: PASS 160, FAIL 4, NOT RUN 57, INCONCLUSIVE 16, OWNER
  DECISION 16, N/A 3.

Not done, as instructed:

- no physical device;
- no signing key, signed upgrade, version bump or publication;
- no Phase 13I work;
- no change to a widget timeout or the widget protocol;
- no Open Water fallback;
- no H5 or R-W6 recovery mechanism, and no R-W11 bypass;
- no self-merge or upload.

Benchmark, probe and mutation code ran only in disposable builds and
throwaway files; none is committed. Synthetic data only.

**Commits:**

| Commit | Content |
|---|---|
| `73a27cb` | H4: the shared picker, the four screens, 24 tests |
| `eaf9b81` | F6: the fallback-policy tests; the dedicated 13H CI step now also runs the H4 and F6 test files |
| `3e88ef5` | H4: the picker measures the window it opens in (a defect the emulator run found) |
| `0df50f2` | test only: the phase 6 iOS smoke types its time in whichever picker opens |
| this commit | documentation |

F7 needed no source commit: its harness is disposable and kept with the
evidence. H4 has two production commits because the emulator found the
measurement defect after the first; the two are kept separate for review.

### 25.2 H4 — the adaptive picker on every screen: CLOSED
**Defect.** Four screens still opened Material's picker directly:

- the habit editor's and habit setup's 'Goal: before';
- Reminders (daily reminder, evening reflection);
- Active hours (start, end).

At 568 × 320, at every text size, its OK, Cancel and keyboard toggle
were drawn but couldn't be tapped. This is 13H-A11Y-3's defect, reproduced
at `edc2f69`.

**Correction.**

- **One picker** (`73a27cb`). The H1 picker moved with `git mv` to
  `lib/shared/widgets/clock_time_picker.dart`, and its heading became
  optional. All five call sites use it. Material's `showTimePicker` has one
  remaining call, inside it.
- **Headings.** Each screen keeps its own: 'Goal: before', 'Active from' /
  'Active until', and none for Reminders, whose compact picker says "Enter
  time".
- **Behaviour unchanged.** Nothing is written on open, while editing a
  draft, or on Cancel. The goal range check still refuses noon with its
  message. Save is the only write. Reminders reschedule with no duplicate
  alarm.
- **Measurement** (`3e88ef5`). The picker chooses its mode from the
  window it opens in, the root navigator's. A modal bottom sheet removes
  the status bar from its content's `MediaQuery`. Measured from inside the
  sheet (the habit editor, habit setup, Active hours), a phone with system
  bars got the dial with 32–39 dp buttons where the dial didn't fit. The
  API 36 emulator showed this. It is a one-line change to what is measured.

**Alternatives considered:**

- a per-screen picker (rejected: five copies of one layout rule);
- making Material's picker scroll (rejected: it isn't configurable, and
  H1 already chose the adaptive picker);
- live switching (not authorized: the owner accepted opening-time
  selection).

**Evidence** (`h4/`):

- the before and after renders with real fonts;
- the 24 new tests in `test/integration/phase13h_shared_pickers_test.dart`:
  the four screens at 568 × 320 with 1×, 1.3× and 2× text; reachability
  with the keyboard up; the save path; the range refusal; Reminders' Cancel
  and its single alarm; Active hours' draft; six phone windows with system
  bars;
- mutations M0–M9, **10 of 10 killed**;
- the final R8 build on the API 24 and API 36 emulators at 568 × 320 and
  1.3× text. All six actions open the compact picker with Cancel and OK on
  screen. The focused field stays above the real keyboard. Cancel writes
  nothing. Reminders store 19:45 and 21:05 with the same number of alarm
  lines before and after. The habit editor writes its revision only on
  Save. Active hours stays a draft until Save.

**Visible consequence (not prescribed by the owner).** The dial opens
only if it fits the current window and the turned window.

- On a 393 × 851 dp Android phone and on an iPhone 17 in portrait, every
  screen now opens the **compact picker**. Turned, those phones leave
  345 dp, and the dial needs 348 dp.
- A 412 × 915 dp phone still opens the dial.
- Before `3e88ef5`, Today measured its page (no top inset) and opened the
  dial on these phones. That dial would not have fitted once the phone
  was turned.

Preferring the dial in portrait there would change the accepted mode
rule. It is recorded as an open owner question (13H-PICK-PORTRAIT), not a
defect. The phase 6 iOS smoke assumed the dial, so it failed at
`3e88ef5`. After the test-only `0df50f2` it passes.

**Security:** none. The change is UI only: no data path, permission or
component.

**Limitations:**

- physical TalkBack, VoiceOver and large text: NOT RUN (owner deferral);
- live configuration: **OWNER ACCEPTED LIMITATION**.

### 25.3 Live picker configuration: OWNER ACCEPTED LIMITATION
The picker chooses the dial or the compact layout once, when it opens, and
pre-checks rotation through the turned-window rule. A text-size, bold or
window change while it is open is not re-evaluated. The owner accepted
this (§ 2.2). It is recorded as its own matrix row (13H-PICK-LIVE,
OWNER DECISION), not as an execution PASS.

### 25.4 F6 — `tzset` availability and the fallback policy: CLOSED
**Gap.** H3's `SystemClock.now()` calls `tzset()` through FFI. If the
symbol can't be found, the clock silently does nothing extra, and that
fallback had not been qualified.

**Platform contract** (`f6/sources/`):

- **bionic:** `tzset` is in the base `LIBC` version of `libc.map.txt`,
  with no `introduced=` annotation, from 7.0. It is public and unguarded in
  `time.h`.
- **NDK 28.2 stubs:** they define it for arm64, arm, x86_64 and i686 at
  API 24, 25, 26, 34 and 35. The APK ships arm64-v8a, armeabi-v7a and
  x86_64; minSdk is 24.
- **bionic 7.0 vs 8.0:** 7.0's `localtime_r` reloads the zone only once;
  8.0 checks it on every call. This explains the H3 defect and why the call
  is a cheap early return on 8.0+.
- **Dart:** `DynamicLibrary.process()` resolves global symbols, and a
  failed lookup throws `ArgumentError`.
- **Apple:** `tzset(3)` is in libSystem.

**Runtime.** The time-zone device test (profile/AOT) passes on the API 24,
25, 26, 34 and 36 emulators, each showing the on-device line `+8: All
tests passed!`, and on the iOS simulator (`+6`). It covers:

- the symbol is found and `isAvailable` is true;
- the date follows each change in one process, with repeated calls;
- real-database writes, a refused stale tap, reminders and Weekly Focus.

On the final R8 build, the H3 zone-change run passes on API 24 and 25:
foreground taps, held, fresh and repeated widget tokens, and restart,
9 of 9 checks each. The final build also starts (20 cold launches each on
API 24, 25 and 36). The headless command committed in every measured
round.

**Policy: Approach A**, keep the fallback, with no production change.

- **Not fail-closed.** The fallback is not called fail-closed. If `tzset`
  is missing, the clock behaves as the shipped v1.3.0 does: correct on
  Android 8.0+ and iOS, and on 7.0/7.1 the start-up zone until the next
  restart.
- **Why keep it:**
  - the failure is outside the platform contract;
  - it is no worse than the current release;
  - failing closed would block every dated write on a device where most
    dates are right;
  - a Java-based zone check would be an asynchronous clock redesign,
    which is not authorized.
- **Other errors propagate.** Any lookup error other than `ArgumentError`
  or `UnsupportedError` makes every `now()` throw. The headless command
  then reports `failedBeforeWrite` with the database unchanged, a
  foreground action throws with the database unchanged, and 100,000
  repeated refreshes are harmless.

**Alternative B** (fail closed, or a Java fallback) was rejected for the
reasons above.

**Tests:**

- `test/core/clock_fallback_policy_test.dart` (3), plus
  `local_time_zone_test.dart` (8);
- the seven Phase 13F transaction-time clock tests pass;
- mutations FM1–FM3 are killed on the host. FM4 (refresh removed) is
  killed on API 24, where the device shows `+3 -5`. The macOS host can't
  see FM4, because its libc follows `TZ` by itself.

**Harness note.** For a failing run of plain `test()` cases, `flutter
drive --profile` printed "All tests passed." and exited 0. Every device
verdict in this cycle is therefore taken from the on-device result line.

**Security:** no new dependency, permission, component, state or
protocol; the transaction-time validation is unchanged.

**Residual, stated not closed:**

- **armeabi-v7a and x86_64:** qualified statically only. This host runs
  no such Android image, and physical testing is deferred.
- **Vendor libc:** a non-conforming vendor libc would give the v1.3.0
  behaviour.
- **Apple internals:** Apple's `localtime_r` internals are unverified from
  source.

None of these needs owner risk acceptance, because the fallback equals
the shipped behaviour. Details: `f6/F6_POLICY.md`.

### 25.5 F7 — the refresh's cost: CLOSED
**Method** (`f7/METHODOLOGY.md`): a disposable profile/AOT harness with a
monotonic timer, warm-up and batches.

- **Variants:** A (`DateTime.now()`) and B (`SystemClock.now()`)
  alternate.
- **Measured:** each read alone; `tzset` alone; the first read after a
  zone change; seven operations with counted clock reads; the headless
  Quick Hydration command.
- **Runs:** three per device on API 24, 25 and 36.
- **Cold start:** the final build against a no-refresh variant of the same
  commit, 20 launches each.

| Device | B − A per read | Relative | Cold start B − A (spread) |
|---|---|---|---|
| API 24 | 20.8 ns (17.6–30.6) | +22 % | −13.5 ms (stdev 100–122 ms) |
| API 25 | 16.0 ns (13.8–20.4) | +18 % | −8.0 ms (27–32 ms) |
| API 36 | 21.8 ns (17.6–37.8) | +19 % | +14.5 ms (88–148 ms) |

**Operations.** Each operation reads the clock 1–4 times, so the added
cost is at most about 0.15 µs per operation. The measured medians (46–214
µs) move within their run-to-run spread, with both signs. The headless
command's B − A medians run from −0.36 to +0.70 ms, inside its 0.66–1.85
ms interquartile range, and B is lower in 4 of 9 runs.

**After a zone change.** On API 24/25 the first read after a change
reloads the zone file: 6–67 µs median, 8.5 ms at worst. That reload is
the correction itself; A skips it by keeping the wrong zone.

**Thresholds.** None was invented. Against the existing widget timeouts
(guard 8 s; build 10 s, soft 4 s, engine 3 s, host 6 s), the
per-command addition is about 5 × 10⁻⁸ of the smallest. No timeout,
marker order or guard changed, and no caching, polling or listener was
added.

**Limitations:**

- emulator figures, not a phone;
- iOS not measured (the simulator runs debug/JIT only);
- API 26/34 not benchmarked (optional).

Three runs were discarded and repeated, each with its reason in
`f7/raw/discarded/`. In one, the run crossed midnight and the app's own
day-change guard stopped it, as designed.

### 25.6 H5 (13H-REM-1): DEFERRED TO GATE 13I
Not corrected and not accepted permanently. Reminders are planned
instants. After a device zone change, a reminder can keep the previous
zone's local time until NextRep is next launched or resumed. Re-planning
happens there, and on arc changes. The H3 clock correction adds no
immediate trigger.

**User impact:** a daily reminder can fire at the wrong local time after
travel, until the app is opened.

It is related to R-W6: both lack a trigger outside the app's lifecycle.
No broadcast receiver, service, worker, polling, exact alarm, battery
exemption or recovery state was added. Gate 13I must decide. The matrix
row stays OWNER DECISION, now classed BLOCKING (13I).

### 25.7 R-W6 and R-W11: carried to Gate 13I
The evidence is unchanged.

- **R-W6:** zero active reminder alarms during the bounded 60-minute
  observation, no spontaneous recovery, still absent about 45 minutes
  later, recovered at the next launch. The interruption is potentially
  unbounded without a reconciliation trigger.
- **R-W11:** the force-stop behaviour is platform-dependent.

No recovery mechanism or force-stop bypass was added. Neither H5 nor F6
resolves R-W6. Both risks remain explicit Gate 13I owner decisions, not
permanent acceptances. Their rows (R-W6, R-W6 [phone], R-W11) are now
classed BLOCKING (13I).

### 25.8 Unchanged
- **Quick Hydration:**
  - 100 of 100 additional valid commands committed exactly once;
  - 10 of 10 stale controls refused;
  - the seven historical availability refusals;
  - RR16 availability **FAIL**;
  - the F3 and F5 recovery-availability **FAIL** rows, which are matrix
    requirements and not the independent-review corrections F3 and F5 of
    § 23, which are complete;
  - the timeouts, the integrity results and the conditional production
    inclusion.
- **Interactive gate:** All mandatory interactive release criteria must
  be satisfied. Only requirements explicitly eligible for owner acceptance
  as NOT RUN may be deferred through that documented mechanism. Remaining
  mandatory failures or incomplete qualification prevent interactive
  production inclusion.
- **Q13** remains QA-package evidence from the tested OxygenOS
  environment. No fallback was selected or implemented, and Quick
  Hydration stays on the development branch.

### 25.9 Requalification, matrix and qualification
**Impact-based plan** (`final/REQUALIFICATION_PLAN.md`):

- **Production scope.** Since `edc2f69` the only production files changed
  are the picker and its five call sites. `lib/core`, `lib/data`,
  `lib/domain`, `android/` and `ios/` are byte-identical to the H1–H3
  final build.
- **Executed classes:**
  - **B**, the picker, on the corrected head and the final build;
  - **C**, F6 tests only, since there was no production clock change;
  - **D**, F7.
- **Retained, class A.** The widget, midnight, restore, alarm and H3
  API 26/34/36 runtime rows keep their original builds; none of their
  code changed.
- **Not executed:** E (physical), F (Phase 13I signing) and G (owner
  decisions).

**Matrix.** The reconciliation is scripted (`final/matrix/reconcile.py`,
`changes_spec.py`). Device verdicts are read from the logs, and the
zone-change run's verdict is derived from its steps. It starts from the
256-row H1–H3 matrix and now has **260 rows**. The four new rows are the
only denominator change:

- 13H-PICK-LIVE (the accepted limitation, OWNER DECISION);
- 13H-PICK-PORTRAIT (the open portrait question, OWNER DECISION);
- 13H-F6 (PASS);
- 13H-F7 (PASS).

| Verdict | before | after | BLOCKING (release) | BLOCKING (interactive logging) | BLOCKING (13I) | OWNER DECISION | NON-BLOCKING |
|---|---|---|---|---|---|---|---|
| PASS | 160 | **163** | 61 | 62 | 2 | 9 | 29 |
| FAIL | 4 | **3** | 0 | 3 | 0 | 0 | 0 |
| NOT RUN | 57 | 57 | 2 | 0 | 21 | 6 | 28 |
| INCONCLUSIVE | 16 | 16 | 2 | 0 | 0 | 6 | 8 |
| INVALID | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| N/A | 3 | 3 | 0 | 0 | 0 | 0 | 3 |
| OWNER DECISION | 16 | **18** | 0 | 0 | 3 | 9 | 6 |
| **total** | **256** | **260** | **65** | **65** | **26** | **30** | **74** |

**Changed rows:**

- **FAIL → PASS:** 13H-A11Y-4 (H4, requalified on the final build).
- **New:** the four rows above.
- **Refreshed with new evidence, verdict unchanged:**
  - 13H-RM-03, 13H-A11Y-3 and 13H-TZ-1;
  - 13F F1, 13H-RM-01 and 13H-RM-02;
  - the suite, build, audit and iOS rows.
- **Reclassified BLOCKING (13I), verdict unchanged:** 13H-REM-1 (H5
  deferral), R-W6, R-W6 [phone] and R-W11 (carry-forward).

No owner acceptance or deferral became a PASS, no NOT RUN or INCONCLUSIVE
became a PASS, and no failed or invalid trial was removed. The three
historical interactive-widget failures (RR16, F3, F5) remain. 13H-RC-42
(exact-head CI) stays NOT RUN in the committed matrix, because CI runs on
the commit that carries it.

**Final qualification** (`final/suites/`), at `3e88ef5` unless noted:

| Suite | H1–H3 head | Final | Change |
|---|---|---|---|
| Flutter (`flutter test`) | 3,913 | **3,940** (3,940 pass, 0 failed, 0 skipped) | +24 `phase13h_shared_pickers_test.dart`, +3 `clock_fallback_policy_test.dart` |
| Dedicated Phase 13H (CI step) | 313 | **340** | the same 27; both files added to the step |
| Dedicated Phase 13G | 149 | **149** | none |
| JVM (`--rerun`) | 300 | **300** (0 failures) | none |
| iOS simulator smokes | 9 | **9 PASS** | phase 6 needed the test-only `0df50f2`; the time-zone device test passes 6 of 6 |

Every other CI step passes with an unchanged count:

- migration 97, backup 157, lifecycle 72;
- Weekly Review 169, Calendar 103;
- 12D 166, 12E2 146, 12F 220, 12G 127, 12H 125;
- Focus Guard 104, manual update check 198, release qualification 71,
  design system 249;
- 13D 323, 13E2 79, 13E3 90, 13F 103.

The seven 13F clock tests, the eleven 13E3 F1-R tests and the H1–H3
picker and clock regressions are included.

- **Format and analyze:** `dart format` is clean; `flutter analyze` finds
  no issues.
- **Builds:** debug APK; R8 release APK (debug-signed), byte-identical to
  `r8_3e88ef5_final.apk` (SHA-256 `b593133e…498146`); `flutter build ios
  --simulator` and `--release --no-codesign`.
- **Component audit:** 1.3.0 (4), minSdk 24, targetSdk 36, 7 permissions,
  22 components, 4 exported. Identical to H1–H3.
- **Hook and benchmark scan:** 0 hits in every dex, `libapp.so` and the
  manifest of the final APK. The positive controls show hits:
  `fault_b8bf3b0.apk` (fault markers) and the F7 benchmark profile build
  (`F7JSON`, `zz_f7`). `git grep` finds none.

**Test reconciliation** (`final/test_reconciliation.md`): 27 added, 0
removed, retitled, skipped or excluded. No assertion was weakened, and
there is no CI exclusion. The CI change, adding the two new files to the
dedicated 13H step, keeps that step complete. No timeout changed.

**Invariants (unchanged):**

- 1.3.0+4, `com.nextrep.nextrep`, schema v8, backup writer 5 / readers
  1–5;
- 32 achievements, 92 days, 13 weeks;
- 22 components, 4 exported (MainActivity, SystemJobService,
  DiagnosticsReceiver, ProfileInstallReceiver);
- 7 permissions.

**Evidence:** `~/nextrep-qualification/13h/corrections-final/`, with an
HTML index and a sanitized ZIP. It holds no APK, keystore, serial, user
name, host name or private database, and was not uploaded.

**Backups made by v1.4.0 can't be restored into v1.3.0. Keep a backup
made before updating if you might go back.**

### 25.10 Decisions not prescribed by the owner
- The picker moved to `lib/shared/widgets/` (with `git mv`, history
  kept), rather than being imported across features from Today.
- Reminders' compact picker has no custom heading. Material's "Enter
  time" is shown.
- The picker measures the root navigator's window (`3e88ef5`). One
  consequence is the compact picker in portrait on 393 dp phones and the
  iPhone 17 (13H-PICK-PORTRAIT, open).
- `test/support/review_app.dart` gained an optional reminders parameter.
  The bedtime test's picker helpers moved to
  `test/support/clock_picker_checks.dart`.
- The phase 6 iOS smoke types its time in whichever picker opens.
- F6: Approach A.
- F7: the harness design. It measures in-process `Stopwatch` batches;
  cold start compares a no-refresh variant of the same commit; verdicts
  come from the device line.
- Matrix: four new rows. H5, R-W6 and R-W11 are reclassified BLOCKING
  (13I) with their verdicts unchanged.

### 25.11 Status
| Item | Status |
|---|---|
| H4 13H-A11Y-4 | **CLOSED** |
| Live picker configuration | **OWNER ACCEPTED LIMITATION** |
| F6 `tzset` availability and fallback | **CLOSED** |
| F7 refresh overhead | **CLOSED** |
| H5 13H-REM-1 | **DEFERRED TO GATE 13I** |
| R-W6, R-W11 | carried to Gate 13I |
| Gate 13H accessibility verdict (§ 22) | FAIL → **INCONCLUSIVE** (no automated finding open; physical checks NOT RUN) |
| RR16 availability, F3 and F5 recovery availability | FAIL (unchanged) |
| Interactive Quick Hydration production inclusion | not ready (mandatory failures remain) |
| Production release | **NOT READY** |

The branch is ready for independent Gate 13H review. That is not a merge
authorization, and it does not mean the app is ready to publish.
