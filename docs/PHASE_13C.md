# Phase 13C: NextRep v1.4.0 core screen UI/UX redesign

Release: **v1.4.0 Arc Companion**. Theme: **Simpler, Smarter, Closer.**

This phase applies the Phase 13B design system to the core screens
(Today, habit cards, the setup funnel, Journey and Calendar, Weekly
Review, Insights, Journal, History, Achievements, Summary and Share),
following [UI_UX_V1_4_SPEC.md](UI_UX_V1_4_SPEC.md) § 6 and its C1–C13
criteria. It changes presentation, copy and navigation between existing
routes only. No rule, stored value, route path, tracking call,
dependency, permission, native component or version changes.

The owner then extended the phase with a **motion and
emotional-engagement layer** (§ 27, criteria M1–M10): Today's opening
reveal, completion feedback, reward effects for the existing celebration
events and smoother Journey transitions, all after the save and all off
under reduced motion. It is presentation only, like the rest of 13C.

**Status: MERGED** ([PR #37](https://github.com/arunachaleswaranms/NextRep/pull/37),
`a2ec699`, 8 December 2026; final PR-head CI 47871851491 and post-merge CI
47965442297 green, both jobs). The owner verified the experience and
authorized Phase 13D ("Verified, merged, next."); C13, M10 and the Gate
13C decisions were accepted as a whole, not individually stated, and
persistent completion Undo stays (§ 29). v1.4.0 is not released.

The sections below are the record as proposed; § 29 records the outcome.

A last review of the motion layer found three defects; § 28 records their
fixes (F1: a revoked award's "+XP" chip, F2: reduced motion turned on
while an effect runs, F3: the Habit Setup tile and Journey chapter card
layouts at 360 dp).

## 1. Verified baseline

Verified on 6 December 2026 against GitHub (`gh`, `git ls-remote`) and
the source at `origin/main`, before any change.

| Item | Expected | Found | Source |
|---|---|---|---|
| PR #34 (Phase 13A) | merged | merged (`751df2f`) | `gh pr view 34` |
| PR #35 (Phase 13B) | merged | merged (`7ae4b6c`) | `gh pr view 35` |
| PR #36 (Phase 13E1) | merged | merged 2026-12-06 07:26:19 UTC | `gh pr view 36` |
| 13E1 final reviewed head | `98838c96404467ea378bac6454d5af688ee67adc` | the same (`headRefOid`) | `gh pr view 36` |
| 13E1 PR-head CI | 47614275461, both jobs passed | `pull_request` on `98838c9`: "Format, analyze and test" success, "Android builds and permission audit" success | `gh run view` |
| `main` | `cec64f467d062aab849e883f1b14b872bc436ab5` | the same (`origin/main`) | `git ls-remote` |
| Post-merge CI | 47622871638, both jobs passed | `push` on `cec64f4`: both jobs success | `gh run view` |
| Open PRs | none | none | `gh pr list` |
| Latest release | v1.3.0 | v1.3.0, Latest; tag object `e2a2442` → `bba684b` | `gh release view`, `git ls-remote --tags` |
| Release commit | `bba684be890ea784d3e595d5b712a61b13659a82` | the same | tag peel |
| Published APK SHA-256 | `a706759703f8894c2ef33772bb7d48a04e23fb0685b0e0639ffce8997754ec7f` | the same (asset digest) | `gh release view --json assets` |
| Permanent signer SHA-256 | `65b70cd096d1bbf2c0f50ee02f4b55974625cc4cdbead739225f0675afc8f0ba` | as recorded in [PHASE_12I.md § X](PHASE_12I.md#x-publication-outcome-gate-p); not re-read (no signing material is used in this phase) | records |
| Version | `1.3.0+4` | `version: 1.3.0+4` | `pubspec.yaml` |
| Application ID | `com.nextrep.nextrep` | the same | `android/app/build.gradle.kts` |
| Database schema | v7 | `schemaVersion => 7` | `lib/core/database/app_database.dart` |
| Backup writer / readers | format 4 / formats 1–4 | `BackupFormat.formatVersion = 4`; readers 1–4 | `lib/domain/backup/backup_document.dart` |
| Achievements | 32 | 32 definitions | `lib/domain/achievement/achievement_catalog.dart` |
| Android permissions | 7 | 7 (merged manifest audit) | CI audit |
| Android components | 19 | 19 | CI audit |
| Flutter tests | 2,702 passed, 0 failed, 0 skipped | 2,702 passed (13E1 final tree, § 27 of its record) | [PHASE_13E1.md § 27](PHASE_13E1.md#27-final-tree-test-results) |
| JVM tests | 87 passed | 87 | the same |

The full-suite counts are re-run on this branch before any product change
in § 22.

## 2. Owner authorization and phase scope

The owner merged Phase 13E1 and authorized Phase 13C. UI/UX improvement
is the primary objective of v1.4.0.

**Allowed:** core-screen presentation; approved navigation improvements
using existing routes; adoption of the 13B design system; the Today
dashboard and habit-card redesigns; setup funnel simplification and a
setup removal confirmation; Journal and History visual simplification;
Journey presentation with a session-local view selection; Weekly Review
accessibility and presentation; Insights and Summary improvements;
approved class-A copy removals; the 13B accessibility findings assigned
to 13C (R1–R5); tests, emulator qualification and documentation.

**Not allowed:** a Settings hub, `/settings` or `/settings/hydration`;
Focus Guard or Hydration Coach settings redesigns; the 13D help
migration (including removing Focus Guard's "How it works" card);
Android widgets; Weekly Focus; new tracking actions; log-to-goal;
database or backup changes; XP, streak, achievement or Perfect Day rule
changes; reminder scheduler changes; new dependencies, permissions or
native components; a version increment; signing or publication.

**Isolation.**

- Worktree `~/labs/NextRep-13C` on branch `phase/13c-v1.4-core-ui-ux`,
  created from the verified `origin/main` `cec64f4`. Existing branches,
  worktrees and the trusted checkout were inspected first. The trusted
  signing checkout `~/labs/NextRep` was not touched: it stays on its
  own branch, clean. The new worktree has no `android/key.properties`.
- One disposable AVD, `NextRep13C_API36` (Pixel 7 profile, API 36),
  with synthetic data seeded by a temporary entrypoint that is never
  committed. The personal emulator and the owner's phone are not
  addressed.
- No permanent signing key, signing secret, personal backup, journal or
  usage history is read.

## 3. Phase 13E1 merge record

Recorded in [PHASE_13E1.md § 31](PHASE_13E1.md#31-gate-13e1-outcome-merge-record),
[PROJECT_STATE.md](../PROJECT_STATE.md), the roadmap and the widget
spec's status:

- PR #36 merged as `cec64f4` (reviewed head `98838c9`); independent
  technical review complete; PR-head and post-merge CI green;
- Arc Progress **GO** for 13E2; Quick Hydration **GO** for 13E3 on
  [ANDROID_WIDGET_SPEC.md](ANDROID_WIDGET_SPEC.md) revision 5: A2
  (one shared engine per process), S3 render-token replay protection,
  `FLAG_CANCEL_CURRENT`, non-exported widget components;
- E1–E15 with their outstanding owner-dependent obligations;
- preserved: the physical OxygenOS privacy qualification before
  interactive logging ships; RR1–RR17 and the applicable A / W
  criteria; E14 reassessed at Gate 13I; E15; the inconclusive
  17:48:00 ABA record uncounted; the re-probe limitations;
- **the "54 old-token checks" reconciled** from the kept JSONL records
  without reopening the probe: 6 runs × 13 checks = **78**, 0
  transactions. 54 was an arithmetic error in the total.

No widget probe was restored or re-run, and no widget production code
is part of this phase.

## 4. Design direction

The core screens adopt the Phase 13B system ([PHASE_13B.md](PHASE_13B.md))
rather than new styling: `WinterCard`, `SectionHeader`, `EmptyStateView`,
`WinterActionButton` / `PrimaryButton`, `destructiveConfirmDialog`,
`showWinterSnack`, `WinterProgressBar`, the Winter text styles and the
spacing, radius and size tokens. Two small shared pieces are added:

- `winterMenuItem` (`lib/shared/widgets/winter_menu.dart`): a popup-menu
  row, at least 48 dp, icon + label, destructive rows in the danger
  colour, and the `WinterFocus` ring on keyboard focus (R1);
- `WinterEnclosingFocusRing` (`lib/shared/widgets/winter_focus_ring.dart`):
  the ring for content inside a control that owns its own focus node
  (menu rows, navigation tabs, segmented-button segments).

The direction is the spec's (§ 6, § 7): fewer simultaneous actions, the
habit list first on Today, one explanation per screen, the scene as a
backdrop to the numbers rather than competing with them. No colour is
added to the palette; no dependency is added; text scaling is never
clamped.

## 5. Today redesign

`lib/features/today/today_screen.dart`, `widgets/today_hero.dart`,
`widgets/this_week_line.dart` (new), `widgets/minimum_day.dart`.

**Header (C1).** Five actions (Achievements, Share progress, Reminders,
Sound & Feedback, Edit habits) become three, each with a tooltip, a
label and a 48 dp target:

1. **Achievements**: the trophy keeps its earned count ("13/32"); it is
   read as "Achievements, 13 of 32 unlocked";
2. **Settings**: the interim Settings menu (§ 13);
3. **More options**: Share progress, Edit habits, and Pause Arc only while
   `ArcPauseRules` offers a pause (the same eligibility and the same
   sheet as before).

The header is an `OverflowBar` (title, then the actions in a `Wrap`), so
at 2× text the actions move under the title instead of squeezing it.
Every destination is the route it was before.

**Hero.** Content and calculations are unchanged (day, total days, date,
completion ring, XP, level, Perfect streak, next milestone, Minimum Day
and Arc states). Spoken labels no longer contain the 🔥 emoji: the
Perfect streak line is read as "Perfect streak 3, best 5, 12 total"; the
emoji stays visible.

**This week (C9).** Below the hero, a read-only line such as
"Week 3 · 2 of 4 full days" opens `/journey/review` for the week in
progress. Every number comes from the Weekly Review read model
(`weeklyReviewSourceProvider`: `defaultWeek`, `countedDays`, `fullDays`);
there is no second week calculation. It is one screen-reader node, a
button whose label is the line and whose tap opens the review (a test
performs that tap through semantics, as TalkBack or Switch Access
would). Today is never counted ("Week 1 · Today
counts once it ends" on Day 1); "1 of 1 full day" is singular. Tested
cases: Day 1, mid-week, a week's first day, the last (13th) week, a
seasonal late join, and a scheduled pause (shown) versus a paused date
(the line is absent, as the paused Today has no week in progress). The
line is not Weekly Focus; no placeholder is drawn for 13G.

**Order (C2).** Habits → "Having a rough day?" → the Focus Guard meter.
The permanent Focus Guard promotional card (E26 promo) is gone from
Today. The card now renders only while Focus Guard is on: its meter, or
the Usage Access / no-apps / notifications-off status that needs
attention. While it is off, Focus Guard is reached through the Settings
menu (and, as before, Arc History's shield). Where Focus Guard is
unsupported the menu row is hidden, as in Arc History.

**Minimum Day.** E23's repeated second sentence ("Consistency beats
intensity.") is removed; "Keep moving, even if today is smaller."
stays. The entry label "Having a rough day?", the consent text (E22),
the return-to-full-targets disclosure (E24) and every lifecycle action
are unchanged.

**Paused Today.** The header is Achievements and Settings only (nothing
on a paused date tracks, shares or edits). The paused card, Resume,
"Restart with this setup", the read-only behaviour and the Focus Guard
card are unchanged; no tracking control is shown.

## 6. Habit-card redesign

`lib/features/today/widgets/habit_progress_tile.dart`,
`lib/shared/formatting/habit_labels.dart`.

- **Spoken labels start with the habit name (C5):** "Water Intake, 1 of 8
  glasses, 3 day streak"; "Workout, 0 of 30 minutes"; "No Junk Food, not
  done yet"; a Minimum Day adds "Minimum Day target". No emoji is
  spoken. The card is one semantics node with the value in its label;
  its progress bar is excluded (the value is already in the label).
- **Stacking above 1.3× (C5):** at large text the − / + controls (or
  the check) move to their own line under the name and value, instead
  of sharing one row with them. Touch targets stay 48 dp; text scaling
  is not clamped.
- **Binary habits:** the one-tap check is unchanged, with checked
  semantics. **Numeric habits:** separate, labelled decrement and
  increment buttons ("Decrease Water Intake", "Add to Water Intake"),
  disabled at the limits exactly as before. **Clock-time habits:** the
  picker, window, morning check-in line and target comparison are
  untouched (`time_before_tile.dart` is not changed).
- **Tracking (C11):** see § 19; every control reaches the same
  `HabitAction` through the same `_perform`.

## 7. Setup funnel improvements

`lib/features/new_arc/new_arc_screen.dart`,
`lib/features/habit_setup/{habit_setup_screen,saved_setup_screen,setup_labels}.dart`,
`widgets/add_habit_sheet.dart`.

| Screen | Change | Preserved |
|---|---|---|
| New Arc | E3's second sentence and E7 removed; the returning user's step heading is "Start from" (was "Choose your habits") | Rolling / Seasonal choice, late-join (E5) and reuse (E6) consequences, the privacy line |
| Habit Setup | E8 (begin / season line) and E9 removed; primary action **Review** (was "Review & Start"); "Create your own" above the template list in Add a habit | E10 reorder hint (13D help), the 8-habit feedback (E11), move up / down actions, Save for Later, Cancel setup, persistence |
| Saved setup hub | the two actions that both opened Review Setup ("Start Challenge", "Review Setup") become one: **Review & Start**; Continue Editing stays | E15 / E15b, the settings links, Arc History access; a blocked reason is said once (the season line already says when the season starts) |
| Review Setup | primary action **Continue** (was "Continue to Start") | read-only review, Edit Setup, Save for Later, E16 reminder timing |
| Confirm & Start | unchanged | the only action that starts an Arc; E17 / E18 consent |

First launch to Today still takes the same five taps (Let's Begin →
Rolling → Review → Continue → Confirm & Start Challenge), asserted by
`phase13c_core_screens_test.dart` (C3) and `setup_control_flow_test.dart`.
Nothing starts as a navigation side effect: reviewing leaves the session
in `setup`.

**New Arc and ChoiceCard.** The New Arc options are not migrated to the
13B `ChoiceCard`: its private `_Choice` carries a status chip, an
unavailable state, a reuse preview and a busy state that `ChoiceCard`
does not have. Migrating would change its semantics; it keeps the 13B
tokens instead (deviation, § 24).

## 8. Setup removal confirmation

Removing a habit in Habit Setup (its options menu → Remove) now asks
**"Remove Water Intake?"** with **Cancel** and **Remove** (the shared
`destructiveConfirmDialog`, danger-styled confirm). Cancel, Back and
Escape change nothing; Remove calls the existing
`HabitSetupController.delete` once, then shows "Water Intake removed".
The remaining order is preserved; the busy state still disables the
menu. No Undo-based removal (C8: confirmation, as recommended). The
dialog passes the accessibility guidelines and is reachable by keyboard.

## 9. Journey and Calendar changes

`lib/features/journey/journey_screen.dart`, `widgets/journey_marker.dart`,
`widgets/journey_day_style.dart`, `widgets/journey_path.dart`,
`widgets/arc_calendar_view.dart`, `widgets/calendar_day_cell.dart`.

- **Session-local Path / Calendar (C9, C-G6):** a Riverpod
  `journeyViewProvider` (memory only) holds the Journey tab's choice. It
  survives tab switches, pushed routes (a review, a day sheet) and
  returning to Journey; a new app session starts on the Path. Nothing is
  stored, backed up or read from storage. A past Arc's Journey (from
  Arc History) keeps its own choice while it is open, as in v1.3: it
  opens on the Path and never changes the tab's choice (tested).
- **Segments (R4):** each segment rings itself on keyboard focus; the
  control's outline keeps Material's colours (the theme's ring would
  otherwise surround both segments). The icon and label are laid out as
  Material lays out an icon segment (its scaled padding and icon gap),
  and the ring is painted in the segment's side padding without taking
  space, so the segments keep v1.3's size. A first version gave the ring
  its own padding; on the emulator at 360 dp and 2× text that broke
  "Calendar" mid-word ("Calenda / r"). It was fixed, and a test now
  compares each label's room with v1.3's segments at 1× and 2× text.
  Selection semantics and keyboard activation are unchanged.
- **Markers (R2, R5):** a ring around the whole target on keyboard focus;
  neutral days (upcoming, not reached, not joined) get a meaningful edge
  (§ 15). Day classification is unchanged; the Legend and the late-join
  line (E38) stay until 13D.
- **Path labels at large text:** a day label and its milestone each wrap
  to two lines and the day rows grow with the text scale; with large
  text the label uses the screen margin instead of the scene's wider
  one. At 360 dp and 2× text "TODAY · Day 19" was cut short on one line
  (baseline screenshot `before/53-journey-2x.png`).
- **Calendar:** only keyboard focus and typography corrections (R2 on the
  day cells and week headings). The 92-day / 13-week behaviour, the
  large-text layout, day detail and the state labels are unchanged.

## 10. Weekly Review and Insights

**Weekly Review** (`lib/features/review/weekly_review_screen.dart`)
already had § 15's structure after 13B: headings marked as headers, the
shared `EmptyStateView` for an unavailable week, and Previous / Next as
outlined buttons at the theme's 48 dp that wrap at large text. 13C adds
a ring on each day cell (R2) and the entry from Today's This week line;
nothing else changes. The finished-day calculations, E41 (until 13D) and
E41b are unchanged; it stays read-only (no XP or achievement write).

**Insights** (`lib/features/insights/insights_screen.dart`): the shared
`EmptyStateView` before any Arc, `SectionHeader` headings, content
centred at the 13B content width. With large text the stat tiles stack
one per row, a highlight's value moves under the habit's name, and a
mood's bar moves under its label and count, so nothing is squeezed or
cut short at 2×. The definitions (E42, E43) stay until 13D; **E44 stays
visible**. No new metric, interpretation or network access.

## 11. Journal, History and Achievements

- **Journal:** E45 removed; `SectionHeader` headings; mood choices ring on
  keyboard focus (R2), keep their labels and selection semantics, and
  their labels wrap instead of being cut short; the two reflection
  fields' labels wrap at large text (they were cut short at 360 dp, 2×).
  Editing, saving, the read-only state, live-region feedback and the
  Reminders shortcut are unchanged.
- **History:** E48's intro removed; the empty state (K) stays;
  `SectionHeader`; its settings entry points, Insights access, ordering
  and navigation are unchanged.
- **Achievements:** unchanged apart from the trophy's spoken count
  (§ 5). All 32 achievements, their states, E47 and sharing are
  untouched.

## 12. Summary and Share

- **Summary (C10):** a clear **Insights** action (before, Insights was
  reached only from Arc History), with Start New Arc and the other
  actions on the shared `WinterActionButton` sizes (DS2). The Arc options menu (Delete Arc) uses
  `winterMenuItem` (R1). Finished-Arc data, restart and deletion, the
  historical reflection access and every warning are unchanged.
- **Share:** Today's Share action is in More. The choice sheet's cards
  and the preview's privacy switches ring on keyboard focus (R1). The
  preview-before-sharing, privacy controls, E50, E51 and the exported
  image are unchanged; `ChoiceCard` is not adopted (it would change the
  cards' semantics).

## 13. Interim Settings access

The gear opens a compact menu of the existing settings screens on their
existing routes: Reminders (`/settings/reminders`), Sound & Feedback
(`/settings/sound`), Focus Guard (`/settings/focus-guard`, hidden where
unsupported), Data & Backup (`/settings/data`) and About NextRep
(`/settings/about`). It adds no route, no redirect and no hub. Every
other entry point (Journal's Reminders shortcut, Arc History's icons,
the hub's and Summary's links) is kept. A smaller transition was
considered: keeping the Reminders and Sound icons in the header. It
would have kept five header actions and failed C1. **13D replaces the
menu with the `/settings` hub** and then consolidates the entry points.

## 14. Copy inventory and owner sign-off table

### 14.1 Class-A items assigned to 13C (spec § 5.2)

| ID | Original copy | Class | 13C action | Reason | Tests |
|---|---|---|---|---|---|
| E3 | "Pick how your Winter Arc runs. **You can change your habits before you start.**" | A (2nd sentence) | 2nd sentence removed | repeats E4 / the setup step | `phase13c_core_screens_test.dart` (C3 New Arc) |
| E7 | "You can add, change or remove habits before you start." | A | removed | repeats E3 and the setup screen | the same |
| E8 | "Your 92-day Arc begins when you confirm the start." and the seasonal day lines ("Preseason. The season starts October 1.", "The season is on Day N…", "The season starts today…", "This season has ended.") | A | removed from Habit Setup | E15 (hub) and E17 / E18 (Confirm & Start) say it at the decision | `phase13c_core_screens_test.dart` (C4, rolling line); `phase6_flow_test.dart` (seasonal lines, now asserted absent; reason in the file) |
| E9 | "Pick the small daily actions you will show up for." | A | removed | restates the heading "Choose your habits" | `phase13c_core_screens_test.dart` (C4) |
| E23 | "Keep moving, even if today is smaller. **Consistency beats intensity.**" | A (2nd sentence) | 2nd sentence removed | repeats E21 | `phase13c_core_screens_test.dart` (C4); `phase2_flow_test.dart:232` still finds the first sentence, unchanged |
| E26 (promo) | Today's "Focus Guard · Stay aware of time spent in selected apps." card | A on Today | removed from Today; the meter and status states stay | the promo moves to the 13D hub; Focus Guard is reached through the Settings menu meanwhile | `phase11c_focus_guard_flow_test.dart`, `phase11e_combined_flow_test.dart` (reasons in the files) |
| E32 | "Clock-time habits keep the same target on a Minimum Day." (edit sheet) | A (repeat of E14's 2nd sentence) | **kept** (conflict) | in the active-habit edit sheet it is the only place the fact appears; E14's copy lives in the setup form. Removing it would make the information unavailable before 13D's "About editing habits". Conflict recorded for C-G7 | — |
| E45 | "A minute to look back on the day. Skipping a night is fine." | A | removed | restates the screen | `phase13c_core_screens_test.dart` (C4) |
| E48 | "Every climb you have made, newest first." | A (intro) | removed; the empty state (K) stays | restates the heading | the same |

E10, E13, E14 (2nd sentence), E31, E38 (2nd sentence), E41, E42, E43,
E47 and E63 are class B and **stay visible until 13D** moves them into
help. No class-C item is removed, moved or hidden.

**C4 scope.** C4 is met for the class-A items assigned to 13C (above),
with E32 kept as a recorded conflict. **Not done here, assigned to
13D:** E62's card line ("Shared by all chosen apps."), E75's first line
("Updates are published on the official NextRep GitHub Releases
page."), the About "SETTINGS" card and the two duplicated titles. 13C
does not claim that every application-wide removal is complete.

### 14.2 New and changed copy for owner sign-off (C13)

| Where | Before | After |
|---|---|---|
| Today header | Achievements · Share progress · Reminders · Sound & Feedback · Edit habits | Achievements (read "Achievements, N of 32 unlocked") · **Settings** · **More options** |
| More menu | — | Share progress · Edit habits · Pause Arc (when offered) |
| Settings menu | — | Reminders · Sound & Feedback · Focus Guard · Data & Backup · About NextRep |
| This week line | — | "Week 3 · 2 of 4 full days" ("1 of 1 full day"); "Week 1 · Today counts once it ends"; hint "open this week's review" |
| Habit card (spoken) | value first, emoji included | "Water Intake, 1 of 8 glasses, 3 day streak"; "Workout, 0 of 30 minutes"; "No Junk Food, not done yet"; "…, Minimum Day target" |
| Hero / celebration (spoken) | "🔥 Perfect streak 3 · …" | "Perfect streak 3, best 5, 12 total"; "Perfect streak: 3" (emoji still shown) |
| New Arc (returning) | step heading "Choose your habits" | "Start from" |
| Habit Setup primary | "Review & Start" | "Review" |
| Saved setup hub | "Start Challenge" and "Review Setup" (both opened Review Setup) | one "Review & Start"; "Continue Editing" |
| Review Setup primary | "Continue to Start" | "Continue" |
| Setup removal | removed at once | dialog "Remove Water Intake?" · Cancel · Remove |
| Summary | — | "Insights" action |
| Habit card, on an XP award (motion addendum, § 27) | — | a short-lived "+15 XP" chip (the awarded amount; not spoken: the SnackBar already says "… complete · +15 XP") |

**C13: PENDING OWNER.** The owner has not reviewed this copy; nothing
here is marked approved.

## 15. R1–R5 accessibility evidence

Measured by `test/app/phase13c_focus_test.dart` on rendered pixels of
the whole app (menus and sheets included) at 3×: each control is drawn
unfocused, then focused with a keyboard in use
(`FocusHighlightStrategy.alwaysTraditional`), and the pixels that focus
changes by at least 80 in a channel inside the control (inflated by
3 dp) are counted. Material's own focus tint changes a pixel by about 30;
a 2 dp `textPrimary` ring changes several hundred pixels even round a
small target. Pass: **≥ 150** changed pixels on the focused control;
for R3 and R4, **< 50** on each neighbour. Every case also requires that
focus moves nothing: each text on screen keeps its exact laid-out
rectangle. That check was added after the code review found rings that
grew list tiles by 4 dp and shifted the mood tiles by 1 dp; it failed on
those four controls before the fix and passes on all of them now.

| # | Controls | Implementation | Evidence | Result |
|---|---|---|---|---|
| R1 | Today More rows, Today Settings rows, Habit Setup options rows (Remove), Summary Arc options (Delete Arc), Restart keep / delete radio tiles, Share choice tiles, Share preview privacy switches, the goal-time tiles of the habit edit sheet and the habit form | `winterMenuItem` for menu rows; for list tiles, `WinterFocusRing` with the ring painted by `WinterRingOverlay`, which takes no space (a ListTile's `shape` would be laid out as padding and grow the row by 4 dp) | 9 cases in `phase13c_focus_test.dart` | **PASS (13C part)** |
| R1 (13D) | Settings-screen list tiles: Reminders, Hydration Coach, Focus Guard, Sound & Feedback, Data & Backup, About | not changed: 13D moves them to the 13B settings rows, which ring | the gap stays pinned by `test/app/control_contrast_test.dart` | **OPEN, assigned to 13D** |
| R2 | Journal mood choices, Journey markers, Calendar day cells (and week headings), the celebration card, Weekly Review day cells, the habit form's icon cells | `WinterFocusRing`, drawn in a `DecoratedBox`, a `Material` shape or `WinterRingOverlay` (the mood tile keeps its v1.3 edge, with the ring over it) | 6 cases, the celebration card measured while it is shown | **PASS** |
| R3 | The four tabs (Today, Journey, Journal, History) | each destination's icon sits in a box the size of the Material 3 indicator, ringed while its tab has focus; the box is the same size focused or not | each tab ≥ 150, the other three < 50 | **PASS** |
| R4 | Path / Calendar | each segment's content rings itself; the outline keeps Material's colours (the theme's focus side would ring both segments); the ring is painted in the segment's padding and takes no space, so neither segment moves or changes size | the focused segment ≥ 150, the other < 50, the selection unchanged, both directions; label room equal to v1.3's at 1× and 2× | **PASS** |
| R5 | Neutral Journey markers (upcoming, not reached, not joined) | edge `controlOutline` (#63769E) at full opacity on a near-opaque dark disc (`skyTop` at 0.85); the number in `textSecondary`; still distinct by size, fill and dash as well as words | measured on the drawn scene: Day 5 edge 4.35:1 against its disc and 3.68:1 against the scene; Day 6 4.29:1 and 3.68:1 | **PASS** |

**R5 detail.** Before 13C the neutral markers used the decorative
`outline` and were dimmed as a whole: 1.00–1.67:1 against the sky. The
meaningful boundary is the edge against the marker's own disc, which
the marker draws itself, so it holds on any part of the scene (≥ 4.29:1
measured). Against the bare scene the edge measured 3.68:1 where the
test's markers sit. Computed against the sky's lightest colour
(`skyHorizon` #1C365E, near the horizon) it would be **2.68:1**. There
the disc, not the scene, borders the edge, so the edge-against-disc
figure is the one that applies. Decorative borders were not brightened.

**Keyboard on the device: rings not observed (harness limit).** On the
emulator, Tab sent with `adb shell input keyevent` moves focus (the
Journey path scrolls to follow it), but no ring is drawn. The cause is
in Flutter, not the app: `FocusManager` ignores key events from
Android's virtual keyboard device (`deviceId` −1), which is what `adb
input` sends, when it decides whether a keyboard is in use
(`focus_manager.dart`, `_isKeyMessageFromAndroidIME`). So the app stays
in touch highlight mode. Key events sent through the emulator console
showed no ring either; the AVD has no hardware keyboard (`hw.keyboard=no`)
and their delivery could not be confirmed. A physical keyboard has a real
device id and would switch the mode, but none was used. **Device
keyboard rings: NOT RUN.** The rings are proven on rendered pixels in
the widget tests above. Escape sent through `adb` does reach the app:
it closed the removal dialog on the device (§ 16.2). Physical TalkBack
is **NOT RUN** (not authorized for this phase).

## 16. Layout and visual qualification

### 16.1 Automated sweep

`test/integration/phase13c_layout_test.dart` opens every screen, menu,
sheet and dialog the phase changed (19 scenes: Today, its More and
Settings menus, a Minimum Day, a paused Today, the saved-setup hub,
Habit Setup, the removal dialog, Add Habit, New Arc's Start from, the
habit edit sheet, Journey's Path and Calendar, Weekly Review, Insights,
Journal, History, Achievements and Summary) on the seven layouts of the
shared matrix (`test/support/layouts.dart`): 360 × 800 at 1× and 2×,
320 × 568 at 1.5×, 568 × 320 and 800 × 360 at 1.3×, 1280 × 800, and
360 × 640 at 1.3× with reduced motion. **133 cases.** Each page is
scrolled from top to bottom. At every stop:

- no layout exception (overflow included);
- no text cut short (`didExceedMaxLines` on every visible paragraph);
- nothing scrolls sideways;
- every visible button and icon button is at least 48 × 48 dp and on
  screen.

Then three guideline passes at 360 × 800 (1×, 2×, and 1× with the
high-contrast palette): Flutter's tap-target, labelled-tap-target and
text-contrast guidelines on every scene.

Two things are left out of the clip check, each with its reason in the
test:

- **App-bar titles.** Material's `AppBar` caps its title's text scale
  (the Phase 12H precedent).
- **The Journey path's two-line labels.** A day's label and its
  milestone are capped at two lines because the rows have fixed heights.
  The widget-test font draws every glyph as a square, far wider than
  Roboto, so it needs more lines. On the device at 360 dp and 2× text
  every label fits (§ 16.2).

What the sweep found and 13C fixed (all reproduced at 360 dp and 2×
text):

- "Shield strong" (Focus Guard meter) and the mood labels "Rough" /
  "Excellent" were cut short on one line. They now wrap.
- The reflection fields' labels ("One win today", "One thing to
  improve") were cut short. They now wrap.
- "TODAY · Day 19" was cut short on the Journey path; it was also
  visible on the device in the baseline (`before/53-journey-2x.png`).
  Now two lines and a taller row.
- Insights overflowed by 30 px and 4 px (mood counts, highlights). Both
  now stack at large text.

A clip check can't see a word broken by wrapping. The device found one,
"Calenda / r" (§ 16.2), and a dedicated test now covers it.

### 16.2 Emulator checks

Disposable AVD `NextRep13C_API36` (API 36), 360 × 800 dp at 480 dpi,
gesture navigation unless noted, synthetic data, the final 13C build
(§ 17). Every image was reviewed; file names are in § 17.

| Check | Images | Observed |
|---|---|---|
| Today, 1× | `01`–`05` | three header actions; More and Settings open over Today; This week under the hero; habits, then "Having a rough day?"; no Focus Guard card while Focus Guard is off |
| Today, 2× | `50`–`52` | header, hero, This week (on two lines) and the stacked − / + controls; nothing cut short |
| Journey, 2× | `53`–`53g` | **"Calendar" on one line** (fixed; see below). Every day label and milestone fits in at most two lines across Days 12–21, "TODAY · Day 19" on one line, "Forest Camp" in full. On this build the chapter card's one-line heading was cut short ("CHAPTER 2 · …"), unchanged since v1.3; **fixed in § 28** (it now wraps in full: `corrections/11`, `12b`) |
| Journal and Insights, 2× | `54*`, `57*` | mood labels and reflection labels in full; Insights stacks its counts and highlights |
| Setup, 2× | `100*`–`105*` | the hub, Habit Setup, the removal dialog (its actions stack), Review Setup, Confirm & Start (its button text wraps to two lines inside the button) and New Arc; nothing cut short |
| Landscape | `55`, `56`, `106`–`108` | Today, Journey, the hub, Habit Setup and Review Setup inside the safe area; nothing under the system bars |
| 3-button navigation | `95*`, `109*`, `110` | content and bottom actions sit above the 3-button bar; More and Settings open in full; the edit sheet clears the bar |
| High-contrast text (Android setting) | `94`, `94b` | Today and Journey readable; nothing cut short |
| Escape | `112-remove-dialog-before-escape`, `112b-after-escape` | Escape (sent with `adb`) closes the removal dialog, keeping the habit |
| Keyboard rings | — | **NOT RUN** on the device: adb-injected keys don't switch Flutter to keyboard highlight mode (§ 15) |

**Found on the device and fixed in 13C.** At 360 dp and 2× text the
Journey segment broke "Calendar" mid-word ("Calenda / r"; the build
before the fix is in `superseded/after-pre-review/53-journey-2x.png`).
The per-segment focus ring had been given its own padding, 32 dp wider
than v1.3's segment at 2×. The segment now lays out as in v1.3, with the
ring painted in its padding (§ 9). A widget test now compares the label's
room with v1.3's segments.

**Seen on the device, unchanged since v1.3, then fixed in § 28 (F3).**
Both were first recorded as limitations handed to 13D; the final
corrections fixed them instead, with device images under
`corrections/` (§ 28.4):
- **Setup tiles.** A long one-word habit name breaks mid-word in a Habit
  Setup tile at 1× text: "Meditatio / n" (`after/73b`, `after/109b`).
  The baseline breaks it the same way (`before/73b`). 13C changed only
  the tile's options menu.
- **Chapter card.** Its heading ("CHAPTER 2 · DAYS 15–30") is one line
  with an ellipsis, so at 2× text it reads "CHAPTER 2 · …" (`after/53d`).
  The code and the card's width are unchanged (`before/53d`). The screen
  reader still hears the whole heading. While F3 was checked on the device,
  the card's status line was also seen cut short at 2× ("10 of 14 full
  d…", on an intermediate build); F3 lets the title and status wrap too.

Screenshots don't prove animation timing or TalkBack behaviour.

## 17. Before-and-after screenshot evidence paths

Kept outside the repository, under `~/nextrep-qualification/phase13c/`:

| Path | Contents |
|---|---|
| `before/` | the baseline (`cec64f4` code, qualification build `before-qual-profile.apk`, SHA-256 `b84576c6fa7a61e2c98ccf2dfbc549b90b1e20c7cae1254aa9a5d11a962b6d07`) |
| `after/` | the final 13C tree (qualification build `after-qual-profile.apk`, SHA-256 `ce5a17aafbf14651d5292bf6e2e445020785d81d5cca28fcb24ace84035db663`); every image was taken on this build, after the code-review fixes |
| `contact-sheets/` | before / after pairs per screen (`01`–`15`), and the after-only checks (`20`–`23`) |
| `keyboard-harness/` | Tab sequences sent with `adb` and the emulator console; focus moved but no ring was drawn (§ 15). Not evidence of rings |
| `before-invalid/` | baseline images from the pass in which the emulator's `system_server` crashed; not evidence, kept for the record |
| `superseded/after-pre-review/` | after images from a build before the review fixes; not evidence |

Both are profile builds (before: the `cec64f4` code; after: the final
13C tree) with the same temporary entrypoint (never committed) that seeds deterministic
synthetic data through the app's own services, with a fixed clock
(Thursday 19 November 2026, 10:30, Day 19 of a Rolling Arc). Synthetic
habits are Workout, Water Intake, Learning / Skills, No Junk Food and
Sleep Before Target (English Practice and Meditation off), plus
synthetic reflections. Every image is a 1080 × 2400 (portrait) or
2400 × 1080 (landscape) `screencap` of the disposable AVD
`NextRep13C_API36` at 480 dpi (360 × 800 dp). The images contain no
personal information: the only text is the synthetic data, the app and
the emulator's status bar.

Same name, same fixture, same viewport in `before/` and `after/`:

| Screen | Files |
|---|---|
| Today, normal Arc | `01-today-top`, `02-today-mid`, `03-today-bottom` |
| Today, More menu | `04-today-more-menu` (after also `05-today-settings-menu`) |
| Habits and habit editing (numeric stepper) | `10-habits-list`, `11-habit-edit-sheet` |
| Journey Path, Calendar | `20-journey-path`, `21-journey-calendar` |
| Weekly Review | `22-weekly-review-top`, `23-weekly-review-bottom` |
| Insights | `30-insights-top`, `31-insights-bottom` |
| Journal | `32-journal-top`, `33-journal-bottom` |
| Achievements, History | `34-achievements`, `35-history` |
| Share choice, Share preview | `40-share-choice`, `41-share-preview` |
| Today, 2× text | `50-today-2x-top`, `51-today-2x-mid`, `52-today-2x-bottom` |
| Journey, 2× text | `53-journey-2x`; `53d-journey-2x-trail-3` (the chapter card); after also `53b`–`53g` (the trail scrolled both ways) |
| Landscape | `55-today-landscape`, `56-journey-landscape` |
| Today, Minimum Day | `60`, `61`, `62-today-minimum-*` |
| Today, daily habits completed (clock-time tile included) | `63-today-completed-top`, `64-today-completed-mid` |
| Today, paused Arc | `65-today-paused-top`, `66-today-paused-bottom` (after also `67-paused-settings-menu`) |
| Saved setup hub | `70-saved-setup-hub-top`, `71-saved-setup-hub-bottom` |
| Habit Setup | `72-habit-setup-top`, `73-habit-setup-bottom`, `73b-habit-setup-end`, `74-setup-options-menu` |
| Setup removal | before `75-setup-after-remove` (removed at once); after `75-setup-remove-dialog`, `75b-setup-after-remove` |
| Add a habit | `76-add-habit-sheet` |
| Review Setup, Confirm & Start | `77-review-setup-top`, `78-review-setup-bottom`, `79-confirm-start` |
| Summary | `80-summary-top`, `81-summary-mid`, `82-summary-bottom` |
| New Arc (returning; Start from) | `83-new-arc-returning`, `84-new-arc-start-from` |
| Arc History (standalone), onboarding, New Arc (first) | `85-arc-history-standalone`, `90-onboarding`, `91-new-arc-first` |

After-only device checks (§ 16.2):
- `54*` Journal at 2×, `57*` Insights at 2×;
- `94*` high-contrast text;
- `95*` (Today, its menus, the edit sheet), `109*` and `110*` with 3-button navigation;
- `100*`–`105*` setup at 2×, `106*`–`108*` setup in landscape;
- `112-remove-dialog-before-escape` and `112b-after-escape`: Escape closes the dialog.

The final corrections (§ 28) have their own folder, `corrections/`, with
its own qualification build, images, recordings and frame timings
(§ 28.4, § 28.5). The `after/` images predate them: `after/53d`,
`after/73b` and `after/109b` show the two layout defects F3 fixed.

Baseline `10`, `35`, `55`, `56`, `61`, `62` and `73` were re-taken
because the first pass caught a loading state, an unrotated screen or an
unscrolled list.

## 18. Navigation regression evidence

The routing architecture is unchanged: `go_router`, the
`StatefulShellRoute` with four tabs, every route path, redirect and
notification destination (`lib/app/router` and `lib/app` outside the
theme are not modified; no route is added). The motion addendum changes
only how a page enters under reduced motion (in place), through the
theme (§ 27). Predictive back is not enabled. The navigation that changes is
the brief's allowed list:

| Change | Destination (existing route) | Evidence |
|---|---|---|
| Share progress → More | the share sheet → `/share/preview` | `phase13c_core_screens_test.dart` (C1 More rows), `phase10b_flow_test.dart` |
| Edit habits → More | `/today/habits` | C1; `phase2_flow_test.dart`, `phase3_flow_test.dart`, `arc_restart_flow_test.dart`, `arc_pause_flow_test.dart` |
| Pause Arc → More (only when offered) | the pause sheet | C1 (Day 92: absent; offered: present; Escape dismisses); `arc_pause_flow_test.dart` |
| Reminders, Sound & Feedback → Settings menu | `/settings/reminders`, `/settings/sound` | C1 (all five menu routes); `phase4_flow_test.dart`, `phase7_lifecycle_test.dart`, `sound_settings_test.dart`, `completion_sound_stale_test.dart`, `phase11b_hydration_flow_test.dart` |
| Focus Guard (card off) → Settings menu | `/settings/focus-guard` | C1, C2; `phase11c_focus_guard_flow_test.dart`, `phase11e_combined_flow_test.dart` |
| Current Weekly Review from Today | `/journey/review` (root navigator), back to the Today tab | C9 (open, back, read-only) |
| Insights from Summary | `/insights` | C10 |
| Session-local Path / Calendar | in memory | C9 (tabs, pushed routes, new session) |
| Hub: one Review & Start | `/setup/review` | C3; `setup_control_flow_test.dart`, `setup_read_only_test.dart`, `phase6_flow_test.dart` |

The brief's regression paths, all in the full suite (§ 22), all passing:

| Path | Tests |
|---|---|
| Active Arc | `phase13c_core_screens_test.dart`, `phase2_flow_test.dart`, `phase3_flow_test.dart` |
| Paused Arc | `arc_pause_flow_test.dart`, `arc_pause_read_only_test.dart`, C1 (paused header) |
| Saved setup | `setup_control_flow_test.dart`, `setup_read_only_test.dart`, C3 |
| Finished home Arc | `phase5_flow_test.dart`, `phase7_lifecycle_test.dart`, C10 |
| Historical Arc | `journey_ended_arc_test.dart`, `weekly_review_read_only_test.dart`, `arc_calendar_test.dart` |
| Returning from a pushed screen; Back | C9 (Today → review → back; `handlePopRoute`), `setup_control_flow_test.dart`, `arc_pause_flow_test.dart`, `arc_restart_flow_test.dart` |
| Notification-driven entry | `app_routes_test.dart`, `phase11e_notifications_test.dart`, `phase11e_lifecycle_test.dart`, `phase4_flow_test.dart`, `phase11b_hydration_flow_test.dart` |
| Restore-related navigation | `phase5_flow_test.dart`, `phase7_lifecycle_test.dart` |
| Cancel Setup | `phase5_flow_test.dart`, `setup_control_flow_test.dart` |
| Restart and Delete Arc | `arc_restart_flow_test.dart`, `phase12h_destructive_semantics_test.dart`, `phase5_flow_test.dart` |

No dead-end route or action is added: every menu row and link opens an
existing screen with its own back navigation.

## 19. Tracking call-site comparison

C11 is a hard boundary. Source review of every Today tracking call site,
`HEAD` (`30fb0ca`, the baseline's code) against the 13C tree:

| Call site | Before | After | Verdict |
|---|---|---|---|
| `_TodayScreenState._perform` / `_undo` (`today_screen.dart`) | lines 89–170 | lines 92–173 | **byte-identical** (`diff` of the two ranges is empty) |
| `_showSnack` (Undo SnackBar) | duration 4 s, action "Undo", persist at Flutter's default | the same | identical apart from a corrected comment (it claimed a 4 s window; see § 24, C-G8) |
| Binary check (`habit_progress_tile.dart`) | `onAction(completed ? undoCompletion : complete)` | the same | identical action and condition |
| Numeric − / + | `onAction(decrement)` / `onAction(increment)`, enabled by the same limits | the same | identical |
| Card tap (binary) | `onAction(completed ? undoCompletion : complete)` when enabled | the same | identical |
| Clock-time tile | `_perform(setTime, time:)` / `_perform(clearTime)` | the same (`time_before_tile.dart` unchanged) | identical |
| Minimum Day entry / return | `_openMinimumDay`, `_returnToFullTargets` with their Undo | the same | identical |

`lib/domain/`, `lib/data/` and `lib/core/` are not modified; no domain
or repository test changes. `phase13c_core_screens_test.dart` (C11)
drives + / − and the check on Today and reads the stored progress
through the repository, then uses Undo.

## 20. C1–C13 acceptance matrix

Criteria as worded in [UI_UX_V1_4_SPEC.md](UI_UX_V1_4_SPEC.md) § 11.
Test names are from `test/features/phase13c_core_screens_test.dart`
unless another file is named. Device images are under
`~/nextrep-qualification/phase13c/after/` (§ 17).

| # | Criterion | Result | Evidence | Limitations |
|---|---|---|---|---|
| C1 | Today's header shows at most three actions at 360 dp 1× and no overflow at 2×; Share, Edit habits and Pause (when offered) are in More; every action has a tooltip and label | **PASS** | "an active Arc: three actions…", "More: Share progress, Edit habits and Pause Arc open what…", "More offers Pause Arc only when it is offered…", "Settings lists the existing settings screens in order…", "where Focus Guard is unsupported…", "paused Today: Achievements and Settings only…"; the 13C sweep's `today`, `todayMoreMenu`, `todaySettingsMenu` scenes at 2× (§ 16); device `01`, `04`, `05`, `50`, `95c`, `95e` | the paused Today has two actions (nothing to share or edit there) |
| C2 | Today's order is habits → "Having a rough day?" → Focus Guard meter; the promo card is absent from Today; the meter and access-off states still appear | **PASS** | C2 group: "Focus Guard off: no promo card…" and "Focus Guard on (…)" for the meter and each status state; `phase11c_focus_guard_flow_test.dart`, `phase11e_combined_flow_test.dart`; device `01`–`03` | — |
| C3 | Only Confirm & Start starts an Arc; the hub has exactly one action leading to Review; first launch to Today still takes the same 5 taps with E17 / E18 visible | **PASS** | C3 group: "the saved-setup hub has one way to Review (Review & Start)…", "Habit Setup → Review → Continue → Confirm & Start: only the last starts…", "first launch to Today takes the same five taps…"; `setup_control_flow_test.dart`, `setup_read_only_test.dart`, `phase6_flow_test.dart`; device `70`–`79` | — |
| C4 | Each class-A sentence of § 5.2 is gone; each remaining explanation appears once per screen | **PASS (13C scope)**, one exception recorded | § 14.1; C4 group (E8, E9, E23, E45, E48 gone; class-C lines kept); C3 New Arc test (E3, E7); E26 promo in the C2 tests | **E32 is kept** as a recorded conflict (C-G7). **Not 13C's:** E62's card line, E75's first line, the About "SETTINGS" card and two duplicated titles are 13D's. C4 as a whole is met only after 13D |
| C5 | Numeric tiles stack above 1.3× text; spoken labels start with the habit name ("Water, 3 of 8 glasses…"); no emoji is spoken | **PASS** | C5 group: "each card is read as one label that starts with the name…", "above 1.3× text a numeric card stacks its controls…"; emoji exclusion on the hero and celebration; device `50`–`52` | — |
| C6 | The habit edit sheet's stepper is one semantics node ("Daily goal, 8 glasses"), like the setup form's | **PASS** | "C6: the edit sheet's goal stepper is one node…"; device `11`, `95d` | — |
| C7 | The four spinners of § 2.28 are labelled | **PASS** | labelled in 13B; `test/app/design_system_source_test.dart` "DS6: every progress indicator is labelled for screen readers" still passes on the 13C tree (it scans all of `lib/`); 13C adds no spinner | — |
| C8 | Removing a habit in setup asks for confirmation (or offers Undo, if 13C proves the restore) | **PASS** (confirmation) | C8 group: "Cancel (or Back) keeps it; Remove removes only it, once…", "the dialog is labelled and its actions are 48 dp"; focus case in `phase13c_focus_test.dart`; device `75`, `75b`, `102`, `112`, `112b` (Escape) | Undo was not chosen (no restore proof needed) |
| C9 | Today's "This week" line opens the current week's review; Journey remembers Path / Calendar until the app is closed | **PASS** | C9 "This week" group (Day 1, settled days only, singular, new week, last week, late Seasonal join, scheduled versus active pause; activation through semantics); C9 Journey group (tabs, pushed screens, new session; past Arcs keep their own choice) | — |
| C10 | Summary links to Insights; its buttons follow DS2 | **PASS** | "C10: Summary links to Insights; its buttons are 48 or 56 dp"; device `80`–`82` | — |
| C11 | **No rule, stored value or tracking call changes**: domain and repository tests unchanged; Today's actions reach `HabitTrackingService` exactly as before (call-site review in the PR) | **PASS** | § 19; "C11: + / − and the check reach the tracking service as before; Undo still reverts"; no file under `test/domain`, `test/data` or `test/core` changed; `lib/domain`, `lib/data`, `lib/core` unchanged against `origin/main`, and in `lib/app` only the theme's motion tokens and page transitions (§ 23, § 27) | — |
| C12 | The layout sweep covers every changed screen; emulator check at 2× / 360 dp and landscape for Today, setup and Journey [device] | **PASS** | `test/integration/phase13c_layout_test.dart`: 19 scenes × 7 layouts (133 cases) and three guideline passes (§ 16); emulator `50`–`53c` (Today, Journey 2×), `100`–`105` (setup 2×), `55`, `56`, `106`–`108` (landscape); after F3 (§ 28.3): `phase13c_corrections_test.dart` "Habit Setup at 360 dp, 1× / 2×…", "Journey at 360 dp and 2× text: every chapter heading, title and status is in full…" (the lazily built chapter cards scrolled into view), and device `corrections/01`–`16` and `corrections/final/` (portrait and landscape, 1×, 2×, Bold text, high-contrast text; § 28.4) | widget-test exclusions in § 16 (app-bar titles; the Journey path's two-line labels; the Base Camp row in the test font, § 28.3), each confirmed on the device; in landscape the Journey path is a strip, so chapter cards are proved there by widget tests (§ 24 item 24) |
| C13 | The owner signs off the copy | **PENDING OWNER** | § 14.2 lists every new and changed string | not reviewed by the owner; not marked passed |

## 21. DS and X regression results

The 13B design-system tests run unchanged in the full suite (§ 22).

| # | Result | Evidence |
|---|---|---|
| DS1 | **PASS** | `design_system_theme_test.dart` DS1 (every on-pair ≥ 4.5:1, standard and high contrast); 13C changes no colour token |
| DS2 | **PASS** | `design_system_source_test.dart` DS2 (no button sizes itself outside the theme); Summary's buttons 48 / 56 dp (C10) |
| DS3 | **PASS** | `design_system_source_test.dart` DS3. It caught the first version of the Journey segment padding (`fromSTEB(12, 8, 16, 8)`, `horizontal: 4`), which now uses `WinterSpacing` tokens |
| DS4 | **PASS** | `design_system_components_test.dart` unchanged and passing; 13C uses the components on the core screens |
| DS5 | **PASS** | the 13B swaps remain; their screens' tests pass |
| DS6 | **PASS** | `design_system_source_test.dart` DS6: 0 unlabelled progress indicators in `lib/` |
| DS7 | **PASS** | `contextual_help_test.dart` unchanged and passing; 13C adds no help button |
| DS8 | **PASS** | the 13C sweep uses `test/support/layouts.dart` and `expectA11yGuidelines` (now with a `reason`, an additive parameter) |
| DS9 | **PASS** | `design_system_theme_test.dart` "DS2 and DS9" unchanged and passing |
| DS10 | **N/A as worded; regression part PASS** | DS10 required 13B to change no behaviour, copy or navigation; 13C changes copy and navigation by design. Its regression part holds: the full suite passes, every edited historical test is listed with its reason (§ 22), and none was edited for a private-widget rename |

| # | Result | Evidence and limits |
|---|---|---|
| X1 | **PASS** | tap-target and label guidelines on every 13C scene at 1×, 2× and high contrast (§ 16); every visible button ≥ 48 dp in all 133 sweep cases |
| X2 | **PASS** | text-contrast guideline in the same passes; R5 (§ 15); DS1 |
| X3 | **PASS** | the 7-layout sweep, with the § 16 exclusions confirmed on the device |
| X4 | **PASS** | every 13C scene settles under reduced motion (`pumpAndSettle` returns only when no frame is scheduled); the 12E2 / 12F reduced-motion tests pass. Framework transitions (menus, routes) are outside it, as recorded since 13B |
| X5 | **PASS (automated)**; device **NOT RUN** | semantics tests: name-first habit labels, no spoken emoji, the This week node, the mood choices' selected state, the trophy count. TalkBack swipe order on a device is not run (physical TalkBack not authorized) |
| X6 | **PASS** | DS6 |
| X7 | **PASS (automated)**; device rings **NOT RUN** | R1–R4 focus cases (§ 15), each also proving that focus moves nothing; Escape closes the More and Settings menus (C1) and the removal dialog (C8; on the device, `112b`). On the emulator, adb-injected Tab moves focus, but Flutter does not show focus highlights for Android virtual-keyboard events, so no ring was observed (§ 15) |
| X8 | **PASS** | emulator, gesture and 3-button navigation, portrait and landscape: `55`, `56`, `95*`, `106`–`110` |
| X9 | **PASS** | the sweep's high-contrast guideline pass; device `94`, `94b` with high-contrast text on |
| X10 | **N/A** | 13C adds no help; class-C lines are unchanged and still visible (C4 tests) |

## 22. Full automated test results

Run on the final tree (after the motion addendum, at `15d4ca3` plus the
documentation) with a local script, kept outside the repository, that
runs the CI steps in order. Results:

| Step | Result |
|---|---|
| `flutter pub get` | exit 0; `pubspec.yaml` and `pubspec.lock` unchanged |
| `dart format --set-exit-if-changed .` | 457 files, 0 changed |
| `flutter analyze` | **No issues found** |
| Completion sounds `--check` | exit 0 (6 files, unchanged) |
| `flutter test` (whole suite) | **2,913 passed, 0 failed, 0 skipped** (baseline `cec64f4`: 2,702; the 211 added are the four 13C files: 190 in the first three, 21 motion tests) |
| Design-system, layout, accessibility, domain, migration and backup, Focus Guard, Hydration Coach, setup, pause, restart, deletion, sharing and sound tests | inside the suite above, all passing |
| `flutter build apk --debug` | built |
| `flutter build apk --release` (CI fallback signing) | built, 68.5 MB (68.4 MB before the motion addendum) |
| JVM (`:app:testDebugUnitTest`) | **87 passed**, 0 failed, 0 errors, 0 skipped |
| Permission and component audit (release APK) | exactly the 7 expected permissions; 19 components (1 activity, 3 providers, 12 receivers, 3 services); nothing forbidden; Focus Guard provider not exported |
| R8 | WorkManager's `WorkDatabase_Impl`, `FocusGuardWorker` and `FocusGuardCheckProvider` constructors kept; the 6 sound assets present, all stored uncompressed (as before) |
| Badging | `com.nextrep.nextrep`, versionCode 4, versionName 1.3.0 |
| Invariants | schema 7; backup format 4; `version: 1.3.0+4`; `git diff --stat origin/main -- pubspec.yaml pubspec.lock android ios lib/domain lib/data lib/core` empty; in `lib/app` only `theme/winter_page_transitions.dart` (new), `theme/winter_theme.dart` and `theme/winter_tokens.dart` changed (motion addendum) |
| `flutter build ios --simulator --debug` | built (`Runner.app`) |

**New Phase 13C tests** (all passing):

| File | Tests | Covers |
|---|---|---|
| `test/features/phase13c_core_screens_test.dart` | 36 | C1–C11 behaviour, copy and navigation (§ 20) |
| `test/app/phase13c_focus_test.dart` | 18 | R1–R5 on rendered pixels; focus moves nothing (§ 15) |
| `test/integration/phase13c_layout_test.dart` | 136 | 19 scenes × 7 layouts, plus three guideline passes (§ 16) |
| `test/features/phase13c_motion_test.dart` | 21 | M1–M7 and the addendum's § 8 (§ 27.8) |
| `integration_test/phase13c_motion_performance_test.dart` | 1 (device, profile) | M9 frame timings; informational, not in `flutter test` (§ 27.5) |
| `test/features/phase13c_corrections_test.dart` | 21 | F1–F3 (§ 28); its results are in § 28.6 |

**Historical tests changed, and why.** No expectation was weakened, no
coverage removed, no timeout raised. Each change follows a copy or
navigation change this phase specifies (spec § 6), and each carries its
reason in the file.
The copy is still subject to the owner's sign-off (C13, PENDING OWNER);
if the owner changes a string, the matching expectation changes with it.
**The motion addendum changed no historical test.** Its first version
failed five (two in `phase10a_flow_test.dart`: a taller hero pushed a
button under the SnackBar; three in `phase10b_flow_test.dart`: a rolling
number duplicated the progress label, against 10B's "an ordinary +
updates the label in place"). Both were fixed in the implementation (the
milestone bar sits on the "Next" line; the pulse scales the label in
place), not in the tests.

| File | Change | Reason |
|---|---|---|
| `test/support/ui.dart` | `startFromSetup` taps "Review" and "Continue"; new helpers `openFromTodaySettings`, `chooseFromTodayMore` | setup labels renamed (§ 7); Reminders, Sound & Feedback, Focus Guard, Data & Backup and About moved into the Settings menu, Share progress, Edit habits and Pause into More (§ 5, § 13). The path and its three taps are unchanged |
| `test/support/a11y.dart` | `expectA11yGuidelines` takes an optional `reason` | additive, so a sweep names the failing scene; every existing call is unchanged |
| `test/support/review_app.dart` | optional `focusGuard` platform | additive, for the C2 Focus Guard states and the unsupported case |
| `arc_pause_flow_test.dart` | More is present while paused-later, without Pause Arc; Edit habits through More; the Focus Guard card renders nothing while off, Focus Guard is in Settings | F4 now asserts Pause Arc's absence in More instead of More's absence (More also holds Share and Edit habits); E26 promo removed from Today |
| `arc_pause_read_only_test.dart`, `phase4_flow_test.dart`, `phase7_lifecycle_test.dart` (3), `phase11b_hydration_flow_test.dart` | Reminders opened from the Settings menu | the header's Reminders button moved to the Settings menu |
| `completion_sound_stale_test.dart` | Reminders and Sound & Feedback from the Settings menu; the stale-sound push is still the tap on Reminders, with no frame pumped | same move; the test still pushes the route in the same frame as before |
| `sound_settings_test.dart` | opened from the Settings menu; "beside Reminders" is now the row under it (≤ 56 dp) instead of the next header button | Sound & Feedback moved with Reminders into the Settings menu |
| `arc_restart_flow_test.dart`, `phase2_flow_test.dart` (2), `phase3_flow_test.dart` | Edit habits through More | Edit habits moved from the habit list's header into More |
| `phase10b_flow_test.dart` | Share progress through More; the tap-target and label guidelines checked on the header with More | Share progress moved from the header into More; the sheet and previews are unchanged |
| `phase11c_focus_guard_flow_test.dart` | "off by default" expects no card content on Today; Focus Guard settings opened from the Settings menu while it is off | E26 promo removed from Today (class A); while on, the card still opens the settings and its states are unchanged |
| `phase11e_combined_flow_test.dart` | Focus Guard reached through the Settings menu; off again, Today shows no card content | same |
| `phase6_flow_test.dart` | "Review" instead of "Review & Start" in Habit Setup; E8's seasonal day lines absent from Habit Setup, E18 still shown on Confirm & Start; the hub's one "Review & Start" opens the review before the season with the reason under it; "Create your own" is above the templates (scroll direction); removal confirms first | setup labels (§ 7), E8 removed (class A), one Review path (C3), Add Habit order (§ 7), removal confirmation (C8) |
| `setup_control_flow_test.dart`, `setup_read_only_test.dart` | "Review & Start" and "Continue" replace "Start Challenge", "Review Setup" and "Continue to Start"; unavailable-start reasons asserted on the new buttons | one Review path from the hub (C3) and the renamed labels |
| `test/integration/setup_layout_test.dart` | expects "Review" | Habit Setup's primary label |
| `test/integration/phase12h_layout_test.dart` | three header actions (Settings, More) instead of Sound & Feedback's button | the Today header (C1) |
| `test/app/design_system_source_test.dart` (§ 28) | three exceptions removed (`habit_icon.dart`'s `SizedBox` `dimension` / `width` / `height: 46`) | F3 names the icon's size `HabitIcon.extent`, so the literals the scan excused are gone; the scan is stricter, not looser |
| `test/features/phase13c_motion_test.dart` (§ 28) | M5's reduced-motion check reads the painted `Transform` under each `PressFeedback` instead of `AnimatedScale.scale` | F2 makes `PressFeedback` paint its scale through a settling tween; the expectation (scale 1 under reduced motion while pressed) is the same, and it now reads the painted value rather than the target |
| `test/features/journey_ended_arc_test.dart` (§ 28) | its `_offsetOfDay` helper takes the row extents from `JourneyPath.layoutOf` (the path's own layout) instead of building `JourneyPathLayout` itself | F3 makes the chapter row's height follow its measured text; the helper's expectations (which day sits where after an Arc ends) are unchanged |

The four historical iOS integration smokes (`integration_test/phase3_smoke_test.dart`–`phase6_smoke_test.dart`)
are stale on `main` too and were not repaired (assigned to 13H).

## 23. Security and scope audit

| Check | Result | How |
|---|---|---|
| Trusted signing checkout | untouched | all work in `~/labs/NextRep-13C`, which has no `android/key.properties`; nothing read from or written to `~/labs/NextRep` |
| Signing | unchanged | the release APK is built with the CI fallback (debug) signing; no keystore, password or signing config read or changed |
| Version | `1.3.0+4` | `pubspec.yaml` unchanged |
| Database | schema **v7** | `lib/core` unchanged against `origin/main` |
| Backup | writer format **4**, readers 1–4 | `lib/domain`, `lib/data` unchanged |
| Achievements | **32** | `lib/domain` unchanged |
| Dependencies | none added; lockfile unchanged | `flutter pub get` leaves `pubspec.lock` and `pubspec.yaml` unchanged; the only imports added in `lib/` are of packages already used (`flutter`, `flutter_riverpod`, `go_router`) |
| Routes | none added | `lib/app/router` unchanged; the menus push existing routes |
| Motion layer (§ 27) | presentation only | no package added (Flutter's animation APIs); no timer added (`Timer(` only in `day_change.dart` and `celebration_overlay.dart`, as before); no new stored value; the XP chip reads the existing commit ledger; no sound plays on opening Today |
| Domain and repository rules | unchanged | `git diff origin/main -- lib/domain lib/data lib/core` is empty; in `lib/app` only `theme/` changed (motion tokens and curves, `WinterPageTransitionsBuilder`, the theme's `pageTransitionsTheme`; § 27); § 19 for Today's tracking calls |
| Android permissions | exactly the 7 expected | `aapt2 dump permissions` on the release APK against the expected list |
| Android components | 19: 1 activity, 3 providers, 12 receivers, 3 services | `aapt2 dump xmltree`; no accessibility, VPN, notification-listener or foreground service, WebView or widget component; Focus Guard's provider present and not exported |
| R8 | keep rules hold (WorkManager database, Focus Guard worker and provider constructors present) | `apkanalyzer` on the release APK |
| Native code, `android/`, `ios/` | unchanged | `git diff origin/main -- android ios` is empty |
| Network | no new network activity | no network code, package or permission added; the menus, the This week line and the redesigned screens read local state only |
| Stored data | nothing new stored or backed up | the Journey choice is memory only (C9); no preference or table added |
| Qualification entrypoint | never committed | `lib/main_qual.dart` was copied in for each profile build and deleted right after; absent from every commit (checked before the PR) |
| Screenshots and evidence | synthetic, outside the repository | `~/nextrep-qualification/phase13c/`; disposable AVD `NextRep13C_API36` with synthetic data; no personal backup, journal or usage history used |
| Devices | disposable emulator only | the owner's phone and personal emulators were not used |
| Widget work | none | no widget probe restored or rerun; no widget code |
| Published v1.3.0 | unchanged | `gh release view v1.3.0`: published 30 Nov 2026, not a draft; `NextRep-v1.3.0-android.apk` 68,142,073 bytes, SHA-256 `a7067597…7ec7f`, as recorded in 13E1; `refs/tags/v1.3.0` is still `e2a2442`, peeling to `bba684b` |
| Out of scope, not done | confirmed | no Settings hub or `/settings` route, no Focus Guard or Hydration redesign, no help migration, no Weekly Focus, no new tracking action, no reminder or scheduler change, no XP / streak / achievement / Perfect Day rule change, no predictive back |

## 24. Explicit limitations and deviations

1. **Completion Undo persists (C-G8).** The Undo SnackBar is given a 4 s
   duration, but it has an action, so Flutter's default `persist` keeps
   it until it is used, dismissed, replaced or the tab changes. This is
   unchanged from v1.3. The code comment that called it a "4 s window"
   is corrected, and a test pins the real behaviour (the Undo is still
   offered after 6 s). **No four-second automatic dismissal exists.**
2. **E32 kept.** Classified A, but in the active-habit edit sheet it is
   the only statement of the fact; removing it before 13D's help sheet
   would make the information unavailable (§ 14.1).
3. **No ChoiceCard on New Arc or Share.** Both keep their own cards: New
   Arc's has a status chip, an unavailable state, a reuse preview and a
   busy state; Share's privacy and selection semantics must stay
   identical. Both use the 13B tokens and ring on focus.
4. **Achievements unchanged** apart from the trophy's spoken count: the
   screen already used the 13B components after 13B; no card change was
   needed.
5. **Weekly Review** changes only by R2 and the Today entry (§ 10).
6. **R1 is partly 13D:** the settings screens' list tiles (§ 15).
7. **R5 against the bare scene:** 3.68:1 measured; 2.68:1 computed against
   `skyHorizon` alone, where the marker's own disc borders the edge
   (§ 15).
8. **Journey path labels are capped at two lines.** The rows have fixed
   heights, so a label and its milestone each wrap to at most two lines.
   On the emulator at 360 dp and 2× text every label fits (§ 16). The
   square widget-test font needs more lines, so the 13C layout sweep
   leaves only those two-line labels out of its clip check, with that
   reason in the test. The 12H sweep set the same precedent for app-bar
   titles.
9. **Focus Guard while off** is reached through the Settings menu and
   Arc History. Today no longer advertises it; the promotional content
   moves to the 13D hub.
10. **The interim Settings menu is temporary** (§ 13): 13D replaces it.
11. **Not run:** physical TalkBack (not authorized); the four historical
    iOS integration smokes stay stale (not repaired in this phase, as
    instructed). Screenshots do not prove animation timing or TalkBack
    behaviour.
12. **Emulator stability.** During the baseline capture the disposable
    emulator's `system_server` crashed under host load. Its images from
    that point were discarded (kept apart under
    `before-invalid/`) and re-captured after a restart (§ 17).
13. **This week reloads with the Arc.** The line reads the Weekly Review
    model, which reloads whenever the Arc changes, so each + / − / check
    on Today also re-reads the Arc's history (at most 92 days, in
    process). The Journey tab's model already does the same while that
    tab is open. A cheaper read would need a new provider; it is not
    worth the risk in this phase.
14. **13B's settings rows have the same ring defect.** `SettingsRow`
    and its switch variant (`lib/shared/widgets/settings_rows.dart`) pass
    the ring as the tile's `shape`, which grows the row by 4 dp when it
    gains focus. No screen uses them yet; 13D adopts them, so the fix
    (`WinterRingOverlay`) is handed to 13D (§ 25).
15. **Fixed in § 28 (F3), was pre-existing: a long one-word habit name
    broke mid-word in a Habit Setup tile** at 360 dp, even at 1×
    ("Meditatio / n"), as in v1.3. A tile now keeps its v1.3 one-row
    arrangement only when its longest word fits beside the menu and
    switch; otherwise the name takes the row and the menu and switch sit
    under it. **Deviation:** tiles in one list can therefore differ in
    arrangement (a short name on one row, a long one on two); handle,
    order, labels, targets and focus are the same in both.
16. **Fixed in § 28 (F3), was pre-existing: the Journey chapter card's
    heading was one line with an ellipsis**, so at 2× text "CHAPTER 2 ·
    DAYS 15–30" read "CHAPTER 2 · …". The heading, title and status now
    wrap in full and the chapter row's height is measured from them; at
    1× where the heading fits the row is v1.3's 104 dp.
17. **Device keyboard rings: NOT RUN.** adb-injected keys don't switch
    Flutter to keyboard highlight mode, and no physical keyboard was
    used (§ 15). The rings are verified on rendered pixels in widget
    tests.
18. **Motion: no physical-device performance qualification.** Frame
    timings and cold launch were measured on a disposable API 36
    emulator in profile mode (§ 27.5), which renders through Impeller's
    OpenGLES backend on the host GPU. They compare the trees under the
    same conditions; they do not predict a phone's frame rate. In the
    final tree's first run the first reveal had two long raster frames
    (246 and 172 ms) that three later runs did not show; a one-time
    first-use cost is the likely cause, not proved.
19. **Motion: recordings are evidence of behaviour, not timing.** The
    screen recordings (§ 27.6) show what moves and when, at the
    recorder's frame rate on an emulator. Durations are asserted in
    tests, not measured from video.
20. **Motion deferrals** (§ 27.7): a milestone celebration (needs a
    stored "shown" mark), a "welcome back" moment (new copy and feature)
    and a Journey trail tween.
21. **Test-font Base Camp row** (§ 28.3). In the widget-test font (square
    glyphs, far wider than Roboto) the Journey path's Base Camp row
    overflows its fixed 112 dp at 2× text. The F3 test filters only that
    row's overflow report, with the reason in the test; on the emulator
    at 360 dp and 2× it fits (`corrections/13-journey-2x-basecamp.png`).
    Likewise, at 2× in the test font "Meditation" is wider than the
    whole tile, so that test accepts a word wider than its line; Roboto
    on the device keeps it whole (`corrections/03`–`05`).
22. **Reduced motion turned on mid-effect: Flutter's short implicit
    animations finish their run** (§ 28.2). The app's own controllers
    and tween builders settle at once; the remaining ≤ 300 ms built-in
    transitions (`AnimatedSwitcher`, `AnimatedContainer`, `AnimatedSize`,
    `AnimatedOpacity`, the SnackBar's entrance, ink splashes) keep the
    duration they started with and end within it. Nothing replays and no
    ticker outlives them.
23. **F1 clears, it does not reverse.** A revoked "+XP" chip disappears
    at once (no reverse animation), as under reduced motion; the level
    bar and XP count roll back to the saved value as before.
24. **Pre-existing: in landscape the Journey path is a strip.** On a
    360 dp-tall landscape screen the header (up to half the height) and
    the Path / Calendar switch leave the path about 60 dp, so no chapter
    card is ever seen whole there (`final/land-journey-*`, and
    `after/56` before the corrections). Unchanged since v1.3 and not
    part of F3: F3's chapter cards are proved in landscape by widget
    tests (§ 28.3, § 28.4). A landscape arrangement of the Journey
    header is a design decision for the owner (§ 25).
25. **Bold text is checked on the device only.** The widget-test font's
    bold glyphs are as wide as its regular ones, so the bold measurement
    (§ 28.3) is verified on the emulator (`final/*-bold-*`), not by a
    failing-without-it widget test.

## 25. Phase 13D handoff

- Replace the interim Settings menu with the `/settings` hub, then
  consolidate the settings entry points kept in 13C (Journal's Reminders
  shortcut, Arc History's icons, the saved-setup hub's links, Summary's
  About link).
- Move the Focus Guard promotional content into the hub; remove Focus
  Guard's "How it works" card (E63) per spec § 5.4.
- The class-B help migrations: E10, E13, E14 (2nd sentence), E31, E38
  (2nd sentence), E41, E42, E43, E47, E63.
- Resolve E32 inside "About editing habits".
- The remaining class-A items: E62's card line, E75's first line, the
  About "SETTINGS" card and the two duplicated titles.
- R1 for the settings screens' list tiles (`control_contrast_test.dart`
  pins the gap).
- Observed, not assigned (owner to decide): the Journey path keeps
  only about 60 dp in landscape under its header and view switch
  (§ 24 item 24), unchanged since v1.3.
- Before adopting 13B's `SettingsRow` family, draw its ring with
  `WinterRingOverlay` instead of the tile's `shape` (which grows the row
  by 4 dp on focus), and add its rows to a "focus moves nothing" check
  like `phase13c_focus_test.dart`'s.
- The Focus Guard and Hydration Coach settings redesigns (spec § 7.4,
  § 7.6).
- C-G8, if the owner chooses a true four-second timeout: a separate,
  tested change.

## 26. Gate 13C owner decisions

None of these is approved; each awaits the owner.

| # | Decision | Implementation | Evidence | Risk | Recommendation | Status |
|---|---|---|---|---|---|---|
| C-G1 | Overall core-screen visual direction | 13B components on every core screen; habits first; fewer simultaneous actions (§ 4) | before / after contact sheets (§ 17) | low: presentation only; C11 holds | approve | PENDING OWNER |
| C-G2 | Today header and More menu | three actions; More = Share, Edit habits, Pause when offered (§ 5) | C1 tests; `after/04`, `after/05`, `after/50–52` | low: every destination unchanged; one more tap for Share and Edit habits | approve | PENDING OWNER |
| C-G3 | Habit card layout and typography | name-first labels, stacked controls above 1.3×, emoji not spoken (§ 6) | C5 tests; `after/01–03`, `after/50–52` | low: actions identical (§ 19) | approve | PENDING OWNER |
| C-G4 | Setup labels and removal confirmation | Review / Review & Start / Continue; "Remove {habit}?" (§ 7, § 8) | C3, C8 tests; `after/70–79` | low: Confirm & Start is still the only start; five taps | approve | PENDING OWNER |
| C-G5 | Weekly Review shortcut | Today's This week line opens the current week's review (§ 5) | C9 tests | low: read-only, one read model | approve | PENDING OWNER |
| C-G6 | Journey session-local selection | in-memory provider; resets on a new app session (§ 9) | C9 tests | none: nothing stored | approve | PENDING OWNER |
| C-G7 | Core-screen copy removals | E3 (2nd), E7, E8, E9, E23 (2nd), E26 promo, E45, E48 removed; E32 kept as a conflict (§ 14) | C4 tests; copy table | low: no class-C item touched | approve the removals; decide E32 in 13D | PENDING OWNER |
| C-G8 | Completion Undo: persist, or a true 4 s timeout | unchanged: it persists until used, dismissed, replaced or the tab changes (§ 24) | the C11 test pins it (still offered after 6 s) | persisting: a stale Undo can stay up; a timeout: an Undo can vanish before a slow user reaches it (an accessibility cost) | keep persistent Undo for v1.4; revisit only with a timeout long enough for accessibility | PENDING OWNER |
| C-G9 | Accessibility closure and 13D obligations | R1 (13C part)–R5 closed; R1's settings tiles to 13D (§ 15) | `phase13c_focus_test.dart`, the layout sweep, the device checks (§ 16); the corrections' findings (§ 28.7) | medium until 13D closes R1 | accept 13C's part; carry R1 (settings) to 13D | PENDING OWNER |
| C-G10 | Interim Settings navigation and its replacement | a gear menu of the existing routes, no new route (§ 13) | C1 tests; `after/05` | low: temporary; every old entry point kept | approve until 13D's hub | PENDING OWNER |
| C-G11 | Authorization to proceed to Phase 13D | — | this record, the PR and its CI | — | proceed after the owner reviews C13, M10 and the decisions above | PENDING OWNER |
| C-G12 | Motion and emotional-engagement layer (M10) | Today's reveal, completion feedback, "+XP" on awards, celebration bursts, milestone bar, Journey fade, reduced-motion page transitions (§ 27) | M1–M7 tests and the F1–F3 corrections (§ 28); recordings (§ 27.6, § 28.4); frame timings (§ 27.5, § 28.5) | low: presentation only, after the save, off under reduced motion (also when turned on mid-effect); a revoked award's chip is cleared; two long first-run frames seen once on the emulator (§ 27.5) | review the recordings (and, if wished, a build); approve or ask for changes | PENDING OWNER |

## 27. Motion and emotional engagement (addendum)

The owner extended Phase 13C with a motion and emotional-engagement
layer, so that the daily loop (anticipation → action → accomplishment →
progression → reflection → return) feels alive and rewarding without
noise. It is presentation only: every effect reads state the app already
persists, after the write has succeeded. No rule, award, achievement,
celebration trigger, stored value, dependency, permission or version
changes.

### 27.1 Audit of the motion before this addendum

State at `af673d2` (the 13C head before the addendum), and what changed.

| Area | Before | Verdict | Now |
|---|---|---|---|
| Mountain scene | Static layers repaint only when the stage changes; ambient snow and aurora drift on one 24 s ticker that stops under reduced motion, in the background, on a hidden tab or under a route; the light warms smoothly (600 ms) after each saved change and fully on a Perfect Day; Summary draws the walked trail once | implemented; one refinement | Today's walked trail draws itself up to today once per app session, as part of Today's reveal (Summary's existing `trailReveal`). The ambient loop is unchanged (not new, not extended) |
| Today opening | Content appeared at once | missing | A one-off reveal: the hero rises in (450 ms), the trail draws, the habits follow 150 ms later (600 ms in all). Once per app session; never on a tab change, a resume, a refresh or a provider update; no sound; nothing waits for it |
| Habit completion | The check icon cross-faded (150 ms); a completed card's border and glow eased in (300 ms); the card's progress bar tweened (300 ms); switching Normal / Minimum eased the target label; the completion sound and haptic play per the Sound & Feedback setting | implemented; refined | Press feedback (100 ms, 0.97 scale) on binary cards and + / −; the check draws (ring fills, tick strokes, 300 ms; 150 ms back on Undo); the card takes a faint wash of its accent (8 %); the numeric line swells on + and dips on − (300 ms, in place); the Water / numeric badge fills bottom-up (400 ms). All after the save |
| XP | The level bar and the XP count rolled to the saved value (300 ms) | implemented; one addition | A "+15 XP" chip rises from the card that earned it (900 ms), only when the commit's XP ledger granted that habit XP. A step that doesn't complete, a decrement and an Undo show none |
| Level up, Perfect Day, achievements | Queued celebration cards from the commit, one at a time, fading and scaling in (0.94 → 1, 300 ms), held 3.2 s or until tapped, with their haptics; the screen stays usable | implemented; refined | Cards scale in from 0.92 with a slight overshoot (`easeOutBack`) and show a one-off burst behind the heading (a glow and 14 snow crystals, 900 ms, fixed pattern), so they read differently from a habit's own check. The eligibility, queue, hold, haptics and sounds are unchanged |
| Milestones | Today names the next milestone ("Next: …"); Journey's milestone flags light (600 ms) when reached | implemented; one addition; one deferral | A short bar beside "Next: …" shows how much of the climb from the last milestone is done (tweened, not spoken: the words already say it). A milestone celebration would need a persisted "already shown" mark (a database change): deferred |
| Journey | Markers change state with a 300 ms tween; the current day has its own marker; the path opens centred on today; Path / Calendar switched instantly | implemented; refined | The chosen view fades in (300 ms); a tappable marker gives press feedback (0.92). No scroll moves after opening |
| Page transitions | The platform default, also under reduced motion | needs refinement | The same default builder on every platform, but under reduced motion a pushed page appears in place (`WinterPageTransitionsBuilder`). Predictive back stays off |
| Sound and haptics | `CompletionFeedback` (sound themes, setting, eligibility), `Haptics` | implemented; unchanged | Nothing new plays; no sound on opening Today (12G's "launching, refreshing and crossing midnight on completed habits play nothing" still passes on this tree) |
| Reduced motion | `WinterMotion` zeroes every duration when the platform disables animations; the ambient loop stops | implemented; extended | Every new effect checks the same switch: no reveal, no burst, no "+XP" rise, no press scale, no pulse; checks, fills and bars jump to their state; pages open in place |
| Curves | 13 `Curves.*` literals in screens | needs refinement | `WinterCurves` (enter, exit, move, emphasized, gentle); screens use only the tokens (M1 source scan) |

### 27.2 Shared motion system

`lib/app/theme/winter_tokens.dart` gains durations and curves; the
existing ones are unchanged. Every new effect takes its timing from
here, through `context.motion` (which zeroes durations under reduced
motion) or `WinterDurations`.

| Token | Value | Guidance range | Used by |
|---|---|---|---|
| `press` (new) | 100 ms | 80–120 | `PressFeedback` |
| `micro` | 150 ms (13B, unchanged) | 150–250 (small state) | the check undrawing |
| `standard` | 300 ms (13B, unchanged) | 250–450 progress; just above the 150–250 for small state changes | check draw, wash, pulse, bars, ring, level bar, Journey fade, markers: the new effects keep the existing bars' and borders' timing |
| `progress` (new) | 400 ms | 250–450 | badge fill |
| `entrance` (new) | 450 ms (+ `entranceStagger` 150 ms) | 300–500 | Today's reveal |
| `celebration` | 600 ms (13B, unchanged) | 600–1,200 | scene light, milestone flags, hero container |
| `reward` (new) | 900 ms | 600–1,200 | "+XP" rise, celebration burst |
| `WinterCurves` (new) | `enter` easeOutCubic, `exit` easeInCubic, `move` easeInOutCubic, `emphasized` easeOutBack, `gentle` easeOut | — | every animated widget |

New reusable widgets: `PressFeedback`, `DrawnCheck`, `ValuePulse`
(`lib/shared/widgets/`), `HabitIcon.fill` and `WinterCard`'s animated
wash; `TodayEntrance` / `EntranceReveal`, `XpGainFloat`
(`lib/features/today/`); `CelebrationBurst`
(`lib/features/celebration/`); `WinterPageTransitionsBuilder`
(`lib/app/theme/`). Flutter's built-in animation APIs only; no package
added.

### 27.3 Guarantees and how they hold

- **No success before the save.** Today's controller still writes
  first (serial queue → commit → reload) and the screen redraws from the
  reloaded state. The check, wash, fill, pulse and "+XP" all animate
  from one saved value to the next; nothing is optimistic. A failed
  save leaves them untouched (M6). When a later commit revokes the
  award (Undo, or a decrement below the target), the chip of that habit
  is cleared at once; a failed Undo revokes nothing (§ 28.1).
- **Rewards only for real events.** "+XP" reads the commit's XP ledger
  (`LedgerChange.granted`, reason `habitCompleted`) for the habit tapped;
  the burst is part of the existing celebration cards, which are queued
  from the commit as before. No new award, celebration or trigger.
- **No replay.** The reveal is remembered in memory for the app
  session; the burst plays once per card; a card's check starts drawn
  (and a badge full) when the day is opened already done; implicit
  tweens don't animate on their first build. A relaunch opens Today
  with its reveal again (a new session) but replays no reward.
- **Nothing blocks.** Every effect is decoration over a widget that is
  laid out, hit-testable and in the semantics tree from its first frame
  (`alwaysIncludeSemantics`, `IgnorePointer` on overlays). No timer is
  added; every controller stops when its effect ends.
- **Reduced motion.** When the platform disables animations, every
  duration is zero and every decorative effect is skipped: state appears
  at once, all information (labels, values, cards, XP in the level bar)
  is the same. Turned on while an effect runs, the app's own effects
  jump to their final state and stop; turned off again, nothing replays
  (§ 28.2).

### 27.4 Supportive presentation (§ 8 of the addendum)

No message, state or notification was added; the only new visible text
is the "+15 XP" chip (§ 14.2). The Minimum Day, paused and
missed states keep their calm 13C presentation (recovery tint, neutral
colours). A test pins that no day state uses the danger colour and that
the single-quoted strings under `lib/features` and `lib/shared` contain
no guilt, urgency or streak-loss wording ("don't break", "lose your
streak", "last chance", "hurry", "you failed", "shame", …). One existing line,
"Keep your streaks alive with a Minimum Day." (`minimum_day.dart`), is
flagged for the owner: it mentions streaks, as an option rather than a
threat; it is unchanged.

### 27.5 Performance (M9)

**Environment.** The disposable AVD `NextRep13CM_API36` (API 36, Google
APIs, 1080 × 2400 at 480 dpi, `-gpu host`), emulator-5572, on a shared
Apple-silicon host (load average 3–5 during the runs). Flutter renders
through Impeller's **OpenGLES** backend there (logged at start), whose
GL calls run on the host GPU. Both trees were built in **profile** mode
with the same toolchain. The baseline is `af673d2` (13C before the
addendum), in a temporary worktree removed afterwards.

**Frame timings.** `integration_test/phase13c_motion_performance_test.dart`
(§ 22) ran three times per tree, alternating final and baseline. Each
flow is the same on both trees. The four flows (3 fresh openings of
Today; logging every habit to a Perfect Day three times; Journey's
Path / Calendar switch and a fling; Today flung down and up) are
described in the file. Raw output: `~/nextrep-qualification/phase13c/motion/perf/`.

| Flow | Tree | Runs | Frames (per run) | Build avg / p90 / p99 / worst (ms) | Raster avg / p90 / p99 / worst (ms) | Build > 16.7 ms | Raster > 16.7 ms | Frames > 100 ms total |
|---|---|---|---|---|---|---|---|---|
| `open_today` | baseline | 3 | 41/42/41 | 1.86 / 7.74 / 18.52 / 21.1 | 15.51 / 18.28 / 58.54 / 72.0 | 2 (1.6 %) | 72 (58.1 %) | 0 |
| `open_today` | final | 3 | 138/144/146 | 1.07 / 1.93 / 9.98 / 22.3 | 15.60 / 17.80 / 50.99 / 245.6 | 2 (0.5 %) | 257 (60.0 %) | 2 |
| `log_habits` | baseline | 3 | 2409/2411/2405 | 0.92 / 1.59 / 3.24 / 28.4 | 3.88 / 16.08 / 18.09 / 32.7 | 2 (0.0 %) | 750 (10.4 %) | 0 |
| `log_habits` | final | 3 | 2696/2684/2701 | 0.88 / 1.56 / 3.17 / 39.4 | 4.61 / 16.44 / 18.40 / 83.3 | 1 (0.0 %) | 1111 (13.7 %) | 0 |
| `journey` | baseline | 3 | 406/443/441 | 0.54 / 0.83 / 3.86 / 29.8 | 16.14 / 17.79 / 20.62 / 61.4 | 1 (0.1 %) | 943 (73.1 %) | 0 |
| `journey` | final | 3 | 444/442/443 | 0.53 / 0.82 / 3.38 / 16.3 | 11.92 / 17.51 / 20.59 / 23.8 | 1 (0.1 %) | 679 (51.1 %) | 0 |
| `scroll_today` | baseline | 3 | 367/369/369 | 0.41 / 0.98 / 1.55 / 2.9 | 16.28 / 18.17 / 23.04 / 37.5 | 0 (0.0 %) | 804 (72.8 %) | 0 |
| `scroll_today` | final | 3 | 369/366/367 | 0.25 / 0.40 / 0.73 / 1.6 | 16.58 / 18.37 / 22.97 / 42.0 | 0 (0.0 %) | 786 (71.3 %) | 0 |

Runs 1–3 of the final tree were at `9f56162`. **Run 4, on the final head
after the "+XP" chip fix (`15d4ca3`):** opening Today 149 frames, build
p99 10.8 ms, raster p99 21.8 ms and worst 45.0 ms; logging 2,692 frames,
raster worst 47.2 ms; Journey 440 frames, worst 49.1 ms; scrolling 369
frames, worst 34.2 ms; 2 of 3,650 frames over the build budget; no frame
over 100 ms.

Reading the table:

- **Build (UI thread) time: averages, p90 and p99 unchanged or lower**
  (averages 0.25–1.9 ms; p99 at most 18.5 ms on either tree). Single
  worst frames vary from run to run (logging: 39.4 ms final, 28.4 ms
  baseline). Frames over the 16.7 ms budget: 5 of 9,744 on the baseline,
  4 of 10,940 on the final tree (three runs each).
- **Raster time on this emulator sits near the 16.7 ms budget for any
  full-screen frame**, on both trees, even for plain scrolling (about 72 %
  of scroll frames "over budget" on both). The over-budget counts
  are therefore dominated by the emulator's host-GPU path rather than
  the app's work; between the trees they move within noise (Journey 73 % → 51 %, logging
  10 % → 14 %, the latter with about 285 more animated frames per run).
- **More frames, by design**: opening Today renders about 100 more
  frames per run (the 600 ms reveal, three times) and logging about 285
  more (the check, wash, pulse, fill and "+XP" rise). Nothing animates
  after a flow settles (M7).
- **One observation not reproduced**: in the final tree's first run,
  the first opening of Today had two long raster frames (246 ms and
  172 ms, frames 4 and 7, at the start of the reveal). The three later
  runs' worst first-opening frames were 69, 55 and 45 ms, in line with the
  baseline's 49–72 ms. It is consistent with a one-time cost of building
  the GL pipelines for the reveal's fade the first time they are used on
  the host, but that cause is inferred, not proved. On a phone, a
  similar first-use cost could show as one hitch on the first reveal
  after install; this is not measured (no physical device).

**Cold launch.** Profile builds of both trees with the temporary
qualification entrypoint (never committed; the same synthetic Day 19
Arc), measured with `am start -W` after `am force-stop` and 3 s idle.
The two APKs were installed alternately over the same data (final,
baseline, final, baseline), with one discarded warm-up launch after each
install and 8 measured launches per block:

| Tree | Launches | TotalTime median | mean (SD) | min–max |
|---|---|---|---|---|
| baseline `af673d2` | 16 | 742.5 ms | 756 ms (42) | 706–849 ms |
| final | 16 | 740 ms | 750 ms (44) | 686–870 ms |

No difference beyond run-to-run noise. `TotalTime` ends at the app's
first frame; Today's reveal starts after the day has loaded, so it adds
nothing to this number. Raw: `~/nextrep-qualification/phase13c/motion/cold-launch.txt`.

**Not measured:** physical-device frame rate or launch time (not
authorized; the emulator numbers don't predict them); garbage
collection counts (`watchPerformance` needs the app to connect to its own
VM service, which the emulator refused); the ambient snow and aurora
(off in the frame-timing runs on both trees, as in widget tests; their
code is unchanged).

**Verdict (M9):** no unacceptable regression observed in the qualified
environment: the UI thread does no more work per frame on average, raster time is
unchanged within noise, and the added frames are the intended,
short-lived animations. The two long frames of the first run, not seen
again, are recorded above and in § 24.

### 27.6 Recordings (M8)

Screen recordings of the final build on the same emulator, synthetic
data only, under `~/nextrep-qualification/phase13c/motion/` (its
`README.md` lists them; `frames/` holds contact sheets of extracted
frames):

| Recording | Shows |
|---|---|
| `01-today-open-reveal.mp4` | cold start: splash, then Today's one-off reveal |
| `02-habit-feedback.mp4` | + / − swell and dip with the badge fill; Workout reaching its target (check, wash, "+15 XP"); No Junk Food reverted (no "+XP") and completed again; SnackBar Undo |
| `03-perfect-day-level-up.mp4` | the completion that makes a Perfect Day and crosses Level 6: "+15 XP", then the combined card with its burst |
| `04-first-achievement.mp4` | Day 1's first completion: "+15 XP" and the First Rep card with its burst |
| `05-journey.mp4` | Calendar and Path fading in; a past Minimum Day's sheet; back on Today, no replayed reveal |
| `06-reduced-motion.mp4` | system animation scales at 0: Today at once, Weekly Review in place, the card without a burst and no "+XP", Journey switching in place |
| `07-minimum-day.mp4`, `08-paused-arc.mp4` | cold starts on a Minimum Day and on a paused Arc |
| `corrections/motion/09-f1-undo-mid-rise.mp4` | F1: Undo while "+15 XP" rises clears the chip in the frame the Undo is saved; a later completion rises in full (§ 28.4) |
| `corrections/motion/10-f2-reduced-motion-mid-effect.mp4` | F2: the system animation scales set to 0 while the chip rises: the chip goes, the check and wash are final; then + under reduced motion (§ 28.4) |

**Found and fixed from the recordings.** In the first take of the
habit-feedback clip the "+XP" chip rose 32 dp above its card and, on the
first card, briefly covered the section header's "N of 5 done". It now
rises 12 dp, from just inside the card to across its top edge, ending
4 dp above it (the gap to the content above is 8 dp); a test pins that
bound (it failed against the old rise). `01` was recorded before this
fix and shows no chip; the others after it.

The recordings show what moves and in what order, not exact timing
(the recorder's frame rate; an emulator). The device state after each
clip was read back through the accessibility tree (for example 1,275 →
1,290 XP for one completion; 1,260 XP and Level 6 after the Perfect
Day).

### 27.7 Deferred

- A milestone celebration (Day 7, 14, …): needs a persisted "shown"
  mark so it never repeats, which is a database change.
- A "welcome back" moment after missed days: new copy and a new feature.
- Extending the Journey trail with a tween when a day is completed: rare
  (the user is on Today when it happens) and needs the path's layout to
  animate.

### 27.8 M1–M10 acceptance matrix

Test names are from `test/features/phase13c_motion_test.dart` unless
another file is named.

| # | Criterion | Result | Evidence | Limitations |
|---|---|---|---|---|
| M1 | Shared motion behavior is consistent across changed screens | **PASS** | "the new tokens follow the motion guidance"; "WinterMotion zeroes every duration and stops decorative motion when the platform asks"; "screens take their curves and durations from the tokens" (a source scan: no `Curves.*` outside the tokens, every `duration:` from `context.motion`, `WinterDurations` or a value derived from them, except the two SnackBars' display times); "every platform keeps its default page transition" | durations are design choices within or next to the addendum's ranges (§ 27.2), not measured perception |
| M2 | Habit completion and numeric progress give meaningful feedback without changing tracking | **PASS** | "a saved completion draws the check and washes the card; Undo clears both and stores the revert"; "+ updates the line in place with a swell and fills the badge; − dips it; the stored value is as without motion"; "a completed card keeps every text colour readable on its wash (4.5:1 or more)"; C11's tracking call-site test and § 19 unchanged; Phase 10B "an ordinary + updates the label in place" passes | — |
| M3 | XP, milestone, level-up and achievement effects occur only for their actual events | **PASS** | "\"+15 XP\" rises only from a completion that granted XP; a step, a decrement and an Undo show none"; F1 (§ 28.1): a revoked award clears its own chip mid-rise, other habits' chips stay, a failed Undo clears nothing, the notifier reads only the ledger; "a Perfect Day gets its card and burst; an ordinary completion gets neither"; the celebration tests of Phases 2, 3, 7, 10B and 10C unchanged and passing | no milestone celebration exists (deferred, § 27.7); the milestone bar shows saved progress only |
| M4 | Rebuilding, navigating, resuming or opening historical data never duplicates a celebration | **PASS** | "after a Perfect Day: tabs, a resume, a relaunch and past days replay nothing"; "opening a day that is already done draws its checks and fills as they are, with no reveal of rewards"; "Today's reveal plays once per app session: not again on a tab change, a refresh or a provider update"; 12G "launching, refreshing and crossing midnight on completed habits play nothing" | a new app session plays Today's reveal again (by design: it is not a reward) |
| M5 | Reduced motion is verified by automated tests | **PASS** | F2 (§ 28.2): reduced motion turned on mid-effect for Today's reveal, a completion (check, wash, badge, pulse, "+XP"), a celebration burst and Journey's view fade, then off again with no replay; "Today: no reveal, checks and lines change at once, no \"+XP\" rise, no press feedback; nothing keeps ticking"; "a celebration appears without its burst; Journey switches views and a page opens in place"; M1's "WinterMotion zeroes every duration…"; the earlier reduced-motion tests (`winter_scene_test.dart`, `phase3`, `phase7_accessibility`, `phase10b`, `phase11b_hydration`, `weekly_review_screen`, `arc_calendar`) unchanged and passing | also observed on the emulator with the system animation scales at 0 (`06-reduced-motion.mp4`) |
| M6 | Rapid taps, Undo, decrement and failed operations stay correct while animations run | **PASS** | F1's Undo (card and SnackBar), decrement and failed-Undo tests, each while the 900 ms chip is still rising (§ 28.1); "rapid + and − taps mid-animation are all applied in order"; "Undo tapped while the check is still drawing reverts it"; "a failed save shows its message and no success: no check, no wash, no \"+XP\""; the earlier rapid-tap tests (`phase10a`, `phase10b`, `day_one_flow`, `completion_sound_flow`) unchanged and passing | — |
| M7 | No animation blocks navigation, delays logging or adds background activity | **PASS** | "taps work during Today's reveal and a celebration" (a tap on This week opens the review mid-reveal; the Journey tab opens under a bursting card); "once Today settles nothing animates, and no timer was added" (no ticker active after settling; `Timer` only in the two files that had it); the ambient loop's existing stop conditions unchanged | — |
| M8 | Visual motion evidence through sanitized recordings or equivalent | **PASS** | eight sanitized recordings and their frame sheets (§ 27.6); the device state read back after each; two more for F1 and F2 on the corrections build (§ 28.4) | emulator recordings; behaviour and order, not timing; no physical device |
| M9 | No unacceptable rendering-performance regression in the qualified environment | **PASS** (emulator) | § 27.5: profile frame timings, three runs per tree plus one on the final head; cold launch, 16 launches per tree | disposable emulator only (Impeller OpenGLES on the host GPU); two long frames in the first run, not reproduced in three later runs; no physical-device qualification |
| M10 | Owner signs off the motion and emotional-engagement experience | **PENDING OWNER** | §§ 27.1–27.7, the recordings (§ 27.6) | not reviewed by the owner; not marked passed |

## 28. Final motion and layout corrections (F1–F3)

A final review of PR #37 at `49356ea` found three defects. Each is fixed
here without redesigning the motion system and without any domain,
tracking, XP, persistence, schema, dependency or version change
(`git diff --stat 49356ea -- lib/domain lib/data lib/core lib/app
pubspec.yaml pubspec.lock android ios` is empty). The deferrals of
§ 27.7 stay deferred.

| Commit | Change |
|---|---|
| `0cad63e` | F1: cancel the "+XP" chip when its award is revoked |
| `84deaf9` | F2: settle running animations when reduced motion turns on |
| `828b2aa` | F3: give setup names and chapter headings the room they need |
| `45065d8` | the 16 regression tests (`test/features/phase13c_corrections_test.dart`) |
| `11415bf` | F3: show chapter titles and status lines in full (found on the device while qualifying F3) |
| `ebdde72` | this record (first version) |
| `a8194ec` | F2: press feedback settles too (the follow-up brief's "press-scale effects return to normal") |
| `ce2724f` | tests: press feedback mid-press and mid-spring-back; custom multi-word and long single-word names; Move up / Move down on every tile |
| `b20c352` | F3: names and chapter text are measured in bold when Android's Bold text is on (found while extending the tests) |
| `4305af9` | tests: Bold text and landscape layouts for the setup tiles and chapter cards |
| `b38f4d3` | tests: `isSemantics` instead of the deprecated `containsSemantics` |

**Controller audit (F2).** Every `AnimationController` in `lib/`:
`TodayEntrance` (whose controller `EntranceReveal` reads), `XpGainFloat`,
`DrawnCheck`, `ValuePulse`, `CelebrationBurst`, Journey's
`_FadeInWhenShown` (all settled by the mixin below) and the scene's
ambient loop in `winter_scene.dart` (unchanged: it re-checks reduced
motion on every build and stops at once). Every `TweenAnimationBuilder`
(10 files) is replaced by the settling one, and `PressFeedback`'s
`AnimatedScale` too. What remains are Flutter's own short implicit
transitions (§ 24 item 22).

### 28.1 F1: a revoked award cancels its "+XP"

**Defect.** The chip read only the commit's granted XP. An Undo or a
decrement that revoked the award while the 900 ms rise was still
playing left "+15 XP" rising over a card that no longer had it.

**Fix** (`lib/features/today/xp_gain.dart`, `today_screen.dart`). Today
already passes each **successful** commit's ledger change to the chip
notifier (it runs only on `ActionSuccess`). The notifier, now
`settled(LedgerChange)`, records both the habit-completion awards the
commit granted and the ones it **revoked** (`LedgerChange.revoked`,
reason `habitCompleted`), per habit id. A habit's `XpGainFloat` plays
when its id is among the grants and, when its id is among the
revocations, stops its controller and removes its chip at once. Other
habits' chips are untouched. A failed save produces no ledger change,
so it revokes nothing. The XP itself is unchanged: it was already
reverted by the ledger, and the level bar and count roll to the saved
value as before.

**Tests** (group "F1: revoked XP cancels its \"+XP\""). Each revocation is
made while the chip is still rising (asserted visible, then revoked well
inside the 900 ms; never by `pumpAndSettle` first):

| Test | Shows |
|---|---|
| "Undo while the chip rises clears it at once; the saved XP is back to zero; a later completion shows its new award" | the card's Undo mid-rise: chip gone while the rise would still be running (under 600 ms of the 900 ms), and not back in the next 50 frames, stored XP 0, the completion reverted; completing again rises "+15 XP" anew |
| "the snack bar's Undo clears it too" | the SnackBar's Undo path, tapped 250 ms after it appears with the chip still rising |
| "a decrement that revokes a numeric award clears its chip; another habit keeps its own" | No Junk Food and Water (its 8th glass) both rising; Water's − below target revokes Water's award: only Water's chip goes (< 600 ms), No Junk Food's keeps rising; stored XP 15 |
| "a revocation of another habit leaves a rising chip alone" | revoking habit A never clears habit B's chip |
| "a failed Undo revokes nothing: the chip plays on and the completion and its XP stay saved" | the repository's write fails on Undo: the failure message, the chip still rising, the completion and its XP stored |
| "the notifier reads grants and revocations from the ledger only" | unit test: grants, revocations, non-completion reasons ignored, a grant and revocation of the same habit in one commit counts as a grant, an empty change emits nothing |

### 28.2 F2: reduced motion turned on while an effect runs

**Defect.** A running `AnimationController` keeps the duration it
started with, so turning on the platform's reduced motion (Android's
animation scales at 0) mid-effect let the reveal, the check, the
"+XP" rise, the pulse, the burst and the Journey fade play to their
end. `TweenAnimationBuilder` behaves the same.

**Fix** (`lib/shared/widgets/reduced_motion.dart`, new):
- `ReducedMotionSettle`, a `State` mixin, depends on the motion setting
  and calls the state's `settleForReducedMotion()` once each time it
  turns **on**. Each user jumps to its final state and stops its
  controller: `TodayEntrance` (content fully visible), `DrawnCheck` (the
  saved checked / unchecked state), `ValuePulse` (scale 1),
  `XpGainFloat` (chip removed), `CelebrationBurst` (finished, so nothing
  drawn) and Journey's view fade (the selected view fully visible).
  Turning motion back **off** calls nothing, so nothing replays.
- `PressFeedback` (cards, + / −, Journey markers) paints its scale
  through a settling tween instead of `AnimatedScale`: held or springing
  back, it is at its normal size in the next frame. Under reduced motion
  it never scales, as before.
- `SettlingTweenBuilder`, a `TweenAnimationBuilder` that also jumps to
  its end when its duration becomes zero mid-run, replaces every
  `TweenAnimationBuilder` in `lib/` (card wash, badge fill, progress bars
  and ring, level bar count, scene light, milestone flags, celebration
  card, Summary and Share). Behaviour with motion on is unchanged.

Accessibility behaviour is unchanged: no widget leaves the tree or the
semantics tree; every label and value is the same in both states (the
tests check the labels and `expectA11yGuidelines` passes).

**Tests** (group "F2: reduced motion turned on mid-effect"). Each starts
the effect, pumps part of it, switches
`accessibilityFeaturesTestValue` to `disableAnimations` (which notifies
the app as the platform would), checks the final state in the **next
frame**, then checks that no ticker remains (where the effect began with
a tap, after the 617 ms ink sparkle Flutter's own `InkWell` starts, and
through the widgets' own `animating` flags), then turns motion back on
and checks nothing replays:

| Test | Shows |
|---|---|
| "Today's reveal: the content is in full at once and its ticker stops; turning motion back on replays nothing" | 80 ms into the reveal: hero and habits at opacity 1 in the next frame and still, no ticker; none started when motion returns |
| "a completion: the check, wash and badge show their saved state at once, the \"+XP\" chip and pulse stop; no replay later" | Water's + mid-pulse: scale 1 and the badge at 1/8 at once; No Junk Food's completion mid-draw: check drawn, wash at its end, chip gone, controllers idle, completion stored; with motion back on, 30 frames replay nothing; an Undo under reduced motion reverts at once |
| "a celebration's burst disappears at once and never comes back" | a Perfect Day card 100 ms into its burst: the burst stops, no ticker remains, the card stays; with motion back on it doesn't replay |
| "Journey shows the selected view in full at once" | Path → Calendar 60 ms into the fade: Calendar at opacity 1 at once; no replay when motion returns |
| "press feedback is at its normal size at once, held or springing back" | a held card (scale below 1) is at 1 in the next frame; a released card 30 ms into its spring-back too; nothing replays; a cancelled press saves nothing |

Reduced motion set **before** the app opens is covered by § 27's M5
tests, unchanged and passing (no reveal, burst, chip, pulse or press
scale; state at once). One of them read `AnimatedScale.scale` (the
target); it now reads the painted `Transform` under `PressFeedback`, the
same value (§ 22).

### 28.3 F3: Habit Setup tiles and Journey chapter cards at 360 dp

**Setup tile defect.** At 360 dp the tile's single row (drag handle,
icon, name, options menu, switch) left a long one-word name too little
width, so "Meditation" broke as "Meditatio / n", even at 1×.

**Fix** (`habit_toggle_tile.dart`). The tile measures its name's widest
word with the tile's own text style and scale. If the word fits in the
room the one-row arrangement leaves (the row minus the icon, the gap and
`rowControlsWidth`: the 48 dp menu plus Material 3's 60 dp switch, pinned
by a test), and the text isn't large, the tile is laid out exactly as
before. Otherwise the name and details get the full width, beside the
icon where the word fits there, else under it, and the menu and switch
follow on their own row, aligned to the end. Order, drag handles,
selection, labels, focus rings and 48 dp targets are unchanged, and so
are Move up / Move down (menu and screen-reader actions, on the card's
unchanged `Semantics`); `HabitIcon.extent` names the icon's 46 dp. With
Android's **Bold text** on, the word is measured in bold, as `Text`
draws it (`b20c352`). Names are never truncated and text scaling is
never reduced.

**Chapter card defect.** The heading ("CHAPTER 2 · DAYS 15–30") was one
line with an ellipsis in a row of fixed height, so at 2× it read
"CHAPTER 2 · …" (the screen reader heard it in full). On the device,
while F3 was being checked, the status ("10 of 14 full days") was also
seen cut short at 2×.

**Fix** (`journey_path.dart`). The heading, title and status wrap
without a line limit; a word joiner keeps "15–30" together. The chapter
row's height is measured (`_ChapterRow.extentFor`) from the heading,
title and the tallest of the status lines a chapter can show, at the
card's width, the current text scale and, with Bold text on, in bold,
and is never below v1.3's 104 dp. The path's fixed per-kind extents (which keep "today" centred
and the lazy list cheap) take that height through
`JourneyPath.layoutOf`. At 1× where the heading fits, the row is 104 dp
as before.

**Tests** (group "F3: layout corrections"):

| Test | Shows |
|---|---|
| "Habit Setup at 360 dp, 1× / 2× / 2× and bold text: every habit name wraps only between words; handles, switches, menus and targets unchanged" (3 tests) | the actual tiles of a 12-habit setup list (the defaults, two custom habits, "Evening mobility and breathing routine" and "Visualisation", and templates), each scrolled into view: every word on one line, the name's width at least its widest word (or the whole body), drag handle ≥ 48 dp, switch and menu present, Move up / Move down offered to screen readers (none past either end); Meditation's switch toggles and its menu opens; `expectA11yGuidelines` |
| "the one-row arrangement reserves exactly the menu and switch's width" | `rowControlsWidth` equals the rendered menu + switch |
| "Meditation gets one row only where its name fits: on a wide screen it keeps the one-row arrangement" | the adaptive rule does not change wide layouts |
| "Journey at 360 dp and 2× text / 360 dp, 2× and bold text / landscape (800 × 360 dp), 1× / landscape, 2× and bold text: every chapter heading, title and status is in full, wrapped between words, inside a card its row fits" (4 tests) | the lazily built chapter cards 1–6, scrolled into view in both directions (built rows in the cache region are found too, then brought into view): no text exceeds its lines or has a line limit, no word broken, the card inside its row; in portrait at 2× the heading wraps |
| "at 1× the chapter rows keep their v1.3 height where the heading fits on one line" | row 104 dp, heading one line |

**Widget-test font.** Flutter's test font draws every glyph as a square,
far wider than Roboto. At 2× "Meditation" is wider than the whole tile
in it, so the 2× setup test accepts a word wider than its line (and
checks every other word); and the Journey path's Base Camp row (a fixed
112 dp, untouched by F3) overflows in it, so the Journey test filters
that one row's overflow report while it scrolls. Both are checked on the
device instead (§ 28.4): Roboto keeps "Meditation" whole and Base Camp
fits (§ 24 item 21).

**Mutation check.** Each fix was reverted in turn on a scratch copy and
the new tests run: ignoring revocations (3 failures), clearing every
chip on any revocation (2), treating a failed save as a revocation (1),
disabling the settle mixin (4), disabling the tween settle (1, plus the
press test's spring-back half), forcing the one-row tile (1), unmeasured
chapter rows (1), removing the tile's Move down action (2). None passed.
**One exception:** dropping the bold measurement (tile or chapter) fails
no widget test. The test font's bold glyphs are exactly as wide as its
regular ones (measured: "Meditation" 160 px either way), so a layout
test can't see the difference; the bold tests check that the setting
reaches the tile and the path and that nothing breaks, and the bold
widths themselves are verified on the emulator with Roboto (§ 28.4).

### 28.4 Device evidence

Disposable AVD `NextRep13CF_API36` (API 36, 1080 × 2400 at 480 dpi,
360 × 800 dp, gesture navigation), synthetic data only (the § 17 fixture:
Day 19 of a Rolling Arc, fixed clock), a profile build of `11415bf`
with the same temporary, never-committed qualification entrypoint:
`~/nextrep-qualification/phase13c/corrections/corrections-qual-profile.apk`,
SHA-256 `f51084bbd2550d2013b9f138c8ab60df075723ce2cc38b077d177b5455b09494`.
Files under `~/nextrep-qualification/phase13c/corrections/` (its
`README.md` lists them):

| Files | Observed |
|---|---|
| `01-setup-1x-top`, `01b-setup-1x-mid`, `02-setup-1x-end` | 1×: short names keep the one-row tile; **"Meditation" on one line**, its menu and switch under it at the end |
| `02b-setup-1x-meditation-menu` | Meditation's options menu opens from the new position |
| `03`, `04`, `05-setup-2x-*` | 2×: every name whole, wrapped between words; handles, switches and menus present |
| `10-journey-2x-today`, `11-journey-2x-chapter2` | 2×: **"CHAPTER 2 · / DAYS 15–30"** wraps in full, the card taller to fit |
| `12-journey-2x-chapter1`, `12b-journey-2x-chapter1-card` | 2×: Chapter 1's heading, title and "10 of 14 full / days" in full |
| `13-journey-2x-basecamp` | 2×: the Base Camp row fits on the device |
| `14`, `15`, `16-journey-1x-*` | 1×: one-line headings, rows as in v1.3 |
| `motion/09-f1-undo-mid-rise.mp4` | F1: "+15 XP" visible at 2.1–2.3 s; Undo saved at 2.4 s and the chip gone in that frame; a later completion rises in full (about 6.5–7.3 s) |
| `motion/10-f2-reduced-motion-mid-effect.mp4` | F2: the chip rising at 2.1–2.3 s; animation scales set to 0 at 2.4 s; the chip gone and the check and wash final in the next captured frame; then + under reduced motion changes at once |
| `motion/frames/09-…`, `10-…` | contact sheets of the two clips' frames |

**Final build, every configuration** (`corrections/final/`). After the
follow-up commits, a profile build of `4305af9` (the final code; same
entrypoint, never committed):
`~/nextrep-qualification/phase13c/corrections/final-qual-profile.apk`,
SHA-256 `6574ecb1f82c32c098c309972118bf3a9e57662a1f3a3d713cc693744a88143b`.
Same AVD and fixture; rotation set with `wm user-rotation lock`, Bold
text with `font_weight_adjustment 300`, high-contrast text with
`high_text_contrast_enabled 1`. Every image was reviewed:

| Files (`final/`) | Configuration | Observed |
|---|---|---|
| `setup-1x-00`, `-03`, `-06` | portrait, 1× | short names keep the one-row tile; **"Meditation" whole on one line**, menu and switch under it; every name breaks only between words ("Sleep / Before / Target") |
| `setup-2x-00`, `-03`, `-07` | portrait, 2× | every name whole; Meditation, its menu and switch; handles present |
| `setup-2x-bold-00`, `-03`, `-07` | portrait, 2×, Bold text | the same, in bold |
| `setup-2x-high-contrast-end` | portrait, 2×, high-contrast text | Meditation whole; the actions below readable |
| `land-setup-1x-00`, `-03` | landscape, 1× | one-row tiles where names fit (Meditation on one row: it fits at 800 dp) |
| `land-setup-2x-00`, `-07`, `land-setup-2x-bold-06`, `-07` | landscape, 2× (and Bold text) | two-row tiles; every name whole |
| `journey-2x-00`, `-04` | portrait, 2× | today; **Chapter 2: "CHAPTER 2 · / DAYS 15–30", "First Ascent", "2 of 16 full days"** in full |
| `journey-2x-e4`, `-e5` | portrait, 2× | **Chapter 1: "CHAPTER 1 · / DAYS 1–14", "Frozen Forest", "10 of 14 full / days"**; Base Camp fits |
| `journey-2x-bold-00`, `-04`, `-e4`, `-e5` | portrait, 2×, Bold text | the same cards in full, heavier text, each inside its row |
| `journey-2x-high-contrast-ch2` | portrait, 2×, high-contrast text | Chapter 2's card in full |
| `land-journey-1x-today`, `-u10`, `land-journey-2x-today` | landscape, 1× and 2× | the path fits only a strip (about 60 dp on the device) under the header, so a chapter card is seen in part as it scrolls past (`-u10`); see below |

**Landscape Journey (pre-existing, recorded, not changed).** Since v1.3
the Journey header may take up to half the height and the Path /
Calendar switch sits under it, so on a 360 dp-tall landscape screen the
path keeps only a strip (88 dp in the widget test's 800 × 360 dp view,
which has no system bars; about 60 dp on the device at 1× and 2×;
`after/56-journey-landscape`, taken before the corrections, shows the
same strip). No chapter card, at any text size, fits
in it whole, so the device can't show F3B whole in landscape. The
landscape widget tests prove the layout instead: each card is built,
laid out in full and inside its row (§ 28.3). Changing the Journey
header's landscape arrangement is outside F3 (§ 24 item 24).

Images from builds before the final F3 commit are kept in
`superseded/` (and the first landscape captures, on `ce2724f`, in
`superseded/ce2724f/`); none is used as evidence. Images `01`–`16` and
the two recordings above are on `11415bf`: its layout and motion code
differs from the final code only in `PressFeedback` (a settling tween
instead of `AnimatedScale`) and the bold-only measurement, neither of
which those images exercise. The emulator's rotation, font scale, bold
and high-contrast text and animation scales were restored afterwards.
Recordings show behaviour and order, not timing.

### 28.5 Performance recheck

The same frame-timing test (§ 27.5; unchanged between the trees) ran
three times per tree on the corrections AVD, alternating the reviewed
head `49356ea` (in a temporary worktree, removed afterwards) and the
corrections `11415bf`, profile builds with the same toolchain. All six
runs passed. Percentiles are pooled over the three runs' frames. Raw
output and `summary.md`:
`~/nextrep-qualification/phase13c/corrections/perf/`.

**The host was heavily loaded** throughout (load average 9.5–12:
another emulator and endpoint-security scanning), so raster time was
about 40 ms per frame for every flow on **both** trees (about 16 ms in
§ 27.5's runs), and fewer frames were produced per flow. Compare the
two trees with each other, not with § 27.5.

| Flow | Tree | Runs | Frames (per run) | Build avg / p90 / p99 / worst (ms) | Raster avg / p90 / p99 / worst (ms) | Build > 16.7 ms | Raster > 16.7 ms | Frames > 100 ms total |
|---|---|---|---|---|---|---|---|---|
| `open_today` | base `49356ea` | 3 | 57/64/67 | 1.21 / 2.19 / 10.85 / 11.9 | 42.65 / 60.82 / 119.97 / 157.0 | 0 (0.0 %) | 181 (96.3 %) | 4 |
| `open_today` | final `11415bf` | 3 | 66/68/63 | 1.30 / 2.40 / 10.66 / 14.6 | 39.38 / 56.26 / 66.40 / 81.8 | 0 (0.0 %) | 186 (94.4 %) | 0 |
| `log_habits` | base `49356ea` | 3 | 1292/1306/1351 | 0.98 / 1.75 / 4.57 / 21.3 | 36.20 / 46.60 / 67.43 / 119.2 | 6 (0.2 %) | 3841 (97.3 %) | 4 |
| `log_habits` | final `11415bf` | 3 | 1323/1359/1361 | 0.90 / 1.64 / 3.62 / 18.5 | 35.37 / 45.74 / 61.98 / 111.7 | 3 (0.1 %) | 3936 (97.4 %) | 2 |
| `journey` | base `49356ea` | 3 | 208/205/214 | 0.78 / 1.14 / 8.02 / 24.6 | 38.10 / 44.84 / 63.44 / 90.1 | 3 (0.5 %) | 619 (98.7 %) | 0 |
| `journey` | final `11415bf` | 3 | 214/195/221 | 0.73 / 1.12 / 5.58 / 23.3 | 37.10 / 43.43 / 55.90 / 72.9 | 3 (0.5 %) | 625 (99.2 %) | 0 |
| `scroll_today` | base `49356ea` | 3 | 167/169/177 | 0.35 / 0.49 / 1.60 / 9.5 | 40.91 / 58.11 / 73.38 / 101.1 | 0 (0.0 %) | 504 (98.2 %) | 1 |
| `scroll_today` | final `11415bf` | 3 | 164/171/171 | 0.33 / 0.53 / 1.45 / 4.3 | 40.86 / 57.40 / 71.52 / 100.5 | 0 (0.0 %) | 500 (98.8 %) | 1 |

Reading it: build (UI-thread) time is unchanged or lower on the final
tree (averages 0.33–1.30 ms; 9 of 5,277 frames over budget on the base,
6 of 5,376 on the final tree). Raster time is the same within noise, and
the final tree has no more long frames (4 → 0 over 100 ms opening Today,
4 → 2 while logging, 1 → 1 scrolling). The corrections add work only at
layout (the tile's word measurement; the chapter row's text measurement
once per path layout) and when reduced motion turns on; neither shows
in these flows.

**One more run on the final code (`4305af9`).** After the follow-up
commits (press feedback through a settling tween; the bold-only
measurement) the same test ran once more on the final code, under the
same load (load average up to 13). It passed:
- opening Today: 58 frames, raster average 48.0 ms, worst 126.6 ms;
- logging: 1,364 frames, raster average 35.1 ms;
- Journey: 208 frames, raster average 38.4 ms;
- scrolling: 167 frames, raster average 40.4 ms.

Build time was over budget in 4 of 1,797 frames, and 5 frames were over
100 ms. Every figure is inside the range of the six runs above; the base
`49356ea`'s first run had the same opening-Today raster average (47.7 ms)
and 4 frames over 100 ms in that flow. One run on a loaded host is a
sanity check, not a comparison; raw output is in
`perf/perf-head-4305af9.*`.

**M9 stays PASS (emulator)**, with § 27.5's limits.

### 28.6 Test results

**Final run** on `4305af9` (the final code) with a local script that
runs the CI steps in order, then the release audit CI runs:

| Step | Result |
|---|---|
| `flutter pub get` | exit 0; `pubspec.yaml` and `pubspec.lock` unchanged |
| `dart format --set-exit-if-changed .` | 459 files, 0 changed |
| `flutter analyze` | 1 info: `containsSemantics` is deprecated (a new test). Fixed in `b38f4d3` (`isSemantics`, the same matcher underneath); then **No issues found**. That file's 21 tests re-ran and passed, and removing a tile's Move down action still fails them |
| `flutter test` (whole suite) | **2,934 passed, 0 failed, 0 skipped**: the 2,913 baseline + the 21 tests of `phase13c_corrections_test.dart` |
| `flutter build apk --debug` | built |
| `flutter build apk --release` (CI fallback signing; no signing material in this worktree) | built, 68,502,869 bytes |
| JVM (`:app:testDebugUnitTest`) | **87 passed**, 0 failed, 0 errors, 0 skipped |
| Release permission and component audit (CI's own script, run locally) | passed: exactly the 7 expected permissions; no accessibility, VPN or notification-listener service; no foreground service or WebView activity; Focus Guard provider present and not exported; R8 keeps the WorkManager and Focus Guard constructors; 6 sounds stored uncompressed |
| Badging | `com.nextrep.nextrep`, versionCode 4, versionName 1.3.0 |
| `flutter build ios --simulator --debug` | built (`Runner.app`) |
| Profile frame timings (device) | 6 alternating runs plus 1 on the final code, all passed (§ 28.5) |
| Invariants | `git diff --stat 49356ea -- lib/domain lib/data lib/core lib/app pubspec.yaml pubspec.lock android ios integration_test` empty: no domain, tracking, XP, persistence, schema, dependency, permission, native or version change |

An earlier run on `11415bf` had 2,929 tests passing (16 correction tests
then). CI on the final head is recorded in the PR.

**New tests (21, `test/features/phase13c_corrections_test.dart`):**
- F1: 6;
- F2: 5 (the four effects and press feedback);
- F3: 10:
  - Habit Setup at 1×, 2× and 2× bold;
  - the reserved controls width;
  - wide screens;
  - Journey in four layouts;
  - 1× rows.

**Historical tests changed by the corrections:** three, listed in § 22's
table with their reasons:
- `design_system_source_test.dart` lost three exceptions that no longer
  match anything, so the scan is stricter;
- `journey_ended_arc_test.dart`'s position helper reads the path's own
  layout;
- one M5 check in `phase13c_motion_test.dart` reads the painted press
  scale instead of `AnimatedScale`'s target.

No expectation was weakened, no timeout raised and no test removed. The
21 motion tests of § 27 pass.

### 28.7 Accessibility findings after the corrections

- **Reduced motion** now holds when it is turned on mid-effect, as well
  as before opening the app (F2). Semantics, labels and values are the
  same in both states.
- **Text scaling:** names and chapter text are never truncated, and
  scaling is never reduced. At 2× every setup name and chapter line is
  in full (tests and device).
- **Bold text (new finding):** the F3 measurements first ignored
  Android's Bold text, which draws `Text` in bold; they now measure in
  bold. The fix is verified on the device (§ 24 item 25).
- **High-contrast text:** the corrected tile and card are readable on
  the device.
- **Screen readers:** Move up / Move down stay on every setup tile in
  both arrangements, and each chapter card's spoken label is unchanged.
- **Touch targets and guidelines:** 48 dp targets and drag handles are
  unchanged; `expectA11yGuidelines` passes on Habit Setup at 1×, 2× and
  2× bold.
- **Keyboard:** the focus tests (`phase13c_focus_test.dart`) pass
  unchanged.
- **Not run:** physical TalkBack (not authorized) and device keyboard
  rings (§ 15).

### 28.8 Gate and matrices after the corrections

**C1–C13.** C1–C11 stay **PASS**, with the added evidence above (§ 20).
C12 stays **PASS** and now also has:
- the F3 tests in portrait, landscape and Bold text;
- the device images in `corrections/` and `corrections/final/`.

**C13 remains PENDING OWNER.**

**M1–M10.** M1–M9 stay **PASS** (§ 27.8):
- M5 and M6 gain the F1 and F2 tests;
- M8 gains the two recordings;
- M9 gains the recheck in § 28.5.

**M10 remains PENDING OWNER.**

Every Gate 13C decision (C-G1–C-G12) remains **PENDING OWNER** (§ 26).

**Limitations (§ 24).** Items 15 and 16 are fixed. Items 21–25 are new;
two of them are pre-existing observations.

**13D handoff (§ 25).** The two layout items leave it, because both are
demonstrably fixed. The landscape Journey strip is recorded there for
the owner.

The PR stays open and unmerged.

## 29. Gate 13C outcome: owner verification, merge and Phase 13D authorization

Recorded at the start of Phase 13D (8 December 2026), from the owner's
message and the GitHub state verified then.

**The owner's message.** "Verified, merged, next." The owner personally
verified the Phase 13C experience (the core screens and the motion
layer), merged PR #37 and authorized Phase 13D.

| Item | Record |
|---|---|
| Independent technical approval | Final independent review approved the reviewed head `3562c9b` (owner-reported; no GitHub review object exists on the PR) |
| Final PR-head CI | Run [47871851491](https://github.com/arunachaleswaranms/NextRep/actions/runs/47871851491) on `3562c9b`: **both jobs passed** (Format, analyze and test; Android builds and permission audit) |
| Merge | PR #37 squash-merged 8 December 2026 01:46:57 UTC as `a2ec699` on `main` |
| Post-merge CI | Run [47965442297](https://github.com/arunachaleswaranms/NextRep/actions/runs/47965442297) on `a2ec699`: **both jobs passed** (verified complete before any Phase 13D implementation) |
| Owner visual and motion review | Performed by the owner on the merged experience (owner-reported) |
| Authorization | Phase 13D (Settings, contextual help and Focus Guard experience) only |

**What the owner's acceptance covers.** The owner accepted Phase 13C as
a whole: C13 (copy) and M10 (motion) are treated as **accepted by the
owner's overall verification**. The owner did **not** state each of the
twelve Gate 13C decisions (C-G1–C-G12) individually. They are recorded as
**accepted as a whole, not individually stated**:

| # | Decision | Outcome |
|---|---|---|
| C-G1–C-G7, C-G9–C-G12 | as in § 26 | accepted with the phase (overall acceptance; not individually stated) |
| C-G8 | Completion Undo | **persistent Undo stays the existing behaviour** (the recommendation; no four-second timeout is introduced) |
| C-G11 | Proceed to Phase 13D | **authorized** in the owner's own words ("next") |

**Carried into Phase 13D and beyond (not closed by the merge):**

- R1 for the settings screens' list tiles (§ 15, § 25) and the
  `SettingsRow` focus-layout defect (§ 24 item 14): 13D.
- E32's move into "About editing habits" (§ 14.1, § 25): 13D.
- Physical TalkBack qualification: **NOT RUN**; needs explicit owner
  authorization (13H).
- Physical-device animation performance: **NOT RUN**; emulator profile
  timings only (§ 27.5, § 28.5).
- The landscape Journey strip (§ 24 item 24): a mandatory pre-release
  usability item, recommended for 13H.
- The motion deferrals (§ 27.7).
- Every Phase 13E1 widget feasibility condition (unchanged; 13E2 / 13E3).

No physical-device qualification was performed in Phase 13C or at this
gate.
