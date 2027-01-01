# Phase 13I: H5, R-W6 and R-W11 decision records

**Status: decided.** H5 and R-W11 are accepted limitations (28 December
2026). R-W6 is corrected, and what remains of it is accepted (30 December
2026): see the record below. Focus Guard's late background check is accepted
(1 January 2027): [record](#focus-guards-late-check-accepted-1-january-2027). After that comes the 13I-A investigation as
reviewed, when nothing was implemented.

## R-W6 acceptance record (30 December 2026)

> R-W6 — Original avoidable cancel-all reconciliation gap corrected. The
> remaining non-atomic mixed-plan, missing, duplicate and
> obsolete-reminder limitations, Android plugin-list/reboot limitation and
> iOS delivered-notification cancellation limitation are accepted for
> v1.4.0 as documented, subject to final mandatory release qualification.

| | |
|---|---|
| **Original defect** | the first re-plan of a process cancelled every reminder, then scheduled the new ones. Killed in between, NextRep had no reminder at all until it was opened. The 13I-A measurements below stay as recorded |
| **Approved correction** | schedule first, then cancel only what is obsolete (13I-B). Unchanged since the 13I-B review |
| **What remains** | it isn't atomic. An interruption leaves a mix of two plans until NextRep is next opened. Measured at each single interruption point, the worst cases are: next day 5 repeated, 7 missing, 7 obsolete; a week later 7, 49 and 49; zone changed 61 missing, 63 obsolete; paused up to 56 obsolete; Arc ended or deleted, or reminders off, up to 63 obsolete. These are counts of reminders left behind **by one interruption at the worst moment**, not a rate or a daily loss |
| **Two related limits** | Android: the reminder plugin's saved list can lag behind the real alarms, and a reboot re-arms from that list. iOS: cancelling an id also removes its delivered notification |
| **What the acceptance covers** | those limits, for v1.4.0 |
| **What it doesn't** | the reminder checks on the signed candidate are still owed, and no redesign of the scheduler is authorized |
| **Possible later** | an atomic plan switch, or ids that belong to a date; neither is planned |

## The 13I-A investigation

Configuration assessed: Arc Progress plus "Open Water", no logging from a
widget. Emulators only, synthetic data. Raw records:
`~/nextrep-qualification/13i/04-reminder-risk-investigation/`.

## Summary

| Record | What can happen | Does removing "+1" fix it? | Recommendation | Class |
|---|---|---|---|---|
| **H5** | after a time-zone change, reminders keep the old zone's hour until NextRep is opened | no | **accept as a documented limitation**, with a release note | non-mandatory; owner decision required |
| **R-W6** | if NextRep dies in the second or so when it re-plans reminders, none fire until it is opened again | no. It removes one of two ways in | **correct before release**: one change in one file, prototyped | not a mandatory blocker by the specs' wording; correction needs your approval |
| **R-W11** | after Force stop, widgets and reminders stop working until NextRep is opened | the logging half, yes | logging half **not applicable**; the rest **accept as an Android limitation** | owner decision required |

None of the three can lose or corrupt data. No permission or component is
proposed for any of them.

**How reminders work.** NextRep plans up to 14 days of daily and
reflection reminders and 7 days of hydration checks, and hands each to
Android as a fixed moment. It re-plans ("reconciles") when it starts, when
it returns to the front, and when the Arc or a reminder setting changes.
Below, *alarms* are what Android holds and will fire; the *list* is the
reminder plugin's own copy, used only to re-arm after a reboot.

## H5 (13H-REM-1): reminders after a time-zone change

| Field | Record |
|---|---|
| **Governing requirement** | None found that is mandatory. PHASE_4 (Reminders) says reminders "survive time-zone changes (re-planned on the next reconcile)". ARC_CONTROL_SPEC records the gap and defers it to Gate 13I |
| **Release configuration** | unchanged by Open Water |
| **Original evidence** | PHASE_13H § 25.6 (13H-REM-1); the same design shipped in v1.3.0 |
| **New evidence** | table below |
| **User impact** | A traveller's 20:00 reminder rings at the old zone's 20:00: 04:30 after flying from India to Hawaii. It stays wrong until NextRep is next opened, then is right at once. If never opened, up to 14 days |
| **Data integrity** | none: no user record changes |
| **Security, privacy** | none |
| **Availability** | reminders fire, at the wrong local hour |
| **Reproduction** | set a reminder, change the zone, don't open or return to NextRep. 100% |
| **Existing recovery** | launch or resume. Not the zone change itself, and not the widget (see below) |
| **Still applicable?** | **yes** |
| **Proposed correction** | none for v1.4.0 |
| **Alternatives** | (a) While NextRep's process is alive, let the zone broadcast it already receives trigger a re-plan. No new component, but it misses the usual case, a closed app. (b) Run Dart in the background on that broadcast: that is the headless start Open Water removes. (c) Re-plan in Kotlin: a second scheduler with its own copy of the rules |
| **Architecture changes** | recommendation: none. (a) small; (b) and (c) are new recovery architecture and aren't authorized |
| **Permissions, components** | none in any case |
| **Regression risk** | recommendation: none. (a) low to medium: a second trigger racing with resume |
| **Blocking class** | **non-mandatory; documented limitation permitted.** The release waits only for your decision |
| **Recommended decision** | **Accept as a documented limitation**, add the release note, and consider (a) for v1.5 |

Proposed release note: *"After you change time zones, open NextRep once so
your reminders move to the new local time."*

**Tests** (daily reminder at 20:00, starting in India)

| Case | API | Reminder's local time before opening | After opening |
|---|---|---|---|
| Same date, app in front (Kathmandu) | 31, 36 | 20:15, after 5 s and after 20 s | 20:00 |
| Date goes back, app in front (Honolulu) | 24, 31, 36 | 04:30 | 20:00 |
| Date goes forward, app in background (Kiritimati) | 24, 31, 36 | 04:30 | 20:00 |
| Date goes back, app in background (Honolulu) | 31, 36 | 04:30 | 20:00 |
| App closed (Honolulu) | 24, 31, 36 | 04:30 | 20:00 |
| Reminder actually delivered while in Honolulu | 24, 31, 36 | arrived for its 04:30 slot | — |
| Zone change, then reboot, not opened | 24, 31, 36 | 11:30 (Honolulu to India): the reboot re-arms the old moment | 20:00 |
| Daylight saving (New York, 14 March 2027) | 31, 36 | no zone change: all 14 days planned at 20:00 local, before and after the change | — |
| One tap on the 13H "+1", app closed | 31, 36 | 20:15, then 20:00 after the tap | — |

**The brief's questions**

1. *Zone and time handling:* each reminder is a fixed moment. Android
   doesn't move it when the zone changes.
2. *Native triggers:* the Arc Progress provider receives the zone and
   clock broadcasts, even when NextRep is closed. It only redraws, in
   Kotlin.
3. *Flutter triggers:* launch and resume. A zone change with the app in
   front is not a resume.
4. *Other re-plans:* a reminder setting or Arc change, pause, restart,
   and today a "+1" tap.
5. *Boot:* the plugin re-arms the same fixed moments from its list. It
   doesn't re-plan.
6. *Widget publishing:* separate from reminders, and it never re-plans.
7. *Focus Guard:* its periodic check isn't tied to a local hour. Not
   affected.
8. *Removing "+1":* removes one accidental way to repair the times. H5
   becomes slightly longer-lived for someone who only uses the widget.
9. *Fix with an existing mechanism:* only partly, alternative (a).
10. *New component, worker, receiver or state:* not for (a). A full fix
    needs background Dart or a native planner.

## R-W6: reminders lost if re-planning is interrupted

| Field | Record |
|---|---|
| **Governing requirement** | ANDROID_WIDGET_SPEC C8 and R-W6; W31, W59, RR17, Q12. The spec permits an old, new or **empty** plan, never a corrupt one, and requires the owner to accept or reject the risk again at Gate 13I. PHASE_13E1 E14 names a scheduler that doesn't cancel first as the owner's option |
| **Release configuration** | the widget path is removed; the app's own cold start stays |
| **Original evidence** | 13E1 K7; 13H W59: 0 alarms after every kill, API 34 and 36, 3 runs each; recovery only by opening the app |
| **New evidence** | tables below |
| **User impact** | No daily, reflection or hydration reminder until NextRep is next opened. Nothing tells the user. Unlikely each time, but the people most affected are those who rely on a reminder to open the app |
| **Data integrity** | none: no user record changes, the list is never corrupt |
| **Security, privacy** | none |
| **Availability** | reminders silently absent, with no upper time limit |
| **Reproduction** | NextRep's process ends (memory pressure, a crash, Force stop, battery removal) between "cancel everything" and the last "schedule" of its first re-plan after a cold start |
| **Existing recovery** | launch or resume. **A reboot is not dependable:** it re-arms only the saved list. All 50 came back after a kill before the first "schedule", but only 18 to 25 of 50 to 56 after a kill halfway. A widget redraw doesn't help |
| **Still applicable?** | **yes.** Every cold start of the app opens the window. Removing "+1" removes one way in, and also one way out |
| **Proposed correction** | On the first re-plan of a process, **schedule first, then cancel only what is no longer planned**. `local_notification_scheduler.dart` only, about ten lines. Android replaces an alarm that has the same id, so there is no moment without reminders |
| **Alternatives** | (a) Accept as documented, as in v1.3.0. (b) Shorten the window: still leaves one. (c) A watchdog, worker or stored recovery state: new architecture, not authorized and not needed |
| **Architecture changes** | none: same plugin, same calls, different order |
| **Permissions, components** | none |
| **Regression risk** | low to medium: it touches how every reminder is scheduled. Needed: unit tests for order, stale removal and failure midway; the serialization suite; a repeat of these cases on API 24–36 |
| **Blocking class** | **correct before release (recommended).** Not a mandatory unresolved blocker: the spec lets you accept it |
| **Recommended decision** | **Approve the correction for checkpoint 13I-B.** If you decline, it must be accepted explicitly as a known limitation |

**Killed during a cold start** (alarms Android still holds; 56 before; 50 to 56 in the reboot runs)

| Killed | API | Current order | Reordered prototype |
|---|---|---|---|
| Before the first "schedule" | 24, 31, 36 | **0**, still 0 after 15 s (2 runs each) | all kept (3 runs each) |
| Halfway | 24, 31, 36 | **half**: 28 of 56 (2 runs each) | all kept (4 runs each) |
| Before removing old ones | 24, 31, 36 | — | all kept (3 runs each) |
| Before the first "schedule", then reboot | 24, 31, 36 | 0, then all 50 back | not run |
| Halfway, then reboot | 24, 31, 36 | half, then only **22, 18 and 25** back | all kept, all back (1 run each) |
| Next opening, every run | 24, 31, 36 | plan restored | plan restored |

One "next opening" read showed 49 of 50 because it was taken while NextRep
was still scheduling.

A reminder type switched off while NextRep was closed was still removed at
the next opening (56 to 42) in both versions.

**How long the window is.** 0.2 to 0.9 s on API 24, 0.4 to 2.4 s on API 31, 0.6 to 2.2 s on API 36
(10 cold starts each, on a busy Mac with a fault build; not a phone
figure). How often Android ends NextRep inside it is **not known**.

**Limits of the reordered version**, so you can judge it fairly:

- Kills were one process death at three chosen points, not every
  possible moment, and only `kill`-type deaths. A power cut wasn't tested.
- Ids are assigned by position in the plan. If NextRep dies halfway on a
  later day than the last plan, the not-yet-replaced ids still hold the
  old plan, so one day can get its reminder twice until the next opening.
  That is by reasoning, not observed. Today's order gives none instead.
- It is a prototype in a throwaway build. It passed all 33
  interrupted runs on three emulators, not a qualification.

## R-W11: Force stop

| Field | Record |
|---|---|
| **Governing requirement** | ANDROID_WIDGET_SPEC § 6.8, W58, RR16, R-W11: re-confirmed by the owner at Gate 13I as a condition for *interactive logging*. For the read-only widgets: RO8 |
| **Release configuration** | no "+1", so no tap can write. The button and body only open NextRep |
| **Original evidence** | 13E1 § 30, 13H § 12 (W58 by token, API 24–36), and the phone: a "+1" after Force stop wrote nothing and the launcher opened the app |
| **New evidence** | table below |
| **User impact** | After Force stop, widgets on Android 7 and 12 keep the last known day, with its date, until NextRep is opened. Reminders stop until then or a reboot. On Android 16 the widgets turn into grey icons, and it takes two taps to open NextRep |
| **Data integrity** | none: opening from the widget changed nothing in the database |
| **Security, privacy** | none. Force stop is never treated as a protection |
| **Availability** | widgets and reminders paused by the user's own action |
| **Reproduction** | Settings › Apps › NextRep › Force stop |
| **Existing recovery** | opening NextRep restores alarms, the midnight refresh and both widgets. A reboot also re-armed the reminders without opening NextRep, on all three versions |
| **Still applicable?** | logging half **no**, once an audit proves the receiver is gone. The rest **yes** |
| **Proposed correction** | none. Working around Force stop isn't allowed and won't be attempted |
| **Alternatives** | none worth offering |
| **Architecture changes; permissions, components** | none; none |
| **Regression risk** | none |
| **Blocking class** | logging half: **not applicable to the selected configuration**, RR16 stays FAIL in the record. The rest: **documented limitation permitted** |
| **Recommended decision** | **Accept as an Android limitation**, with the release note |

Proposed release note: *"If you force-stop NextRep, its reminders and
widgets pause until you open it again. That is how Android works."*

| After Force stop | API 24, 31 | API 36 |
|---|---|---|
| NextRep's alarms | all removed | all removed |
| Tap on the widget body | opens NextRep; database unchanged | first tap: Android redraws both widgets and tells NextRep to re-arm its reminders, but NextRep doesn't open. Second tap: opens NextRep. Database unchanged |
| Widget after the date changes | keeps the last day, with its date | Android replaces the content with a grey icon: no day or data shown |
| Opening NextRep | alarms and both widgets restored | the same |
| Reboot without opening | reminders re-armed | the same |

**Old "+1" buttons after the update.** A v1.3.0 user has no widget, so no
old "+1" exists on a released phone. A test phone that ran a 13E3–13H
build could still show one: its target receiver no longer exists in the
new version, so Android has nothing to deliver to. This must be proven on
the implemented build (proposal § 7).

**A correction to our own spec.** ANDROID_WIDGET_SPEC § 6.8 and R-W11 say
that on API 36 a widget does nothing after Force stop until NextRep is
opened. That holds for a held PendingIntent, which is what was tested
then. A real tap on the hidden widget wakes NextRep, as above. Nothing is
written, and no "+1" can be sent by that tap. The spec should be corrected
in checkpoint 13I-B.

Open Water's own button isn't built. The body tap tested here uses the
same kind of PendingIntent, so the same result is expected, not proven.

## A11Y-1: a Flutter accessibility error behind the keyboard (found 30 December 2026)

**Verdict: CLOSED, narrow framework workaround qualified** (31 December
2026). The defect is Flutter's. NextRep no longer does what set it off in
every way we know. The defect itself stays until NextRep moves to a Flutter
version with the fix.

**This replaces our first record, which was wrong.** We had said that the
error comes when Insights opens. It doesn't. The test framework keeps an
error and prints it only when the test ends, and Insights was simply the last
screen. Traced as it happens, it comes about ten seconds earlier, when the
keyboard slides in over the bedtime picker.

### What happens

| | |
|---|---|
| **Error** | "Null check operator used on a null value", in `_RenderObjectSemantics._buildSemanticsSubtree` (`rendering/object.dart:6271`), called from `PipelineOwner.flushSemantics` (line 1636). On the calendar also from `_produceSemanticsNode` |
| **Class** | **C, a Flutter defect**, set off by the way NextRep rebuilt a hidden screen |
| **When** | a screen reader or another accessibility service is on, Journey has been opened, and the keyboard then opens over another tab or a dialog there |
| **Why** | every visited tab stays alive. The keyboard makes all of them shorter, so Journey, hidden, built all its days again. Flutter then used an out-of-date note of where those hidden days sit in the accessibility tree |
| **Does NextRep close?** | no. Flutter catches the error after the frame is drawn. The process, the screen, taps and Back keep working |
| **What a screen reader loses** | that update of the accessibility tree isn't sent, so it can lag behind the screen until the next change |
| **Data** | none involved |

### Since when, and who fixes it

- **v1.3.0 has it too**, with the same Flutter (3.47.5). In the same test,
  the published source failed 17 of 245 times with the path and 110 of 207
  with the calendar; `main` 12 of 219 and 94 of 186.
- Reported to Flutter by others as
  [flutter#195316](https://github.com/flutter/flutter/issues/195316) and
  fixed by [flutter#192724](https://github.com/flutter/flutter/pull/192724)
  on 24 November 2026. The fix is in Flutter's beta, not in its stable
  version.
- Flutter's own test for the fix fails on our version. With only that fix
  added to a private copy of our version, it passes, and NextRep's unchanged
  source no longer fails (0 of 165).

### The correction

Journey's path, its calendar and the frame around them are built again for a
new width, text size, theme or data, and no longer for a new height. Three
files, no change in looks, wording, motion or labels
([PHASE_13I_CHANGES.md § 5](PHASE_13I_CHANGES.md#5-before-signing-a11y-1)).
Flutter wasn't changed, upgraded or patched, no error is caught or hidden,
and nothing was removed from the accessibility tree.

### Evidence

Attempts, not proof that it can never happen. The computer tests slide the
keyboard over every scroll position they try; "before" is the accepted source
`99d5a3c`.

Failures of attempts:

| Where | Before | After |
|---|---|---|
| Computer: journal, after Journey's path | 19 of 228 | 0 of 235 |
| Computer: bedtime picker, after the path | 7 of 131 | 0 of 144 |
| Computer: bedtime picker, typing and OK | 6 of 102 | 0 of 187 |
| Computer: journal, after the calendar | 84 of 157 | 0 of 369 |
| Computer: writing and saving a reflection | 7 of 130 | 0 of 201 |
| Computer: all tabs visited, in any order | 78 of 273 | 0 of 354 |
| Computer: other tabs, without Journey | 0 of 528 | 0 of 527 |
| Computer: the habits page, after Journey | 0 of 512 | 0 of 784 |
| Android 16 emulator, TalkBack on | 5 of 33 | 0 of 101 |
| Android 7 emulator, accessibility on | 6 of 134 | 0 of 190 |
| iOS simulator, whole `phase6` test, as it was | 5 of 25 | — |
| iOS simulator, whole `phase6` test, corrected (both versions of the wait) | 10 of 34 | 0 of 72 |

Our first version of the correction left the calendar out and still failed
168 of 339 times there; that is why the calendar is part of it.

### Ruled out

Each was tried and never failed: the time Insights takes to load or to slide
in, going to Insights and back again and again, restoring a backup and then
opening Insights, closing the app on Insights, a message at the bottom of the
screen, leaving Journey without a keyboard, turning the phone, and the picker
without Journey.

### What remains

- **Another hidden screen could set off the same defect.** In our sweeps
  only Journey did: Today, Journal and History without it never failed, not
  even on the old source. That is a sweep, not a proof for every screen.
- A Flutter version with the fix should be taken in a later release. That is
  a toolchain change and needs its own decision.
- TalkBack was tried on an emulator only. A phone, and VoiceOver, weren't.

### Also seen, not changed

At 2× text, the start of Journey's path is 16 pixels too short for its text
in some of the computer tests, before and after the correction alike. Those
tests use a stand-in font. With the real font it fits: measured in
checkpoint 13I-C at 320, 360, 392 and 412 dp, up to 2× and bold text, with
48 of its 112 dp to spare at 2×
([PHASE_13I_QUALIFICATION.md § 13](PHASE_13I_QUALIFICATION.md#13-checkpoint-13i-c-before-the-freeze)).
Nothing was changed for it.

## "Calendar" broken mid-word (found 31 December 2026)

Found while measuring the above; **corrected before signing** by the owner's
decision.

- **What:** in Journey's Path / Calendar switch, at 2× text on Android 7, the
  label read "Calenda / r": on a 320 dp wide phone, and in landscape on 320
  and 360 dp phones, where the switch sits in a narrow column. Nothing was
  cut off, the switch worked, and it was spoken correctly.
- **Where not:** Android 16 at the same settings, whose 2× enlarges this text
  less; every other width and text size measured. Phase 13C had corrected
  the same break at 360 dp in portrait.
- **Correction:** the label stays on one line and shrinks a little only where
  it doesn't fit. Its room, size elsewhere, colours, focus ring and spoken
  label are the same.
- **Whether v1.3.0 has it** wasn't tested.

## "Check for updates" fails on Android 7.0 (found 1 January 2027)

**OWNER ACCEPTED DOCUMENTED LIMITATION, 1 January 2027. Not fixed.** Found on
the signed candidate, which wasn't changed. The failed check stays recorded
as FAIL.

- **What:** on Android 7.0 (API 24), tapping **Check for updates** always
  ends in "Couldn't check for updates. Check your connection and try again."
  The connection is fine. On Android 7.1 and later it works.
- **Why:** GitHub's certificate, issued on 26 December 2026, comes from Let's
  Encrypt and relies on a root certificate, ISRG Root X1, that Android 7.0
  doesn't have. With exactly Android 7.0's roots, Dart's TLS refuses GitHub;
  with that one root added, it connects.
- **What it doesn't touch:** everything else in NextRep works offline, and
  nothing is sent or lost. New versions can still be installed by hand.
- **Since when:** it isn't new in v1.4.0. The published v1.3.0, with the same
  code, was run later that day on Android 7.0 and fails the same way
  ([13I-D](PHASE_13I_QUALIFICATION.md#163-what-was-seen)).
- **Our own record was wrong at first:** the network check looked only at how
  many bytes moved, and called this a pass.

- **Which devices:** the failure was seen on Android 7.0 (API 24), and the
  check worked on Android 7.1 (API 25), both on emulators. Some older 7.1
  phones may have fewer certificates and be affected too; that is possible,
  not seen.
- **What still works:** the official Releases page can be opened by hand, and
  checking an APK's signature doesn't depend on this button.

**In the release notes:** "On Android 7.0 and some older Android 7.1
installations, Check for updates may be unavailable because of system
certificate compatibility. You can still check the official NextRep GitHub
Releases page manually."

The owner chose A:

| Option | What it means |
|---|---|
| **A. Accept for v1.4.0 and say so in the release notes** (chosen) | the candidate stays as it is. People on Android 7.0 look at the releases page themselves |
| **B. Carry the missing root in NextRep** | a source change: new tests, a new freeze, two new signed builds, and the signed checks again. It helps only until GitHub changes its certificates again |

A was recommended because the cause is outside NextRep, one optional button on
one Android version is affected, and no data is involved.

Evidence: `~/nextrep-qualification/13i/checkpoint-13i-c/09-signed-candidate/UPDATE_CHECK_API24.md`.

## Focus Guard's late check (accepted 1 January 2027)

**OWNER ACCEPTED DOCUMENTED LIMITATION. Not fixed.** Android decides when
Focus Guard's background check runs, and can hold it back for a long time.

- **What:** NextRep asks Android for a check about every 15 minutes. On
  Android 7.0 it came every 15 minutes. On Android 16 one check due at 10:51
  hadn't run at 11:56; it ran when NextRep was opened. Another, due at 12:11,
  hadn't run at 12:46.
- **Is it new in v1.4.0?** No. The published v1.3.0 on the same Android 16
  image was late in the same way: due at 10:50, not run at 11:37. The check's
  code and its library are the same in both. On the owner's OnePlus the check
  waited until NextRep was opened, which was accepted for v1.3.0.
- **What a person notices:** the one reminder a day can come late, mostly
  while NextRep is closed. In the cases we saw it came after NextRep was
  opened. **We don't claim that opening always brings it at once.**
- **What isn't affected:** the apps and the budget chosen, the measured time,
  and the rest of NextRep.
- **Why it stays:** an exact time would need exact alarms, a service that
  always runs, or an exception from battery saving. Focus Guard was designed
  to do without them, and nothing was changed.
- **What is still owed:** the live check on a phone (P-07, 13H-RC-37) is
  **NOT RUN**. A late reminder can be accepted there; one that never comes,
  comes twice or counts the wrong app can't
  ([runbook](PHASE_13I_PHYSICAL_RUNBOOK.md#p-07-focus-guard-live)).

**In the release notes:** "Android’s background and battery restrictions can delay Focus Guard reminders, especially when NextRep is closed. Focus Guard is a gentle reminder, not an app blocker or a real-time enforcement tool."

Evidence: [PHASE_13I_QUALIFICATION.md § 16.7](PHASE_13I_QUALIFICATION.md#167-what-this-doesnt-show).

## Open Water is drawn smaller than 48 dp on OxygenOS (found 2 January 2027)

**Open: the owner decides.** Found by P-02; row REL-OW-PHONE is FAIL.

- **What:** ANDROID_WIDGET_SPEC § 6.10 offers the button "only where a 48 dp
  button fits unclipped". On the owner's OnePlus it is drawn 45.7 dp high at
  2×2 and 42.9 dp high at 4×2. At 4×1 it is 48.0 dp; at 2×1 it is left out.
- **Why:** NextRep makes the button exactly 48 dp high. OxygenOS then draws
  widgets two rows high at about 95 % and 89 % of their size. The button has
  no spare height to make up for it.
- **For a person:** a button up to 5 dp (under 1 mm) lower than intended, and
  90 dp wide or more. It is whole, and every single tap on it worked. Somebody with
  shaky hands may miss it more easily; a miss opens NextRep as from its icon
  and changes nothing.
- **Not the cause:** the test app. Its layout is the signed file's.

| Way | What it costs |
|---|---|
| **Accept it for v1.4.0** as a recorded deviation, and make the button taller (about 54 dp) in a later release | nothing now. **We recommend this** |
| Correct it now | a change to the app: a new freeze, a new signed candidate, and its checks again, the phone's included |

If it is accepted, whether the release notes mention it is for the owner too.
Nothing was added to them.

## The widget list on OxygenOS shows no preview (found 2 January 2027)

OxygenOS 16 shows NextRep's icon where other launchers show our preview of the
widget, and cuts the description to one line. The placed widgets are right.
No requirement depends on it, and **nothing was changed**. A later release
could add a picture for launchers that don't draw previews.

## The Phase 6 test's own failures (found 30 and 31 December 2026)

None of these is A11Y-1. Nothing the test checks was weakened.

| Failure | Seen | Cause | Now |
|---|---|---|---|
| tapped OK in the time picker and missed | 1 of 25, accepted source | the keyboard was still sliding in | the test waits until it has stood still for half a second |
| tapped "Count" in the add-habit sheet and missed | 1 of 24, accepted source | the same, one step earlier | the same wait |
| "A SemanticsHandle was active at the end of the test", after every check had passed | 1 of 40 corrected, 1 of 24 accepted source | the simulator turned accessibility on after the test had counted what was on | the test first waits until it is on |
| an error in the add-habit sheet while the keyboard moved | 1 of 24, accepted source | a keyboard height below zero, next section | not changed |

About the third: neither NextRep nor the test asks for such a handle, so only
the simulator can have. Turning accessibility on late on purpose gives the
same failure, and waiting for it removes it. We didn't catch the simulator
being late: in 100 starts of a small probe it was always in time.

## A keyboard height below zero (found 31 December 2026)

Open, small, and **not changed**: it isn't part of A11Y-1.

- **What:** the sheets for adding and editing a habit leave room for the
  keyboard by its height, as Flutter reports it. In one run on the simulator,
  with the accepted source, that height was below zero for a moment, and
  Flutter's check for it stopped the test.
- **For a person:** that check exists only in test builds. By Flutter's code,
  a released NextRep would lay the sheet out slightly too tall for one frame.
  No data is involved. We haven't seen it in a release build.
- **Why:** probably Flutter's iOS keyboard animation. Its formula goes below
  zero when a frame is timed about 30 ms before the keyboard starts to close.
  That fits, but wasn't caught in the act.
- **Since when:** v1.3.0 has the same two lines.
- **A correction** would be one line in each sheet, treating a height below
  zero as zero. It needs its own decision
  ([PHASE_13I_OWNER_DECISIONS.md § 0.3](PHASE_13I_OWNER_DECISIONS.md#03-still-open)).
