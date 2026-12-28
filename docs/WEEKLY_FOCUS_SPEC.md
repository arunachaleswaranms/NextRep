# Weekly Focus specification (NextRep v1.4.0, conditional)

The product rules, storage design, backup compatibility and acceptance
criteria for **Weekly Focus**: the user picks one existing habit to give
extra attention for an Arc week. Nothing here is implemented. It
re-evaluates the deferred proposal of
[PHASE_12A.md § I](PHASE_12A.md#i-feature-c-weekly-focus-feasibility--defer)
against the shipped v1.3.0 source. Decisions and the owner gate are in
[PHASE_13A.md](PHASE_13A.md); phases in [V1_4_ROADMAP.md](V1_4_ROADMAP.md).

Labels: **CONFIRMED** (verified in the source at `main` `6cfec77`),
**PROPOSED** (a decision of this spec), **UNRESOLVED** (owner decision or
later qualification). Everything is PROPOSED unless it says otherwise.
`T` is today's local date (`Clock.today()`).

**Revision 2** (independent review of PR #34): a week's focus is no
longer promised to be finalized irreversibly. Offline, NextRep can only
refuse a write when stored evidence shows that the clock moved back; the
rules now say exactly that (WF-5, WF-7, WF-8, § 5.1), a clear keeps a
**cleared row** so that it stays evidence, and the backup validator and
acceptance criteria follow the narrower rule. Owner decision G10b.

**Status in the roadmap: CONDITIONAL.** Weekly Focus is the only v1.4
candidate that needs a migration and a new backup format. It runs last
(13F persistence, 13G UI), and the owner confirms at Gate 13E3 whether it
stays in v1.4.0 or moves to v1.5 unchanged.

**Implementation status (13 Dec 2026).** Gate 13E3 kept Weekly Focus in
v1.4.0 (E3-G11). **Phase 13F** implements § 6 (schema v8, backup format 5,
the validator rules, the repository and service with the evidence guard,
Focus Guard's gate) and the storage half of § 9, with no UI:
[PHASE_13F.md](PHASE_13F.md). Its interpretations within this spec (the
ended-Arc rule of § 6.4 in challenge-day numbers, second-precision
instants, format 4 refusing a `focus` field) are recorded in
[PHASE_13F.md § 3](PHASE_13F.md#3-interpretations-and-implementation-notes).
§ 7 (user flows), the suggestion and the copy remain for Phase 13G. The
rules of this spec are unchanged.

**Implementation status (17 Dec 2026).** Phase 13F is merged (PR #41,
`dee43a2`). **Phase 13G** implements § 7 on top of it, through
`WeeklyFocusService` only and with no new persistent state: Today's
focus row and Focus chip, the paused card's read-only line, the picker
sheet (a draft until Save focus or Clear focus; the suggestion from the
last finished week's Room to grow, labelled and never selected), the
Weekly Review row with the review's own tally (editable only in the
current week), the § 8 accessibility rules and the copy for every
blocker: [PHASE_13G.md](PHASE_13G.md). Its interpretations within this
spec are recorded in
[PHASE_13G.md § 3](PHASE_13G.md#3-interpretations-for-gate-13g) for Gate
13G; the copy waits for the owner's approval. The rules of this spec are
unchanged, S1 and S6 remain documented limitations, and no copy calls a
past week locked or final. **(Phase 13H, 24 Dec 2026)** Weekly
Focus was qualified with the other v1.4 features on a real database file
(pause, Resume, restore, Restart, a week boundary, midnight with the
picker open) and on a dev-key v1.3.0 → v1.4 upgrade on an emulator (v7
tables identical, `weekly_focus` added empty; v1.3.0 refuses a format-5
file with nothing changed): [PHASE_13H.md](PHASE_13H.md). No rule
changed; S1 and S6 remain. Independent review corrections (18 Dec
2026): the Weekly Review row's spoken label now names the week, as
§ 8 requires ("Week 2 focus: Water Intake. 3 of 4 days, today not
counted yet."), and § 9's criteria WF-A1–WF-A21 are traced one by one in
[PHASE_13G.md § 7](PHASE_13G.md#7-acceptance-criteria-wf-a1wf-a21-traceability).

---

## 1. What already exists (CONFIRMED)

| Fact | Source |
|---|---|
| A NextRep week is an **Arc week**: challenge Days 1–7, 8–14, … 78–84, then an 8-day summit week 85–92. 13 weeks. No calendar week anywhere | `lib/domain/journey/arc_weeks.dart:141-145`, `:242-260` |
| A pause moves dates, never day numbers. A paused date has no day number and belongs to no week | `arc_weeks.dart:141-145`; `WinterArcSession.dayNumberOf` returns null on a paused date (`lib/domain/winter_arc/winter_arc_session.dart:315-316`) |
| While a pause is scheduled or open, the dates of the days after it are unknown | `winter_arc_session.dart:318-334`; `ArcWeek.hasUndatedDays` (`arc_weeks.dart:113-114`) |
| Week statuses: `beforeJoining`, `notReached` (ended Arcs), `complete` (final), `inProgress`, `paused`, `upcoming`. The current week is the `inProgress` one, else the `paused` one | `arc_weeks.dart:177-197`, `defaultWeek` `:304-311` |
| Seasonal late join: weeks of only pre-join days are `beforeJoining`; `joinWeek = weekOf(joinDayNumber)` (always Week 1 for Rolling) | `arc_weeks.dart:163-165`, `:288-289` |
| **Room to grow** is derived and never stored: at least 3 settled days, habits with at least 3 applicable days, at least one completion that week, a strictly better habit exists; lowest ratio wins | `lib/domain/review/weekly_review.dart:297-327`; [ARC_MOMENTUM_SPEC.md § 4.4](ARC_MOMENTUM_SPEC.md#44-highlights-most-consistent-and-room-to-grow) |
| Its copy already points forward: "… could use a little more attention next week." | `lib/features/review/weekly_summary_text.dart:93-95` |
| The Weekly Review is read-only and tested to write nothing | `lib/features/review/weekly_review_controller.dart:24-35`; `test/features/weekly_review_read_only_test.dart` |
| Today has no week concept | no `week` in `lib/features/today/` |
| A habit's id is stable and never derived from its title (`water`, `custom_<hex>`). The primary key is `(session_id, id)`. Restart and "Reuse last setup" copy the same id under a **new session id** | `lib/domain/habit/habit.dart:86-89`; `lib/core/database/tables.dart:141-142`; [ARC_CONTROL_SPEC.md § 6.3](ARC_CONTROL_SPEC.md#63-what-is-copied) |
| Renames are not dated: they update `habits.title` and apply to past days too. Goal and on / off changes are dated revisions, effective from the next challenge day | `habit.dart:91`; `lib/domain/habit/habit_config.dart:81-177`; `lib/domain/progress/habit_tracking_service.dart:298-335` |
| A paused Arc is read-only | [ARC_CONTROL_SPEC.md § 5.2 F6](ARC_CONTROL_SPEC.md#52-rules) |
| Activity (progress, day modes, XP, reflections, unlocks) decides `lastActivityDate`; revisions never do | `lib/data/drift_arc_activity_repository.dart:21-30`; `lib/domain/winter_arc/arc_clock_guard.dart:51-92` |
| Every Arc-owned instant column is listed by hand for rollback detection | `drift_arc_activity_repository.dart:54-72` (`_instants`) |
| `queryLatestRecordedInstant` returns the latest instant anything of an Arc was written (to the second, time-zone independent); a clock earlier than it proves the clock moved back | `drift_arc_activity_repository.dart:74-101` |
| A week's status is computed from `T` on every read; nothing stores that a week is complete. A clock moved back into an earlier week makes that week `inProgress` again | `arc_weeks.dart:177-197` |
| Cancel pause, the strictest existing lifecycle write, documents the limit of these checks: they "cannot prove that midnight never passed"; a clock set back to later on the same day, after the last write, with nothing written since, is indistinguishable offline | `lib/domain/winter_arc/arc_pause.dart:207-226` |
| An Arc's `completed` / `ended` status and `closedOn` are stored, so they hold whatever the clock says | `lib/core/database/tables.dart:27`, `:46` |
| Schema **v7**; the native Focus Guard store reads **only** version 7 | `lib/core/database/app_database.dart:67`; `android/app/src/main/kotlin/com/nextrep/nextrep/focusguard/FocusGuardStore.kt:140-143` |
| Backup writes format **4**, reads 1–4. A newer format is refused before anything is read, with "That backup was made by a newer version of NextRep. Update the app to restore it. Nothing was changed." Unknown or missing fields are refused, never ignored | `lib/domain/backup/backup_document.dart:45-49`; `backup_codec.dart:239-253`, `:828-838`; `lib/shared/formatting/failure_messages.dart:13-15` |
| There is no key-value table, no JSON column and no SharedPreferences | `tables.dart`; `pubspec.yaml` |

### 1.1 The old proposal, checked against v1.3.0

| Phase 12A § I assumption | Now |
|---|---|
| Schema **v7**, additive | **Stale.** v7 shipped with v1.3.0. Weekly Focus would be **v8** |
| Backup **format 4**, write 4, read 1–4 | **Stale.** Format 4 shipped. Weekly Focus would be **format 5**, write 5, read 1–5 |
| An "optional" `focus` list per Arc | **Doesn't fit the codec**: every field a layout names must be present. Format 5 makes `focus` a required (possibly empty) list, as format 4 did with `freezes` |
| `weekly_focus(session_id, week_number 1..13, habit_id, chosen_at)`, PK `(session_id, week_number)`, composite FK to `habits` | **Still right** structurally; revised so that a clear stays evidence: `habit_id` nullable (a cleared row) and `chosen_at` becomes `changed_at` (§ 6.2) |
| The migration test, a new snapshot and the CI step | **Incomplete**: it omits the native `FocusGuardStore.SCHEMA_VERSION` exact gate and its JVM and Dart parity tests, and the pins in `migration_v7_test`, `migration_chain_test` and `test/app/phase12i_release_test.dart` |
| Pick **next** week's focus | **Re-decided** (§ 4): the current week |
| Changeable while "current or upcoming", frozen once final | **Refined**: current means `inProgress` or `paused`; a paused Arc is read-only; a clock guard is needed; and "frozen once final" can't be made irreversible offline (§ 5.1) |
| A habit turned off later shows "(paused)" | **Wording conflict**: "paused" now means a Pause of the Arc. Use "off" |
| v1.2.0 rejects format 4 | Now: **v1.3.0 rejects format 5** |
| "The only candidate needing a migration" (the main DEFER reason) | Still true for v1.4, and now the reason Weekly Focus runs last and can move to v1.5 without touching anything else |

## 2. Is it worth building? (assessment)

| | Weekly Focus (choice) | Room to grow (derived, shipped) |
|---|---|---|
| Who decides | the user | the rules |
| Available | any current week with at least one habit on | only after a week with ≥ 3 settled days, a completion, and a clear gap |
| Week 1, a join week, after a quiet week | yes | never |
| Shown on Today | yes (proposed) | no (review only) |
| Storage | a table, schema v8, format 5 | none |
| Cost to old versions | every v1.4 backup becomes unreadable by v1.3.0 | none |

**Assessment.** Weekly Focus adds intention: the user says what matters
this week and sees it every day on Today. Room to grow only describes a
week afterwards. The two complement each other: Room to grow becomes the
suggestion inside the focus picker. The cost is real but bounded: one
additive table, and a backup format that v1.3.0 can't read. It earns no
reward and changes no rule, so its whole value is the visible reminder;
if that line on Today goes unnoticed, the feature is weak. Recommendation:
**CONDITIONAL GO**, as the last block of v1.4.0, movable to v1.5 at Gate
13E3. Owner decision G10 / G11.

## 3. Product rules (PROPOSED)

| # | Rule |
|---|---|
| WF-1 | A focus is **one habit of the Arc for one Arc week**. At most one focus per week. It names a habit; it is not a new habit, goal, target, streak or reminder. |
| WF-2 | **No reward and no rule change.** No XP, achievement, streak, level, Perfect Day or Minimum Day effect; no goal is changed; no notification is added. The XP ledger and every table except the focus table are byte-identical before and after any focus action. |
| WF-3 | **Choose, replace or clear** only for the **current week by the device's date** (§ 4): the week that contains `T` with status `inProgress`, on a challenge date of the **active** Arc, while the Arc isn't paused (F6 applies: a paused Arc is read-only; a scheduled pause still allows it until it starts). |
| WF-4 | Only habits **on** today (`configOn(T).enabled`) can be chosen. |
| WF-5 | **What "history" means.** Every week of a completed or ended Arc is history for good: the status is stored, so no clock can make it writable. Inside the active Arc, a week is history once the device's date has left it **and** the stored evidence of WF-7 shows it. NextRep doesn't promise more: offline, a week can't be finalized irreversibly. A clock set back into the previous week, to a moment after the latest stored write, with nothing stored since that week ended, can't be told apart from that week; the previous week is then the current week again and its focus can be changed (§ 5.1). Cancel pause documents the same limit. |
| WF-6 | The focus is **configuration, not activity**: it never counts toward `lastActivityDate`, so it never makes a day "lived" for Restart and never moves a pause. |
| WF-7 | **Guard**, all inside the write's transaction: (a) WF-3 holds for `T`, and the week the screen showed is still that week; (b) the **clock guard** holds (`ArcClockGuard`: `T` ≥ participation start, ≥ `lastActivityDate`, ≥ latest `resumedOn`); (c) the device's clock is not earlier, to the second, than the Arc's latest recorded instant (`queryLatestRecordedInstant`; the focus table's `changed_at` joins `_instants`, for chosen and cleared rows alike); (d) no focus row, chosen or cleared, exists for a later week. Otherwise nothing is written, and the user is told why and, where a date is known, from when changes work again. (b)–(d) are **evidence checks**: they refuse a write when stored data proves the clock moved back; they can't detect a rollback that contradicts nothing stored (WF-5). |
| WF-8 | **Only the current week is ever written.** Rows of other weeks, of completed Arcs and of ended Arcs are never changed. Within the current week a choice can be replaced or cleared: nothing about a week is final while it is current, as today's progress can change until midnight. A **clear doesn't delete the row**: it keeps a cleared row (no habit, its own `changed_at`), so that the clear remains evidence for WF-7 (c) and (d). |
| WF-9 | Restart does **not** copy a focus; the new Arc starts without one. The old Arc keeps its rows. |
| WF-10 | Deleting an Arc deletes its focus rows (cascade). Deleting nothing else ever touches them. |
| WF-11 | No suggestion is generated beyond the existing Room to grow. No AI, no randomness. |

## 4. Which week can be chosen (PROPOSED, owner decision G10)

| Option | For | Against |
|---|---|---|
| **(a) Current week only** (recommended) | The current week already exists in code (`inProgress` / `paused`, `defaultWeek`). The focus shows on Today at once. The natural moment, opening last week's review at the start of the next week, already *is* the current week. One state on Today | A user can't plan a week before it starts |
| (b) Next week only (the old proposal) | Matches "next week" in Room to grow's copy | No next week after Week 13 or after an Arc ends; its dates are unknown while a pause is scheduled or open; Restart can orphan it before it starts; Today needs a "next week's focus" state |
| (c) Both | Most flexible | Every cost of (b), and two focus lines to explain |

**Recommendation: (a).** Choosing on Day 1 of a week is the same as
planning it; choosing mid-week is allowed. The focus is keyed by week
number, so it is never "next week's" by date.

## 5. Behaviour in every lifecycle case

| Case | Behaviour |
|---|---|
| Habit renamed | The focus references the habit id, so it follows the rename. Like the rest of the app, the current name is shown for past weeks too (`habit.dart:91`) |
| Habit turned off (dated revision) | Stays the week's focus. From the day it is off, the focus line reads "Reading (off)", and the review counts only its applicable days, as it already does. Never turns the habit back on |
| Habit turned off before choosing | Not offered (WF-4) |
| Goal revised | No interaction: the focus names a habit, not a target. Each day keeps its own target, as today |
| Minimum Day | No interaction. The focus habit's completion is judged against that day's effective target, as for every habit |
| Pause scheduled (FREEZE_SCHEDULED) | Choosing still works until the pause starts (today is a challenge date) |
| Paused (FROZEN) | The current week is `paused`. Its focus is shown read-only on Today's paused card and in its review. It can't be changed until Resume |
| Resume | The same week (by number) continues with the same focus; only its remaining dates moved |
| Week ends at midnight | The focus becomes history in the sense of WF-5: no screen offers to change it. Today shows the new week, without a focus until one is chosen |
| Focus cleared | The row stays, with no habit and a new `changed_at`; every screen shows "no focus" (WF-8) |
| Seasonal late join | Weeks before the join week can't have a focus. The join week can |
| Arc completes | Every focus becomes history |
| Restart (Arc ended early) | Rows stay with the ended Arc. A focus on the week of the restart that becomes `notReached` (a restart on the first day of a week with nothing logged) stays stored but inert: `notReached` weeks are not reviewable, so it is never shown. Restart's "no other row" contract is unchanged |
| Arc deleted | Rows deleted by cascade; the orphan check lists the table |
| Restore of a format-5 backup | Rows restored with the Arc (ids shifted like every Arc-owned row), cleared rows included. Their `changed_at` joins the instant evidence, as every restored instant already does |
| Restore of a format 1–4 backup | No focus anywhere. Restore is a full replacement, so no stale row survives |
| Clock rollback | Refused whenever stored evidence contradicts the new date or time (WF-7 (b)–(d)), with the date from which changes work again. Accepted, as a change to the week the device reports, only when nothing contradicts it (§ 5.1). Displayed focus follows the stored week numbers, so a rollback never moves a focus to other days |
| Time zone / DST | No effect: weeks are day numbers, dates are `LocalDate` |
| Week 13 | 8 days, like every other rule. A focus for Week 13 becomes history for good when the Arc completes (a stored status) |
| Habit deleted | Only possible in setup, where no focus can exist; the composite FK cascades anyway |

### 5.1 Clock rollback and historical immutability

**The question.** Week 1 has a focus. Week 2 begins. Nothing is stored
in Week 2. The device clock moves back into Week 1. Can Week 1's focus
still be changed?

**Answer: under any design without a trusted clock, yes in that exact
case.** A week's status is computed from `T` (§ 1), so Week 1 is
`inProgress` again. Every evidence check passes: the latest activity,
resume and focus write are all in Week 1 or earlier, and the clock is
after the latest stored instant. NextRep, offline, can't tell "the clock
was set back to Day 7 after the last write" from "it is Day 7". The
first revision's "frozen when final" implied more than the guard could
deliver; the rules now promise only what evidence supports (WF-5).

| # | Scenario | Evidence after the rollback | Result |
|---|---|---|---|
| S1 | Week 1 focus chosen on Day 3; Week 2 begins on Day 8; nothing stored in Week 2; clock set back to Day 7, after the latest write | latest activity ≤ Day 7; latest instant ≤ now; no later-week row | **Accepted**: Week 1 is the current week again (the stated residual) |
| S2 | As S1, plus any activity in Week 2 (a glass, a reflection, Minimum Day, XP, an unlock) | `lastActivityDate` in Week 2, after `T` | refused (WF-7 b) |
| S3 | As S1, plus a Week 2 focus chosen | a later-week row; its `changed_at` after now | refused (d, c) |
| S4 | As S3, then the Week 2 focus cleared | **with a cleared row** (recommended): the row and its `changed_at` remain | refused (d, c) |
| S4′ | As S4, if a clear deleted the row (first revision) | nothing left | accepted: the clear erased its own evidence |
| S5 | As S1, but the clock set to Day 7 **before** the time of the latest write | now earlier than the latest instant | refused (c) |
| S6 | A pause requested on Day 7 (it starts on the date of Day 8); the Arc paused for several dates; clock set back to Day 7, after the request | the request instant ≤ now; no resume yet | **Accepted**: Week 1 is current again and the pause looks scheduled. The same residual as Cancel pause |
| S7 | As S6, but the clock set to before the request | now earlier than `requested_at` | refused (c) |
| S8 | A pause resumed on date R (Day 8 = R), nothing logged since; clock set back before R | `T` before the latest `resumedOn` | refused (b) |
| S9 | The Arc completed (close-out stored) or ended; any clock | stored status | refused: never writable |
| S10 | Rollback within the current week | — | allowed: the week is current either way |

**What the residual can and can't do.** In S1 and S6, the change lands
in the week the device reports, exactly like a change made on that day.
It can't touch a completed or ended Arc, another Arc, any week with
stored evidence after it, or any other table (WF-2: no XP, achievement,
streak, goal or reminder effect). The only data at stake is the user's
own record of which habit they meant to focus on, in the week just
ended, after they set the clock back themselves.

**Options** (owner decision G10b):

| Option | What it promises | Extra persistent state | Migration and backup | Verdict |
|---|---|---|---|---|
| **N. Evidence-guarded current week** (WF-3, WF-5, WF-7, WF-8) | no write outside the device's current week; refused whenever stored evidence shows the week ended; S1 / S6 stated as residual | none beyond the v8 table (cleared rows are rows of it) | the v8 table only; format 5's `habitId` may be null | **Recommended** |
| N′. As N, but a clear deletes the row | as N, except S4′ | none | a slightly simpler validator | Not recommended: an avoidable hole |
| F. Observed-date high-water mark | refuses dates before the latest date NextRep has **seen**, if it was opened in the later week | a per-Arc `latest_seen_on` (a column or table), written at launch, resume and midnight | a v8 column, a format-5 field, a validator rule (≤ export date + 1), restore handling. Opening a screen would then write, breaking "opening Today or a review writes nothing" (WF-A6) and the read-only Weekly Review test. Still blind when the app wasn't opened in Week 2. Tempting to reuse in other guards (scope creep) | Not recommended; would need separate owner approval |
| T. Trusted or monotonic time | network time; or stored (wall clock, `elapsedRealtime`) pairs | network: out of bounds. Monotonic pairs: a stored pair, reset by every reboot | — | Rejected |
| W. Write-once per week | no replace or clear after a choice | none | — | Rejected: changes the feature, and a week without a focus could still be filled after a rollback |

## 6. Persistence

### 6.1 Options

| Option | Verdict | Why |
|---|---|---|
| **(a) New table, schema v8, backup format 5** | **Recommended** | Arc-owned like every history row; cascades on deletion; restored with the Arc; one additive migration that touches no existing row |
| (b) Reuse an existing table or a JSON column | **Rejected** | No key-value or JSON storage exists. The three singleton preference tables are app-level, untouched by deletion and handled specially on restore; a new column is a schema bump anyway. `day_modes` and `habit_revisions` feed completion and XP. A side file outside SQLite isn't in backups, so a restore would drop the choice |
| (c) Derived only | **Rejected as the feature**, kept as the **suggestion** | It can't record a user's choice; it gives nothing in Week 1, after a quiet week or when N < 3; it can move after a clock rollback |

### 6.2 Table (schema v8, additive)

```
weekly_focus
  session_id   INTEGER NOT NULL REFERENCES winter_arc_sessions(id) ON DELETE CASCADE
  week_number  INTEGER NOT NULL CHECK (week_number BETWEEN 1 AND 13)
  habit_id     TEXT    NULL               -- NULL: a cleared focus (WF-8)
  changed_at   DATETIME NOT NULL          -- the last choose / replace / clear; joins _instants
  PRIMARY KEY (session_id, week_number)
  FOREIGN KEY (session_id, habit_id) REFERENCES habits(session_id, id) ON DELETE CASCADE
```

- **Keyed by Arc week number**, never by a date, a date range, a
  Monday-based week or `changed_at`. Dates are always derived at read
  time with `dateOfDay`, so a pause can't move a focus to other days.
- One row per week. Choose = insert; replace = update `habit_id` and
  `changed_at` in place; **clear = set `habit_id` to NULL and update
  `changed_at`** (only while the week is current). A cleared row reads as
  "no focus" everywhere. It exists only so that the clear stays evidence
  for WF-7 (c) and (d) (§ 5.1, S4). A change history inside a week is not
  kept: nothing about a week is final while it is current, the same
  reason today's progress can change until midnight. (An append-only
  design with a partial unique index, like `arc_freezes`'
  `one_open_freeze`, is possible but costs format, validator and UI work
  for no visible benefit.)
- SQLite doesn't enforce a composite foreign key while one of its
  columns is NULL, so a cleared row needs no habit; a chosen row must
  reference a habit of its Arc. Deleting the Arc cascades both kinds.
- `changed_at` is informational for display and is never compared with
  the week's dates (that would depend on the time zone of the moment it
  was written); it is only part of the instant evidence.

### 6.3 Migration v7 → v8 (13F)

One transactional step, following the v6 → v7 pattern
(`app_database.dart:211-227`: `m.database.transaction`, explicit
`PRAGMA user_version = 8`):

1. `tables.dart`: the table, registered in `@DriftDatabase`.
2. `schemaVersion => 8`; `_from7To8`.
3. Regenerate `app_database.g.dart`, `schema_versions.dart`
   (`Schema8`, `from7To8`), `drift_schemas/drift_schema_v8.json`,
   `test/generated_migrations/schema_v8.dart`, `schema.dart`
   (procedure: [PHASE_2.md](PHASE_2.md), "Schema evolution").
4. Tests: `migration_v8_test.dart` (fresh install = exact SQL; v7 → v8;
   every v1–6 → 8; seeded v7 rows identical); update the pins in
   `migration_v7_test.dart`, `migration_chain_test.dart` (chain to 8) and
   the release-identity test; the CI migration step's name and file list.
5. **Native gate:** `FocusGuardStore.SCHEMA_VERSION = 8L`, the
   `FocusGuardDatabase.kt` doc, `FocusGuardStoreTest.kt` (asserts 8,
   rejects 7 and 9) and the Dart parity check in
   `test/data/focus_guard_persistence_test.dart`. As in v1.3.0, Focus
   Guard's check waits after the update until the app's first launch has
   migrated the file.
6. Hand-kept Arc-owned table lists: the orphan check in
   `DriftWinterArcRepository.deleteSession`, `_instants` in
   `drift_arc_activity_repository.dart` (`('weekly_focus', 'changed_at',
   'session_id')`, but **not** `_activity`: a focus is configuration,
   WF-6), the restore delete order and `_verify` counts in
   `drift_backup_store.dart`.

### 6.4 Backup format 5 (13F)

| | |
|---|---|
| Writer | always format 5 (no content-dependent version, as today: `backup_codec.dart:356`) |
| Readers | 1, 2, 3, 4, 5 (`readableVersions = {1, 2, 3, 4, 5}`) |
| Layout | `_Layout.v5` = format 4's fields plus a **required** `focus` list per Arc (possibly empty): `[{"week": 1..13, "habitId": "..." or null, "changedAt": timestamp}]`, ordered by week; `null` is a cleared focus; `hasWeeklyFocus => version >= 5` |
| Formats 1–4 | read with an empty focus list |
| Validator | week 1..13; unique per Arc; `habitId` null (cleared) or a habit of that Arc; not on a setup Arc (the "no history" rule); week ≥ `joinWeek`; the week's first date is known and not after the export (the existing `latest` rule, `backup_validator.dart:83-87`); for an ended Arc, the week starts no later than the day after `closedOn` (the inert case of § 5); `changedAt` a valid timestamp. **It checks only what is structurally impossible.** It doesn't, and can't, check that a choice was made while its week was current, nor relate `changedAt` to the week's dates; that matches WF-5, which doesn't promise irreversible weeks either |
| v1.3.0 | refuses format 5 at version dispatch, unchanged, with the "newer version" message. **Every v1.4.0 export is format 5**, even with no focus. The release notes must say: "Backups made by v1.4.0 can't be restored into v1.3.0. Keep a backup made before updating if you might go back." |
| Privacy | A focus is a habit id per week. Backups already hold every habit; nothing new is revealed |

A variant that writes format 4 when no focus exists would keep v1.3.0
compatibility for users who never use the feature. It has no precedent
and doubles the writer and round-trip tests. **Not recommended**; listed
for the owner (G11).

## 7. User flows (PROPOSED)

### 7.1 Today: the focus line

Today shows one line below the hero, never a separate card. It's absent
before the Arc starts, on a setup Arc and on finished Arcs.

```
┌──────────────────────────────────────────┐
│  Day 18 of 92 · Week 3                    │  (hero, see UI spec § 7.1)
│  ▓▓▓▓▓▓▓░░░░░░░  4 of 6 done              │
├──────────────────────────────────────────┤
│  ◎ This week's focus: Reading      Change │  ← 48 dp row, one tap target
├──────────────────────────────────────────┤
│  [habit cards…]                           │
```

- No focus yet: "◎ Choose a focus for this week (optional)", the same
  row. Its accessibility label: "Choose a focus habit for Week 3,
  optional".
- The focus habit's card gets a small "Focus" chip (text, not colour
  only).
- Paused: "◎ Week 3 focus: Reading" on the paused card, no action.
- With a focus whose habit is off today: "◎ This week's focus: Reading
  (off)".

### 7.2 Picker sheet

```
┌──────────────────────────────────────────┐
│  Focus for Week 3                     ✕   │
│  Days 15–21 · Thu 15 Oct – Wed 21 Oct     │
│                                           │
│  ○ Workout                                │
│  ○ Water                                  │
│  ● Reading       Suggested from Week 2    │  ← Room to grow of the last complete week, if any
│  ○ Meditation                             │
│                                           │
│  No reward, no goal change: it just       │
│  stays at the top of your mind.           │
│                                           │
│  [ Clear focus ]          [ Save focus ]  │
└──────────────────────────────────────────┘
```

- Only habits on today. Display order. The suggestion is labelled, never
  preselected.
- The one-line "no reward" sentence stays visible: it prevents the
  misunderstanding that a focus changes XP or goals (UI spec § 5,
  class C).
- Save / Clear commit at once; a refusal (WF-7) shows its reason and,
  where a date is known, when changes work again ("Your phone's date is
  earlier than your last activity on Thu 22 Oct. You can change the
  focus again from then."), and writes nothing.
- No copy calls a past week's focus "locked", "final" or "permanent":
  the guarantee is that NextRep never offers to change it (WF-5).

### 7.3 Weekly Review

The review stays **read-only**: opening it never writes. A focus row is
added under the stats when the week has a focus:

```
│  Focus this week: Reading                 │
│  5 of 7 days · today not counted yet      │
```

- The numbers are the review's existing per-habit tally (`c(i)` of
  `a(i)` settled days), so they always agree with the habit list below.
- The summary rules (spec § 6 of Arc Momentum) are **unchanged** in v1.4:
  no focus-aware headline. Adding focus-aware summaries would add
  priority cases to a fixed table and needs its own copy review
  (DEFER).
- Past weeks show their focus as history. The review offers no way to
  change it; only the current week is ever written (WF-8).

## 8. Accessibility

- The focus row and the picker meet the project rules: 48 dp targets,
  labels with the week and the habit, selection announced, focus order
  top-to-bottom, 2× text at 360 dp without truncating the habit name
  (wraps), landscape, reduced motion (no animated highlight).
- "Focus" on a habit card is text, never colour only.

## 9. Acceptance criteria

| # | Criterion |
|---|---|
| WF-A1 | A focus can be chosen, replaced and cleared for the current week of an active Arc on a challenge date; a clear leaves a cleared row (no habit, a new `changed_at`) that every screen shows as "no focus" |
| WF-A2 | Only the week containing `T` can be written: never `upcoming`, `beforeJoining` or `notReached` weeks, never a week before `T`'s week, never any week of a completed or ended Arc (whatever the clock) |
| WF-A3 | A paused Arc shows its focus and refuses changes; a scheduled pause allows them until it starts |
| WF-A4 | Only habits on today are offered and accepted (the service refuses others) |
| WF-A5 | Every table except `weekly_focus`, and the XP ledger, are byte-identical before and after choose / replace / clear |
| WF-A6 | Opening Today or a Weekly Review writes nothing (the existing read-only tests extended) |
| WF-A7 | A rename shows the new name; a habit turned off shows "(off)" |
| WF-A8 | A pause and resume keep the focus on the same week number and its challenge days |
| WF-A9 | Restart doesn't copy a focus; the ended Arc keeps its rows; deletion removes them and the orphan check passes |
| WF-A10 | Each evidence check refuses, writes nothing and names the date where one is known: `T` before the participation start, the latest activity or the latest resume; the clock before the latest recorded instant (including `changed_at` of chosen and cleared rows); a row for a later week |
| WF-A11 | `lastActivityDate` is unchanged by any focus write; `queryLatestRecordedInstant` sees `changed_at` of chosen and cleared rows |
| WF-A12 | Migration v7 → v8 and v1 → v8 leave every existing row identical; a fresh install has exactly the v8 schema |
| WF-A13 | Formats 1–4 restore with no focus; a format-5 round trip restores every focus row, cleared rows included; v1.3.0's reader refuses format 5 unchanged |
| WF-A14 | The validator accepts `habitId: null` and rejects: week outside 1..13, duplicate week, unknown habit, a row on a setup Arc, before the join week, a week starting after the export, an ended Arc's week after the restart week, a missing or invalid `changedAt` |
| WF-A15 | Focus Guard's native store reads schema 8 and refuses 7 and 9 (JVM + Dart parity tests) |
| WF-A16 | The review's focus numbers equal its own per-habit tally for that habit |
| WF-A17 | Accessibility: labels, 48 dp, 2× / 360 dp, landscape, reduced motion, guidelines |
| WF-A18 | Midnight with Today open moves to the new week's (empty) focus without a restart |
| WF-A19 | Every scenario of § 5.1 has a test: S2, S3, S4, S5, S7, S8 and S9 are refused with nothing written; S1 and S6 are accepted as a change to the week the device reports, and their tests name the documented limitation; S10 is allowed |
| WF-A20 | A rollback to before a clear's `changed_at` is refused (S4), and so is any write to a week before a cleared row's week |
| WF-A21 | No copy says a past week's focus is locked, final or permanent (copy test over the strings of § 7) |

## 10. Test plan (13F, 13G)

- **Unit:** the week-eligibility rule for every week status and Arc
  status; the guard with every rollback scenario of § 5.1 (a fake clock
  and stored instants); the suggestion (Room to grow of the last
  complete week).
- **Repository / Drift:** writes, the composite FK with chosen and
  cleared rows, cascade on deletion, `_instants`, migration tests, backup round trips, validator cases,
  a genuine v1.3.0 format-4 fixture committed for the first time (none
  exists yet: `test/fixtures/` holds formats 1–3 only).
- **Widget:** the focus row in every state, the picker, the review row,
  read-only checks, layouts, guidelines.
- **Native:** `FocusGuardStoreTest` schema gate.
- **Integration (13H):** choose → pause → resume → week ends → Restart
  → delete, with every table compared.

## 11. Open decisions

| # | Question | Recommendation | Gate |
|---|---|---|---|
| G10 | Current week only, next week only, or both | current week only (§ 4) | 13A |
| G10a | Allow changes while paused | no (F6) | 13A |
| G10b | Historical semantics under clock rollback | N: the evidence-guarded current week (WF-5, WF-7, WF-8), with cleared rows; no promise of irreversible weeks; no extra persistent state. F (a high-water mark) would need separate approval and isn't recommended (§ 5.1) | 13A |
| G11 | Schema v8 + format 5, and in v1.4.0 or v1.5 | v8 + format 5; decided at Gate 13E3 | 13A, 13E3 |
| G11a | Write format 4 when no focus exists | no | 13A |
| — | Focus-aware weekly summary copy | DEFER | later |
