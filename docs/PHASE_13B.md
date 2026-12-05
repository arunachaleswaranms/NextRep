# Phase 13B: NextRep v1.4.0 design system and shared UI foundations

Theme: **Arc Companion — Simpler, Smarter, Closer.** Implements the
design-system part of [UI_UX_V1_4_SPEC.md](UI_UX_V1_4_SPEC.md) (§ 3, § 4,
§ 9, § 10 and the acceptance criteria DS1–DS10 of § 11), as scheduled in
[V1_4_ROADMAP.md](V1_4_ROADMAP.md#13b-design-system-and-shared-ui-foundations).
Authorized by the owner after Gate 13A
([PHASE_13A.md § R](PHASE_13A.md#r-gate-13a-outcome-review-merge-and-phase-13b-authorization)).

**Status: MERGED** (PR #35, merge commit `7ae4b6c`, 5 December 2026;
Gate 13B outcome in § 19). It was corrected after the independent
review (findings F1 and F2, § 18). v1.4.0 is not published; the version
stays `1.3.0+4`. The status paragraph as written before the gate is
kept below in its sections; § 19 is the record of what happened.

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

Standard palette after F2 (§ 18.2):

- **Meaningful control edges** (switch track, text fields, segmented
  button, AM/PM) now use `controlOutline` `#63769E`: 3.30–4.31:1, up
  from 1.24–1.63:1.
- **The selected switch thumb** is dark on the accent: 6.95:1, up from
  2.61:1.
- **The navigation bar's selected pill** is 3.22:1, up from 1.41:1.
- **Keyboard focus** shows a ring of at least 13.86:1.
- **Unchanged:** decorative card borders and the app's own decorative
  `outline` stay at 1.44–1.76:1, as in v1.3.0. They are not needed to
  identify a control. Raising them would be a visible change to every
  card (§ 17, B3).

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
`package:flutter/material.dart`, the tokens and the focus-ring widget): `HelpTopic(topic,
points)` with `title` "About {topic}"; `ContextualHelpButton` (48 × 48,
info icon, label "About {topic}", hint "Opens help", one button node);
`ContextualHelpSheet.show` (modal bottom sheet, safe area, drag handle,
at most 90 % of the height, scrolls; heading, one node per point, a
Close button; no animation under reduced motion). The sheet is one route
named "About {topic}", and its heading takes focus when it opens
(§ 18.1). **No help content
ships**: nothing in `lib/` uses the button yet; 13D adds topics.

Evidence: `test/shared/contextual_help_test.dart` (27 tests; the 5 F1
tests are listed in § 18.1; the original 22 cover 48 dp,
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
  Enter, Space, Esc with focus return), dialogs (Esc gives false). The
  help sheet's heading takes focus on open, and Tab reaches Close
  (§ 18.1). A focus ring of at least 13.86:1 shows on every themed
  control and on the shared cards and rows. Material list tiles,
  custom tappables and the navigation bar still show only a tint; these
  are the known gaps R1–R4 (§ 18.2).
- **Non-text contrast (X2)**: rendered-pixel tests of every control
  indicator in both palettes (§ 18.2). X2 is **not fully met**: R1–R5
  are open.
- **TalkBack**: NOT RUN on a device in 13B. Semantics are asserted in
  widget tests only, including the help sheet's route name and heading
  focus, which are checked against the Android bridge's source.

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
| `flutter test` on the reviewed head `c24d157` | 2,578 passed, 0 failed, 0 skipped (2,460 + 118 new) |
| `flutter test` after the F1 / F2 corrections (§ 18) | **2,702 passed, 0 failed, 0 skipped** (2,578 + 124 new) |
| New design-system tests | 242 in all: `design_system_theme_test` 47, `design_system_source_test` 5, `design_system_components_test` 41, `contextual_help_test` 27, `share_card_pill_test` 3, `design_system_screens_test` 5, `control_contrast_test` 114 (F2) |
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
| DS1 | **PASS** | `design_system_theme_test.dart` "DS1: every ColorScheme on-pair the app uses is at least 4.5:1" (11 pairs × standard and high contrast, incl. the five the criterion names); 2.61 / 2.71 → 6.95 / 6.68; the existing contrast tests and every `textContrastGuideline` sweep pass | non-text contrast is X2, below |
| DS2 | **PASS** | theme: text / outlined 48 dp (`design_system_theme_test.dart` "DS2 and DS9: component themes"); `design_system_source_test.dart` "DS2: no button sets its own size outside the theme" (0 sites, share art included); `design_system_screens_test.dart` "DS2: at 1× text every visible button is 48 or 56 dp high" (43 buttons on 12 screens, both heights seen); components "heights: primary 56, secondary and tertiary 48…", dialogs "actions are 48 dp, never full width" | heights grow with text scale, as intended; screens outside the 12 rely on the scan and the theme |
| DS3 | **PASS** | `design_system_source_test.dart` "DS3: no raw spacing, radius or font size outside the exceptions"; exempt areas: `lib/app/theme/` and the two share-art files only; 12 single-site exceptions (§ 13), each must still match; a non-vacuity test | the scan covers `EdgeInsets`, `SizedBox` gaps, `circular` radii and `fontSize`, not every numeric expression (e.g. `BoxConstraints`, painter geometry) |
| DS4 | **PASS** | `design_system_components_test.dart` (41 tests): gallery at the 7 layouts (2× / 360 dp, landscapes) with guidelines, high contrast, reduced motion; per-component semantics, 48 dp, contrast, keyboard, disabled and busy. F2: indicator contrast and keyboard focus ring of the settings rows, `ChoiceCard` / `WinterCard` and `WinterProgressBar` in `control_contrast_test.dart` | `WinterPageScaffold`, settings rows, `ChoiceCard`, `InlineNotice` are not yet used by a screen (13C / 13D) |
| DS5 | **PASS** | § 8: 5 pills → `StatusChip`, 4 bars → `WinterProgressBar`; their screens' tests pass unchanged; share pill pixel-identical | |
| DS6 | **PASS** | `design_system_source_test.dart` "DS6: every progress indicator is labelled for screen readers" (0 unlabelled in `lib/`); `LoadingView` test | labels inside already-named buttons are excluded on purpose (no double announcement) |
| DS7 | **PASS** | `contextual_help_test.dart` (27 tests, § 7, § 18.1): 48 dp, "About {topic}", keyboard, Esc / back / drag / Close, focus return (keyboard, and TalkBack's via Flutter's refocus), reduced motion, 2× / 360 dp and 568 × 320 (all 7 layouts), no `http` / `url_launcher` import. F1: the heading takes focus on open (by tap, keyboard and screen reader), and the sheet is one named route, "About {topic}", announced once; on-device harness § 10 | no production content (13D); TalkBack on a device NOT RUN |
| DS8 | **PASS** | `test/support/layouts.dart` + `applyLayout`; `test/support/a11y.dart` `expectA11yGuidelines`; the seven sweeps on it with identical case counts (§ 11) | sweeps whose guideline calls carry per-check reasons keep them inline (setup, 12H, one restart check) |
| DS9 | **PASS** | `design_system_theme_test.dart` "DS2 and DS9: component themes": all seven themes set; time-picker selected text 6.95:1 (computed from the theme; rendered 24-hour picker passes the contrast guideline); 12-hour picker measured on the device, § 10. F2: the time picker's indicators, rendered, in both palettes | |
| DS10 | **PASS** | full suite passes (§ 11); no copy, route or flow change (dialog titles, messages and labels identical; same navigation); **no existing test was edited because a private widget was renamed**. Tests edited for DS8 only: the seven layout sweeps (`restart`, `pause`, `setup`, `calendar`, `phase11e`, `phase12h`, `weekly_review` `_layout_test.dart`), assertions unchanged. The F1 / F2 corrections only added tests; the one existing expectation changed is the help component's import list, which now includes `winter_focus_ring.dart` | the visual deltas of § 5 and § 18.2 are presentation, not behaviour |

Spec § 10 **X2** (non-text contrast) is not a DS criterion; it was
audited for F2. Result: **PARTIAL.**

- **Met:** every control indicator in both palettes, and keyboard focus
  on themed controls, tappable cards and the settings rows (§ 18.2).
- **Open:** R1–R5, assigned to 13C and 13D.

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
| Files changed | `lib/` (presentation and theme only), `test/`, `docs/`, `PROJECT_STATE.md`, `.github/workflows/flutter-ci.yml` (one test step added; F2 adds `control_contrast_test.dart` to it) |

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
- X2 gaps (§ 18.2), each an acceptance check in its phase:
  - **13D:** R1, by moving the settings screens onto the settings rows,
    which ring.
  - **13C:** R1 for the other screens, R2, R3 (the shell's navigation
    bar), R4 (the Journey header) and R5 (the Journey markers).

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
| B1 | Accept Phase 13B with the F1 and F2 corrections (DS1–DS10 PASS, § 12; X2 partial, § 18.2) and merge after re-review | approve |
| B2 | Accept the visible deltas: those of § 5 (≤ 2 dp shifts, one opacity step, 560 → 600 dp, Summary 52 → 48, dialog confirms 48 dp at label width) and those of F2. F2's deltas: control edges `#26355A` → `#63769E` (switch track, text fields, segmented button, AM/PM); the selected switch thumb white → dark navy; the navigation bar's selected pill 18 % → 45 % cyan; a 2 dp light focus ring with a hardware keyboard only | approve |
| B3 | Decorative card borders and the app's decorative outline stay 1.44–1.76:1 in the standard palette (unchanged from v1.3.0; high contrast lifts them). Meaningful control edges are now ≥ 3:1 (F2) | keep; revisit only if 13C's redesigns make a card a control without text |
| B4 | On Android, the high-contrast palette follows only the system colour-contrast setting (Android 14+); "High contrast text" and Android ≤ 13 never reach it. An in-app switch would be a new setting (out of 13B scope) | accept for v1.4.0; revisit with the 13D Settings hub if wanted |
| B5 | The completion Undo SnackBar persists until dismissed (Flutter's default for a SnackBar with an action), so its 4 s duration never closes it; preserved exactly in 13B. Set `persist: false` in 13C? | decide in 13C with Today |
| B6 | Indeterminate spinners and ink ripples still animate under reduced motion (framework behaviour) | accept |
| B7 | Authorize the next phase per the approved order (13E1 probe before 13C) | owner's call; nothing of 13E1 or 13C is started |
| B8 | Accept the X2 known gaps R1–R5 (§ 18.2), assigned to 13C and 13D. They are keyboard focus on Material list tiles, custom tappables and the navigation bar; which segment has focus; and Journey markers for days not reached | accept, with each item an acceptance check in its phase |
| B9 | F1 is qualified by automated semantics tests and a reading of the Android bridge's source; a TalkBack run on a device is still open (U-1, U-2) | accept; run TalkBack with 13D's help content |

## 18. Independent review corrections (F1, F2)

The independent review of PR #35 at `c24d1579c202acd051cb7613216ec49377ea58f2`
(CI run 47424708895, both jobs green) accepted the direction, components,
contrast work, consolidation, test architecture and scope, and raised two
findings. Both are corrected on the same branch; nothing else of 13B was
redone. All measurements below are from the corrected head.

### 18.1 F1: contextual-help heading focus and named-route semantics

**Finding.** Spec § 9 asks for the sheet's title to "receive focus on
open" and for one `Semantics(scopesRoute, namesRoute, explicitChildNodes)`
route. The title was a semantic header, but nothing gave it focus or named
the route, and no test proved either.

**Flutter's own semantics, inspected first** (Flutter 3.47.5 source):

- `_ModalBottomSheetState.build` (`material/bottom_sheet.dart`) already
  wraps every modal sheet in `Semantics(scopesRoute: true, namesRoute:
  true, label: routeLabel, explicitChildNodes: true)`. `routeLabel` is
  `MaterialLocalizations.dialogLabel`, **"Dialog"**, on Android, and
  empty on iOS. `showModalBottomSheet` has no way to change it.
- The drag handle (`_DragHandle`) is a semantics node labelled "Dismiss",
  first in traversal order, above the heading.
- Android's bridge (`AccessibilityBridge.java`, `updateSemantics` and
  `onWindowNameChange`) collects every route scope in traversal order.
  It announces **one** name per update: that of the last route not
  already on its stack, found with `getRouteName`. Route-scope nodes are
  never accessibility-focusable (`isFocusable`), so their labels are not
  read again on a swipe.
- A node with the `isFocused` flag is the bridge's input-focus node.
  When that changes, the bridge sends `TYPE_VIEW_FOCUSED`.
- On pop, `Navigator` (`_RouteEntry.handleDidPopNext`) asks the platform
  to refocus the node that had accessibility focus before the route
  opened, after 300 ms on Android.

**Resolution** (`lib/shared/widgets/contextual_help.dart`):

- **Named route.** The sheet's content is one `Semantics(scopesRoute,
  namesRoute, explicitChildNodes, label: "About {topic}")`. It sits
  inside Flutter's "Dialog" scope, the way `AlertDialog`'s named scope
  sits inside `RawDialogRoute`'s. Both scopes are added in the same
  update and ours is the newer, so Android announces **"About {topic}"
  once and never "Dialog"**. No other wrapper was added. A localisation
  override that renames Flutter's scope was considered and rejected:
  more code, and it is tied to `DefaultMaterialLocalizations`.
- **Heading focus.** The heading is `Semantics(container, header)`
  around a `Focus(autofocus: true)`, the pattern Confirm & Start already
  uses for its heading. On open, keyboard focus is on the heading, and
  its semantics node is a focused header named "About {topic}". On
  Android that makes it the input focus, reported to TalkBack as
  `TYPE_VIEW_FOCUSED`, so TalkBack should start on the heading, not on
  the drag handle. With a keyboard, the focus ring (§ 18.2) shows on it,
  inset by its own `xs` padding, so the heading does not move.
- **Kept:** Tab reaches Close and Shift+Tab returns. Esc, Back, drag,
  outside tap and Close each dismiss the sheet. Focus returns to the help
  button, and so does TalkBack's (Flutter's refocus, now tested). The
  screen keeps its scroll position. Large text and reduced motion are
  unchanged: no frame is scheduled once the sheet settles. No help
  content ships, and nothing was moved from Focus Guard or any other
  screen.

**Tests added** (`test/shared/contextual_help_test.dart`, 22 → 27):

- Opened by **a tap, the keyboard and the screen reader's tap** (three
  tests), the heading has primary keyboard focus. Its node is a header
  with `isFocused` and the label "About Snow Gauge". Tab then focuses
  Close, and Shift+Tab focuses the heading again.
- **One announced route:**
  - Opening adds exactly two route scopes, Flutter's "Dialog" and the
    sheet's own "About Snow Gauge" (`namesRoute`), the second inside the
    first.
  - A mirror of the bridge's announcement rule returns "About Snow
    Gauge".
  - The heading, every point and Close are inside the named route.
  - After Close no such route remains.
- **TalkBack focus return:**
  - The test sends a platform `didGainFocus` for the help button's node,
    then opens and closes the sheet.
  - It expects a `focus` event for that node on the accessibility
    channel.
- Mutation-checked:
  - Without the named scope, the route test fails.
  - Without `autofocus`, the three focus tests fail.
  - Without the simulated `didGainFocus`, the refocus test fails.

**Evidence level.** These are automated semantics and keyboard tests,
plus a reading of the Android bridge's source. **TalkBack on a device:
NOT RUN.** Nothing here qualifies what TalkBack speaks, or where its
cursor lands, on a phone (U-1 and U-2 stay open for a device run).

### 18.2 F2: meaningful control contrast

**Method.** `test/app/control_contrast_test.dart` draws each control with
the real theme, in both palettes, on what controls sit on:

- a sheet's or dialog's `surface`;
- a glass card composited over the brightest sky behind it (`skyHorizon`);
- `surfaceElevated`;
- `skyTop` for the navigation bar.

Each render is captured at 3×. The test requires the indicator's colour
to actually be drawn (within 3 per channel, at least 10–40 pixels) and
to be 3:1 or more against each colour next to it. Expected colours come
from the palette or, for Material defaults, from the resolved
`ColorScheme`. Blending and Material's own defaults are therefore part of
what is measured.

**Classification and results** (standard palette, lowest value across
the three surfaces; high contrast is equal or higher):

| Category | Indicator | Before (reviewed head) | After | Status |
|---|---|---|---|---|
| 1. Decorative card borders | glass card hairline (`glassBorder`); outlined button's border (labelled by its text) | 1.75–1.77 | unchanged | not an indicator; unchanged on purpose. High contrast 3.81 (§ 4) |
| 2. Input boundaries | text-field underline | 1.24–1.44 | **3.30–3.81** | fixed (scheme outline) |
| | outlined text field (Restart's typed word) | 1.24–1.44 | **3.30–3.81** | fixed |
| | focused field edge (accent, 2 dp) | 5.31–6.14 | 5.31–6.14 | pass |
| 3. Selected / unselected | unselected switch track edge | 1.24–1.44 | **3.30–3.81** | fixed |
| | unselected switch thumb (on track / surface) | 5.37 / 5.65–6.20 | same | pass |
| | selected switch track | 5.31–6.14 | same | pass |
| | selected switch thumb on its track | **2.61** (white) | **6.95** (dark on-primary) | fixed |
| | checkbox, radio (unselected / selected) | 5.37–6.20 / 5.31–6.14 | same | pass |
| | checkbox check on its box | 6.95 | 6.95 | pass |
| | choice chip edge (`outlineVariant`, = `textPrimary`) / selected fill / check | 13.86–16.02 / 9.50–10.99 / 12.43 | same | pass |
| | segmented button edge / selected segment | 1.24–1.44 / 9.50–10.99 | **3.30–3.81** / same | fixed / pass |
| | navigation bar selected pill on the bar | **1.41** | **3.22** (icon on pill 3.96) | fixed |
| | progress fill on its track | 9.50 | 9.50 | pass |
| | `ChoiceCard` mark (selected / unselected) | ≥ 9.5 / ≥ 5.3 | same | pass |
| 4. Keyboard focus | filled, compact, destructive, outlined, text and icon buttons (and the help button), choice chip, switch, segmented button (whole control) | Material tint about 1.1–1.6 | **ring ≥ 13.86** | fixed (theme) |
| | tappable `WinterCard` (so `ChoiceCard`), `SettingsRow` / `SettingsSwitchRow` / `SettingsNavRow` | tint 1.43 | **ring ≥ 13.86** | fixed (shared components) |
| | help-sheet heading | none | ring ≥ 13.86 | new (F1) |
| 5. Time picker | selected hour (accent on dialog) / selected AM/PM / dial hand on dial | 6.14 / 10.99 / 5.31 | same | pass |
| | AM/PM edge | 1.44 | **3.81** | fixed |

**Corrections** (all theme or shared-component level; no screen was
redesigned):

1. **`WinterColors.controlOutline` `#63769E`**, the colour the
   high-contrast palette already uses. It is given to Material as
   `ColorScheme.outline`, which every control edge reads: switch track,
   text-field underline and outline, segmented button, AM/PM. Its
   contrast is:

   | Against | Ratio |
   |---|---|
   | `background` | 4.31:1 |
   | `surface` | 3.81:1 |
   | glass over the horizon | 3.48:1 |
   | `surfaceElevated` | 3.30:1 |

   The app's own decorative `WinterColors.outline` (`#26355A`: badge
   rims, Journey's not-reached days) is unchanged.
2. **Switch.** The selected thumb is the scheme's dark on-primary
   (6.95:1 on the accent track). The unselected track edge is
   `controlOutline`.
3. **Navigation bar.** The selected pill is `accentSecondary` at
   `WinterOpacity.selectedIndicator` (0.45, was 0.18).
4. **Keyboard focus ring** (`WinterFocus`): 2 dp `textPrimary`, shown
   only while a hardware keyboard drives focus, as Material shows its own
   highlight. Touch never shows it, which is tested.
   - On buttons, chips and the segmented button it is drawn just
     **outside** the control (`strokeAlignOutside`). It then sits on the
     surface around the control: a filled button's fill can't carry 3:1
     with both a light ring and its dark background.
   - On switches it replaces the track edge.
   - On `WinterCard` and the settings rows, `WinterFocusRing` draws it
     inside the edge, on the control's own surface. It shows only when
     that control itself has focus, not a button inside it.
5. Found by these tests: a theme chip edge that resolved to `null`
   crashed `ChipThemeData.lerp`. That lerp runs whenever the app animates
   between the standard and high-contrast themes. The edge now spells out
   Material's defaults in every state, and a regression test lerps the
   two themes both ways.

**Tests added:**

- `test/app/control_contrast_test.dart`: 114 tests (57 per palette).
  - With the theme of the reviewed head, the outline, switch,
    segmented-button, time-picker, navigation-bar and every theme focus
    ring test fails.
  - With the previous `WinterCard` and settings rows, the card and row
    ring tests fail.
- `test/app/design_system_theme_test.dart`, 42 → 47 tests:
  - `controlOutline` is ≥ 3:1 on every surface and is the scheme's
    outline, in both palettes;
  - the decorative hairline is unchanged;
  - the ring is ≥ 13.8:1;
  - the themes lerp, and every chip-edge state resolves.

**Known gaps** (measured; **not** passed; X2 is not fully met):

| # | Control | Measured | Accessibility impact | Closes in |
|---|---|---|---|---|
| R1 | Material list tiles used directly by today's screens (`SwitchListTile`, `RadioListTile`, `CheckboxListTile`, `ListTile`) in Reminders, Focus Guard settings and app picker, Sound, Restart, About, Share preview and Share choice, the habit sheets, Today and Summary | focus tint 1.43:1 on `surface` (pinned by a test in `control_contrast_test.dart`) | a hardware-keyboard user can't easily see which row has focus. Touch and TalkBack are unaffected | **13D** for the settings screens (they move onto the settings rows, which ring); **13C** for Restart, Today, Summary, Share and the habit sheets |
| R2 | custom `InkWell` tappables not built on `WinterCard`: mood selector, Journey markers, calendar cells, celebration cards, Weekly Review, habit form | default tint 1.43:1; the calendar's own `accent` 35 % tint 1.86:1 | same as R1 | **13C**, with those screens |
| R3 | navigation bar destinations | focus tint 1.32:1 on the bar | same, on the main tabs | **13C** (the shell). Theme options are tints, which can't reach 3:1 without washing out the labels |
| R4 | segmented button: *which* segment has focus | ring around the whole control; inside it, Material's tint only | the focused segment is ambiguous; the control is not | **13C** (Journey header) |
| R5 | not a control: Journey Path markers for not-reached, future and not-joined days use the decorative `outline` | 1.00–1.67:1 against the sky | these states are told apart by fill and dash, not by edge contrast; still to classify | **13C** (Journey), with the Calendar's 3:1 rule as the reference |

A tint cannot carry 3:1 here without breaking text contrast. To be 3:1
on `surface`, a focus tint must have relative luminance of at least
0.13, and secondary text on that tint is then about 2:1. R1–R3
therefore need the ring on each row or tappable, which is a change to
those screens.

**No emulator run for F2.** The visual changes are qualified by the
rendered-pixel tests above. A screenshot pass on a disposable AVD can be
added before merge if the owner wants one.

## 19. Gate 13B outcome: review, merge and Phase 13E1 authorization

Recorded in Phase 13E1 ([PHASE_13E1.md § 1](PHASE_13E1.md#1-verified-baseline)),
from GitHub:

- **Independent review completed**, including the re-review of the
  F1 and F2 corrections (§ 18); **F1 and F2 accepted**.
- **PR #35 merged** on 2026-12-05 at 09:03:35 UTC. Reviewed head
  `bbf203974f6bcff95ac5665137430488abcf9347` (PR-head CI 47474189763,
  both jobs green). Merge commit
  `7ae4b6c806b707f25cf1d84fdb31eb13546c2bd4`.
- **Post-merge CI** [47502256060](https://github.com/arunachaleswaranms/NextRep/actions/runs/47502256060):
  success, both jobs ("Format, analyze and test" and "Android builds and
  permission audit").
- **The owner authorized Phase 13E1** (the Android widget feasibility
  and security probe), the next phase in the approved order. That
  authorized nothing else: no 13C, production widget, physical-device,
  signing or release work.
- **Deferrals preserved, unchanged:**
  - X2 accessibility gaps R1–R5 close in 13C and 13D (§ 18.2);
  - physical TalkBack (U-1, U-2) stays NOT RUN;
  - the persistent Undo SnackBar behaviour stays unchanged pending 13C
    (B5);
  - the framework animation limitations stay documented (B6);
  - encrypted backups stay DEFERRED;
  - Weekly Focus stays CONDITIONAL.
- The three mandatory probe conditions of § 16 were executed in 13E1
  ([PHASE_13E1.md § 10](PHASE_13E1.md#10-date-boundary-and-marker-findings-mandatory-conditions-ac)).
