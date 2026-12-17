# Phase 13G — Weekly Focus UI and user experience (v1.4.0)

**Status: implemented and verified on the host and on a disposable
emulator with synthetic data; PR open for independent technical
verification and the owner's copy approval (Gate 13G). Not merged.**
Branch `phase/13g-v1.4-weekly-focus-ui`, worktree `~/labs/NextRep-13G`,
from the merged `main` after PR #41 (Phase 13F). The governing contract
is [WEEKLY_FOCUS_SPEC.md](WEEKLY_FOCUS_SPEC.md) § 7 (user flows) and § 8
(accessibility), with the Phase 13F persistence as authoritative
([PHASE_13F.md](PHASE_13F.md)), under the roadmap's 13G scope
([V1_4_ROADMAP.md](V1_4_ROADMAP.md)) and the shared rules of
[UI_UX_V1_4_SPEC.md](UI_UX_V1_4_SPEC.md). Nothing here is a release, a
version bump, a signing or a physical-device authorization.

## 1. Baseline and authorization

The owner authorized Phase 13G only, strictly within the approved
v1.4.0 specifications, after the 13F merge was verified. Before any 13G
change:

| Check | Result |
|---|---|
| PR #41 | MERGED, 13 Dec 2026 10:36:03 UTC, squash `dee43a2`, head `0ee06f5` |
| PR-head CI [49079194354](https://github.com/arunachaleswaranms/NextRep/actions/runs/49079194354) | success, both jobs ("Format, analyze and test", "Android builds and permission audit") |
| Post-merge CI [49099110088](https://github.com/arunachaleswaranms/NextRep/actions/runs/49099110088) | success, both jobs |
| Tree identity | `dee43a2^{tree}` = `0ee06f5^{tree}` = `8ff84cb` |
| Signing checkout | `~/labs/NextRep` untouched (clean); all work in `~/labs/NextRep-13G` (no `key.properties`) |
| Version | `1.3.0+4` (unchanged by this phase) |

Baseline on the merged 13F tree (`dee43a2`): Flutter **3,444**, JVM
**300**, schema v8, backup writer 5 and readers 1–5.

**Out of scope:** Phase 13H (physical-device qualification) and 13I
(the release candidate, version bump, signing, publication); any
schema, backup-format or evidence-guard change; focus-aware summary
headlines (spec § 7.3: DEFER).

## 2. What was built

All writes go through `WeeklyFocusService.choose` / `clear` (13F), which
reads the clock inside the write transaction after the stored evidence
(13F F1). The UI adds **no** persistent state, dependency, permission,
native component, network request, analytics, background job or
trusted-clock service.

| Area | Files | What |
|---|---|---|
| Suggestion | `lib/domain/weekly_focus/weekly_focus_suggestion.dart` | Room to grow of the last **complete** week before the current one (the review's own `WeeklyReview.roomToGrow`), only if that habit is on today; otherwise none. In memory, never stored. |
| Read model | `lib/features/weekly_focus/weekly_focus_state.dart` | `weeklyFocusRowsProvider` (the Arc's rows via `focusOf`, keyed by Arc id); `WeeklyFocusPickerModel` (the current week from the Weekly Review's read model, habits on today in display order, the stored focus, the suggestion); `WeeklyFocusActions` (choose / clear through `runAction`, refreshing only the focus rows on success). |
| Copy | `lib/features/weekly_focus/weekly_focus_copy.dart` | Every word shown or spoken (§ 6 below). |
| Today row and chip | `today_focus_line.dart`, `weekly_focus_tile.dart`; `today_screen.dart`, `habit_progress_tile.dart`, `time_before_tile.dart` | The row directly below the This week line (the place 13C reserved); a "FOCUS" text chip on the focus habit's card, also in its spoken label. |
| Paused card | `today_focus_line.dart`; `paused_arc_card.dart` | "Week N focus: X", read-only, no action; nothing when the paused week has no focus. |
| Picker sheet | `weekly_focus_sheet.dart` | Draft until Save focus or Clear focus; the 13D save-sheet protections (§ 2.1). |
| Weekly Review row | `review_focus_row.dart`; `weekly_review_screen.dart` | Under the stats: "Focus this week: X" with the review's own tally; Change only in the active Arc's current week. |

### 2.1 Transaction integrity and dismissal (the Phase 13D pattern)

- Selecting a habit only changes the draft; **only** Save focus or Clear
  focus sends a request, once per tap.
- While a request is in flight: the buttons and radios are disabled and
  the label reads "Saving…" / "Clearing…"; `PopScope(canPop: false)`
  holds system Back, Escape and a tap outside; a drag-absorbing gesture
  detector holds drags and flings on the content; the custom drag
  handle's drag and its screen-reader "Dismiss" action are held; Close
  is disabled. The request's own result closes the sheet.
- A failure keeps the draft and says so; nothing is retried by itself.
  A refusal shows its reason (and the date when known) in a live region
  and writes nothing. Terminal refusals (not active, paused, not a
  challenge day, week changed) and a missing Arc leave only Close.
- Each request names the Arc and the week the sheet showed, so a request
  made stale by midnight, a clock change, a Restart or a restore is
  refused by the service (`weekChanged`, the WF-7 evidence guard, or
  `sessionNotFound`), never redirected.
- A successful write bumps only `weeklyFocusChangedProvider`; Today's
  entry-point reconciliation (`arcRefreshProvider`) is **not**
  triggered, so a focus change writes nothing else (proved by
  table-by-table snapshots, § 4.2).

## 3. Interpretations for Gate 13G

Within the approved specification; recorded for the owner. None changes
a rule of WEEKLY_FOCUS_SPEC.

| # | Interpretation | Why |
|---|---|---|
| I1 | The suggestion uses only the **last complete week** before the current one; a week before joining or a week with no Room to grow suggests nothing (no carry-forward from older weeks). | Spec § 7.2: "Room to grow of the last complete week, if any". |
| I2 | "(off)" means off on the date shown (today on Today and in the picker; the review's date in the Review), as the 13F rename rule shows the current title. | Spec § 5 / § 7.1. |
| I3 | Save focus is enabled only when the draft differs from the stored focus; Clear focus only when a focus is stored (an off one included). | No request that would change nothing. |
| I4 | The Review's **current** week shows a "Choose a focus for this week (optional)" row even without a focus; past, paused and completed weeks show a row only when they have a focus, read-only. | The brief: the Review row is editable only in the current week. Spec § 7.3 sketches the row "when the week has a focus"; showing the choose row in the current week is the owner's call (**G13G-1**). |
| I5 | The Today row is styled like the 13C This week line (one bordered 48 dp row, icon, text, Change and chevron), not a separate content card with a heading. | Spec § 7.1: "one line below the hero, never a separate card", in the place 13C reserved below This week. |
| I6 | The chip reads "FOCUS" (the shared `StatusChip`, which sets its label in capitals), spoken "this week's focus". | Spec § 7.1 sketches "Focus"; the design system's chip style. Owner copy approval. |
| I7 | The drag handle with its "Dismiss" action is a private copy of 13D's, not a shared refactor. | Avoids touching 13D's merged sheet. |
| I8 | The `clockBehindHistory` refusal says "a day already recorded in this Arc (date)" rather than the spec sketch's "your last activity on (date)": 13F's refusal carries the date, not which kind of evidence set it (activity, pause, resume or participation start). | 13F is authoritative; no persistence change. |

## 4. Evidence

### 4.1 Test suites (new)

| Suite | Tests | Covers |
|---|---|---|
| `test/features/phase13g_suggestion_test.dart` | 21 | Suggestion boundaries (Week 1, last day of a week, habit off, quiet and all-equal weeks, ≥ half done, no carry-forward, a closed pause inside a week, Week 13 from 12, a late seasonal join); the picker model (eligible order, stored and off focus, cleared rows, no picker when paused, ended or on another Arc's rows, Week 13 Day 92); the review is unchanged by a focus. |
| `test/features/phase13g_picker_sheet_test.dart` | 57 | Content; the suggestion never selected; drafts; Save, replace, Clear; 7 dismissal routes after a draft write nothing; 11 routes held while a save is in flight and 5 while a clear is; a failure keeps the draft, no silent retry, deliberate retry; every blocker's message, live region and terminal state; 24-hour time and other-year dates; WF-A21 copy scan; semantics, keyboard order and activation, focus return, layouts, bold, high contrast, reduced motion. |
| `test/features/phase13g_weekly_focus_app_test.dart` | 26 | The whole app over the real Drift database: Today states (none, chosen, replace and clear, renamed, off, a clock-time habit's chip, Week 13, suggestion), reduced motion (turned on mid-fade; on throughout), Arc states (paused with and without a focus, scheduled pause, resumed, completed, Restart, late seasonal join), the Review (past read-only tally, mid-week tally, change from the Review reconciled with Today, paused week), stale requests (midnight with Today open, the picker open across a week boundary, the clock set back behind activity, the Arc replaced by a restore under an open picker), restore of formats 5 (chosen, cleared) and 4. |
| `test/integration/phase13g_layout_test.dart` | 39 | Five scenes (Today chosen, Today off, paused card, Review, picker) with a 40-character name on the 7 layouts of the shared matrix, scrolled through; A11y guidelines at 1×, 2×, bold and high contrast. |

Added to CI as the step "Phase 13G tests (…)" in
`.github/workflows/flutter-ci.yml`, after the 13F step.

### 4.2 Integrity

- **Viewing writes nothing:** opening Today, the Review (past and
  current weeks) and the picker, and closing it, leave every table
  byte-identical (`snapshotAll`), with the app's own launch
  reconciliation settled first where an Arc has just finished.
- **A focus write touches only `weekly_focus`:** choose, replace and
  clear from Today and from the Review leave every other table
  identical (no XP, progress, achievement, reflection, reminder or Arc
  change).
- **Dismissal before Save** (Close, Escape, system Back, a tap outside, a
  drag, the handle's drag and its Dismiss action) sends nothing; **in
  flight**, every route is held, one request is sent and its own result
  closes the sheet.
- **Stale requests** across midnight / a week boundary, a clock set back
  behind recorded activity and an Arc replaced by a restore are refused
  with their reason and write nothing.
- **F1 preserved:** the 13F service is unchanged; its 7 real-transaction
  clock tests and the 11 F1-R tests pass unchanged (§ 5).

### 4.3 Accessibility

- One semantics node per row: a button with the week in its label
  ("Choose a focus habit for Week 2, optional"; "Week 2 focus: Water
  Intake[, turned off today]") and a tap hint; the paused line and past
  Review rows are not buttons.
- The picker heading is a header and takes focus on open; the radios
  are a mutually exclusive group announced as checked; the suggestion
  is in the radio's label ("Reading / Suggested from Week 2"); refusals
  and failures are in a live region.
- Keyboard: Tab reaches the habits, arrow keys move between them, Space
  selects (a draft), Tab reaches Save focus and Enter saves; Escape
  closes before a save; focus returns to the opener.
- Layouts: the 7-layout matrix (360 × 800 at 1× and 2×, 320 × 568 at
  1.5×, 568 × 320, 800 × 360 at 1.3×, 1280 × 800, 360 × 640 at 1.3× with
  reduced motion) with a 40-character name: nothing overflows, clips or
  scrolls sideways, every visible button ≥ 48 dp, the name in full.
  Flutter's tap-target, label and contrast guidelines pass at 1×, 2×,
  bold and high contrast.
- Reduced motion: the sheet opens without animation; the saved-focus
  fade is skipped.
- "Focus" on a habit card is text (and in the card's spoken label),
  never colour only.

### 4.4 Visual evidence (disposable emulator, synthetic data)

AVD `NextRep13G_API36` (Google APIs arm64, API 36, 1080 × 2340 at 440
dpi), created for this phase; a debug build under a temporary,
uncommitted `applicationIdSuffix ".qualification"` built in this
non-signing worktree; synthetic databases generated by a temporary test
harness (not committed) and pushed with `run-as`. Device date 17 Dec
2026 (Day 11, Week 2 of an Arc started 7 Dec).

Saved outside the repository in `~/nextrep-qualification/13g/shots/`:

| Shot | What it shows |
|---|---|
| `01_today_none` | Today, Week 2, no focus: "Choose a focus for this week (optional)" directly below "Week 2 · 3 of 3 full days" |
| `02_picker_suggestion` | The picker: "Focus for Week 2", "Days 8–14 · Mon 14 Dec – Sun 20 Dec", the four habits on today in display order, "Suggested from Week 1" under Water Intake (Week 1's Room to grow, 2 of 7 days), **nothing selected**, Save focus and Clear focus disabled |
| `03_picker_draft` | Water Intake selected as a draft (nothing written yet) |
| `04_today_saved_snack` | After Save focus: "This week's focus: Water Intake · Change", snack "Week 2 focus: Water Intake"; the device database then held one new row `(1, 2, water)` beside the seeded Week 1 row |
| `05_today_chip` | The "FOCUS" chip on Water Intake's card only |
| `06_review_current` | Week 2 review: "Focus this week: Water Intake / 3 of 3 days · today not counted yet · Change", equal to the habit list's "Water Intake 3 of 3 days" |
| `07a_review_week1_top`, `07_review_past` | Week 1 review: "Focus this week: Learning / Skills / 7 of 7 days", no Change, not clickable in the accessibility tree; Room to grow Water Intake 2 of 7 |
| `08_today_paused` | Paused card: "Week 2 focus: Water Intake", read-only (not clickable), above Resume Arc |
| `09_today_off_long` | A long renamed focus turned off today: "This week's focus: Drink water before every meal today (off)", wrapped, no card for it |
| `10_picker_off` | The picker's note for an off focus, the habit not listed, Clear focus enabled |
| `11_after_back` | After choosing Workout as a draft and pressing system Back: the sheet closed, `weekly_focus` and the XP ledger unchanged (diffed on the device) |
| `12_today_2x_360`, `13_picker_2x_360`, `14_picker_2x_360_bottom` | 2× text at 360 dp (`wm density 480`): the row wraps in full, Change stays reachable; the picker scrolls to Clear focus and Save focus, nothing clipped |
| `15_release_r8_first_launch` | The R8 release APK (debug-signed, this worktree) on the same AVD: first launch reaches onboarding; no `FATAL EXCEPTION` in logcat; uninstalled afterwards |


Not run on the device: TalkBack, a hardware keyboard's focus rings and
Escape (adb key events don't reach Flutter's focus highlight, and adb
Escape doesn't close a Flutter sheet; see the 13C/13D notes), and the
high-contrast palette (Android's setting doesn't reach Flutter). These
are covered by widget tests (§ 4.3) and are 13H items where
applicable.

### 4.5 Mutation probes

Each probe changed one behaviour in the source, ran the suites that
should catch it, and restored the file (`git diff` clean afterwards).

| # | Mutation | Result |
|---|---|---|
| M1 | The suggestion preselected as the draft | **Caught** (the suggestion never selected, the off focus, keyboard, the app's suggestion test) |
| M2 | Selecting a radio writes at once (no draft) | **Caught** (drafts, replace, every dismissal after a draft) |
| M3 | `PopScope` lets the sheet pop while saving | **Caught** (Back, Escape, tap outside, the handle's Dismiss in flight) |
| M4 | Drags not absorbed while saving | **Caught** (drag, fling, handle drag in flight) |
| M5 | Only `_save`'s own `_inFlight` check removed | **Survived** — the Save button is already disabled while in flight, so this check is a second layer; M5b removes both |
| M5b | No duplicate-tap guard at all | **Caught** ("a second Save" in flight) |
| M6 | Close enabled while saving | **Caught** |
| M7 | The Review editable for every week | **Caught** (past week shows no Change) |
| M8 | No refresh after a write | **Caught** (choose, replace and clear from Today, change from the Review, scheduled pause) |
| M9 | Tally without "today not counted yet" | **Caught** |
| M10 | The chip on every habit card | **Caught** (choose, replace and clear, renamed and off) |
| M11 | The suggestion from any earlier week, not only a complete one | **Survived — equivalent**: an earlier week is always `complete` or `beforeJoining`, and a week before joining has no Room to grow, so the filter changes no reachable result |
| M12 | The focus title truncated to one line | **Caught** (the layout sweep on every layout) |
| M13 | The paused line made a button | **Caught** |
| M14 | The rows provider not re-read at midnight | **Survived — equivalent**: the stored rows don't depend on the date; Today derives the week from its own summary at each build, so the midnight test passes either way (the watch is kept as a harmless re-read) |
| M15 | A terminal refusal leaves Save enabled | **Caught** (the Arc gone, not active, paused, …) |
| M16 | No chip on a clock-time habit's card (Sleep Before Target) | **Caught** (the clock-time chip test, added after the first probe run showed the gap: M10 had been caught only through the counted habits' cards) |

17 probes: 14 caught, 1 survived as a redundant inner layer (covered by
M5b), 2 survived as equivalent mutants (explained above). Every file was
restored; `git diff` showed only the intended changes afterwards.


## 5. Test counts, builds and the final diff

| Check | Result |
|---|---|
| `flutter pub get` | OK; no dependency change (`pubspec.yaml`, `pubspec.lock` identical to `dee43a2`) |
| `dart format --set-exit-if-changed lib test` | clean |
| `flutter analyze` | No issues found |
| Full Flutter suite | **3,587 passed, 0 failed, 0 skipped** (JSON reporter) |
| Baseline (`dee43a2`, same host) | 3,444 passed |
| Reconciliation by test name | **+143 new, 0 removed, 0 retitled**: 21 suggestion, 57 picker sheet, 26 app, 39 layout. Every one of the 3,444 baseline names is present and passes |
| Migration and backup suites (`test/data/migration_*`, `backup_*`, 13 files) | 205 passed |
| F1 (13F) | `weekly_focus_clock_test.dart`: 7 tests, file identical to `dee43a2`, pass |
| F1-R (13E3) | `achievement_restore_integrity_test.dart`, `achievement_epoch_celebration_test.dart`: identical to `dee43a2`; the 11 F1-R tests pass |
| JVM (`:app:testDebugUnitTest --rerun-tasks`) | **300** passed, 0 failures (from the JUnit XML) |
| Debug APK | built |
| Release APK (R8, this worktree, no `key.properties`: debug-signed compile artifact) | built (69.1 MB); smoke-launched on the disposable AVD to onboarding, no crash; uninstalled |
| Component audit (`tool/release/android_component_audit.dart`) | passed: **22** components, **4** exported, **7** permissions, both widgets (Arc Progress, Quick Hydration) unchanged |
| Permission audit and uncompressed sounds (CI steps replayed outside the repo) | passed |
| iOS simulator build (`flutter build ios --simulator --debug`) | built |
| Version / schema / backup | `1.3.0+4` / v8 / writer 5, readers 1–5 — unchanged |

**Existing tests edited** (no assertion changed or removed):

- `test/features/arc_pause_flow_test.dart`: before the two taps on
  "Cancel pause", `ensureVisible` + `pumpAndSettle` — the Weekly Focus
  row above the banner moves the button below the fold on the test
  phone, so the test scrolls to it as a user would.
- `test/features/phase10a_flow_test.dart`: the same, before the two
  "Return to full targets" taps that started outside the viewport.

**Production diff:** 5 existing files changed (`today_screen.dart`,
`habit_progress_tile.dart`, `time_before_tile.dart`,
`paused_arc_card.dart`, `weekly_review_screen.dart`) and 7 new files
(`lib/domain/weekly_focus/weekly_focus_suggestion.dart`,
`lib/features/weekly_focus/*`). No file under `lib/core`, `lib/data`,
`android/` or `ios/` changed; no 13F domain file changed.

**CI job timeout raised (30 → 45 minutes).** The first PR run
([50121049521](https://github.com/arunachaleswaranms/NextRep/actions/runs/50121049521),
head `bb78e51`) was cancelled by the "Format, analyze and test" job's
30-minute limit in the middle of "All tests", with every test reported
until then passing and the Phase 13G step green. Before this phase the
job already took 26–29 minutes of its 30 (runs 49068049140 26:23,
49071039025 29:06, 49079194354 27:36, 49099110088 29:11); the required
13G suites (run once in their own step and again in "All tests") took
it over. Following Phase 12H's precedent (20 → 30, with a comment), the
limit is now 45 with the measurements in a comment. No test, assertion
or step was removed or weakened.

CI on the PR head: the "Format, analyze and test" job (with the new
Phase 13G step) and the "Android builds and permission audit" job; the
run on the final head is recorded in the PR and in the delivery report.


## 6. Copy for owner approval

Every string, as implemented (`weekly_focus_copy.dart`). No copy calls a
past week locked, final, permanent or irreversible (WF-A21, tested), and
none promises a reward.

| Where | Copy |
|---|---|
| Today, no focus | Choose a focus for this week (optional) — spoken "Choose a focus habit for Week N, optional", hint "choose this week's focus" |
| Today, focus | This week's focus: X · Change — spoken "Week N focus: X", hint "change this week's focus" |
| Focus off today | This week's focus: X (off) — spoken "…, turned off today" |
| Paused card | Week N focus: X |
| Habit card chip | FOCUS — spoken "this week's focus" |
| Picker title / range | Focus for Week N · Days a–b · Mon 14 Dec – Sun 20 Dec |
| Explanation (always shown) | No reward, no goal change: it just stays at the top of your mind. |
| Suggestion | Suggested from Week N |
| Stored focus off | X is your focus this week but is turned off today. It stays your focus unless you choose another habit or clear it. |
| No habit on | No habit is on today, so there is nothing to choose. |
| Buttons | Close · Clear focus · Save focus · Saving… · Clearing… |
| Saved / cleared | Week N focus: X · Week N focus cleared |
| Not active | This Arc isn't running any more, so its focus can't be changed. Nothing was changed. |
| Paused | Your Arc is paused today. You can change the focus again after you resume. Nothing was changed. |
| Not a challenge day | Today isn't one of your Arc's challenge days, so the focus can't be changed. Nothing was changed. |
| Week changed | The date changed while this was open, so Week N is no longer this week. Close this to see this week's focus. Nothing was changed. |
| Clock behind history | Your phone's date is earlier than a day already recorded in this Arc (Tue 15 Sep). You can change the focus again from then. Nothing was changed. |
| Clock behind latest write | Your phone's clock is earlier than the last change saved in this Arc (Wed 23 Sep, 2:05 PM). You can change the focus again from then. Nothing was changed. |
| Later week recorded | A focus is already recorded for a later week, which starts Mon 28 Sep, so your phone's date may be set back. You can change the focus again from then. Nothing was changed. |
| Habit not found | That habit is no longer in this Arc. Choose another. Nothing was changed. |
| Habit off | X is turned off today, so it can't be chosen. Choose another habit. Nothing was changed. |
| Arc gone | This Arc is no longer on this device. Nothing was changed. |
| Storage error | Couldn't save the focus. Nothing was changed. Please try again. |
| Review row | Focus this week: X · "c of a days" (· today not counted yet) · Today not counted yet · No finished days yet · Not on for any finished day this week |

## 7. Acceptance criteria in 13G's scope

| # | Criterion (spec § 9) | Evidence |
|---|---|---|
| WF-A1 | Choose, replace, clear from the UI; a cleared row reads as "no focus" | app test "replace, then clear"; restore of a cleared row |
| WF-A2 / WF-A3 | Only the current week is written; never paused, before joining, ended or completed | picker model tests (no picker when paused / ended / completed); Review past weeks read-only; app test "paused"; 13F guard unchanged |
| WF-A4 | Only habits on today; an off focus stays and is said | picker content; app test "renamed … off" |
| WF-A5 / WF-A11 | Configuration only: no XP, progress or achievement change | app tests' table snapshots |
| WF-A6 | Reading writes nothing | Today / Review / picker open-and-close snapshots |
| WF-A12 | The Review's tally equals the habit list; today not counted yet | app tests "past week" and "mid-week"; device screenshots 06, 07 |
| WF-A16 / WF-A17 | Accessibility and layouts | § 4.3 |
| WF-A18 | Midnight with Today open | app test "midnight … into a new week" |
| WF-A21 | No locked / final / permanent / irreversible copy | copy test |

## 8. Carried forward

- S1 and S6 (WEEKLY_FOCUS_SPEC § 5.1) remain documented limitations of
  the evidence guard; the UI claims nothing beyond them.
- 13H: the device upgrade v7 → v8 with a focus, TalkBack, a hardware
  keyboard, and the screenshots on the owner's phone (owner-authorized
  only). 13I: the release notes' line that v1.4.0 backups can't be
  restored into v1.3.0; R-W6.
- Gate 13G decisions for the owner: the copy (§ 6) and G13G-1 (I4).
