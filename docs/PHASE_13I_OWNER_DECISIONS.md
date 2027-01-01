# Phase 13I: owner decision register

**Status: answered.** The owner decided every row below in the checkpoint
13I-B brief (28 December 2026), § 0, and added the decisions of § 0.1 on 30
and §§ 0.2 and 0.4 on 31 December 2026,
§§ 0.5 and 0.6 on 1 January 2027, and § 0.7 on 2 January. §§ 1 to 9 are the register as it was
put to the owner at 13I-A, kept unchanged as the record of what each
approval covers. Wording there is copied from `cf379c3`.

## 0. Owner decisions, 28 December 2026

| ID | Decision | What it means |
|---|---|---|
| OW-1 | **Approved** | Open Water replaces interactive logging |
| OW-2 | **Approved** | 21 components, 4 exported, 7 permissions |
| OW-3 | **Approved** | picker name "NextRep Water" |
| OW-4 | **Approved** | "Today's Water at a glance. Open Water takes you to it in NextRep." |
| OW-5 | **Approved** | the button shows with today's count, goal reached included, and goes to Today's Water card |
| OW-6 | **Approved** | the shared engine stays |
| OW-7 | **Approved** | old markers are still honoured; none is ever created |
| R-W6 | **Correction approved**: schedule first, then cancel what is obsolete | subject to F1's safeguards ([PHASE_13I_QUALIFICATION.md § 4](PHASE_13I_QUALIFICATION.md#4-r-w6-reminders-survive-an-interruption)) |
| H5 | **OWNER ACCEPTED DOCUMENTED LIMITATION** | not technically fixed; release note required |
| R-W11 | **Accepted** as an Android platform limitation | logging half not applicable; wording corrected (F4) |
| 13G-COPY | **Approved** | ships as written |
| G13G-1 | **Option A** | the current week's Review offers a focus |
| I1 | **Approved** | suggestion from the last complete week only |
| I2 | **Approved** | "(off)" follows the displayed date |
| I3 | **Approved** | Save only when changed; Clear only when a focus exists |
| I4 | **Approved** | current week offers the choice; past, paused and completed weeks are read-only |
| I5 | **Approved** | one compact Today line |
| I6 | **Approved** | FOCUS chip, spoken "this week's focus" |
| I7 | **Approved** | private drag handle |
| I8 | **Approved** | set-back-date message says only what the evidence shows |
| C13 | **Approved** | core-screen wording |
| M10 | **Approved** | motion and celebrations. It doesn't turn the unrun phone motion check into PASS |
| D12 | **Approved** | Settings, help, Focus Guard and permission wording |
| RC-43 | **Confirmed** | closes the Gate 13H row only. Gate 13I needs its own independent review |
| B1–B9, C-G1–C-G12, D-G1–D-G13 | **Confirmed** | accepted with their phases |
| E11 | decided earlier | fallback, Option B |
| MD-COPY | **Option B** | the line is now "A Minimum Day still counts as a full day." |
| J6, J7 | **Stay deferred** | not in v1.4.0 |
| RC-47 | **OWNER CONFIRMED: two secure backups of the permanent signing key** | the owner's statement. The backups weren't inspected |
| PHYS | **Deferred**, then the clause question settled on 30 December (§ 0.1) | no phone check is authorized or waived |
| Gate P | separate | publication isn't authorized |

### 0.1 Owner decisions, 30 December 2026

| ID | Decision | What it doesn't mean |
|---|---|---|
| B-F1 | protect unsaved input from Open Water, in memory, without saving or discarding for the user | reminder and Focus Guard taps aren't changed |
| B-F3, R-W6 | the schedule-first correction and **its documented limits are accepted for v1.4.0**, subject to final mandatory release qualification ([record](PHASE_13I_RISKS.md#r-w6-acceptance-record-30-december-2026)) | the signed candidate's reminder checks are still owed |
| B-F4 | correct Arc Progress's preview in the widget picker | the placed widget isn't changed |
| PHYS, clause (F3) | the reading in [PHASE_13I_PLANS.md § 3](PHASE_13I_PLANS.md#3-which-clause-governs-the-phone-checks-f3): an acceptance of NOT RUN is possible only where the spec allows it, one check at a time | **no check is accepted or passed by it** |

### 0.2 Owner decisions, 31 December 2026

| ID | Decision | What it doesn't mean |
|---|---|---|
| B-F1, B-F2, B-F3, B-F4 | **Accepted**, as corrected in checkpoint 13I-B | the signed candidate still repeats its checks |
| A11Y-1 | investigation authorized, and a narrow correction if the evidence supports one. Outcome: a Flutter defect; NextRep no longer sets it off ([record](PHASE_13I_RISKS.md#a11y-1-a-flutter-accessibility-error-behind-the-keyboard-found-30-december-2026)) | no Flutter upgrade, and no phone TalkBack check |
| REL-DRAFT-REMINDER | REL-DRAFT-REMINDER — OWNER DEFERRED; future improvement. | not fixed: a tapped reminder or Focus Guard nudge still leaves an unsaved edit, as in v1.3.0 |
| Phone checks, the signed upgrade on a phone | deferred again | nothing is waived or passed |
| R-W6, H5, R-W11, RC-47, the clause reading (F3) | unchanged | |

### 0.3 Still open

| ID | Question | When |
|---|---|---|
| **Open Water's button, 45.7 and 42.9 dp high in two sizes on OxygenOS** (REL-OW-PHONE, FAIL) | accept as a deviation for v1.4.0, which we recommend, or correct it with a new signed candidate ([both ways](PHASE_13I_RISKS.md#open-water-is-drawn-smaller-than-48-dp-on-oxygenos-found-2-january-2027)) | by Gate 13I |
| Phone checks P-04 to P-15 | run or, where the clause allows, accept; one by one. What each needs: [the runbook's decision table](PHASE_13I_PHYSICAL_RUNBOOK.md#1-decision-table) | by Gate 13I |
| REL-P16-CONFLICT | the signed upgrade on a phone: which phone, whose data, or a recorded deviation ([PHASE_13I_PLANS.md § 4](PHASE_13I_PLANS.md#4-the-signed-upgrade-what-is-owed-and-on-whose-phone-p-16), [three ways side by side](PHASE_13I_PHYSICAL_RUNBOOK.md#92-p-16-what-the-owner-decides-rel-p16-conflict)) | by Gate 13I |
| Phone-to-phone transfer | is the simulated transfer on an emulator enough? ([PHASE_13I_PLANS.md § 5](PHASE_13I_PLANS.md#5-gate-13i-what-it-needs)) | Gate 13I |
| The path inside the APK | accept it for v1.4.0, or build again elsewhere ([PHASE_13I_PLANS.md § 6.4](PHASE_13I_PLANS.md#64-for-the-owner-to-review-a-path-inside-the-apk)) | before Gate P |
| Flutter version with the fix for A11Y-1 | deferred to a later, separately qualified release (§ 0.4) | after v1.4.0; doesn't block it |
| A keyboard height below zero, iOS | deferred (§ 0.4); not fixed ([record](PHASE_13I_RISKS.md#a-keyboard-height-below-zero-found-31-december-2026)) | after v1.4.0; doesn't block it |
| Publication | needs its own authorization | Gate P |

### 0.4 Owner decisions, 31 December 2026: signing checkpoint 13I-C

| ID | Decision | What it doesn't mean |
|---|---|---|
| A11Y-1 | the narrow correction in NextRep is **accepted** | Flutter's own defect isn't fixed; NextRep only no longer sets it off |
| Flutter upgrade | **deferred** to a later qualified release; v1.4.0 is built with Flutter 3.47.5 | |
| Keyboard height below zero, iOS | **deferred** | not fixed |
| REL-DRAFT-REMINDER | stays **deferred** | not fixed; reminder and Focus Guard taps are unchanged |
| Journey at narrow widths, real font | qualification **authorized** | no redesign |
| "Calendar" broken mid-word in Journey's switch at 2× text (found by that qualification) | **correct it before signing**: one line that shrinks where it doesn't fit | nothing else in Journey changes ([record](PHASE_13I_RISKS.md#calendar-broken-mid-word-found-31-december-2026)) |
| Version `1.4.0+5` | **authorized** | |
| Signing with the permanent key, two independent clean builds | **authorized**, in the signing checkout only | the signed APK isn't uploaded or published |
| Signed candidate on disposable emulators, fresh installs, synthetic data | **authorized** | a fresh install proves nothing about the upgrade |
| Signed upgrade v1.3.0 → v1.4.0 | reserved for checkpoint **13I-D** | not run |
| Phone checks, REL-P16-CONFLICT | **deferred** again | nothing waived or passed |
| Gate P | **not authorized** | no tag, upload or publication |

### 0.5 Owner decisions, 1 January 2027: 13I-C closure and 13I-D

| ID | Decision | What it doesn't mean |
|---|---|---|
| REL-UPDATE-API24 | **accepted as a documented limitation** (`accept_documented`), with the release-note text in [the record](PHASE_13I_RISKS.md#check-for-updates-fails-on-android-70-found-1-january-2027) | not fixed, and the failed check stays FAIL. No change to the update check's code, certificates or requests |
| The unreliable test | **correct the test only** (`correct_test_only`) | no production change; every check in the test stays |
| 13H-F7 | **13H's clock comparison plus the signed file's own times are accepted as equivalent evidence** (`accept_equivalent_evidence`, [record](PHASE_13I_CANDIDATE.md#5-what-is-still-owed)) | the comparison never ran in the signed APK, and its row isn't an executed PASS |
| 13I-C closure, then 13I-D | the signed upgrade v1.3.0 → v1.4.0 is **authorized on disposable emulators only**, once every closure condition passes | no phone, no merge, tag, upload or publication; 13I-E isn't started |
| Phone checks, REL-P16-CONFLICT, Gate P | unchanged: deferred, separate | nothing waived or passed |

### 0.6 Owner decisions, 1 January 2027: 13I-C and 13I-D accepted, 13I-E planned

| ID | Decision | What it doesn't mean |
|---|---|---|
| 13I-C closure | **accepted** | the candidate isn't published |
| 13I-D | **accepted**: the signed upgrade on emulators | a phone upgrade wasn't run, and 13H-RC-27 to RC-30 stay NOT RUN |
| Focus Guard's late background check | **accepted as a documented limitation** (`accept_documented`), with the release-note text in [the record](PHASE_13I_RISKS.md#focus-guards-late-check-accepted-1-january-2027) | not fixed; no promise of an exact time. P-07 and 13H-RC-37 are still owed |
| 13I-E, phone checks | **plan only** (`plan_only`) | no phone used, no QA build made, no check authorized, accepted or waived |
| REL-P16-CONFLICT, Gate 13I, merge, Gate P | unchanged: open, each with its own authorization | |

### 0.7 Owner decisions, 2 January 2027: planning accepted, session A

| ID | Decision | What it doesn't mean |
|---|---|---|
| 13I-E, planning | **accepted** | no gate passed |
| QA build and session A (P-01, P-02, P-03) | **authorized** (`qa_and_session_a`) on the owner's OnePlus, with made-up data | nothing with the real NextRep or the signed file; not sessions B, C or D |
| Screen timeout | may be changed and must be put back (`allow_restore`) | no other setting. Done: 15 seconds before and after |
| Result | P-01 and P-03 PASS; P-02 FAIL on the button's size ([results](PHASE_13I_QUALIFICATION.md#18-session-a-on-the-phone-2-january-2027)) | not accepted yet: it waits for review |
| Phone-to-phone transfer, the path inside the APK, REL-P16-CONFLICT, Gate 13I, Gate P | unchanged: open | |

**Read with care:** M10's approval is about the design; the phone motion
check stays NOT RUN. RC-47 is the owner's statement; nobody inspected the
backups. RC-43 closes Gate 13H; it isn't Gate 13I's review.

## 1. Summary

| ID | Question | Recommendation | Blocks release? | May be deferred? |
|---|---|---|---|---|
| 13G-COPY | Weekly Focus wording | approve | **yes** (Gate 13G names it) | no, it ships in v1.4.0 |
| G13G-1 | Show "Choose a focus…" in the current week's Review | A: keep | **yes**, part of Gate 13G | no |
| I1–I8 | Eight readings of the Weekly Focus spec | approve all | **yes**, part of Gate 13G | no |
| C13 | Core-screen wording | confirm | needs an answer: accepted with 13C as a whole, never stated singly | no: the spec asks for the sign-off |
| M10 | Motion and celebrations | confirm | needs an answer, as C13 | the sign-off no; the phone motion check yes |
| D12 | Settings, help, Focus Guard and permission wording | approve | **yes**: 13D was accepted as a whole, D12 explicitly not recorded | no |
| E11 | Fallback instead of interactive logging | **decided: Option B, "Open Water"** | decided; details are OW-1 to OW-7 | — |
| RC-43 | Independent review and Gate 13H | record as completed | needs an answer | no |
| MD-COPY | "Keep your streaks alive with a Minimum Day." | keep | no | yes |
| B, C-G, D-G | Earlier gate items accepted only as a whole | confirm as a group | no | yes |
| J6, J7 | Battery "Restricted" detection; "Last checked" time | keep deferred | no | yes, both explicitly conditional |
| RC-47 | Two backups of the signing key | confirm you have them | no gate, but losing the key is irreversible | not advised |
| H5, R-W6, R-W11 | Reminder and force-stop risks | see [PHASE_13I_RISKS.md](PHASE_13I_RISKS.md) | **yes**, Gate 13I decisions | per record |
| OW-1 to OW-7 | Open Water details | see [PHASE_13I_OPEN_WATER.md](PHASE_13I_OPEN_WATER.md) § 9 | **yes**, before implementation | no |
| PHYS | Phone checks: run, or accept as NOT RUN | see [PHASE_13I_PLANS.md](PHASE_13I_PLANS.md) § 2 | **yes**, one answer per item | only where that plan cites the clause |

Evidence folders below are under `~/nextrep-qualification/` on the
owner's Mac. Nothing was uploaded.

## 2. Decisions already made at Gate 13H (recorded, not reopened)

They authorized the 13H development merge. They aren't a permanent
acceptance of any other release risk.

| Decision | Recorded as |
|---|---|
| Landscape Journey | Option C accepted |
| Bedtime picker | the adaptive picker accepted |
| Other time pickers | one shared adaptive picker accepted |
| Which picker opens | chosen when it opens, safe for rotation |
| Portrait on 393 dp phones (13H-PICK-PORTRAIT) | **resolved:** the compact picker is accepted wherever the rotation-safe rule needs it |
| Picker already open when text size changes | accepted limitation |
| F6, time-zone refresh on Android 7 | Approach A, with its ABI and vendor-libc limits |
| F7 | emulator performance accepted |
| Quick Hydration timeouts | unchanged |
| More physical testing | deferred |
| H5, R-W6, R-W11 | moved to 13I |
| Older open approvals | carried forward: this register |

## 3. Gate 13G: Weekly Focus

### 13G-COPY

- **Source:** PHASE_13G § 6. **File:** `weekly_focus_copy.dart`.
- **Evidence:** `13g/shots/` 01–14. **Technical verdict:** PASS
  (WF-A1–WF-A21 automated; spoken order on a phone NOT RUN).

| Where | Wording |
|---|---|
| Today, no focus yet | Choose a focus for this week (optional) |
| Today, chosen | This week's focus: Reading · Change |
| Chosen habit is off today | This week's focus: Reading (off) |
| Paused card | Week 3 focus: Reading |
| Habit card chip | FOCUS |
| Picker | Focus for Week 3 · Days 15–21 · Thu 15 Oct – Wed 21 Oct |
| Always shown | No reward, no goal change: it just stays at the top of your mind. |
| Suggestion | Suggested from Week 2 |
| Focus is off today | Reading is your focus this week but is turned off today. It stays your focus unless you choose another habit or clear it. |
| Nothing to choose | No habit is on today, so there is nothing to choose. |
| Buttons | Close · Clear focus · Save focus · Saving… · Clearing… |
| Done | Week 3 focus: Reading / Week 3 focus cleared |
| Paused | Your Arc is paused today. You can change the focus again after you resume. Nothing was changed. |
| Arc ended | This Arc isn't running any more, so its focus can't be changed. Nothing was changed. |
| Not a challenge day | Today isn't one of your Arc's challenge days, so the focus can't be changed. Nothing was changed. |
| Week rolled over | The date changed while this was open, so Week 3 is no longer this week. Close this to see this week's focus. Nothing was changed. |
| Phone date set back | Your phone's date is earlier than a day already recorded in this Arc (Tue 15 Sep). You can change the focus again from then. Nothing was changed. |
| Phone clock set back | Your phone's clock is earlier than the last change saved in this Arc (Wed 23 Sep, 2:05 PM). You can change the focus again from then. Nothing was changed. |
| Later week recorded | A focus is already recorded for a later week, which starts Mon 28 Sep, so your phone's date may be set back. You can change the focus again from then. Nothing was changed. |
| Habit gone / off | That habit is no longer in this Arc. Choose another. Nothing was changed. / Reading is turned off today, so it can't be chosen. Choose another habit. Nothing was changed. |
| Arc gone / save failed | This Arc is no longer on this device. Nothing was changed. / Couldn't save the focus. Nothing was changed. Please try again. |
| Weekly Review row | Focus this week: Reading · "4 of 6 days" · today not counted yet · No finished days yet · Not on for any finished day this week |

- **Options:** A, approve; B, approve with named changes; C, reject.
- **Recommendation: A.** It promises no reward, calls no past week locked,
  and every refusal says nothing changed.
- **If approved:** it ships as is. **If rejected:** the named strings
  change with their tests, before the candidate.

### G13G-1

- **Source:** PHASE_13G § 3 (I4), § 8. **Evidence:**
  `13g/shots/06_review_current.png`. **Verdict:** PASS, tested.
- **Question:** the spec sketches a Review row only once a week has a
  focus. As built, the *current* week also shows "Choose a focus for this
  week (optional)" when there is none.
- **Options:** A, keep it; B, show the row only once a focus exists.
- **Recommendation: A.** The Review is where someone decides what to work
  on. The 13G reviewer recommended the same.
- **If approved:** no change. **If rejected:** a small change to one row
  and its tests.

### I1–I8

- **Source:** PHASE_13G § 3. **Evidence:** `13g/shots/`. **Verdict:** each
  is implemented and tested.

| ID | As built |
|---|---|
| I1 | The suggestion comes only from the last complete week. No older week is used |
| I2 | "(off)" means off on the date being shown |
| I3 | Save works only if something changed; Clear only if a focus is saved |
| I4 | The current week's Review offers the choice; past, paused and completed weeks are read-only (same question as G13G-1) |
| I5 | The Today row is one 48 dp line, not a card |
| I6 | The chip shows "FOCUS" in capitals and is spoken "this week's focus" |
| I7 | The sheet's drag handle is a private copy of 13D's (code only, not visible) |
| I8 | The set-back-date message says "a day already recorded in this Arc", not "your last activity", because the app knows the date but not which record set it |

- **Options:** approve all, or name exceptions. **Recommendation:**
  approve all.
- **If approved:** no change. **If one is rejected:** a focused change
  with its tests; I1 and I3 affect behaviour, the rest presentation.

## 4. C13: core-screen wording

- **Source:** UI_UX_V1_4_SPEC C13; PHASE_13C § 14.2, § 29. **Evidence:**
  `phase13c/contact-sheets/`. **Verdict:** C1–C12 PASS.
- **Record so far:** accepted with the phase ("Verified, merged, next."),
  not stated on its own.

| Where | Before | Now |
|---|---|---|
| Today header | five icons | Achievements · Settings · More options |
| More menu | — | Share progress · Edit habits · Pause Arc |
| This week line | — | "Week 3 · 2 of 4 full days"; "Week 1 · Today counts once it ends" |
| Habit card, spoken | value first, emoji read out | "Water Intake, 1 of 8 glasses, 3 day streak" |
| Streaks, spoken | "🔥 Perfect streak 3 · …" | "Perfect streak 3, best 5, 12 total" |
| New Arc | Choose your habits | Start from |
| Habit Setup | Review & Start | Review |
| Saved setup | Start Challenge, Review Setup | Review & Start; Continue Editing |
| Review Setup | Continue to Start | Continue |
| Removing a habit in setup | removed at once | "Remove Water Intake?" · Cancel · Remove |
| Summary | — | Insights |
| XP award | — | a brief "+15 XP" chip |

- **Options:** A, confirm; B, confirm with named changes.
  **Recommendation: A.**
- **If approved:** the open sign-off closes. **If rejected:** the named
  strings and their tests change.

## 5. M10: motion and celebrations

- **Source:** UI_UX_V1_4_SPEC M10; PHASE_13C § 27. **Evidence:**
  recordings in `phase13c/motion/` (01–08) and
  `phase13c/corrections/motion/` (09, 10). **Verdict:** M1–M9 PASS on an
  emulator; motion on the phone NOT RUN.
- **What:** Today's one-time reveal, the check and wash on completion, the
  "+15 XP" rise, celebration bursts, the milestone bar, the Journey fade.
  All off under reduced motion, all after the save.
- **Record so far:** accepted with 13C as a whole.
- **Options:** A, confirm from the recordings; B, confirm after seeing it
  on the phone (plan § 2, P-12); C, name changes.
- **Recommendation: A**, with P-12 optional.
- **If approved:** no change. **If rejected:** presentation-only changes;
  tracking isn't affected.

## 6. D12: Settings, help, Focus Guard and permission wording

- **Source:** UI_UX_V1_4_SPEC D12; PHASE_13D § 13, § 25. **Evidence:**
  `13d/shots/`, `13d/*.mp4`. **Verdict:** D1–D11 PASS.
- **Record so far:** 13D was accepted as a whole; D12 is recorded as
  **not individually stated**.

**Settings hub.** REMINDERS: Reminders, Hydration Coach. FOCUS: Focus
Guard. FEEDBACK: Sound & Feedback. YOUR DATA: Data & Backup. NEXTREP:
About NextRep.

**Permission wording.** It replaces the spec's "Android will ask you",
because Android may not show a prompt.

| When | Wording |
|---|---|
| Before turning a reminder on | NextRep needs notification permission to show this reminder. Android may ask you to allow it. You can also enable notifications in system settings. |
| After a refusal, or on Android 7–12 | Notifications are off for NextRep. You can turn them on in system settings. |
| Reminder on, notifications off | Notifications are turned off for NextRep in system settings, so reminders can't appear. |
| Button / if it fails | Open notification settings / Couldn't open system settings. Open your phone's Settings, then Apps, NextRep, Notifications. |
| Active hours | Hydration Coach only nudges between these times, on the same day. |

**Focus Guard.**

| Where | Wording |
|---|---|
| Intro | Stay aware of time spent in selected apps. Focus Guard sends a gentle reminder when your selected apps reach their combined daily budget. It does not block apps. |
| Reliability | Checks run when Android allows; they can be delayed. |
| Usage Access | Focus Guard needs Usage Access to measure time in your chosen apps. Android shows it as a switch in system settings. |
| Privacy | Today's usage is read from Android when needed. It is not stored as usage history or sent anywhere. |
| Apps | No apps chosen yet. Only the apps you choose are measured. |
| Notifications | Focus Guard can send its one reminder a day. / Focus Guard can still measure, but can't send its reminder. You can turn notifications on for NextRep in system settings. |
| Background | Some phones limit apps in the background, which can delay checks. You can review NextRep's battery and background use in its app settings. |
| State | On. Checking in the background. / On, but paused: Usage Access is off. / On, but paused: no apps are chosen. / Off. |

**Help topics** (`help_topics.dart`).

| Topic | Points |
|---|---|
| Habit setup | Hold and drag a habit to put your habits in your order. • Done / not done habits ask for the same on normal and Minimum Days. • Count and minutes habits have a daily goal and a smaller Minimum Day goal. • Clock-time habits keep the same target on a Minimum Day. |
| Editing habits | Goal and on/off changes start tomorrow, so today stays as it began. • Renames apply now. Past days keep the goals they had. • (plus the two Minimum Day points above) |
| The Journey | Each marker is one day of your Arc. Its shape and icon show how the day went, so colour is never the only sign. • Tap any day up to today for its details. Flags mark milestones of the climb. • In a seasonal Arc joined late, the days before you joined don't count against you. • Path and Calendar show the same days in two layouts. |
| Weekly reviews | A review counts finished days. Today is added once it ends. • Viewing a review never changes XP or progress. |
| Insights | Consistency counts every full day (Perfect Days and completed Minimum Days) out of every day climbed, across all Arcs. • A running Arc counts up to today. • For each habit, only days it was turned on count. A Minimum Day done at the minimum counts as done. |
| Achievements | Achievements are collectibles for showing up. • They never change your XP. |
| Hydration Coach | It paces against your Arc's own Water target for the day, the Minimum Day target included. It never sets a separate goal. • Across your active hours it expects a little more Water at a few checkpoints, and nudges only if you're behind at one. • On pace, ahead or done means no nudge. Once you reach the day's target, the rest of the day's nudges are cancelled. • Just logged Water? The next 45 minutes are left alone. • The reminder style sets the most nudges a day. Checkpoint times shift a little from day to day. |
| Focus Guard | Android checks usage in the background when it can. Checks are usually about 15 minutes apart, but your phone may delay them. • If NextRep is force-stopped, checks resume when you open it again. • At most one reminder a day. Reaching the budget never affects your habits, XP or streaks. • Today's usage is read from Android when needed. It is not stored as usage history or sent anywhere. • Some phones limit background work for apps you haven't opened recently. If reminders come late, allow NextRep to run in the background in your phone's battery settings. • Focus Guard is a gentle reminder. It never blocks or closes an app. |

- **Options:** A, approve; B, approve with named changes; C, reject.
  **Recommendation: A.** It makes no timing promise and keeps the privacy
  sentence visible.
- **If approved:** it ships as is. **If rejected:** the named strings and
  their tests change.

## 7. E11 and RC-43

**E11.** Source: PHASE_13E1 § 28; ANDROID_WIDGET_SPEC § 6.10, § 9.4.
- **Decided by the owner in the Phase 13I brief: Option B, "Open Water".**
- **Technical basis:** RR16, F3 and F5 FAIL on availability, so the
  shipping rule already excluded interactive logging.
- **Today's wording, to be replaced:** picker name "NextRep Quick
  Hydration", button "+1 glass".
- **Consequence:** direct logging from the widget isn't in v1.4.0. If the
  fallback were also rejected, v1.4.0 would ship no Water widget.

**RC-43.** Source: RELEASE_CHECKLIST; 13H matrix.
- **What:** the record that Phase 13H had an independent review and a Gate
  13H decision, and that it wasn't self-merged.
- **Evidence:** PR #43 merged 28 December 2026 as `cf379c3`; CI
  52324257165, both jobs green; the § 2 decisions. GitHub holds no review
  or comment on that PR, so the review is on record only through you.
- **Options:** A, confirm that your Gate 13H decision and the independent
  review are complete; B, name what is missing.
- **Recommendation: A.** The same row opens again for Gate 13I.
- **If approved:** the 13H row closes. **If rejected:** the missing review
  comes first.

## 8. Smaller items, none blocking

**MD-COPY.** Source: PHASE_13C § 27.4. Today's card "Having a rough day? /
Keep your streaks alive with a Minimum Day." was flagged because "keep
your streaks alive" can read as pressure. It passed the copy scan
(evidence: `phase13c/contact-sheets/01-today.png`).
- Options: A, keep; B, "A Minimum Day still counts as a full day."
- **Recommendation: A.** It offers the easier option and threatens
  nothing. Approving changes nothing; B changes one string and its tests.

**B1–B9, C-G1–C-G12, D-G1–D-G13.** Sources: PHASE_13B § 17, PHASE_13C
§ 26, PHASE_13D § 25, which hold each item's evidence and verdict. Their
phases were accepted and merged as a whole.
- **Recommendation:** confirm as a group: "accepted with their phases, no
  exceptions". C-G8 (Undo stays until used or dismissed) is already on
  record.
- Confirming changes nothing. Naming an exception opens only that item.

**J6** (detect Android's "Restricted" battery state) and **J7** (a "Last
checked" time in Focus Guard). Source: PHASE_13D D-G10, D-G11. Neither is
built. J6's evidence is INCONCLUSIVE; J7 needs a new native write path.
- **Recommendation:** keep both deferred past v1.4.0. Choosing either adds
  a feature to a release phase.

**RC-47.** Source: RELEASE_CHECKLIST, v1.0.0 open item; ANDROID_SIGNING.
Two secure copies of the signing key, held by you. This can't be checked
from here, and no key material was opened.
- **Recommendation:** confirm before signing. If the key is lost, no
  existing installation can ever be updated.

## 9. Rows closed without a new decision

13H-JRN-04, 13H-PICK-LIVE and 13H-PICK-PORTRAIT are settled by § 2.
13H-A11Y-3, 13H-A11Y-4 and 13H-TZ-1 are closed technical corrections. The
remaining owner rows are phone checks:
[PHASE_13I_PLANS.md](PHASE_13I_PLANS.md) § 2.
