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
The final independent review's findings F1–F3 are resolved (§ 26).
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
| Android 13+ (a prompt is possible, or the check failed: unknown) | "NextRep needs notification permission to show this reminder. Android may ask you to allow it. You can also enable notifications in system settings." | **Open notification settings** (J3); the switch asks as before |
| iOS | "NextRep needs notification permission to show this reminder. iOS may ask you to allow it. You can also enable notifications in the Settings app." | no button (iOS can't open the page from NextRep); the switch asks as before |
| Refused this session, or Android 7–12 (no prompt exists) | "Notifications are off for NextRep. You can turn them on in system settings." | **Open notification settings** (J3) |
| A reminder on, notifications off (E54, unchanged) | "Notifications are turned off for NextRep in system settings, so reminders can't appear." | Open notification settings |
| Allowed | nothing | — |
| The settings page can't open | snack: "Couldn't open system settings. Open your phone's Settings, then Apps, NextRep, Notifications." | — |

**No wording promises a prompt (F1, § 26.1).** The platform check says
only whether Android has a runtime prompt (API 33+); it can't say
whether Android will show it again after earlier refusals (a permanent
denial in an earlier app session is invisible to NextRep, and the
in-memory refusal flag doesn't survive a restart). The first row is
therefore conditional ("may ask") and names system settings, and the
J3 button sits beside it wherever the page can be opened, so the
recovery route is there even when Android shows nothing. On Focus
Guard the button stays in step 4 only (the same screen, the same
state), not repeated under the switch. A failed capability check reads
as unknown (the conditional row) instead of failing the screen.

Nothing is requested when a screen opens; the prompt appears only when
the user turns a switch on (`phase13d_settings_test` D7 / F1, 12 tests,
and two Focus Guard tests; the scheduler fake counts requests).
Returning from system settings re-reads the permission. **Emulator
(API 36, R8 build, before F1):** the real Android prompt on the switch
(`06`), the refusal wording with J3 (`07`), J3 opened
`AppNotificationSettingsActivity` for the app's own package (`08`),
allowing there and returning removed the rationale without turning
anything on (`09`). **Emulator after F1 (API 24, 26, 34):** § 26.3.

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
  nothing and the sheet can't be dismissed by **any** route (F2,
  § 26.2: Back, Esc and a tap outside are held by `PopScope`; a drag
  or fling, on the content or the drag handle, is absorbed; the
  handle's "Dismiss" action asks the route and is held too); a failed
  write keeps the sheet and the draft and says why (retry possible).
- **Cancel, system Back, Esc, a drag down (content or handle), the
  handle's "Dismiss" action or a tap outside store nothing** before
  Save (each tested after changing Start).
- Reduced motion: the sheet is in place on its first frame. The heading
  takes focus when it opens.
- Tests: `phase13d_settings_test` D6, 28 tests (13 + 15 for F2). Emulator: sheet (`11`),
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
| J3 notification settings | approved | **IMPLEMENTED**: app notification page (API 26+), app details fallback / on 24–25; offered beside the conditional rationale too (F1) | JVM + Dart bridge tests; emulator API 36 `08`, `22`; **API 24, 26, 34** (§ 26.3) |
| J4 app settings for background | approved | **IMPLEMENTED**: "Open NextRep's app settings" → app details page | JVM tests; emulator API 36 `18` (SpaActivity app info for the app's own package); **API 24, 26, 34** (§ 26.3) |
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
| Version evidence | JVM tests for API 24–36 (24, 25; 26, 28, 31, 33–36; prompt from 33); **emulator API 24, 26, 34** (F3, § 26.3) and **API 36**. API 25, 27–33 and 35 not run on an emulator; no physical device |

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
status strings (§ 3); `NotificationCopy` (§ 6, revised by F1, below);
`ActiveHoursCopy`;
`FocusGuardCopy` step, state, J1, J4 and failure strings (§ 9); the
eight help topics (§ 12).

**Notification copy for sign-off (D12, revised by F1).** The spec's
approved sentence (UI_UX_V1_4_SPEC.md § 2.22, "…Android will ask you")
is superseded here, pending the owner, because it promises a prompt
the platform may not show.

| Key | Before F1 | Now | Where |
|---|---|---|---|
| `NotificationCopy.rationaleAndroid` | "NextRep needs permission to show this reminder. Android will ask you." | "NextRep needs notification permission to show this reminder. Android may ask you to allow it. You can also enable notifications in system settings." | Reminders (Daily, Evening reflection), Hydration Coach, Focus Guard switch; with **Open notification settings** except on Focus Guard (step 4 holds it) |
| `NotificationCopy.rationaleIOS` | "NextRep needs permission to show this reminder. iOS will ask you." | "NextRep needs notification permission to show this reminder. iOS may ask you to allow it. You can also enable notifications in the Settings app." | the same rows on iOS (no button) |
| `NotificationCopy.settingsRequired` | unchanged | "Notifications are off for NextRep. You can turn them on in system settings." | after a refusal this session; Android 7–12 |
| `NotificationCopy.offWhileOn` (E54) | unchanged | "Notifications are turned off for NextRep in system settings, so reminders can't appear." | a reminder on, notifications off |
| `NotificationCopy.openSettings` | unchanged | "Open notification settings" | J3 |
| `NotificationCopy.settingsUnavailable` | unchanged | "Couldn't open system settings. Open your phone's Settings, then Apps, NextRep, Notifications." | J3 when no page opens |
| `ReminderMessages` permission denied | unchanged | "Notifications weren't allowed, so the reminder stays off. You can allow them in system settings at any time." | snack after a refused turn-on |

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
| D4 | Ordered Focus Guard prerequisites, missing items named, J3 works, no new permission | **PASS** | § 9, § 11; audit 7 / 19; J3 / J4 on API 24, 26, 34, 36 (§ 26.3) |
| D5 | Honest timing, J1–J5 | **PASS** | § 10 |
| D6 | Hydration Coach screen, one atomic active-hours operation | **PASS** (F2 corrected: drags and the handle could dismiss mid-save) | § 7, § 8, § 26.2 |
| D7 | Rationale before Android's prompt | **PASS** (F1: conditional wording, settings route beside it; no prompt promised) | § 6, § 13, § 26.1, § 26.3 |
| D8 | About simplified, update safety visible | **PASS** | § 15; `phase11d` |
| D9 | Data & Backup warnings preserved | **PASS** | § 15; `phase5`, `phase7_release_smoke` |
| D10 | Constant offline help | **PASS** | § 12; source and content tests; 0 bytes on the emulator |
| D11 | Tap-target, label, contrast guidelines at 1× and 2× | **PASS** (widget guidelines; physical TalkBack NOT RUN) | § 17 |
| D12 | Owner signs off hub, moved / removed copy, Focus Guard wording | **PENDING OWNER** | § 13, § 25 |

## 21. Full regression results

| Check | Result |
|---|---|
| `flutter pub get`, `dart format --set-exit-if-changed .`, `flutter analyze` | clean; 0 changed; **No issues found** |
| `flutter test` (full suite) | **3,175 passed, 0 failed** after F1–F2 (3,152 before them; baseline 2,934) |
| New / extended Phase 13D tests | `phase13d_settings_test` 71 (48 + 23 for F1 / F2), `phase13d_layout_test` 136, `android_system_settings_test` 6, `settings_rows_focus_test` 10, `settings_rows_semantics_test` 5, `contextual_help_test` +1 (28), `app_routes_test` +6 (31); CI step "Phase 13D tests" added |
| JVM `:app:testDebugUnitTest` | **93 passed** (87 + 6), 0 failures (re-run after F1–F2; no native change) |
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
   session: resolved by F1.** Android still doesn't say whether it
   will show its prompt, so NextRep can't; the wording now says
   "may ask" and offers system settings beside it, so it is accurate
   whether or not a prompt appears (emulator API 34, § 26.3). After one
   refusal in the current session the wording leads with settings,
   although Android would ask once more; that wording doesn't deny a
   prompt either.
2. **Older Android:** emulator API 24, 26 and 34 run (F3) besides 36;
   API 25, 27–33 and 35 and every physical device **NOT RUN**, carried
   to Phase 13H. Version selection is JVM-tested for 24–36.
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
| D-G7 | Reminder permission rationale (§ 6), with the F1 conditional wording (§ 13) | approve |
| D-G8 | Data & Backup and About safety wording (§ 15) | approve |
| D-G9 | Settings accessibility closure (§ 5, § 17) | approve; physical TalkBack stays open |
| D-G10 | J6 Restricted-state detection | keep deferred until reliable evidence that the Restricted state is meaningful |
| D-G11 | J7 "Last checked" timestamp | keep deferred unless the owner values it enough to approve a new native private-file write path |
| D-G12 | Settings motion and overall polish (§ 16) | approve |
| D-G13 | Proceed to Phase 13E2 | owner's call after merging |

## 26. Final independent review corrections (F1–F3)

The final independent review of PR #38 (head `09bc8a8`, CI 47985167845,
both jobs passed) accepted the hub, navigation, J1–J5, contextual help,
the security architecture, the copy classifications and the redesign in
principle, and raised three findings. Only those were changed: no
redesign, no new route, permission, component, dependency, native code,
tracking rule, database or backup change, no version change. Commits
`860bffb` (F1) and `d78324a` (F2) on the same branch and worktree.

### 26.1 F1: accurate notification permission wording

**Finding.** The rationale promised that Android or iOS "will ask".
The platform check establishes only that a runtime prompt exists (API
33+, iOS); Android doesn't show it again after repeated refusals, a
permanent denial from an earlier app session is invisible to NextRep,
and the in-memory refusal flag doesn't survive a restart.

**Resolution** ([`notification_rationale.dart`](../lib/features/reminders/notification_rationale.dart)):

- Android: "NextRep needs notification permission to show this
  reminder. Android may ask you to allow it. You can also enable
  notifications in system settings." iOS: "…iOS may ask you to allow
  it. You can also enable notifications in the Settings app." (§ 13
  inventory.)
- **Open notification settings** is offered beside the conditional
  wording as well, wherever the native action is supported (not on iOS,
  which can't open the page; on Focus Guard once, in step 4).
- A failed or unknown capability check reads as "may ask" (the wording
  promises nothing either way) instead of failing the Reminders screen
  (`ReminderSettingsController._promptAvailable`; the Android bridge and
  Focus Guard already fell back that way).
- Unchanged: the rationale shows before any request; only the user's
  switch tap requests; reminder enablement, Focus Guard prerequisites,
  denial handling (switch stays off, snack, settings wording for the
  rest of the session), refresh on resume; nothing requested or enabled
  automatically; no new persistent record.

**Tests** (`phase13d_settings_test`, group "D7 / F1", plus two in
"J1–J5"); every one also asserts that no text contains "will ask":

| # | Case | Test | Result |
|---|---|---|---|
| 1 | First-time request | `1. first request (Android 13+)…`: conditional wording and the button beside both reminders, 0 requests; the tap asks once, granted → on, rationale gone | PASS |
| 2 | Denied | `2. denied…`: 1 request, switch off, snack, settings wording; J3 opens, nothing stored; allowed there → resume refresh, still off | PASS |
| 3 | Repeated refusal | `3. repeated refusal…`: three taps, three requests (each the user's), wording stays settings-first | PASS |
| 4 | Permanent denial from an earlier session | `4. permanently denied in an earlier session…`: platform says "prompt possible", request returns "no" at once; the first wording already names settings with the button; switch stays off | PASS |
| 5 | Fresh session after denial | `5. a fresh app session after a denial…`: relaunch over the same data → conditional wording + button again, 0 requests | PASS |
| 6 | Android below 33 | `6. Android 7–12…`: settings wording + button from the start; a tap stays off | PASS |
| 7 | Granted | `7. allowed: no rationale at all` | PASS |
| 8 | Settings action unavailable | `8a.` page can't open → manual-path snack; `8b.` action unsupported → no button, wording still names settings | PASS |
| 9 | Hydration Coach | `9. Hydration Coach…`: same rationale and button, refusal keeps it off, E54 once on | PASS |
| 10 | Focus Guard | `F1 case 10…`: conditional wording under the switch, one button (step 4), refusal → on without nudges as before | PASS |
| 11 | iOS | `11. iOS…` (`TargetPlatformVariant.only(iOS)`): iOS wording, no button, refusal handled as on Android | PASS |
| 12 | Capability check fails | `12. a failed prompt check…` (Reminders) and `F1 case 12…` (Focus Guard): conditional wording, screen intact | PASS |

### 26.2 F2: active-hours dismissal during an in-flight save

**Finding.** The in-flight test covered system Back only.

**Root cause, confirmed.** `PopScope(canPop: !_saving)` holds every
route that asks the navigator (`maybePop`): system Back, Esc
(`DismissIntent` → `_DismissModalAction`) and a tap outside
(`ModalBarrier`). Flutter 3.47.5's modal bottom sheet closes on a drag
or fling through `onClosing` → `Navigator.pop`, and its stock drag
handle's "Dismiss" semantics action calls the same `onClosing`; neither
consults `PopScope`. Run against the original sheet, the new tests
failed for a drag and a fling on the content (the sheet closed
mid-save, the caller saw a Cancel); the stock-handle paths share that
`onClosing` (source), and their tests couldn't address the stock handle.

**Fix** ([`active_hours_sheet.dart`](../lib/features/reminders/active_hours_sheet.dart)):
the sheet is opened with `showDragHandle: false` and draws the same
Material 3 handle itself (32 × 4 pill, 48 dp box, theme colour,
"Dismiss" label) whose action asks the route (`maybePop`); while saving
(only then), a `GestureDetector` over the whole sheet takes vertical
drags, so the sheet's drag-to-dismiss never starts. No persistence,
validation or scheduler change.

**Dismissal-path results** (sheet harness, the save held open by a
`Completer`; each path its own test, then all of them in one test that
ends in a failure and a retry):

| Path | Before Save | While saving | Outcome after the held save |
|---|---|---|---|
| Duplicate Save | — | ignored (disabled; still 1 save) | success → closes with the window |
| Cancel | closes, stores nothing | ignored (disabled) | success → closes with the window |
| System Back | closes, stores nothing | held | success → closes with the window |
| Escape | closes, stores nothing | held | success → closes with the window |
| Tap outside | closes, stores nothing | held | success → closes with the window |
| Drag down on the content | closes, stores nothing | **held (was: closed)**, sheet doesn't move | success → closes with the window |
| Fling down | (as drag) | **held (was: closed)** | success → closes with the window |
| Drag down on the handle | closes, stores nothing | **held** | success → closes with the window |
| Handle's "Dismiss" action | closes, stores nothing | **held** | success → closes with the window |

- Exactly one save per Save tap, always the whole window (never Start
  or End alone); no Cancel result after a successful write.
- A failed write keeps the sheet, the draft (9:00 AM) and the error;
  Save is enabled; a retry is a second separate save that closes on
  success; after the failure (nothing in flight) a drag dismisses
  normally, storing nothing more.
- In the app (Hydration Coach, real controller and Drift): with the
  reminder reconciliation held open, every path above leaves the sheet
  and the screen in place; the stored window is the whole new one; one
  reconciliation; the row then shows "9:00 AM – 8:00 PM" with no snack.
  With scheduling failing, the window is stored, the sheet closes and
  the snack says "Saved. Reminders couldn't be scheduled just now;
  NextRep will try again the next time it opens."
- Emulator (API 34, R8): the redrawn handle looks as before and reads
  "Dismiss" (`api34/15`); dragging it before Save dismisses (`16`). The
  in-flight window is too short to hold by hand on a device; it is
  qualified by the widget tests above.

### 26.3 F3: older Android native settings qualification

Disposable AVDs from the installed Google APIs arm64 images
(`NextRep13DF3_API24`, `_API26`, `_API34`, deleted afterwards), one R8
release APK built from this branch's code under a temporary, uncommitted
`.qualification` suffix (debug key; SHA-256
`4794c7b18bbf3967a7f9bd8f5a5f9d85235aa34750ac23357a4440af80a2b289`), synthetic data
(a fresh Rolling Arc from onboarding). The only NextRep package on each
AVD was the `.qualification` build. No physical device. Evidence:
`~/nextrep-qualification/13d-f3/api24/`, `api26/`, `api34/` (outside
the repository).

| Check | API 24 (7.0) | API 26 (8.0) | API 34 (14) | API 36 |
|---|---|---|---|---|
| Wording before any request | settings wording + J3 (no prompt mentioned) after notifications were blocked (`04`) | the same (`02`) | **"Android may ask you…" + J3** (`01`) | existing (§ 6, before F1) |
| Turning a reminder on | **no dialog**, focus stayed in NextRep, switch off, snack (`05`) | **no dialog**, the same (`03`) | real `GrantPermissionsActivity` (`02`); Don't allow → settings wording (`03`); second prompt (`04`), Don't allow → `USER_FIXED`; third tap: no dialog, snack (`05`) | existing |
| Fresh session after permanent denial | — | — | force-stop + relaunch: **"may ask" + J3** (`06`); tap: no dialog, settings wording (`07`) | existing `32`–`33` (old wording) |
| J3 destination | `InstalledAppDetails`, `APPLICATION_DETAILS_SETTINGS package:…qualification` (app-details fallback; "Notifications: Blocked") (`06`) | `AppNotificationSettingsActivity`, `APP_NOTIFICATION_SETTINGS` + extra, NextRep's page (`04`) | `AppNotificationSettingsActivity`, NextRep's page (`08`) | existing `08`, `22` |
| Opening grants nothing | Back unchanged: still blocked, rationale kept (`07`) | the same (`05`) | the same; `POST_NOTIFICATIONS: granted=false` (`09`) | existing |
| Return and refresh | unblocked there → back: rationale gone, switches still off (`08`, `09`) | turned on there → back: gone, still off (`06`, `07`) | allowed there (`granted=true`) → back, same process: gone, still off (`11`, `12`) | existing |
| J4 destination | `InstalledAppDetails` for the package (`10`) | the same (`08`) | `APPLICATION_DETAILS_SETTINGS` started by NextRep's uid, shown as `SpaActivity` app info for NextRep (`13`) | existing `18` |
| Settings can't open (Settings app disabled on the AVD, re-enabled afterwards) | J4 (`11`) and J3 (`12`): no crash, the manual-path snacks | J4 (`09`): the same | J3 (`10`): the same | — |
| Hydration Coach / Focus Guard | — | — | conditional rationale + J3 (`14`); Focus Guard: rationale under the switch, J3 once in step 4 (`17`), real prompt (`18`), Don't allow → on without nudges (`19`) | existing |
| Crashes | none (`FATAL` absent from logcat) | none | none | — |

Not run: API 25, 27–30, 32, 33 and 35 (no images installed) and API 31
(installed, not run: API 24 and 26 already cover the range without a
runtime prompt), OEM settings
variants and any physical device: carried to Phase 13H with the
OxygenOS item. Notifications were blocked on API 24 with the
`POST_NOTIFICATION` app-op (what Android 7's "Block all" switch sets)
and on API 26 through Android's own page; the app-details fallback on
API 26+ (notification page missing) remains JVM-tested only.

### 26.4 Status after the corrections

- **D1–D12:** § 20 (D6 and D7 now PASS without limitation; D12
  PENDING OWNER).
- **J1–J15:** unchanged by F1–F3: J1–J5 IMPLEMENTED; J6, J7 conditional
  and NOT IMPLEMENTED; J8–J10 deferred; J11–J14 prohibited and absent
  (7 permissions, 19 components); J15 unchanged (93 JVM tests).
- **Tests:** `flutter test` **3,175 passed, 0 failed** (3,152 + 23:
  D7 / F1 6 → 12, Focus Guard +2, D6 13 → 28); `phase13d_layout_test`
  136 passed (the reminders scene now reads "Android may ask you");
  JVM **93 passed**; `dart format` 0 changed; `flutter analyze` no
  issues; debug and release APKs built (debug key, no
  `key.properties`); release permission / component audit replayed
  locally: pass, **7 permissions, 19 components**; `flutter build ios
  --simulator --debug` and the five live iOS smokes (`phase11e_ios`,
  `phase7_release`, `day_one`, `phase2`, `phase11d_about`) re-run on
  iPhone 17 Pro (iOS 27) after the copy change: **all PASS**.

### 26.5 Remaining release obligations

1. **Owner:** D12 copy sign-off (now including the F1 notification
   copy, § 13) and every Gate 13D decision (§ 25); merge.
2. **Phase 13H:** physical TalkBack U-1 / U-2; on-device Esc and
   keyboard focus rings; physical-device and remaining Android versions
   (API 25, 27–33, 35, OxygenOS) for the J3 / J4 pages and the
   notification prompt; the landscape Journey viewport; the stale
   `phase3`–`phase6` iOS smokes.
3. **Release phase (13I and Gate P):** version, signing, the signed
   upgrade rehearsal and publication. None of this is authorized now.
4. Phase 13E2 is **not authorized**; J6 / J7 stay with D-G10 / D-G11.

## 27. Gate 13D outcome (merge record)

Recorded in Phase 13E2 (branch `phase/13e2-v1.4-arc-progress-widget`),
from the owner's Phase 13E2 authorization and from GitHub. Nothing in
Phase 13D's scope was changed for this record.

| Item | Record |
|---|---|
| PR | #38, "Phase 13D: Settings, Contextual Help and Focus Guard Experience", **merged** 8 December 2026 06:31:18 UTC |
| Reviewed final head | `5d4e54d0150f749c02e78659848ff7969b99aabb` |
| Merge commit (`main`) | `aaf2d7d3c4c791f7341a85fc23853059ae730b3a` (squash) |
| Final PR-head CI | [47996186646](https://github.com/arunachaleswaranms/NextRep/actions/runs/47996186646): "Format, analyze and test" and "Android builds and permission audit" both success, on `5d4e54d` |
| Post-merge CI | [48002916524](https://github.com/arunachaleswaranms/NextRep/actions/runs/48002916524) (push, `aaf2d7d`): both jobs success |
| Independent technical review | final approval after the F1–F3 corrections of § 26 |
| Owner | merged PR #38, accepted Phase 13D as a whole and authorized **Phase 13E2** (the read-only Arc Progress widget) only. The individual D-G1–D-G13 and D12 decisions were not stated one by one and are not recorded as such |

**Still conditional and not implemented:** J6 (Restricted battery-state
detection) and J7 (a "Last checked" timestamp).

**Carried forward** (not part of Phase 13E2):

- physical TalkBack and physical keyboard qualification;
- the remaining Android permission-flow coverage (API 25, 27–33, 35,
  OxygenOS);
- OEM-specific background behaviour;
- the landscape Journey viewport;
- the deferred `phase3`–`phase6` iOS integration smokes;
- the existing motion performance obligations (physical devices).
