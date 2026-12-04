# Phase 13B: NextRep v1.4.0 design system and shared UI foundations

Theme: **Arc Companion — Simpler, Smarter, Closer.** Implements the
design-system part of [UI_UX_V1_4_SPEC.md](UI_UX_V1_4_SPEC.md) (§ 3, § 4,
§ 9, § 10 and the acceptance criteria DS1–DS10 of § 11), as scheduled in
[V1_4_ROADMAP.md](V1_4_ROADMAP.md#13b-design-system-and-shared-ui-foundations).
Authorized by the owner after Gate 13A
([PHASE_13A.md § R](PHASE_13A.md#r-gate-13a-outcome-review-merge-and-phase-13b-authorization)).

**Status: PROPOSED** (PR open, not merged; awaiting Gate 13B). v1.4.0
is not published; the version stays `1.3.0+4`.

## 1. Verified baseline

Verified on 4 December 2026 against GitHub and the source, read-only,
before any change.

| Item | Expected | Verified | Evidence |
|---|---|---|---|
| PR #34 (Phase 13A) | merged | merged **2026-12-04 19:16:00 UTC**, merge commit `751df2fc2160d5e80253cf63ef138a81b6611017` | `gh pr view 34` |
| Reviewed final PR head | `7c4319de9f79d4f6caa31322eda65dea79377c8f` | same (`headRefOid`) | `gh pr view 34` |
| PR-head CI | run 47397564557, both jobs passed | **success**: "Format, analyze and test" ✓, "Android builds and permission audit" ✓ | `gh run view 47397564557` |
| `main` | `751df2fc2160d5e80253cf63ef138a81b6611017` | same; unchanged at the start and the end of the baseline check | `git rev-parse origin/main` |
| Post-merge CI | run 47406495451 | **success** (push, head `751df2f`): "Format, analyze and test" ✓ 19:37:33 UTC, "Android builds and permission audit" ✓ 19:44:58 UTC. Implementation started only after both were green | `gh run view 47406495451` |
| Open PRs | none unexpected | **none** | `gh pr list --state open` |
| Latest release | v1.3.0 | **v1.3.0** (Latest), unchanged | `gh release list` |
| Release commit | `bba684be890ea784d3e595d5b712a61b13659a82` | recorded in [PHASE_12I.md § X](PHASE_12I.md#x-publication-outcome-gate-p); tag not touched | — |
| Published APK SHA-256 | `a706759703f8894c2ef33772bb7d48a04e23fb0685b0e0639ffce8997754ec7f` | recorded; no APK downloaded, signed or published in 13B | [PHASE_12I.md § X](PHASE_12I.md#x-publication-outcome-gate-p) |
| Signer SHA-256 | `65b70cd096d1bbf2c0f50ee02f4b55974625cc4cdbead739225f0675afc8f0ba` | recorded; no signing material used | — |
| Version | `1.3.0+4` | `version: 1.3.0+4` | `pubspec.yaml:19` |
| Package | `com.nextrep.nextrep` | `namespace` and `applicationId` | `android/app/build.gradle.kts:24`, `:38` |
| Schema | v7 | `schemaVersion => 7` | `lib/core/database/app_database.dart:67` |
| Backup | writer 4, readers 1–4 | `formatVersion = 4`, `readableVersions = {1, 2, 3, 4}` | `lib/domain/backup/backup_document.dart:45`, `:49` |
| Achievements | 32 | pinned at 32 | `test/app/phase12i_release_test.dart:116` |
| Permissions / components | 7 / 19 | CI's exact-set audit of the release APK (7 permissions); 19 components recorded by Phase 12I for the official APK | `.github/workflows/flutter-ci.yml` |
| Baseline test suite | — | **2,460 passed, 0 failed, 0 skipped** (`flutter test`, Flutter 3.47.5, in the 13B worktree at `751df2f`) | local run |

**Worktree isolation.** The trusted signing checkout `~/labs/NextRep`
was inspected without reading secrets: branch
`phase/11b-smart-hydration` at `15392ce`, clean, nothing unpushed,
`android/key.properties` present (not opened). It was not modified. All
18 existing worktrees were clean with nothing unpushed. No branch or
directory named for 13B existed. Phase 13B works in
`~/labs/NextRep-13B` on `phase/13b-v1.4-design-system`, created from
`751df2f`; it holds no `key.properties`, so any release build there is
signed with the debug key.

## 2. Approved scope

**Allowed:** design tokens; theme configuration; typography; shared UI
components; contextual-help infrastructure (no real content);
accessibility improvements covered by DS1–DS10; mechanical replacement
of duplicated presentation components; shared test infrastructure;
component and regression tests; documentation.

**Not allowed (and not done):** screen redesigns; new routes; the
Settings hub; removing or moving explanatory copy; Focus Guard or
Hydration Coach product changes; Android widgets; Weekly Focus; database
or backup changes; habit, XP, achievement or streak rule changes; new
dependencies; new Android permissions or components; signing or release
configuration; a version increment.

## 3. Design-system implementation

Commits on `phase/13b-v1.4-design-system` (base `751df2f`):

| Commit | What |
|---|---|
| `docs: record Phase 13A approval and 13B baseline` | § R of PHASE_13A, PROJECT_STATE, § 1–2 here |
| `feat: establish accessible Winter design tokens and theme` | on-roles, high-contrast palette, tokens, `WinterText`, component themes |
| `feat: add shared Winter UI components` | the shared widgets of § 6 and their tests |
| `feat: add contextual help foundations` | `ContextualHelpButton` / `ContextualHelpSheet` (§ 7) |
| `fix: size Winter text and dialog styles like the type ramp widgets read` | a defect the full suite caught in the theme commit (below) |
| `refactor: consolidate repeated presentation components` | the mechanical replacements of § 8 |
| `test: share layout matrices and guard the design system` | `layouts.dart`, source scans, high-contrast and guideline sweeps, CI step |
| `docs: record Phase 13B qualification` | this section onwards, PROJECT_STATE |

**Theme.** `buildWinterTheme([WinterColors? palette])` builds the
standard theme and, with `WinterColors.highContrast`, the theme
`MaterialApp` uses for `highContrastTheme` and `highContrastDarkTheme`
(the app is dark only). Both themes are built once, as top-level finals
in `lib/app/app.dart`, so a rebuild of the app never hands
`AnimatedTheme` a new `ThemeData` (a `ThemeData` holding
`WidgetStateProperty` closures is never `==` to a rebuilt one, so every
rebuild animated the theme for 200 ms, ignoring reduced motion; this was
true at the baseline too and is fixed here). `WinterText` and
`WinterButtonStyles` have value equality for the same reason.

**The sizing defect (fixed in its own commit).** `ThemeData.textTheme`
holds no sizes or line heights: `Theme.of(context)` merges in the
script's geometry when a widget reads it. `WinterText` and the dialog
title and message styles are read without that merge, so in the theme
commit they fell back to the 14 sp default (the Today ring's 16 sp
percentage shrank; a 12E2 contrast check over the hero caught the
shift). They are now built from `Typography.englishLike` merged with the
text theme, which is exactly what `Theme.of` produces for this
English-only app, and `design_system_theme_test.dart` compares each
style's size, height and baseline with what a widget reads (the earlier
assertion compared two missing sizes, `null == null`). Both new tests
fail with the fix reverted.

## 4. Color and contrast measurements

Computed from the scheme (WCAG 2.x relative luminance), before (`751df2f`)
and after; asserted in `test/app/design_system_theme_test.dart`
("DS1: every ColorScheme on-pair the app uses is at least 4.5:1", 11
pairs × 2 palettes).

| Pair | Before | After |
|---|---|---|
| `onPrimary` / `primary` (text on the accent: filled buttons, time-picker selection, check marks) | **2.61** | **6.95** |
| `onError` / `error` (text on danger) | **2.71** | **6.68** |
| `onPrimaryContainer` / `primaryContainer` | 2.61 | 6.95 |
| `onErrorContainer` / `errorContainer` | 2.71 | 6.68 |
| `onSecondary` / `secondary` | 12.43 | 12.43 |
| `onSurface` / `surface` | 16.02 | 16.02 |
| `onSurfaceVariant` / `surface` | 6.20 | 6.20 |
| `onSurface` / `surfaceContainerHighest` | 13.86 | 13.86 |
| `onSurfaceVariant` / `surfaceContainerHighest` | 5.37 | 5.37 |
| `onSecondaryContainer`, `onTertiaryContainer` / their containers | 12.43 | 12.43 |

High-contrast palette (only `glass`, `glassBorder` and `outline`
change; every text pair above is identical):

| Pair | Standard | High contrast |
|---|---|---|
| `outline` / `surface` | 1.44 | **3.81** |
| `outline` / `background` | 1.63 | **4.31** |
| card border (`glassBorder`) / `surface` | 1.76 (blended) | **3.81** (opaque `#63769E`) |
| card fill (`glass`) | translucent `#B3101A30` | opaque `surface` |

**Measured on the emulator** (screenshot pixels, same synthetic data,
360 dp, 1×; § 10): the time picker's selected hour and selected dial
number **2.61 → 6.95** (white `#F2F6FF` on `#4C9BFF` before, `#070B18`
on it after); the danger "Cancel Setup" dialog action 6.68 in both
builds (its dark text dates from Phase 12H; 13B only changed its size);
with Android's colour contrast set to high, the habit-card border
**1.54 → 3.14** against the scene behind the card and **1.77 → 3.81**
against the card.

Not changed (recorded for Gate 13B, § 17): in the **standard** palette,
card borders and `outline` stay at 1.44–1.76:1, as in v1.3.0. They are
decorative edges; every control is also identified by its text (≥ 4.5:1)
or icon. Raising them is a visible change to every card.

## 5. Token changes

All in `lib/app/theme/winter_tokens.dart`; nothing outside the theme
defines a spacing, radius or font size any more (DS3, § 13).

| Token | Values | Notes |
|---|---|---|
| `WinterSpacing` | `xxs` 2 (new), `xs` 4, `sm` 8, `smd` 12 (new), `md` 16, `lg` 24, `xl` 32, `xxl` 48; `gutterDense` = `md`, `gutterComfortable` = `lg` (new) | `sm + 2` (10 dp) sites became `smd` (12 dp) |
| `WinterRadii` | `xs` 8, `sm` 12, `md` 16, `lg` 20, `xl` 24, `sheet` 28, `pill` 999 (new names); `card` = `lg` 20, `button` = `md` 16 (unchanged values) | the hero's `card + 4` is `xl` |
| `WinterLayout` (new) | `contentMaxWidth` 600, `largeTextScale` 1.3, `isLargeText(context)` | replaces four `600` literals, two `560`s, six `> 1.3` checks and two `1.3` constants |
| `WinterOpacity` (new) | `tintFill` .14, `tintSelected` .28, `accentBorder` .7, `scrim` .55 | the pills' fills and borders |
| `WinterSizes` (new) | `minTarget` 48, `primaryAction` 56, `stateIcon` 40, `buttonSpinner` 20, `areaSpinner` 32, `spinnerStroke` 2.4, `progressBar` 6 | |
| `WinterColors.highContrast` (new) | `night` with opaque `glass`, `glassBorder` and `outline` `#63769E` | § 4 |
| `WinterText` (new, `winter_text.dart`) | `kicker` (labelLarge, accentSecondary, ls 3), `sectionLabel` (ls 2), `capsLabel` (labelSmall w800 ls 1.2), `statValue` (titleMedium w800), `bodySecondary` (bodySmall, textSecondary), `celebrationHeading` (titleLarge w900 ls 3) | each a Material role plus a fixed change, so it scales with text |
| `WinterButtonStyles` (new) | `compact` (filled, 48 dp, label width), `destructive` (danger, 56 dp, full width), `destructiveCompact` (danger, 48 dp) | `context.buttons` |

**Component themes** (DS9): `textButtonTheme` and `outlinedButtonTheme`
(48 × 48 dp minimum, `button` radius); `bottomSheetTheme` (surface, drag
handle, 28 dp top corners); `dialogTheme` (surface, 28 dp corners,
headline title, secondary body); `chipTheme` (selected fill
`accentSecondary` with dark text and check, 12.4:1); `timePickerTheme`
(selected hour and minute dark on the accent, 6.95:1; selected AM / PM
dark on cyan, 12.4:1; the dial's selected number dark on the accent); `inputDecorationTheme` (hint and helper in
`textSecondary`, errors in `danger`). The filled-button theme keeps its
56 dp full-width primary.

**Visible deltas** (each ≤ 2 dp or one opacity step; for Gate 13B, § 17):
the Today hero's chips are 2 dp shorter (vertical padding 3 → 2) with
letter spacing 1.1 → 1.2 and border alpha .6 → .7; the XP pill is 4 dp
wider (horizontal padding 10 → 12), fill .12 → .14, border .35 → .28;
the habit progress tiles and the Journey header gain 2 dp (`sm + 2` →
`smd`); Restart and Delete Arc content may grow from 560 to 600 dp wide
on tablets; Summary's outlined actions are 48 dp (were 52);
`FailureView`'s icon is 40 dp (was 48); dialog confirm buttons are 48 dp
and as wide as their labels (they were 56 dp and stretched full width,
pushing the action row to wrap).

## 6. Component inventory and APIs

All in `lib/shared/widgets/`, tested in
`test/shared/design_system_components_test.dart`.

| Component | API (essentials) | Accessibility contract |
|---|---|---|
| `SectionHeader` | `title`, `kicker`, `trailing`, `titleStyle` | kicker + title are one heading node; `trailing` stays its own control |
| `SettingsRow` / `SettingsSwitchRow` / `SettingsNavRow` | `title`, `description`, `status`, `leading`, `trailing`, `onTap`, `enabled`; switch: `value`, `onChanged`; nav: chevron | ≥ 48 dp; a switch row is one node (switch, title, state); disabled is announced; wraps, never truncates |
| `StatusChip` | `label`, `color`, `icon`, `emphasis` (`standard`, `quiet`, `onScene`), `labelStyle`, `labelChild`, `iconSize`, `padding`, `overflow`, `semanticLabel` | states status in words; optional spoken form |
| `WinterProgressBar` | `value` (NaN → 0, clamped 0..1), `semanticsLabel` (required), `semanticsValue`, `color`, `backgroundColor`, `motion` (`none`, `standard`, `celebration`) | label + percentage; jumps under reduced motion |
| `WinterActionButton` | `.primary` (56), `.secondary` / `.tertiary` (48), `.destructive`; `dialog`, `expand`, `busy`, `focusNode`, `autofocus` | busy: disabled, keeps its name, spinner excluded; keyboard Enter/Space once |
| `PrimaryButton` | unchanged API; now `WinterActionButton.primary` | busy semantics kept |
| `ChoiceCard` | `title`, `selected`, `onTap`, `description`, `leading`, `accent` | one node: selected button in a mutually exclusive group |
| `InlineNotice` | `icon`, `message`, `title`, `color`, `action`, `liveRegion` | all text shown; action is a separate control |
| `confirmDialog` / `destructiveConfirmDialog` | `title`, `confirmLabel`, `cancelLabel` / `keepLabel`, `message` or `content`, `icon`, `barrierDismissible` → `Future<bool>` | true only on confirm; Cancel, back, Esc and outside tap give false; actions 48 dp, never full width |
| `LoadingView` / `LoadingView.inline` | `label` (default "Loading"), `size` (`button` 20, `area` 32) | every spinner labelled |
| `EmptyStateView` / `.inline` | adds `action`; icon 40 dp | one description node; action its own button |
| `FailureView` | icon 40 dp | unchanged copy |
| `showWinterSnack` / `showWinterSnackOn` | `message`, `actionLabel` + `onAction`, `duration`, `persist` | replaces the current SnackBar; `duration` and `persist` pass through unchanged |
| `WinterPageScaffold` | `title`, `children`, `actions`, `dense`, `controller` | one title; content ≤ 600 dp; 24 dp gutter (16 dense) |

## 7. Contextual-help infrastructure

`lib/shared/widgets/contextual_help.dart` (imports only
`package:flutter/material.dart` and the tokens): `HelpTopic(topic,
points)` with `title` "About {topic}"; `ContextualHelpButton` (48 × 48,
info icon, label "About {topic}", hint "Opens help", one button node);
`ContextualHelpSheet.show` (modal bottom sheet, safe area, drag handle,
at most 90 % of the height, scrolls; heading, one node per point, a
Close button; no animation under reduced motion). **No help content
ships**: nothing in `lib/` uses the button yet; 13D adds topics.

Evidence: `test/shared/contextual_help_test.dart` (22 tests: 48 dp,
label and hint, screen-reader tap, Enter and Space open it, Esc closes
it and focus returns, Tab reaches it, heading and point nodes, body
≥ 4.5:1, Close / back / drag / outside each close it with no navigation
and the scroll position kept, reduced motion and motion, the six-point
German sheet readable at every layout of the matrix, high contrast,
no `http` / `url_launcher` / `dart:io` import, plain-string points).
Shown on the emulator through a temporary, uncommitted test harness
(§ 10).

## 8. Mechanical replacements

| Before | After | Files |
|---|---|---|
| 5 bespoke pills: hero `_Chip`, hero `_XpPill`, `ArcHistoryTile._StatusChip`, `ReflectionEntryCard._MoodChip`, `ShareCardPill` | `StatusChip` | `today_hero.dart`, `arc_history_tile.dart`, `reflection_entry_card.dart`, `share_card_frame.dart` |
| 4 bar copies: habit tile, Focus Guard card, Achievements header, `LevelBar` | `WinterProgressBar` | `habit_progress_tile.dart`, `focus_guard_card.dart`, `achievements_screen.dart`, `level_bar.dart` |
| 8 unlabelled spinners | `LoadingView.inline` (labelled; the two inside an already-named button are excluded from semantics) | `pause_sheet`, `resume_sheet`, `restart_screen`, `delete_arc_screen` (2), `about_screen`, `data_backup_screen`, `new_arc_screen` |
| `ProgressRing` without a label | `semanticsLabel` required ("Daily completion"; inside the hero's existing summary node) | `progress_ring.dart` |
| 41 local `minimumSize` overrides | theme minimums; 16 full-width wrappers; `context.buttons.compact` / `destructiveCompact` | 21 files |
| 4 confirm dialogs (export, restore, replace, cancel setup) | `confirmDialog` / `destructiveConfirmDialog`, same titles, copy and labels | `data_backup_screen.dart`, `cancel_setup.dart` |
| 4 other dialog confirms (problem OK, Minimum Day, time-before, Focus Guard budget) | 48 dp `compact` style | |
| 15 message-only SnackBars, Journal's saved notice, the completion Undo, the hydration-window error (18 sites) | `showWinterSnack` (Undo keeps 4 s and Flutter's `persist` default) | 17 files |
| raw `2` dp gaps (13), `560` / `600` widths, `> 1.3` checks, `fontSize: 14`, `EdgeInsets.all(12)` / `(2)`, `dimension: 48` | tokens / `WinterLayout` / `bodyMedium` | |

Preserved: labels, values, callbacks, state, routes, logic, existing
correct semantics. **Share-card output is pixel-identical**:
`test/features/share/share_card_pill_test.dart` renders the Phase 13A
`ShareCardPill` (copied verbatim) and the new one at 3× and compares
the RGBA bytes for three labels (a mutation of 1 dp padding fails it).
Kept as they were: `setup_navigation.dart`'s two-line SnackBar (its
content is a `Column`, not a message) and the app-level notice SnackBar
(it queues rather than replaces). Not adopted in screens (13C / 13D,
§ 15): `SectionHeader`, the settings rows, `WinterPageScaffold`,
`ChoiceCard`, `InlineNotice`, `WinterActionButton` beyond
`PrimaryButton`.

## 9. Accessibility evidence

- **Guidelines** (`expectA11yGuidelines`: Android tap target, labelled
  tap target, text contrast): every component in the gallery at all
  seven layouts and in high contrast; About, Reminders, Focus Guard, Arc
  History and Onboarding (never checked before) at 1× and 2×, standard
  and high contrast (`test/integration/design_system_screens_test.dart`);
  the existing 11E–12H sweeps unchanged.
- **High contrast**: the whole app picks `WinterColors.highContrast`
  when the platform reports it (same test file). Flutter reports it on
  iOS ("Increase Contrast") and on Android 14+ from the system
  **colour contrast** setting (`UiModeManager.getContrast() > 0`; Flutter
  3.47.5 engine `AccessibilityBridge.setHighContrastFlag`). Android's
  older "High contrast text" switch is not reported: on the emulator it
  changed nothing in the app, while colour contrast "high" switched the
  palette (§ 10). Below Android 14 the high-contrast palette cannot be
  reached.
- **Reduced motion**: progress bars jump; the help sheet opens with no
  animation; nothing schedules frames once shown (component and help
  tests). The 12E2 / 12F / 12H reduced-motion sweeps pass. Indeterminate
  spinners and ink ripples still animate (Flutter does not stop them);
  recorded, not changed.
- **Semantics**: switch rows, choice cards, section headers, empty
  states, busy buttons, help points and progress bars are asserted node
  by node; DS6 scan for indicator labels.
- **Keyboard**: buttons (focus, Enter, Space, once), help button (Tab,
  Enter, Space, Esc with focus return), dialogs (Esc gives false).
- **TalkBack**: NOT RUN on a device in 13B (semantics are asserted in
  widget tests only).

## 10. Visual verification

Disposable AVD `NextRep13B_API36` (Pixel 7, Android 16 / API 36,
`google_apis` arm64), created for this phase on port 5560 and **deleted
afterwards**; the existing `emulator-5554` (official app) and the
owner's phone were not touched. Synthetic data only: a Rolling Arc
started through the app's own onboarding, a few logged units of
Workout and Water. **Before**: debug build of `751df2f` (a temporary
detached worktree, removed); **after**: debug build of the 13B branch
installed over it (same debug signer, same data). 61 screenshots, kept
outside the repository (`~/nextrep-qualification/phase13b-screens/`,
not committed; no personal data).

| Check | Result |
|---|---|
| Today hero, chips, XP pill, ring, bars, habit tiles (1×, 360 dp) | same layout; the 2 dp deltas of § 5 visible; ring 16 sp |
| Time picker (Reminders) | selected hour and dial **2.61 → 6.95** measured; AM/PM unchanged (already dark on cyan) |
| Cancel-setup dialog | before: "Cancel Setup" stretched full width under "Keep Setup"; after: 48 dp, label width, danger with dark text (6.68) |
| Export dialog | before: "Choose Location" full width on its own row; after: 48 dp, label width (still wraps under Cancel at 360 dp, both at 2×; one row in landscape) |
| Habit Setup, Saved Setup, Review, Confirm & Start, About, Arc History | full-width buttons keep their bounds (e.g. About's 120–960 px) |
| Pause sheet, Sound & Feedback, Achievements, Journal | no visible change |
| 2× text, 360 dp: Today, History, export dialog, time picker | no overflow; dialog action label wraps inside its button |
| Landscape (800 × 360 dp): Reminders, Today, export dialog | no overflow; dialog message scrolls; actions on one row |
| High contrast (colour contrast high) | opaque cards, border 1.54 → 3.14 / 1.77 → 3.81 measured |
| High contrast ("High contrast text") | **no effect in the app** (not reported by Flutter on Android) |
| Reduced motion (animator scales 0) | screens render; the bar's tween could not be observed (screen captures are ≥ 0.4 s apart): **not observed**, qualified by widget tests only |
| Contextual help (temporary harness, `build/preview/`, never committed, removed) | 3-point and 6-point German sheets at 1×, 2× and landscape: heading, points, Close; Back, Close and drag each dismiss it |
| Loading states | too brief to capture; spinner labels asserted in tests only |
| TalkBack | NOT RUN |

## 11. Test results

| Run | Result |
|---|---|
| Baseline `flutter test` at `751df2f` | 2,460 passed |
| Final `flutter test` on the branch head | **2,578 passed, 0 failed, 0 skipped** (2,460 + 118 new) |
| New design-system tests | 118: `design_system_theme_test` 42, `design_system_source_test` 5, `design_system_components_test` 41, `contextual_help_test` 22, `share_card_pill_test` 3, `design_system_screens_test` 5 |
| `dart format --set-exit-if-changed .` | clean |
| `flutter analyze` | no issues |
| `flutter build apk --debug` (worktree, no `key.properties`) | built |
| `flutter build apk --release` (debug key) | first attempt failed compiling a stale `GeneratedPluginRegistrant.java` that still listed the `integration_test` dev plugin (left by the debug build); the immediate re-run regenerated it and **built**. CI builds both in one job; its result is the authority |
| JVM tests (`:app:testDebugUnitTest`) | 87 passed, 0 failed |
| CI permission audit, replayed locally on the release APK | passed: exactly the 7 permissions; 19 components (1 activity, 3 providers, 12 receivers, 3 services) |
| Completion sounds stored uncompressed (CI step, replayed) | passed |
| `flutter build ios --simulator --debug` | built |
| Historical iOS integration smokes (phase 3–6) | not run, not repaired (Phase 13H) |

Layout matrices (DS8): every sweep keeps its case count — restart 87,
pause 58, setup 64, calendar 35, Phase 11E 87 (its six layouts), Phase
12H 75, weekly review 42 — with identical test names except Phase 12H's
nine short layout names, which now read like the others (e.g. "small
phone, 1.5×" → "small phone, 1.5× text").

## 12. DS1–DS10 acceptance matrix

Criteria verbatim from [UI_UX_V1_4_SPEC.md § 11](UI_UX_V1_4_SPEC.md#13b-design-system-ds1ds10).

| # | Result | Evidence (files, tests) | Limitations |
|---|---|---|---|
| DS1 | **PASS** | `design_system_theme_test.dart` "DS1: every ColorScheme on-pair the app uses is at least 4.5:1" (11 pairs × standard and high contrast, incl. the five the criterion names); 2.61 / 2.71 → 6.95 / 6.68; the existing contrast tests and every `textContrastGuideline` sweep pass | standard-palette outlines stay < 3:1 (§ 4; not part of DS1) |
| DS2 | **PASS** | theme: text / outlined 48 dp (`design_system_theme_test.dart` "DS2 and DS9: component themes"); `design_system_source_test.dart` "DS2: no button sets its own size outside the theme" (0 sites, share art included); `design_system_screens_test.dart` "DS2: at 1× text every visible button is 48 or 56 dp high" (43 buttons on 12 screens, both heights seen); components "heights: primary 56, secondary and tertiary 48…", dialogs "actions are 48 dp, never full width" | heights grow with text scale, as intended; screens outside the 12 rely on the scan and the theme |
| DS3 | **PASS** | `design_system_source_test.dart` "DS3: no raw spacing, radius or font size outside the exceptions"; exempt areas: `lib/app/theme/` and the two share-art files only; 12 single-site exceptions (§ 13), each must still match; a non-vacuity test | the scan covers `EdgeInsets`, `SizedBox` gaps, `circular` radii and `fontSize`, not every numeric expression (e.g. `BoxConstraints`, painter geometry) |
| DS4 | **PASS** | `design_system_components_test.dart` (41 tests): gallery at the 7 layouts (2× / 360 dp, landscapes) with guidelines, high contrast, reduced motion; per-component semantics, 48 dp, contrast, keyboard, disabled and busy | `WinterPageScaffold`, settings rows, `ChoiceCard`, `InlineNotice` are not yet used by a screen (13C / 13D) |
| DS5 | **PASS** | § 8: 5 pills → `StatusChip`, 4 bars → `WinterProgressBar`; their screens' tests pass unchanged; share pill pixel-identical | |
| DS6 | **PASS** | `design_system_source_test.dart` "DS6: every progress indicator is labelled for screen readers" (0 unlabelled in `lib/`); `LoadingView` test | labels inside already-named buttons are excluded on purpose (no double announcement) |
| DS7 | **PASS** | `contextual_help_test.dart` (22 tests, § 7): 48 dp, "About {topic}", keyboard, Esc / back / drag / Close, focus return, reduced motion, 2× / 360 dp and 568 × 320 (all 7 layouts), no `http` / `url_launcher` import; on-device harness § 10 | no production content (13D) |
| DS8 | **PASS** | `test/support/layouts.dart` + `applyLayout`; `test/support/a11y.dart` `expectA11yGuidelines`; the seven sweeps on it with identical case counts (§ 11) | sweeps whose guideline calls carry per-check reasons keep them inline (setup, 12H, one restart check) |
| DS9 | **PASS** | `design_system_theme_test.dart` "DS2 and DS9: component themes": all seven themes set; time-picker selected text 6.95:1 (computed from the theme; rendered 24-hour picker passes the contrast guideline); 12-hour picker measured on the device, § 10 | |
| DS10 | **PASS** | full suite passes (§ 11); no copy, route or flow change (dialog titles, messages and labels identical; same navigation); **no existing test was edited because a private widget was renamed**. Tests edited for DS8 only: the seven layout sweeps (`restart`, `pause`, `setup`, `calendar`, `phase11e`, `phase12h`, `weekly_review` `_layout_test.dart`), assertions unchanged | the visual deltas of § 5 are presentation, not behaviour |

## 13. Explicit exceptions

DS3 (`design_system_source_test.dart`, each with its reason in code):

| Site | Reason |
|---|---|
| `lib/app/theme/` | where the tokens and theme are defined |
| `share_cards.dart`, `share_card_frame.dart` | share art: rendered to a fixed-size image, never scales with text |
| `achievement_badge.dart` `EdgeInsets.all(size * 0.04)` | badge geometry (a fraction of its size) |
| `confirm_start_screen.dart` `SizedBox(width: 88)` | label column measure |
| `review_setup_screen.dart` `SizedBox(width: 28)` | position-number column measure |
| `habit_form_sheet.dart`, `habit_edit_sheet.dart` `SizedBox(width: 96)` | stepper value measure (scales down to fit) |
| `insights_screen.dart` `SizedBox(width: 36)` | mood count column measure |
| `insight_charts.dart` `SizedBox(height: 8)` | chart bar thickness |
| `journey_path.dart` `SizedBox(width: 3)` | journey path geometry |
| `sound_settings_screen.dart` `start: 56` | aligns under the radio tile's title (ListTile geometry) |
| `habit_icon.dart` `46` (×3) | habit icon tile size |

Other: `TodayHero.sceneWindow` (92 dp, the scene's window) and
`ProgressRing` / hero ring sizes are named geometry constants. The
app-level notice and the saved-setup SnackBar keep their own SnackBars
(§ 8).

## 14. Security and scope audit

| Check | Result |
|---|---|
| Schema | v7 (`app_database.dart` untouched) |
| Backup | writer 4, readers 1–4 (`lib/domain/backup/` untouched); restore tests for formats 1–4 pass |
| Version | `1.3.0+4` (`pubspec.yaml` untouched) |
| Dependencies / lockfile | `pubspec.yaml` and `pubspec.lock` unchanged |
| Android | nothing under `android/` changed; 7 permissions, 19 components (§ 11); no signing change; release built only with the debug key |
| Routes / tracking rules | `lib/app/router/` and `lib/domain/` untouched; XP, streak, Minimum Day, Perfect Day, lifecycle and the 32 achievements unchanged (their suites pass) |
| Network | no new network code; the help component imports no network or link package (tested); the About update check was not used on the emulator |
| Release | v1.3.0 release, tag and body untouched; no APK signed or published |
| Signing checkout | `~/labs/NextRep` still on `phase/11b-smart-hydration` at `15392ce`, clean; not modified, no secret read |
| Devices | no physical device connected; disposable AVD deleted; `emulator-5554` untouched |
| Files changed | `lib/` (presentation and theme only), `test/`, `docs/`, `PROJECT_STATE.md`, `.github/workflows/flutter-ci.yml` (one test step added) |

## 15. Remaining Phase 13C and 13D adoption work

- **13C (core screens):** Today, habit cards, setup flow, Journey /
  Calendar header, Weekly Review, History / Summary rebuilt on
  `WinterPageScaffold`, `SectionHeader`, `WinterActionButton`,
  `ChoiceCard` (Arc type, mood, sound choices), `InlineNotice` and
  `EmptyStateView.action`; `WinterText` adopted where a screen restyles
  (kickers, section labels, stat values); Summary's buttons per C10;
  decide the Undo SnackBar's `persist` (§ 17).
- **13D (settings and help):** the Settings hub on `SettingsRow` /
  `SettingsSwitchRow` / `SettingsNavRow`; Reminders, Hydration Coach,
  Focus Guard, Sound, Data & Backup and About moved onto them; help
  topics written per the § 5 classification of the spec and shown with
  `ContextualHelpButton`; `InlineNotice` for the honest-status items.
- Both: run the DS scans and the shared layout matrix on every rebuilt
  screen; take the 13B visual deltas as the new baseline.

## 16. Phase 13E1 handoff requirements

13B does not implement or probe Android widgets. Carried forward
unchanged from [PHASE_13A.md § R.1](PHASE_13A.md#r1-mandatory-additional-probe-conditions-for-phase-13e1),
as future qualification requirements only:

1. An outstanding command marker across midnight, a timezone change or
   a clock rollback must never let a consumed render token become
   reusable.
2. Future-dated snapshot entries must never authorize logging without
   validated current-day state.
3. A stale launcher view cannot bypass unresolved command recovery.

NOT RUN is never PASS, as for Q1–Q15. Notes for 13E1 from 13B: the
tokens and on-pairs are Dart-only; a native widget must mirror the
on-pairs of § 4 (dark text on accent and danger, ≥ 4.5:1) in its own
resources; Quick Hydration and Weekly Focus stay CONDITIONAL and
encrypted backups DEFERRED (Gate 13A).

## 17. Gate 13B owner decisions

| # | Decision requested | Recommendation |
|---|---|---|
| B1 | Accept Phase 13B (DS1–DS10 PASS, § 12) and merge | approve |
| B2 | Accept the visible deltas of § 5 (≤ 2 dp shifts, one opacity step, 560 → 600 dp, Summary 52 → 48, dialog confirms 48 dp at label width) | approve |
| B3 | Standard-palette card borders and outlines stay 1.44–1.76:1 (unchanged from v1.3.0); only high contrast lifts them ≥ 3:1. Raise them in 13C, or keep? | keep for 13C to decide with the screen redesigns |
| B4 | On Android, the high-contrast palette follows only the system colour-contrast setting (Android 14+); "High contrast text" and Android ≤ 13 never reach it. An in-app switch would be a new setting (out of 13B scope) | accept for v1.4.0; revisit with the 13D Settings hub if wanted |
| B5 | The completion Undo SnackBar persists until dismissed (Flutter's default for a SnackBar with an action), so its 4 s duration never closes it; preserved exactly in 13B. Set `persist: false` in 13C? | decide in 13C with Today |
| B6 | Indeterminate spinners and ink ripples still animate under reduced motion (framework behaviour) | accept |
| B7 | Authorize the next phase per the approved order (13E1 probe before 13C) | owner's call; nothing of 13E1 or 13C is started |
