# Phase 13A: NextRep v1.4.0 product planning, architecture and UI/UX audit

Theme: **Arc Companion — Simpler, Smarter, Closer.**

Companion documents:
[V1_4_ROADMAP.md](V1_4_ROADMAP.md) (scope, phases, gates, release safety),
[UI_UX_V1_4_SPEC.md](UI_UX_V1_4_SPEC.md) (screen audit, design system,
contextual help, wireframes, acceptance criteria),
[ANDROID_WIDGET_SPEC.md](ANDROID_WIDGET_SPEC.md) (both widgets, snapshot,
command path, threat model, probe, qualification) and
[WEEKLY_FOCUS_SPEC.md](WEEKLY_FOCUS_SPEC.md) (rules, persistence, backup
format, flows).

## A. Objective, boundary and outcome

**Objective.** Plan v1.4.0 around the owner's nine planning candidates:
UI/UX improvement as the primary objective, the Arc Progress widget, the
Quick Hydration widget, Weekly Focus, the removal of always-visible "How
it works" text, Focus Guard reliability, physical accessibility
qualification, the stale iOS integration smokes, and an encrypted-backup
feasibility assessment.

**Boundary (kept).** Documentation only. No Dart, Kotlin, Swift, test,
schema, migration, backup-format, dependency, manifest, permission, build,
CI, release-script, version or signing change. No APK was built,
installed or signed; no tag or release was touched; no emulator or
physical device was used (the OnePlus was not connected). The trusted
signing checkout was not modified: the work happened in a separate clean
worktree, `~/labs/NextRep-13A`, on branch
`phase/13a-v1.4-product-planning`, which holds no `key.properties`. Every
executable feasibility question is written as a probe for a later,
separately approved phase (13E1).

**Outcome in one paragraph.** v1.4.0 can be a calm, consistent UI release
with **no database migration**: design-system foundations, the core
screens, a Settings hub with contextual help, honest Focus Guard status,
the read-only Arc Progress widget and the accessibility debt. Two
candidates carry most of the risk and are **conditional**: the
interactive Quick Hydration widget (it needs exactly one database writer
from a cold process and replay-safe commands, proven by a probe before
any product code) and
Weekly Focus (the only candidate that needs schema v8 and backup format
5, which v1.3.0 can't read). Encrypted backups are **deferred** to their
own feasibility phase. Nothing in this document is approved: every
decision waits for Gate 13A (§ M).

**Labels.** **CONFIRMED**: verified in the source at `6cfec77` or on
GitHub. **PROPOSED**: a recommendation of this phase. **UNRESOLVED**:
needs a probe, device qualification or an owner decision. **[device]**:
can only be judged on an emulator or device; not claimed here.

**Revision 2 (4 December 2026).** The independent review of PR #34
accepted the product direction and raised four specification findings
(F1–F4). They are resolved in this revision without changing the
direction: § G.2, § H, § M, § N and the new § P; the details are in the
widget and Weekly Focus specs. No decision is approved.

**Revision 3 (4 December 2026).** The re-review of revision 2 accepted
F3 and F4 and substantially accepted F1 and F2, with two residual
points. First, the render version can recur, so it can't carry the
replay guarantee. Second, an exception doesn't establish a rollback,
and the marker needed an owner. Both are resolved in the widget spec,
§ G.2, § M, § N and the new § Q. No decision is approved.

## B. Verified baseline

Verified on 3 and again on 4 December 2026, read-only (`git`, `gh`, the
source tree). Nothing differed from the brief; `main` has not advanced,
so the baseline stands.

| Item | Expected | Verified | Evidence |
|---|---|---|---|
| `main` | `6cfec77d36abade35faf6379bae882e8e545476b` | **same** | `git rev-parse origin/main` |
| PR #33 | merged | merged **2026-12-01 02:06:15 UTC** as `6cfec77` ("docs: finalize v1.3.0 post-publication records") | `gh pr view 33` |
| PR #32 | merged | merged 2026-11-30 15:24:09 UTC as `bba684be890ea784d3e595d5b712a61b13659a82` | `gh pr view 32` |
| Post-merge CI on `6cfec77` | run 46558508833, both jobs green | **success**: "Format, analyze and test" ✓, "Android builds and permission audit" ✓ (push to `main`) | `gh run view 46558508833` |
| Open PRs | none | **none** | `gh pr list --state open` |
| Published release | v1.3.0 | **v1.3.0**, release id **463640175**, published 2026-11-30 16:47:50 UTC, not draft, not prerelease; `releases/latest` → `v1.3.0` | `gh release view v1.3.0`; `gh api …/releases/latest` |
| Release commit | `bba684b…` | tag `v1.3.0` → `bba684be890ea784d3e595d5b712a61b13659a82` | `git rev-list -n1 v1.3.0` |
| APK | SHA-256 `a706759703f8894c2ef33772bb7d48a04e23fb0685b0e0639ffce8997754ec7f` | asset `NextRep-v1.3.0-android.apk`, 68,142,073 bytes, digest **matches** | release asset digest |
| Version | `1.3.0+4` | `version: 1.3.0+4` | `pubspec.yaml:19` |
| Package | `com.nextrep.nextrep` | `namespace` and `applicationId` | `android/app/build.gradle.kts:24`, `:38` |
| Schema | v7 | `schemaVersion => 7` | `lib/core/database/app_database.dart` |
| Backup | writer 4, readers 1–4 | `formatVersion = 4`, `readableVersions = {1, 2, 3, 4}`, 16 MiB cap | `lib/domain/backup/backup_document.dart` |
| Achievements | 32 | `AchievementCatalog.all` pinned at 32 | `test/app/phase12i_release_test.dart:116` |
| Permissions | 7 | CI's exact-set audit of the release APK (INTERNET, RECEIVE_BOOT_COMPLETED, VIBRATE, POST_NOTIFICATIONS, PACKAGE_USAGE_STATS, WAKE_LOCK and the app-private dynamic-receiver permission) | `.github/workflows/flutter-ci.yml:232-263` |
| Components | 19 in the official APK | recorded by Phase 12I's audit of the published APK; **not re-measured** (no APK in 13A) | [PHASE_12I.md § X](PHASE_12I.md#x-publication-outcome-gate-p) |
| Signing certificate | SHA-256 `65b70cd0…f0ba` | recorded in Phase 12I and PROJECT_STATE; not re-verified (no APK handled) | [PHASE_12I.md § X](PHASE_12I.md#x-publication-outcome-gate-p) |

## C. Sources read, and corrections to earlier plans

**Read:** PROJECT_STATE, README, PRIVACY, PHASE_11A, 11B, 11C, 11E,
PHASE_12A and its Addendum, V1_3_ROADMAP, ARC_MOMENTUM_SPEC,
ARC_CONTROL_SPEC, PHASE_12H, PHASE_12I, RELEASE_CHECKLIST,
DIRECT_DISTRIBUTION, `docs/releases/v1.3.0.md`; and the source: router,
shell, every feature screen, the theme and shared widgets, the tracking
service, progress rules, day rules, the Drift database and repositories,
the backup codec and validator, the reminder scheduler, the Focus Guard
native code, the manifest and the CI workflow. Four read-only audits ran
in parallel over the same worktree (screens, design system, widget and
tracking internals, Weekly Focus persistence); their findings are in the
specs, each with `file:line` evidence.

**Earlier plans that no longer hold (re-evaluated, not reused):**

| Earlier statement | Now | Where handled |
|---|---|---|
| Phase 12A § I: Weekly Focus is "schema v7, backup format 4" | v7 and format 4 **shipped** in v1.3.0. Weekly Focus would be **v8 / format 5**; the native Focus Guard gate (exactly v7) must move too | [WEEKLY_FOCUS_SPEC.md § 1.1](WEEKLY_FOCUS_SPEC.md#11-the-old-proposal-checked-against-v130) |
| Phase 12A § I: pick **next** week's focus | dates of later weeks are unknown while a pause is scheduled or open; re-decided: the current week | [WEEKLY_FOCUS_SPEC.md § 4](WEEKLY_FOCUS_SPEC.md#4-which-week-can-be-chosen-proposed-owner-decision-g10) |
| Phase 12A § J: the widget's day number is "pure date arithmetic" | false since pauses; the snapshot carries Dart's `dayTitle` for each date | [ANDROID_WIDGET_SPEC.md § 5](ANDROID_WIDGET_SPEC.md#5-snapshot-contract-proposed) |
| Phase 12A § J: the provider must be an exported receiver | not necessarily; the probe tests `exported="false"` first | [ANDROID_WIDGET_SPEC.md § 9](ANDROID_WIDGET_SPEC.md#9-feasibility-probe-and-go--no-go-criteria-13e1) |
| **This phase's own interim note** (status update during 13A): a headless widget command could share the database through `drift_flutter`'s shared-isolate option | **Corrected.** `drift_flutter` 0.3.1 documents that `shareAcrossIsolates` "does not work across databases opened by independent Flutter engines". The design instead requires **exactly one engine doing NextRep work** (one cached engine, or forwarding to the live one), proven by the probe | [ANDROID_WIDGET_SPEC.md § 6.3](ANDROID_WIDGET_SPEC.md#63-the-command-path-one-writer); roadmap 13E1 / 13E3 |

## D. Architecture inventory (existing findings that shape v1.4)

All CONFIRMED at `6cfec77`; the specs give the line references.

| Area | Finding | Consequence for v1.4 |
|---|---|---|
| App shell | Riverpod; `go_router` with `StatefulShellRoute.indexedStack` (Today, Journey, Journal, History); settings routes at `/settings/*`, reachable in every state | navigation can be simplified **additively** (a hub route), no rewrite |
| Database | `drift_flutter` 0.3.1: one background isolate owning one bundled-SQLite connection, opened once in `main()`; rollback journal (DELETE), `busy_timeout` 3 s; Drift starts transactions with `BEGIN IMMEDIATE`; `shareAcrossIsolates` off | any second writer (a widget command) must be the **same engine**; never native SQLite in the main process |
| Tracking | one write path: `HabitTrackingService.perform` → `ProgressRepository.commitDay` (re-reads the day inside the transaction, settles it with `DayRules`); numeric actions are `increment` / `decrement` only, capped at the effective target; eligibility (`_trackableSession`) runs **just before** the transaction | the widget reuses `perform` unchanged in meaning; eligibility moves inside the transaction (13E3); no "log to goal" in v1.4 |
| XP and achievements | XP keyed `habit_completed:<habit>:<date>` and `perfect_day:<date>`, insert-or-ignore; achievements synced after commits and at launch, not inside the commit | replays can't farm XP beyond one award per habit and date; they could still inflate the Water count, which needs the render token (§ G.2); a widget log earns what Today earns; achievements surface on the next app open |
| Refresh | `arcRefreshProvider` is bumped by commits and midnight; **resume does not re-read Today** | a widget log must set a flag the app reads on resume |
| Reminders | `flutter_local_notifications` 22.3.1: a per-engine schedule cache, and a pending-notification list in one SharedPreferences string with an unsynchronised read-modify-write; Hydration Coach reconciled through `arcRefreshProvider` → `_syncReminders` | a second engine could lose pending notifications: another reason for one engine |
| Focus Guard | WorkManager unique periodic job, 15 min, `KEEP`, no constraints; the worker calls a non-exported provider in `:focus_guard`, which reads the Drift file with Android SQLite behind an exact `user_version == 7` gate; at most one nudge a day; nothing stored as history | reliability work is about **honest status and guidance**, not scheduling tricks (§ J); a v8 migration must move the native gate |
| Backup | writer 4, readers 1–4; future formats refused before reading, unknown or missing fields refused; SHA-256 checksum (integrity, not security); restore is a full replacement with id offsets and an app restart; not encrypted | Weekly Focus means format 5 and a one-way compatibility break with v1.3.0; encryption is a new envelope (§ K) |
| Android surface | minSdk 24, targetSdk 36; 7 permissions; 19 components; `MainActivity` exported with Flutter deep linking on by default; Auto Backup on (database included) | widget entry points must only navigate; snapshot kept out of backups |
| CI and release audit | exact permission set and a few named components; **no exported-component allowlist and no component count** (the 19-component check is manual at release) | 13E2 adds the allowlist before any widget component ships |
| Design system | dark-only `WinterColors`, `WinterSpacing`, `WinterRadii`, `WinterMotion`; `WinterCard`, `PrimaryButton`, `ProgressRing`, `LevelBar`, state views | extend, don't replace ([UI_UX_V1_4_SPEC.md § 3](UI_UX_V1_4_SPEC.md#3-design-system-audit)) |

## E. UI/UX audit summary and design system

Every user-facing screen, sheet and dialog was inventoried from the
source (28 areas, [UI_UX_V1_4_SPEC.md § 2](UI_UX_V1_4_SPEC.md#2-screen-by-screen-audit)),
with routes, tasks, tap counts, repeated text, accessibility, friction,
proposals, complexity, risk and acceptance criteria. Confirmed source
findings and design hypotheses are labelled separately; visual
judgements are left to device qualification.

**Highest-value findings [src]:**

1. **No Settings screen:** five settings destinations behind 29 entry
   points; no single place lists them while an Arc is active; Reminders
   has no entry from a finished Arc's Summary.
2. **Setup over-confirms:** three consecutive "Start" buttons before
   anything starts; the saved-setup hub's "Start Challenge" and "Review
   Setup" do the same thing.
3. **Today is crowded:** five header actions (the ⋮ holds one item);
   "Edit habits" and the Minimum Day entry below every habit and the Focus
   Guard card; a permanent Focus Guard promo.
4. **Repeated copy:** ten clusters, e.g. five "earlier days don't count"
   sentences along one seasonal flow.
5. **Focus Guard settings in the wrong order:** the switch above its
   prerequisites; no action for notifications; "How it works" at the end.
6. **Inconsistent components:** five bespoke pills, four progress-bar
   copies, eight dialog patterns, button heights of 40 / 48 / 52 / 56, two
   habit editors, duplicated titles, four unlabelled spinners.
7. **A contrast trap in the scheme:** `onPrimary` / `onError` are 2.61 /
   2.71:1, patched button by button.
8. **Single-path destinations:** Weekly Review only from Journey,
   Insights only from History; the Path / Calendar choice is forgotten.
9. **Hydration Coach** has no screen of its own, and its active hours are
   two chained pickers that lose the first value on cancel.
10. **The notification prompt** fires from a switch with only a generic
    intro as rationale.

**Design-system changes (13B, [UI_UX_V1_4_SPEC.md § 4](UI_UX_V1_4_SPEC.md#4-proposed-design-system-13b)):**
fix the scheme's on-roles; add a small type ramp (`WinterText`), two
spacing steps, named radii and two named gutters (16 for tabs, 24 for
pushed screens) with a 600 dp content width; one set of components
(`SectionHeader`, settings rows, `StatusChip`, `WinterProgressBar`,
`WinterActionButton`, `ChoiceCard`, `InlineNotice`, `confirmDialog`,
labelled inline loading, `EmptyStateView`, one SnackBar helper, and the
contextual-help pair); component themes for text and outlined buttons,
sheets, dialogs, chips, time pickers and inputs; shared test helpers for
the layout matrix and accessibility guidelines. No new UI library. Dark
only.

**Redesign priorities** ([UI_UX_V1_4_SPEC.md § 6](UI_UX_V1_4_SPEC.md#6-screen-redesign-priorities)):
P1 Settings hub; P2 Today's header and fold; P3 Focus Guard settings; P4
the setup funnel; P5 explanatory copy; P6 numeric habit tiles at large
text and their spoken labels; P7 confirmations and destructive actions;
P8 Hydration Coach and the notification rationale; P9 secondary
destinations; P10 shared states and components; P11 duplicated titles.
Calendar, Restart / Delete content, Confirm & Start, Sharing, the update
states and Onboarding stay as they are.

## F. Explanatory text and contextual help

- **Inventory:** 78 explanatory texts (E1–E78) with `file:line`, class
  and the tests that assert them
  ([UI_UX_V1_4_SPEC.md § 5](UI_UX_V1_4_SPEC.md#5-explanatory-text-inventory-and-classification)).
- **"How it works":** exactly one instance, Focus Guard's card. Three of
  its lines move into an "About Focus Guard" help sheet (B); its privacy
  line moves into the visible Usage Access rationale (C); the card is
  removed. Three test assertions change in 13D.
- **Classes:** 12 removals (A), 11 moves into help (B), everything else
  stays visible (C) or is the screen's own content (K). **No class-C item
  is removed or moved**: permission rationale, Focus Guard's
  non-blocking nature, the backup encryption limit before export, restore
  replacement warnings, irreversible deletion, Restart consequences,
  update and uninstall guidance, and privacy disclosures all stay where
  the decision is made ([§ 5.3](UI_UX_V1_4_SPEC.md#53-must-stay-visible-class-c)).
- **One component:** `ContextualHelpButton` (`info_outline`, 48 dp,
  "About {topic}", keyboard-operable) opening `ContextualHelpSheet` (a
  themed bottom sheet with constant text, dismissible by drag, back, Esc
  or Close, focus returned, no animation under reduced motion, scrollable
  at 2×, no navigation, no network)
  ([UI_UX_V1_4_SPEC.md § 9](UI_UX_V1_4_SPEC.md#9-contextual-help-component)).

## G. Android widgets

### G.1 Arc Progress widget: feasible (GO after 13E1's component findings)

- **Feasible without any headless code.** Dart writes an app-private
  snapshot (`noBackupFilesDir/widgets/snapshot.json`, format 1) after
  every commit, midnight, resume, restore, Restart, deletion and pause /
  resume. The snapshot holds **one entry per date for today and the next
  six**, each with Dart's `dayTitle` and the habits done / total at that
  date's effective targets. The native provider only renders the entry
  for today's local date. **No day arithmetic in Kotlin**, no second
  `DayRules` or history engine, no database read.
- **Honest staleness:** every render shows its date; no entry for today
  → "Open NextRep to update" (never yesterday's numbers as today's). One
  inexact, non-wakeup alarm at local midnight re-renders (no exact-alarm
  permission, no periodic updates); destructive operations delete the
  snapshot first, so a crash mid-restore shows "Open NextRep", never the
  old Arc.
- **States:** no active Arc, setup in progress, paused, completed, ended,
  stale snapshot, unavailable data
  ([ANDROID_WIDGET_SPEC.md § 4.3](ANDROID_WIDGET_SPEC.md#43-states)).
- **Technology:** hand-written `AppWidgetProvider` + `RemoteViews` in
  Kotlin (no dependency; minSdk 24; responsive layouts on API 31+). Glance
  (Compose runtime, larger component surface) and `home_widget` (a new
  dependency that stores data in SharedPreferences, inside Auto Backup,
  and doesn't solve the writer question) are not recommended.
- **Privacy:** counts and day only; no habit names, journal, XP or
  streak; home screen only (`widgetCategory="home_screen"`), never the
  lock screen; the snapshot is not backed up.
- **Open:** whether the provider can be `exported="false"` on every
  launcher (probe P1, else P2 with `BIND_APPWIDGET`); OxygenOS launcher
  behaviour [device].

### G.2 Quick Hydration widget: CONDITIONAL on the 13E1 probe

- **What it must do:** show today's Water against the **effective**
  target (Minimum Day included) and log one glass through the **same**
  `HabitTrackingService.perform(water, increment, …)` as Today. Built-in
  `water` by id (a renamed Water works; a custom "Water" is never
  touched); no second habit, goal, log table, engine or Kotlin rule; no
  dependency on Hydration Coach being on.
- **The hard part is the writer,** not the rules: a cold process must
  run the canonical command with **exactly one Flutter engine** doing
  NextRep work (A2: one cached engine per process, probed first; A1:
  forward to the live engine, else one headless engine through a
  process-level coordinator). Two engines would race migrations, lose
  pending notifications in the reminder plugin and leave Today stale.
- **Behaviour already guaranteed by the existing domain [src]:** an
  increment builds on the value read inside the transaction (no lost
  update with Today); it stops at the target ("+1" at the goal writes
  nothing, and the widget hides "+1" there); XP is insert-or-ignore per
  habit and date (no farming); `staleDay` and the session id refuse old
  widget data after midnight, Restart, restore or deletion.
- **Added rules (H1–H14, revised):** explicit, immutable PendingIntents
  to a non-exported receiver. They carry only the render's ids and date,
  its **render version** (the Water row's value and `updated_at` second,
  a staleness check) and its **render token** (the replay guarantee).
  Strict extras checks; no automatic repetition of any command; eligibility
  **and the version** checked inside the commit transaction; no migration
  from a headless start ("Open NextRep to finish updating"); outcomes
  shown honestly; no Undo, sound or celebration on the widget (Today's
  "−" and the next app open handle those); Hydration Coach re-planned
  after a widget log.
- **Replay and duplicates (F1):** an immutable PendingIntent fixes what
  a command says, not how often it arrives: the launcher can send it
  again, and two taps on one render are the same Intent. The first
  revision's "at most once" had no mechanism and is withdrawn.
  - **The render version alone can't replace it.** The same value and
    second can recur: three writes in one second, a clock moved back,
    or a restore with kept ids. So the version is kept only as a
    staleness check.
  - **Recommended mechanism (S3, G7a):** each render gets a random
    token, which the command's marker consumes before the transaction.
    The marker is removed only after a publish with a new token. A token
    therefore commits **at most once**, whatever the clock or the row's
    history. Repeated sends, duplicate deliveries, other instances of
    the same render and a send after a process death commit at most one
    glass in total.
  - **Stated costs:** rapid taps log one glass per widget update. A tap
    whose command dies after its marker can be lost (never doubled). A
    launcher that sends after every update still adds one glass per
    update, up to the target.
  - **Alternative:** a database command table (schema v8) also meets
    the guarantee, but needs separate approval and isn't recommended.
  - **Gate 13E1** must show the guarantee (Q4). Otherwise direct
    logging stays out and the "Open Water" fallback is recommended
    ([ANDROID_WIDGET_SPEC.md § 6.5](ANDROID_WIDGET_SPEC.md#65-invocation-replay-and-duplicates)).
- **Commit versus refresh (F2):** six outcomes are separated (rejected,
  rolled back, committed, committed but not published, committed but
  reminders not reconciled, unknown after a process death). A
  display-only marker written before the transaction makes an
  interrupted command render as **uncertain** ("Open NextRep to check
  today's Water", no "+1"), never as failed and never with the old value
  as current. A commit is never shown as a failure. Recovery only reads
  storage and never repeats an increment; Hydration Coach is re-planned
  from storage.
  - **An exception alone doesn't establish a rollback.** Only refusals
    and errors before the first write are definite. Anything else is
    unknown, and is recovered from storage.
  - **One serial coordinator** owns the snapshot, the marker and the
    token. Refresh triggers wait for a command and can't clear its
    marker. The receiver refuses every command while a marker exists,
    so a stale launcher view can't log through the uncertain state.
  - **Tests:** fault points K1–K8 cover death before, inside and after
    the commit, during publication and during reconciliation. Injected
    errors F1–F5 and concurrent refreshes X1–X3 cover the rest
    ([ANDROID_WIDGET_SPEC.md § 6.6](ANDROID_WIDGET_SPEC.md#66-command-outcomes-and-recovery),
    [§ 6.6.1](ANDROID_WIDGET_SPEC.md#661-ownership-and-serialization-of-the-widget-files)).
- **Security findings:** threats T1–T20 and residuals R-W1–R-W10
  ([ANDROID_WIDGET_SPEC.md § 7](ANDROID_WIDGET_SPEC.md#7-security-threat-model)).
  The receiver is not exported, so other apps can't reach it. Nothing in
  an intent is trusted beyond ids, a date, a render version and a render
  token, all re-checked before or inside the transaction. The launcher
  can repeat a token, which commits at most once (T5); a launcher that
  sends after every update adds one glass per update, up to the target
  (R-W1);
  the widget tap only opens NextRep (no background activity launch from
  "+1"); no permission, no network, no lock-screen exposure. **The
  release audit gap is real today:** CI has no exported-component
  allowlist, so a new receiver would pass unnoticed. 13E2 adds the
  allowlist before any widget ships.
- **Probe 13E1 (P1–P24) and separate verdicts (F3):** the read-only
  widget has its own criteria (RO1–RO9) and verdict; the interactive
  widget has fifteen mandatory criteria (Q1–Q15: one tracking path,
  engine and database lifecycle, transactional eligibility, replay,
  rapid taps, concurrency, instances, process death, stale commands,
  intent writes, headless migration, reminders, lock-screen and hub
  privacy, network, battery), each with its early-probe, implementation
  and release stage. Unauthorized physical checks are **NOT RUN**, never
  PASS. A 13E1 GO authorizes building, never shipping; an open security,
  data-integrity or privacy item blocks shipping interactive logging
  ([ANDROID_WIDGET_SPEC.md § 9](ANDROID_WIDGET_SPEC.md#9-feasibility-probe-and-go--no-go-criteria-13e1)).
  **Fallback if NO-GO:** a clearly labelled **"Open Water"** action that
  opens NextRep at the Water card (it never logs), or v1.5.

## H. Weekly Focus, schema and backup implications

- **Design:** one existing habit per **Arc week**, chosen, replaced or
  cleared **for the current week only** (by the device's date), shown as
  one line on Today and as a row in the Weekly Review; no XP,
  achievement, streak, goal or reminder effect; read-only while paused;
  Room to grow becomes the picker's suggestion (rules WF-1–WF-11,
  [WEEKLY_FOCUS_SPEC.md § 3](WEEKLY_FOCUS_SPEC.md#3-product-rules-proposed)).
- **History under clock rollback (F4):** a week's status is computed from
  today's date, so a clock moved back into the previous week, after the
  latest stored write and with nothing stored since, makes that week
  current again, and no offline guard can tell. The first revision's
  "frozen when final" is withdrawn. The rule is now narrower and honest:
  completed and ended Arcs are history for good (stored status); inside
  the active Arc, only the device's current week is ever written, and a
  write is refused whenever stored evidence (activity, resume, the
  latest stored instant, a later week's row) shows the clock moved back.
  A clear keeps a **cleared row**, so it stays evidence. No extra
  persistent state; a high-water-mark alternative is documented and not
  recommended (G10b,
  [WEEKLY_FOCUS_SPEC.md § 5.1](WEEKLY_FOCUS_SPEC.md#51-clock-rollback-and-historical-immutability)).
- **Usefulness:** it adds intention where Room to grow only describes the
  past week; its whole value is the daily line on Today. **CONDITIONAL
  GO**, last in the cycle, movable to v1.5 at Gate 13E3.
- **Schema:** **v8**, one additive table `weekly_focus`, keyed by Arc week
  number (never a date), with a nullable `habit_id` for cleared rows and
  a `changed_at` instant that joins the rollback evidence, cascading with
  its Arc and habit; no existing row rewritten. The native Focus Guard
  gate moves from exactly 7 to exactly 8 in the same phase.
- **Backup:** **format 5** (write 5, read 1–5), a required, possibly empty
  `focus` list per Arc (`habitId` null for a cleared row), validated
  against the Arc's weeks; the validator checks structure only, matching
  the narrower history rule. **Every v1.4.0 export would be format 5,
  which v1.3.0 refuses** with its existing "newer version" message. The
  release notes must say so.
- **If Weekly Focus moves to v1.5:** v1.4.0 stays **schema v7 / format
  4**, with no migration and full backup compatibility in both
  directions.

## I. Accessibility and technical debt

| Item (v1.3.0 deferral) | Plan | Phase | Needs | Evidence required |
|---|---|---|---|---|
| **U-1** TalkBack speech continuity during completion sounds | listen on the OnePlus with TalkBack on: complete a habit, a Perfect Day; note whether speech is cut | 13H | explicit owner authorization for the phone | the owner's listening result recorded; NOT RUN stays NOT RUN until then |
| **U-2** TalkBack swipe order and double-tap | swipe through Today, Journey, the Settings hub, Focus Guard and the new help sheet; double-tap each action | 13H | the same authorization | order recorded per screen; failures fixed with tests |
| Physical Perfect Day sound | complete the last habit of a day on the phone | 13H | the same authorization | heard by the owner |
| Wired headphones | only if the owner has wired headphones | 13H | the owner's hardware | heard by the owner, or recorded as NOT AVAILABLE |
| 1 s late-sound cutoff | attempt to reproduce on the phone; keep the automated coverage | 13H | the same authorization | reproduced or "not reproducible" again; never "passed" without it |
| OxygenOS background scheduling | the honest status and guidance of § J; then the OEM matrix | 13D (copy), 13H (matrix) | authorization per device | observed delays recorded; no timing promised |
| Four stale iOS integration smokes (phases 3–6) | refresh their expectations to the shipped behaviour (32 achievements, today's targets and labels), run on the iOS simulator | 13H | none (simulator) | all four pass on the simulator, or each remaining failure explained; no iOS product scope added |

**New accessibility requirements from v1.4:**

- **Redesign:** X1–X10 of [UI_UX_V1_4_SPEC.md § 10](UI_UX_V1_4_SPEC.md#10-accessibility).
  These cover 48 dp labelled targets, the scheme contrast fix, the layout
  matrix including landscape, reduced motion for the new sheet, hardware
  keyboard and Esc, insets with both navigation modes, and labelled
  progress. The screens never guideline-checked so far (Onboarding,
  New Arc, Insights, Focus Guard and its picker, Reminders, Data &
  Backup) get checks in 13B–13D.
- **Widgets:** every element has a content description; text in sp
  respecting the launcher's font scale; "+1 glass" ≥ 48 × 48 dp and
  announced as "Log one glass of water, 3 of 8 today" (W24); state in
  words, not colour; the date stamp spoken. The widget spec's acceptance
  criteria (A11, W24) apply.
- **Known items carried:** C-4 (closed by P6), H-3 (the reorder animation
  under reduced motion; stays deferred unless 13C touches the list), the
  emoji label, the binary tile's two targets and the Habits cards'
  semantics [device].

## J. Focus Guard reliability

**What v1.3.0 does [src].** One unique periodic WorkManager job (15
minutes, `KEEP`, no constraints) hands each check to a non-exported
provider in `:focus_guard`. Android may run it much later (Doze, standby
buckets, OEM policy), and not at all after a force-stop until NextRep is
opened. WorkManager reschedules after a reboot by itself (Phase 12I § V10
reboot PASS). Usage Access and notification state are already detected
(`FocusGuardUsage.usageAccessGranted`, `FocusGuardNotifier.nudgesAllowed`).
**No record of the last check exists:** only the last nudge date is
stored.

**The accepted limitation.** On the owner's OnePlus (OxygenOS, Android 16),
OxygenOS held the job while NextRep was in the background, with only
`BACKGROUND_NOT_RESTRICTED` unsatisfied. It ran, and posted exactly one
nudge, when the app was opened
([PHASE_12I.md § V8](PHASE_12I.md#v8-focus-guard-live-test)). This is
OEM job policy, not a NextRep bug. It can't be fixed without the tools
that are out of bounds, so v1.4 makes it **honest and actionable**
instead.

| # | Improvement | Mechanism (no new permission unless stated) | Verdict | Phase |
|---|---|---|---|---|
| J1 | Honest delayed-check wording on screen: "Checks run when Android allows; they can be delayed." No "every 15 minutes" promise; the details go in the help sheet | copy | **GO** | 13D |
| J2 | A clear missing-permission state: a prerequisites checklist (Usage Access → apps → budget → notifications) and a switch that names what is missing | UI over existing detection | **GO** | 13D |
| J3 | "Open notification settings" on the Notifications card | `Settings.ACTION_APP_NOTIFICATION_SETTINGS` (API 26+; app details on API 24–25); one small native channel method | **GO** | 13D |
| J4 | A generic battery link: "Open NextRep's app settings", where the user can allow background use | `ACTION_APPLICATION_DETAILS_SETTINGS` with the package URI; no permission | **GO** | 13D |
| J5 | Generic guidance in the help sheet: "Some phones limit background work for apps you haven't opened recently. If reminders come late, allow NextRep to run in the background in your phone's battery settings." No brand-specific promise | copy | **GO** | 13D |
| J6 | Detect "Restricted" battery use and say so, with J4's link | `ActivityManager.isBackgroundRestricted()` (API 28+, read-only, no permission) | **CONDITIONAL**: only if 13H shows it reports the OxygenOS case (unknown from 12I) or a real "Restricted" setting on the emulator; otherwise it would be silent on the phones that need it | 13D, verified 13H |
| J7 | "Last checked at 10:42" and a stale hint when no check has run for a long time while Focus Guard is on ("Android hasn't run a check since 10:42") | the check writes its completion time to a small app-private file in `noBackupFilesDir` from `:focus_guard` (no schema change, not in backups); JVM tests; shown as past fact only, never a prediction | **CONDITIONAL**: a native write path needs owner approval; worth it only with J1 | 13D |
| J8 | Scheduler state from `WorkInfo` (enqueued / running / cancelled); WorkManager 2.10.1 also exposes `nextScheduleTimeMillis` and `stopReason` | `WorkManager.getWorkInfosForUniqueWork` | **DEFER**: the app already re-ensures the job on launch and resume, so "not scheduled" is transient; a next-run time would read as a promise | — |
| J9 | Opening the battery-optimisation list | `ACTION_IGNORE_BATTERY_OPTIMIZATION_SETTINGS` (no permission) | **DEFER**: J4 reaches the same switches on most phones with one route; revisit after the OEM matrix | — |
| J10 | Manufacturer-specific deep links (autostart, "sleeping apps", OEM battery managers) | undocumented, version-specific intents | **DEFER** (fragile; can crash or open the wrong page) | — |
| J11 | Asking to be exempted from battery optimisation | `ACTION_REQUEST_IGNORE_BATTERY_OPTIMIZATIONS` needs `REQUEST_IGNORE_BATTERY_OPTIMIZATIONS` | **NO-GO** (a new permission and a forced exemption) | — |
| J12 | Shorter intervals, expedited work, exact alarms, a persistent or foreground service, a "heartbeat" | WorkManager's 15-minute floor; expedited work needs a foreground service below API 31; exact alarms need a permission | **NO-GO** | — |
| J13 | Accessibility service, VPN monitoring, notification listener, overlays, app blocking | — | **NO-GO** (out of bounds; Focus Guard stays a gentle reminder) | — |
| J14 | A check when NextRep opens | the meter already reads usage live on open; a nudge while NextRep is in front has no purpose | **NO-GO** (no user value) | — |
| J15 | Reboot and process-restart recovery | WorkManager's own rescheduling; `ensureScheduled` on launch | **No change** (qualified in 12I); kept in the matrix | 13H |

**Future qualification matrix (13H, each device only with explicit
authorization; emulator otherwise):** Pixel (stock Android 14 and 16),
Samsung (One UI: "sleeping apps"), Motorola, OnePlus (OxygenOS, the 12I
phone) and Xiaomi (HyperOS / MIUI: autostart, battery saver). For each:
NextRep closed for 1–3 h with the budget reached; after a reboot; after a
force-stop; battery "Unrestricted", "Optimized" and "Restricted". Record
the observed delay and whether J1 / J6 / J7 tell the truth. **Never record
or promise a timing.**

## K. Optional encrypted backup feasibility

**Today [src]:** the backup is plain JSON with a SHA-256 checksum, which
detects corruption but is not security; the UI says it isn't encrypted
before export (E69, E71). Export goes only where the user chooses; there
is no upload.

| Option | For | Against | Verdict |
|---|---|---|---|
| (1) Keep the plain format and the visible warnings | no new code, no lock-out risk; already honest | a file in a careless location exposes reflections | **Keep** (the default in every case) |
| (2) Optional password-encrypted export | protects a backup at rest wherever it is stored | new crypto dependency or native code on two platforms; a new envelope; forgotten passwords are unrecoverable; restore must stay as strict as today | **DEFER** to its own feasibility phase |
| (3) Rely on user-chosen secure storage (an encrypted folder, a password manager) | no app change | the app can't verify it | Mention in copy only if the owner wants (no rule change) |

**What a correct design would need** (for the later phase, not built):

- **Authenticated encryption only:** AES-256-GCM (or
  ChaCha20-Poly1305) from a vetted implementation, a random 96-bit nonce
  per file, the header bound as associated data. **No custom algorithm,
  mode or KDF construction.**
- **Password-based key derivation:** Argon2id (memory-hard; preferred)
  or PBKDF2-HMAC-SHA256 with a high iteration count, with a random
  128-bit salt and the parameters stored in the header, chosen by
  benchmarking on a minSdk-class device under the 16 MiB size cap.
- **Versioned envelope:** a new outer format ("encrypted backup v1":
  magic, KDF id and parameters, salt, nonce, ciphertext + tag) whose
  plaintext is **exactly** a current-format backup. Decryption then feeds
  the existing codec and validator unchanged, so every restore rule
  stays. Plain backups keep working; v1.3.0 must refuse an encrypted file
  cleanly (a test against the v1.3.0 reader).
- **Dependencies:** the app's `crypto` package has hashes and HMAC only
  (no AEAD, no KDF). Options are a new Dart dependency (e.g.
  `cryptography` or `pointycastle`, each needing a supply-chain,
  maintenance and performance review) or platform crypto on both
  platforms. Android's `javax.crypto` has AES-GCM, but
  `PBKDF2WithHmacSHA256` only from API 26 while minSdk is 24, and has no
  Argon2. iOS has CommonCrypto PBKDF2 and CryptoKit AES-GCM. Two native
  implementations would need shared test vectors.
- **Forgotten password:** no recovery by design. No stored password,
  key, hint or escrow. The export screen must say so plainly (class C).
- **Tamper and corruption:** any change fails the tag. A wrong password
  and a damaged file are indistinguishable and must be reported as one
  message ("Wrong password, or the file is damaged. Nothing was
  changed.").
- **Restore validation:** decrypt fully in memory under the size cap,
  then the existing parse, validate and replace sequence; nothing is
  written before validation succeeds.
- **No cloud upload, no telemetry, no key leaves the device.** Passwords
  in Dart strings can't be reliably wiped from memory; that is noted, not
  hidden.

**Verdict: DEFER** (G13). It is too large and too security-sensitive to
add to a UI release. A rushed version would weaken the restore path,
which is the one place where NextRep can't afford a mistake. Recommended:
a separate v1.5+ feasibility phase (dependency decision, KDF benchmark,
test vectors, threat model) before any implementation is approved.

## L. Phase order and dependencies

The owner's phase names are kept. One reordering is recommended:

**`13A → 13B → 13E1 → 13C → 13D → 13E2 → 13E3 → 13F → 13G → 13H → 13I`**

- **13B first:** shared components and the help sheet are built once, so
  13C and 13D restyle each screen once.
- **13E1 (widget probe) before the screen work:** it retires the largest
  technical risk while scope is still cheap to change. It is a temporary,
  debug-only probe removed before its final commit (the Phase 11A model).
  It touches no screen, so it doesn't collide with 13C / 13D.
- **No persistence foundation first:** unlike v1.3 (where 12E1 existed
  because Weekly Review and the Calendar would otherwise have been built
  on arithmetic that pauses then replaced), nothing in v1.4 builds on
  Weekly Focus's storage. Widgets keep state in a snapshot file, help is
  stateless, and the UI reads existing read models. Putting schema v8
  first would make v1.4.0 a migration release before anyone knows whether
  Weekly Focus stays. 13C reserves the focus line's place on Today, so 13G
  only fills it in. This avoids the rework 12E1 was introduced to prevent.
- **The canonical command is built once, in 13E3,** and Today moves onto
  it there; 13C doesn't touch tracking call sites.
- **Weekly Focus last (13F, 13G), conditional:** Gate 13E3 confirms it
  stays in v1.4.0 or moves to v1.5 unchanged.
- **Solo-maintainer scope:** the committed part (13B, 13C, 13D, 13E2,
  13H, 13I) is a complete release by itself; the two conditional blocks
  can each move to v1.5 without touching the rest (the staged alternative
  in [V1_4_ROADMAP.md](V1_4_ROADMAP.md#staged-alternative)).

Dependencies and gates: [V1_4_ROADMAP.md](V1_4_ROADMAP.md#dependencies).

## M. Gate 13A owner decisions

**Outcome (recorded in § R):** after the independent review and
re-review, PR #34 was merged and the owner authorized Phase 13B on the
basis of the recommendations below. That is a **planning approval**: it
authorizes no other implementation phase and qualifies nothing for
production. The text below is kept as it was written for the gate.

**Nothing below is approved.** The owner accepted the broad product
direction and the planning candidates. Each decision here is a
recommendation that waits for the owner after independent review. No
implementation phase starts before Gate 13A.

### Summary

| # | Decision | Recommendation | Verdict | Owner |
|---|---|---|---|---|
| G1 | v1.4.0 product theme | "Arc Companion — Simpler, Smarter, Closer"; UI/UX first; committed + conditional + deferred scope | **GO** | pending |
| G2 | UI/UX redesign scope | priorities P1–P11 only; Today's header to 3 actions; Focus Guard promo off Today | **GO** | pending |
| G2a | "Log to goal" for count / duration habits | not in v1.4 (a tracking-rule change) | **DEFER** (v1.5) | pending |
| G3 | Navigation changes | keep 4 tabs and the router; add `/settings` hub and `/settings/hydration`; shorter paths to Weekly Review and Insights | **GO** | pending |
| G4 | Design-system direction | extend the Winter tokens and components; no UI library; dark only; 16 / 24 gutters, 600 dp width | **GO** | pending |
| G5 | Contextual-help behaviour | one help button + bottom sheet with constant text; A / B / C classification; class C never behind help | **GO** | pending |
| G6 | Arc Progress widget | in v1.4.0; snapshot from Dart; no headless code | **GO** (after 13E1's component findings) | pending |
| G7 | Interactive Quick Hydration widget | only if every interactive criterion Q1–Q15 passes at the 13E1 probe stage and G7a / G7b are approved; ships only if Q1–Q15 pass at the implementation and release stages; else "Open Water" fallback or v1.5 | **CONDITIONAL** | pending |
| G7a | Widget command semantics (replay and duplicates) | a random render token per render, consumed by the command's marker before the transaction: at most one commit per token, whatever the clock; the render version kept as a staleness check only; rapid taps log one glass per update; no database or backup-format change. Not approved, or not shown at 13E1 → no direct logging in v1.4.0, the fallback | **GO** (if G7 proceeds) | pending |
| G7b | Uncertain widget outcomes and marker ownership | outcomes unknown unless established; a display-only marker owned by one serial coordinator; refreshes can't clear it; commands refused while it exists; recovery only from storage; never an automatic repeat | **GO** (if G7 proceeds) | pending |
| G8 | Widget implementation strategy | `AppWidgetProvider` + `RemoteViews` in Kotlin; no dependency; probe A2 then A1 for the writer | **GO** | pending |
| G9 | Widget privacy and lock screen | counts and "Water" only; home screen only; snapshot not backed up; no setting in v1.4; 7-day snapshot horizon | **GO** | pending |
| G10 | Weekly Focus selection rules | current week only; not while paused; only the current week is ever written | **GO** (if Weekly Focus ships) | pending |
| G10b | Weekly Focus history under clock rollback | evidence-guarded current week, cleared rows kept as evidence; no promise of irreversible weeks; no extra persistent state | **GO** (if Weekly Focus ships) | pending |
| G11 | Weekly Focus persistence and backup | schema v8 + format 5 (no format-4 variant); in v1.4.0 only if Gate 13E3 confirms | **CONDITIONAL** | pending |
| G12 | Focus Guard reliability | J1–J5 GO; J6–J7 CONDITIONAL; J8–J10 DEFER; J11–J14 NO-GO | **GO** (J1–J5) | pending |
| G13 | Optional encrypted backups | keep plain + warnings; a separate feasibility phase later | **DEFER** | pending |
| G14 | Accessibility and technical debt | close the seven deferrals in 13H with evidence; physical items only with authorization; iOS smokes refreshed on the simulator | **GO** | pending |
| G15 | Final phase ordering | `13A → 13B → 13E1 → 13C → 13D → 13E2 → 13E3 → 13F → 13G → 13H → 13I`, with the staged alternative | **GO** | pending |

### G1. v1.4.0 product theme and scope

| | |
|---|---|
| Recommended | "Arc Companion — Simpler, Smarter, Closer". UI/UX improvement is the primary objective. Committed: design system, core screens, Settings and contextual help, Arc Progress widget, accessibility and debt. Conditional: Quick Hydration widget, Weekly Focus. Deferred: encrypted backups, OEM deep links |
| Alternatives | (a) everything committed (one large release); (b) UI only, all widgets and Weekly Focus in v1.5 |
| Evidence | § E (28 audited areas, 10 high-value findings); § G, § H (the two conditional items carry the technical risk) |
| User benefit | a calmer, faster app now, without waiting for the riskiest pieces |
| Technical cost | about nine phases; each conditional block removable without rework |
| Security | no new permission, dependency or network; one new Android surface (widgets), audited |
| Risk | scope creep for a solo maintainer; mitigated by the staged alternative |
| Dependencies | none (this gate) |
| Verdict | **GO** |

### G2. UI/UX redesign scope

| | |
|---|---|
| Recommended | Only priorities P1–P11 ([UI_UX_V1_4_SPEC.md § 6](UI_UX_V1_4_SPEC.md#6-screen-redesign-priorities)). Today's header shows Achievements, Settings and More; Share, Edit habits and Pause in More; Reminders and Sound via the hub; the Focus Guard promo moves to the hub; a "This week" line on Today. No rule, stored value or tracking call changes. **G2a:** "Log to goal" deferred to v1.5 |
| Alternatives | (a) restyle every screen; (b) tokens only, no layout change; (c) keep five header actions |
| Evidence | 5 header actions and a one-item menu (`today_screen.dart:356-383`); setup's three "Start" buttons; the hub's duplicate buttons (`saved_setup_screen.dart:95-107`); numeric actions are only `increment` / `decrement` (`habit_progress_rules.dart:6-20`) |
| User benefit | daily actions first; fewer competing controls; one clear start |
| Technical cost | 13C is the largest UI phase (Today is the most-tested screen) |
| Security | none |
| Risk | moving Reminders and Sound one level deeper; the promo less visible; test churn (listed in the spec § 5.5) |
| Dependencies | G4 (components), G3 (hub entry) |
| Verdict | **GO**; G2a **DEFER** |

### G3. Navigation changes

| | |
|---|---|
| Recommended | Keep the four tabs, `go_router`, every route and redirect. Add `/settings` (hub) and `/settings/hydration`. Entry to the hub from Today (active and paused), History, Summary and the setup hub. Weekly Review from Today; Insights from Summary; Path / Calendar remembered for the session |
| Alternatives | (a) a fifth "Settings" tab (crowds the bar; settings are rare); (b) a drawer (hidden); (c) keep the scattered entries |
| Evidence | 29 entry points to 5 destinations, no hub, Reminders unreachable from a finished Arc ([UI_UX_V1_4_SPEC.md § 2.0](UI_UX_V1_4_SPEC.md#20-navigation-model-src)) |
| User benefit | one place for every setting in every state |
| Technical cost | two additive routes; entry-point changes |
| Security | none: navigation only; deep links to the new routes only display |
| Risk | users of the Today bell lose a one-tap path (Journal keeps its bell) |
| Dependencies | G4 (`SettingsRow`), G2 |
| Verdict | **GO** |

### G4. Design-system direction

| | |
|---|---|
| Recommended | Extend `WinterColors` / `WinterSpacing` / `WinterRadii` / `WinterMotion`; fix the scheme's on-roles; add `WinterText`; one component set; component themes; gutters 16 (tabs) and 24 (pushed screens); 600 dp width; dark only (light theme deferred); no UI library |
| Alternatives | (a) a third-party design package (a new dependency, a different look); (b) leave components per feature |
| Evidence | [UI_UX_V1_4_SPEC.md § 3](UI_UX_V1_4_SPEC.md#3-design-system-audit): 2.61 / 2.71:1 on-roles; 5 pills; 4 bars; 8 dialog patterns; 40–56 dp button heights; 643 spacing-token uses already |
| User benefit | consistent, more legible, more predictable screens |
| Technical cost | 13B: components, themes, test helpers; mostly mechanical migration |
| Security | none |
| Risk | accidental visual change in 13B; mitigated by DS10 (no behaviour, copy or navigation change) |
| Dependencies | none |
| Verdict | **GO** |

### G5. Contextual-help behaviour

| | |
|---|---|
| Recommended | One `ContextualHelpButton` + `ContextualHelpSheet` ([UI_UX_V1_4_SPEC.md § 9](UI_UX_V1_4_SPEC.md#9-contextual-help-component)); the A / B / C classification of § 5; Focus Guard's "How it works" card replaced; class C never behind help |
| Alternatives | (a) dialogs (block the screen, worse at large text); (b) expandable sections (keep the text on screen); (c) a central Help screen (a navigation dead end) |
| Evidence | one "How it works" (`focus_guard_settings_screen.dart:487-528`); 10 repeated-copy clusters; 78 inventoried texts |
| User benefit | shorter screens; explanations still one tap away |
| Technical cost | one component; content in 13D; test updates listed |
| Security | none (constant text, no network, no links out) |
| Risk | hiding something that matters; mitigated by D3's per-item visibility tests for class C |
| Dependencies | G4 |
| Verdict | **GO** |

### G6. Arc Progress widget

| | |
|---|---|
| Recommended | Ship in v1.4.0 (13E2): read-only, fed by a Dart-written snapshot with today's and the next six dates, rendered natively; tap opens NextRep |
| Alternatives | (a) defer to v1.5; (b) a native reader of the database (rejected: a second `DayRules` / history engine) |
| Evidence | `positionOn` / `dayTitle` and `DayCompletion` already compute every state; no widget infrastructure exists ([ANDROID_WIDGET_SPEC.md § 2](ANDROID_WIDGET_SPEC.md#2-what-exists-confirmed)) |
| User benefit | progress at a glance on the home screen |
| Technical cost | snapshot writer, provider, layouts, midnight re-render, CI component allowlist |
| Security | a new provider (exported flag decided by the probe, `BIND_APPWIDGET` if exported); no permission; snapshot not backed up |
| Risk | launcher differences; a stale render (always dated) |
| Dependencies | 13E1 (component findings), G8, G9 |
| Verdict | **GO** (after 13E1's component findings) |

### G7. Interactive Quick Hydration widget

| | |
|---|---|
| Recommended | Build in 13E3 **only if** Gate 13E1 is GO: every interactive criterion Q1–Q15 PASS at the early-probe stage on the emulator ([ANDROID_WIDGET_SPEC.md § 9.4](ANDROID_WIDGET_SPEC.md#94-quick-hydration-widget-interactive)), and G7a and G7b approved. Ship only if Q1–Q15 also pass at the implementation and release stages; any open security, data-integrity or privacy item, or a NOT RUN on required evidence (the OxygenOS lock-screen and hub check), blocks shipping. Otherwise the owner chooses the labelled "Open Water" fallback (opens the app; never logs) or v1.5 |
| Alternatives | (a) native Kotlin logging (rejected: a second tracking engine and direct SQLite writes); (b) a duplicate water log (rejected); (c) build without a probe (rejected) |
| Evidence | one write path through `perform`; increment capped and re-read inside the transaction; XP insert-or-ignore; reminder plugin per-engine cache and unsynchronised SharedPreferences write; `shareAcrossIsolates` doesn't cross engines |
| User benefit | log a glass without opening the app |
| Technical cost | the highest of the release: engine strategy, coordinator, headless entry point, eligibility inside the transaction, result rendering, refresh on resume |
| Security | a non-exported receiver; explicit immutable PendingIntents; ids, a date, a render version and a render token, re-checked before and inside the transaction; no permission or network (T1–T20) |
| Risk | two writers if the hand-over is wrong; cold-start time; OEM launcher behaviour; residuals R-W1–R-W10 ([ANDROID_WIDGET_SPEC.md § 7.1](ANDROID_WIDGET_SPEC.md#71-residual-risks)) |
| Dependencies | 13E1, 13E2, G7a, G7b, G8 |
| Verdict | **CONDITIONAL** |

### G7a. Widget command semantics: replay and duplicates

| | |
|---|---|
| Recommended | S3: each render that offers "+1" carries a random 128-bit render token, kept in the snapshot. A command proceeds only with the current token and no marker; writing its marker consumes the token; the marker is deleted only after a publish with a new token. At most one commit per token, whatever the clock or the row's history (the required replay guarantee, RG); no command is ever repeated by NextRep (H4, H5, H6). The render version (value, `updated_at` second) stays as a staleness check inside the transaction (H7) ([ANDROID_WIDGET_SPEC.md § 6.5](ANDROID_WIDGET_SPEC.md#65-invocation-replay-and-duplicates)) |
| Alternatives | S0 per-tap counting (rejected); S1 the render version alone (can recur: same-second writes, a clock moved back, a restore with kept ids; doesn't meet RG); S1+ a strictly increasing `updated_at` (changes a column that Hydration Coach and backups use, and a restore still reopens it); S2 time-window debounce (heuristic); S4 a command table in the database (meets RG atomically; schema v8 in v1.4.0 even without Weekly Focus; separate approval; not recommended); S5 `FLAG_ONE_SHOT` (defence in depth only) |
| Evidence | a PendingIntent is a reusable token, and an immutable one delivers nothing per tap ([ANDROID_WIDGET_SPEC.md § 2.1](ANDROID_WIDGET_SPEC.md#21-what-a-widget-tap-delivers-platform)); only a decrement brings a value back (`habit_progress_rules.dart:87-89`); a restore into a database that never had an Arc keeps the backup's ids and copies `updated_at` (`drift_backup_store.dart:436-459`, `:332`); `commitDay` re-reads the day inside one transaction |
| User benefit | a launcher glitch or replay never adds glasses the user didn't see; an uncertain tap can't be doubled |
| Technical cost | a token field in the snapshot and in the PendingIntent extras; the coordinator's token check and rotation; `commitDay` reads `updated_at` in the transaction; tests W2, W25–W27, W35, W36 |
| Security | a consumed token never commits again; a host that sends after every update remains bounded only by the target (R-W1) |
| Risk | rapid taps collapse to one glass per update (R-W2); a tap lost if its command dies after the marker (R-W9); the guarantee depends on the coordinator's serial jobs (Q2, Q8) |
| Dependencies | G7, G7b; criteria Q4, Q5, Q7, Q8 |
| Verdict | **GO** (if G7 proceeds), subject to Q4 at 13E1. Direct logging stays out of v1.4.0, and the "Open Water" fallback is recommended, if no mechanism that meets RG is approved (S3, or S4 with its schema approval), or if 13E1 can't show it |

### G7b. Uncertain widget outcomes

| | |
|---|---|
| Recommended | A display-only command marker (`noBackupFilesDir/widgets/command.json`), written before the transaction. While it is dated today, both widgets show today's counts as uncertain, with no "+1" ([ANDROID_WIDGET_SPEC.md § 6.6](ANDROID_WIDGET_SPEC.md#66-command-outcomes-and-recovery), [§ 6.6.1](ANDROID_WIDGET_SPEC.md#661-ownership-and-serialization-of-the-widget-files)). **Outcomes:** unknown unless established; only refusals and errors before the first write are definite, and an exception alone never establishes a rollback. **Ownership:** one process-level coordinator owns the snapshot, the marker and the render token, and runs commands, publications and invalidations one at a time. A refresh (launch, resume, pause, midnight, a Today commit) waits for a command and can't clear its marker. A marker is deleted only after the deleting job has published from storage. Every command is refused while a marker dated today exists, so a stale launcher view can't log through it. **Recovery:** a commit is never shown as a failure; recovery only reads storage; reminders are re-planned from storage; nothing is ever repeated automatically |
| Alternatives | (a) no marker: the widget would show the old value as current after a committed death (rejected); (b) automatic headless recovery reads (more background engine starts; not needed: the app's launch recovers); (c) any publish deletes the marker (rejected: a refresh during a command would show the old value as current) |
| Evidence | `_syncReminders` is best effort and `reconcile` is idempotent from storage (`reminder_service.dart:43-50`); nudge text has no count (`reminder_plan.dart:139`) |
| User benefit | the widget never claims a wrong number and never invites a duplicate glass |
| Technical cost | one small file write per command; the serial coordinator; fault and concurrency tests W28–W34, W37–W43 |
| Security | none new (app-private, not backed up) |
| Risk | uncertain until the app is opened or a later job recovers it (R-W4); a stale nudge for the rest of the day after a failed reconciliation (R-W6); a job that outlives the broadcast's limit may be frozen or killed (R-W10) |
| Dependencies | G7, G9 |
| Verdict | **GO** (if G7 proceeds) |

### G8. Widget implementation strategy

| | |
|---|---|
| Recommended | Hand-written `AppWidgetProvider` + `RemoteViews` in Kotlin; no new dependency. For the interactive writer: probe A2 (one cached engine per process) first, then A1 (forward, else one headless engine through a coordinator) |
| Alternatives | Jetpack Glance (Compose runtime, larger component surface); `home_widget` (new dependency; data in SharedPreferences inside Auto Backup; doesn't solve the writer) |
| Evidence | [ANDROID_WIDGET_SPEC.md § 3](ANDROID_WIDGET_SPEC.md#3-technology-proposed-owner-decision-g8) |
| User benefit | indirect: small, auditable, works from API 24 |
| Technical cost | native layouts and JVM tests; responsive sizes on API 31+ |
| Security | every component chosen and named by us; nothing pulled in by a library |
| Risk | more native code to maintain (the Focus Guard precedent shows it is manageable) |
| Dependencies | 13E1 |
| Verdict | **GO** |

### G9. Widget privacy and lock-screen visibility

| | |
|---|---|
| Recommended | Show counts, the day line and the fixed word "Water" only; no habit names, journal, XP or streak; `home_screen` only, never `keyguard`; snapshot and command marker in `noBackupFilesDir`; no privacy setting in v1.4; snapshot horizon today + 6 dates (G9a) |
| Alternatives | (a) habit names (shoulder-surfing exposure); (b) a setting to choose (more UI for little value); (c) lock-screen widgets (out of scope) |
| Evidence | Auto Backup is on for the database; the home screen is visible to anyone holding the phone |
| User benefit | useful at a glance without exposing private detail |
| Technical cost | none extra |
| Security | limits exposure to counts; keeps the snapshot off backups |
| Risk | OEMs offering widgets elsewhere (probe P8) |
| Dependencies | G6, G7 |
| Verdict | **GO** |

### G10. Weekly Focus selection rules

| | |
|---|---|
| Recommended | Current week only; at most one focus per week; only habits on today; not while paused (G10a); only the current week is ever written; completed and ended Arcs never; evidence-guarded against clock rollback (G10b); Room to grow is the suggestion |
| Alternatives | (b) next week only (unknown dates while a pause is scheduled; nothing after Week 13; orphaned by Restart); (c) both (every cost of b plus two focus lines) |
| Evidence | [WEEKLY_FOCUS_SPEC.md § 4](WEEKLY_FOCUS_SPEC.md#4-which-week-can-be-chosen-proposed-owner-decision-g10), § 5 |
| User benefit | a daily reminder of what matters this week |
| Technical cost | small UI; the rules reuse the Arc-week model |
| Security | none |
| Risk | low value if the Today line is ignored |
| Dependencies | G11 |
| Verdict | **GO** (if Weekly Focus ships) |

### G10b. Weekly Focus history under clock rollback

| | |
|---|---|
| Recommended | Option N: the evidence-guarded current week (WF-5, WF-7, WF-8). Completed and ended Arcs are history for good; inside the active Arc only the device's current week is written, refused whenever activity, a resume, the latest stored instant or a later week's row contradicts the clock. A clear keeps a cleared row. The spec states the residual: a rollback into the previous week that contradicts nothing stored is accepted as a change to that week |
| Alternatives | N′ clear deletes the row (an avoidable hole); F an observed-date high-water mark (new persistent state, writes when screens open, still blind if the app wasn't opened; separate approval); T trusted or monotonic time (network out of bounds; reset by reboot); W write-once per week (changes the feature) |
| Evidence | week status is computed from today (`arc_weeks.dart:177-197`); Cancel pause documents the same offline limit (`arc_pause.dart:207-226`) ([WEEKLY_FOCUS_SPEC.md § 5.1](WEEKLY_FOCUS_SPEC.md#51-clock-rollback-and-historical-immutability)) |
| User benefit | honest rules; a past week's focus is never offered for change |
| Technical cost | a nullable `habit_id` and `changed_at` in the v8 table; validator and tests WF-A19–WF-A21 |
| Security | none (Weekly Focus awards nothing) |
| Risk | the user can change the just-ended week's focus by setting the clock back with nothing stored since (stated, low impact) |
| Dependencies | G10, G11 |
| Verdict | **GO** (if Weekly Focus ships) |

### G11. Weekly Focus persistence and backup migration

| | |
|---|---|
| Recommended | Schema **v8** (one additive `weekly_focus` table keyed by Arc week, cleared rows kept); backup **format 5** (write 5, read 1–5) with a required, possibly empty `focus` list; Focus Guard's native gate 7 → 8; **no** "format 4 when empty" variant (G11a). Whether it ships in v1.4.0 is decided at Gate 13E3 |
| Alternatives | (a) a JSON column or side file (no such storage; side files aren't backed up); (b) derived only (can't record a choice); (c) the format-4 variant (doubles writer tests; no precedent) |
| Evidence | v7 / format 4 shipped in v1.3.0; exact native gate (`FocusGuardStore.kt:140-143`); codec refuses unknown fields |
| User benefit | the choice survives backups and restores |
| Technical cost | migration, generated schemas, codec, validator, native gate, many tests |
| Security | none new; backups reveal nothing beyond habit ids already present |
| Risk | **every v1.4.0 backup becomes unreadable by v1.3.0**; release notes must say so |
| Dependencies | Gate 13E3 (scope check) |
| Verdict | **CONDITIONAL** |

### G12. Focus Guard reliability improvements

| | |
|---|---|
| Recommended | GO: J1 honest wording, J2 prerequisites checklist, J3 notification-settings action, J4 app-settings link, J5 generic battery guidance. CONDITIONAL: J6 "Restricted" detection, J7 "last checked" record. DEFER: J8–J10. NO-GO: J11–J14 (§ J) |
| Alternatives | (a) copy only; (b) OEM-specific deep links; (c) exemptions or foreground work (out of bounds) |
| Evidence | OxygenOS held the job with `BACKGROUND_NOT_RESTRICTED` unsatisfied ([PHASE_12I.md § V8](PHASE_12I.md#v8-focus-guard-live-test)); no last-check record exists; WorkManager 2.10.1 `WorkInfo` API |
| User benefit | understands delays; can fix permission and battery settings from the app |
| Technical cost | copy, UI, one or two small native channel methods; J7 a small file write |
| Security | no new permission; system-settings intents only; no data leaves the device |
| Risk | users still see delays on some OEMs; the copy must not overpromise |
| Dependencies | 13D (UI), 13H (matrix) |
| Verdict | **GO** for J1–J5 |

### G13. Optional encrypted backups

| | |
|---|---|
| Recommended | Keep plain backups with the visible warnings in v1.4.0; a separate v1.5+ feasibility phase for an optional password-encrypted envelope (§ K) |
| Alternatives | (a) build in v1.4 (too large, security-critical); (b) never (leaves the at-rest exposure) |
| Evidence | `crypto` has no AEAD or KDF; Android's PBKDF2-SHA256 needs API 26 (minSdk 24); two platforms; restore must stay as strict |
| User benefit | later: protection at rest; now: none lost (the warning stays) |
| Technical cost | large: dependency or two native implementations, envelope, tests, UX |
| Security | done wrong, it gives false assurance or locks users out |
| Risk | deferring keeps today's exposure, which is disclosed |
| Dependencies | a dependency decision (later) |
| Verdict | **DEFER** |

### G14. Accessibility and technical debt

| | |
|---|---|
| Recommended | 13H closes U-1, U-2, the Perfect Day sound, wired headphones (if available), the 1 s cutoff (if reproducible) and the OEM matrix, **each physical item only with explicit authorization**; the four iOS smokes refreshed on the simulator; the new requirements X1–X10 and the widget rules applied from 13B onwards |
| Alternatives | (a) defer again (the owner's waiver was for v1.3.0 only); (b) emulator-only TalkBack (can't judge swipe order or speech continuity) |
| Evidence | [PHASE_12I.md § W](PHASE_12I.md#w-gate-i--owner-final-decision-30-november-2026) (waived, NOT RUN); the stale smokes fail identically on the baseline (§ E3) |
| User benefit | confidence that TalkBack users can use NextRep; working regression smokes |
| Technical cost | a qualification session; test refresh |
| Security | physical access only as authorized; no private data recorded |
| Risk | a TalkBack failure found late; fixed with tests in 13H |
| Dependencies | owner availability and authorization |
| Verdict | **GO** |

### G15. Final phase ordering

| | |
|---|---|
| Recommended | `13A → 13B → 13E1 → 13C → 13D → 13E2 → 13E3 → 13F → 13G → 13H → 13I`, with the staged alternative (v1.4.0 without Weekly Focus and / or Quick Hydration) |
| Alternatives | (a) the owner's draft order (13E1 after 13D: risk found late); (b) persistence first (a migration before Weekly Focus is confirmed) |
| Evidence | § L |
| User benefit | the UI release isn't held hostage by the riskiest items |
| Technical cost | none extra |
| Security | none |
| Risk | the probe's result changes later phases; that is its purpose |
| Dependencies | G1 |
| Verdict | **GO** |

## N. Risks

| # | Risk | Likelihood / impact | Mitigation |
|---|---|---|---|
| R1 | Headless logging can't keep exactly one writer (two engines, lost pending notifications, migration race) | medium / high | 13E1 probe before any product code (Q2); no automatic repetition; no migration headless; fallback or v1.5 |
| R2 | A new exported component ships unaudited | medium today / high | CI exported-component allowlist and named flags in 13E2, before any widget component |
| R3 | v1.4.0 backups can't be restored into v1.3.0 (if Weekly Focus ships) | certain if shipped / medium | release-note wording; "keep a backup made before updating"; or move Weekly Focus to v1.5 |
| R4 | Today redesign regressions (most-tested screen) | medium / high | 13C keeps tracking calls; test updates listed; layout sweep; emulator check |
| R5 | Scope too large for one maintainer | medium / medium | committed core is complete alone; two conditional blocks movable |
| R6 | Focus Guard still late on some OEMs | high / low-medium | honest copy (J1), actionable settings (J3, J4), matrix in 13H; no timing promise |
| R7 | Home-screen privacy | low / medium | counts only, home screen only, no names (G9) |
| R8 | Hiding a class-C explanation | low / high | per-item visibility tests (D3) |
| R9 | TalkBack on a phone still unverified | medium / medium | 13H with authorization; nothing recorded as passed without evidence |
| R10 | Moving settings off Today hurts discoverability | medium / low | hub reachable in one tap everywhere; Journal bell kept |
| R11 | A2 changes how MainActivity gets its engine for the whole app | medium / high | probe P4; fall back to A1 |
| R12 | Device backups include the database (pre-existing, disclosed) | — / low | unchanged; the widget snapshot and marker are excluded |
| R13 | Repeated sends of the widget's "+1" token inflate Water (launcher glitch, redelivery, replay) | medium / medium | a render token consumed before the transaction (G7a); the render version only refuses stale renders; a host sending after every update stays bounded by the target (R-W1); else the fallback |
| R14 | A committed glass shown as failed, or stale progress shown as current, prompting a duplicate | medium / medium | outcome separation; an error after the first write is unknown, never "failed"; one coordinator owns the marker (G7b); fault points K1–K8, F1–F5, X1–X3 |
| R15 | A 13E1 result mistaken for qualification | low / high | separate stages E / I / R; NOT RUN never PASS; shipping rule of § 9.4 |
| R16 | Weekly Focus's past week changed after a clock rollback that contradicts nothing stored | low / low | the narrower, stated rule (G10b); cleared rows as evidence; no reward at stake |

## O. Validation and deliverables

**Deliverables (Markdown only):**

| File | Change |
|---|---|
| `docs/PHASE_13A.md` | new (this document) |
| `docs/V1_4_ROADMAP.md` | new |
| `docs/UI_UX_V1_4_SPEC.md` | new |
| `docs/ANDROID_WIDGET_SPEC.md` | new |
| `docs/WEEKLY_FOCUS_SPEC.md` | new |
| `PROJECT_STATE.md` | Phase 13A recorded as proposed; PR #33's merge and post-merge CI recorded; v1.3.0 still the latest release |

**Validation performed before the commit:**

- every repository path cited in the five documents exists at the
  phase's head (a script over all backticked and linked paths);
- every relative Markdown link and `#anchor` resolves (a script over the
  six files, using GitHub's heading-anchor rules);
- the diff contains only `.md` files (`git diff --stat`), and
  `git diff --check` is clean;
- no obsolete version claims for new work: schema v8 and format 5 for
  Weekly Focus; v7 and format 4 only for the shipped baseline;
- no secrets, signing material, private data or device identifiers
  (only the public certificate fingerprint and public release facts
  already in the repository);
- no contradictions between the specs on the shared decisions (G6–G11,
  the phase order, the widget privacy rules, the Weekly Focus
  persistence);
- no build, APK, tag, release, emulator or device activity; the signing
  checkout untouched.

**Not done here (by design):** any probe, build, emulator or device
step; any change to code, tests, CI, dependencies, the manifest, the
version or signing.

**Revision 2** repeated the same checks over the revised documents (links
and anchors, cited paths and line ranges, Markdown-only diff,
`git diff --check`, cross-document consistency of G7, G7a, G7b, G10,
G10b, the criteria numbering and the phase gates).

**Revision 3** repeated those checks over the revised documents,
including the new source citations for the version reuse conditions,
and the numbering of H, M, O, P, Q, T, R-W and W.

## P. Independent review corrections (revision 2)

Revision 3 (§ Q) replaced this revision's replay recommendation (the
render version alone) with a render token, and refined F2's outcome and
marker rules. The table below is kept as the record of revision 2.

The independent review of PR #34 (reviewed head `76b7721`, CI run
47263296997 green) accepted the product direction, the UI/UX audit,
contextual help, the design system, the widget feasibility approach,
Weekly Focus and the roadmap, and required four corrections before Gate
13A. This revision is documentation only; nothing was implemented or
probed.

| # | Finding | Resolution | Where |
|---|---|---|---|
| F1 | H4 claimed at-most-once execution without a mechanism; an immutable, reusable PendingIntent doesn't prevent repeated sends | The claim is withdrawn. § 2.1 records what a tap delivers (one reusable token, nothing per tap). § 6.5 separates consecutive taps, repeated sends, duplicate delivery, accidental replay, malicious or malformed intents and process death, and compares six strategies. Recommended: **at most one commit per render version**, checked inside the transaction (no new persistence), with its limits stated (rapid taps collapse; a host sending after every update adds one glass per update up to the target; one-second resolution). Durable alternatives need separate approval. Without the owner's approval of these semantics (G7a), direct logging stays out and "Open Water" is recommended. T5 now has a stated residual; replay probe cases P13–P20 and criteria W25–W27 were added | [ANDROID_WIDGET_SPEC.md § 6.4–6.5](ANDROID_WIDGET_SPEC.md#65-invocation-replay-and-duplicates), § 7 |
| F2 | A successful commit could be confused with a failed refresh | Six outcomes (O1–O6) with what the widget knows and shows. A display-only marker, written before the transaction, makes interrupted commands render as **uncertain**, never as failed and never with the old value as current; a commit is never shown as a failure; recovery reads storage and never repeats an increment; Hydration Coach is re-planned from storage; R-W5 is narrowed and every residual is listed (R-W1–R-W8). Fault points K1–K8, F1, F2 with criteria W28–W34 | [ANDROID_WIDGET_SPEC.md § 6.6](ANDROID_WIDGET_SPEC.md#66-command-outcomes-and-recovery), § 7.1 |
| F3 | The 13E1 GO / NO-GO was one list of probe items | Separate criteria for the read-only widget (RO1–RO9) and the interactive widget (Q1–Q15, all mandatory), each with early-probe, implementation and release stages and a category (security, data integrity, privacy, operations). NOT RUN is never PASS. A 13E1 GO authorizes building, not shipping; any open security, data-integrity or privacy item, or a NOT RUN on required evidence, blocks shipping interactive logging | [ANDROID_WIDGET_SPEC.md § 9](ANDROID_WIDGET_SPEC.md#9-feasibility-probe-and-go--no-go-criteria-13e1) |
| F4 | The Weekly Focus guard didn't prevent changing the previous week after a clock rollback with nothing stored since; a clear erased its own timestamp | Confirmed: week status is computed from today, and no offline guard can tell that rollback apart. "Frozen when final" is withdrawn. Narrower rule: completed and ended Arcs are history for good; only the device's current week is written; writes are refused on stored evidence of a rollback; a clear keeps a cleared row. Every scenario (S1–S10) is tabulated; the backup validator checks structure only; acceptance WF-A19–WF-A21 added. A high-water-mark alternative (new state) is documented and not recommended (G10b) | [WEEKLY_FOCUS_SPEC.md § 3](WEEKLY_FOCUS_SPEC.md#3-product-rules-proposed), [§ 5.1](WEEKLY_FOCUS_SPEC.md#51-clock-rollback-and-historical-immutability), § 6 |

**Unchanged:** the product direction, the owner's UI/UX priorities, the
separate Quick Hydration widget, the contextual information icons, the
phase order and every other recommendation. Weekly Focus stays
conditional on Gate 13E3.

**New owner decisions at Gate 13A:** G7a (command semantics), G7b
(uncertain outcomes), G10b (Weekly Focus history). G7, G9, G10 and G11
were reworded to match. All remain pending.

**Remaining architectural risks:** whether one engine can run NextRep
headless (A2) or hand over safely (A1) is still unproven (Q2); a host
that sends after every update can add glasses up to the target (R-W1);
rapid taps collapse to one glass per update (R-W2); OEM launcher, lock
screen, hub and battery behaviour stays NOT RUN until the owner
authorizes the phone (R-W8), and the OxygenOS lock-screen and hub check
is required before interactive logging can ship; the uncertain state
lasts until the app is opened (R-W4); Weekly Focus's previous week can
be changed after a rollback that contradicts nothing stored (R16).

## Q. Re-review clarification (revision 3)

The re-review of revision 2 (head `2b8269b`, CI run 47356867437 green,
both jobs) accepted F3 and F4, substantially accepted F1 and F2, and
asked for two clarifications. This revision is documentation only;
nothing was implemented or probed.

| # | Residual | Resolution | Where |
|---|---|---|---|
| F1 | The render version `(value, updated_at second)` can recur (ABA), yet H5, § 6.5 and Q4 claimed at most one commit per version without conditions | The version is now a staleness check only, never an identity. The conditions for its reuse are listed with their source evidence: V1 same-second writes, V2 a clock moved back, V3 a restore with kept ids. The spec states that the version alone doesn't meet the required replay guarantee (RG). The documented token-ledger alternatives were evaluated. S3, reduced to one current render token consumed by the command's marker, meets RG with no database or backup-format change, and is recommended. S4, a database table, meets RG with schema v8 and isn't recommended. New tests cover ABA (P21, W35) and stale tokens, including extras replaced through `FLAG_UPDATE_CURRENT` (P22, W36). Gate 13E1 approves direct logging only if Q4 shows RG with the approved mechanism; otherwise the "Open Water" fallback | [ANDROID_WIDGET_SPEC.md § 6.4, § 6.5](ANDROID_WIDGET_SPEC.md#65-invocation-replay-and-duplicates), § 9.4, § 11 |
| F2 | O2 treated an exception as a definite rollback. The marker's lifecycle didn't stop a refresh or a stale launcher view from bypassing an active command | Outcomes are unknown unless established. Only refusals and errors before the first write are definite; every other error, a lost reply and a death after the marker are unknown (O6), recovered from storage and never repeated. One serial coordinator owns the snapshot, the marker and the token (M1–M10). Refreshes wait for a command and can't clear its marker. A marker is deleted only after the deleting job has published from storage. The receiver refuses every command while a marker exists. Added: fault injection (F3–F5), concurrent refreshes (X1–X3), probe questions P23 and P24, and criteria W37–W43 | [ANDROID_WIDGET_SPEC.md § 6.6, § 6.6.1](ANDROID_WIDGET_SPEC.md#661-ownership-and-serialization-of-the-widget-files), § 7 |

**Unchanged:** the product direction, the UI/UX specification, the
roadmap's scope and phase order, Weekly Focus (F4) and the structure of
the 13E1 criteria (F3).

**Owner decisions:** G7a now recommends S3 (a render token) instead of
the render version alone. G7b now covers the marker's ownership and the
unknown-outcome rule. Every Gate 13A decision remains pending.

**Remaining limitations:**

- Rapid taps collapse to one glass per update (R-W2).
- A tap whose command dies after its marker can be lost, never doubled
  (R-W9).
- A host that sends after every update adds one glass per update, up to
  the target (R-W1).
- If a launcher requires `FLAG_UPDATE_CURRENT`, an outdated view can log
  one glass on the stored value (R-W7).
- A job that outlives the broadcast's time limit can be frozen or
  killed, leaving the uncertain state until recovery (R-W10).
- The uncertain state lasts until the app is opened or a later job
  recovers it (R-W4).
- Neither the single-engine architecture (Q2) nor S3's serial
  coordinator is proven before 13E1.

## R. Gate 13A outcome: review, merge and Phase 13B authorization

Recorded in Phase 13B ([PHASE_13B.md](PHASE_13B.md)) on 4 December 2026.

| Item | Record | Evidence |
|---|---|---|
| Independent review | Completed. The review of revision 1 raised F1–F4 (§ P); the re-review of revision 2 accepted F3 and F4 and substantially accepted F1 and F2, with two residual points resolved in revision 3 (§ Q). F1–F4 are corrected **at specification level only**: nothing was implemented or probed | § P, § Q |
| Reviewed final PR head | `7c4319de9f79d4f6caa31322eda65dea79377c8f`; PR-head CI run [47397564557](https://github.com/arunachaleswaranms/NextRep/actions/runs/47397564557): both jobs passed | `gh run view 47397564557` |
| Merge | PR #34 squash-merged **2026-12-04 19:16:00 UTC** as `751df2fc2160d5e80253cf63ef138a81b6611017` | `gh pr view 34` |
| Post-merge CI | Run [47406495451](https://github.com/arunachaleswaranms/NextRep/actions/runs/47406495451) (push to `main`, head `751df2f`): "Format, analyze and test" ✓ (19:37:33 UTC), "Android builds and permission audit" ✓ (19:44:58 UTC) | `gh run view 47406495451` |
| Owner authorization | The owner approved proceeding with **Phase 13B** (design system and shared UI foundations) after the review and merge. No other v1.4 phase (13E1, 13C, 13D or later) is authorized by this record | the owner's Phase 13B brief |

**Nature of the approval.** Gate 13A is a **planning approval**: the
direction, scope and phase order of § M stand as the plan. It is not an
implementation approval for any phase other than 13B, and it is not a
production qualification of anything. Each later phase keeps its own
gate, and v1.4.0's release keeps its own qualification (13I).

**Recommended decisions and their status** (as recommended in § M; the
owner's authorization of 13B proceeds on this basis):

| # | Decision | Status after Gate 13A |
|---|---|---|
| G1 | v1.4.0 theme and committed / conditional / deferred scope | GO (planning) |
| G2 | UI/UX redesign scope P1–P11 | GO (planning); implemented in 13C / 13D, each with its own gate |
| G2a | "Log to goal" | **DEFERRED** to v1.5 |
| G3 | Navigation: `/settings` hub, `/settings/hydration` | GO (planning); 13D |
| G4 | Design-system direction | GO; **implemented in 13B** |
| G5 | Contextual-help behaviour | GO; component in 13B, content in 13D |
| G6 | Arc Progress widget | GO after 13E1's component findings; not authorized yet |
| G7 | Interactive Quick Hydration widget | **CONDITIONAL** on Gate 13E1 (Q1–Q15 at every stage, G7a, G7b) |
| G7a / G7b | Widget replay semantics (render token) / uncertain outcomes and marker ownership | GO only if G7 proceeds; to be shown at 13E1 |
| G8, G9 | Widget implementation strategy; widget privacy | GO (planning); 13E1 / 13E2 |
| G10, G10b | Weekly Focus rules; history under clock rollback | GO only if Weekly Focus ships |
| G11 | Weekly Focus persistence (schema v8, backup format 5) | **CONDITIONAL** on the scope decision at Gate 13E3 |
| G12 | Focus Guard reliability J1–J5 | GO (planning); 13D |
| G13 | Optional encrypted backups | **DEFERRED** (a separate feasibility phase) |
| G14 | Accessibility and technical debt | GO (planning); physical items only with explicit authorization |
| G15 | Phase order `13A → 13B → 13E1 → 13C → 13D → 13E2 → 13E3 → 13F → 13G → 13H → 13I` | GO (planning) |

### R.1 Mandatory additional probe conditions for Phase 13E1

Carried forward with the authorization, as **future qualification
requirements only**. Nothing was implemented or probed in 13A or 13B;
13B does not touch Android widgets. Each must be shown at the 13E1
probe stage, alongside Q1–Q15 of
[ANDROID_WIDGET_SPEC.md § 9.4](ANDROID_WIDGET_SPEC.md#94-quick-hydration-widget-interactive),
or interactive logging stays out of v1.4.0:

1. An outstanding command marker across midnight, a timezone change or
   a clock rollback must never let a consumed render token become
   reusable.
2. Future-dated snapshot entries must never authorize logging without
   validated current-day state.
3. A stale launcher view cannot bypass unresolved command recovery.

NOT RUN is never PASS for these, as for Q1–Q15.
