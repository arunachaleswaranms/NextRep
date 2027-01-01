# Phase 13I: changed files and test reconciliation

Companion to [PHASE_13I_QUALIFICATION.md](PHASE_13I_QUALIFICATION.md).
Baseline: the 13I-A head `30b5863`, whose code equals `main` `cf379c3`.

## 1. Production files

Class: **N** new navigation, **R** removal of the interactive path, **W**
R-W6, **C** copy, **D** comment or documentation in code only.

| File | Class | What changed |
|---|---|---|
| `AndroidManifest.xml` | R | `WidgetActionReceiver` removed |
| `OpenWater.kt` | N | new: recognizes the action, one request, taken once |
| `MainActivity.kt` | N | notes an Open Water launch or new intent, then drops its extras and URI before Flutter can read a route from them |
| `NextRepEngine.kt` | N, R | hands the request to Dart; the headless start is gone |
| `widget/WidgetActionReceiver.kt`, `widget/WidgetCommands.kt` | R | deleted |
| `widget/WidgetCommandCoordinator.kt`, `widget/WidgetJobs.kt`, `widget/WidgetChannel.kt` | R | command jobs, tokens, marker writes and their waits removed; publish, invalidate, hold and render unchanged |
| `widget/QuickHydrationWidgetProvider.kt`, `QuickHydrationViews.kt`, `QuickHydrationContent.kt` | N, R | Open Water button and wording; "+1" and its states removed |
| the same `QuickHydrationContent.kt`, `QuickHydrationViews.kt`; `quick_hydration_widget_preview.xml` | N | found in this qualification: the smallest cells at 2× text keep the whole date and count; the preview fits Android 12's picker |
| `widget/SerialRenderer.kt`, `StrictJson.kt`, `AtomicSnapshotStore.kt` | R | command-only rendering, encoding and marker writing removed |
| `widget/ArcProgressRenderer.kt`, `ArcSnapshot.kt`, `ConfigurationRerender.kt`, `MidnightAlarm.kt`, `WidgetFiles.kt` | R, D | references to the removed path; Arc Progress renders as before |
| `res/…/quick_hydration_widget*.xml`, `water_widget_button.xml`, `widget_colors.xml`, `widget_strings.xml` | N, C | button label, picker name and description |
| `lib/main.dart`, `lib/app/runtime.dart`, `lib/data/android_arc_widget.dart` | N, R | headless branch and command bridge removed; asks for a waiting Open Water |
| `lib/app/open_water.dart` | N | new: the one-shot reveal request |
| `lib/app/app.dart`, `lib/app/router/app_router.dart` | N | Open Water takes the route a tapped reminder takes |
| `lib/features/today/today_screen.dart` | N | scrolls the Water card into view once everything above it has loaded |
| `lib/features/arc_widget/quick_hydration_command.dart` | R | removed from the app; kept as a test-only driver, `test/support/guarded_glass.dart` |
| `lib/features/arc_widget/arc_widget_snapshot.dart`, `lib/core/database/app_database.dart` | D | comments |
| `lib/data/local_notification_scheduler.dart` | W | schedule first, then cancel what is obsolete |
| `lib/domain/reminder/reminder_plan.dart`, `reminder_scheduler.dart` | D | documentation of the new order |
| `lib/features/today/widgets/minimum_day.dart` | C | the Minimum Day line |

**Not changed (F2):** `habit_tracking_service.dart`,
`progress_repository.dart`, `drift_progress_repository.dart`,
`commit_stage.dart`, `app_failure.dart`, `schema_gate.dart`. The
render-version guard and the commit stages stay, unreachable from outside
Dart, with their tests. No schema, migration, backup, XP, Undo or
dependency change.

**Tooling and CI:** `android_component_audit.dart`,
`prepare_android_release.sh`, `flutter-ci.yml`: 21 components by name, the
old receiver refused, and a search of dex and `libapp.so`.

## 2. Flutter tests: 3,940 to 4,007

Compared by file and test name against the CI log of `30b5863`.

| File | Before | Now | Status | Why |
|---|---|---|---|---|
| `app/command_reply_quiescence_test.dart` | 3 | 0 | removed | the engine's reply to a widget command; no such command exists |
| `app/widget_command_bridge_test.dart` → `app/guarded_water_write_test.dart` | 19 | 19 | renamed, assertions kept | the shared guarded write, driven by the test-only driver |
| `app/arc_widget_boundary_test.dart` | 15 | 15 | 3 modified | "+1", token and marker-writer source checks became "none exists" checks |
| `app/app_routes_test.dart` | 31 | 32 | 1 added | Open Water's route in every Arc state |
| `tool/android_component_audit_test.dart` | 20 | 21 | 10 replaced by 11 | the 13H build must now fail the audit; new mutations for a returned receiver, unexpected names and a new intent filter |
| `app/interactive_widget_exclusion_test.dart` | — | 4 | new | no interactive source left |
| `data/reminder_schedule_first_test.dart` | — | 43 | new | R-W6 |
| `features/phase13i_open_water_test.dart` | — | 18 | new | navigation, one reveal, no write |
| `features/phase13i_minimum_day_copy_test.dart` | — | 3 | new | the exact sentence, default and 2× text |
| Six files that used the command (`w35_v1_same_second_aba`, `reminder_epoch_serialization`, `achievement_restore_integrity`, `achievement_epoch_celebration`, `clock_fallback_policy`, `phase13h_integration`) | same | same | import changed | they call the test-only driver; same names, same assertions |

3,940 − 3 + 1 + 1 + 4 + 43 + 18 + 3 = **4,007**. The other files have the
same tests. No shared tracking, Undo, migration, backup, clock or restore
assertion was removed or weakened.

## 3. JVM tests: 300 to 257

| File | Before | Now | Status | Why |
|---|---|---|---|---|
| `CommandJobTest`, `CommandWaitsTest`, `W35SameSecondAbaTest` | 35, 8, 1 | 0 | removed | the command job, its waits and token replay |
| `EngineQuiescenceTest` → `EngineLifetimeTest` | 10 | 2 | replaced | the headless start and its quiescence are gone; what stays is tested: one engine, only an activity creates it, never destroyed |
| `QuickHydrationWidgetTest` | 24 | 25 | modified, 2 added | Open Water's label, sizing and refusal to show; a date is drawn whole or not at all |
| `RobotoMetrics` (helper) | — | — | corrected | a no-break space is as wide as a space |
| `TwoProviderRenderTest` | 8 | 6 | modified | two command-render cases removed |
| `WidgetCommandCoordinatorTest` | 15 | 18 | modified | command cases replaced by leftover markers, old tokens and publishing |
| `OpenWaterTest` | — | 7 | new | recognition, one request, re-creation, Recents, Flutter never sees the original intent |

300 − 44 − 8 + 1 − 2 + 3 + 7 = **257**.

## 4. Corrections after the review (B-F1, B-F4)

Baseline: the reviewed head `c8f5f97`. Its §§ 1 to 3 above stay as reviewed.

| File | Why | What changed |
|---|---|---|
| `lib/app/draft_guard.dart` | B-F1 | new: knows whether unsaved input is on screen or a save is running |
| `lib/app/app.dart` | B-F1 | Open Water asks it twice; gives it to the editors |
| `lib/app/runtime.dart` | B-F1 | a new activity opened by Open Water keeps the UI instead of restarting it while something is held |
| `habit_edit_sheet`, `habit_form_sheet`, `reflection_editor`, `active_hours_sheet`, `restart_screen`, `delete_arc_screen`, `new_arc_screen`, `focus_guard_app_picker_screen`, `focus_guard_settings_screen` (daily limit), `weekly_focus_sheet`, `clock_time_picker` | B-F1 | each says when it holds unsaved input. No layout, wording or saving changed |
| `habits_controller`, `habit_setup_controller`, `new_arc_controller`, `backup_controller`, `focus_guard_controller`, `arc_removal`, `pause_actions` | B-F1 | their saves are counted while they run |
| `lib/features/habits/habits_screen.dart` | found by the new tests | after the Pause sheet, the screen refreshes only if it is still open |
| `res/layout/arc_widget_preview.xml`, `res/values/widget_strings.xml` | B-F4 | a preview that fits the smallest picker cell. Used only by the picker; the placed widget's layouts are untouched |
| `.github/workflows/flutter-ci.yml` | B-F1 | runs the two new test files in the 13I step |

Not touched: the reminder scheduler, every F2 file, Kotlin, the manifest,
the database, backups, dependencies, the version.

**Flutter tests: 4,007 to 4,043**, compared by file and name.

| File | Before | Now | What |
|---|---|---|---|
| `features/phase13i_draft_protection_test.dart` | — | 35 | new |
| `app/open_water_attach_test.dart` | — | 1 | new: a new activity opened by Open Water over unsaved input. Added because the mutation that breaks this was at first caught only on emulators. Corrected on 1 January 2027 so that it owns its database ([why](PHASE_13I_QUALIFICATION.md#141-the-test-that-stopped-build-b)) |
| `features/phase13i_open_water_test.dart` | 18 | 18 | two cases changed. "An unsaved habit edit: not saved" pinned the loss that B-F1 corrects; it now checks that Open Water keeps the edit and that a reminder tap still drops it. The setup case says that nothing was unsaved |

No other test was added, removed or changed. JVM tests: 257, unchanged.

## 5. Before signing: A11Y-1

Baseline: the accepted head `99d5a3c`. Its §§ 1 to 4 above stay as accepted.

| File | Kind | What changed |
|---|---|---|
| `lib/features/journey/widgets/journey_path.dart` | narrow correction | the list of days is kept when only the height changes |
| `lib/features/journey/widgets/arc_calendar_view.dart` | narrow correction | the same for the calendar's weeks |
| `lib/features/journey/journey_screen.dart` | narrow correction | the header and the two views are built once per change of data, not once per size |
| `integration_test/phase6_smoke_test.dart` | test harness | waits for the keyboard to stop before tapping OK in the time picker and in the add-habit sheet, and, on iOS, for accessibility to be on before the test starts |
| `.github/workflows/flutter-ci.yml` | test | runs the two new test files in the 13I step |

Why: [PHASE_13I_RISKS.md, A11Y-1](PHASE_13I_RISKS.md#a11y-1-a-flutter-accessibility-error-behind-the-keyboard-found-30-december-2026). Each of
the three is needed: putting any one back brings the error back in tests.

Looks, wording, motion, labels, scrolling and the landscape layout are the
same. In the built app only the compiled Dart code differs from the accepted
build; manifest, resources and Kotlin are identical. Not touched: Insights,
the time picker, Open Water, unsaved-input protection, reminders, tracking,
the database, backups, dependencies, Flutter, the version.

**Flutter tests: 4,043 to 4,056.** Two new files, nothing else added, removed
or changed. JVM tests: 257, unchanged.

| File | Tests | What |
|---|---|---|
| `features/phase13i_hidden_journey_test.dart` | 8 | the keyboard over a hidden Journey, at many scroll positions, path and calendar, usual and 2× text, Journal and bedtime picker; Journey unchanged afterwards; what makes the days build again |
| `features/phase13i_insights_accessibility_test.dart` | 5 | every heading, figure, habit, chart and reflection on Insights is spoken in order, on every visit, at 2× text and with reduced motion; loading, failure, retry, empty; after a restore |

## 6. Checkpoint 13I-C: version and the label correction

Baseline: the accepted head `5b7fd2b`. Its §§ 1 to 5 above stay as accepted.

| File | Kind | What changed |
|---|---|---|
| `pubspec.yaml`, `lib/app/app_info.dart` | version | `1.3.0+4` to `1.4.0+5`. No dependency changed; `pubspec.lock` is identical |
| `lib/features/journey/journey_screen.dart` | narrow correction, authorized | "Path" and "Calendar" stay on one line and shrink where they don't fit ([why](PHASE_13I_RISKS.md#calendar-broken-mid-word-found-31-december-2026)) |
| `integration_test/phase11d_about_smoke_test.dart`, `integration_test/phase11e_ios_smoke_test.dart` | test | expect 1.4.0, Build 5 |
| `.github/workflows/flutter-ci.yml` | test | runs the two new test files; the identity step is named for 1.4.0+5 |

Nothing else under `lib`, `android`, `ios`, `assets` or `tool` changed.

**Flutter tests: 4,056 to 4,073.**

| File | Before | Now | What |
|---|---|---|---|
| `app/phase13i_release_test.dart` | — | 17 | new: the release identity checks, moved on to 1.4.0+5, with v1.3.0 as the published release and v1.4.1, v1.5.0 and v1.10.0 as later ones |
| `app/phase12i_release_test.dart` | 17 | 11 | keeps what is true of an installed v1.3.0. The checks that read this source's version moved to the file above |
| `features/phase13i_journey_switch_test.dart` | — | 6 | new: both labels on one line in five layouts at 2×, and at full size at 1×. Without the correction, five of these tests fail |
| `features/phase13c_core_screens_test.dart` | same | same | one test changed: it compared the label's room and height with v1.3's switch. The room still has to match; the height must now be one line, because v1.3's could be two |
| `features/phase11d_about_flow_test.dart` | same | same | expects 1.4.0, Build 5 |

No test was skipped. JVM tests: 257, unchanged.

## 7. Closing 13I-C, and checkpoint 13I-D

Baseline: the reviewed head `eefa250`. Its §§ 1 to 6 above stay as accepted.

| File | Kind | What changed |
|---|---|---|
| `test/app/open_water_attach_test.dart` | test only | the test gives the database a folder of its own, waits until it is open and closes it at the end ([why](PHASE_13I_QUALIFICATION.md#141-the-test-that-stopped-build-b)). Every earlier check is still there |
| documents | — | the closure, the signed upgrade and the matrix |

**No production code, dependency, asset, resource or build setting changed.**
A clean signed build after the test change gave the same file, byte for byte.

Flutter tests: 4,073, unchanged. JVM tests: 257, unchanged. No test was
added, removed or skipped; the upgrade needed none.
