# Phase 13I: H5, R-W6 and R-W11 decision records

**Status: decided.** H5 and R-W11 are accepted limitations (28 December
2026). R-W6 is corrected, and what remains of it is accepted (30 December
2026): see the record below. After that comes the 13I-A investigation as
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

## A11Y-1: a Flutter crash when Insights opens (found 30 December 2026)

| | |
|---|---|
| **What happens** | now and then, Flutter throws "Null check operator used on a null value" in its accessibility code (`_buildSemanticsSubtree`) just after History and then Insights are opened |
| **How it was found** | the iOS smoke `phase6` failed. Flutter tests always run with accessibility on |
| **How often** | reviewed source: 1 of 10 runs. Corrected source: 5 of 25. Too few runs to call that a difference |
| **Is it new?** | not from the B-F1 to B-F4 corrections, since the reviewed source does it too. Insights has not changed in 13I. Whether v1.3.0 does it wasn't tested |
| **Who could meet it** | people using a screen reader or another accessibility service, on Android too, as the code is Flutter's. Not reproduced on Android; TalkBack on Insights wasn't tested |
| **Effect** | not known for a release build. No data is involved: it happens while drawing |
| **State** | **open, not fixed**: outside this correction cycle. The iOS smoke row 13H-IOS-01 is INCONCLUSIVE, not PASS |
| **Recommended** | check Insights with TalkBack on the release build before the release, then decide |

One more `phase6` run failed for another reason: the test taps OK in the
time picker while the keyboard is still sliding in. That is the test, not
NextRep.
