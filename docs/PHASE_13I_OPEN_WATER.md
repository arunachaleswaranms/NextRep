# Phase 13I: Open Water implementation proposal and component inventory

**Status: approved and implemented in 13I-B** (as built:
[PHASE_13I_QUALIFICATION.md § 2](PHASE_13I_QUALIFICATION.md#2-open-water)).
§ 10 was added on 30 December 2026. The rest is the proposal as reviewed. The owner selected
Option B: v1.4.0 ships the labelled "Open Water" fallback of
[ANDROID_WIDGET_SPEC.md](ANDROID_WIDGET_SPEC.md) § 6.10, not interactive
hydration logging. Implementation starts only after the checkpoint 13I-A
review. Source inspected at `cf379c3`.

## 1. What the user gets

| | v1.4.0 Water widget |
|---|---|
| Shows | today's Water ("3 / 8"), the date, the progress bar, and the existing honest states (paused, not started, out of date, uncertain, ended…) |
| Button **"Open Water"** | opens NextRep on Today, scrolled to the Water card. It writes nothing |
| Rest of the widget | opens NextRep as its launcher icon does (unchanged) |
| Logging | in the app only: the existing "+", with its Undo, sound and celebrations |

## 2. Navigation

1. The button holds an **activity** PendingIntent: explicit component
   `MainActivity`, action `com.nextrep.nextrep.action.OPEN_WATER`, no data
   URI, **no extras**, `FLAG_IMMUTABLE | FLAG_UPDATE_CURRENT`, with the
   activity flags Focus Guard's nudge already uses (`NEW_TASK`,
   `SINGLE_TOP`). Every instance and render shares it: it carries no
   session, date, value or token, so an old render can't carry stale
   authority.
2. `MainActivity` recognizes the action the way it recognizes the nudge
   (`FocusGuardNotifier.isNudgeTap`): cold start answers Dart once, warm
   start sends one event, and a relaunch from Recents is ignored.
3. Dart maps it to one fixed payload and uses the existing route check
   (`_openReminder` → `reconcile()` → `AppRoutes.forReminder`). With no
   active Arc it opens that state's normal home, not Today.
4. Today consumes a one-shot "show Water" request after its data has
   loaded, and scrolls the Water card into view (at once under reduced
   motion). If Water is off, removed, or the Arc is paused, Today opens at
   the top. No dialog, no error, nothing turned on.

**Write boundary.** The entry calls no habit action. Opening Today runs
what any launch or resume runs today: closing out an ended Arc, achievement
backfill, reminder planning, publishing the widget snapshot. "Writes
nothing" therefore means **no hydration, XP or habit-progress write caused
by the button**. It doesn't mean the launch does no database work.

## 3. What is removed (structural exclusion)

There is no flag, build switch or hidden setting. The code that can log
from a widget isn't in the release.

| Layer | Removed |
|---|---|
| Manifest | `WidgetActionReceiver` |
| Kotlin | `WidgetActionReceiver.kt`; the command half of `WidgetCommands.kt` (`WidgetCommand`, `RenderTokens`, `CommandOutcome`, the notices); C jobs in `WidgetCommandCoordinator` (`enqueueCommand`, `commandJob`, `runCommand`, `preflight`, `engineFor`, `withdrawForUpdate`) and token rotation; `hostReady` / `runCommand` / `afterCommand` and `BuildWaits.command` in `WidgetChannel`; `NextRepEngine.ensureFromWorker` and `HEADLESS_ARG`; the "+1" PendingIntent, its six extras and `ACTION_LOG_GLASS` in `QuickHydrationViews` |
| Dart | `quick_hydration_command.dart`; the headless branch, `runWidgetCommand` and `afterWidgetCommand` in `runtime.dart`; the headless argument in `main.dart` |
| Dart, separate commit | the render-version guard and `CommitStage` parameters used only by the command (`habit_tracking_service.dart`, `progress_repository.dart`, `drift_progress_repository.dart`), and `SchemaGate` if nothing else uses it |
| Widget states | LOGGING, FAILED, LOGGED_NOT_REFRESHED, NEEDS_UPDATE |

The separate commit touches the shared tracking path. If any existing
tracking, Undo or transaction test needs a changed assertion, that commit
is dropped and the unused parameters stay. They are unreachable from
outside Dart either way.

## 4. What stays

| Kept | Why |
|---|---|
| Snapshot format 1, its strict parser and atomic store, `renderToken` as `null` | shared with Arc Progress. `null` is already what Dart writes |
| Publish and invalidate jobs, holds, serial rendering | RO3, RO4 |
| `QuickHydrationWidgetProvider`, **class name unchanged** | launchers store it. Renaming it after release would orphan placed widgets, and v1.5 could reuse it |
| Arc Progress's provider, its time / zone broadcasts, one midnight alarm | A16, RO8 |
| Reading `command.json`: any marker → today uncertain; the next publish clears it | mandatory for the read-only widget (RO3, A3, A17). § 6.10's "no marker" is read as **no marker is ever created**. Only a development install could still hold one |
| One cached engine shared by activities (A2), without its headless creation | 13H qualified the lifecycle on it. Going back to one engine per activity would change behaviour for no user gain and reopen that evidence |

## 5. Component inventory

Read from the built APKs' merged manifests with `aapt2` (published v1.3.0,
SHA-256 `a7067597…54ec7f`; the 13H final R8 build, `b593133e…498146`), not
from memory. Comparing the two: nothing removed, no exported flag or
process changed, three receivers added.

| | v1.3.0 | main (13H) | **v1.4.0 proposed** |
|---|---|---|---|
| Components | 19 | 22 | **21** |
| Exported | 4 | 4 | **4** (the same four) |
| Permissions | 7 | 7 | **7** (the same seven) |

| # | Type | Component | Exported | In v1.4.0 |
|---|---|---|---|---|
| 1 | activity | `com.nextrep.nextrep.MainActivity` | **yes** | unchanged, no new intent filter |
| 2 | provider | `…focusguard.FocusGuardCheckProvider` (`:focus_guard`) | no | unchanged |
| 3 | receiver | `com.dexterous…ScheduledNotificationReceiver` | no | unchanged |
| 4 | receiver | `com.dexterous…ScheduledNotificationBootReceiver` | no | unchanged |
| 5 | provider | `dev.fluttercommunity.plus.share.ShareFileProvider` | no | unchanged |
| 6 | receiver | `dev.fluttercommunity.plus.share.SharePlusPendingIntent` | no | unchanged |
| 7 | provider | `androidx.startup.InitializationProvider` | no | unchanged |
| 8 | receiver | `androidx.profileinstaller.ProfileInstallReceiver` | **yes** (system permission) | unchanged |
| 9 | service | `androidx.room.MultiInstanceInvalidationService` | no | unchanged |
| 10 | service | `androidx.work…SystemAlarmService` | no | unchanged |
| 11 | service | `androidx.work…SystemJobService` | **yes** (system permission) | unchanged |
| 12 | receiver | `androidx.work…ForceStopRunnable$BroadcastReceiver` | no | unchanged |
| 13–16 | receiver ×4 | `androidx.work…ConstraintProxy$…` (battery charging, battery not low, storage not low, network state) | no | unchanged |
| 17 | receiver | `androidx.work…RescheduleReceiver` | no | unchanged |
| 18 | receiver | `androidx.work…ConstraintProxyUpdateReceiver` | no | unchanged |
| 19 | receiver | `androidx.work…DiagnosticsReceiver` | **yes** (system permission) | unchanged |
| 20 | receiver | `…widget.ArcProgressWidgetProvider` | no | new since v1.3.0 |
| 21 | receiver | `…widget.QuickHydrationWidgetProvider` | no | new since v1.3.0, navigation only |
| — | receiver | `…widget.WidgetActionReceiver` | no | **absent** |

Permissions: `INTERNET`, `RECEIVE_BOOT_COMPLETED`, `VIBRATE`,
`POST_NOTIFICATIONS`, `PACKAGE_USAGE_STATS`, `WAKE_LOCK` and
`com.nextrep.nextrep.DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION`.

This is a prediction for the implemented build. The audit of the actual
candidate decides, and any other count stops the phase.

**Audit changes** (`android_component_audit.dart`, its fixture and
mutation tests, CI, `prepare_android_release.sh`): expect 21 components;
fail if `WidgetActionReceiver` exists; scan every dex file and `libapp.so`
for `WidgetActionReceiver`, `LOG_GLASS`, `nextrep-headless` and "+1
glass", with the 13H build as the positive control.

## 6. Security

| Threat | In v1.4.0 |
|---|---|
| T1, T3–T6, T16, T17, T19, T20 (forged, altered, replayed, stale or repeated "+1") | the target doesn't exist. Proven by absence: manifest, dex, and a broadcast to the old name on each API level |
| T7: another app sends `OPEN_WATER` to the exported activity | at most NextRep opens on Today. No extra is read, so nothing can be injected. Tested from a second app and the shell, cold and warm, comparing the database |
| T8: unwanted activity starts | only an explicit tap; no broadcast, alarm or render starts an activity |
| T11, T12: privacy | unchanged: home screen only, counts and the word "Water" |
| An old "+1" held by a launcher | only development installs ever had one; released versions never shipped it. After the update its receiver is gone, so there is nothing to deliver to |

## 7. Tests required at implementation

- **Navigation:** cold, warm, cached, after process death; from another
  tab, from an open sheet, from a full-screen route, during an unsaved
  edit (same result as a reminder tap today); from Recents and after
  rotation (no second scroll); repeated taps.
- **Arc states:** none, setup, not started, active, Minimum Day, goal
  reached, paused, completed, ended; Water off, renamed or absent; Water
  last of 12 habits at 2× text.
- **No write:** Water rows, XP, achievements and progress identical before
  and after the tap, on API 24, 26, 31, 34 and 36.
- **Read-only criteria RO1–RO9 plus T7**, for this widget and again for
  Arc Progress, since they share the coordinator.
- **Layout:** "Open Water" is longer than "+1 glass". Refit it at 2×1,
  2×2, 4×1 and 4×2, at 1×, 1.3× and 2× text and Larger display. The button
  is never under 48 dp and never clipped; where it can't fit it is
  withheld and the whole widget still opens NextRep.
- **Accessibility:** two targets, spoken "NextRep Water…" and "Open Water
  in NextRep".
- **Regression:** full Flutter and JVM suites. Tests that only prove the
  removed "+1" path are removed with it, each listed by name with its
  reason. No shared test is weakened.

## 8. Requirements that change

RR16, F3 and F5 **stay recorded as FAIL** for the interactive widget. They
don't apply to v1.4.0 because the code they test isn't in it; they aren't
fixed. The row-by-row result is in
[PHASE_13I_APPLICABILITY.md](PHASE_13I_APPLICABILITY.md).

## 9. Decisions requested

| # | Decision | Recommendation |
|---|---|---|
| OW-1 | Implement §§ 2–7 | approve |
| OW-2 | Exact component baseline: 21 components, 4 exported, 7 permissions | approve |
| OW-3 | Picker name, now "NextRep Quick Hydration" | **"NextRep Water"**: "Quick Hydration" suggests logging |
| OW-4 | Picker description, now "Today's Water, and one glass logged with a tap. Tap elsewhere to open NextRep." | **"Today's Water at a glance. Open Water takes you to it in NextRep."** |
| OW-5 | When the button shows | whenever today's Water count shows, goal reached included. Other states already say "Open NextRep" and have no Water card to go to |
| OW-6 | Keep the shared engine (§ 4) | keep |
| OW-7 | Read § 6.10's "no marker" as "never created", keeping the reader (§ 4) | approve |

## 10. Unsaved input (B-F1)

**The finding.** Open Water took the route of a tapped reminder, which
replaces the whole screen stack. An unsaved habit edit, a half-filled form
or a typed confirmation was thrown away.

**The rule now.** If the user is in the middle of something that leaving
would lose, Open Water brings NextRep to the front **exactly as it was**.
The request is dropped.

| | |
|---|---|
| Never | saves a draft, discards one, asks a question, or navigates later |
| Why dropped, not kept for later | every editor ends in its own way, so there is no one moment when it would be safe. A jump some time after Save or Cancel would surprise the user, and could reach the next editor. The widget is one tap away |
| Several taps | each is dropped on its own; nothing is counted or queued |
| How long it holds | only while the unsaved input is on screen or the save is running. Undoing the change, saving, cancelling or closing frees it at once |
| Kept where | in memory, inside the running UI. Nothing is stored, and there is no listener, timer or database read. After process death the unsaved input is gone, as before, and Open Water works normally |
| Asked when | twice per tap: on arrival, and again after the Arcs are read, because an editor can open in between. A new activity over a running NextRep asks too, before it would restart the UI |

**How.** `lib/app/draft_guard.dart`. Each editor states in one line what
"unsaved" means for it. Saves that outlive their sheet are counted while
they run. There is no new dependency, table, component or permission.

**What was looked at**

| Kind | Where | Open Water |
|---|---|---|
| Unsaved input | habit edit (name, goal, minimum); custom habit form in setup; the clock pickers for goals, reminders and active hours; active hours; Weekly Focus choice; Journal text; New Arc kind; typed words of Restart and Delete; Focus Guard apps and daily limit | dropped while anything differs from what was opened. A clock picker holds for as long as it is open, because it can't say whether it was touched |
| A save in flight | habit edit, setup changes, starting an Arc, cancelling setup, New Arc, Restart, Delete, pause and resume actions, Weekly Focus, active hours, daily limit, restore | dropped until it settles, also when it fails |
| Saved at once, nothing to lose | reminder, Hydration Coach, sound and Focus Guard switches; saved setup | works normally |
| A question without input | Pause, Resume, Minimum Day, restore, cancel-setup and remove-habit dialogs; the list of ready-made habits | works normally: the dialog closes, nothing was decided or saved |
| Input that isn't work | search text, share-preview switches, the system's file picker | works normally |
| Unchanged editors | any of the above, just opened | works normally, as before |
| Journal text on a tab that isn't shown | Journal | works normally: the tab keeps the text |

**Not changed.** A tapped **reminder or Focus Guard nudge** still leaves an
unsaved edit, as in v1.3.0. Changing that wasn't authorized; it is recorded
as an open question (REL-DRAFT-REMINDER in
[PHASE_13I_RELEASE_MATRIX.md](PHASE_13I_RELEASE_MATRIX.md)).

**One neighbour fixed.** The new tests showed that closing the Pause sheet
by navigation made the Habits screen use a closed screen's state, which
threw an error in the background. It now checks first. A tapped reminder
could cause it too.
