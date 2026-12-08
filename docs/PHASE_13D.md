# Phase 13D: NextRep v1.4.0 Settings, contextual help and Focus Guard experience

Release: **v1.4.0 Arc Companion**. Theme: **Simpler, Smarter, Closer.**

This phase gives NextRep one Settings hub, a dedicated Hydration Coach
screen, a guided Focus Guard set-up, honest Focus Guard reliability
wording (J1–J5), a notification-permission rationale before Android's
prompt, and the eight offline contextual-help topics of
[UI_UX_V1_4_SPEC.md](UI_UX_V1_4_SPEC.md) § 9, following its § 7.2,
§ 7.4–§ 7.6, § 8 and the D1–D12 criteria.

**Status: QUALIFIED, PR OPEN, NOT MERGED** (branch
`phase/13d-v1.4-settings-contextual-help`), awaiting Gate 13D (§ 25).
Every Gate 13D decision is **PENDING OWNER**; D12 is **PENDING OWNER**.

## 1. Baseline verification and owner authorization

Verified on 8 December 2026, before any implementation.

| Item | Expected | Verified |
|---|---|---|
| `origin/main` | `a2ec699355d699afb1592430ae7d060a399b1d9b` | `a2ec699355d699afb1592430ae7d060a399b1d9b` |
| PR #37 | merged | MERGED 2026-12-08 01:46:57 UTC, merge commit `a2ec699`, head `3562c9b819937c856695bb486b2d57061a255534` |
| Final PR-head CI | 47871851491, both jobs passed | success on `3562c9b`: Format, analyze and test ✓; Android builds and permission audit ✓ |
| Post-merge CI | [47965442297](https://github.com/arunachaleswaranms/NextRep/actions/runs/47965442297) | when the phase started, the first job had passed and the Android job was still running; it was watched to completion: **success, both jobs**, on `a2ec699`, completed 02:10:54 UTC. Implementation began only after that |
| Open PRs | none | none |
| Version | `1.3.0+4` | `1.3.0+4` (`pubspec.yaml`) |
| Application ID | `com.nextrep.nextrep` | unchanged |
| Database schema | v7 | `schemaVersion => 7` |
| Backup | writer 4, readers 1–4 | `BackupFormat.formatVersion = 4`; layouts 1–4 |
| Achievements | 32 | 32 catalog entries |
| Latest release | v1.3.0 | `v1.3.0`, assets `NextRep-v1.3.0-android.apk` (`sha256:a706759703f8894c2ef33772bb7d48a04e23fb0685b0e0639ffce8997754ec7f`) and its `.sha256` |
| Flutter tests | 2,934 | **2,934 passed**, 0 failed (`flutter test`, full suite started on the clean `a2ec699` tree; the first 13D edit to `settings_rows.dart` landed while it ran, so the authoritative baseline is post-merge CI "All tests": 2,934 passed) |
| JVM tests | 87 | 87 `@Test` methods on `a2ec699`; post-merge CI `:app:testDebugUnitTest` BUILD SUCCESSFUL |
| Permissions / components | 7 / 19 | re-verified by the release audit in § 21 |

The permanent signer (`65b70cd0…f0ba`) is untouched: no signing material
exists in this worktree and nothing was signed or published.

**Worktree.** Existing branches and worktrees were inspected first (one
worktree per earlier phase, all clean; the trusted checkout
`~/labs/NextRep` on an old branch, untouched). The branch
`phase/13d-v1.4-settings-contextual-help` was created from verified
`origin/main` in `~/labs/NextRep-13D`, which has no `key.properties`.

**Authorization.** The owner verified the Phase 13C experience, merged
PR #37 and authorized Phase 13D ("Verified, merged, next.").

## 2. Phase 13C merge and handoff

Recorded in [PHASE_13C.md § 29](PHASE_13C.md#29-gate-13c-outcome-owner-verification-merge-and-phase-13d-authorization)
and [PROJECT_STATE.md](../PROJECT_STATE.md). Gate 13C was accepted as a
whole; the twelve decisions were not individually stated. Persistent
completion Undo is the existing behaviour and stays.

Carried into this phase: R1 for the settings screens, the `SettingsRow`
focus-layout defect, E32's move into "About editing habits", the class-B
help migrations, the remaining class-A removals and the Focus Guard and
Hydration Coach redesigns. Carried past this phase: physical TalkBack,
physical-device animation performance, the landscape Journey strip, the
motion deferrals and every widget feasibility condition.

## 3. Settings hub

`/settings` ([`settings_hub_screen.dart`](../lib/features/settings/settings_hub_screen.dart)),
one new top-level route that is never redirected, so it opens in every
state (no Arc, setup, active, paused, ended).

| Group | Row | Status shown (read-only) | Opens (existing route) |
|---|---|---|---|
| REMINDERS | Reminders | `Off`, or `Daily 8:00 AM · Reflection 9:00 PM`, plus `· Notifications off` when a reminder is on and notifications aren't allowed | `/settings/reminders` |
| | Hydration Coach | `Off`, or `{Gentle / Balanced / Supportive} · On`, plus `· Needs the Water habit` / `· Notifications off` | `/settings/hydration` (new) |
| FOCUS (Android only) | Focus Guard | `Off`, `On`, `On · Needs Usage Access`, `On · No apps chosen`, `On · Notifications off`; "Stay aware of time in chosen apps" only until it is set up (the promotion that left Today in 13C) | `/settings/focus-guard` |
| FEEDBACK | Sound & Feedback | `{theme} · On` or `Off` | `/settings/sound` |
| YOUR DATA | Data & Backup | none (nothing to claim) | `/settings/data` |
| NEXTREP | About NextRep | `Version {installed version}` as the platform reports it | `/settings/about` |

- **Honest statuses.** Read from the stored settings and the platform's
  current permission state. While a value loads nothing is claimed (no
  status); a failed read says `Status unavailable` (`Version
  unavailable` for About), never a guess.
- **Focus Guard visibility.** The FOCUS group is left out where Focus
  Guard can't work: the platform is `UnsupportedFocusGuardPlatform`
  (iOS) or reports usage access as unsupported. A status that failed to
  load keeps the row (it says so) rather than hiding the way in.
- **Opening the hub changes nothing.** No permission request, no write,
  no scheduling, no sound warm-up or preview, no haptic, no network
  request. The hub doesn't import the completion-sound controller
  (source test); the phase13d test compares scheduler, permission,
  settings-page, haptic and sound counters before and after opening,
  resuming over and leaving the hub. On the emulator the app's UID
  showed **0 bytes rx/tx** in `dumpsys netstats` after the whole session
  (hub, every settings screen, J3, J4, help sheets).
- **Fresh after a trip out.** Every status is re-read when the app
  resumes (permissions may have changed in system settings) and when a
  row's screen is closed.

## 4. Navigation matrix

Every origin reaches the hub in one tap; Back returns to the origin.

| Origin | Before (v1.3 / 13C `a2ec699`) | After (13D) | Test |
|---|---|---|---|
| Today, active | gear → interim menu of 5 screens (13C) | gear → hub | `phase13d_settings_test` D1 "one tap opens the hub"; `phase13c_core_screens` C1 |
| Today, paused | gear → interim menu | gear → hub | D1 (paused origin); emulator `after/paused-today*.png` |
| Arc History | four header icons (Focus Guard, Sound, Data & Backup, About) + Insights | **one** Settings action + Insights | D1 "History has one Settings action" |
| Summary (historical and home) | About link | Settings action → hub | D1 (both Summary origins); `phase11d_about_flow` |
| Saved setup hub | settings + history links | one Settings row + history link | D1; `setup_control_flow` |
| Journal bell | Reminders | Reminders (unchanged shortcut) | D1 "the Journal bell stays a shortcut" |
| Onboarding / Habit Setup | About link | About link (unchanged) | `sound_settings_test` "no Arc" |

- **Direct routes preserved (D2).** `/settings/reminders`,
  `/settings/data`, `/settings/focus-guard`,
  `/settings/focus-guard/apps`, `/settings/sound` and `/settings/about`
  are unchanged; reminder and Focus Guard notification payloads still
  resolve to the same screens (`app_routes_test`, `phase11c`,
  `phase11e_combined_flow`). **Exactly two new route paths:**
  `/settings` and `/settings/hydration` (`app_routes_test` "Settings
  (Phase 13D)": both constants, never redirected in five Arc states).
- **Removed entry widgets:** `FocusGuardButton`, `SoundSettingsButton`
  and `AboutButton` (their places now hold the one Settings action).
  `AboutLink` stays for onboarding and Habit Setup.
- **Back stack.** A settings screen opened from the hub sits over it, so
  leaving it returns to the hub, then to the origin (tests updated for
  the extra page: § 21).

## 5. SettingsRow correction

Commit `d5ba917` ([`settings_rows.dart`](../lib/shared/widgets/settings_rows.dart)):

- The keyboard focus ring is drawn with `WinterRingOverlay` instead of
  the `ListTile` shape, which grew a focused row by 4 dp and pushed the
  rows below it. `settings_rows_focus_test` (10 tests) proves focus moves
  nothing at 1× and 2× (row rectangles and text positions identical
  focused vs idle, ring painted); a control case rebuilds the old
  construction and shows it grew.
- Each row is one merged semantics node. Switch and radio rows carry an
  explicit `enabled` state so a disabled row is announced as disabled
  and, like Flutter's own disabled controls, is exempt from the
  text-contrast guideline (`settings_rows_semantics_test`, 5 tests).
- Tappable rows use the shared `PressFeedback`; `SettingsRadioRow` joins
  the family (used by Hydration Coach's style and the sound themes).
- R1 (settings rows' focus) is closed for every settings screen (§ 17).

## 6. Reminders permission rationale

[`notification_rationale.dart`](../lib/features/reminders/notification_rationale.dart),
beside each reminder switch that is off while notifications aren't
allowed (Daily, Evening reflection, Hydration Coach, Focus Guard's
switch):

| State | What the row says | Action |
|---|---|---|
| Android 13+, prompt possible | "NextRep needs permission to show this reminder. Android will ask you." ("iOS will ask you." on iOS) | the switch asks as before |
| Refused this session, or Android 7–12 (no prompt exists) | "Notifications are off for NextRep. You can turn them on in system settings." | **Open notification settings** (J3) |
| A reminder on, notifications off (E54, unchanged) | "Notifications are turned off for NextRep in system settings, so reminders can't appear." | Open notification settings |
| Allowed | nothing | — |
| The settings page can't open | snack: "Couldn't open system settings. Open your phone's Settings, then Apps, NextRep, Notifications." | — |

Nothing is requested when a screen opens; the prompt appears only when
the user turns a switch on (`phase13d_settings_test` D7, 6 tests; the
scheduler fake counts requests). Returning from system settings re-reads
the permission. **Emulator (API 36, R8 build):** rationale shown
(`shots/05`), the real Android prompt on the switch (`06`), the refusal
wording with J3 (`07`), J3 opened `AppNotificationSettingsActivity` for
the app's own package (`08`), allowing there and returning removed the
rationale without turning anything on (`09`). See § 23 for the
previous-session permanent-denial limitation, observed in `32`–`33`.

## 7. Hydration Coach screen

`/settings/hydration` ([`hydration_coach_screen.dart`](../lib/features/reminders/hydration_coach_screen.dart)):
the switch with E56 as its description; the rationale or E54 note; E57
(needs the Water habit, switch only turns off) and E55 (needs an active
Arc) as states; REMINDER STYLE as three radio rows ("Up to N nudges a
day"); Active hours as a row with its window; **About Hydration Coach**
in the app bar. It uses the same settings, controller, scheduler and
messages as before: no other Water goal, tracker or calculation. The
Reminders screen keeps a row to it (with its status), and the old
inline Hydration card left Reminders. Evidence: `shots/10`, `after/landscape-*`.

## 8. Active-hours editing

[`active_hours_sheet.dart`](../lib/features/reminders/active_hours_sheet.dart):
one transactional change instead of the old two-picker sequence.

- Start and End are a local draft; the rule is stated ("Hydration Coach
  only nudges between these times, on the same day.").
- **Save** checks the whole window with the existing `HydrationWindow`
  rule (same day, 8–18 hours) and stores it **once** through the
  existing settings operation; an unchanged window closes without a
  write; an invalid one is refused inline in a live region (the
  existing message), nothing stored.
- While the save is in flight Save shows "Saving…", a second tap does
  nothing and the sheet can't be dismissed; a failed write keeps the
  sheet and the draft and says why (retry possible).
- **Cancel, system Back, Esc, a drag down or a tap outside store
  nothing** (each tested after changing Start).
- Reduced motion: the sheet is in place on its first frame. The heading
  takes focus when it opens.
- Tests: `phase13d_settings_test` D6, 13 tests. Emulator: sheet (`11`),
  draft 9:00 AM (`12`), Back stored nothing (`13`), Save stored 9:00 AM
  – 8:00 PM (`14`), 9 PM start refused inline (`15`), 2× (`30`),
  landscape (`after/landscape-active-hours-sheet.png`); video
  `active-hours.mp4`.

## 9. Focus Guard guided setup

[`focus_guard_settings_screen.dart`](../lib/features/focus_guard/focus_guard_settings_screen.dart):

1. **Usage Access**: Allowed / Not allowed; E59 rationale with the
   privacy sentence visible beneath it ("Today's usage is read from
   Android when needed. It is not stored as usage history or sent
   anywhere."); Allow / Manage Usage Access.
2. **Apps**: the chosen apps, or E61; Choose / Edit apps.
3. **Daily budget**: `Set`; "Combined daily budget" row → the budget
   editor (E62's dialog line kept; Save is now a filled button).
4. **Notifications** (optional): On / Off; the "separate" line (E60);
   **Open notification settings** (J3) when off.

Then the **Focus Guard** switch, whose description names what's
missing: "Allow Usage Access and choose at least one app to turn Focus
Guard on." / "Allow Usage Access…" / "Choose at least one app…", or the
state ("On. Checking in the background.", "On, but paused: Usage Access
is off.", "On, but paused: no apps are chosen.", "Off."). It is enabled
only when both prerequisites are met (or to turn it off). Below it the
J1 line, and the notification rationale when off. Then **BACKGROUND
USE** with J4. Each step heading is announced as "Step N, Title: state".
The "How it works" card is gone (§ 13, E63); E58 "It does not block
apps." stays in the intro. Tests: `phase13d_settings_test` J1–J5 (15
tests incl. all 8 access × apps × notification combinations) and the
updated `phase11c_focus_guard_flow_test`. Emulator: `16`–`24`, video
`focus-guard-guided-setup-refresh-help.mp4` (real Usage Access page,
return refresh, app choice, the real notification prompt, help).

## 10. J1–J15 decisions and evidence

| Item | Decision | Status | Evidence |
|---|---|---|---|
| J1 honest reliability | approved | **IMPLEMENTED**: "Checks run when Android allows; they can be delayed." under the switch; "about 15 minutes apart, but your phone may delay them" in help | J1–J5 tests; `shots/17` |
| J2 guided prerequisites | approved | **IMPLEMENTED**: ordered four steps, switch names what's missing, filled budget Save | J2 tests (8 combinations); `16`, `17`, `23` |
| J3 notification settings | approved | **IMPLEMENTED**: app notification page (API 26+), app details fallback / on 24–25 | JVM + Dart bridge tests; emulator API 36 `08`, `22` |
| J4 app settings for background | approved | **IMPLEMENTED**: "Open NextRep's app settings" → app details page | JVM tests; emulator `18` (SpaActivity app info for the app's own package) |
| J5 battery guidance | approved | **IMPLEMENTED** in About Focus Guard, wording as approved, no guarantee | J5 test; `24` |
| J6 Restricted-state detection | conditional | **NOT IMPLEMENTED** (needs separate approval; D-G10) | — |
| J7 "Last checked" timestamp | conditional | **NOT IMPLEMENTED**, no native write path (D-G11) | — |
| J8 WorkInfo state | deferred | NOT IMPLEMENTED | — |
| J9 battery-optimization list | deferred | NOT IMPLEMENTED | — |
| J10 manufacturer deep links | deferred | NOT IMPLEMENTED (no OEM intents) | native audit § 11 |
| J11–J14 (forced exemption, shorter polling, expedited work, exact alarms, foreground / persistent services, heartbeats, accessibility, VPN, notification listener, overlays, blocking, check-on-open nudges) | prohibited | **NONE PRESENT** | release audit § 22 (permissions and services unchanged) |
| J15 reboot / restart recovery | unchanged | **UNCHANGED** (no native Focus Guard code touched) | JVM tests 87 → 93, the 87 unchanged pass |

## 11. Native settings-intent security audit

Diff: `MainActivity.kt` (+7: register / dispose one channel),
`settings/SystemSettingsChannel.kt` (new, 71 lines),
`settings/SystemSettingsTargets.kt` (new, pure data, 66 lines),
`SystemSettingsTargetsTest.kt` (6 JVM tests).

| Check | Result |
|---|---|
| Method-channel input | Three methods, **no arguments read**: `openNotificationSettings`, `openAppSettings`, `notificationPromptAvailable`; anything else → `notImplemented` |
| Actions | Fixed: `ACTION_APP_NOTIFICATION_SETTINGS` (+`EXTRA_APP_PACKAGE`), `ACTION_APPLICATION_DETAILS_SETTINGS` (`package:` URI). No battery-optimization request, no OEM page |
| Package | Always `activity.packageName` (the `.qualification` build opened its own pages on the emulator) |
| Version checks | API ≥ 26: notification page then app details fallback; API 24–25: app details. Prompt available only on API ≥ 33 |
| Launching | From the foreground activity on a user tap; `ActivityNotFoundException` / `SecurityException` → next target → `false` |
| Failure handling (Dart) | `false` / missing plugin / unexpected answer → "didn't open" + snack with manual path; never throws (`android_system_settings_test`, 6 tests) |
| State refresh | Unchanged lifecycle model: screens re-read on resume; nothing is cached from the trip |
| Components / permissions | **7 permissions, 19 components, unchanged**; no exported change; Focus Guard provider still non-exported; `:focus_guard` separation, WorkManager scheduling, R8 keep rules unchanged (CI audit replayed locally: `AUDIT_OK`) |
| Storage / telemetry / background work | none added; nothing logged |
| Version evidence | JVM tests for API 24–36 (24, 25; 26, 28, 31, 33–36; prompt from 33); **emulator only API 36** (the only system image installed). API 24/25 and 26–35 device behaviour **NOT RUN** (§ 23) |

## 12. All eight help topics

[`help_topics.dart`](../lib/shared/help/help_topics.dart), constant
Dart strings shown by the Phase 13B `ContextualHelpButton` /
`ContextualHelpSheet` / `HelpTopic` (no new framework).

| Topic | Opened from | Points | Carries |
|---|---|---|---|
| About habit setup | Habit Setup ("Choose your habits"), habit form | 4 | E10, E13, the two goals, E14 2nd sentence |
| About editing habits | Your habits app bar, habit edit sheet | 4 | E31 default, renames now / past goals kept, E13, E32 |
| About the Journey | Journey app bar (was "Legend"), with the day markers drawn above | 4 | marker meaning, E39, E38 2nd sentence, Path / Calendar |
| About weekly reviews | Weekly Review app bar | 2 | E41 |
| About Insights | Insights app bar | 3 | E42, E43 |
| About achievements | Achievements app bar | 2 | E47 |
| About Hydration Coach | Hydration Coach app bar | 5 | how the pace check works (existing behaviour only) |
| About Focus Guard | Focus Guard app bar | 6 | E63 lines 1–3 (delayed checks, force-stop, one reminder a day, no effect on habits / XP / streaks), J5, non-blocking, the privacy sentence (repeated; also visible on the screen) |

`contextual_help_test` "the eight v1.4 topics" checks titles, 2–6
points each, no URL / markup / address, and that the file imports only
the help widget. Every topic opens from its screen in the layout matrix
(§ 17). Emulator: `02`, `24`, `37`–`39`, `41`.

## 13. Full copy inventory

| ID | Original | Class | Now | Test |
|---|---|---|---|---|
| E10 | "Hold and drag to put them in your order." | B | removed from Habit Setup (`SetupLabels.reorderHint` deleted); "About habit setup" | `setup_control_flow`; help test |
| E13 | "Done / not done, on normal and Minimum Days." (×2) | B | removed from form and edit sheet; both help topics | help tests |
| E14 | "Log the time once a day, between 18:00 and 05:59. Clock-time habits keep the same target on a Minimum Day." | C + B | 1st sentence stays in the form; 2nd → "About habit setup" | `phase13c_core_screens` |
| E31 | Habits intro, 5 variants | B (default) + C | default variant removed → "About editing habits"; paused, last-day and read-only variants stay | `phase3_flow` (last-day) |
| E32 | "Clock-time habits keep the same target on a Minimum Day." (edit sheet) | A → resolved in help | removed from the sheet; in "About editing habits" | help test |
| E33 | "A new name applies now. Goal changes start tomorrow…" | C | **kept** at the edit decision point | `phase13c_core_screens` |
| E38 | "Joined on Day N. Earlier days don't count against you." | C + B | "Joined on Day N." stays; rule → "About the Journey" | `phase6_flow` |
| E39 | Legend footnote | B | in "About the Journey" (Legend sheet → help topic) | `calendar_navigation` |
| E41 | Weekly Review definition | B | → "About weekly reviews" | `weekly_review_screen_test` |
| E41b | "Stats appear after…" / "Today counts once it ends." | C | **kept** | `weekly_review_*` |
| E42, E43 | Insights definitions | B | → "About Insights" | `phase13c_core_screens` |
| E44 | Moods privacy line | C | **kept** | `phase13c_layout` insights scene |
| E47 | "Collectibles for showing up. They never change your XP." | B | → "About achievements" | `phase13c_layout` achievements |
| E54 | notifications off while a reminder is on | C | **kept**, now with J3 | D7 tests |
| E55, E56, E57 | Hydration states / description | C | **kept** on Hydration Coach (E55 also on Reminders) | `phase11b_hydration_flow` |
| E58 | "It does not block apps." | C | **kept** in the intro | `phase11c` |
| E59 | Usage Access rationale | C | **kept**, privacy sentence beneath it | J tests |
| E60 | notifications separate | C | **kept** in step 4, + J3 | J3 test |
| E61 | "No apps chosen yet. Only the apps you choose are measured." | C | **kept** in step 2 | `phase11c` |
| E62 | "Shared by all chosen apps." (card) / dialog line | A + C | card line removed; "One budget, shared by all chosen apps." kept in the editor | budget test |
| E63 | "How it works" card (4 lines) | B (1–3) + C (4) | card removed; 1–3 → "About Focus Guard"; 4 (privacy) visible under E59 and repeated in help | J5 test |
| E64 | "Focus Guard is available on Android." | C | **kept** (and the hub hides the row off Android) | `phase11c` |
| E65 | Sound subtitle, turn-on hint, silent / DND line | C | **kept** | `sound_settings_test` |
| E67, E69–E73 | backup replacement, encryption and dialog warnings | C | **kept** at their decision points | `phase5_flow`, `phase7_release_smoke` |
| E74 | About identity | K | kept (title duplicate removed: app bar "About NextRep", no eyebrow) | `phase11d` |
| E75 | 3 update lines | A (1st) + C | 1st line removed; lines 2–3 kept | `phase11d` |
| E76, E77, E78 | iOS note, privacy card, official source | C | **kept** | `phase11d`, iOS smoke |
| About "SETTINGS" card | links to settings screens | A | removed (the hub replaces it) | `sound_settings_test` "no Arc" |
| Duplicate titles / eyebrows | Data & Backup, About, Focus Guard eyebrows | A | removed | `phase5`, `design_system_screens` |

New copy (all **PENDING OWNER**, D12): the hub's group names, rows and
status strings (§ 3); `NotificationCopy` (§ 6); `ActiveHoursCopy`;
`FocusGuardCopy` step, state, J1, J4 and failure strings (§ 9); the
eight help topics (§ 12).

## 14. Class-C visibility test mapping

Each class-C item that sits next to a migrated sentence has a
visibility assertion on its screen (not in help): E14 1st sentence,
E31 restriction variants, E33, E38 "Joined on Day N.", E41b, E44, E54,
E55–E57, E58–E61, E62 dialog line, E63 line 4 (privacy, asserted on
the screen **and** in help: `findsNWidgets(2)` with the sheet open),
E64, E65, E67, E69–E73, E75 lines 2–3, E76–E78. Tests asserting
class-B content now open the help sheet first; no class-C assertion
was weakened.

## 15. Sound, Backup and About changes

- **Sound & Feedback:** `WinterPageScaffold`, `SectionHeader`,
  `SettingsSwitchRow` and `SettingsRadioRow` themes; previews, themes,
  sounds, haptics, assets and playback policy unchanged; E65 kept;
  opening it plays nothing (existing tests).
- **Data & Backup:** eyebrow removed only; every warning (E67,
  E69–E73) and confirmation unchanged; export and restore stay user
  initiated; format 4, readers 1–4, schema 7 unchanged.
- **About NextRep:** app bar "About NextRep", eyebrow and the SETTINGS
  card removed, E75 line 1 removed; all update-check states and copy
  unchanged (`phase11d_about_flow` passes unmodified apart from the
  entry path); no check on open (the hub test and `network_boundary`).

## 16. Motion and reduced-motion behavior

No new custom animation, timer, poll or perpetual effect. Settings rows
reuse `PressFeedback`; sheets use Flutter's modal sheet, opened with
`AnimationStyle.noAnimation` when reduced motion is on (help sheet as
in 13B, active-hours sheet new; tested on the first frame). No success
animation, celebration or XP for settings. The short Flutter framework
page-transition limitation documented in 13C still applies. Emulator:
`reduced-motion-off-then-on.mp4` (help and active-hours sheets with
animation scales 0, then 1) and `shots/42` (a spot-check, not a frame
measurement). Phase 13C motion tests pass unchanged.

## 17. Accessibility closure

- **Layout matrix** ([`phase13d_layout_test.dart`](../test/integration/phase13d_layout_test.dart),
  136 tests): 19 scenes (hub, Reminders, Hydration Coach, active-hours
  sheet, Focus Guard not set up and on, app picker, budget editor,
  Sound, Data & Backup, About, all eight help topics opened from their
  screens) × the seven shared layouts, scrolled through: no overflow,
  no clipped line, nothing scrolls sideways, every visible button ≥ 48
  dp inside the screen. Then `expectA11yGuidelines` (tap targets,
  labels, text contrast) on all 19 scenes at 1×, 2× and high contrast.
- **Exemptions (two, narrow, device-checked).** Over a sheet only the
  sheet's text is checked (the page beneath has its own sweep: Journey's
  two-line day labels need the device font, PHASE_13C.md § 16). A text
  field's floating label ("Search apps", "Minutes per day") is wider
  than the field at 1.5×/2× only in the square test font; **on the
  emulator at 360 dp and 2× both fit** (`shots/25`, `shots/27`).
- **Help accessibility** (§ 22 of the brief): 48 dp button, "About
  {topic}" label and tooltip, "Opens help" hint, Enter / Space, named
  route, heading focus, scrolling, 90 % height, SafeArea, Close,
  outside tap, drag, Back, Esc, focus return and scroll position are
  covered by `contextual_help_test` (13B) for the component and by the
  matrix for every real topic.
- **Settings rows:** R1 closed (§ 5).
- **Bold text, landscape:** emulator `after/bold-*`, `after/landscape-*`.
- **High contrast:** Android's "High contrast text" doesn't reach
  Flutter's high-contrast flag (the screenshots `after/high-contrast-*`
  show the normal palette with the system's outlined text); the
  high-contrast palette is qualified by the widget guidelines only.
- **NOT RUN:** physical TalkBack; on-device Esc and keyboard focus
  rings (adb key injection doesn't drive Flutter's hardware keyboard,
  as recorded in 13C; covered by widget tests).

## 18. Before-and-after screenshots

Outside the repository, synthetic data only (a fresh Rolling Arc set up
through onboarding with the default habits; Chrome as the chosen app),
on a disposable API 36 AVD (`NextRep13D_API36`, deleted afterwards),
R8 release builds under temporary, uncommitted application-ID suffixes
(`.before` from `a2ec699`, `.qualification` from this branch):

- Before: `~/nextrep-qualification/13d/before/` (`b01`–`b12`: Today,
  the interim settings menu, Reminders, Focus Guard incl. "How it
  works", Sound, Data & Backup, About incl. SETTINGS card, History's
  four icons, Insights, Journey "Legend", Achievements, Your habits).
- After: `~/nextrep-qualification/13d/shots/` (`01`–`42`: help sheets,
  Today, hub, Reminders and the prompt / refusal / J3 / refresh,
  Hydration Coach, active hours, Focus Guard steps, J4, budget editor,
  app picker, 2× at 360 dp, Sound, Data & Backup, About, History,
  reduced motion) and `~/nextrep-qualification/13d/after/` (bold, high
  contrast, landscape, paused Today → hub).
- Not captured on the device: Summary and saved-setup entries
  (widget-tested in D1) and "About weekly reviews" (no finished week
  on a Day-1 synthetic Arc; widget-tested in the matrix).

## 19. Screen recording paths

`~/nextrep-qualification/13d/`: `settings-entry-points.mp4` (Today →
hub → Focus Guard → back; Today → hub), `focus-guard-guided-setup-refresh-help.mp4`
(Usage Access page, refresh on return, apps, the switch with the real
notification prompt, About Focus Guard open / Close),
`active-hours.mp4` (draft, Back stores nothing, Save, invalid window,
Cancel), `reduced-motion-off-then-on.mp4`. They show behaviour on an
emulator; they don't establish physical-device performance.

## 20. D1–D12 matrix

| | Criterion | Result | Evidence |
|---|---|---|---|
| D1 | One-tap hub from all required states, accurate status | **PASS** | § 3, § 4; D1 tests; emulator `04`, `21`, `paused-today-to-settings-hub` |
| D2 | Existing routes, notification and nudge destinations valid | **PASS** | `app_routes_test`, `phase11c`, `phase11e_combined_flow` |
| D3 | Class-B migration + class-C visibility tests | **PASS** | § 13, § 14 |
| D4 | Ordered Focus Guard prerequisites, missing items named, J3 works, no new permission | **PASS** | § 9, § 11; audit 7 / 19 |
| D5 | Honest timing, J1–J5 | **PASS** | § 10 |
| D6 | Hydration Coach screen, one atomic active-hours operation | **PASS** | § 7, § 8 |
| D7 | Rationale before Android's prompt | **PASS with limitation** | § 6; the previous-session permanent-denial case (§ 23) |
| D8 | About simplified, update safety visible | **PASS** | § 15; `phase11d` |
| D9 | Data & Backup warnings preserved | **PASS** | § 15; `phase5`, `phase7_release_smoke` |
| D10 | Constant offline help | **PASS** | § 12; source and content tests; 0 bytes on the emulator |
| D11 | Tap-target, label, contrast guidelines at 1× and 2× | **PASS** (widget guidelines; physical TalkBack NOT RUN) | § 17 |
| D12 | Owner signs off hub, moved / removed copy, Focus Guard wording | **PENDING OWNER** | § 13, § 25 |

## 21. Full regression results

| Check | Result |
|---|---|
| `flutter pub get`, `dart format --set-exit-if-changed .`, `flutter analyze` | clean; 0 changed; **No issues found** |
| `flutter test` (full suite) | **3,152 passed, 0 failed** (baseline 2,934; +218) |
| New / extended Phase 13D tests | `phase13d_settings_test` 48, `phase13d_layout_test` 136, `android_system_settings_test` 6, `settings_rows_focus_test` 10, `settings_rows_semantics_test` 5, `contextual_help_test` +1 (28), `app_routes_test` +6 (31); CI step "Phase 13D tests" added |
| JVM `:app:testDebugUnitTest` | **93 passed** (87 + 6), 0 failures |
| `flutter build apk --debug` / `--release` | ✓ both (release signed with the debug key: no `key.properties`) |
| Release permission and component audit (CI step replayed) | **AUDIT_OK**: 7 permissions, 19 components, provider non-exported, keep rules intact |
| `flutter build ios --simulator --debug` | ✓ |
| iOS integration smokes (iPhone 17 Pro, iOS 27) | `phase11e_ios`, `phase7_release`, `day_one`, `phase2`, `phase11d_about`: **PASS**. The first four had been failing **on `main` `a2ec699` too** (re-run on a detached baseline worktree): Phase 13C renamed Habit Setup's "Review & Start" / "Continue to Start" to "Review" / "Continue" and CI doesn't run `integration_test/`. Their `_confirmStart` labels were refreshed (`b691080`). The deferred historical `phase3`–`phase6` smokes were **not touched** |
| Identity | version `1.3.0+4`, schema 7, backup writer 4 / readers 1–4, 32 achievements; no dependency, manifest, Gradle, R8 or Info.plist change |

Modified expectations (no test removed; ten renamed): entry points now
go through the hub (`openFromSettings` / `openSettingsHub` helpers in
`test/support/ui.dart`); an extra Back for the hub page; History,
Summary and saved-setup entries; Phase 13C's C1 order and `settingsHub`
layout scene; class-B assertions open help; E38 / E62 / E63 / E75 /
About SETTINGS / Legend tooltip text; the budget-tile width check (a
title width > 200 dp at > 1.3×, since the step rows are full-bleed);
the method-channel set gains `com.nextrep.nextrep/system_settings`.

## 22. Security and behavior preservation

- No new dependency, permission, component, exported change, storage,
  telemetry, background work, network behaviour or route besides the
  two approved.
- No tracking, XP, streak, achievement, Weekly Review, Calendar or
  reminder-scheduling rule changed; hydration and Focus Guard planning
  untouched (only their settings presentation).
- No signing change; nothing signed or published; v1.3.0 unchanged.
  The trusted checkout `~/labs/NextRep` was not modified; emulator-5554
  and its official install were not touched; no physical device.
- Emulator data synthetic; the app UID sent **0 bytes** in both
  sessions.

## 23. Explicit limitations

1. **Notification rationale after a permanent denial in an earlier
   session.** Android reports a prompt as possible from API 33 without
   saying whether it was permanently denied, so a new session shows
   "Android will ask you" once; turning the switch on then shows no
   prompt, and the row immediately switches to the settings wording
   with J3 (nothing turns on, nothing wrong is stored; emulator `32`,
   `33`). After one refusal in the current session the wording is
   conservative (settings), although Android would ask once more.
2. **API 24/25 and 26–35 not run on a device**; only API 36 (the
   installed image). Version selection is JVM-tested.
3. **Onboarding has no Settings or Sound entry** since About's SETTINGS
   card was removed (approved class-A removal); Sound is reachable once
   an Arc exists.
4. **High contrast on Android** isn't surfaced to Flutter (§ 17).
5. **Physical TalkBack, on-device Esc and keyboard rings: NOT RUN.**
6. Flutter's framework page transition is not shortened mid-effect by
   reduced motion (13C limitation, unchanged).
7. Turning notifications off in Android's settings revokes the runtime
   permission and Android restarts the app (observed; platform
   behaviour, as is the bold-text configuration recreating the
   activity).
8. Phase 13C's landscape Journey viewport (about 60 dp for the path at
   360 dp landscape height) is **not** addressed here: mandatory
   pre-release usability item, recommended for 13H.
9. `phase3`–`phase6` iOS smokes remain stale (deferred since 12I).
10. J6 and J7 are not implemented; J8–J10 deferred.

## 24. Phase 13E2 handoff

13E2 (read-only Arc Progress widget, GO in 13E1) is **not started**.
It can link its "open settings" needs to `/settings` and reuse
`SettingsStatus` wording; it must keep every 13E1 condition. No widget
code, Weekly Focus or habit / XP change is in this PR.

## 25. Gate 13D decisions

All **PENDING OWNER**; recommendations are not authorization.

| | Decision | Recommendation |
|---|---|---|
| D-G1 | Permanent Settings hub and grouping (§ 3) | approve |
| D-G2 | Consolidated navigation (§ 4), incl. History's single action and no Settings entry in onboarding | approve |
| D-G3 | Contextual help and copy migration (§ 12–§ 14) | approve after reading the eight topics |
| D-G4 | Focus Guard checklist and permission wording (§ 9) | approve |
| D-G5 | Generic Android background-use guidance (J4, J5) | approve |
| D-G6 | Hydration Coach screen and active-hours editor (§ 7, § 8) | approve |
| D-G7 | Reminder permission rationale (§ 6), with limitation § 23.1 | approve |
| D-G8 | Data & Backup and About safety wording (§ 15) | approve |
| D-G9 | Settings accessibility closure (§ 5, § 17) | approve; physical TalkBack stays open |
| D-G10 | J6 Restricted-state detection | keep deferred until reliable evidence that the Restricted state is meaningful |
| D-G11 | J7 "Last checked" timestamp | keep deferred unless the owner values it enough to approve a new native private-file write path |
| D-G12 | Settings motion and overall polish (§ 16) | approve |
| D-G13 | Proceed to Phase 13E2 | owner's call after merging |
