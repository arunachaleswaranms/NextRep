# NextRep v1.4.0 UI/UX specification: audit, design system and contextual help

Planned in Phase 13A ([PHASE_13A.md](PHASE_13A.md)); scheduled in
[V1_4_ROADMAP.md](V1_4_ROADMAP.md). **Everything below is PROPOSED.** The
owner accepted the direction ("easier, faster and calmer"). The scope,
each screen change and every copy change still wait for Gate 13A
([PHASE_13A.md § M](PHASE_13A.md#m-gate-13a-owner-decisions), decisions
G1–G5) and then for each phase's own gate. No screen was changed in
Phase 13A.

**Implementation status (Phase 13H, 24 Dec 2026).** Built in Phases
13B–13G; Phase 13H swept every screen and sheet (the remaining scenes
included) on the seven layouts with 1×, 1.3×, 2×, bold, harness high
contrast, reduced motion, keyboard and semantics; made four sheet titles
headings (13H-A11Y-2); implemented the owner's landscape Journey decision
(Option C, side-by-side header on short wide screens); and left one
pre-existing finding for the owner (13H-A11Y-1, the bedtime picker's
question in landscape at 1.3×). On the OnePlus, the landscape Journey
and performance were checked; physical TalkBack and large text were not
run (owner declined those settings): [PHASE_13H.md](PHASE_13H.md).
**(H1–H2, 27 Dec 2026)** The bedtime picker is now adaptive. It keeps
Material's dial where the dial's header holds the controls and the
heading, and opens a compact numeric picker elsewhere. This closes
13H-A11Y-1 (2× landscape) and 13H-A11Y-3 (568 × 320). Material's picker
on four other screens has the 568 × 320 defect (13H-A11Y-4, owner
decision): [PHASE_13H.md § 24](PHASE_13H.md#24-final-targeted-corrections-h1h3-27-december-2026).
**(H4, 28 Dec 2026)** Every screen that asks for a time now opens the same
adaptive picker (`lib/shared/widgets/clock_time_picker.dart`): the
bedtime check-in, the habit editor and habit setup ('Goal: before'),
Reminders and Active hours. This closes 13H-A11Y-4. The picker chooses
its mode once, when it opens, from the window it opens in and the turned
window. Live switching is an owner-accepted limitation. On 393 dp phones
and the iPhone 17 in portrait, the dial doesn't fit the turned window, so
the compact picker opens there (13H-PICK-PORTRAIT, an open owner
question): [PHASE_13H.md § 25](PHASE_13H.md#25-final-targeted-corrections-h4-f6-and-f7-2728-december-2026).

## 1. Scope, method and evidence labels

- **Source:** `main` at `6cfec77` (the v1.3.0 code, `1.3.0+4`), read in a
  clean worktree. Every screen reachable from the router
  ([`lib/app/router/app_router.dart`](../lib/app/router/app_router.dart))
  was inventoried, with its sheets and dialogs, plus the shared widgets
  and theme ([`lib/app/theme/winter_tokens.dart`](../lib/app/theme/winter_tokens.dart),
  [`lib/app/theme/winter_theme.dart`](../lib/app/theme/winter_theme.dart),
  `lib/shared/widgets/`).
- **Nothing was run.** No build, emulator, device, screenshot or network
  call was used. Tap counts are counted from the source.
- **Labels used below:**
  - **[src]**: confirmed in the source (file and line given). Line
    numbers are those of `6cfec77`.
  - **[hyp]**: a design hypothesis: a reasoned expectation, not an
    observation.
  - **[device]**: can only be judged on an emulator or device; it is
    listed for qualification in 13C / 13D / 13H. **No visual defect is
    claimed from the source alone.**
  - *(inference)*: what Flutter's Material 3 defaults will do given the
    code; not yet observed.
- **Ground rules for every proposal:** no change to any rule, stored
  value, XP amount or key, streak, Perfect Day / Minimum Day behaviour,
  goal-edit timing, route path that exists today, or tracking call
  (13C must not change how Today reaches `HabitTrackingService`; see the
  roadmap). No new UI library, dependency or permission. Dark-only
  identity kept.

## 2. Screen-by-screen audit

Format per screen: **route · files**; the user's primary task and the
taps for common tasks; what the audit found; the proposal; complexity
(S / M / L) and regression risk; the acceptance criteria that cover it
(§ 11). Explanatory-text IDs (E1…E78) refer to § 5.2.

### 2.0 Navigation model [src]

- Four tabs inside `StatefulShellRoute.indexedStack`
  (`app_router.dart:386-438`; `lib/features/shell/active_shell.dart:24-49`):
  **Today**, **Journey**, **Journal**, **History**. The bar exists only
  while an Arc is active. Re-tapping a tab pops it to its first page;
  switching tabs hides the current SnackBar, so an Undo is lost
  (`active_shell.dart:11-19`).
- `AppRoutes.home` (`app_router.dart:144-149`) opens the setup hub, Today,
  the latest finished Arc's Summary or Onboarding. `redirect`
  (`:183-226`) blocks setup while an Arc runs and the tabs without one.
  `/settings/*` and `/insights` resolve in every state.
- **Five settings destinations, 29 entry points, no Settings screen.**
  Reminders (4 entries), Sound & Feedback (6), Data & Backup (6), Focus
  Guard (7), About (6). Only the saved-setup hub lists them all
  (`lib/features/habit_setup/saved_setup_screen.dart:170-211`), and only
  while an Arc is in setup. While an Arc is active, Today offers Reminders
  and Sound, History offers Focus Guard, Sound, Data & Backup and About,
  and Journal offers Reminders. From a finished Arc's Summary, Reminders
  has no entry at all.

### 2.1 Onboarding · `/onboarding` · `lib/features/onboarding/onboarding_screen.dart`

- **Task:** understand the app; "Let's Begin" (1 tap to New Arc) or
  "Restore from a backup" (1).
- **Found [src]:** pinned CTA with scrolling copy (`:34-45`); one merged
  node per point (`:149`); text buttons at 48 dp. E1, E2. The About link
  sits in the scroll above the CTA [hyp: competes with it].
- **Proposal:** keep. Typography via the shared kicker / heading styles
  (§ 4). No copy change.
- **Complexity / risk:** S / low. **AC:** DS1–DS10.

### 2.2 New Arc (Arc selection) · `/new-arc` · `lib/features/new_arc/new_arc_screen.dart`

- **Task:** pick Rolling or Seasonal; returning users pick "Reuse last
  setup" or "Start fresh". First-time: 1 tap creates the setup and opens
  Habit Setup (`:59-68`); returning: 2 taps.
- **Found [src]:** E3 then E7 say "you can change your habits before you
  start" on consecutive steps (`:156`, `:279`). "Choose your habits"
  heads step 2 (`:247`) and the next screen
  (`lib/features/habit_setup/habit_setup_screen.dart:205`). The choice
  card (`_Choice` over `WinterCard`, `:327-346`, one good semantics node)
  differs from the Share sheet's `ListTile` options
  (`lib/features/share/share_choice_sheet.dart:66-107`).
- **Proposal:** remove E7 and E3's second sentence (class A); rename step
  2's heading to "Start from" so the next screen owns "Choose your
  habits"; one shared `ChoiceCard` (§ 4.4) for New Arc, Share and the
  Add Habit templates.
- **Complexity / risk:** S / low (E5's semantics text is asserted by
  `test/features/phase7_accessibility_test.dart:150`; keep it). **AC:**
  C4, C13.

### 2.3 Habit Setup · `/setup` · `habit_setup_screen.dart`, `widgets/habit_toggle_tile.dart`, `widgets/add_habit_sheet.dart`, `widgets/habit_form_sheet.dart`, `cancel_setup.dart`

- **Task:** choose, toggle, reorder, edit, add or remove habits; then
  review, or save for later. Toggle 1; add a template 2; add a custom
  habit 3+ ("Create your own" sits below all 14 templates); edit 3;
  **remove 2, with no confirmation and no Undo** (`:107-117`;
  `habit_toggle_tile.dart:240-241`); start from here 3.
- **Found [src]:** header E8, intro E9 and reorder hint E10 stack above
  the list; the form sheet's `_Stepper` merges semantics
  (`habit_form_sheet.dart:315-318`) but the edit sheet's twin doesn't
  (§ 2.10). The "Remove" menu item isn't tinted. Actions pin to the
  bottom unless text > 1.3× or height < 600 (`:182-184`). Good:
  move announcements, custom semantics actions, 48 dp drag handle,
  reduced-motion lift.
- **Proposal:**
  - Remove E8's repeat of the start timing and E9 (A); move E10 and the
    type explanations E13 / E14's second sentence into an "About habit
    setup" help sheet (B).
  - Removing a habit uses the shared confirm dialog ("Remove Water?",
    "Remove" / "Cancel"). An Undo SnackBar instead is acceptable only if
    13C shows the setup repository can restore the row at its position;
    otherwise confirm.
  - "Create your own" moves above the templates in the Add Habit sheet
    (1 scroll less).
  - The primary action reads **"Review"** (it doesn't start anything);
    see § 2.4–2.6.
- **Complexity / risk:** M / medium (`SetupLabels.reorderHint` is asserted
  by `test/features/setup_control_flow_test.dart:431`, `:463`). **AC:**
  C3, C4, C8.

### 2.4 Saved setup hub · `/setup/saved` · `saved_setup_screen.dart`

- **Task:** resume, start, or open settings. Start = 3 taps; any setting
  1.
- **Found [src]:** **"Start Challenge" and "Review Setup" run the same
  `review()`** (`:95-107`): two adjacent buttons, and the one labelled
  "Start" doesn't start. "SETTINGS AND HISTORY" lists six links
  (`:170-211`).
- **Proposal:** one filled **"Review & Start"** and one outlined
  "Continue Editing"; the settings list becomes one "Settings" row (to
  the hub, § 8) plus "Arc History" when there is history. E15 stays (C).
- **Complexity / risk:** S / low-medium (E15 is asserted in four tests).
  **AC:** C3, D1.

### 2.5 Review Setup · `/setup/review` · `review_setup_screen.dart`

- **Task:** read-only check; to Confirm 1 tap.
- **Found [src]:** clear; one semantics node per habit row
  (`:239-292`); header semantics; large-text stacking. E16. Button
  "Continue to Start".
- **Proposal:** button reads **"Continue"**; nothing else.
- **Complexity / risk:** S / low. **AC:** C3.

### 2.6 Confirm & Start · `/setup/confirm` · `confirm_start_screen.dart`

- **Task:** the only screen that starts an Arc.
- **Found [src]:** autofocused header, Day 1 / Day 92 row with spoken
  dates, consequence paragraph E17 / E18, `PopScope` while starting.
  First launch to Today = **5 taps**; three consecutive filled buttons
  say "Start" (Habit Setup "Review & Start", Review "Continue to Start",
  Confirm).
- **Proposal:** keep this screen and its consent text exactly (C). With
  § 2.3 / § 2.5's labels only this screen says "Start". The tap count
  stays 5 on purpose: the owner's Phase 12D decision made Confirm a
  separate, explicit step.
- **Complexity / risk:** S / low. **AC:** C3.

### 2.7 Today · `/today` · `lib/features/today/today_screen.dart`, `widgets/today_hero.dart`, `widgets/habit_progress_tile.dart`, `widgets/time_before_tile.dart`, `widgets/minimum_day.dart`, `lib/features/focus_guard/focus_guard_card.dart`, `lib/features/arc_pause/paused_arc_card.dart`

- **Task:** log today's habits.

  | Task | Taps [src] |
  |---|---|
  | Complete a binary habit | 1 |
  | Complete Water (8 glasses) / Workout (30 min) | 8 / 6 |
  | Log bedtime | 2 |
  | Undo | 1 (4 s SnackBar) |
  | Minimum Day | scroll + 2 |
  | Pause | 3 (⋮ → Pause Arc → confirm) |
  | Edit a goal | scroll + 4 |
  | Weekly Review | 2 (Journey tab → review) |
  | Data & Backup / About / Insights | 2 each (History tab → icon) |

- **Found [src]:**
  - Header: **five icon actions** (Share, Reminders, Sound, Trophy, ⋮)
    in an `OverflowBar`; the ⋮ menu holds a single item, "Pause Arc"
    (`:356-383`, `:525-551`).
  - "Edit habits" and the Minimum Day entry sit **below every habit and
    the Focus Guard card** (`:447-464`).
  - The Focus Guard promo card shows whenever Focus Guard is off and
    can't be dismissed (`focus_guard_card.dart:65-72`).
  - Numeric tiles ignore body taps; binary tiles toggle on body tap;
    clock tiles open a picker (`habit_progress_tile.dart:57-61`,
    `:173-234`; `time_before_tile.dart:41-61`). "+" is disabled at the
    target (`habit_progress_tile.dart:226`).
  - `HabitProgressTile` has no large-text branch (its row holds the
    title and two 48 dp buttons), unlike `HabitToggleTile`
    [device: check at 2× / 360 dp].
  - The hero has a fixed 92 dp spacer (`today_hero.dart:141`) and puts
    "🔥" inside spoken text (`:226`) [device: TalkBack reading].
  - Deferred from 12H (C-4): a habit card's spoken label starts with its
    progress value.
- **Proposal (13C, wireframe § 7.1):**
  - Header: kicker + **three** actions: Achievements (trophy with
    count), **Settings** (13D wires it to the hub; 13C reserves the
    place) and **More** (⋮: Share progress, Edit habits, Pause Arc when
    offered). Reminders and Sound move to the Settings hub (one more tap
    for two rarely-changed settings; the Journal tab keeps its bell).
  - Below the hero: a "This week" line ("Week 3 · 2 of 4 full days ›")
    that opens the current Weekly Review (1 tap instead of 2). 13G puts
    the Weekly Focus line here; 13C reserves the slot.
  - Order: habits → "Having a rough day?" → Focus Guard meter (only when
    Focus Guard is on or needs attention). The **promo** card leaves
    Today and appears in the Settings hub instead (G2: a discoverability
    trade-off for a calmer Today). Dismissing it would need persisted
    state, which v1.4 deliberately doesn't add.
  - Numeric tiles: a large-text branch (title above the controls above
    1.3×); label order "Water, 3 of 8 glasses, …" (closes C-4); the
    emoji gets an `ExcludeSemantics` / plain-word label.
  - **Not in v1.4 (G2a, DEFER to v1.5):** a "Log to goal" shortcut for
    count and duration habits. `HabitAction` has only `increment` /
    `decrement` for numeric habits
    (`lib/domain/progress/habit_progress_rules.dart:6-20`); a jump to
    the target is a new tracking action with its own Undo, sound and
    XP questions, and 13C must not touch tracking calls.
- **Complexity / risk:** L / high (the most-tested screen: "Having a rough
  day?" alone is asserted by eight test files, § 5.5). **AC:** C1, C2,
  C5, C9, C12.

### 2.8 Minimum Day · `lib/features/today/widgets/minimum_day.dart`

- **Task:** switch to (scroll + 2) or back from (2) a Minimum Day.
- **Found [src]:** activation is a sheet (`:116-217`), reverting is an
  `AlertDialog` (`:221-247`). "Consistency beats intensity" appears in
  the sheet (`:162`) and the banner (`:90`). The sheet's "Not now" has no
  `minimumSize` (64×40 visual, 48 dp padded target) unlike Pause's.
- **Proposal:** keep both surfaces (a sheet for an offer, a dialog for a
  confirmation is the § 4.6 rule); remove the repeated sentence from the
  banner (A); E22 and E24 stay (C); "Not now" at 48 dp.
- **Complexity / risk:** S / medium (strings asserted by
  `test/features/phase2_flow_test.dart:218`, `:232`). **AC:** C4, DS2.

### 2.9 Pause and Resume · `lib/features/arc_pause/pause_sheet.dart`, `paused_arc_card.dart`, `resume_sheet.dart`, `pause_labels.dart`

- **Task:** pause from tomorrow (3 taps from Today); resume (2).
- **Found [src]:** clear consent text (E27, E28, E30) with header
  semantics and spoken dates. **The loading spinners have no semantics
  label** (`pause_sheet.dart:160`, `resume_sheet.dart:147`). Dismiss
  labels vary ("Not now", "Not yet").
- **Proposal:** labelled `LoadingView.inline` (§ 4.4); dismiss labels by
  the § 4.6 rule. No copy change (all C).
- **Complexity / risk:** S / low. **AC:** DS6, C7.

### 2.10 Habits and goal editing · `/today/habits` · `lib/features/habits/habits_screen.dart`, `widgets/habit_edit_sheet.dart`

- **Task:** rename, re-target from tomorrow, switch on/off. Edit a goal:
  2 + stepper taps + Save.
- **Found [src]:** an opaque `AppBar` (`:93`) where most screens are
  transparent [device]; intro E31 (five variants) repeats E33 and the
  SnackBar "Saved. Applies from tomorrow." (`:48-49`). **The edit sheet's
  `_Stepper` (`habit_edit_sheet.dart:195-239`) doesn't merge semantics**,
  while the setup form's does. Two separate habit editors duplicate code
  and copy. The cards have no explicit `Semantics` wrapper (`:135-195`)
  [device: TalkBack].
- **Proposal:** merge the stepper semantics (P1, small); E31 into an
  "About editing habits" help sheet (B), except the last-day and paused
  variants, which stay visible (C); E33 stays at the point of editing.
  Merging the two editors into one is a P3 refactor: only if 13C has
  room.
- **Complexity / risk:** S (semantics) / M (help) / L (merge); medium.
  **AC:** C6, D3.

### 2.11 Restart · `/restart?arc=` · `lib/features/arc_restart/restart_screen.dart`, `restart_labels.dart`, `typed_word_field.dart`

- **Task:** restart with this setup (typed RESTART).
- **Found [src]:** complete consent (E34–E36), live regions on
  refusals, max width 560, `PopScope`. Unlabelled spinner (`:276`).
- **Proposal:** labelled spinner; content width 600 with every other
  form (§ 4.3). **No copy change** (C).
- **Complexity / risk:** S / low. **AC:** DS6.

### 2.12 Delete Arc · `/arc/:id/delete` · `lib/features/arc_restart/delete_arc_screen.dart`

- **Task:** permanently delete one Arc (typed DELETE). From Today: 4
  taps to reach it.
- **Found [src]:** complete irreversibility text E37 and an "Export a
  backup first" action; a danger `FilledButton.icon` forced to 48 dp
  (`:277`) where the theme gives 56; unlabelled spinner (`:173`).
- **Proposal:** the shared destructive button style (§ 4.4); labelled
  spinner. **No copy change** (C).
- **Complexity / risk:** S / low. **AC:** DS2, DS6.

### 2.13 Journey (Path) · `/journey` · `lib/features/journey/journey_screen.dart`, `widgets/journey_path.dart`, `widgets/journey_marker.dart`, `widgets/day_detail_sheet.dart`

- **Task:** see the climb; open a day (2) or the week's review (2).
- **Found [src]:** the header is capped at half the height and scrolls;
  the Legend sheet holds the path's explanation (E39); markers are
  labelled buttons; extents grow with text scale. **The Path / Calendar
  choice resets on every visit** (`:36-38`, `:51-52`). The late-join line
  E38 is one of five "earlier days don't count" sentences in the
  seasonal flow.
- **Proposal:** remember Path / Calendar for the app session (a
  provider, no storage); keep "Joined on Day N" visible, move "Earlier
  days don't count against you" into the Legend (B); the Legend button
  becomes the shared `ContextualHelpButton` with the label "About the
  Journey".
- **Complexity / risk:** S / low (E38 asserted by
  `test/features/phase6_flow_test.dart:608`). **AC:** C9, D3.

### 2.14 Arc Consistency Calendar · `lib/features/journey/widgets/arc_calendar_view.dart`, `widgets/calendar_day_cell.dart`

- **Task:** scan 13 weeks; open a week's review (3 taps from Today).
- **Found [src]:** the most carefully qualified surface: 48 dp cells,
  4 per row at large text, focus groups per week, glyphs plus labels,
  high-contrast handling (`calendar_day_cell.dart:127`), its own
  accessibility and layout tests.
- **Proposal:** no change beyond shared typography.
- **Complexity / risk:** S / low. **AC:** DS10.

### 2.15 Weekly Arc Review · `/journey/review?week=` · `lib/features/review/weekly_review_screen.dart`

- **Task:** read the week; reached only from Journey (2 taps) or the
  Calendar (3). Not linked from Today [src].
- **Found [src]:** opaque `AppBar` (`:110-114`); Previous / Next week
  buttons without `minimumSize`; E41 footnote repeats E41b ("today
  counts once it ends").
- **Proposal:** reachable from Today's "This week" line (§ 2.7); E41
  into an "About weekly reviews" help sheet (B), E41b stays (C);
  Previous / Next at 48 dp. 13G adds the focus row here
  ([WEEKLY_FOCUS_SPEC.md](WEEKLY_FOCUS_SPEC.md)).
- **Complexity / risk:** S / medium (E41 asserted by
  `test/features/weekly_review_screen_test.dart:239`). **AC:** C9, D3.

### 2.16 Insights · `/insights` · `lib/features/insights/insights_screen.dart`

- **Task:** see patterns across Arcs; reached **only** from Arc History
  (2 taps).
- **Found [src]:** metric definitions E42 / E43 under the stats; a
  bespoke empty state (`:49-74`) instead of `EmptyStateView`; the stat
  grid duplicates Summary's. Insights at 2× is excluded from the layout
  sweep (`test/integration/phase11e_layout_test.dart:194-199`)
  [device].
- **Proposal:** E42 / E43 into an "About Insights" help sheet (B); E44
  stays (C, privacy); shared `EmptyStateView`; linked from Summary.
- **Complexity / risk:** S / low (no test asserts E42–E44). **AC:** C10,
  D3.

### 2.17 Journal · `/journal` · `lib/features/journal/journal_screen.dart`, `widgets/reflection_editor.dart`, `widgets/mood_selector.dart`

- **Task:** write today's reflection (tab + mood + Save).
- **Found [src]:** intro E45 sits above the editor; `_SectionLabel` here
  is `textSecondary`, About's same-named label is `accentSecondary`.
  Good: live-region status, labelled moods, 2 per row at large text.
- **Proposal:** remove E45 (A); shared `SectionHeader`.
- **Complexity / risk:** S / low. **AC:** C4, DS4.

### 2.18 Achievements · `/achievements` · `lib/features/achievements/achievements_screen.dart`, `widgets/achievement_card.dart`, `widgets/achievement_detail_sheet.dart`

- **Task:** browse; share an unlocked one (4 taps).
- **Found [src]:** E47 under the header; a progress bar that copies the
  pill-bar pattern (`:111-122`); locked cards aren't interactive.
- **Proposal:** E47 into an "About achievements" help sheet (B); the
  shared `WinterProgressBar`.
- **Complexity / risk:** S / low. **AC:** DS5, D3.

### 2.19 Arc History · `/history`, `/arcs` · `lib/features/history/arc_history_screen.dart`, `widgets/arc_history_tile.dart`

- **Task:** open a past Arc; today it is also the de facto settings bar
  (Focus Guard, Sound, Data & Backup, About icons).
- **Found [src]:** the tab header is a plain `Row` of text plus four
  48 dp icons with no `OverflowBar` (`:62-100`) [device: 2× / 360 dp];
  intro E48.
- **Proposal:** the four icons become one Settings action (13D); E48
  intro removed (A); "Insights" stays.
- **Complexity / risk:** S / low. **AC:** D1.

### 2.20 Arc Summary · `/arc/:id` · `lib/features/summary/summary_screen.dart`

- **Task:** review a finished Arc; start a new one from the home Summary.
- **Found [src]:** the ⋮ menu holds only "Delete Arc"; button heights 56
  (filled), **52** (`_SecondaryAction`, `:420`) and the default text
  button; no Insights or Settings link; `_Panel` duplicates `WinterCard`
  (`:463-484`).
- **Proposal:** a Settings action and an Insights link (navigation
  only); standard heights; `WinterCard` instead of `_Panel`. A share
  card for a finished Arc is **not** proposed (the share cards are built
  for the active Arc [hyp]; out of scope).
- **Complexity / risk:** S / low. **AC:** C10, D1.

### 2.21 Sharing · `lib/features/share/share_choice_sheet.dart`, `share_preview_screen.dart`

- **Task:** share today's card or the Arc card (3 taps + system sheet).
- **Found [src]:** preview before sharing, privacy switches, consent text
  E50 / E51; share art disables text scaling on purpose
  (`widgets/share_card_frame.dart:43`).
- **Proposal:** Share moves into Today's ⋮ menu (§ 2.7). The share art is
  **exempt** from the token migration (it is an exported image).
- **Complexity / risk:** S / low. **AC:** C1.

### 2.22 Reminders · `/settings/reminders` · `lib/features/reminders/reminder_settings_screen.dart`

- **Task:** turn the daily or evening reminder on, set a time.
- **Found [src]:** **the OS notification prompt fires when a switch is
  turned on; the only context is the generic intro E52** (`:145-151`); a
  denial shows a SnackBar (E54). `_Notice` is a plain `Row` here and a
  `WinterCard` in Focus Guard.
- **Proposal:** while notifications are not allowed, each reminder
  switch shows the rationale **next to it, before the prompt**:
  "NextRep needs permission to show this reminder. Android will ask
  you." (C, permission rationale). Shared `InlineNotice`.
- **Complexity / risk:** S / medium (E54 asserted in four tests). **AC:**
  D7.

### 2.23 Hydration Coach · inside `/settings/reminders` (`_HydrationCard`, `:269-399`)

- **Task:** turn the coach on; style; active hours. From Today: 1 + scroll
  + toggle.
- **Found [src]:** no route of its own and no link from the Water tile;
  **the active window is two chained time pickers, and cancelling the
  second discards the first** (`:86-110`).
- **Proposal:** a Settings-hub row "Hydration Coach" opening its own
  screen at a new route `/settings/hydration` (the Reminders screen keeps
  a row linking to it); active hours edited in one sheet with Start and
  End and a single Save, so Cancel changes nothing; an "About Hydration
  Coach" help sheet for the pace logic (B). E56 and E57 stay visible (C).
- **Complexity / risk:** M / medium (`test/features/phase11b_hydration_flow_test.dart`
  asserts E56, E57). **AC:** D6.

### 2.24 Focus Guard · `/settings/focus-guard` (+ `/apps`) · `lib/features/focus_guard/focus_guard_settings_screen.dart`, `focus_guard_app_picker_screen.dart`, `focus_guard_card.dart`

- **Task:** set Focus Guard up: Usage Access (system page) → apps →
  budget → on. About 5+ taps over two screens plus system settings.
- **Found [src]:**
  - **The master switch is first but disabled until Usage Access and apps,
    configured further down, are set** (`:140-171`, `:244-262`).
  - **The Notifications card has no action** (`:331-378`).
  - **"How it works" is the last card** (`:487-528`), the only "How it
    works" in the app (§ 5.4).
  - The intro E58 repeats the Today card's promo; the budget dialog saves
    with a `TextButton` (`:634-640`); the title appears in the app bar
    and the body (`:104-106`, `:187-193`).
- **Proposal (wireframe § 7.4):** prerequisites in order as a checklist
  (Usage Access → Apps → Budget → Notifications), the switch after them
  with "Turn on Focus Guard" enabled once ready and a sentence naming
  what is missing otherwise; the Notifications card gains "Open
  notification settings"; "How it works" replaced by an "About Focus
  Guard" help button and sheet (B), with its privacy sentence moved into
  the visible Usage Access rationale (C); honest status items of
  [PHASE_13A.md § J](PHASE_13A.md#j-focus-guard-reliability) (G12);
  budget Save as a filled button.
- **Complexity / risk:** M / medium (`test/features/phase11c_focus_guard_flow_test.dart:250`,
  `:255`, `:625` assert the card). **AC:** D3, D4, D5.

### 2.25 Sound & Feedback · `/settings/sound` · `lib/features/sound/sound_settings_screen.dart`

- **Task:** completion sounds on/off; choose and preview a sound.
- **Found [src]:** clear; "Play X" labels; a stacked "Play" at large
  text. Section-header style differs from Reminders and Focus Guard.
- **Proposal:** shared `SectionHeader`; E65 stays (C: silent and Do Not
  Disturb behaviour prevents "it's broken" reports).
- **Complexity / risk:** S / low. **AC:** DS4.

### 2.26 Data & Backup · `/settings/data` · `lib/features/backup/data_backup_screen.dart`

- **Task:** export (5 taps from Today, including the system Save);
  restore.
- **Found [src]:** the title appears in the app bar **and** an in-body
  eyebrow (`:254-270`); the "replaces" warning appears four times across
  the screen and its two dialogs (`:285`, `:311`, `:133`, `:174`), each
  at a different decision point.
- **Proposal:** drop the duplicated eyebrow. **Every warning stays**
  (E67, E69–E73 are class C, each at its own decision: export, restore,
  replace). Shared confirm-dialog styling.
- **Complexity / risk:** S / low. **AC:** D9.

### 2.27 About and update-check states · `/settings/about` · `lib/features/about/about_screen.dart`

- **Task:** version; check for updates (3 taps from Today); privacy;
  licences.
- **Found [src]:** duplicated title (`:52-71`); a "SETTINGS" card holding
  only Sound (`:96-105`); E75's first line repeats E78. The update states
  (`_CheckStatus`, `:346-417`: idle, running, up to date, update
  available, release not ready, newer build installed, no published
  release, network failure, rate limited, service unavailable, invalid
  release) are each an icon + title + detail in `MergeSemantics`, with a
  live region. A `FilledButton` is forced to 48 dp (`:281-283`).
- **Proposal:** drop the duplicated title and the Settings card (the hub
  replaces it); drop E75's first line (A, E78 says it); keep "Install a
  newer signed APK over your current app…" and "Don't uninstall
  NextRep to update" (C); **no change to the update states or their
  copy**.
- **Complexity / risk:** S / low (`test/features/phase11d_about_flow_test.dart:893`
  asserts the uninstall line). **AC:** D8.

### 2.28 Loading, error, empty and unknown states

- **Found [src]:** `LoadingView` (labelled "Loading", 20 uses); four
  **unlabelled** full-area spinners (§ 2.9, § 2.11, § 2.12);
  `FailureView` (19 uses, live region, "Try again" / "Go home" / "Go
  back"); `EmptyStateView` (3 uses) next to ad hoc empty states in
  Insights, Habit Setup, Review Setup, Journal, Focus Guard and the app
  picker; state-icon sizes 40 or 48; `UnknownPageScreen`;
  `ReleaseErrorPanel` in release builds.
- **Proposal:** every spinner labelled; one icon size (40); empty states
  through `EmptyStateView` (with an inline variant for list sections);
  no change to failure messages.
- **Complexity / risk:** S / low. **AC:** DS6, DS7.

## 3. Design system audit

Facts from the source; *(inference)* marks what Material 3 defaults will
do. Counts are over `lib/`.

| Area | Finding |
|---|---|
| **Colour** | `WinterColors` (`winter_tokens.dart:8-232`), one dark instance; no raw `Color(0x…)` outside the tokens file. Dark only: `ColorScheme.dark`, no `darkTheme` / `themeMode`. **`onPrimary` and `onError` equal `textPrimary`: 2.61:1 on `accent` and 2.71:1 on `danger`.** Buttons are patched by hand (`foregroundColor: background`) in the theme and three destructive sites. *(inference)* Components left on M3 defaults (the four `showTimePicker` dialogs, the app picker's check marks) inherit the 2.6:1 pair. Other pairs pass (textSecondary on surface 6.2, accent on background 6.95). `outline` on surface is 1.44 (documented; the calendar doesn't use it). |
| **Contrast tests** | `test/app/winter_theme_contrast_test.dart` locks the filled-button colours and sizes; `test/domain/calendar_state_test.dart:783-857` the calendar's. No general test over the colour scheme's on-roles. |
| **Typography** | Roboto with the M3 2021 scale; theme weights in `winter_theme.dart:29-55`; `bodyMedium` is `textSecondary`. Features derive styles with about 143 `copyWith`s. Recurring hand-rolled styles: screen kicker (19 sites), section label (13), caps chip label (≈8), secondary small text (≈23). Letter-spacing: 16 distinct values; weights w500–w900. Share art has its own raw styles by design. |
| **Spacing** | `WinterSpacing` 4 / 8 / 16 / 24 / 32 / 48, **643 token uses**; 14 raw values outside share (13 × `height: 2`, the hero's 92). Off-scale `sm + 2` × 3. **Screen gutters split 16 (Today, Journal, Insights, Summary, Focus Guard, Reminders, Sound, Weekly Review) / 24 (About, Data & Backup, Habits, New Arc, Achievements, History, Restart, Delete, setup)**. All 11 sheets use `fromLTRB(lg, 0, lg, lg)`. |
| **Radii** | `WinterRadii` card 20 / button 16 / pill 999; hero uses `card + 4`; chapter panel and calendar block 16; M3 defaults left for dialogs and sheets (28), chips (8), menus (4). |
| **Cards and elevation** | `WinterCard` (44 call sites): glass, 1 dp border, radius 20, optional highlight glow. Bespoke look-alikes: the Today hero, Summary's `_Panel` (a copy), the chapter panel, the calendar week block (opaque on purpose), the celebration card (elevation 10), the mood option, the Minimum Day panel. About 25 distinct alpha values. |
| **Buttons** | 79 Material buttons. Themed: `FilledButton` (56 dp, radius 16) and `OutlinedButton` (no minimum). **No `textButtonTheme` / `iconButtonTheme`.** 47 local `styleFrom` overrides. **Visible heights 40, 48, 52 and 56.** Destructive styling copied inline three times; the setup "Remove" isn't tinted. All 20 `IconButton`s have tooltips. *(inference)* The theme's `Size.fromHeight(56)` makes a `FilledButton` full-width inside the five `AlertDialog`s that use one. |
| **Icons** | 145 `Icon`s; sizes 13–48 with no scale; state icons 40 / 48 / 32. `HabitIcon`, `AchievementBadge` and `JourneyMarker` are good wrappers. |
| **Progress** | `ProgressRing` (1 use), `LevelBar` (2), and **four copies of the pill-bar pattern**; in-button spinners of 18 or 22 dp with three stroke widths; **four unlabelled spinners**. |
| **Chips and selection** | **No shared chip: five bespoke pills** (`today_hero.dart:251`, `:294`, `arc_history_tile.dart:148`, `reflection_entry_card.dart:88`, `share_card_frame.dart:220`). Switches: 2 bare, 7 `SwitchListTile`. One `SegmentedButton`, two `ChoiceChip` groups, three radio groups, two `CheckboxListTile`s. No component themes for chips, radios, checkboxes, list tiles, menus, inputs, dialogs or time pickers. |
| **Sheets and dialogs** | **11 sheets, consistent** (drag handle, `surface`, own `SafeArea`). **8 dialogs, inconsistent**: confirm is a `TextButton` in one, a `FilledButton` in others, danger-filled in two; no `dialogTheme`. |
| **Navigation and insets** | M3 `NavigationBar`, 4 destinations; 18 `AppBar`s, 13 transparent and 5 opaque; 40 `SafeArea`s; **no `SystemChrome` / `SystemUiOverlayStyle`**: edge-to-edge is Flutter 3.47.5's default, platform-enforced on Android 15+ [device: 3-button navigation, landscape]. Predictive back not opted in. No orientation lock. |
| **Touch feedback** | Haptics centralised (`lib/shared/feedback/haptics.dart`, 7 semantic calls). One `GestureDetector`, correctly labelled. |
| **Empty / loading / error** | See § 2.28. 20 SnackBar sites, 4 private helpers, durations 2 s, 4 s and default. |
| **Reduced motion** | `WinterMotion` / `context.motion` collapse every app-authored duration (23 sites) and stop the scene. Not covered: the reorder list's built-in animation (known, 12H H-3) and *(inference)* framework transitions (routes, sheets, dialogs, ripples). |
| **Large text** | No text-scale clamping (except share art). The 1.3× threshold is repeated in 8 places; content max width is 600, 560 or none. The 7-layout matrix is copy-pasted into 7 layout test files. |
| **Accessibility tests** | 38 `meetsGuideline` calls, no shared helper. 17 of 25 screens checked. **Never checked:** Onboarding, New Arc, Insights, Focus Guard settings and app picker, Reminders / Hydration, Data & Backup's main screen, Unknown page; five sheets (Minimum Day, habit edit, habit form, add habit, day detail) and five dialogs (time-before, budget, export, restore, error). |

**Already consistent and kept:** colour tokens (no raw colours), spacing
adoption, motion through `context.motion`, the sheet scaffold, IconButton
tooltips, centralised haptics, the calendar's accessibility work.

## 4. Proposed design system (13B)

One system on top of the existing Winter tokens. **No new UI library or
package; no new dependency; no visible redesign in 13B** (only swaps
that are pixel-equivalent or fix a listed defect).

### 4.1 Colour

- **Fix the scheme, not each button:** `onPrimary`, `onError` and
  `onPrimaryContainer` → `background` (6.95:1 and 6.68:1). The three
  inline destructive copies then use the theme.
- Keep dark only (the identity; a light theme is **DEFER**).
- High contrast: where `MediaQuery.highContrastOf` is on, glass surfaces
  draw on opaque `surface` and card borders use a ≥3:1 outline (the
  calendar's rule, extended). CONDITIONAL on 13B's contrast tests.
- Opacity tokens instead of ≈25 ad hoc alphas: `tintFill` 0.14,
  `tintSelected` 0.28, `accentBorder` 0.7, `scrim` 0.55. Scene and share
  art exempt.

### 4.2 Typography

Keep the M3 roles and theme weights. Add a `WinterText` theme extension
for the recurring derived styles:

| Style | Definition | Replaces |
|---|---|---|
| `kicker` | labelLarge, `accentSecondary`, letter-spacing 3 | 19 hand-rolled screen kickers |
| `sectionLabel` | labelLarge, letter-spacing 2 | 13 section labels (two different colours today) |
| `capsLabel` | labelSmall, w800, letter-spacing 1.2 | ≈8 chip labels |
| `statValue` | titleMedium / headline, w800 | ring, hero and tile values |
| `bodySecondary` | bodySmall, `textSecondary` | ≈23 copies |
| `celebrationHeading` | titleLarge, w900, letter-spacing 3 | celebration only |

Weights reduce to w600 / w700 / w800 (w900 for celebration only).

### 4.3 Spacing, radius and layout

- `WinterSpacing` keeps 4 / 8 / 16 / 24 / 32 / 48 and adds `xxs` = 2 and
  `smd` = 12 (absorbing `sm + 2` and the ring's 12).
- `WinterRadii` adds xs 8, sm 12, md 16 (= `button`), lg 20 (= `card`),
  xl 24 (the hero), sheet 28 (explicit); `card` and `button` stay as
  aliases.
- **Two named gutters, by rule:** `gutterDense` 16 for the four tab
  screens; `gutterComfortable` 24 for every pushed screen (settings,
  forms, flows, sheets). This settles the 16 / 24 split without a
  redesign. **Content max width 600** everywhere (560 retired);
  `largeTextScale` = 1.3 as one constant.
- `WinterPageScaffold`: transparent app bar with **one** title (no
  duplicated eyebrow), gutter, max width, `SafeArea` on all sides,
  bottom padding for the navigation bar and system insets.

### 4.4 Components

| Component | Purpose | Replaces / fixes |
|---|---|---|
| `SectionHeader` | kicker or section label with header semantics; optional trailing `ContextualHelpButton` | ≈32 hand-rolled labels, two `_SectionLabel`s |
| `SettingsRow`, `SettingsSwitchRow`, `SettingsNavRow` | one row pattern with title, optional status text, ≥48 dp, one semantics node | the hub, Reminders, Focus Guard, Sound, About, the saved-setup links |
| `StatusChip` (`WinterPill`) | tinted pill with caps label and optional icon; label in words for screen readers | the five bespoke pills |
| `WinterProgressBar` | pill linear bar, required semantics label, motion-aware tween | four copies + `LevelBar` |
| `WinterActionButton` | primary (filled, 56), secondary (outlined, 48), tertiary (text, 48), destructive (danger-filled, dark text, 56 or 48 in dialogs) | 47 local overrides; heights 40 / 52 retired |
| `ChoiceCard` | "pick one of N" card, one semantics node | New Arc, Share options, Add Habit templates |
| `InlineNotice` | icon + text in a `WinterCard`, optional action | two different `_Notice`s |
| `confirmDialog` / `destructiveConfirmDialog` | one dialog shape; confirm is filled, cancel is text; destructive confirm uses the danger style; actions laid out at 48 dp, never full-width | the 8 dialog patterns |
| `LoadingView.inline` | labelled spinner for sheets and button areas; one size per context (button 20 dp, area 32 dp), stroke 2.4 | 4 unlabelled + mixed sizes |
| `EmptyStateView` (+ inline variant) | one icon size (40), title, body, optional action | 6 ad hoc empties |
| `showWinterSnack` | one helper; 4 s with an action, default otherwise | 4 private helpers |
| **`ContextualHelpButton` + `ContextualHelpSheet`** | § 9 | the "How it works" card and class-B text |

`WinterCard`, `PrimaryButton` (becomes the primary `WinterActionButton`),
`ProgressRing`, `HabitIcon`, `FailureView` and `LoadingView` are kept and
reviewed. Theme-level moves: `textButtonTheme` and `outlinedButtonTheme`
with a 48 dp minimum, `bottomSheetTheme` (drag handle, `surface`),
`dialogTheme`, `chipTheme`, `timePickerTheme`, `inputDecorationTheme`.

### 4.5 Test support

`test/support/layouts.dart` (the 7-layout matrix, today copy-pasted 7
times) and an `expectA11yGuidelines(tester)` helper (tap target,
labelled tap target, text contrast) used by every component test and by
the screens § 3 lists as never checked.

### 4.6 Interaction and copy rules

- **Sheet** for an offer or a short task (Minimum Day, Pause, Resume,
  help); **dialog** for a confirmation of something already chosen;
  **full screen with a typed word** for irreversible, multi-row deletion
  (Restart with deletion, Delete Arc). Cancel Setup stays a dialog (it
  deletes no history).
- Dismiss labels: **"Cancel"** in confirmations; **"Not now"** for
  optional offers; **"Keep …"** only in destructive confirmations, naming
  what is kept ("Keep Arc", "Keep setup"); **"Close"** for help.
- One "Start" per flow (§ 2.3–2.6).
- An explanation appears once per screen; a repeat on a consecutive
  screen is removed unless it is class C at its own decision point.

## 5. Explanatory text inventory and classification

### 5.1 Classes

- **A. Remove**: repeats text the user has just seen, or restates the
  heading.
- **B. Move into contextual help**: useful background that isn't needed
  to make the decision on screen; one tap away through § 9's help
  button on the same screen.
- **C. Must stay visible**: informed consent, safety, irreversibility,
  data replacement, encryption limits, update compatibility, permission
  rationale at the point of request, material privacy disclosures, or
  correct operation (a state the user must see to act).
- **K. Content**: the screen's own subject (onboarding pitch, a choice's
  description, an empty state). Not clutter; listed for completeness.

### 5.2 Inventory

`file:line` refers to `6cfec77`; the paths are under `lib/features/`.
"Tests" lists tests that assert the text; changing an A or B item means
updating them in the same phase.

| ID | Text (short) | Where (`file:line`) | Class | v1.4 action | Tests |
|---|---|---|---|---|---|
| E1 | "Check off a few daily habits. Every day you show up earns XP…" | `onboarding/onboarding_screen.dart:72-79` | K | keep | — |
| E2 | templates / when to begin / "Everything stays on this device. No account." | `onboarding/onboarding_screen.dart:81-99` | K + C (privacy line) | keep | — |
| E3 | "Pick how your Winter Arc runs. You can change your habits before you start." | `new_arc/new_arc_screen.dart:152-159` | A (2nd sentence) | remove the repeat | — |
| E4 | Rolling: "Start whenever you're ready. 92 days…" | `new_arc/new_arc_screen.dart:163-165` | K | keep | — |
| E5 | Seasonal: "…Days before you join don't count against you." | `new_arc/new_arc_screen.dart:189-211` | C (choice) | keep | `phase7_accessibility_test.dart:150` |
| E6 | Reuse: "…Progress, XP and achievements start from zero." | `new_arc/new_arc_screen.dart:259-262` | C | keep | — |
| E7 | "You can add, change or remove habits before you start." | `new_arc/new_arc_screen.dart:278-281` | A | remove | — |
| E8 | "Your 92-day Arc begins when you confirm the start." / seasonal day line | `habit_setup/habit_setup_screen.dart:452-467` | A | remove (E15 / E17 say it) | — |
| E9 | "Pick the small daily actions you will show up for." | `habit_setup/habit_setup_screen.dart:207-212` | A | remove | — |
| E10 | "Hold and drag to put them in your order." | `habit_setup/setup_labels.dart:18` | B | "About habit setup" | `setup_control_flow_test.dart:431`, `:463` |
| E11 | "You've reached 8 habits, the most an Arc can have…" | `habit_setup/habit_setup_screen.dart:290-298` | C (state) | keep | — |
| E12 | "Done / not done, a count, minutes, or before a time." | `habit_setup/widgets/add_habit_sheet.dart:113-116` | K | keep | — |
| E13 | "Done / not done, on normal and Minimum Days." (×2) | `habit_setup/widgets/habit_form_sheet.dart:185-188`; `habits/widgets/habit_edit_sheet.dart:172-175` | B | "About habit setup" / "About editing habits" | — |
| E14 | "Log the time once a day, between 18:00 and 05:59. Clock-time habits keep the same target on a Minimum Day." (×2) | `habit_form_sheet.dart:241-245`; `habit_edit_sheet.dart:143-146` | C (1st) + B (2nd) | keep the window; move the Minimum Day note | — |
| E14b | "Morning check-in · counts toward the day you wake up" | `habit_setup/widgets/habit_toggle_tile.dart:86-90` | C | keep | `phase10a_flow_test.dart:591` |
| E15 | "Day 1 will be the day you start." / season variants | `habit_setup/setup_labels.dart:69-84` | C | keep (the hub's one statement) | `setup_control_flow_test.dart:337`; `phase7_lifecycle_test.dart:211`, `:240`; `phase6_flow_test.dart:164` |
| E15b | "Your Arc setup is saved. It stays here until you start it." | `habit_setup/setup_labels.dart:38-39` | C (feedback) | keep | `setup_control_flow_test.dart:335` |
| E16 | "Reminders begin once your Arc starts." | `habit_setup/setup_labels.dart:154` | C | keep | `setup_control_flow_test.dart:861` |
| E17 | "Starting begins the count today…" | `habit_setup/setup_labels.dart:175-177` | **C (consent)** | keep | `setup_control_flow_test.dart:922` |
| E18 | "Earlier days won't count against you. The season ends…" | `habit_setup/setup_labels.dart:183-186` | **C (consent)** | keep | `setup_control_flow_test.dart:718` |
| E19 | "Tap to log it for today's check-in" + bedtime dialog | `today/widgets/time_before_tile.dart:171-177`, `:216-233` | C (hint) + B (the dialog is already contextual) | keep | `phase10a_flow_test.dart:349`, `:385`, `:429`, `:456` |
| E20 | "Having a rough day? A Minimum Day still counts as a full day." (13I-B, owner choice MD-COPY option B; before: "Keep your streaks alive with a Minimum Day.") | `today/widgets/minimum_day.dart:29-34` | C (entry point) | reworded | eight files (§ 5.5) |
| E21 | "Today can be smaller." / "…Consistency beats intensity on hard days." | `today/widgets/minimum_day.dart:158-164` | K | keep | `phase2_flow_test.dart:218` |
| E22 | "Your progress so far is kept… not Perfect Days…" | `today/widgets/minimum_day.dart:191-197` | **C (consent)** | keep | — |
| E23 | "Keep moving, even if today is smaller." "Consistency beats intensity." | `today/widgets/minimum_day.dart:80-90` | A (2nd sentence, repeat of E21) | remove the repeat | `phase2_flow_test.dart:232` |
| E24 | "…XP will be adjusted…" (return to full targets) | `today/widgets/minimum_day.dart:228-232` | **C (consent)** | keep | `phase10a_flow_test.dart:184` |
| E25 | "Your previous completed Arcs will remain safe." / "Your habit choices will be cleared…" | `habit_setup/cancel_setup.dart:22-27` | **C (irreversible)** | keep | `phase5_flow_test.dart:392` |
| E26 | Today Focus Guard card: promo / "Usage Access is off…" / "Notifications are off…" | `focus_guard/focus_guard_card.dart:69`, `:77`, `:95-96`, `:184`, `:250-251` | A (promo on Today) + C (status) | promo moves to the hub; status stays | `phase11c_focus_guard_flow_test.dart:225`, `:459`; `phase11e_combined_flow_test.dart:364` |
| E26b | "Pause starts tomorrow. Today still counts." / cancel-day line | `arc_pause/pause_labels.dart:91-104` | C (state) | keep | seven sites (§ 5.5) |
| E27 | "From tomorrow… your Arc stops counting days until you resume." | `arc_pause/pause_labels.dart:39-41` | **C (consent)** | keep | `test/domain/arc_pause_rules_test.dart` |
| E28 | Pause consequences (today counts, paused days never missed, last day moves, reminders pause) | `arc_pause/pause_labels.dart:47-56` | **C (consent)** | keep | `arc_pause_flow_test.dart:135-147`, `:464` |
| E29 | Paused card and read-only lines | `arc_pause/pause_labels.dart:134-152` | C (state) | keep | `pause_layout_test.dart:278-279`; `arc_pause_flow_test.dart:226`, `:532`, `:541`; `arc_pause_read_only_test.dart:144` |
| E30 | Resume preview (new day, new last day, days paused) | `arc_pause/pause_labels.dart:163-179` | **C (consent)** | keep | `arc_pause_flow_test.dart` |
| E31 | Habits intro "Goal and on/off changes start tomorrow…" (5 variants) | `habits/habits_screen.dart:117-132` | B (default variants) + C (last-day and paused variants) | "About editing habits" | `phase3_flow_test.dart:339` (last-day variant, stays) |
| E32 | "Clock-time habits keep the same target on a Minimum Day." | `habits/widgets/habit_edit_sheet.dart:143-146` | A (repeat of E14) | remove | — |
| E33 | "A new name applies now. Goal changes start tomorrow…" | `habits/widgets/habit_edit_sheet.dart:177-184` | C (at the point of editing) | keep | — |
| E34 | Restart consequences | `arc_restart/restart_labels.dart:46-75` | **C** | keep | six files (§ 5.5) |
| E35 | Last-day / scheduled-pause notes | `arc_restart/restart_labels.dart:78-86` | **C** | keep | `restart_layout_test.dart:171`, `:202`; `arc_restart_flow_test.dart:183`, `:544`, `:636`, `:660` |
| E36 | Keep / delete old Arc; "Type RESTART to confirm" | `arc_restart/restart_labels.dart:89-94` | **C** | keep | `restart_layout_test.dart:423`; `phase12h_destructive_semantics_test.dart:88` |
| E37 | "This permanently removes:" … "cannot be undone without a backup." | `arc_restart/restart_labels.dart:156-196` | **C (irreversible)** | keep | five files (§ 5.5) |
| E38 | "Joined on Day N. Earlier days don't count against you." | `journey/journey_screen.dart:243-248` | C (1st) + B (2nd) | keep the fact; move the rule to the Legend | `phase6_flow_test.dart:608` |
| E39 | Legend footnote "Tap any day up to today…" | `journey/journey_screen.dart:384-389` | B (already in help) | keep in the Legend | — |
| E39b | "The climb starts at Day 1." | `journey/widgets/journey_path.dart:684` | K | keep | — |
| E40 | Not-joined day sheet | `journey/widgets/day_detail_sheet.dart:192-203` | B (already contextual) | keep | `phase6_flow_test.dart:630` |
| E41 | "Counts finished days; today is added when it ends. Viewing a review never changes XP or progress." | `review/weekly_review_screen.dart:217-224` | B | "About weekly reviews" | `weekly_review_screen_test.dart:239` |
| E41b | "Stats appear after your first full day this week." / "Today counts once it ends." | `review/weekly_review_screen.dart:194-196`, `:603-604` | C (state) | keep | `weekly_review_screen_test.dart:231`, `:303`, `:336`; `weekly_review_read_only_test.dart:137` |
| E42 | Consistency definition | `insights/insights_screen.dart:142-147` | B | "About Insights" | — |
| E43 | "Only days a habit was turned on count…" | `insights/insights_screen.dart:177-181` | B | "About Insights" | — |
| E44 | "Moods are shown exactly as you chose them. What you wrote is never read for insights." | `insights/insights_screen.dart:441-443` | **C (privacy)** | keep | — |
| E45 | "A minute to look back on the day. Skipping a night is fine." | `journal/journal_screen.dart:163-168` | A | remove | — |
| E46 | Read-only Journal / history notes | `journal/journal_screen.dart:201-207`; `summary/summary_screen.dart:376-383` | C (state) | keep | — |
| E47 | "Collectibles for showing up. They never change your XP." | `achievements/achievements_screen.dart:125-128` | B | "About achievements" | — |
| E48 | "Every climb you have made, newest first." (+ empty variant) | `history/arc_history_screen.dart:86-89`, `:125-128` | A (intro) + K (empty state) | remove the intro | — |
| E50 | "Pick a card. You'll see it before anything is shared." | `share/share_choice_sheet.dart:39-42` | **C (consent)** | keep | — |
| E51 | "This is the image that will be shared. NextRep never shares anything by itself." | `share/share_preview_screen.dart:193-198` | **C (consent)** | keep | — |
| E52 | "Optional nudges, scheduled on this device only. Nothing is sent anywhere." | `reminders/reminder_settings_screen.dart:145-151` | **C (privacy)** | keep, plus the new rationale (§ 2.22) | — |
| E53 | Reminder content lines | `reminders/reminder_settings_screen.dart:156`, `:168` | K | keep | — |
| E54 | Notifications not allowed | `reminders/reminder_settings_screen.dart:56-61`, `:184-186` | **C (permission)** | keep | `phase4_flow_test.dart:435`; `phase11b_hydration_flow_test.dart:201`; `phase7_lifecycle_test.dart:381`; `integration_test/phase11e_ios_smoke_test.dart:128` |
| E55 | "Reminders only arrive while a Winter Arc is running." | `reminders/reminder_settings_screen.dart:188-193` | C (state) | keep | — |
| E56 | "NextRep checks your Water progress and only nudges you when you're behind the day's pace." | `reminders/reminder_settings_screen.dart:326-329` | C (setting description) | keep | `phase11b_hydration_flow_test.dart:151-152` |
| E57 | "Hydration Coach works with the built-in Water habit in your active Arc." | `reminders/reminder_settings_screen.dart:342-344` | C (state) | keep | `phase11b_hydration_flow_test.dart:177`, `:323`, `:348` |
| E58 | Focus Guard intro incl. "It does not block apps." | `focus_guard/focus_guard_settings_screen.dart:195-206` | **C (non-blocking)** | keep | `phase11c_focus_guard_flow_test.dart:233-241` |
| E59 | "Focus Guard needs Usage Access to measure time in your chosen apps…" | `focus_guard/focus_guard_settings_screen.dart:300-306` | **C (permission rationale)** | keep; gains the privacy sentence from E63 | `phase11c_focus_guard_flow_test.dart:243-244`, `:464` |
| E60 | Notifications off / separate permissions | `focus_guard/focus_guard_settings_screen.dart:357-369` | C (state) | keep; add an action | — |
| E61 | "No apps chosen yet. Only the apps you choose are measured." | `focus_guard/focus_guard_settings_screen.dart:408-411` | **C (privacy)** | keep | `phase11c_focus_guard_flow_test.dart:290` |
| E62 | "Shared by all chosen apps." (card) / "One budget, shared by all chosen apps." (dialog) | `focus_guard/focus_guard_settings_screen.dart:474`, `:600` | A (card) + C (dialog) | keep the dialog's | — |
| **E63** | **"How it works"** card (4 lines) | `focus_guard/focus_guard_settings_screen.dart:487-528` | **B** (lines 1–3) + **C** (line 4, moved into E59) | **card removed**; § 5.4 | `phase11c_focus_guard_flow_test.dart:250`, `:255`, `:625` |
| E64 | "Focus Guard is available on Android." | `focus_guard/focus_guard_settings_screen.dart:133-136` | C (state) | keep | `phase11c_focus_guard_flow_test.dart:211` |
| E65 | Sound subtitle, "Turn on sounds to choose one.", silent / DND line | `sound/sound_settings_screen.dart:26-30` | C | keep | `sound_settings_test.dart:89`, `:99`, `:104`, `:178`, `:198`, `:634` |
| E66 | "Save all Arcs, progress, achievements and Journal entries." | `backup/data_backup_screen.dart:275-277` | K | keep | — |
| E67 | "Replace local NextRep data from a backup." | `backup/data_backup_screen.dart:285` | **C (replacement)** | keep | — |
| E68 | "Backups are stored wherever you choose. NextRep does not upload them." | `backup/data_backup_screen.dart:293-298` | **C (privacy)** | keep | — |
| E69 | "A backup includes your reflections and is not encrypted…" | `backup/data_backup_screen.dart:300-306` | **C (encryption limit)** | keep | `integration_test/phase7_release_smoke_test.dart:195-196` |
| E70 | "Restoring replaces everything on this device. Backups can't be merged." | `backup/data_backup_screen.dart:308-313` | **C (replacement)** | keep | — |
| E71 | Export dialog: "…The file is not encrypted…" | `backup/data_backup_screen.dart:35-40` | **C (encryption limit, before export)** | keep | `phase5_flow_test.dart:143`, `:147` |
| E72 | Restore dialog: "This will replace the NextRep data…" | `backup/data_backup_screen.dart:132-137` | **C (replacement)** | keep | `phase5_flow_test.dart:215` |
| E73 | Replace dialog: "…will be permanently replaced…" | `backup/data_backup_screen.dart:173-177` | **C (data loss)** | keep | — |
| E74 | About identity | `about/about_screen.dart:200-210` | K | keep | `phase11d_about_flow_test.dart:494` |
| E75 | "Updates are published on the official NextRep GitHub Releases page." / "Install a newer signed APK over your current app to keep your data." / "Don't uninstall NextRep to update." | `about/about_screen.dart:303-320` | A (1st line, repeat of E78) + **C (update compatibility)** | keep lines 2–3 | `phase11d_about_flow_test.dart:893` |
| E75b | "Only checks GitHub when you tap." | `about/about_screen.dart:351` | **C (network privacy)** | keep | `phase11d_about_flow_test.dart:41`; `phase11e_lifecycle_test.dart:515`; `phase11e_combined_flow_test.dart:375` |
| E76 | iOS: releases are Android only | `about/about_screen.dart:86-93` | C (state) | keep | `phase11d_about_flow_test.dart:853`; `integration_test/phase11d_about_smoke_test.dart:52` |
| E77 | About privacy card | `about/about_screen.dart:451-476` | **C (privacy)** | keep | — |
| E78 | "Official NextRep releases are published only on this repository's Releases page." | `about/about_screen.dart:116-119` | **C (update safety)** | keep | — |

**Totals:** class A, 12 removals (whole items or repeated sentences: E3,
E7, E8, E9, E23, E26-promo, E32, E45, E48, E62-card, E75 line 1, plus the
About "SETTINGS" card and two duplicated titles, which aren't E-items);
class B, 11 moves into help (E10, E13, E14 2nd, E31, E38 2nd, E41, E42,
E43, E47, E63 lines 1–3; E19, E39 and E40 are already contextual); the
rest is C or K. **No class-C item is removed or moved.**

### 5.3 Must stay visible (class C)

These stay on screen, without any tap, at the decision they inform. 13D
adds a test for each that it touches, proving it is visible on the
screen without opening a help sheet.

| Category the owner listed | Items |
|---|---|
| Permission rationale at the point of request | E59 (Usage Access, now with the privacy sentence); the new notification rationale beside each reminder switch (§ 2.22); E54, E60 (state after a refusal) |
| Focus Guard is non-blocking | E58 "It does not block apps." |
| Backup encryption limit before exporting | E69 (screen), E71 (export dialog) |
| Data replacement before restoring | E67, E70, E72, E73 |
| Irreversible deletion | E25 (Cancel Setup), E37 (Delete Arc), restart's delete note |
| Restart consequences and confirmation | E34, E35, E36 |
| Update compatibility and uninstall | E75 lines 2–3, E78 |
| Material privacy and security disclosure | E2's privacy line, E44, E50, E51, E52, E61, E68, E75b, E77 |
| Consent for other lifecycle choices | E17, E18 (start), E22, E24 (Minimum Day), E27, E28, E30 (pause / resume), E6 (reuse) |
| Correct operation (state the user must see) | E11, E14 1st, E14b, E15, E15b, E16, E19 hint, E20, E26 status, E26b, E29, E31 last-day / paused variants, E33, E38 1st, E41b, E46, E55, E56, E57, E64, E65, E76 |

### 5.4 "How it works": the complete list

A case-insensitive search of `lib/`, `test/` and `integration_test/`
finds **one** "How it works": `_HowItWorks` in
`lib/features/focus_guard/focus_guard_settings_screen.dart:487-528`
(heading `:500`). Its lines and their v1.4 places:

| Line | Class | Goes to |
|---|---|---|
| "Android checks usage in the background when it can. Checks are usually around 15 minutes apart, but your device may delay them." | B | the "About Focus Guard" sheet; on screen, replaced by the honest status line of [PHASE_13A.md § J](PHASE_13A.md#j-focus-guard-reliability) (e.g. "Checks run when Android allows; this can be delayed") |
| "If NextRep is force-stopped, checks resume when you open it again." | B | the sheet |
| "At most one reminder a day. Reaching the budget never affects your habits, XP or streaks." | B | the sheet |
| "Today's time is read from Android when needed. It is never stored as history or sent anywhere." | C (privacy, part of the Usage Access decision) | **visible**, inside E59's rationale; also repeated in the sheet |

Tests to update in 13D: `test/features/phase11c_focus_guard_flow_test.dart:250`
and `:255` (assert lines 1–2: open the sheet first) and `:625` (uses the
heading as a scroll target in the 2× text test: scroll to the help
button instead).

The other long explanatory blocks found by the inventory (not titled
"How it works") are the Habits intro E31, the Insights definitions
E42 / E43 and the Weekly Review footnote E41; each moves into its
screen's help sheet.

### 5.5 Tests that assert explanatory text

Changing an A or B item updates these in the same PR (never deleted to
make a change pass):

- E20 "Having a rough day?": `test/features/phase2_flow_test.dart`,
  `phase10a_flow_test.dart`, `arc_pause_flow_test.dart`,
  `phase7_accessibility_test.dart`, `completion_sound_flow_test.dart`,
  `integration_test/phase2_smoke_test.dart`. **Unchanged** (class C).
- E26b `bannerTomorrow`: `pause_layout_test.dart`,
  `arc_pause_flow_test.dart`, `arc_restart_flow_test.dart`. Unchanged.
- E34 / E37: `arc_restart_flow_test.dart`, `restart_layout_test.dart`,
  `phase12h_destructive_semantics_test.dart`, `phase5_flow_test.dart`.
  Unchanged.
- **Changing:** E10 (`setup_control_flow_test.dart`), E23
  (`phase2_flow_test.dart:232`), E26 promo
  (`phase11c_focus_guard_flow_test.dart:225`), E31 default variants
  (`phase2_flow_test.dart:282` asserts the SnackBar, which stays), E38
  (`phase6_flow_test.dart:608`), E41 (`weekly_review_screen_test.dart:239`),
  E63 (`phase11c_focus_guard_flow_test.dart:250`, `:255`, `:625`).

The integration smokes of phases 3–6 are already stale
([PHASE_12I.md § E3](PHASE_12I.md#e3-ios)); 13H refreshes them.

## 6. Screen redesign priorities

Ranked by user value against risk. "Phase" is the roadmap phase.
Behaviour changes are navigation and presentation only unless stated.

| # | Screen / area | Current [src] | Proposed | Why it helps | Components | Behaviour change | Regression tests | Cx / risk | Phase |
|---|---|---|---|---|---|---|---|---|---|
| P1 | **Settings hub** | 5 destinations, 29 entry points, no hub | one `/settings` hub reachable from Today, History, Summary and the setup hub | one place to find every setting in every state | `SettingsNavRow`, `StatusChip`, `WinterPageScaffold` | new route; old routes kept | every `/settings/*` route and notification tap still resolves; entry from each state | M / low | 13D |
| P2 | **Today header and fold** | 5 icon actions; ⋮ with one item; Edit habits and Minimum Day below everything; promo card permanent | 3 actions (Achievements, Settings, More); "This week" line; habits → rough day → Focus Guard meter | fewer competing actions; daily actions first; calmer screen | `SectionHeader`, `StatusChip`, menu | Share, Reminders, Sound and Edit habits one level deeper; promo leaves Today | the eight E20 files; header at 2× / 360 dp; tap targets; C-4 label order | L / high | 13C |
| P3 | **Focus Guard settings** | switch above its prerequisites; no notifications action; "How it works" at the bottom | checklist order; actionable notifications; help sheet; honest status | set-up in the order Android requires; no dead end | `SettingsRow`, `InlineNotice`, help | the notifications action opens system settings | `phase11c_focus_guard_flow_test.dart`; native channel tests if a method is added | M / medium | 13D |
| P4 | **Setup funnel** | three "Start" buttons; two hub buttons doing one thing; repeated copy | one "Review & Start" on the hub; "Review" / "Continue" / "Confirm & Start"; duplicates removed | the label matches what happens; Confirm stays the only start | `WinterActionButton` | labels only | `setup_control_flow_test.dart`, `phase7_lifecycle_test.dart`, `phase6_flow_test.dart` | S / medium | 13C |
| P5 | **Explanatory copy** | § 5: 12 A and 11 B items | removed or moved | less reading before acting | `ContextualHelpButton` / sheet | none | § 5.5 | M / medium | 13C (A), 13D (B) |
| P6 | **Habit tiles (numeric)** | no large-text branch; label starts with the value; emoji spoken | stacked at > 1.3×; "Water, 3 of 8 glasses"; plain label | readable at 2×; screen readers hear the habit first | `statValue`, `WinterProgressBar` | none (tracking calls untouched) | layout sweep; semantics label tests | M / medium | 13C |
| P7 | **Confirmations and destructive actions** | 8 dialog patterns; setup "Remove" untinted and unconfirmed; mixed dismiss labels | `confirmDialog` / destructive variant; § 4.6 labels; setup remove confirmed | predictable; no silent loss of a configured habit | `confirmDialog`, `WinterActionButton` | one extra confirmation for setup removal | `phase12h_destructive_semantics_test.dart`, setup tests | S / low | 13B (component), 13C (use) |
| P8 | **Hydration Coach and notification permission** | inside Reminders; two chained pickers; prompt without rationale | own screen; one active-hours sheet; rationale beside the switch | finds it; can't lose half an edit; knows why Android asks | `SettingsSwitchRow`, sheet | new route `/settings/hydration` | `phase11b_hydration_flow_test.dart`, `phase4_flow_test.dart` | M / medium | 13D |
| P9 | **Secondary destinations** | Weekly Review only from Journey; Insights only from History; Path / Calendar forgotten | review from Today; Insights from Summary; view remembered for the session | 1 tap less; fewer dead ends | links | navigation only | navigation tests | S / low | 13C |
| P10 | **Shared states and components** | 5 pills, 4 bars, 4 unlabelled spinners, 6 ad hoc empties | § 4.4 | consistent look; screen readers hear progress | § 4.4 | none | component tests; layout sweep | M / low | 13B |
| P11 | **Duplicated titles and the About Settings card** | Data & Backup, About, Focus Guard repeat their title; About lists only Sound | one title; card removed | less noise | `WinterPageScaffold` | none | `phase11d_about_flow_test.dart` | S / low | 13D |

Not prioritised (kept as is): the Calendar, Restart and Delete content,
Confirm & Start, Sharing, the update-check states, Onboarding.

## 7. Textual wireframes

Narrow phone, 360 dp, 1× text. `[ ]` is a button, `( )` a chip, `›` a
navigation row, `ⓘ` a `ContextualHelpButton`.

### 7.1 Today (13C; 13G fills the focus line)

```
┌──────────────────────────────────────────┐
│ WINTER ARC                 🏆3/32  ⚙  ⋮  │  ← 3 actions, 48 dp each
│ ┌──────────────────────────────────────┐ │     ⋮: Share progress · Edit habits · Pause Arc
│ │ (MILESTONE) (MINIMUM)    scene        │ │
│ │ Day 18 of 92 · Thu 3 Dec        ◯ 67% │ │  ← hero unchanged in content
│ │ XP 1,240 ▸ Level 4 ━━━━━━━━━░░░       │ │
│ │ Perfect streak 3 · Next: Day 21       │ │  ← no emoji in the spoken label
│ └──────────────────────────────────────┘ │
│ Week 3 · 2 of 4 full days             ›  │  ← opens this week's review
│ ◎ This week's focus: Reading    Change   │  ← reserved; filled only by 13G
│                                          │    (WEEKLY_FOCUS_SPEC.md § 7.1)
│                                          │
│ Today's habits                 4 of 6 done│
│ ┌ Water          3 of 8 glasses  [−] [+]┐│  ← stacks above 1.3×
│ ┌ Workout       10 of 30 min     [−] [+]┐│
│ ┌ Read 10 pages                    [✓]  ┐│
│ ┌ Sleep before 23:00     Tap to log     ┐│
│                                          │
│ Having a rough day?                   ›  │  ← unchanged copy (C)
│ Focus Guard  42 of 60 min ━━━━━━░░    ›  │  ← only when on or needs attention
└──────────────────────────────────────────┘
```

Paused: the header shows Achievements and Settings (today's paused
header has Reminders, Sound and Achievements; Reminders and Sound move
into the hub); the paused card, with Resume and "Restart with this
setup", is unchanged (C).

### 7.2 Settings hub (13D)

```
┌──────────────────────────────────────────┐
│ ← Settings                               │
│ REMINDERS                                │
│  Reminders            Daily 20:00 · On › │
│  Hydration Coach      Balanced · On    › │
│ FOCUS                                    │
│  Focus Guard          (NEEDS USAGE ACCESS)›│  ← StatusChip; Android only
│ FEEDBACK                                 │
│  Sound & Feedback     Ice Crystal · On › │
│ YOUR DATA                                │
│  Data & Backup                         › │
│ NEXTREP                                  │
│  About NextRep        Version 1.4.0    › │
└──────────────────────────────────────────┘
```

When Focus Guard was never set up, its row reads "Stay aware of time in
chosen apps" (the promo that left Today). Status text is read-only; every
row opens the existing screen.

### 7.3 Setup funnel (13C)

```
Habit Setup                    Review Setup               Confirm & Start
 Choose your habits      ⓘ      Review Setup                Start your Winter Arc?
 ≡ Water   8 glasses  ●  ⋮      1. Water · 8 · min 4        Day 1  Thu 3 Dec
 ≡ Read    10 pages   ●  ⋮      …                           Day 92 Wed 2 Mar
 [+ Add habit]                  Reminders begin once…      Starting begins the count today… (C)
 [Review]           (filled)    [Continue]   (filled)      [Confirm & Start Challenge]
 [Save for Later]               [Edit Setup] [Save for Later] [Save for Later]
 Cancel setup
```

### 7.4 Focus Guard settings (13D)

```
┌──────────────────────────────────────────┐
│ ← Focus Guard                         ⓘ  │  ← "About Focus Guard"
│ A gentle reminder when your chosen apps  │
│ reach a daily budget. It does not block  │  ← E58 (C)
│ apps.                                    │
│ 1  Usage Access              Not allowed │
│    Focus Guard needs Usage Access to     │  ← E59 + privacy sentence (C)
│    measure time in the apps you choose.  │
│    Only those apps are read, on this     │
│    device; nothing is stored as history  │
│    or sent anywhere.                     │
│    [Allow Usage Access]                  │
│ 2  Apps                     None chosen  │
│    [Choose apps]                         │
│ 3  Daily budget                    1 h   │
│ 4  Notifications                     Off │
│    [Open notification settings]          │  ← new action
│ ─────────────────────────────────────────│
│ Focus Guard                     (switch) │  ← enabled once 1–2 are done;
│ Needs Usage Access and at least one app. │    otherwise says what's missing
│ Checks run when Android allows; they can │  ← honest status (G12)
│ be delayed.                              │
└──────────────────────────────────────────┘
```

### 7.5 Contextual help sheet (13B component, 13D content)

```
┌──────────────────────────────────────────┐
│                 ───                      │  ← drag handle
│ About Focus Guard                        │  ← header semantics, gets focus
│ • Android checks usage in the background │
│   when it can; checks are usually about  │
│   15 minutes apart and may be delayed.   │
│ • If NextRep is force-stopped, checks    │
│   resume when you open it again.         │
│ • At most one reminder a day. It never   │
│   affects habits, XP or streaks.         │
│ • Today's time is read from Android when │
│   needed; never stored or sent anywhere. │
│                              [Close]     │
└──────────────────────────────────────────┘
```

### 7.6 Hydration Coach (13D)

```
┌──────────────────────────────────────────┐
│ ← Hydration Coach                     ⓘ  │
│ Hydration Coach                 (switch) │
│ NextRep checks your Water progress and   │  ← E56 (C)
│ only nudges you when you're behind the   │
│ day's pace.                              │
│ Reminder style  ○ Gentle ● Balanced ○ …  │
│ Active hours            08:00 – 20:00  › │  ← one sheet: Start, End, [Save] [Cancel]
└──────────────────────────────────────────┘
```

## 8. Navigation improvements

- **Keep the architecture.** Four tabs, `go_router`, the
  `StatefulShellRoute`, every existing route path and every redirect.
  No fifth tab, drawer or router rewrite (out of scope in the roadmap).
- **Add `/settings`** (root navigator, like the other settings screens):
  the hub of § 7.2. Entry points:
  - Today header (active and paused): the gear;
  - History tab header: the gear replaces four icons; "Insights" stays;
  - Summary (home and past Arcs): a gear next to "Arc options";
  - saved-setup hub: one "Settings" row instead of six links;
  - the Journal bell (Reminders) stays as a contextual shortcut;
  - Onboarding keeps "Restore from a backup" and About.
- **Add `/settings/hydration`** for Hydration Coach (§ 2.23).
- **Shorter paths:** Weekly Review from Today (2 → 1 tap); Insights from
  Summary; Path / Calendar remembered for the session.
- **Back and insets:** every new screen uses `WinterPageScaffold`
  (`SafeArea`, bottom inset). Predictive back stays off (**DEFER**: it
  needs a manifest change and a `PopScope` review of the guarded flows).
  [device] 3-button navigation and gesture navigation, portrait and
  landscape, Android 15+ edge-to-edge.
- **Unchanged:** a tab switch still clears the SnackBar (and its Undo).
  Keeping Undo across tabs isn't proposed: the 4 s Undo belongs to the
  screen where the action happened.

## 9. Contextual-help component

One component pair, built in 13B and filled in 13D.

**`ContextualHelpButton`**

- `IconButton` with `Icons.info_outline`, **48 × 48 dp**, tooltip and
  semantics label **"About {topic}"** (e.g. "About Focus Guard"), button
  role, `onTapHint` "Opens help".
- Placed in the app bar's actions or as the trailing element of a
  `SectionHeader`; at most one per section; never the only place a
  class-C sentence appears.
- Keyboard: in the focus order; Enter and Space activate.

**`ContextualHelpSheet`**

- `showModalBottomSheet` through the theme: drag handle, `surface`,
  `isScrollControlled`, `useSafeArea`, max height 90 %, scrollable at
  any text scale (no fixed heights).
- Content: a title (header semantics, receives focus on open) and 2–6
  short paragraphs or bullets as **constant Dart strings**. No markdown,
  HTML, images loaded at run time, links out of the app or remote
  content. **No network**: the component takes no client and makes no
  request.
- Dismissal: drag down, tap outside, system back, Esc on a keyboard, or
  "Close" (a 48 dp text button). Focus returns to the help button (the
  modal route's default). **No navigation** from the sheet, so no dead
  end; the screen keeps its scroll position.
- Reduced motion: when `context.motion.reduced`, the sheet opens and
  closes without animation (`sheetAnimationStyle`), checked by the "no
  scheduled frame after show" test used elsewhere.
- Large text and landscape: tested at 2× / 360 dp and 568 × 320.
- Contrast: body text ≥ 4.5:1 on `surface` (textPrimary 16.0:1,
  textSecondary 6.2:1, computed from the token values).
- Semantics: one `Semantics(scopesRoute, namesRoute, explicitChildNodes)`
  route; each bullet its own node.

**Help topics in v1.4** (13D): About habit setup, About editing habits,
About the Journey (the existing Legend), About weekly reviews, About
Insights, About achievements, About Hydration Coach, About Focus Guard.

## 10. Accessibility

Requirements for every screen and component that v1.4 touches (the
Phase 12H rules, kept and extended):

| # | Requirement | How it is checked |
|---|---|---|
| X1 | Every interactive control ≥ 48 × 48 dp and labelled | `androidTapTargetGuideline`, `labeledTapTargetGuideline` through `expectA11yGuidelines` |
| X2 | Text ≥ 4.5:1; glyphs and outlines ≥ 3:1; no `textPrimary` on `accent` / `danger` | `textContrastGuideline`; a scheme test over every on-pair (DS1) |
| X3 | No overflow, clipping or sideways scroll at 360 × 800 1× and 2×, 320 × 568 1.5×, 568 × 320 and 800 × 360 1.3× | the shared layout matrix (§ 4.5) |
| X4 | Reduced motion: no scheduled frame after a screen or sheet settles; the scene stops | existing reduced-motion tests, extended to the new components |
| X5 | Screen-reader order follows the visual order; headings marked; state in words (not colour or emoji) | semantics tests; [device] TalkBack swipe order (U-2) |
| X6 | Every spinner and progress bar has a label | DS6 |
| X7 | Hardware keyboard: every control reachable and operable; Esc closes sheets and dialogs | focus-traversal tests on the hub, the help sheet and Focus Guard |
| X8 | System insets respected in portrait and landscape with gesture and 3-button navigation | [device] emulator, 13C / 13D |
| X9 | High contrast honoured where § 4.1 applies | contrast tests with `highContrast: true` |
| X10 | Help never hides a class-C item | D3 |

Known items carried into v1.4 (planned in
[PHASE_13A.md § I](PHASE_13A.md#i-accessibility-and-technical-debt)):
C-4 (label order, closed by P6), U-1 / U-2 (TalkBack on a phone), H-3
(reorder animation under reduced motion), the emoji label, the binary
tile's two targets (card and check) [device], and the Habits cards'
semantics [device]. The widgets' own rules are in
[ANDROID_WIDGET_SPEC.md](ANDROID_WIDGET_SPEC.md).

## 11. Acceptance criteria

### 13B: design system (DS1–DS10)

| # | Criterion |
|---|---|
| DS1 | A test computes the contrast of every `ColorScheme` on-pair the app uses (`onPrimary`/`primary`, `onError`/`error`, `onPrimaryContainer`/`primaryContainer`, `onSurface`/`surface`, `onSurfaceVariant`/`surface`): all ≥ 4.5:1. The existing contrast tests still pass |
| DS2 | Text and outlined buttons have a 48 dp minimum from the theme; no local `minimumSize` override remains except in share art; visible button heights are 48 or 56 only (dialog actions 48) |
| DS3 | No raw spacing, radius or font-size literal outside `lib/app/theme/` and `lib/features/share/` (a source-scanning test with an explicit allowlist) |
| DS4 | `SectionHeader`, `SettingsRow` family, `StatusChip`, `WinterProgressBar`, `WinterActionButton`, `ChoiceCard`, `InlineNotice`, `confirmDialog`, `LoadingView.inline`, `EmptyStateView`, `showWinterSnack` exist with widget tests for semantics, 48 dp targets, contrast, 2× / 360 dp, landscape and reduced motion |
| DS5 | The five bespoke pills and the four bar copies are replaced; their screens' existing tests pass |
| DS6 | Every `CircularProgressIndicator` / `LinearProgressIndicator` in `lib/` has a semantics label (a source-scanning test or a semantics sweep) |
| DS7 | `ContextualHelpButton` / `ContextualHelpSheet` meet every point of § 9: 48 dp, label "About {topic}", keyboard activation, Esc / back / drag / Close dismissal, focus return, no animation under reduced motion, 2× / 360 dp and 568 × 320 without overflow, no import of `package:http` or `url_launcher` |
| DS8 | `test/support/layouts.dart` and `expectA11yGuidelines` replace the seven copies of the layout matrix with no loss of cases |
| DS9 | The theme sets `textButtonTheme`, `outlinedButtonTheme`, `bottomSheetTheme`, `dialogTheme`, `chipTheme`, `timePickerTheme`, `inputDecorationTheme`; the time picker's selected text is ≥ 4.5:1 |
| DS10 | **No behaviour, copy or navigation change**: the full existing suite passes; any test edited only because a private widget was renamed is listed in the PR |

### 13C: core screens (C1–C13)

| # | Criterion |
|---|---|
| C1 | Today's header shows at most three actions at 360 dp 1× and no overflow at 2×; Share, Edit habits and Pause (when offered) are in More; every action has a tooltip and label |
| C2 | Today's order is habits → "Having a rough day?" → Focus Guard meter; the promo card is absent from Today; the meter and access-off states still appear |
| C3 | Only Confirm & Start starts an Arc; the hub has exactly one action leading to Review; first launch to Today still takes the same 5 taps with E17 / E18 visible |
| C4 | Each class-A sentence of § 5.2 is gone; each remaining explanation appears once per screen |
| C5 | Numeric tiles stack above 1.3× text; spoken labels start with the habit name ("Water, 3 of 8 glasses…"); no emoji is spoken |
| C6 | The habit edit sheet's stepper is one semantics node ("Daily goal, 8 glasses"), like the setup form's |
| C7 | The four spinners of § 2.28 are labelled |
| C8 | Removing a habit in setup asks for confirmation (or offers Undo, if 13C proves the restore) |
| C9 | Today's "This week" line opens the current week's review; Journey remembers Path / Calendar until the app is closed |
| C10 | Summary links to Insights; its buttons follow DS2 |
| C11 | **No rule, stored value or tracking call changes**: domain and repository tests unchanged; Today's actions reach `HabitTrackingService` exactly as before (call-site review in the PR) |
| C12 | The layout sweep covers every changed screen; emulator check at 2× / 360 dp and landscape for Today, setup and Journey [device] |
| C13 | The owner signs off the copy |

### 13D: settings and contextual help (D1–D12)

| # | Criterion |
|---|---|
| D1 | `/settings` is one tap from Today (active and paused), the History tab, Summary and the saved-setup hub; it lists Reminders, Hydration Coach, Focus Guard (Android), Sound & Feedback, Data & Backup and About with read-only status |
| D2 | Every existing `/settings/*` route, notification tap and Focus Guard nudge tap opens the same screen as in v1.3.0 |
| D3 | Each class-B item is reachable through its screen's help button; **each class-C item of § 5.3 that the phase touches has a test proving it is visible without opening help** |
| D4 | Focus Guard lists its prerequisites in order; the switch says what is missing; "Open notification settings" opens the system's notification settings for NextRep; no new permission |
| D5 | Focus Guard's status never names an exact time a check will run; the GO items of [PHASE_13A.md § J](PHASE_13A.md#j-focus-guard-reliability) are implemented as specified there |
| D6 | Hydration Coach has its own screen; active hours are edited in one sheet; Cancel changes nothing |
| D7 | Each reminder switch shows the notification rationale before Android's prompt while notifications aren't allowed |
| D8 | About has one title, no Settings card, and the update-safety lines E75 (2–3) and E78 visible |
| D9 | Data & Backup's E67, E69–E73 are unchanged and visible at their decision points |
| D10 | Help sheets contain only constant text; no network request is possible from them |
| D11 | Tap-target, labelled-target and contrast guidelines pass at 1× and 2× on the hub, Reminders, Hydration Coach, Focus Guard (and app picker), Sound, Data & Backup and About |
| D12 | The owner signs off the hub, the removed and moved texts and the Focus Guard wording |

## 12. Open questions for the owner

| Question | Recommendation | Decision |
|---|---|---|
| Move Share, Reminders and Sound off Today's header | yes (three actions) | G2 |
| Move the Focus Guard promo from Today to the hub | yes | G2 |
| "Log to goal" for count / duration habits | DEFER to v1.5 (a tracking-rule change) | G2a |
| Settings hub at `/settings`, no fifth tab | yes | G3 |
| Gutters 16 (tabs) / 24 (pushed screens), max width 600 | yes | G4 |
| Help as a bottom sheet with constant text | yes | G5 |
| Light theme | DEFER | G4 |
