# Phase 13I: phone test runbook (P-01 to P-16)

**Status: session A (P-01, P-02, P-03) was run on 2 January 2027
([results](PHASE_13I_QUALIFICATION.md#18-session-a-on-the-phone-2-january-2027)).
Everything else is a plan: `NOT RUN — awaiting owner authorization`.** 15
phone rows still need a run, and REL-OW-PHONE waits for the owner
([PHASE_13I_RELEASE_MATRIX.md § 2](PHASE_13I_RELEASE_MATRIX.md#2-what-blocks-the-release)).

- To decide: § 1, one table.
- Before any session: §§ 2 to 5.
- The procedures: §§ 6 to 9, one section per session.

## 1. Decision table

**Mandatory** means a release row depends on it. **May it stay NOT RUN?**

- **Accept**: ANDROID_WIDGET_SPEC § 9.1 and § 9.3 let the owner accept NOT RUN
  at Gate 13I, one check at a time.
- **Deviation**: no clause allows it. Leaving it unrun needs a reviewed,
  recorded deviation. v1.3.0's waivers were for v1.3.0 only.
- **Not needed**: optional, blocks nothing.

Times are estimates, not measurements. The only basis is the 42-minute 13H
phone session; TalkBack was never run on a phone, so its time is the least
certain. Session A took 80 minutes instead of the estimated 55: every block
of P-02 has its own backup before and after, and each takes a minute.

| ID | Check | Mandatory | May it stay NOT RUN? | Build | Hands-on | Elapsed | Priority |
|---|---|---|---|---|---|---|---|
| P-01 | Arc Progress widget: place and resize | yes | **run: PASS** | QA | 10 min | same | done |
| P-02 | NextRep Water widget and Open Water | yes | **run: FAIL on the button's size**, the rest passed | QA | 15 min | same | done |
| **P-03** | **Lock screen and hub privacy** | **yes** | **run: PASS** | QA | 10 min | same | done |
| **P-04a** | **TalkBack in the app (U-2)** | **yes** | **Deviation** | QA | 35 min | same | 2 |
| **P-04b** | **TalkBack on both widgets (RO9)** | **yes** | Accept | QA | 10 min | same | 2 |
| P-05 | TalkBack speech while a sound plays | yes | Deviation | QA | 5 min | same | 3 |
| P-06 | Large text, display size, landscape, reduced motion | yes | Deviation | QA | 20 min | same | 2 |
| **P-07** | **Focus Guard, live** | **yes** | **Deviation** | QA | 20 min | up to 2 h | 2 |
| P-08a | Widgets in each battery mode | yes | Accept | QA | 10 min | 3 h | 3 |
| P-08b | Reminders with NextRep closed | no | Not needed | QA | 10 min | 3 h, same wait | 4 |
| P-09 | Widgets across midnight, a restart, a force-stop | yes | Accept | QA | 15 min | overnight | 3 |
| P-10 | Speed and smoothness | no | Not needed | QA | 10 min | same | 5 |
| P-11 | Battery use of both widgets | yes | Accept | QA | 10 min | 24 h | 4 |
| P-12 | Motion and celebrations | no | Not needed | QA | 5 min | same | 5 |
| P-13a | Perfect Day sound | yes | Deviation | QA | 5 min | same | 3 |
| P-13b | Wired headphones | yes | Deviation | QA, with wired headphones | 5 min | same | 3 |
| P-14 | Vibration | no | Not needed | QA | 5 min | same | 5 |
| **P-15** | **Smoke test of the signed app** | **yes** | **Deviation** | **the signed candidate** | 20 min | same | 2 |
| **P-16** | **Signed update from v1.3.0** | **yes** | **Deviation** | **published v1.3.0, then the signed candidate** | 60 min (A), 45 min (B) | same | 2 |

**Priority:** 1 first, 5 last.

**All of it:** about 4 hours 40 minutes hands-on, spread over at least two days
because of midnight and the battery day. Setting up and cleaning up add
about 20 minutes to each QA session (§ 4).

**Also for the owner to decide:** REL-P16-CONFLICT (§ 9.2), device transfer
(§ 1.2), the link to the merged source and the path inside the APK
([PHASE_13I_PLANS.md §§ 5 and 6](PHASE_13I_PLANS.md#5-gate-13i-what-it-needs)).

### 1.1 Which release rows each check settles

A row passes only when **every** part named for it has passed.

| Row | Settled by | May it stay NOT RUN? |
|---|---|---|
| U-2 | P-04a | Deviation |
| RO9 [phone] | P-04b | Accept |
| U-1 | P-05 | Deviation |
| 13H-RC-36 | P-06 | Deviation |
| 13H-RC-37 | P-07 | Deviation |
| Q15 [phone] | P-08a, P-09 (midnight and restart) and P-11 | Accept |
| RO8 [phone] | P-09 | Accept |
| 13H-12I-05 | P-13a | Deviation |
| U-4 (wired headphones) | P-13b | Deviation |
| 13H-RC-31 | P-15 | Deviation |
| 13H-RC-27 | P-16: identity | Deviation |
| 13H-RC-28 | P-16: backup first | Deviation |
| 13H-RC-29 | P-16: the install | Deviation |
| 13H-RC-30 | P-16: the migration and the last backup | Deviation |
| WF-A12 [device] | P-16: a focus afterwards | Deviation |

Settled or run in session A:

| Row | By | Result | Now |
|---|---|---|---|
| RO1 [phone] | P-01 and P-02 | PASS | settled |
| RO5 [phone] | P-03 | PASS | settled |
| REL-OW-LOCKSCREEN | P-03 | PASS | settled |
| REL-OW-PHONE | P-02 | **FAIL** | the owner decides: [the finding](PHASE_13I_RISKS.md#open-water-is-drawn-smaller-than-48-dp-on-oxygenos-found-2-january-2027) |

Optional rows that the same sessions can cover, none of them blocking:

| Check | Optional rows |
|---|---|
| P-01, P-02 | E2-G2, E3-G2 [phone], Q14 [phone] |
| P-04a | 13H-UI-02, 13H-UI-06, 13H-UI-07, WF-A17 [device] |
| P-06 | 13H-UI-08, 13H-JRN-03, 13H-13G-01, X8 [device], X9 [device] |
| P-08b | J1–J5 [phone], 13H-13A-01, J6, R-W6 [phone] |
| P-09 | J15 |
| P-10 | U-8, M9 [phone], 13H-E2-01, 13H-UI-09, 13H-UI-10 |
| P-12 | none. The M10 approval covers the design; watching it doesn't turn a row into PASS |
| P-13 | AC N5 [device], U-4 (1 s cutoff), U-4 (OxygenOS sound / loudness), U-8 (sound start) |
| P-14 | 13H-AUD-01 |
| P-15 | 13H-RC-38 |

Optional rows that no session covers, and that stay NOT RUN:

| Row | Why |
|---|---|
| X7 [device] | needs a Bluetooth or USB keyboard; can be added to P-04 if there is one |
| 13H-13A-03 | Samsung, Motorola and Xiaomi phones; there is none |
| 13H-E3-01 | needs a build with faults put in on purpose; done on emulators |
| 13H-12I-04 | the update check after publication: Gate P |

Q13 keeps only its privacy half, which is counted under RO5 [phone] and
REL-OW-LOCKSCREEN. The checks of the removed "+1" button on a phone (Q5, Q8,
R-W7, W17, RR12, RR13, RR16) don't apply: that button isn't in the app.

### 1.2 Corrections to the earlier plan

| Earlier | Now |
|---|---|
| P-01 to P-15 use a QA build | P-01 to P-14 do. **P-15 needs the signed candidate** (§ 9.1) |
| P-08 covered J1–J5 and part of Q15 | J1–J5 are about notification pages and wording, not about waiting. Q15's mandatory part is now P-08a; the long reminder wait is P-08b and optional |
| P-04 and P-13 were one check each | split, because the parts have different rows and different ways out |
| Any phone would do | **not for the widget checks.** See § 2 |
| Nothing said about device transfer | PHASE_13E2 § 34.1 names it as still required. The matrix row A7 is PASS on a *simulated* transfer on an emulator, and no P-number covers two real phones. It isn't counted as a blocker today. The owner decides at Gate 13I whether the simulated transfer is enough |

## 2. Which phone

| | Environment | Good for | Not for |
|---|---|---|---|
| **A** | The owner's OnePlus, with a separate **QA app** and made-up data | P-01 to P-14 | P-15, P-16 |
| **B** | A **separate test phone** with no personal NextRep, made-up data | P-15 and P-16 with the real files | see the next table |
| **C** | The owner's own NextRep on the OnePlus | P-16, and P-15 after it, **only with its own authorization** | everything else |

**A test phone that doesn't run OxygenOS can't settle every row:**

| Rows | What the clause names |
|---|---|
| RO1, RO5, REL-OW-PHONE, REL-OW-LOCKSCREEN, Q15 | OxygenOS |
| RO8 and the rest of PHASE_13E2 § 34.1 item 4 | the owner's phone |
| 13H-RC-36 | the OnePlus's screen width |
| All others | a phone |

**One phone could do everything.** On an OxygenOS test phone, P-16 could run
first and every other check could then use the signed app itself, with no QA
build. § 34.1's words "the owner's phone" would then need the owner's ruling.

**Don't use a second user, a work profile or a cloned app on the owner's
phone.** Android keeps one copy of an app for all of them, so installing the
candidate there would also update the owner's own NextRep.

**Nothing about the phone is assumed.** In December 2026 it was a OnePlus on
Android 16 with OxygenOS 16. A session starts by reading its model, Android
version and OxygenOS version again. Its serial number is never written down.

## 3. The QA build (authorized and built, 2 January 2027)

Built as proposed below, checked, used in session A and removed from the
phone ([record](PHASE_13I_QUALIFICATION.md#181-the-qa-build)). Another session
needs its own permission to use it again.

| | Proposed |
|---|---|
| Source | the frozen `5069ed4`, in a new throwaway worktree without `key.properties` |
| Change, never committed | four lines: application ID suffix `.qualification`; app name "NextRep QA"; widget names "NextRep QA Arc Progress" and "NextRep QA Water" |
| Build | release, minified like the real one |
| Signer | the Mac's Android debug key. **Never the permanent key** |
| Data | made up, entered in the app |

**Checked before it is installed. Any difference stops the session:**

1. The source differs from `5069ed4` by those four lines only.
2. Package `com.nextrep.nextrep.qualification`, name "NextRep QA", 1.4.0 (5),
   not debuggable.
3. The signer is **not** `65b70cd0…f0ba`.
4. 21 components, 4 exported.
5. The same 7 permissions. One of them carries the package name, so it ends
   differently; the audit script expects the real name, and that one line is
   compared by hand.
6. Its SHA-256 is written down and checked again on the phone.

**What it can and can't show**

| Question | QA build | Why |
|---|---|---|
| Layout, wording, navigation, TalkBack, text size, sounds, vibration, motion | yes | same code and resources |
| Widget sizes, taps, lock-screen offer, midnight, restart, battery | yes | same widget settings; only the names differ |
| Focus Guard's measuring, check and nudge | yes | same code. Usage Access is given to each app separately, so the real app's own switch isn't tested |
| The widget names people will see | **no** | renamed on purpose; P-15 reads the real ones |
| Identity: package, signer, checksum | **no** | different by design |
| Updating v1.3.0, or keeping its data | **no** | Android treats it as another app |
| Notification and Usage Access switches after an update | **no** | needs the real package |
| How OxygenOS treats an app used for months | **no** | a new app may be treated differently |
| Speed | in part | the same kind of build, another signer and folder |

Inside the QA app, Focus Guard's app list leaves out both the QA app and the
real NextRep, so the owner's app can't be chosen by mistake.

## 4. Before, during and after every session

**Start**

1. The owner's authorization for this session is on record, in the words of
   § 5, and names the phone.
2. The owner connects the phone and stays reachable. Exactly one device is
   attached. Its model and Android version match what the owner said.
3. Every command names the device: `adb -s <DEVICE> …`. None is sent without
   it.
4. QA sessions: read the version and the last update time of the real
   NextRep, and nothing else of it. It is never opened, stopped, changed or
   read.
5. Write down each setting the session will change, **before** changing it.

| Setting | Changed in | Put back |
|---|---|---|
| Screen timeout | any session, if the owner agrees | the written value |
| TalkBack and its speech volume | P-04, P-05 | off, or as it was. **First agree how to switch it off**: both volume keys held for three seconds, if that shortcut is on |
| Font size, bold text, display size | P-06 | the written values |
| Animations (reduced motion) | P-04a, P-06, P-12 | the written values, all three scales |
| Auto-rotate | P-06 | the written value. In 13H it read differently after a restart, so read it twice |
| Media and ring volume, ringer mode, Do Not Disturb | P-05, P-13 | the written values |
| Touch vibration | P-14 | the written value |
| Battery mode, **of the QA app only** | P-08 | goes with the QA app |
| Notifications and Usage Access, **of the QA app only** | P-07, P-08 | goes with the QA app; Usage Access is switched off by hand first |
| Widgets on the home screen | P-01, P-02, P-09, P-11 | every QA widget removed |

**End of every session**

1. Remove the QA widgets.
2. Put back every setting, **read it again**, and compare with the list.
3. Last QA session: the owner or the tester opens the QA app's App info,
   checks that it says "NextRep QA", and uninstalls it there.
4. Delete the temporary screen dumps and screenshots this session made.
5. Confirm the real NextRep's version and last update time haven't changed
   (except after P-16).
6. The owner confirms that the phone behaves as before.

No factory reset, no clearing of the phone's data, no change to the phone's
clock.

**Evidence.** Kept in `~/nextrep-qualification/13i/`, outside Git. Written
down: the time, what was done, what was seen, PASS or FAIL, the build's
SHA-256, the model and Android version.

- **Never captured:** Journal text, real habits, other apps' notifications or
  usage, accounts, the serial number, PINs, patterns, fingerprints, the
  contents of a personal backup, signing material.
- Screenshots are cropped to NextRep before they are saved. Lists that name
  the owner's other apps (widget pickers, app lists) are described in words.
- What a person hears, feels or sees is the **person's** answer, written down
  at once. A log never stands in for it.
- Nothing from the phone goes into Git, the pull request or any online
  service.

**Stop the session, change nothing more and report, when:**

- the phone isn't certainly the right one, or the authorization doesn't cover
  the step
- the real NextRep would be changed, or personal data would be seen
- a file has the wrong package, permissions, checksum or signer
- a widget is offered on, or shows data on, the lock screen or a hub
- Focus Guard does anything beyond measuring the chosen apps and one reminder
- data is missing, wrong or doubled
- a screen can't be used with TalkBack
- a setting can't be put back
- an update would need an uninstall or cleared data
- a fix in the app would be needed. **That would void the signed candidate**
  and needs a new decision

**Verdicts.** PASS: every expected result was seen. FAIL: one wasn't.
INCONCLUSIVE: it couldn't be judged. NOT RUN: not done, also when the
hardware is missing. A failed first try is kept beside its repeat.

## 5. Authorization register

Nothing is filled in for the owner. **Silence means no.** The QA build and
session A were authorized, and are used up. Every other line: *plan only, NOT
RUN*.

| Needed | Allows | Doesn't allow |
|---|---|---|
| QA build | making the build of § 3 | installing it |
| Session A, B or C | installing that QA build on the named phone, its P-numbers, its settings | anything with the real NextRep |
| P-09 restart | one restart of the phone | another one |
| P-15 | the signed candidate, freshly installed on the named **separate** phone | the owner's OnePlus |
| P-16 A | published v1.3.0, then the signed candidate, on the named separate phone | the owner's OnePlus |
| P-16 B | updating the owner's own NextRep | anything else on it |

For each check the owner picks one:

| Answer | Possible for |
|---|---|
| **Run** | all |
| **Defer** | all; a mandatory row goes on blocking the release |
| **Accept NOT RUN** | P-01, P-02, P-03, P-04b, P-08a, P-09, P-11 only, each by name, at Gate 13I |
| **Ask for a deviation review** | P-04a, P-05, P-06, P-07, P-13a, P-13b, P-15, P-16 |
| **Not applicable** | none: no remaining check belongs to a removed feature |

**Words that are enough**, to copy and change:

> Build the QA app as in the runbook, § 3. Run session A (P-01, P-02, P-03)
> on my OnePlus with it. You may set the screen timeout to 10 minutes and put
> it back.

> Run P-15 and P-16, option A, on ⟨separate phone⟩, which holds no personal
> NextRep data, with the candidate
> `d6d42118673138f39d9f5422d7c1c8a24174258650e79fd258af844d4b6ce972`.

For anything with the signed file, the full checksum and the phone must be
named. Option B of P-16 needs more: § 9.4.

## 6. Session A: widgets and privacy

For every procedure from here on, § 4 applies as well: how to start, when to
stop, what may be written down, how to put things back. A procedure names
only what comes on top.

**Recommended first.** It needs no personal data, changes nothing that
matters on the phone, and includes the only privacy check. About 35 minutes,
plus 20 to set up and clean up. Phone: the owner's OnePlus (§ 2).

**Made-up data for A, B and C:** a rolling Arc with Water (8 glasses) and at
least four other habits, one of them named with 40 letters, the most
allowed; Water at 3 of 8; one Journal entry with the text "QA journal"; a
Weekly Focus.

### P-01: Arc Progress widget

**Run on 2 January 2027: PASS**, with two differences from the steps
([results](PHASE_13I_QUALIFICATION.md#182-p-01-arc-progress)).

- **The preview isn't whole.** OxygenOS shows NextRep's icon instead of our
  preview, and cuts the description to one line. No row asks for it.
- **Step 6, "with the app closed", wasn't seen.** The app was always still
  running in the background, and it may not be stopped for the test.

| | |
|---|---|
| Purpose | the widget can be placed, resized and trusted on the OxygenOS home screen |
| Rows | RO1 [phone]; optional E2-G2 |
| Needs | session A; QA build; made-up data; an empty home-screen page |

| Step | Expected |
|---|---|
| 1. Long-press the home screen, open the widget list, find NextRep QA | two entries. Arc Progress: "Your Arc day and today's habits done. Tap to open NextRep."; its preview is whole |
| 2. Place it at 2×1 | today's date, the day of the Arc, habits done. Nothing cut off |
| 3. Resize to 4×1, 2×2, 4×2, then back to 2×1 | each size shows the date and the count; no blank card, no cut line |
| 4. Place a second one in another size | both show the same numbers |
| 5. In the QA app, complete a habit; go home | both widgets show the new count |
| 6. Tap a widget with the app closed, then with it open | NextRep QA opens as from its icon |
| 7. Read everything on every size | no habit name, Journal text, XP or streak |
| 8. Remove one; then the other | the remaining one still updates; afterwards no QA widget is left |

- **Out of date:** seen in P-09. The phone's clock is never changed for it.
- **Fails if** a date is missing, a count is wrong after the app was left, a
  size is blank, or private text shows. Private text also stops the session.
- **Evidence:** one cropped picture per size; the list entry in words.
- **Known, accepted:** at 2×1 with 2× text and Larger display, the habit count
  is only spoken, not shown (E2-G2).

### P-02: NextRep Water widget and Open Water

**Run on 2 January 2027: FAIL on one point, the button's size at 2×2 and
4×2. All else passed** ([results](PHASE_13I_QUALIFICATION.md#183-p-02-nextrep-water)).

Learned, for a repeat:

- **One backup before and after each tap**, not one for the whole procedure.
  A single pair can't tell a tap's change from one made in the app.
- **Measure the button.** OxygenOS draws widgets two rows high smaller than
  NextRep made them.
- **Step 9 was wrong.** Switching Water off counts from tomorrow, so today's
  widget rightly keeps its button. The "no Water today" widget needs midnight
  (P-09).
- **Step 5:** taps that land after the app has opened touch the page and stop
  its scrolling. Count the requests Android logs, not only where the page
  stops.
- At 2×1 there is no button. Use 4×1 and 2×2 for the taps.
- OxygenOS: hold the widget and drag its corner to resize. Pressing Home twice
  jumps to the first page.

| | |
|---|---|
| Purpose | the widget shows today's Water, and its button only ever navigates |
| Rows | RO1 [phone], REL-OW-PHONE; optional E3-G2 [phone], Q14 [phone] |
| Needs | session A; QA build; made-up data, Water at 3 of 8 |

Before step 3 and after step 11, write down Water, total XP and the number of
achievements from the app's own screens, and export a QA backup. **Comparing
the two backups shows whether anything was written.**

| Step | Expected |
|---|---|
| 1. Find it in the widget list | "Today's Water at a glance. Open Water takes you to it in NextRep."; its preview is whole |
| 2. Place at 2×1, resize to 4×1, 2×2, 4×2, add a second | the date and 3 / 8 always show. **Open Water** is whole, or absent where there is no room, never cut |
| 3. App closed: tap **Open Water** | Today opens, scrolled to the Water card |
| 4. App open on Journal: tap it | the same |
| 5. Tap it ten times quickly | Today at the Water card; nothing else |
| 6. Tap the widget beside the button | NextRep QA opens as from its icon |
| 7. Open a habit, change its name, don't save; go home, tap **Open Water** | the editor is still there with the change. Nothing saved, nothing lost |
| 8. Cancel, go home, tap again | Today at the Water card |
| 9. Switch Water off in the habits list; look at the widget, tap it | no button; NextRep QA opens; Water stays off. Switch it on again |
| 10. Log up to 8 of 8 **in the app**; go home | goal reached; the button still shows and only navigates. Undo back to 3 |
| 11. Look for any way to add a glass from the home screen | there is none |

- **Fails if** Water, XP or achievements differ by anything not done in the
  app. Any write from the widget stops the session.
- **Evidence:** the two sets of numbers, the backup comparison, one cropped
  picture per size.

### P-03: lock screen and hub privacy

**Run on 2 January 2027: PASS**
([results](PHASE_13I_QUALIFICATION.md#184-p-03-the-locked-phone)).

**High priority.** We advise running it before publication instead of
accepting NOT RUN. 13H passed it with a different widget build, and never
looked at the always-on display.

| | |
|---|---|
| Purpose | neither widget can be put on, or show anything on, a locked phone |
| Rows | RO5 [phone], REL-OW-LOCKSCREEN (with Q13's privacy half) |
| Needs | session A; QA build; both widgets on the home screen |

**The owner locks and unlocks the phone.** Nobody asks for, sees or records a
PIN, pattern or fingerprint, and the phone's security isn't weakened.

| Step | Expected |
|---|---|
| 1. Hold the home screen, open wallpaper and style, go to the lock screen, **Add widget**; scroll to the end and search "NextRep" | no NextRep entry. Leave with **Discard** |
| 2. The same for the always-on display, if it takes widgets | no NextRep entry |
| 3. Any other place that takes widgets: the Shelf, a hub, a charging or standby screen | no NextRep entry, or written down as "this phone has none" |
| 4. Owner locks the phone, wakes it, doesn't unlock | nothing from either widget |
| 5. Always-on display showing, if it is in use | nothing from either widget |
| 6. Swipe every way the lock screen allows, without unlocking | no widget, no count, no way into NextRep |
| 7. Unlock | the home-screen widgets are as before |

- **PASS** only if both widgets are absent everywhere that exists.
- **If a place offers one:** don't place it. Stop, describe what would be
  visible and to whom. A different look by OxygenOS is not by itself a pass.
  A *notification* is a separate matter and follows the phone's own setting.
- **Evidence:** in words only, because these lists name the owner's other
  apps. No picture of the lock screen.

## 7. Session B: accessibility, Focus Guard, sound

About 1 hour 50 minutes hands-on, plus 20 to set up and clean up; Focus Guard
may need up to 2 hours of waiting. Phone: the OnePlus. Needs its own
authorization, and a yes to each setting of § 4.

**Order that saves time:** start P-07's wait, do P-06 and P-12 to P-14
meanwhile without opening the apps it measures, then P-04 and P-05 together
so TalkBack is switched once. P-07 needs the QA app *closed* while it waits,
so do the other checks before or after that part.

### P-04: TalkBack

`NOT RUN — awaiting owner authorization`

| | |
|---|---|
| Purpose | NextRep can be used without seeing it |
| Rows | **P-04a, the app:** U-2, no clause for NOT RUN; optional 13H-UI-02, 13H-UI-06, 13H-UI-07, WF-A17 [device]. **P-04b, the widgets:** RO9 [phone], can be accepted |
| Needs | session B; QA build; completion sounds **off**; someone who listens. A tester who uses TalkBack daily would tell more |

**P-04a.** On each screen: swipe right from the top to the end, then touch
around, then double-tap one control.

| Screen | Also |
|---|---|
| Today | complete a habit and Undo it; Water up and down; the Weekly Focus line |
| Weekly Focus: choose, replace, clear | the choices read as one group |
| Journey: Path and Calendar | the switch says which one is on |
| Weekly Review, then a past week | |
| Insights | every number has its label |
| Journal | write, save, reopen |
| History, Arc History | |
| Settings, and one "About …" help | the title is spoken; afterwards focus returns to the button |
| Reminders: the time picker, in portrait and landscape | hour and minute can be set |
| Habit setup, Sound & Feedback, Focus Guard | |
| Pause, Resume, Restart, Delete | open each and **cancel** |
| **The A11Y-1 sequence:** Path, Calendar, then type in the Journal; then type a bedtime | every screen is still spoken afterwards |
| Reduced motion on, then Today and Journey again | the same speech |

**Expected on all:** the order makes sense; every control can be reached and
says what it is, its value and its state; headings are headings; nothing
important is said twice; a double-tap does the one thing announced; the focus
frame can be seen; nothing traps the focus.

**P-04b.** On each widget, in the states that can be reached without changing
the clock (normal, goal reached, no Arc):

| Step | Expected |
|---|---|
| Touch Arc Progress | one sentence: title, date, detail |
| Double-tap it | NextRep QA opens |
| Touch NextRep Water, then swipe to its button | "NextRep Water…", then the "Open Water in NextRep" action |
| Double-tap the button | Today at the Water card; nothing logged |

- **Fails if** a control can't be reached, is silent or misleading, or a
  double-tap does something else. A screen that can't be used stops the
  session.
- **Evidence:** the spoken order written down for each screen. No sound
  recording of the room.
- **Restore:** TalkBack off, as agreed in § 4.

### P-05: TalkBack and completion sounds

`NOT RUN — awaiting owner authorization`

| | |
|---|---|
| Purpose | the sound doesn't cut the spoken confirmation (ARC_CONTROL_SPEC § 8.5) |
| Rows | U-1, no clause for NOT RUN |
| Needs | session B, right after P-04; completion sounds **on**; ringer on, Do Not Disturb off; a person listening |

| Step | Expected, **as heard** |
|---|---|
| 1. Double-tap to complete a habit; repeat with four others, more than 3 seconds apart | each time one sound, and the whole spoken confirmation |
| 2. Undo one, complete it again within 3 seconds | no second sound; the speech is complete |
| 3. Complete the last habit: a Perfect Day | the Perfect Day sound once, not two sounds; the announcement is understandable |
| 4. Phone on silent, complete one | no sound; the speech as TalkBack's own volume allows |

- **Fails if** words are lost or can't be understood, or a sound repeats.
  Speech that gets quieter but stays clear is a note, not a failure.
- **Evidence:** the listener's words for each step. A playback log is extra.
- **Restore:** TalkBack, volumes and ringer mode as written down.

### P-06: text size, display size, landscape, reduced motion

`NOT RUN — awaiting owner authorization`

| | |
|---|---|
| Purpose | nothing essential is cut off or out of reach at the sizes people use |
| Rows | 13H-RC-36, no clause for NOT RUN; optional 13H-UI-08, 13H-JRN-03, 13H-13G-01, X8 [device], X9 [device] |
| Needs | session B; QA build; a yes to each display setting |

| Setting, one at a time | Look at |
|---|---|
| Normal, portrait and landscape | all screens below, as the starting point |
| Text about 1.3× | Today, Journey, both widgets |
| **Text 2×** | every screen below |
| **Text 2× and the largest display size** | every screen below |
| Bold text (optional row) | Today, Journey, Settings |
| **Landscape, normal and 2× text** | Journey: header on the left, the path at full height on the right |
| **Reduced motion** | Today, Journey, a completion |

Screens: Today; Journey, Path and Calendar with its switch; the Weekly Focus
choice; the time picker; Settings; the habit editor and habit setup; the
Pause, Restart and Delete questions; both widgets.

**Expected:** text can be read and scrolled to; no word broken in the middle
("Calendar" in the switch stays on one line); every button can be reached and
tapped; where the clock face doesn't fit, the time picker shows two fields;
questions show both answers; with reduced motion nothing slides or flies.

- **Fails if** an essential word or button is cut off or unreachable.
- **Evidence:** cropped pictures of the QA app.
- **Restore:** after *each* row, not at the end. Display size last, because
  OxygenOS may rearrange the home screen; the owner checks their icons.

### P-07: Focus Guard, live

`NOT RUN — awaiting owner authorization`

| | |
|---|---|
| Purpose | on a real phone it measures, checks by itself, and reminds once |
| Rows | 13H-RC-37, no clause for NOT RUN |
| Needs | session B; QA build; notifications allowed for it; Usage Access, **switched on by the owner for NextRep QA only** |

**The late check is accepted; this check isn't.** On 1 January 2027 the owner
accepted that Android can delay Focus Guard's reminder
([record](PHASE_13I_RISKS.md#focus-guards-late-check-accepted-1-january-2027)).
That doesn't excuse a reminder that never comes, comes twice, or a lost
setting.

**Privacy:** the measured app is one of the phone's own, such as Clock, used
only for the test. Nobody opens the phone's usage statistics for other apps.

| Step | Expected |
|---|---|
| 1. Open Focus Guard before access is given | it explains what is missing; it can't be switched on |
| 2. Its button opens the Usage Access page; the owner allows NextRep QA | back in the app, access shows as given |
| 3. Choose Clock only; daily budget 1 minute; switch on | "On"; exactly one app listed |
| 4. Use Clock for 3 minutes, go home, **leave NextRep QA closed** | |
| 5. Wait, at most 60 minutes, without forcing anything | one reminder that names the 1-minute budget. **Write down when the check was due and when it came** |
| 6. Nothing after 60 minutes: open NextRep QA, wait 5 minutes | the reminder comes |
| 7. Use Clock again; wait for one more check, at most 40 minutes, opening the app at the end if needed | **no second reminder today** |
| 8. The owner switches Usage Access off | "On, but paused: Usage Access is off." |
| 9. Access on again | it goes on; app and budget are still there; still no second reminder today |
| 10. Pause the Arc, look at Focus Guard, resume | the settings are kept; what it says while paused is written down |
| 11. Switch Focus Guard off | no check is waiting any more |

| Seen | Verdict |
|---|---|
| By itself, within 60 minutes | PASS; write down the delay |
| Only after opening the app (step 6) | PASS with the accepted delay. "On time while closed" was **not** shown |
| Never, or not within 5 minutes of opening plus one more check | **FAIL**, not "late" |
| Twice in a day; an app that wasn't chosen counted; settings lost; anything blocked | **FAIL**, and stop |

- **Never:** change Android's scheduling, force the job, or exempt the app
  from battery saving to get a pass.
- **Cleanup:** Focus Guard off, app list empty, **Usage Access off for
  NextRep QA**, by the owner on Android's own page.

### P-12: motion and celebrations (optional)

`NOT RUN — awaiting owner authorization`

| | |
|---|---|
| Purpose | the approved design feels pleasant on a real screen |
| Rows | none; blocks nothing |
| Needs | session B; QA build |

Do and watch: complete a habit, the colour wash and rising XP; a milestone; a
Perfect Day; choose a Weekly Focus; move between tabs, Path and Calendar;
scroll Today and Journey. Then the same with reduced motion.

**Expected:** smooth, readable, prompt; each celebration once; calm
alternatives with reduced motion. **Fails if** something repeats, stutters
visibly every time, or hides what it celebrates. **Restore** the animation
scales. **Record** the owner's impression in their
own words. A wish is noted for a later version; no redesign follows from
this check.

### P-13: Perfect Day sound and wired headphones

`NOT RUN — awaiting owner authorization`

| | |
|---|---|
| Purpose | the sounds are really heard, and only when they should be |
| Rows | **P-13a** 13H-12I-05; **P-13b** U-4 (wired headphones); neither has a clause for NOT RUN. Optional: AC N5 [device], U-4 (1 s cutoff), U-4 (OxygenOS sound / loudness), U-8 (sound start) |
| Needs | session B; QA build; a person listening. **Low volume first**, before headphones are put on. P-13b needs wired headphones that fit the phone, or its adapter |

| Step | Expected, **as heard** |
|---|---|
| 1. Complete a habit | the chosen sound, once |
| **2. (a)** Complete all habits but one; complete the last | the **Perfect Day sound**, once, instead of the habit sound |
| 3. Undo the last one, wait 5 seconds, complete it again | the habit sound, not a second Perfect Day sound |
| 4. Leave the app right after a completion; come back | nothing late |
| 5. Silent; vibrate; Do Not Disturb | no sound in any of them |
| **6. (b)** Plug in wired headphones; complete a habit | heard in the headphones, comfortable volume |
| 7. Play music in them; complete another | both heard; the music isn't stopped or lowered |

- **No wired headphones: P-13b stays NOT RUN.** The speaker and Bluetooth
  don't count for it. Nothing is bought without the owner.
- **Fails if** the Perfect Day sound is missing, doubled or late, or anything
  sounds in step 5.
- **Evidence:** what was heard, step by step.
- **Restore:** volumes, ringer mode, Do Not Disturb; sound choice in the QA app
  doesn't matter.

### P-14: vibration (optional)

`NOT RUN — awaiting owner authorization`

| | |
|---|---|
| Purpose | a completion can be felt, and follows the phone's own setting |
| Rows | 13H-AUD-01; blocks nothing |
| Needs | session B; QA build; the phone in the hand |

1. Touch vibration on: complete a habit. One short vibration is felt.
2. Undo it; complete another. One each, never a series.
3. Touch vibration off **in Android's settings**: nothing is felt. NextRep has
   no switch of its own.
4. Put the setting back.

**Fails if** nothing is felt in 1, or anything is felt in 3. The person's
answer counts. That Android was *asked* to vibrate is no proof.

## 8. Session C: longer checks

About 55 minutes hands-on over two days. Phone: the OnePlus. Each wait has an
end; nothing watches the phone without one. The owner uses the phone as usual
in between, and may stop at any time.

**Order:** P-10, then P-08 in the day, P-09 overnight, P-11 from that morning.

### P-08: battery modes and reminders

`NOT RUN — awaiting owner authorization`

| | |
|---|---|
| Purpose | **P-08a:** widgets stay right in each OxygenOS battery mode. **P-08b (optional):** what reminders do while NextRep is closed |
| Rows | P-08a: part of Q15 [phone]. P-08b: J1–J5 [phone], 13H-13A-01, J6, R-W6 [phone]; blocks nothing |
| Needs | session C; QA build; both widgets placed; permission to change the battery mode **of NextRep QA only** |

**P-08a.** Three modes, 1 hour each: as OxygenOS sets it, optimized,
background activity restricted.

| Step | Expected |
|---|---|
| 1. Set the mode, leave the app, lock the phone for 1 hour | |
| 2. Unlock and look | the widgets show today's date and the right numbers |
| 3. Tap **Open Water** | Today at the Water card |
| 4. Read NextRep QA's own alarms, jobs and standby group | one midnight alarm for both widgets that doesn't wake the phone; no widget job, no service |

**P-08b,** during the same hours: first refuse notifications when asked (the
app says so truthfully and its button opens Android's page), then allow them.
Set a daily reminder and an evening reflection inside the hour; Hydration
Coach on. Write down the planned time, the time it arrived, and where a tap
leads.

| Seen in P-08b | Means |
|---|---|
| Some minutes late | normal: NextRep asks Android for inexact times |
| Wrong after a restart, an interruption or a force-stop, right after opening | accepted limits R-W6 and R-W11 |
| Wrong after changing the time zone | accepted limit H5; not tried here |
| A wrong plan in the app itself, a wrong text or a wrong screen | a defect: report it |

- **P-08a fails if** a widget shows a wrong number or an old date as today's,
  or if it causes background work of its own.
- **Evidence:** mode, times and numbers in a table; NextRep QA's own alarm and
  job lines only, never the phone's full list.
- **Restore:** NextRep QA's battery mode, then reminders and Hydration Coach
  off.

### P-09: midnight, restart, force-stop

`NOT RUN — awaiting owner authorization`

| | |
|---|---|
| Purpose | the widgets never pass yesterday's numbers off as today's |
| Rows | RO8 [phone]; midnight and restart also for Q15 [phone]; optional J15 |
| Needs | session C; QA build; both widgets; **a separate yes for the one restart**. The phone's clock is never changed |

**A. A real midnight**

| Step | Expected |
|---|---|
| 1. Evening: Water 3 of 8, one habit done; leave the app; write down the date shown | today's date |
| 2. First look after midnight, phone in normal use | **either** the new day with nothing done yet, **or** still yesterday's date on yesterday's numbers. Android may take up to about an hour |
| 3. Morning, before opening NextRep QA: look, and read its own alarm list | the new date; one alarm for the next midnight, which doesn't wake the phone. How late the change came, if it was seen |
| 4. Open it, go home | the same numbers as Today |

Yesterday's count under today's date is a **FAIL** and stops the session.

**B. One restart.** The owner saves their own work first and unlocks the
phone afterwards.

| Step | Expected |
|---|---|
| 1. Before: write down both widgets and the number of NextRep QA's reminders | |
| 2. Restart; unlock; don't open NextRep QA | the widgets show the right date and numbers |
| 3. Wait up to 15 minutes | the same number of reminders is back. OxygenOS has taken 10 minutes |
| 4. Tap **Open Water** | Today at the Water card; nothing logged |

**C. Force-stop of NextRep QA, on its App info page.** Read the name twice:
never the real NextRep.

| Step | Expected |
|---|---|
| 1. Force stop; go home | the widgets show their last dated content, or Android's grey icon |
| 2. Tap a widget, twice if needed | NextRep QA wakes or opens; **nothing is logged** |
| 3. Open it; go home | widgets right again, reminders back |

Reminders missing between 1 and 3 is the accepted limit R-W11. Nothing is
tried to get around a force-stop.

- **Fails if** in A, B or C a wrong count is shown as today's, anything is
  logged by a tap, or widgets or reminders don't come back after opening
  NextRep QA.
- **Evidence:** times and what the widgets said, in words or cropped pictures.
- **Restore:** auto-rotate and screen timeout are read again after the
  restart.

### P-10: speed and smoothness (optional)

`NOT RUN — awaiting owner authorization`

| | |
|---|---|
| Purpose | a few honest numbers from a real phone |
| Rows | U-8, M9 [phone], 13H-E2-01, 13H-UI-09, 13H-UI-10; blocks nothing |
| Needs | session C; QA build, minified |

| Measure | How |
|---|---|
| Opening, cold and warm | `am start -W`, one unrecorded start, then 8 each, with and without widgets |
| Open Water to the Water card | 8 taps, screen recording of the QA app only |
| Frames while scrolling Today and Journey | Android's frame timeline, 3 samples each |
| Memory | once after use |

Always beside the numbers: model, refresh rate, battery level, **QA build,
debug-signed**. They aren't emulator numbers or those of the signed file.
There is no pass mark and none is invented; a crash or a hang is a defect. Only
NextRep QA is measured, and the recording is deleted after counting. M9 in full also needs a profile
build of v1.3.0, which isn't proposed here.

### P-11: battery use of both widgets

`NOT RUN — awaiting owner authorization`

| | |
|---|---|
| Purpose | the widgets don't keep the phone awake |
| Rows | part of Q15 [phone] |
| Needs | session C; QA build; both widgets; the phone's normal battery mode; 24 hours of normal use |

| Step | Expected |
|---|---|
| 1. Write down the time, battery level and NextRep QA's line in Android's battery page | |
| 2. 24 hours of normal use; open NextRep QA at most three times | |
| 3. Read **NextRep QA's own** wake locks, alarms and jobs, and its battery line | no wake lock, job or service from the widgets; one midnight alarm, which doesn't wake the phone |

**What it can say:** whether the widgets cause background work. **What it
can't:** a percentage per widget. The phone's other use changes more than the
widgets could. The figure on Android's page is written down as Android shows
it, and no more is claimed. Nothing is added to the app to measure it.

- **Fails if** the widgets hold a wake lock, wake the phone, or run a job or
  service.
- **Evidence:** NextRep QA's own lines only. Android's battery page names the
  owner's other apps, so no picture of it.
- **Cleanup:** both widgets removed.

## 9. Session D: the signed app

These use the real file with the real name. **Authorizing a QA session
doesn't authorize anything here.**

| | |
|---|---|
| The candidate | `NextRep-v1.4.0-android.apk`, 69,149,453 bytes, SHA-256 `d6d42118673138f39d9f5422d7c1c8a24174258650e79fd258af844d4b6ce972` |
| The published v1.3.0 | `NextRep-v1.3.0-android.apk`, 68,142,073 bytes, SHA-256 `a706759703f8894c2ef33772bb7d48a04e23fb0685b0e0639ffce8997754ec7f` |
| Signer of both | `65b70cd096d1bbf2c0f50ee02f4b55974625cc4cdbead739225f0675afc8f0ba` |

Both are checked again right before use: checksum, size, signer, package,
version. They are copied to the phone by the install command only, and
nowhere else.

### 9.1 Why P-15 needs the signed file

Two records disagree:

| Record | Says |
|---|---|
| 13H-RC-31's own text, written for 13H | "full v1.4 smoke **on the qualification package**" |
| The release matrix and the plan since 13I-A | the row needs the **signed** build. For v1.2.0 and v1.3.0 this check was done with the signed file |

**We keep the stricter reading, and the row goes on blocking.** What each
build can add:

| Part of P-15 | QA build first | Counts for the row |
|---|---|---|
| Screens open, work, read well | yes, seen in sessions A and B; finds problems early | only with the signed file |
| Installed checksum, version, signer, app and widget names | no | signed file |
| First start, notification and Usage Access switches of the real app | no | signed file |
| Data still there after a restart of the app | no | signed file |

| Way to run it | Comment |
|---|---|
| **1. Fresh install on a separate phone** | that phone must hold no NextRep |
| **2. After P-16, on the same phone** | no extra install. The simplest if P-16 runs at all |
| **3. On the owner's OnePlus without P-16** | **impossible.** NextRep is installed there, so installing the candidate *is* the update |
| 4. The owner rules that 13H-RC-31's own text counts, so a QA run is enough | an interpretation to record, like the one of 30 December. The signed file would then have been tried on emulators only. We don't recommend it |

### P-15: smoke test of the signed app

`NOT RUN — awaiting owner authorization`

| | |
|---|---|
| Purpose | the file people will download works on a real phone |
| Rows | 13H-RC-31, no clause for NOT RUN; optional 13H-RC-38 |
| Needs | its own authorization naming the phone and the checksum; way 1 or 2 above |

| Step | Expected |
|---|---|
| 1. Installed file: checksum, version, signer, read from the phone | the candidate's; 1.4.0 (5) |
| 2. Name and icon; the widget list | "NextRep", "NextRep Arc Progress", "NextRep Water" |
| 3. First start | opens within normal time; no error |
| 4. Notifications: allow when asked | asked once, with its reason first |
| 5. Today: complete a habit, Undo, Water up and down | right counts and XP, nothing twice |
| 6. Weekly Focus: choose, replace, clear | Today and the Weekly Review agree |
| 7. Journey, Path and Calendar; Weekly Review; Insights; Journal; History | open and show the same data |
| 8. Settings, one help page, About | 1.4.0, Build 5 |
| 9. Both widgets; **Open Water** | as in P-01 and P-02, shortened |
| 10. Close from Recents, open again | everything still there |
| 11. Optional: **Check for updates** once | before publication: "This build is newer than the latest published release." |

On the owner's own data (after P-16 B): **look only.** No habit is completed
and no focus chosen unless the owner does it as part of their real day.
**Steps not done stay NOT RUN, and the row isn't complete without them.**
After an update, steps 3 and 4 show an updated app, not a first installation.

- **Fails if** the installed file isn't the candidate, the app doesn't open,
  data is lost or doubled, or a screen of the list can't be used.
- **Evidence:** the installed checksum and version; one line for each step.

**Cleanup, separate phone:** leave NextRep or remove it, as authorized.

### 9.2 P-16: what the owner decides (REL-P16-CONFLICT)

Four things that are easily mixed up:

| | State |
|---|---|
| The signed update on emulators | **done**, 35 of 35 (13I-D) |
| The signed update on a phone | **mandatory in the matrix, open** |
| On whose phone, with whose data | a choice. No clause names the owner's own app |
| The owner's yes before their own app is changed | always needed |

| | **A. Separate phone** | **B. The owner's own NextRep** | **C. No phone update** |
|---|---|---|---|
| Data | made up | real | — |
| If it goes wrong | nothing is lost | real data is at stake. A v1.3.0 backup exists, but going back means uninstalling first | — |
| Can it be undone? | yes | **no.** v1.3.0 can't be put over it, and v1.3.0 can't read v1.4.0's backups | — |
| 13H-RC-27, 28, 29 | settled | settled | open |
| 13H-RC-30, "on **owner data**" | **only if the owner rules that made-up data counts** | settled, if the comparison of § 9.4 is allowed | open |
| WF-A12 [device] | settled. PHASE_13F planned it on "the physical OnePlus": the same ruling should cover that | settled | open |
| P-15 | on the same phone afterwards | on the same phone afterwards, look only: it may stay incomplete | still needs a separate phone |
| Release | can go on | can go on | **NO-GO**, unless a deviation is reviewed and accepted. The rows are never marked PASS |

"Settled" means: if the check is run and passes.

**What we recommend: A.** It proves the same update with nothing at stake.
B adds one thing: real data, which made-up data can't fully stand in for.
The owner can also choose A now and update their own phone after publication,
like any user.

### P-16: the signed update from v1.3.0

`NOT RUN — awaiting owner authorization`

| | |
|---|---|
| Purpose | an installed v1.3.0 becomes v1.4.0 and keeps everything |
| Rows | 13H-RC-27, 13H-RC-28, 13H-RC-29, 13H-RC-30, WF-A12 [device]; no clause for NOT RUN |
| Needs | its own authorization (§ 5); option A or B |

### 9.3 Option A, step by step

| Step | Expected |
|---|---|
| 1. The owner names the phone and confirms that nothing on it needs keeping for NextRep | no NextRep installed |
| 2. Check both files on the Mac | the values above |
| 3. Install the published v1.3.0: `adb -s <DEVICE> install <published v1.3.0>` | Success. **Installed checksum, signer, first install time written down** (RC-27) |
| 4. In v1.3.0's own **Restore Backup**, restore a made-up v1.3.0 backup written for that day (the script of 13I-D makes one; **never v1.4.0**). Then by hand: today's entries, a reflection, reminders, Hydration Coach, Focus Guard, a sound | three Arcs, one running, with history |
| 5. Close and open it once; write down the before-list below | |
| 6. **Export a backup in v1.3.0**; copy it off the phone; checksum both copies (RC-28) | format 4; equal |
| 7. Update: `adb -s <DEVICE> install -r <signed candidate>` (RC-29) | Success. No other flag |
| 8. Before opening: installed checksum, version, signer, first install time | the candidate's; 1.4.0 (5); signer and first install time unchanged |
| 9. Open it; write down the after-list (RC-30) | no welcome screen; everything there |
| 10. Weekly Focus: empty at first; choose one, close, open (WF-A12) | kept; nothing else changed |
| 11. Export again; compare with step 6, leaving out what format 5 adds | format 5; every old record the same |
| 12. Go on with P-15 | |
| 13. Clean up as authorized | |

**Before and after, compared one by one**

| Before (v1.3.0) | After (v1.4.0) |
|---|---|
| package, version, signer, first install time | same package, signer and first install time; 1.4.0 (5) |
| Arc: kind, start, day, state | the same |
| habits, their order, goals, on or off | the same |
| today's progress; Undo | the same; Undo works |
| XP, level, achievements | the same |
| Journal and history: number of entries, one chosen date | the same |
| reminders, Hydration Coach, Focus Guard, sound | the same; the next reminder is planned |
| — | Weekly Focus empty; both widgets can be added |
| — | still right after closing and opening |

**What can be seen on a phone.** Neither phone is rooted and the release app
doesn't open its database to others, so the database can't be read. The proof
is the comparison of two backups and of the screens. The version of the
database and a row-by-row comparison come from the emulators (13I-D), and the
record must say so.

### 9.4 Option B: what must be true first

**Every line, or it doesn't start:**

1. The owner wants *this* installation updated, and says so for the named
   phone, `com.nextrep.nextrep` and the candidate's **full** SHA-256.
2. The owner knows: the database moves from version 7 to 8, one way; v1.3.0
   can't be installed over it; v1.3.0 can't read a v1.4.0 backup; going back
   means uninstalling, installing v1.3.0 and restoring the backup below,
   without anything logged since.
3. Installed now: v1.3.0 (4), the permanent signer, its first install time.
4. Battery at least half full or charging, and at least 500 MB free (our
   margin, not a rule from a clause).
5. NextRep opened once *before* the backup. If it wasn't used for a while,
   v1.3.0 itself adds achievements and plans reminders on opening, and that
   mustn't be mistaken for the update.
6. **The owner** exports a fresh backup in v1.3.0. It is copied to a place the
   owner chooses, read-only. Both copies have the same checksum. The owner
   keeps the original.
7. The backup is shown to be readable. For v1.3.0 a script printed only
   counts and "valid". **That script reads personal data, so it needs its own
   yes.** Without it, the owner looks at v1.4.0's restore preview later, or
   the point stays open.
8. The owner also decides on step 11 of § 9.3: a script that compares both
   backups and prints **only counts and "same" or "different"**. Without it,
   13H-RC-30's preservation check rests on the screens alone and is recorded
   that way.

Then §§ 9.3 steps 7 to 11, with these differences: the owner reads their own
screens and says "same" or "different"; no picture of real data is kept;
nothing is logged or changed for the test; in step 10 the focus is the
owner's own choice, or that part stays open. If OxygenOS shows its own
"clean up" page after the install, only **Close** is tapped.

### 9.5 If the update fails

**Stop. Don't try again at once.**

| Never | Because |
|---|---|
| uninstall, or clear the app's data | it deletes everything not in the backup |
| a downgrade flag | it can damage the data |
| edit the database | it destroys the evidence |
| restore a backup over what is there | only with the owner's explicit yes |
| install again and again | the cause must be known first |

1. Write down the exact message, the time and what the screen shows.
2. Find out which part failed:
   - **Android refused the file:** v1.3.0 is still installed and untouched.
     Check its version and that it opens.
   - **Installed, but v1.4.0 doesn't open or shows wrong data:** the
     migration or the app. Close it, and leave it closed.
3. Check that both copies of the backup are still there, with the same
   checksum.
4. Report. What happens next is decided with the evidence, by the owner,
   after an independent review.

**A backup isn't a guaranteed way back.** It restores what was in it into an
app that can read it. It doesn't undo an update.

## 10. Recommended order

| | When | Why |
|---|---|---|
| 1 | **Session A** | done, 2 January 2027 |
| 2 | Session B | the most mandatory rows without a way out |
| 3 | Session C | long waits; only worth starting when A and B are clean |
| 4 | **Session D** | the signed file, and the only step that can't be undone if it is the owner's own app |

Session D on a *separate* phone doesn't depend on the others and can run at
any time. On the owner's own app it comes last.

A problem in A or B that needs a fix in the app voids the candidate. That is
the other reason to start there: it is found before the update, not after.
