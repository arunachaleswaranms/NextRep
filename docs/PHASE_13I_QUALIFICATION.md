# Phase 13I: Open Water, reminder correction and pre-signing qualification

**Status: §§ 1 to 12 are accepted by the owner (31 December 2026);
§§ 13 to 16, checkpoints 13I-C and 13I-D, on 1 January 2027.
[§ 17](#17-checkpoint-13i-e-planning-only-1-january-2027) is planning only,
since accepted. [§ 18](#18-session-a-on-the-phone-2-january-2027), the first
phone session, waits for review.** §§ 1 to 9 are the checkpoint as reviewed, on build `de96759`;
[§ 11](#11-corrections-after-the-review-b-f1-to-b-f4) is the accepted
correction cycle, on build `1ac79e9`; [§ 12](#12-before-signing-a11y-1) is
A11Y-1. All of those ran on version `1.3.0+4`, without a signing key. The
signed candidate has its own record:
[PHASE_13I_CANDIDATE.md](PHASE_13I_CANDIDATE.md). No tag or release was
touched. PR #44 stays a draft.

| Record | Where |
|---|---|
| Owner decisions | [PHASE_13I_OWNER_DECISIONS.md § 0](PHASE_13I_OWNER_DECISIONS.md#0-owner-decisions-28-december-2026) |
| Every changed production file, and test counts reconciled by name | [PHASE_13I_CHANGES.md](PHASE_13I_CHANGES.md) |
| Phone plan and the clause conflict (F3) | [PHASE_13I_PLANS.md § 2.1, § 3](PHASE_13I_PLANS.md) |
| Current release matrix, 290 rows | [PHASE_13I_RELEASE_MATRIX.md](PHASE_13I_RELEASE_MATRIX.md) |
| Raw evidence | `~/nextrep-qualification/13i/checkpoint-13i-b/`, `index.html`; corrections in `corrections-b-f1-f4/` |

## 1. Verdicts

| Area | Verdict |
|---|---|
| Open Water: navigation, no write, other apps | **PASS** on Android 7.0, 8.0, 12, 14 and 16; a shorter pass on 7.1 |
| Interactive logging absent from the built app | **PASS** |
| Components, exported, permissions | **PASS**: 21 / 4 / 7 |
| Arc Progress regression | **PASS**: same views and states; its renderer changed only where it called the removed path |
| RO1–RO9, T7 on emulators | **PASS**; the OxygenOS halves of RO1, RO5, RO8 and RO9 are **NOT RUN** |
| R-W6 | **corrected, with documented limits**: it is not atomic (§ 4) |
| H5 | **OWNER ACCEPTED DOCUMENTED LIMITATION** |
| R-W11 | **accepted Android limitation** |
| Phone, signed build | **NOT RUN** |

## 2. Open Water

**What it does.** The button opens NextRep on Today with the Water card in
view. The rest of the widget opens NextRep as its icon does. Nothing is
logged. The button shows only beside today's count, and is withheld, never
squeezed, where 48 × 48 dp doesn't fit.

**How.** One immutable activity PendingIntent for every instance:
`MainActivity`, action `com.nextrep.nextrep.action.OPEN_WATER`, no URI and
no extras. `MainActivity` reads only the action and the flags, notes one
request, and **replaces the intent with a plain launch before Flutter sees
it**. Dart takes the request once and follows the route check a tapped
reminder uses, so an Arc that can't show Today opens Home.

**Results on the minified build** (Android 7.0, 8.0, 12, 14, 16):

| Case | Result |
|---|---|
| Cold start, warm start, process death, rotation, relaunch from Recents, repeated taps | PASS: the Water card is fully in view once per tap; Recents and rotation don't repeat it |
| From another tab, a full-screen page, an open sheet | PASS |
| Goal reached; Water off, paused, ended, no Arc | PASS: button with today's count only; otherwise the widget opens NextRep |
| After Force stop | PASS: nothing is written. Android 7.0, 8.0, 12 and 14: the first tap opens NextRep at Water. **Android 16 hides the widget's content**: the first tap brings it back, the next one opens NextRep. Phones may differ, so the wording claims less |
| Another app sending the action with false extras, a huge extra, a nested intent or a URI | **PASS after a fix.** At first a `route` extra or a URI opened "That page isn't available" instead of Today; nothing was written. The intent is now replaced before Flutter reads it |
| Another app aiming at the old receiver or its action | PASS: nothing exists to receive it |

**Matched control.** The same database, clock and NextRep state, opened
once by the launcher icon and once by Open Water: cold and warm on the
same day, cold on the next day, and cold after the Arc ended. The database
diffs and the scheduled reminders were identical in all four. The
comparison is shown to work by a write added on purpose, which it reports,
and by the last case, where both launches complete the Arc.

**Already there before 13I, reported separately:**

- Another app can start NextRep's exported activity with a `route` extra
  or a URI of its own, without the Open Water action. NextRep then opens
  the page named, or "That page isn't available". It writes nothing. This
  is Flutter's default deep-link handling.
- A half-filled habit or setup form is discarded when Open Water goes to
  Today, exactly as when a reminder is tapped. An open sheet over Today
  stays, with its draft. **Corrected for Open Water after the review**
  (§ 11.1); a tapped reminder still does it.

## 3. The interactive widget is gone

Checked in the built APK, against the 13H interactive APK as a positive
control, by `scan.py`:

| Check | 13H build | This build |
|---|---|---|
| Components | 22 | 21: only `WidgetActionReceiver` is gone, none added |
| Receiver, "+1" action, command bridge, headless start, "+1 glass", "Log one glass", failure texts (17 names) | present | absent |
| `loggedNotRefreshed` | not found either, so it proves nothing and isn't counted | absent |
| `renderToken`, `command.json` | present | still present: read, never written, for data left by a development build |
| `SecureRandom`, `Logging` | present | present in the Dart runtime and in database logging names, unrelated |

`renderToken` is null in every snapshot written. CI repeats the search on
every build and fails on the 13H APK.

`habit_tracking_service.dart`, `progress_repository.dart`,
`drift_progress_repository.dart` and their guards are untouched (F2). The
only thing kept from the widget is a reader: a marker left by a
development build is still honoured, then removed by NextRep's next
publish. Updating from the 13H interactive build with yesterday's,
today's, tomorrow's and an unreadable marker showed "Open NextRep to check
today's Water", never a wrong count, and an old "+1" sent afterwards did
nothing.

## 4. R-W6: reminders survive an interruption

**Before.** The first re-plan in a process cancelled every reminder, then
scheduled the new ones. A process killed in between left none until
NextRep was opened again.

**Now.** New and changed reminders are scheduled first, each replacing
what its id held. Only then are ids that left the plan cancelled, one by
one. **It isn't atomic.** An interrupted change of plan leaves a mix of
the two plans until NextRep next starts.

| Axis | Result |
|---|---|
| A. Durable data | unaffected: a re-plan writes no user data |
| B. Actual alarms | never zero while both plans have reminders, at any of 11 kill points, or at any single call in the unit tests |
| C. The plan's meaning | exact when the plan is unchanged; **mixed when it changed** (below) |
| D. Repeats | possible when the day moved: yesterday's plan and today's can both hold the same reminder |
| E. Obsolete reminders | possible until the cancelling finishes, including after an Arc ends or is deleted |
| F. Next launch or resume | exact in every run |
| G. Reboot before that | re-arms the plugin's stored list, which can lag behind the alarms (below) |

**Worst case, with NextRep killed at each single call (unit level):**

| Change | Repeated | Missing | Obsolete |
|---|---|---|---|
| nothing changed | 0 | 0 | 0 |
| next day | 5 | 7 | 7 |
| a week later | 7 | 49 | 49 |
| last days of the Arc | 14 | 0 | 14 |
| clock back a day | 0 | 7 | 7 |
| reminder time changed | 0 | 14 | 14 |
| active hours changed | 0 | 35 | 35 |
| time zone changed | 0 | 61 | 63 |
| a category turned off | 0 | 0 | 14 or 35 |
| water goal reached | 0 | 0 | 5 |
| Water turned off | 0 | 0 | 30 |
| paused | 0 | 0 | 56 |
| Arc ended, deleted, or reminders off | 0 | 0 | 63, until one cancel-all |

**On emulators** (Android 7.0, 8.0, 12, 14, 16; a build with kill points,
never on this branch): 128 valid runs over 11 kill points and 13 kinds
of change, each compared entry by entry with a plan made from nothing. No
run left zero alarms while both plans had reminders, showed a reminder of
neither plan, or failed to be exact on the next launch.

| Killed | Alarms compared with the new plan |
|---|---|
| anywhere, plan unchanged | identical |
| half-way through scheduling, next day | 5 missing, 4 or 5 repeated or old |
| after the first reminder, reminder time changed | 13 missing, 13 old |
| half-way, active hours changed | 31 missing, 31 old |
| half-way, zone changed | 28 missing, 35 old |
| after scheduling, before cancelling | none missing; only obsolete ones extra |
| after the Arc ended, before the cancel-all | 63 obsolete; none after it |

**Delivery, seen on Android 7.0, 12 and 16:** NextRep killed on the next
day before the obsolete step, never opened, clock moved to that evening:
the daily, the reflection and all five water reminders were shown. On 7.0
and 12 they took 40 to 91 seconds after the clock moved; an uninterrupted
plan took 91 and 111. Two earlier runs looked after only 20 seconds and
saw none and three of the seven; they are kept in the records.

**Reboot before the next launch (7.0, 8.0, 12, 14, 16):** reminders came
back; after an unchanged plan they were exact, after Hydration Coach was
turned off the 35 old ones came back too, until NextRep was opened.

**Mutations:** ten deliberate faults in the scheduler, all caught.

**A limit found here, there before 13I.** The Android reminder plugin saves
its own list a moment after it sets each alarm. A kill in that moment
leaves the list behind the alarms, and a reboot before the next launch
re-arms from the list. A cancelled reminder can then come back, or a new
one be missed, until NextRep is opened.

**iOS.** The ids are a fixed set of 63, so the old and new plans together
never pass iOS's limit of 64. A real-plugin test on the simulator passed
20 of 20: a control shows iOS dropping reminders beyond 64, and NextRep
never went above 63 or lost one, interrupted at eight points. iOS removes a
delivered notification when its id is cancelled; the plugin offers no
other call.

**No fault hook is in the app.** A search of the final APK for the
kill-point names finds none; the same search finds them in the fault
build.

## 5. Decisions carried in this build

| Item | Status | What was done |
|---|---|---|
| **H5**, time-zone change | **OWNER ACCEPTED DOCUMENTED LIMITATION**, not fixed | release note: "After you change time zones, open NextRep once so your reminders move to the new local time." Checked again after the R-W6 change on Android 7.0, 8.0, 12, 14 and 16: a zone change with NextRep in front, in the background or closed leaves the old hour; opening it moves every reminder to the new local time. |
| **R-W11**, force stop | **accepted Android limitation**; the logging half doesn't apply | the wording says what may happen, not what always happens (F4). No bypass was added |
| Minimum Day | Option B | "Having a rough day?" / "A Minimum Day still counts as a full day." No behaviour changed |
| Restore | warning kept | "Backups made by v1.4.0 can't be restored into v1.3.0. Keep a backup made before updating if you might go back." |
| RC-47 | OWNER CONFIRMED: two secure backups of the permanent signing key | recorded only |

### F1 to F4

| | Finding | Response | Evidence | Limits and status |
|---|---|---|---|---|
| **F1** | schedule-first alone doesn't make an interrupted change of plan correct | seven axes judged separately; every reminder compared by id, time and text, not by count; changed plans, delivery, reboot and iOS capacity added | § 4; `reminder_schedule_first_test.dart`; 10 of 10 mutations caught | the mix of two plans remains and is documented. **Addressed**, for verification |
| **F2** | removing the interactive path must not disturb shared tracking code | the three services and their tests untouched | `git diff cf379c3` on them is empty | **Addressed** |
| **F3** | two clauses disagree about the phone checks | reconciled clause by clause; no wording changed | [PHASE_13I_PLANS.md § 3](PHASE_13I_PLANS.md#3-which-clause-governs-the-phone-checks-f3) | **Settled**, 30 December 2026: the reading is approved; no phone check is passed or waived by it |
| **F4** | the force-stop wording claimed too much | "Force-stopping NextRep may interrupt reminders and widget updates. Open NextRep again to restore normal operation." in README, release notes and spec § 6.8 | § 6, `force_stopped` | **Addressed** |

## 6. Widgets on emulators

| Criterion | How it was checked, on 7.0, 8.0, 12, 14 and 16 | Result |
|---|---|---|
| **RO1** placement, instances, reboot | both widgets dragged from the launcher's own picker, resized 2×1, 2×2, 4×2, 4×1 and back at 1×, 1.3× and 2× text, tapped cold and warm; three instances, one removed, reboot without opening NextRep | PASS |
| **RO2** renders only from the snapshot | source test; matched control | PASS |
| **RO3** honest staleness | every state for both widgets; missing, corrupt and nine-day-old snapshots; zone and clock changes with NextRep closed (ten steps, also on 7.1); leftover markers | PASS |
| **RO4** snapshot deleted before a restart, restore, deletion | Restart on the device; the rest by Dart tests, unchanged | PASS |
| **RO5** home screen only | from the APK's own metadata and Android's widget list | PASS; OxygenOS **NOT RUN** |
| **RO6** not in a device backup | a local Android backup lists no widget file | PASS |
| **RO7** no network | app traffic 0 bytes across opens, taps and renders | PASS |
| **RO8** no wake-ups | closed for 150 s: nothing starts NextRep; one non-waking alarm. Midnight on Android 16, the clock running through it with NextRep closed: both widgets showed the new day within 53 s | PASS |
| **RO9** accessibility | contrast at least 8.15 : 1 on every text; TalkBack on Android 16 focuses the widget and the button separately; button at least 48 × 48 dp or withheld | PASS; phone TalkBack **NOT RUN** |
| **T7** taps only navigate | matched control, other apps, no exported component beyond the four | PASS |

**Found and fixed here:**

1. **Water, smallest cell at 2× text:** the date wrapped out of sight, so
   "29 Dec" read "29". There since 13E3; a test only checked that a date
   existed. The widget now tightens to 12 sp, then drops extra words, then
   shows the drop instead of "Water", then one row. The count and the whole
   date always stay.
2. **Water's preview in Android 12's picker** was cut to "3 /" and "Open".
   Redrawn to fit.

**Seen here, corrected after the review (§ 11.4):** Arc Progress's preview in
the same picker cut its third line. The widget itself doesn't. It was there
before 13I.

The display size "Larger" and landscape were checked in a test host, since
the emulator launchers stay in portrait.

## 7. Security, privacy and performance

- **Components:** 21, by name; 4 exported (`MainActivity`,
  `SystemJobService`, `DiagnosticsReceiver`, `ProfileInstallReceiver`),
  all there in 13H.
- **Permissions:** the same 7. `MainActivity`'s only intent filter is the
  launcher's.
- **PendingIntents:** both widget targets are immutable activities; a host
  can't change them.
- **Audit tests:** a returned receiver, an unexpected name, a new filter
  and the 13H build itself each fail the audit.
- The production signing workflow wasn't run.

**Timings** (one Android 12 emulator on a busy Mac; for comparison only):

| | Median | Worst |
|---|---|---|
| Cold start, launcher icon / Open Water | 686 / 654 ms | 970 / 884 ms |
| Warm start, launcher icon / Open Water | 358 / 333 ms | 549 / 568 ms |
| Water card settled after a warm Open Water, at most | 1,016 ms | 1,223 ms |
| Widget drawn after a resize | 25 ms | 32 ms |
| First re-plan in a process, 28 reminders | 482 ms | 525 ms |
| Re-plan after one glass | 6 ms | 46 ms |

**Alarm work:** the first re-plan in a process now schedules the same
reminders as before and cancels only obsolete ones, instead of cancelling
everything first. Opening through Open Water schedules nothing more than
opening by the icon: 0 and 0.

## 8. Test runs

| Check, on the final code | Result |
|---|---|
| `dart format`, `flutter analyze`, `git diff --check` | clean |
| Flutter | **4,007 passed**, 0 failed, 0 skipped |
| JVM | **257 passed**, 0 failed |
| Debug and minified release builds | OK |
| H3 on devices, Android 7.0 and 7.1 (`phase13h_time_zone_test.dart`) | 6 of 6 on each |
| iOS simulator and release (unsigned) builds, nine smokes, 64-reminder test | all pass; run on 29 December; no app code outside Android changed after them |
| Mutations | 10 of 10 reminder, 6 of 6 Open Water caught |
| Every F2 file | no difference from `main` |
| CI | in the pull request, on the final commit |

Final build `de96759` (minified, debug-signed, SHA-256
`c3e8b305…1120`). Android 12 and 16 ran the navigation and widget cases on
`c7a4a6b`; the two APKs differ in one file, the picker preview, and
everything touching it was repeated on `de96759`.

Runs that failed or were invalid because of a harness error are kept and
listed with the reason (`INVALID_RUNS.md`, `invalid-host-views/WHY.md`).

## 9. What isn't proven

- **No phone was used.** Every check of P-01 to P-16 is NOT RUN for this
  build. The physical privacy of Open Water (lock screen and hub) is NOT
  RUN, whatever 13H found for the earlier widget.
- Emulators run stock Android. OxygenOS may treat background work and
  force stop differently.
- Signed-candidate rows (RC-27 to RC-31) stay pending.

## 10. Still open

| # | Item | Needs |
|---|---|---|
| 1 | Phone checks | a run, or an individual acceptance where the spec allows one ([PHASE_13I_PLANS.md § 3.1](PHASE_13I_PLANS.md#31-the-read-only-widget-checks-one-by-one)) |
| 2 | The signed upgrade on a phone | an owner decision ([PHASE_13I_PLANS.md § 4](PHASE_13I_PLANS.md#4-the-signed-upgrade-what-is-owed-and-on-whose-phone-p-16)) |
| 3 | Every other release blocker | listed in [PHASE_13I_RELEASE_MATRIX.md § 2](PHASE_13I_RELEASE_MATRIX.md#2-what-blocks-the-release) |
| 4 | Version, signing, signed upgrade, tag, publication | separate authorization |
| 5 | A Flutter version that fixes A11Y-1 itself | a later release ([A11Y-1](PHASE_13I_RISKS.md#a11y-1-a-flutter-accessibility-error-behind-the-keyboard-found-30-december-2026)) |

## 11. Corrections after the review (B-F1 to B-F4)

Everything in this section was run on the final source and the build below,
unless a line says otherwise. Earlier green results weren't reused.

| | |
|---|---|
| Final build | `1ac79e9`, minified, debug-signed, SHA-256 `702b95b0…9ef5`. Later commits change tests, CI and documents only |
| Against the reviewed build | same manifest, the same 11,920 dex classes and members, no file added or removed. Changed: Dart code, the preview resources, and what the build derives from them |

| Finding | Correction | State, for verification |
|---|---|---|
| **B-F1** unsaved input lost to Open Water | it stays; Open Water is dropped | corrected for Open Water. A tapped reminder or Focus Guard nudge still leaves an unsaved edit, as in v1.3.0 |
| **B-F2** no current record of what is proven | [PHASE_13I_RELEASE_MATRIX.md](PHASE_13I_RELEASE_MATRIX.md), generated and checked by scripts | corrected |
| **B-F3** reminder wording too mild | the wording; R-W6's limits accepted by the owner | corrected; the scheduler is unchanged |
| **B-F4** Arc Progress's preview cut off | the preview redrawn | corrected; the placed widget is unchanged |

### 11.1 B-F1: unsaved input

The rule, what counts as unsaved, and why requests are dropped rather than
kept: [PHASE_13I_OPEN_WATER.md § 10](PHASE_13I_OPEN_WATER.md#10-unsaved-input-b-f1).

**On emulators, with real taps on the widget on the emulator's own home
screen.** Each case has a control (leave and come back without a tap), then
three taps, then a comparison of every word and field on screen and of the
whole database.

| In the middle of | Reviewed build (Android 7.0, 16) | Final build (Android 7.0, 8.0, 12, 14, 16) |
|---|---|---|
| Editing a habit | **lost** | kept |
| Typing RESTART | **lost** | kept |
| A new activity opened over an edited habit, as another app can do | **lost** | kept |
| Writing in the Journal | sent to Today; the text stayed on its tab | kept, still on the Journal |
| Choosing a Weekly Focus | kept: its sheet lies over Today | kept |
| Creating a habit in setup ¹ | **lost** (run on Android 12) | kept |
| Turning the phone with an edit open | not run | kept, and nothing navigates afterwards |
| NextRep ended by Android | not run | the unsaved edit is gone, as always; the tap opens Water |
| After Save, and with an untouched sheet | not run | nothing jumps by itself after Save; the next tap opens Water |

Nothing was written to the database in any of them. On the reviewed build,
editing a habit was lost on Android 12 too. ¹ There is no Arc yet,
so the widget has no button. The request was sent the way another app could.

**In tests:** 35 for the editors, saves in flight, failures, repeated taps,
the race while Arcs are read, a restored or ended Arc and reduced motion; one
for the new activity; the 18 of § 2, of which two changed
([PHASE_13I_CHANGES.md § 4](PHASE_13I_CHANGES.md#4-corrections-after-the-review-b-f1-b-f4)).
Saves in flight are timed only here, not on emulators.

**Mutations:** 22 deliberate faults, all caught. One, restarting the UI for a
new activity, was first caught only on emulators; a test was added for it.

**Open Water itself, run again on the final build:**

| Case | Android |
|---|---|
| Cold, warm, from a tab, from a full page, repeated, rotated, Recents, process death | 7.0, 16 |
| Cold, warm, another app's false extras, the matched control, an old "+1" and old markers | 7.0, 8.0, 12, 14, 16 |
| Every widget state, layouts, instances, privacy and network, zone and clock changes, Restart, no wake-ups, other apps aiming at the widgets, contrast, Force stop | 7.0, 16 |
| Both widgets placed from the launcher's picker and resized | 7.0, 16 |
| A simulated phone transfer holds no widget file | 16 |

All passed, but the matched control failed once on Android 12 and once on 16
before it did. It opens the same data by the icon and by Open Water and
compares the database and the reminders. In both failures the databases were
identical and one side's reminder list was still empty: once after the icon,
once after Open Water. The check had read it before NextRep finished
scheduling. It now waits for the list to settle, and an empty list still
fails. Repeated on a quieter Mac: 3 of 3 on Android 12, 1 of 1 on 16.

**Speed.** Open Water on Android 12, reviewed against final build, 36 starts
each, builds alternating: median 658 and 653 ms cold, 299 and 299 ms warm. An
earlier, shorter run on a busy Mac had the final build slower (977 against
854 ms cold); it is kept in the evidence. Emulator times only.

### 11.2 B-F2: the release matrix

290 rows: the 260 of 13H, unchanged, and 30 new ones. The validator finds
nothing wrong and catches all 14 faults planted to test it.

| | Rows |
|---|---|
| Apply fully, in part, not | 212, 20, 58 |
| PASS on this source | 108 |
| FAIL | 0 |
| INCONCLUSIVE | 1, an optional iOS row (A11Y-1) |
| NOT RUN | 93 |
| Decided by the owner | 30 |
| Block the release | 47 |

**The 65 interactive rows, reconciled.** 13I-A had called all 65 not
applicable. That was too broad: 47 have no subject left, and 18 also cover
something that still ships, so that half still applies and was checked.

### 11.3 B-F3: reminders

The scheduler wasn't touched, and § 4 stands. The release notes no longer say
"a few" reminders, because one badly timed interruption can affect up to 63.
They now read: "If NextRep is interrupted while updating reminders, some
reminders may repeat, be missed or arrive at an outdated time until you open
NextRep again." The owner accepted what remains for v1.4.0
([record](PHASE_13I_RISKS.md#r-w6-acceptance-record-30-december-2026)). The
reminder checks on the signed candidate are still owed.

### 11.4 B-F4: the preview in the widget picker

Android 12's picker gives a 2×1 widget about 114 × 81 dp. The preview reused
the placed widget's look and lost its third line. It now has its own small
layout: the name, "Day 30 of 92", the bar and "4 of 6 habits".

| Checked in the system's own picker | Result |
|---|---|
| Android 12, 14 and 16, at 1×, 1.3× and 2× text | whole, both previews |
| Android 7.0 and 8.0 | their pickers show the app icon; NextRep supplies no picture, as before |
| Placed Arc Progress | layouts and code identical to the reviewed build; placed and resized again on 7.0 and 16 |

### 11.5 Tests and audits

| Check | Result |
|---|---|
| Format, analyze, `git diff --check` | clean |
| Flutter | 4,043 passed, 0 failed, 0 skipped: 36 more than the reviewed build, reconciled by name |
| JVM | 257 passed, 0 failed, 0 skipped |
| Debug and minified builds | both succeed; a clean minified build of `2c38ca1` is byte-identical to the final build |
| Components, exported, permissions | 21 / 4 / 7, by name |
| Interactive path in the final APK | absent; the 13H build, searched the same way, has it |
| Fault or test hooks in the final APK | none |
| iOS | simulator and unsigned release builds succeed; eight of nine smokes pass. `phase6` failed now and then, on the reviewed source too; explained and corrected in [§ 12](#12-before-signing-a11y-1) |
| CI | in the pull request, on the final commit |

**Not repeated on this build:** midnight and TalkBack on an Android 16
emulator, the reminder interruption runs, the iOS 64-reminder test, and the
time-zone tests on Android 7.0 and 7.1. Nothing they cover has changed since
§§ 4 to 8. **No phone and no signed build were used.**

Runs that were invalid are kept with their reason in the evidence folder.

## 12. Before signing: A11Y-1

What it was, since when, and what remains:
[PHASE_13I_RISKS.md](PHASE_13I_RISKS.md#a11y-1-a-flutter-accessibility-error-behind-the-keyboard-found-30-december-2026).
What changed: [PHASE_13I_CHANGES.md § 5](PHASE_13I_CHANGES.md#5-before-signing-a11y-1).

| | |
|---|---|
| Current build | `ec9544a`, minified, debug-signed, not a release candidate, SHA-256 `6166b8f3…adb5` |
| Against the accepted build | only the compiled Dart code differs. Same manifest, resources, other files, and the same 11,920 dex classes and members |
| Not used | a phone, a signed build, Flutter's own fix |

### 12.1 On emulators

Android 7.0 and 16. To see the error, some runs used the accepted and the
corrected source with one added line that logs it; those builds aren't in the
branch.

| What | Result |
|---|---|
| Keyboard over a hidden Journey, with the logging builds | Android 16 with TalkBack: 5 of 33 before, 0 of 101 after. Android 7: 6 of 134 before, 0 of 190 after |
| After the error, on the accepted source | NextRep keeps running; Journal, Today, History, Insights and Journey were all still readable |
| TalkBack 16.0.0, Android 16, by touch | all 67 items touched on History, Insights and Journey got TalkBack's focus and made it speak, also after the keyboard had been over a visited Journey. One item at the edge of the list had a smaller focus frame than its own area |
| Insights, both Android versions | cold, warm, repeated visits, Back, app in the background, process killed, 2× text, landscape and back, reduced motion: every figure readable. With one Arc on both; with two Arcs on Android 16 |
| Restore of a two-Arc backup, then Insights, both versions | both Arcs counted. With TalkBack on, the achievements card stays until it is tapped |
| Journey, accepted against current build, Android 16 | 12 views identical to the pixel: path, its start, calendar and landscape; the path and its start also at 1.3×, and all of them at 2× text |
| Open Water and unsaved input, current build, both versions | every case passes: 13 for opening, 7 for unsaved input |

Runs that prove nothing are kept and explained in the evidence folder, among
them four on Android 16 where the emulator's keyboard dropped all typed text,
with the accepted build as well, until the emulator was restarted.

### 12.2 On the iOS simulator

iPhone 17e simulator, iOS 27.0, one run after another. The simulator always
has accessibility on.

| What | Result |
|---|---|
| Builds | simulator and unsigned release: both end normally |
| `day_one`, `phase2`, `phase3`, `phase4`, `phase5`, `phase7_release`, `phase11d_about`, `phase11e_ios` | each passes, one run each |
| `phase6`, before the correction, with the test as it was | 5 of 25 runs failed with A11Y-1, one more on a missed tap |
| `phase6`, corrected source, with the wait for OK only (`ec9544a`) | **0 of 41 with A11Y-1**; 40 pass, 1 failed for a reason in the test |
| `phase6`, corrected source, final test (`b139cfa`) | **0 of 31 with A11Y-1; all 31 pass** |
| `phase6`, accepted source, with the wait for OK only: the control | 8 of 24 with A11Y-1; 13 pass, 3 failed for other reasons |
| `phase6`, accepted source, final test: the control | 2 of 10 with A11Y-1; 8 pass |

So `phase6` wasn't clean at the first try after the correction. The failures
that aren't A11Y-1, and what was done about them, are in
[PHASE_13I_RISKS.md](PHASE_13I_RISKS.md#the-phase-6-tests-own-failures-found-30-and-31-december-2026).
Only the test changed after `ec9544a`, so the other eight weren't run again.

### 12.3 Tests and audits

| | |
|---|---|
| Flutter | **4,056 pass**, 0 fail, 0 skipped, in 194 files (4,043 before; 13 added, none removed) |
| One run to know about | the first full run passed the same 4,056 tests, but the test runner ended with an error code and named no test. Not explained; the Mac was very busy. The repeat, in two halves, ended normally, and so did CI on `ec9544a` |
| JVM | 257 pass |
| Deliberate faults | 6, all caught |
| Audits | 21 components, 4 exported, 7 permissions, unchanged. No interactive water logging, no diagnostic hook, no signing file |
| Unchanged | dependencies, Flutter 3.47.5, schema 8, backup format 5, version `1.3.0+4` |

### 12.4 What isn't proven

- No phone was used, and no VoiceOver. TalkBack was used by touch
  exploration on an Android 16 emulator; its swipe order can't be driven
  there, and it doesn't exist on our Android 7 emulator, where another
  accessibility connection stood in for it.
- Repeats that never fail make a failure unlikely, not impossible.
- Rows that this change can't affect weren't run again. They keep the
  accepted build's result, and the matrix says so.

## 13. Checkpoint 13I-C, before the freeze

Version `1.4.0+5`. What changed:
[PHASE_13I_CHANGES.md § 6](PHASE_13I_CHANGES.md#6-checkpoint-13i-c-version-and-the-label-correction).

### 13.1 Journey at narrow widths, with the real font

Why: in some computer tests the start of the path is 16 pixels too short for
its text, with a stand-in font. This measured it with the phone's own font,
on emulators: Android 16 with a build that reports where each text is drawn,
Android 7 with the ordinary minified build.

| | |
|---|---|
| Widths | 320, 360, 392 (for 393) and 412 dp |
| Text | 1×, 1.3× and 2×; 2× with bold text and at a larger display size; reduced motion |
| Shapes | portrait; landscape side by side; 569 × 320 dp, too narrow for two columns |
| Checked each time | every text on the path inside its row; the start of the path in full and spoken once; day markers; Path / Calendar reachable; the scroll position kept after Calendar and after the keyboard |

| Result | |
|---|---|
| Start of the path | **fits everywhere.** At 2× its text takes 64 of 112 dp on Android 16. Android 7 was judged from the screenshots |
| Positive control, 3× on Android 16 | fails, as it must: 144 dp of text in 112 |
| "Calendar" on Android 7 at 2× | **broken mid-word** at 320 dp in portrait and landscape, and at 360 dp in landscape. The runs stopped here for the owner, who chose to correct it |
| The same layouts on the corrected build | one line in all of them |

The records and screenshots, invalid runs included, are in
`~/nextrep-qualification/13i/checkpoint-13i-c/02-journey-real-font/`.

### 13.2 Tests on the frozen source

All on `5069ed4`, before anything was signed.

| | |
|---|---|
| Flutter | 4,073 of 4,073, none skipped: 4,056 before 13I-C, 6 new for the label and 11 more, net, for the version |
| JVM | 257 of 257 |
| iOS simulator | the build and all 9 live smokes; the unsigned release build too |
| Format, analyzer, secret scan | clean |
| CI, run `52971664742` | both jobs passed; the logs were read: 4,073 tests, 21 components, 4 exported, 7 permissions |

An early partial run, 2,070 tests, ended with a failure code although every
test in it passed. Its log holds no error, and its repeat passed. **The
cause isn't known.** § 14.1 describes a fault with a similar look, but that
one leaves an error in the log, so it isn't claimed as the explanation.

## 14. Checkpoint 13I-C, the signed candidate

The file, how it was built and what is inside it:
[PHASE_13I_CANDIDATE.md](PHASE_13I_CANDIDATE.md).

### 14.1 The test that stopped build B

The first attempt at build B ended at the script's test gate: 4,072 passed
and 1 failed, `test/app/open_water_attach_test.dart` from 13I-B. No file was
built. Build A had passed all 4,073 on the same source.

- **It is the test, not the app.** The test starts the app's real runtime,
  which opens the database, which asks a phone plugin for a folder. A test
  has no such plugin. All the test's own checks pass, but the plugin's error
  sometimes arrives just after, and the runner then counts the test as
  failed. On a phone the plugin is there.
- **How often:** 15 of 200 copies run at once had the late error.
- **What was done:** build B was run again on the unchanged frozen source
  with every gate on, and passed all 4,073.

**Corrected on 1 January 2027**, in the test only, as the owner decided. The
app is unchanged.

- **Why the error came late:** the runtime opens its database by itself, and
  nothing in the test waited for that. The test now gives the database a
  folder of its own, waits until it is open, and closes it at the end. No
  error is hidden: if the database can't open, the test fails. All five
  things it checked, it still checks.
- **What it is worth:** 200 copies of the test per run, each in its own
  process.

| Run | Before the correction | After it |
|---|---|---|
| 7 at a time | 12 of 200 failed, all after passing | 0 of 200 |
| 20 at a time | 17 of 200 failed, all after passing | 0 of 200 |
| one after another | not run | 0 of 200 |

  600 clean runs don't prove that it can never fail; they show that this
  cause is gone.
- **It still catches the real faults.** Each was put into a throwaway copy of
  the app: the UI replaced although input is held, the request not taken, a
  later safe tap refused, an ordinary launch refused. All four were caught;
  the unchanged copy passed.
- **Full suite:** 4,073 of 4,073, none skipped. Splitting it into thirds
  inside the files made two older tests fail,
  `arc_restart_delete_test.dart` (it adds up what the tests before it did)
  and `phase11b_hydration_flow_test.dart` (one test relies on the 24-hour
  setting an earlier one leaves behind). Both pass when their file runs
  whole, as CI runs it. They were left as they are.

### 14.2 The signed candidate on emulators

The file `d6d42118…6ce972`, freshly installed on six Android versions, 31
December 2026 and 1 January 2027. Made-up data, one named emulator per
command, no phone.

| On all six | |
|---|---|
| Install and start | 1.4.0 (5), the same bytes as the file, the 7 permissions, none asked for at the start, no crash |
| The app | a new Arc, logging and Undo, Journey, Weekly Review, Weekly Focus, Insights, Settings, About; data kept after a restart |
| Widgets, on the real home screen | both placed from the picker; names; NextRep Water shows the count, never adds to it, and still opens NextRep once the goal is reached |
| The old "+1" | its receiver is gone; old requests and markers write no glass, XP or achievement |
| Open Water | leads to the Water card, from closed and from running; another app's extras are ignored |
| Unsaved input | kept in the habit editor, Weekly Focus and the Journal; nothing saved, dropped or opened later |
| Reminders | the first plan, a new time, off, goal reached and a restart: NextRep's list and Android's alarms agree each time; no exact alarms |
| Clock | Kolkata, Tokyo, Auckland and over midnight, in one running process |
| Sound | a completion starts NextRep's own player (Android's log, not what is heard) |
| Network | 0 bytes until **Check for updates** is tapped, then one exchange. Its answer is right on five versions; **on 7.0 it fails** ([why](PHASE_13I_RISKS.md#check-for-updates-fails-on-android-70-found-1-january-2027)) |

| Only on Android 7.0 and 16 | |
|---|---|
| Whole app | saved setup and order, Minimum Day, Perfect Day, pause, cancel and resume, restart, typed delete, backup and restore, Focus Guard |
| Widgets | sizes, several copies, 2× text, every state, contrast, time changes, wake-ups, what they may show |
| Open Water | from other screens, repeated, rotated, from Recents, after the process was ended |
| Journey at narrow widths | 7 layouts each: 320 and 360 dp at 2×, 569 × 320 dp, 392 and 412 dp. "Path" and "Calendar" on one line in all |
| A11Y-1 | the keyboard over a visited Journey, 42 times on Android 7.0 with accessibility connected and 43 on Android 16 with TalkBack: nothing went silent, and Insights was read in full. On Android 16, 46 of 46 touched items were spoken |

The signed file prints no diagnostics, so A11Y-1 would show there only as
missing speech. The error itself was counted on the builds before signing.
**Emulator TalkBack isn't phone TalkBack, and VoiceOver wasn't tried.** Sound
rules (off, silent, Do Not Disturb, preview) ran on Android 16 only; the
picker's previews on 12, 14 and 16, the versions that show them.

**Times, in milliseconds: middle value (worst).** Eight runs each. They are
emulator figures on a busy computer, they vary, and they say nothing about a
phone or its battery. There is no limit to compare them with.

| Android | Icon, closed | Icon, running | Open Water, closed | Open Water, running |
|---|---|---|---|---|
| 7.0 | 568 (1,283) | 33 (350) | 309 (605) | 29 (47) |
| 7.1 | 262 (333) | 33 (38) | 265 (314) | 59 (67) |
| 8.0 | 265 (344) | 68 (92) | 241 (303) | 60 (83) |
| 12 | 511 (613) | 74 (125) | 506 (873) | 83 (118) |
| 14 | 648 (816) | 65 (114) | 575 (715) | 54 (93) |
| 16 | 512 (591) | 56 (159) | 515 (649) | 55 (71) |

| After a tap on Today | Android 7.0 | Android 16 |
|---|---|---|
| The count on the card changes, 6 runs | 85 (110), seen every 27 | 165 (210), seen every 66 |
| Reaching the goal removes today's Water reminder from Android, 5 runs | 80 (110) | 140 (150) |

### 14.3 Repeats and corrections

213 cases, 246 runs: 220 passed, 12 failed and 14 were invalid. Every run is
kept, and a later pass doesn't hide an earlier failure. One of the failures
is the update check on Android 7.0. The others were followed to the test
scripts, not the app, with one exception:

| What | Why |
|---|---|
| Placing a widget on 7.1 | the script dismissed Android's own "Create widget?" question; five other cases depended on it |
| Sound on 8.0 and 12 | those versions word or keep Android's audio log differently |
| "Restart" and the widgets on 7.0 and 16 | the script's starting point was missing |
| Cancelling a pause on 7.0 and 16 | the script had set the clock back, and NextRep rightly refuses then, with a message |
| Widget sizes on 7.0 and 16 | ran just after a reboot, or beside another script of ours |
| A11Y-1 reading on 7.0 | our own connection blocked the reading; a log overflowed |
| The tap times | the script tapped an old position and counted old alarms |
| **Setup order on 7.0, 1 of 6** | **cause not known.** The script read an empty list from the database; the screen was right. The next five runs passed. Followed up in § 15.2 |

The network case first called Android 7.0 a pass, because it looked only at
bytes. A second case now asks for the answer.

Records, screenshots and scripts:
`~/nextrep-qualification/13i/checkpoint-13i-c/09-signed-candidate/`
(`RUNS.md` lists every repeat).

## 15. Closing checkpoint 13I-C (1 January 2027)

The owner accepted 13I-C on conditions. All 20 were checked again by a script
before anything was installed over v1.3.0, and all passed:
**13I-C-CLOSURE: PASS**. That is our own record; the independent review is
still to come. The list with its evidence is
`~/nextrep-qualification/13i/checkpoint-13i-c/closure/05-gate/GATE.md`. The
corrected test is § 14.1, the accepted clock comparison (13H-F7)
[PHASE_13I_CANDIDATE.md § 5](PHASE_13I_CANDIDATE.md#5-what-is-still-owed).

### 15.1 The corrected source still builds the same file

A third clean signed build, from the commit with the corrected test
(`edb2bcf`), with every gate on and its own 4,073 tests: 69,149,453 bytes,
SHA-256 `d6d42118…6ce972`. `cmp` finds no difference from the candidate, and
the audit of the new file reads the same line for line. None of the 418 files
that go into the build had changed. This holds for the same folder and tools;
it was not tried on another Mac.

### 15.2 Is the order of habits ever lost on Android 7.0?

**Not in 23 valid runs. What caused the one empty reading on 31 December is
still not known**, and that reading stays recorded as a failure.

- **What the old script could do wrong:** it returned an empty answer both
  when the database held nothing and when its own connection failed. In the
  new runs the connection to Android 7.0 broke off in the middle of an answer
  three times. So this can produce what was seen; nothing proves that it did.
- **The new reading:** SQLite's own backup of the live database, compared by
  checksum after the copy, then checked for integrity, foreign keys and
  schema. A failed reading counts as invalid, never as "empty". 15 of 15
  control cases came out as they should, the 31 December case as a failure.
- **The runs,** on the signed file, each from cleared data and through the
  app's own screens, with 7 to 12 habits:

| How the app was left and reopened | Passed |
|---|---|
| Left and reopened | 5 of 5 |
| Process ended and started again | 6 of 6 |
| Saved for later, then continued | 6 of 6 |
| Saved for later, process ended, then continued | 6 of 6 |

  At 209 points the screen, the copy and a direct query agreed.
- Seven more runs were invalid and don't count: four while the script learned
  the form for a new habit, two lost their place in Android's log, one lost
  its connection. Two were stopped by hand. None showed missing data.


## 16. Checkpoint 13I-D: the signed upgrade (1 January 2027)

The published v1.3.0 (`a7067597…54ec7f`) was updated in place by the signed
v1.4.0 (`d6d42118…6ce972`) with `adb install -r`, on wiped emulators with
made-up data. Both files' checksums and signer were checked before every
installation. Nothing was uninstalled, cleared or downgraded, and no phone
was used.

**Every upgrade kept every row.** 35 upgrades, repeats included, each judged
again at the end from the saved databases alone: same Android app (user ID,
signer, first install time, folders, permissions, usage access), schema 7 to
8, every row of all 13 old tables identical in every column, SQLite's
integrity and foreign-key checks clean, and one new table, Weekly Focus,
empty. In two of them the first opening then closed an Arc that had ended
the day before, as it should (§ 16.3). Those rows did change, and were
compared with what v1.3.0 does by itself.

### 16.1 Where

| Android | What ran |
|---|---|
| 7.0 and 16 | everything below |
| 7.1, 8.0, 12 and 14 | the running Arc: identity, migration, pages, Weekly Focus, logging and Undo, both widgets, format 5 refused before the update, export, reboot |

### 16.2 The data

Made in v1.3.0. A backup with three Arcs was restored through v1.3.0's own
screen; then settings and today's entries were made by hand there: reminders
at 8:00 and 20:30, Hydration Coach, the Summit Spark sound, Focus Guard with
two apps, a goal that changes tomorrow, a reflection, water. In all 1,839
rows: 3 Arcs, 26 habits, 783 daily entries, 872 XP entries (14,625 XP), 64
achievements, 68 reflections, 14 Minimum Day choices, a pause. Time zone
Kolkata; clock set to 5 January 2027 unless stated.

Restarting v1.3.0 before the update changed nothing, so any change after it
would be the update's.

### 16.3 What was seen

| State before the update | After it |
|---|---|
| Running Arc, day 20 | as above; three more starts and a reboot change nothing |
| Setup saved for later | the same nine habits in the same order, no reminders; starts when the person starts it |
| Paused | still paused, no reminders; **Resume** moves the end by the day missed |
| Completed only | the summary and Arc History with the same figures; nothing changed |
| Seasonal Arc on its last day, first opened on 1 January | closed on 31 December with its last achievement. v1.3.0, left to do the same by itself, gives the same rows, XP and achievements |

| | |
|---|---|
| Between the update and the first opening | Android starts NextRep's process by itself. The database stays at schema 7, untouched |
| Pages | Today, Journey, Calendar, Journal, History, Achievements and Insights compared in both versions: every figure is the same. What differs is v1.4.0's approved wording and menus |
| Habits, goals | order, minimums, on or off, and the goal planned in v1.3.0 takes effect the next day |
| Logging | water up and down, a habit undone and done again: XP 14,625, 14,610, 14,625; no double XP |
| Weekly Focus | starts empty, earlier weeks can't be given one; choose, replace, clear and choose again touch only its own table; a new week starts without one |
| Reminders | 59 before, the same 59 after, in NextRep's list and in Android's alarms; off, on, pause, resume and reboot each give the right list. The evening reflection reminder arrived by itself and opened the Journal |
| Focus Guard | its two apps and budget are kept. With Clock open past 15 minutes, Android ran the check by itself and it gave one nudge; later checks gave no second one. After a force-stop and one opening, the reminders were back and the check ran again. On Android 16 one check came over an hour late (§ 16.7) |
| Sound | Summit Spark still chosen; on Android 16 one completion started one player. What is heard wasn't tried |
| Widgets | both placed on the home screen of the updated app, with the right day, counts and names. Open Water only opens NextRep, also at the goal; no row changed; unsaved habit and focus edits stayed |
| **Check for updates** | v1.3.0 and v1.4.0 both fail on Android 7.0 and both get an answer on the others: the update neither causes nor cures it |

### 16.4 Backups

| File | Into | Result |
|---|---|---|
| Format 4, exported by v1.3.0 from this data | separate v1.4.0, Android 7.0 and 16; the updated app, Android 7.0 and 16 | every record the same; reminders, Hydration Coach and Focus Guard off; sound choice kept; no Weekly Focus invented; the next export is format 5 |
| Formats 1, 2, 3 and 4: files written by NextRep 1.0.0 to 1.3.0 at the time, kept with the tests | v1.3.0 and v1.4.0, side by side | the same records from both |
| Format 5, exported by v1.4.0, with one focus and one cleared week | separate v1.4.0, Android 7.0 and 16 | every record the same, the cleared week too |
| Format 5 | **v1.3.0**, on all six Android versions, with data in it | refused: "That backup was made by a newer version of NextRep. Update the app to restore it. Nothing was changed." Every row the same, also after reopening |

### 16.5 Interrupted on purpose

The first opening after the update was ended from outside after 0.15 to 1.2
seconds, six times. Twice the database was still the whole old one, four
times the whole new one. Every time the next opening finished with every row
identical. **None of the six fell inside the migration itself**, so this
doesn't show what happens there; the migration tests do that on a computer.

**Updated while v1.3.0 had Android's Save window open** (Android 12): the
icon then opened NextRep itself, and every row was identical.

### 16.6 Repeats

Every step is logged, also the ones that stopped. All but one came from the
test scripts or from a dropped connection to the emulator. The one is Focus
Guard's late check on Android 16 (§ 16.7). A run that didn't count was
repeated, and the first one is kept.

| Run | What went wrong | Then |
|---|---|---|
| Running Arc, single steps | the script didn't find a button, a file or a widget | that step run again |
| Saved setup, first try, both emulators | the script went on though no setup was saved | repeated |
| Saved setup, starting it afterwards | the script looked for another button, then for one below the visible part | repeated; the update itself counts |
| Paused and completed, first try | dropped connection, or the script's clock step | repeated |
| Completed only, reading the pages | the script looked for tabs; with no running Arc there are none, in v1.3.0 either | repeated; the update itself counts |
| Android 12, first opening | the script had left Android's Save window open from v1.3.0, so that window showed instead of NextRep, and the database was still the untouched old one. Opened later: every row kept | repeated in full |
| Focus Guard, Android 7.0 and 16 | dropped connection after the nudge; on 16 the script never opened Clock | repeated in full |
| The repeats of those | on 7.0 the script again failed to open Clock; on 16 it would have stopped waiting too early | carried on, on the same installation |
| Widgets, Android 7.1 and 8.0 | an unanswered Android question; dropped connection | continued on the same installation |
| Backup restores, Android 7.0 and 16 | the script waited for a wrong button name, or stopped in Android's file list | repeated |

43 of the 631 steps stopped or were marked false; `index.html` lists each one.

### 16.7 What this doesn't show

- No phone, no owner's data, no One UI or OxygenOS, and no screen reader
  after the update.
- Other time zones and clock changes weren't repeated after the update; they
  ran on the same file in 13I-C (§ 14.2).
- On Android 7.0, sound has no log to check.
- **How promptly Focus Guard warns.** On Android 7.0 the check ran every 15
  minutes. On Android 16 the third one was due at 10:51 and hadn't run at
  11:56, when NextRep was opened and it ran at once. The next, due at 12:11,
  hadn't run at 12:46. Android listed the first of these as ready and held
  it back together with another app's job. The worker and its library are
  v1.3.0's, unchanged. The published v1.3.0, watched for 90 minutes on the
  same Android 16 image, did the same: checks at 10:03, 10:19 and 10:35,
  then one due at 10:50 that hadn't run at 11:37, listed as ready. So v1.4.0
  didn't bring this delay in. A similar delay on a phone, with NextRep
  closed, was accepted for v1.3.0 (RELEASE_CHECKLIST).

Records, databases, screenshots and scripts:
`~/nextrep-qualification/13i/checkpoint-13i-d/` (`index.html`).

## 17. Checkpoint 13I-E: planning only (1 January 2027)

**This section reports no test of the app.** No phone, emulator, test build
or signing key was used, and no verdict changed.

| Done | Result |
|---|---|
| Baseline | `main` at `cf379c3`, the accepted head `e620a00`, the frozen `5069ed4`: as expected |
| Since the freeze | documents and one test; no file that goes into the build |
| The signed candidate and the published v1.3.0, read only | checksum, size, signer, package, version, SDK levels and permissions as recorded |
| Focus Guard | the accepted delay is recorded and in the release notes ([record](PHASE_13I_RISKS.md#focus-guards-late-check-accepted-1-january-2027)). Its two files and `pubspec.lock` are the same as in v1.3.0 |
| Phone checks P-01 to P-16 | written down step by step, **all NOT RUN** ([runbook](PHASE_13I_PHYSICAL_RUNBOOK.md)) |
| P-15 | needs the signed candidate; the plan said two different things ([why](PHASE_13I_PHYSICAL_RUNBOOK.md#91-why-p-15-needs-the-signed-file)) |
| Gate 13I, the merge, Gate P | steps and conditions written down, **nothing done** ([PHASE_13I_PLANS.md §§ 5 and 6](PHASE_13I_PLANS.md#5-gate-13i-what-it-needs)) |
| Release matrix | 296 rows, 26 blockers, as before. Every phone blocker has a procedure, checked by a script |

**Limits.** The steps were written from the source code and earlier phone
sessions, not tried. OxygenOS menus may have moved. Times are estimates.

Evidence: `~/nextrep-qualification/13i/checkpoint-13i-e/planning/`.

## 18. Session A on the phone (2 January 2027)

**P-01 and P-03 passed. P-02 failed on one point:** in two of the four sizes,
OxygenOS draws the "Open Water" button a little smaller than the 48 dp our
spec asks for. Everything else in P-02 passed: **no tap on a widget changed
any record.**

It ran from 00:23 to 01:46 on the owner's OnePlus CPH2707 (Android 16,
OxygenOS 16), with a separate test app and made-up data. **This isn't a test
of the signed file.**

| Row | Result |
|---|---|
| RO1 [phone]: both widgets on the OxygenOS home screen | PASS |
| RO5 [phone]: Arc Progress never on a locked phone | PASS |
| REL-OW-LOCKSCREEN: NextRep Water never on a locked phone | PASS |
| REL-OW-PHONE: NextRep Water on OxygenOS | **FAIL**, for the owner to decide ([finding](PHASE_13I_RISKS.md#open-water-is-drawn-smaller-than-48-dp-on-oxygenos-found-2-january-2027)) |

### 18.1 The QA build

| | |
|---|---|
| Source | `5069ed4` and four changed lines, never committed: package suffix, app name, two widget names |
| Package | `com.nextrep.nextrep.qualification`, "NextRep QA", 1.4.0 (5) |
| SHA-256 | `eb0e4104e9ffda75fe9e6bfcbd08ce64aba995d4ade7543c2ff5661325ce7f1f`, the same on the phone; 69,149,481 bytes |
| Signer | the Mac's Android debug key, not the permanent one |
| Checks before it was installed | 28 of 28: 21 components, 4 exported, 7 permissions, no interactive logging. Only the manifest, the resource table and two compiled libraries differ from the candidate |
| Kept apart from the real NextRep | own data, own providers, own widget taps. First tried beside the published v1.3.0 on an Android 16 emulator: 10 of 10 checks, and v1.3.0's files didn't change |

One check first failed by our own mistake: it took an always-empty field for a
leftover of interactive logging. The check was corrected; the first result is
kept.

### 18.2 P-01, Arc Progress

| Checked | Seen |
|---|---|
| Widget list | both widgets, right names. **OxygenOS shows the app icon instead of our preview**, and one line of the description |
| 2×1, 4×1, 2×2, 4×2, and back | whole and readable; the date, the Arc day and the habit count in each, the Arc's percentage in all but 2×1 |
| Private text | none: no habit name, Journal text, XP or streak |
| Two widgets in different sizes | same numbers; both followed a habit done in the app. After one was removed, the other still did |
| Taps, app last left on Today, Journey and Settings | NextRep QA opened as from its icon; no record changed |
| No Arc yet, and a saved setup | "Open NextRep", and "Your setup is saved" |

### 18.3 P-02, NextRep Water

**The button's size**

| Widget | Widget, drawn | Button, drawn | 48 dp |
|---|---|---|---|
| 2×1 | 149.7 × 84.6 dp | left out | as designed |
| 4×1 | 315.4 × 84.6 dp | 101.1 × **48.0** dp | met |
| 2×2 | 140.6 × 140.6 dp | 96.3 × **45.7** dp | **not met** |
| 4×2 | 306.3 × 140.9 dp | 90.0 × **42.9** dp | **not met**, measured twice |

Nothing was cut off, and every single tap on the button worked.

**What the taps changed.** Each block has its own backup before and after,
compared record by record, so a tap can't hide behind a change made in the
app.

| Blocks | Done | Records changed |
|---|---|---|
| N1 | opened from the app icon, for comparison | none |
| N2, N3, N6a, N6b | Open Water with the app on Today and on Journal, and on each of two widgets: Today at the Water card | none |
| N4 | Open Water ten times quickly | none |
| N5 | tapped beside the button: opens as from the icon | none |
| D1, D2, D3 | Open Water over an unsaved habit name, Journal text and Weekly Focus: each stayed, nothing was saved. After Cancel, a new tap reached Water | none |
| C1 | Water switched off and on again in the app. It counts from tomorrow, so today's widget rightly stayed the same | only that setting |
| C2, then a tap at 8 of 8 | 3 to 8 glasses in the app: +15 XP. The tap added no ninth glass, XP or achievement | the app's own; the tap none |
| C3, then a tap | back to 3 in the app: the 15 XP went | the app's own; the tap none |

**Ten quick taps.** The app opened once, never in several copies. Two runs
read Android's launch log live, and each shows one Open Water request. In
three of five runs the page stopped with Water only partly in view: the spare
taps landed in the opened app, and touching a page stops its scrolling. One
tap followed by nine touches on the empty margin also stopped it early. One
more tap reached Water. In a sixth run ten taps were sent at the same instant
and none arrived, so it shows nothing.

### 18.4 P-03, the locked phone

The owner looked, and locked and unlocked the phone. No picture was taken.

| Place | NextRep there? |
|---|---|
| Lock screen's "Add widget" list, to its end | no |
| Lock screen, woken but not unlocked, swiped every way it allows | no widget, no number, no way in |
| Always-on display | no |
| The Shelf and other places on this phone | no |
| Screen saver | off on this phone, **not tested** |

The phone's log shows it locked for 74 seconds, with no start of either app.
After unlocking, both widgets were as before.

### 18.5 Afterwards

The widgets and the test app are gone. The screen timeout went from 15 seconds
to 10 minutes and back, read again. Every other recorded setting is the same.
The owner's NextRep has the same version (1.3.0) and update time as before; it
was never opened, so we can't say more about its data than that nothing
touched it. The owner confirmed that the phone is as it was. The signed
candidate is unchanged: `d6d42118…6ce972`.

### 18.6 What this doesn't show

- **Not run:** a first start of the app from a widget (it was always still
  running), the "no Water today" widget (needs midnight), larger text or
  display, TalkBack, restart, battery.
- One phone, one OxygenOS version, default text and display size, battery
  saver on, as the owner had it.
- Nothing about the signed file, an update, or moving to another phone.

Evidence: `~/nextrep-qualification/13i/checkpoint-13i-e/session-a/`.
