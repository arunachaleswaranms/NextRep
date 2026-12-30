# Phase 13I-B: Open Water, reminder correction and pre-signing qualification

**Status: for independent verification.** Not the signing checkpoint. The
version is still `1.3.0+4`; no signing key, production candidate, phone,
tag or release was touched. PR #44 stays a draft.

| Record | Where |
|---|---|
| Owner decisions | [PHASE_13I_OWNER_DECISIONS.md § 0](PHASE_13I_OWNER_DECISIONS.md#0-owner-decisions-28-december-2026) |
| Every changed production file, and test counts reconciled by name | [PHASE_13I_CHANGES.md](PHASE_13I_CHANGES.md) |
| Phone plan and the clause conflict (F3) | [PHASE_13I_PLANS.md § 2.1, § 3](PHASE_13I_PLANS.md) |
| Raw evidence | `~/nextrep-qualification/13i/checkpoint-13i-b/`, `index.html` |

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
  stays, with its draft.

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
| **F3** | two clauses disagree about the phone checks | reconciled clause by clause; no wording changed | [PHASE_13I_PLANS.md § 3](PHASE_13I_PLANS.md#3-which-clause-governs-the-phone-checks-f3) | **Owner decision still needed** |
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

**Seen, not changed:** Arc Progress's preview in the same picker cuts its
third line. The widget itself doesn't. It was there before 13I.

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
| 1 | PHYS / F3 | the owner's reading of the two clauses, then a run or an explicit acceptance per check |
| 2 | Release blockers in the applicability register that need a phone or the signed build | checkpoint 13I-C or later, separately authorized |
| 3 | Version, signing, signed upgrade, tag, publication | separate authorization |
