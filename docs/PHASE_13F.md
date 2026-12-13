# Phase 13F — Weekly Focus persistence (v1.4.0)

**Status: implemented and verified on the host (no UI, no device work); independent review corrections F1–F2 done (§ 7); PR #41 open for re-verification and owner merge.** Branch
`phase/13f-v1.4-weekly-focus-persistence`, worktree
`~/labs/NextRep-13F`, rebased onto the merged `main` after PR #40
(Phase 13E3). The governing contract is
[WEEKLY_FOCUS_SPEC.md](WEEKLY_FOCUS_SPEC.md) §§ 6, 9 and 10, under the
roadmap's 13F scope ([V1_4_ROADMAP.md](V1_4_ROADMAP.md#13f-weekly-focus-persistence-and-backup-compatibility-conditional))
and Gate 13E3's E3-G11 (Weekly Focus in v1.4.0). Nothing here is a
release, a version bump, a signing or a physical-device authorization.

## 1. Baseline and authorization

The owner approved PR #40 for merge on 13 December 2026 and authorized
Phase 13F "strictly within the approved specification" after successful
post-merge verification. Before any 13F commit, PR #40 was squash-merged
and verified (PROJECT_STATE.md records the merge commit, the final
PR-head and post-merge CI runs, and the tree identity). The 13F branch
started from the final 13E3 head and was rebased onto that merge commit,
whose tree equals it.

Baseline on the merged 13E3 tree (`643f9cc`, CI-verified): Flutter **3,355**, JVM 299, schema v7,
backup writer 4 and readers 1–4.

**Out of scope, by the roadmap:** any UI (13G owns choose / replace /
clear in the Weekly Review and Today's focus line, the suggestion and
the copy), physical testing (13H), the release candidate, version bump,
signing and publication (13I and Gate P).

## 2. What was built

| Part | Where | Spec |
|---|---|---|
| Table `weekly_focus` (schema v8): `session_id` → Arc (cascade), `week_number` 1..13 (CHECK), `habit_id` nullable (null = a cleared focus), `changed_at`; PK (Arc, week); composite FK (Arc, habit) → `habits` (cascade) | `lib/core/database/tables.dart` | § 6.2 |
| Migration v7 → v8: one transaction, `createTable` then `PRAGMA user_version = 8`, nothing else | `lib/core/database/app_database.dart` (`_from7To8`) | § 6.3 |
| Generated schema: `drift_schema_v8.json`, `Schema8`, `from7To8`, `test/generated_migrations/schema_v8.dart` | `drift_schemas/`, `lib/core/database/schema_versions.dart`, `test/generated_migrations/` | § 6.3 (3) |
| Pure rules: `WeeklyFocusRules.currentWeek` and `decide` (WF-3, WF-4, WF-7, F6), `WeeklyFocusBlocker`, `WeeklyFocusChange` | `lib/domain/weekly_focus/weekly_focus.dart` | §§ 3–5 |
| Repository: one transaction re-reads the Arc, its habit history, its focus rows, the latest activity date and the latest recorded instant, applies the decision, writes at most one row and reads it back | `lib/domain/weekly_focus/weekly_focus_repository.dart`, `lib/data/drift_weekly_focus_repository.dart` | §§ 5.1, 6.2 |
| Service: `focusOf`, `habitInFocus`, `choose`, `clear`; one clock read per write, **inside the transaction** after the evidence (F1, § 7.1); serialized | `lib/domain/weekly_focus/weekly_focus_service.dart`, providers in `lib/app/dependencies.dart` | § 3 |
| Evidence: `changed_at` joins `_instants` (not `_activity`); the deletion orphan check lists the table | `drift_arc_activity_repository.dart`, `drift_winter_arc_repository.dart` | § 6.3 (6), WF-6 |
| Backup format 5: write 5, read 1–5; `_Layout.v5` = v4 + required `focus` per Arc; formats 1–4 read with no focus | `backup_document.dart`, `backup_codec.dart` | § 6.4 |
| Validator rules for `focus` | `backup_validator.dart` | § 6.4, WF-A14 |
| Restore: deletes `weekly_focus` first, inserts rows under the shifted Arc ids, `_verify` counts them | `drift_backup_store.dart` | § 5 (restore rows) |
| Focus Guard native gate 7 → 8 | `FocusGuardStore.kt` (`SCHEMA_VERSION = 8L`), `FocusGuardDatabase.kt` doc, `FocusGuardStoreTest.kt` | § 6.3 (5), WF-A15 |

No screen, string, route, notification, widget, permission, component,
dependency, XP rule, achievement or reminder changed. No existing table
or column changed.

### 2.1 Decision order

`decide` runs inside the write's transaction, after the evidence has
been read, with `today` and `now` from one clock reading taken there
(F1, § 7.1). It refuses with the first blocker that applies, and writes
nothing on any refusal:

1. An active Arc whose participation starts after today:
   `clockBehindHistory`, naming the participation start (WF-A10).
2. Not an active, started Arc (setup, completed, ended): `notActive`
   (WF-A2, S9). An open pause on today: `paused` (F6, WF-A3). Not a
   challenge date (after the last day, before close-out):
   `notChallengeDay`.
3. Today's week isn't the week the screen showed: `weekChanged` (WF-3).
4. The Arc's clock guard is behind (latest activity, latest resume):
   `clockBehindHistory`, naming the earliest safe date (WF-7 b, S2, S8).
5. Now is before the latest recorded instant, at second precision:
   `clockBehindLatestWrite`, naming the instant (WF-7 c, S5, S7). The
   instants include `changed_at` of chosen and cleared rows.
6. A row exists for a later week, chosen or cleared:
   `laterWeekRecorded`, naming that week's first date when it is known
   (WF-7 d, S3, S4, WF-A20).
7. The habit isn't the Arc's (`habitNotFound`) or isn't on today
   (`habitOff`) (WF-4, WF-A4). A clear needs no habit.
8. The stored row already says the same: `WeeklyFocusUnchanged`, no
   write (a repeated request, or a clear of a week with no focus).
9. Otherwise one write: insert or update the week's row with
   `changed_at = now`.

## 3. Interpretations and implementation notes

These are choices within the spec, recorded for the reviewer.

1. **"For an ended Arc, the week starts no later than the day after
   `closedOn`" (§ 6.4)** is checked in challenge-day numbers:
   `firstDayOf(week) ≤ dayNumberOf(closedOn) + 1`. A calendar-date
   comparison would be wrong when the Arc was paused just before the
   Restart: the challenge day after `closedOn` is then a later date than
   `closedOn + 1`. The rule accepts exactly the inert case of § 5 (a
   focus chosen in the Restart's week, which becomes `notReached`) and
   refuses any week after it.
2. **Two equivalent stored SQL texts.** A fresh install and a migrated
   v7 file store the `weekly_focus` CREATE statement with different
   spacing (drift's generator and the migrator print it differently).
   The migration test pins both, and `validateDatabaseSchema` confirms
   the migrated schema equals the fresh one.
3. **Drift's `createTable` uses `IF NOT EXISTS`.** A table left by a
   failed upgrade can't break the retry. The failed-upgrade test
   therefore sabotages the step with an index named `weekly_focus` (an
   object the CREATE can't skip). The step's transaction then leaves the
   file at v7 with nothing changed, and the retry succeeds.
4. **Second precision.** The database stores instants in whole seconds.
   `WeeklyFocus` equality and check 5 of § 2.1 compare at second
   precision, so a read-back never fails on milliseconds and a write in
   the same second as the latest instant isn't "before" it.
5. **Format 4 refuses a `focus` field** rather than ignoring it, like
   every other unknown field of a format (the layouts reject unknown
   fields).
6. **A focus row counts as history for the setup rule.** A setup Arc in
   a backup with a focus row is refused by the existing "an arc in setup
   has no history" rule, which the spec names.
7. **`changed_at` is never compared with the week's dates** by the rules
   or the validator (§ 6.2, WF-5); it is evidence only.

## 4. Evidence

### 4.1 Migration (WF-A12)

`test/data/migration_v8_test.dart` (18 tests), `migration_chain_test.dart`
(v1 → v8, v3 → v8), the updated `migration_v7_test.dart`:

- fresh install: exactly the v8 schema (pinned SQL), `user_version` 8;
- empty v7 → v8 and every v1..v6 → v8 validate against the generated v8
  schema;
- v7 → v8 with v1.3 data (a completed Arc, an Arc ended by Restart with
  a closed pause, an active Arc with a scheduled pause, preferences,
  feedback, Focus Guard): every row of every table identical, only the
  new table added, nothing backfilled, `foreign_key_check` and
  `integrity_check` clean, the data reads through the services as before;
  a focus chosen after the upgrade changes no other table;
- a file on disk upgrades once; reopening leaves it at 8;
- a failed upgrade leaves the v7 file unchanged; the retry succeeds;
- a headless open (`allowMigration: false`, the widget engine's) refuses
  the v7 file and leaves it at v7.

**A genuine v1.3.0 database file.** In a detached worktree at tag
`v1.3.0` (`bba684b`), v1.3.0's own `AppDatabase` and services wrote
Phase 12H's Source A (a completed Arc, an Arc ended by Restart, an
active Arc with two pauses, reflections, Focus Guard, sounds and
reminders) to a real SQLite file: schema v7, 13 tables with 193 data
rows. This branch's `AppDatabase` then opened a copy:

| Check | Result |
|---|---|
| `user_version` | 7 → **8** |
| every row of the 14 v7 tables (`sqlite3`, ordered by rowid) | **identical** (dump SHA-256 `e80494add783e1c8…` before and after) |
| schema difference | only `weekly_focus` and its primary-key index |
| `integrity_check` / `foreign_key_check` | ok / empty |
| `weekly_focus` | empty (nothing backfilled) |

The worktree and both temporary generator tests were removed; nothing
from v1.3.0's checkout was committed.

### 4.2 Weekly Focus storage and rules (WF-A1–A5, A8–A11, A19, A20)

`test/data/weekly_focus_test.dart` (31 tests, real Drift database),
`test/data/weekly_focus_clock_test.dart` (7 tests, real transactions, F1)
and `test/domain/weekly_focus_rules_test.dart` (8 tests, pure rules):

| Area | Covered |
|---|---|
| choose / replace / clear | one row per week, keyed by week number; replace in place; clear keeps a cleared row with a new `changed_at`, read as "no focus"; repeated requests and empty clears write nothing; concurrent requests run one at a time; reads write nothing |
| current week only | a week the screen showed that ended (also at midnight); completed (S9), ended and setup Arcs on any clock; Restart copies no focus and the ended Arc keeps its rows; after the last day; unknown Arc; every week 1..13 including Week 13's eighth day; a seasonal late join (the join week yes, earlier dates no) |
| pauses | a scheduled pause allows changes until it starts; paused refuses; after resume the same week number continues |
| habits | unknown and off-today refused; a habit turned off later stays the focus; rename follows the id; composite FK and CHECK enforced by SQLite |
| configuration only | every other table, the XP ledger and `lastActivityDate` byte-identical across choose / replace / clear; the latest recorded instant sees chosen and cleared rows |
| deletion | rows (chosen and cleared) cascade with the Arc; the orphan check passes |
| delayed requests (F1) | a request queued behind another real transaction is judged by the clock when it runs: across midnight into Week 2, choose, replace and clear are refused (`weekChanged`) with nothing written; a rollback while waiting is refused by the stored evidence (`clockBehindLatestWrite`, `clockBehindHistory`); a delayed request within the week succeeds, stamped with the time at which it ran (`weekly_focus_clock_test.dart`, 7 tests) |
| § 5.1 | S1 and S6 accepted, each test naming the documented limitation; S2, S3, S4 (WF-A20), (d) on its own, S5, S7, S8 refused with nothing written and the date named where known; before the participation start refused naming it; S10 allowed |

### 4.3 Backup format 5 (WF-A13, WF-A14)

`test/data/backup_v5_test.dart` (25 tests) and the updated format 1–4
suites:

- the app writes format 5 for every export, even with no focus or no Arc;
  every Arc carries a `focus` list ordered by week; encoding is
  deterministic;
- a format-5 round trip restores every focus row, cleared rows included,
  under the shifted Arc ids, replacing the device's own focus; restored
  `changed_at` is evidence again (the restored guard refuses what the
  source refused); re-export gives the same focus lists; inspecting
  writes nothing;
- formats 1, 2, 3 (genuine fixtures) and 4 restore with no focus and
  leave none behind;
- **a genuine v1.3.0 format-4 file, committed for the first time**
  (`test/fixtures/v1_3_0_backup_v4.nextrep`, SHA-256
  `9cf1715c0e04f368…`): Phase 12H's Source A built and exported by
  v1.3.0's own services and `BackupService` (`appVersion` 1.3.0) in the
  detached v1.3.0 worktree. It restores here as stored (three Arcs, four
  pauses, the sound settings), with no focus, every Arc reconciling and
  no XP awarded; its re-export is format 5 with empty focus lists. All
  of its content is synthetic;
- the validator accepts a cleared focus and rejects every WF-A14 case: a
  week outside 1..13 or not an integer, a duplicate week, an unknown or
  empty habit id, a missing / null / non-UTC `changedAt`, a missing
  `habitId`, an unknown field, a row on a setup Arc, before the join
  week (a seasonal late join), a week starting after the export, an
  ended Arc's week after the Restart week; it never relates `changedAt`
  to the week's dates; a format-5 file without `focus` and a format-4
  file with one are refused.

**v1.3.0 refuses format 5, unchanged (WF-A13).** In the same detached
worktree, a temporary test ran v1.3.0's own reader on a format-5 export
made by this branch (two Arcs, two focus rows):

```
v1.3.0 BackupFormat.readableVersions: {1, 2, 3, 4}
v1.3.0 inspect(format 5): BackupFailure: Unsupported backup formatVersion 5
v1.3.0 user message: That backup was made by a newer version of NextRep. Update the app to restore it. Nothing was changed.
v1.3.0 database unchanged: true
```

### 4.4 Focus Guard's native gate (WF-A15)

`FocusGuardStoreTest` (JVM): reads schema 8; accepts exactly 8 (rejects
0, 5, 6, 7, 9, 80, −1); a schema-7 file (an app updated but not yet
launched) and a schema-9 file are left alone; schema 8 reads and claims
as before. The Dart parity test asserts that `SCHEMA_VERSION` equals
`AppDatabase.schemaVersion` and that the opened file is at 8.

### 4.5 Mutation probes

Each probe broke one guard in a scratch edit, ran the named suites and
restored the file (script and log outside the repository):

| # | Mutation | Result | Failing tests |
|---|---|---|---|
| P1 | `changed_at` left out of the recorded instants | **caught** | the instant sees chosen and cleared rows; S3; S4; S5 |
| P2 | no later-week check (WF-7 d) | **caught** | (d) on its own; two rules tests |
| P3 | no latest-instant check (WF-7 c) | **caught** | S3, S4, S5, S7; a rules test |
| P4 | no clock-guard check (WF-7 b) | **caught** | S2, S8; a rules test |
| P5 | the shown week not compared (WF-3) | **caught** | a week the screen showed that is no longer current |
| P6 | habits off today accepted (WF-4) | **caught** | only habits on today; a rules test |
| P7 | a clear deletes its row (option N′) | **caught** | clear keeps a cleared row; S4 / WF-A20; the latest instant; deletion |
| P8 | a paused date not refused (F6) | **caught** | the pause test; a rules test |
| P9 | completed and ended Arcs writable | **caught** | S9 completed; ended and Restart; a rules test |
| P10 | validator: no ended-Arc week rule | **caught** | the ended-Arc validator case |
| P11 | validator: no join-week rule | **caught** | the late-join validator case |
| P12 | validator: duplicate weeks accepted | **caught** | the duplicate-week case |
| P13 | restore inserts no focus rows | **caught** | the round trip, the restored guard, the re-export |
| P14 | export writes empty focus lists | **caught** | 12 tests (every case that reads the source's focus) |
| P15 | native gate left at 7 | **caught** | the Dart parity test (`SCHEMA_VERSION` vs `schemaVersion`) |
| P16 | the clock read before the transaction (the pre-F1 service) | **caught** | all 7 F1 tests |

16 of 16 caught on the corrected code (P1–P15 were also run, and caught,
before F1); every file was restored afterwards (the final diff
contains none of them).

## 5. Test counts, builds and the final diff

| Check | Result |
|---|---|
| `flutter pub get` | resolved; no dependency change (`pubspec.yaml` and `pubspec.lock` untouched) |
| `dart format --set-exit-if-changed lib test integration_test` | 497 files, 0 changed |
| `flutter analyze` | no issues |
| `flutter test` | **3,444 passed**, 0 failed (baseline 3,355; +89 new, 0 removed, 20 retitled; § 7.2) |
| migration suites (v1 → v8, CI step) / backup suites (formats 1–5, CI step) | 100 / 157 passed |
| JVM `:app:testDebugUnitTest` | **300 passed**, 0 failures, 0 errors, 0 skipped (baseline 299; + `aSchema7DatabaseIsLeftAlone`) |
| `flutter build apk --debug` | built |
| `flutter build apk --release` (R8; debug-signed, the worktree has no `key.properties`) | built, 68,804,585 bytes, SHA-256 `c308aa785a97f945…`, the same before and after F1: no screen uses the Weekly Focus service yet, so AOT tree-shakes it (`WeeklyFocusService`, `WeeklyFocusRules`, `DriftWeeklyFocusRepository`: 0 occurrences in `libapp.so`; the reachable table code is present). `versionCode` 4, `versionName` 1.3.0, target 36 |
| `android_component_audit.dart` on it | **22** components, the same **4** exported, the same **7** permissions: passed |
| `flutter build ios --simulator` | built |

**Existing tests changed, and why** (assertions kept; only the pinned
version numbers and the format conversions changed):
- schema pins 7 → 8 and format pins 4 → 5 (readable 1–5; a "future"
  version is now 6): `phase11f_release_test`, `phase12i_release_test`
  (its `appVersion` stays 1.3.0), `phase10c_backup_test`,
  `backup_format_test`, `backup_v2_test`, `backup_v3_test`,
  `migration_v7_test`, `migration_chain_test` (chain to v8),
  `focus_guard_persistence_test`, `phase11e_restore_test`,
  `phase12h_backup_test`;
- suites that test format 4 or 3 from today's export now convert it
  first: `asFormat4` (`test/support/backup_formats.dart`, refusing a
  non-empty focus) in `backup_v4_test`, `calendar_restore_test`,
  `weekly_review_rollback_test`, `sound_settings_test`; the local
  format-3 converters also drop `focus`;
- `test/support/arcs.dart` and `fakes.dart`: the snapshots include
  `weekly_focus`; the test app exposes the Weekly Focus service.

**Final-diff audit** (`643f9cc..HEAD`, 52 files including this
record):
- outside `lib/`, `test/` and `android/app/src/`: only the CI workflow,
  `drift_schemas/drift_schema_v8.json` and documentation;
- in `lib/app/` only `dependencies.dart` (two providers, read by no
  screen yet);
- no screen, string, route, notification,
  widget, permission, component, dependency or signing change;
- version `1.3.0+4` unchanged; 32 achievements unchanged;
- `currentSchemaVersion` 8; backup writer 5, readers 1–5;
- no existing table, column or migration step changed;
- the only new fixture is synthetic
  (`test/fixtures/v1_3_0_backup_v4.nextrep`).

## 6. Acceptance criteria in 13F's scope

| # | Status in 13F |
|---|---|
| WF-A1 | **Met** at service and storage level (UI in 13G) |
| WF-A2, A3, A4, A5, A8, A9, A10, A11, A19, A20 | **Met** (§ 4.2) |
| WF-A6 | **Met** for the service (reads write nothing); the screen-level read-only tests are 13G |
| WF-A7 | storage half met (the focus follows the habit id; a habit turned off stays the focus); display "(off)" is 13G |
| WF-A12 | **Met** (§ 4.1), including a genuine v1.3.0 file |
| WF-A13 | **Met** (§ 4.3), including the genuine v1.3.0 reader and a genuine v1.3.0 format-4 fixture |
| WF-A14 | **Met** (§ 4.3) |
| WF-A15 | **Met** (§ 4.4) |
| WF-A16, A17, A18, A21 | 13G (UI, copy, accessibility, midnight with Today open) |

## 6.1 Carried forward

- **v1.4.0 release notes** must say: "Backups made by v1.4.0 can't be
  restored into v1.3.0. Keep a backup made before updating if you might
  go back." (§ 6.4). Every v1.4.0 export is format 5.
- The real v7 → v8 upgrade of an installed v1.3.0 on a device (signed
  upgrade rehearsal, then the physical OnePlus) belongs to 13H / 13I
  under separate authorization, with R-W6 and the other outstanding
  physical and release-stage requirements unchanged.
- S1 and S6 remain the documented, accepted limitations of § 5.1.
- The published-release documents still describe v1.3.0 (schema v7,
  format 4): `CHANGELOG.md`, `README.md` (backup compatibility),
  `PRIVACY.md` (the backup format) and the release checklist. They move
  to schema v8 / format 5 with the v1.4.0 release notes in 13I, as the
  other v1.4 phases left them.

## 7. Independent review corrections F1–F2

The independent verification of PR #41 at `78dd30f` accepted the
direction, schema v8, format 5, the architecture and the security
boundaries, and held the merge for two corrections.

### 7.1 F1: transaction-time clock validation

**Finding.** `WeeklyFocusService._write` read `_clock.now()` before
`WeeklyFocusRepository.change` and its transaction. A request waiting
behind another database operation across midnight, a week boundary or a
clock change would then be decided with the earlier reading: stale
current-week eligibility, and a `changedAt` from before the wait.

**Correction** (`weekly_focus_service.dart`; contract documented in
`weekly_focus_repository.dart`). The clock is read once, inside the
`decide` callback that the repository calls within its transaction after
it has read the Arc, the habits, the focus rows, the latest activity date
and the latest recorded instant. `today` and `changedAt` both come from
that reading. Nothing else changed: the same transaction, the same
WF-7 (a)–(d) checks in the same order, the same read-back, no new state.
S1 and S6 are unchanged and their tests pass unchanged.

**Tests** (`test/data/weekly_focus_clock_test.dart`, 7 tests). Each holds
a real Drift transaction, makes the request, proves it is waiting (it
hasn't completed after 50 event-loop turns), moves the fake clock, then
releases the hold:

| # | Case | Expected | Before the fix | After |
|---|---|---|---|---|
| 1 | choose, Day 7 23:59:30 → Day 8 00:00:05 | `weekChanged`; no row; every table unchanged | **fail** (written) | pass |
| 2 | replace, same | `weekChanged`; Week 1 row unchanged (habit, `changedAt`) | **fail** | pass |
| 3 | clear, same | `weekChanged`; row unchanged | **fail** | pass |
| 4 | rollback while waiting to before the latest write (Day 5 13:00 → 11:00) | `clockBehindLatestWrite`, naming Day 5 12:00; nothing written | **fail** | pass |
| 5 | rollback while waiting to before the latest activity date (Day 5 → Day 4) | `clockBehindHistory`, naming Day 5; nothing written | **fail** | pass |
| 6 | a delayed choose within the week | written, `changedAt` = the later reading | **fail** (earlier time) | pass |
| 7 | a delayed replace across midnight within Week 1, then a delayed clear | both written, each stamped with its later reading | **fail** | pass |

"Before the fix" is the run against the committed `78dd30f` service
(7 of 7 failed, each after proving the request waited); P16 (§ 4.5)
repeats it as a mutation probe on the corrected tree.

### 7.2 F2: regression baseline reconciliation

The baseline is the merged Phase 13E3 tree `643f9cc`: **3,355** Flutter
tests (its PR description and PROJECT_STATE said so; § 1 and § 5 had used
the pre-F1-R figure 3,344). Both trees were run with
`flutter test --reporter json` and their test names (file + full name)
compared:

| | Count |
|---|---|
| `643f9cc` | 3,355 passed, 3,355 unique names |
| this branch | 3,444 passed, 3,444 unique names |
| new tests | **89**: `migration_v8_test` 18, `weekly_focus_test` 31, `weekly_focus_clock_test` 7 (F1), `weekly_focus_rules_test` 8, `backup_v5_test` 25 |
| removed tests | **0** |
| retitled tests (the same test, a version in its name) | **20**: `phase11f_release_test` 1, `phase12i_release_test` 2, `backup_v3_test` 1, `backup_v4_test` 1, `migration_chain_test` 3 (v7 → v8), `migration_v7_test` 2, `phase10c_backup_test` 1, `setup_persistence_test` 6 (the group title), `backup_v2_test` 1, `phase12h_backup_test` 2 |

3,355 + 89 = 3,444. Before F1, 3,437 was 3,355 + 82, not "3,344 + 93".

Modified without a title change (pins or format conversion only, § 5):
`backup_v4_test`, `calendar_restore_test`, `focus_guard_persistence_test`,
`weekly_review_rollback_test`, `backup_format_test`, `backup_v2_test`,
`sound_settings_test`, `phase11e_restore_test`, `phase12h_backup_test`,
`migration_v7_test`, `migration_chain_test`, `setup_persistence_test`, and
the support files `arcs.dart`, `fakes.dart`.

**F1-R (13E3 § 28).** `achievement_restore_integrity_test.dart` and
`achievement_epoch_celebration_test.dart` are byte-identical to `643f9cc`;
all **11** F1-R tests are present under the same names and pass.

### 7.3 Regression after the corrections

Format (498 files, 0 changed), analyze, the full suite (3,444), the
migration (100) and backup (157) CI suites, JVM (300), the debug build,
the R8 release build with the component audit (22 components, 4
exported, 7 permissions, both widgets and the action receiver as
approved), version `1.3.0+4`, and the iOS simulator build: all pass. No
Phase 13E3 file changed. Schema v8, writer 5 / readers 1–5 and 32
achievements unchanged. R-W6 and every release-stage obligation remain
open.
