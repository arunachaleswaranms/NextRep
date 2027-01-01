# Phase 13I: release applicability register

**What this is.** Every row of the Phase 13H matrix (260 rows), read
against the configuration the owner selected for v1.4.0: the Arc Progress
widget plus the "Open Water" fallback, with no logging from a widget.

**What it isn't.** It doesn't replace or edit the 13H matrix, and it
changes no verdict. The "13H verdict" column is copied from it. A row that
is **not applicable** didn't pass; its subject isn't in the release.

**After 13I-B.** This page is the 13I-A register, kept as reviewed. What
has been run since, and what still blocks the release, is in the current
matrix: [PHASE_13I_RELEASE_MATRIX.md](PHASE_13I_RELEASE_MATRIX.md). The
assumption below holds: no interactive path is in the final build
([PHASE_13I_QUALIFICATION.md § 3](PHASE_13I_QUALIFICATION.md#3-the-interactive-widget-is-gone)).

**Correction (30 December 2026).** An earlier version said here that "the
65 interactive rows stay not applicable". That was wrong. Of those 65,
**47 are not applicable and 18 apply in part**: their shared half (privacy,
snapshot, lifecycle, no write) protects the read-only widgets and stays
mandatory. The 58 rows that aren't applicable are those 47 plus 11 others:
phone and signed versions of interactive rows, and two optional ones. The
rows and verdicts below were right and haven't changed.

## Counts

| 13H verdict | Rows | Applicable | In part | Decided | Not applicable | Still blocks release |
|---|---|---|---|---|---|---|
| PASS | 163 | 97 | 18 | 1 | 47 | 85 |
| FAIL | 3 | 0 | 0 | 0 | 3 | 0 |
| NOT RUN | 57 | 52 | 1 | 0 | 4 | 25 |
| INCONCLUSIVE | 16 | 13 | 1 | 0 | 2 | 6 |
| OWNER DECISION | 18 | 15 | 0 | 3 | 0 | 11 |
| N/A | 3 | 1 | 0 | 0 | 2 | 0 |
| **Total** | **260** | **178** | **20** | **4** | **58** | **127** |

- **In part:** an interactive-logging row with a half that also protects
  the read-only widget. That half stays mandatory.
- **Still blocks release** counts work or answers still owed, including
  tests that passed in 13H and must be repeated on the changed build. It
  isn't a count of defects.
- **RR16, F3 and F5 stay FAIL** in the historical record. They don't apply
  because the code they test won't be in v1.4.0. Nothing was fixed.
- The register assumes Open Water is implemented as proposed. If a later
  audit finds any interactive path reachable, all 65 interactive-logging
  rows apply again.

The full version, with each row's governing clause, configuration, existing
evidence and the clause that allows acceptance as NOT RUN, is
`~/nextrep-qualification/13i/02-release-applicability/register.tsv`, built
by `register.py` from the unmodified matrix (SHA-256 `3b598358…`).

## Rows

| ID | Mandatory | 13H verdict | Applies to v1.4.0 | New evidence needed | Depends on | Blocks |
|---|---|---|---|---|---|---|
| 13E2 F1–F4 + compact closure | mandatory | PASS | APPLICABLE | repeat for Arc Progress and Open Water on the fallback build | none | YES |
| 13E3 F1–F5E | mandatory | PASS | NOT APPLICABLE: interactive logging is excluded from v1.4.0 (owner, Option B) | proof of absence (manifest, dex, broadcast) | none | NO |
| 13E3 W-rows (stage-I PASS) | mandatory | PASS | NOT APPLICABLE: interactive logging is excluded from v1.4.0 (owner, Option B) | proof of absence (manifest, dex, broadcast) | none | NO |
| 13H-AC-01 | optional | PASS | APPLICABLE | regression suites | none | NO |
| 13H-BRIEF-01 | mandatory | PASS | APPLICABLE | re-run on the candidate | none | YES |
| 13H-RC-05 | mandatory | PASS | APPLICABLE | re-run on the candidate | none | YES |
| 13H-RC-06 | mandatory | PASS | APPLICABLE | re-run on the candidate | none | YES |
| 13H-RC-08 | mandatory | PASS | APPLICABLE | re-run on the candidate | none | YES |
| 13H-RC-42 | mandatory | NOT RUN | APPLICABLE | exact-head CI on the 13I pull request | none | YES |
| 13H-RM-01 | mandatory | PASS | APPLICABLE | re-run on the candidate | none | YES |
| 13H-RM-02 | mandatory | PASS | APPLICABLE | re-run on the candidate | none | YES |
| 13H-WF-01 | mandatory | PASS | APPLICABLE | re-run on the candidate | none | YES |
| AC A1–A10 / O / S / Z / T / N | mandatory | PASS | APPLICABLE | re-run on the candidate | none | YES |
| AM A1–A12 / R1–R23 / K1–K7 | mandatory | PASS | APPLICABLE | re-run on the candidate | none | YES |
| Q3 | mandatory | PASS | NOT APPLICABLE: interactive logging is excluded from v1.4.0 (owner, Option B) | proof of absence (manifest, dex, broadcast) | none | NO |
| RO2 | mandatory | PASS | APPLICABLE | repeat for Arc Progress and Open Water on the fallback build | none | YES |
| W34 | optional | N/A | NOT APPLICABLE (as before) | none | none | NO |
| WF-A18 [device] | optional | PASS | APPLICABLE | regression suites | none | NO |
| 13F F1 | mandatory | PASS | APPLICABLE | re-run on the candidate | none | YES |
| 13H-12I-01 | optional | PASS | APPLICABLE | regression suites | none | NO |
| 13H-BRIEF-02 | mandatory | PASS | APPLICABLE | re-run on the candidate | none | YES |
| 13H-RC-18 | mandatory | PASS | APPLICABLE | re-run on the candidate | none | YES |
| 13H-RC-19 | mandatory | PASS | APPLICABLE | re-run on the candidate | none | YES |
| 13H-RC-20 | mandatory | PASS | APPLICABLE | re-run on the candidate | none | YES |
| 13H-RC-21 | mandatory | PASS | APPLICABLE | re-run on the candidate | none | YES |
| 13H-RC-24 | mandatory | PASS | APPLICABLE | re-run on the candidate | none | YES |
| 13H-RC-48 | mandatory | PASS | APPLICABLE | repeat on the candidate | none | YES |
| F1-R | mandatory | PASS | APPLICABLE | re-run on the candidate | none | YES |
| Q11 | mandatory | PASS | NOT APPLICABLE: interactive logging is excluded from v1.4.0 (owner, Option B) | proof of absence (manifest, dex, broadcast) | none | NO |
| WF S1, S6 | optional | PASS | APPLICABLE | regression suites | none | NO |
| WF-A1–A21 (host) | mandatory | PASS | APPLICABLE | re-run on the candidate | none | YES |
| WF-A12 | mandatory | PASS | APPLICABLE | re-run on the candidate | none | YES |
| WF-A13 | mandatory | PASS | APPLICABLE | re-run on the candidate | none | YES |
| WF-A15 | mandatory | PASS | APPLICABLE | re-run on the candidate | none | YES |
| 13B DS1–DS10 | optional | PASS | APPLICABLE | regression suites | none | NO |
| 13B/13C R1–R5 | optional | PASS | APPLICABLE | regression suites | none | NO |
| 13C C1–C12 | optional | PASS | APPLICABLE | regression suites | none | NO |
| 13C M1–M8 | optional | PASS | APPLICABLE | regression suites | none | NO |
| 13D D1–D11 | optional | PASS | APPLICABLE | regression suites | none | NO |
| 13H-RM-03 | mandatory | PASS | APPLICABLE | re-run on the candidate | none | YES |
| 13H-RM-04 | optional | PASS | APPLICABLE | regression suites | none | NO |
| 13H-UI-01 | optional | PASS | APPLICABLE | regression suites | none | NO |
| 13H-UI-03 | optional | PASS | APPLICABLE | regression suites | none | NO |
| 13H-UI-04 | optional | PASS | APPLICABLE | regression suites | none | NO |
| 13H-UI-05 | optional | PASS | APPLICABLE | regression suites | none | NO |
| U-3 (H-3) | optional | PASS | APPLICABLE | regression suites | none | NO |
| U-6 | optional | PASS | APPLICABLE | regression suites | none | NO |
| U-7 | optional | PASS | APPLICABLE | regression suites | none | NO |
| UI X1–X10 | optional | PASS | APPLICABLE | regression suites | none | NO |
| 13H-12I-02 | optional | PASS | APPLICABLE | regression suites | none | NO |
| 13H-JRN-01 | mandatory | PASS | APPLICABLE | re-run on the candidate | none | YES |
| 13H-JRN-02 | mandatory | PASS | APPLICABLE | re-run on the candidate | none | YES |
| 13H-JRN-03 | optional | INCONCLUSIVE | APPLICABLE | none required; keep the verdict | none | NO |
| 13H-JRN-04 | mandatory | PASS | DECIDED at Gate 13H | none | none | NO |
| 13H-13G-01 | optional | INCONCLUSIVE | APPLICABLE | none required; keep the verdict | none | NO |
| 13H-RC-31 | mandatory | INCONCLUSIVE | APPLICABLE | phone run if authorized, or your explicit acceptance as NOT RUN / partial where eligible | physical, owner | YES |
| 13H-RC-36 | mandatory | INCONCLUSIVE | APPLICABLE | phone run if authorized, or your explicit acceptance as NOT RUN / partial where eligible | physical, owner | YES |
| 13H-UI-02 | optional | NOT RUN | APPLICABLE | none required; keep the verdict | none | NO |
| 13H-UI-06 | optional | NOT RUN | APPLICABLE | none required; keep the verdict | none | NO |
| 13H-UI-07 | optional | NOT RUN | APPLICABLE | none required; keep the verdict | none | NO |
| 13H-UI-08 | optional | NOT RUN | APPLICABLE | none required; keep the verdict | none | NO |
| J1–J5 [phone] | optional | NOT RUN | APPLICABLE | none required; keep the verdict | none | NO |
| U-2 | mandatory | NOT RUN | APPLICABLE | phone run if authorized, or your explicit acceptance as NOT RUN / partial where eligible | physical, owner | YES |
| WF-A17 [device] | optional | NOT RUN | APPLICABLE | none required; keep the verdict | none | NO |
| X7 [device] | optional | NOT RUN | APPLICABLE | none required; keep the verdict | none | NO |
| X8 [device] | optional | INCONCLUSIVE | APPLICABLE | none required; keep the verdict | none | NO |
| X9 [device] | optional | NOT RUN | APPLICABLE | none required; keep the verdict | none | NO |
| E2-G2 | optional | INCONCLUSIVE | APPLICABLE | none required; keep the verdict | none | NO |
| E3-G2 [phone] | optional | NOT RUN | APPLICABLE | none required; keep the verdict | none | NO |
| Q5 [phone] | mandatory | PASS | NOT APPLICABLE: a check of the "+1" on the phone | none | none | NO |
| Q13 | mandatory | PASS | APPLICABLE IN PART: lock-screen and hub privacy also covers the read-only widget (RO5, T11) | emulator re-check; phone: see RO5 [phone] and plan P-03 | none | YES |
| Q14 [phone] | optional | PASS | APPLICABLE | regression suites | none | NO |
| R-W7 [phone] | mandatory | NOT RUN | NOT APPLICABLE: a check of the "+1" on the phone | none | none | NO |
| RO1 [phone] | mandatory | INCONCLUSIVE | APPLICABLE | phone run if authorized, or your explicit acceptance as NOT RUN / partial where eligible | physical, owner | YES |
| RO5 [phone] | mandatory | PASS | APPLICABLE | none for the phone; repeat on emulators | physical | YES |
| RO9 [phone] | mandatory | INCONCLUSIVE | APPLICABLE | phone run if authorized, or your explicit acceptance as NOT RUN / partial where eligible | physical, owner | YES |
| W17 [phone] | optional | NOT RUN | NOT APPLICABLE: a check of the "+1" on the phone | none | none | NO |
| 13H-13A-01 | optional | INCONCLUSIVE | APPLICABLE | none required; keep the verdict | none | NO |
| 13H-13A-02 | optional | PASS | APPLICABLE | regression suites | none | NO |
| 13H-13A-03 | optional | NOT RUN | APPLICABLE | none required; keep the verdict | none | NO |
| 13H-E3-01 | optional | NOT RUN | APPLICABLE | none required; keep the verdict | none | NO |
| 13H-PHYS-00 | mandatory | PASS | APPLICABLE | none: the 13H session record | none | NO |
| 13H-RC-37 | mandatory | NOT RUN | APPLICABLE | phone run if authorized, or your explicit acceptance as NOT RUN / partial where eligible | physical, owner | YES |
| 13H-RC-38 | optional | NOT RUN | APPLICABLE | none required; keep the verdict | none | NO |
| J6 | optional | INCONCLUSIVE | APPLICABLE | none required; keep the verdict | none | NO |
| J15 | optional | PASS | APPLICABLE | regression suites | none | NO |
| Q8 [phone] | mandatory | PASS | NOT APPLICABLE: a check of the "+1" on the phone | none | none | NO |
| Q15 [phone] | mandatory | INCONCLUSIVE | APPLICABLE IN PART: battery and alarms of a read-only widget (RO8); the tap timing half is gone | phone run if authorized, or acceptance with RO8 [phone] | owner, physical | YES |
| R-W6 [phone] | optional | NOT RUN | APPLICABLE: see PHASE_13I_RISKS.md | none proposed: fault injection on the phone is not authorized | owner, physical | with R-W6 |
| RO8 [phone] | mandatory | INCONCLUSIVE | APPLICABLE | phone run if authorized, or your explicit acceptance as NOT RUN / partial where eligible | physical, owner | YES |
| RR13 [phone] | mandatory | INCONCLUSIVE | NOT APPLICABLE: a check of the "+1" on the phone | none | none | NO |
| RR16 [phone] | mandatory | PASS | NOT APPLICABLE: a check of the "+1" on the phone | none | none | NO |
| 13H-E2-01 | optional | INCONCLUSIVE | APPLICABLE | none required; keep the verdict | none | NO |
| 13H-UI-09 | optional | NOT RUN | APPLICABLE | none required; keep the verdict | none | NO |
| 13H-UI-10 | optional | NOT RUN | APPLICABLE | none required; keep the verdict | none | NO |
| M9 [phone] | optional | NOT RUN | APPLICABLE | none required; keep the verdict | none | NO |
| RR12 [phone] | mandatory | INCONCLUSIVE | NOT APPLICABLE: a check of the "+1" on the phone | none | none | NO |
| U-8 | optional | INCONCLUSIVE | APPLICABLE | none required; keep the verdict | none | NO |
| 13H-13D-01 | optional | NOT RUN | APPLICABLE | none required; keep the verdict | none | NO |
| 13H-AWS-01 | mandatory | PASS | APPLICABLE IN PART: the lifecycle displays are shared states | screens for every kept state | none | YES |
| 13H-AWS-02 | mandatory | PASS | APPLICABLE IN PART: Water renamed, off, absent and at goal are shared states | the same states with the new button | none | YES |
| 13H-AWS-03 | mandatory | NOT RUN | APPLICABLE: now the main fallback qualification row | RO1-RO9 and T7 for the Open Water widget | none | YES |
| 13H-E1-01 | mandatory | PASS | APPLICABLE | re-run on the candidate | none | YES |
| 13H-E2-02 | optional | N/A | APPLICABLE: 13H changed nothing the launcher shows, 13I will | launcher observations with the changed widget | none | NO |
| 13H-E3-02 | optional | NOT RUN | APPLICABLE | none required; keep the verdict | none | NO |
| 13H-RC-09 | mandatory | PASS | APPLICABLE | re-run on the candidate | none | YES |
| 13H-RC-23 | mandatory | PASS | APPLICABLE | re-run on the candidate | none | YES |
| 13H-RC-25 | mandatory | PASS | APPLICABLE | re-run on the candidate | none | YES |
| 13H-RC-26 | mandatory | PASS | APPLICABLE | re-run on the candidate | none | YES |
| 13H-RCW-10 | mandatory | PASS | APPLICABLE | repeat for Arc Progress and Open Water on the fallback build | none | YES |
| A7 (device transfer) | mandatory | PASS | APPLICABLE | repeat for Arc Progress and Open Water on the fallback build | none | YES |
| A8 | mandatory | PASS | APPLICABLE | repeat for Arc Progress and Open Water on the fallback build | none | YES |
| A17 | mandatory | PASS | APPLICABLE | repeat for Arc Progress and Open Water on the fallback build | none | YES |
| Q1 | mandatory | PASS | NOT APPLICABLE: interactive logging is excluded from v1.4.0 (owner, Option B) | proof of absence (manifest, dex, broadcast) | none | NO |
| Q2 | mandatory | PASS | APPLICABLE IN PART: one shared engine is kept for activities; headless creation is removed | re-run cold, warm and repeated launches on the fallback build; prove no headless start | none | YES |
| Q4 | mandatory | PASS | NOT APPLICABLE: interactive logging is excluded from v1.4.0 (owner, Option B) | proof of absence (manifest, dex, broadcast) | none | NO |
| Q5 | mandatory | PASS | NOT APPLICABLE: interactive logging is excluded from v1.4.0 (owner, Option B) | proof of absence (manifest, dex, broadcast) | none | NO |
| Q6 | mandatory | PASS | NOT APPLICABLE: interactive logging is excluded from v1.4.0 (owner, Option B) | proof of absence (manifest, dex, broadcast) | none | NO |
| Q7 | mandatory | PASS | NOT APPLICABLE: interactive logging is excluded from v1.4.0 (owner, Option B) | proof of absence (manifest, dex, broadcast) | none | NO |
| Q9 | mandatory | PASS | NOT APPLICABLE: interactive logging is excluded from v1.4.0 (owner, Option B) | proof of absence (manifest, dex, broadcast) | none | NO |
| Q10 | mandatory | PASS | APPLICABLE IN PART: "No Open Water route writes" is part of Q10; the receiver half becomes a proof of absence | OPEN_WATER sent from the shell and a second app, cold and warm, database compared; old receiver name undeliverable | none | YES |
| Q12 | mandatory | PASS | NOT APPLICABLE: interactive logging is excluded from v1.4.0 (owner, Option B) | proof of absence (manifest, dex, broadcast) | none | NO |
| Q14 | mandatory | PASS | APPLICABLE IN PART: zero network applies to every widget (RO7) | per-step zero-byte check on the fallback build | none | YES |
| Q15 | mandatory | PASS | NOT APPLICABLE: interactive logging is excluded from v1.4.0 (owner, Option B) | proof of absence (manifest, dex, broadcast) | none | NO |
| R-W11 | mandatory | OWNER DECISION | APPLICABLE: see PHASE_13I_RISKS.md | 13I-A investigation done; owner decision | owner | YES |
| RO1 | mandatory | PASS | APPLICABLE | repeat for Arc Progress and Open Water on the fallback build | none | YES |
| RO3 | mandatory | PASS | APPLICABLE | repeat for Arc Progress and Open Water on the fallback build | none | YES |
| RO4 | mandatory | PASS | APPLICABLE | repeat for Arc Progress and Open Water on the fallback build | none | YES |
| RO6 | mandatory | PASS | APPLICABLE | repeat for Arc Progress and Open Water on the fallback build | none | YES |
| RO7 | mandatory | PASS | APPLICABLE | repeat for Arc Progress and Open Water on the fallback build | none | YES |
| RO8 | mandatory | PASS | APPLICABLE | repeat for Arc Progress and Open Water on the fallback build | none | YES |
| RO9 | mandatory | PASS | APPLICABLE | repeat for Arc Progress and Open Water on the fallback build | none | YES |
| RR1 | mandatory | PASS | APPLICABLE IN PART: the read-only half (a marker keeps today uncertain) stays under A17 | marker fixture across midnight on the fallback build | none | YES |
| RR2 | mandatory | PASS | APPLICABLE IN PART: the read-only half (dated re-render) stays under RO3/A16 | zone changes with both widgets on the fallback build | none | YES |
| RR3 | mandatory | PASS | APPLICABLE IN PART: the read-only half (no future day shown as today) stays under RO3 | clock rollback with both widgets | none | YES |
| RR4 | mandatory | PASS | NOT APPLICABLE: interactive logging is excluded from v1.4.0 (owner, Option B) | proof of absence (manifest, dex, broadcast) | none | NO |
| RR5 | mandatory | PASS | APPLICABLE IN PART: future-dated entries stay display only | snapshot fixtures on the fallback build | none | YES |
| RR6 | mandatory | PASS | APPLICABLE IN PART: a snapshot from another date stays display only | snapshot fixtures on the fallback build | none | YES |
| RR7 | mandatory | PASS | APPLICABLE IN PART: a null Water stamp still refuses the snapshot (strict parser) | parser suites | none | YES |
| RR8 | mandatory | PASS | NOT APPLICABLE: interactive logging is excluded from v1.4.0 (owner, Option B) | proof of absence (manifest, dex, broadcast) | none | NO |
| RR9 | mandatory | PASS | NOT APPLICABLE: interactive logging is excluded from v1.4.0 (owner, Option B) | proof of absence (manifest, dex, broadcast) | none | NO |
| RR10 | mandatory | PASS | NOT APPLICABLE: interactive logging is excluded from v1.4.0 (owner, Option B) | proof of absence (manifest, dex, broadcast) | none | NO |
| RR15 | mandatory | PASS | APPLICABLE | repeat for Arc Progress and Open Water on the fallback build | none | YES |
| RR16 | mandatory | FAIL | NOT APPLICABLE: interactive logging is excluded from v1.4.0 (owner, Option B). The historical FAIL stands; it is not fixed | proof of absence (manifest, dex, broadcast) | none | NO |
| W10 | mandatory | PASS | NOT APPLICABLE: interactive logging is excluded from v1.4.0 (owner, Option B) | proof of absence (manifest, dex, broadcast) | none | NO |
| 13H-E3-03 | mandatory | PASS | NOT APPLICABLE: interactive logging is excluded from v1.4.0 (owner, Option B) | proof of absence (manifest, dex, broadcast) | none | NO |
| 13H-E3-04 | optional | NOT RUN | APPLICABLE | none required; keep the verdict | none | NO |
| F1 | mandatory | PASS | NOT APPLICABLE: interactive logging is excluded from v1.4.0 (owner, Option B) | proof of absence (manifest, dex, broadcast) | none | NO |
| F2 | mandatory | PASS | NOT APPLICABLE: interactive logging is excluded from v1.4.0 (owner, Option B) | proof of absence (manifest, dex, broadcast) | none | NO |
| F3 | mandatory | FAIL | NOT APPLICABLE: interactive logging is excluded from v1.4.0 (owner, Option B). The historical FAIL stands; it is not fixed | proof of absence (manifest, dex, broadcast) | none | NO |
| F4 | mandatory | PASS | NOT APPLICABLE: interactive logging is excluded from v1.4.0 (owner, Option B) | proof of absence (manifest, dex, broadcast) | none | NO |
| F5 | mandatory | FAIL | NOT APPLICABLE: interactive logging is excluded from v1.4.0 (owner, Option B). The historical FAIL stands; it is not fixed | proof of absence (manifest, dex, broadcast) | none | NO |
| K1 | mandatory | PASS | NOT APPLICABLE: interactive logging is excluded from v1.4.0 (owner, Option B) | proof of absence (manifest, dex, broadcast) | none | NO |
| K2 | mandatory | PASS | NOT APPLICABLE: interactive logging is excluded from v1.4.0 (owner, Option B) | proof of absence (manifest, dex, broadcast) | none | NO |
| K3 | mandatory | PASS | NOT APPLICABLE: interactive logging is excluded from v1.4.0 (owner, Option B) | proof of absence (manifest, dex, broadcast) | none | NO |
| K4 | mandatory | PASS | NOT APPLICABLE: interactive logging is excluded from v1.4.0 (owner, Option B) | proof of absence (manifest, dex, broadcast) | none | NO |
| K5 | mandatory | PASS | NOT APPLICABLE: interactive logging is excluded from v1.4.0 (owner, Option B) | proof of absence (manifest, dex, broadcast) | none | NO |
| K6 | mandatory | PASS | NOT APPLICABLE: interactive logging is excluded from v1.4.0 (owner, Option B) | proof of absence (manifest, dex, broadcast) | none | NO |
| K7 | mandatory | PASS | NOT APPLICABLE: interactive logging is excluded from v1.4.0 (owner, Option B) | proof of absence (manifest, dex, broadcast) | none | NO |
| K8 | optional | N/A | NOT APPLICABLE (as before) | none | none | NO |
| Q8 | mandatory | PASS | NOT APPLICABLE: interactive logging is excluded from v1.4.0 (owner, Option B) | proof of absence (manifest, dex, broadcast) | none | NO |
| R-W6 | mandatory | OWNER DECISION | APPLICABLE: see PHASE_13I_RISKS.md | 13I-A investigation done; owner decision | owner | YES |
| RR12 | mandatory | PASS | NOT APPLICABLE: interactive logging is excluded from v1.4.0 (owner, Option B) | proof of absence (manifest, dex, broadcast) | none | NO |
| RR13 | mandatory | PASS | NOT APPLICABLE: interactive logging is excluded from v1.4.0 (owner, Option B) | proof of absence (manifest, dex, broadcast) | none | NO |
| RR14 | mandatory | PASS | NOT APPLICABLE: interactive logging is excluded from v1.4.0 (owner, Option B) | proof of absence (manifest, dex, broadcast) | none | NO |
| RR17 | mandatory | PASS | NOT APPLICABLE: interactive logging is excluded from v1.4.0 (owner, Option B) | proof of absence (manifest, dex, broadcast) | none | NO |
| X1 | mandatory | PASS | NOT APPLICABLE: interactive logging is excluded from v1.4.0 (owner, Option B) | proof of absence (manifest, dex, broadcast) | none | NO |
| X2 | mandatory | PASS | NOT APPLICABLE: interactive logging is excluded from v1.4.0 (owner, Option B) | proof of absence (manifest, dex, broadcast) | none | NO |
| X3 | mandatory | PASS | NOT APPLICABLE: interactive logging is excluded from v1.4.0 (owner, Option B) | proof of absence (manifest, dex, broadcast) | none | NO |
| 13H-IOS-01 | optional | PASS | APPLICABLE | regression suites | none | NO |
| 13H-IOS-02 | optional | PASS | APPLICABLE | regression suites | none | NO |
| 13H-IOS-03 | optional | PASS | APPLICABLE | regression suites | none | NO |
| U-5 | optional | NOT RUN | APPLICABLE | none required; keep the verdict | none | NO |
| 13H-13A-04 | optional | PASS | APPLICABLE | regression suites | none | NO |
| 13H-13A-05 | optional | PASS | APPLICABLE | regression suites | none | NO |
| 13H-E1-02 | mandatory | PASS | APPLICABLE IN PART: source tests for native writes, services and alarms are shared | re-run on the changed sources | none | YES |
| 13H-RC-02 | mandatory | PASS | APPLICABLE | re-run on the candidate | none | YES |
| 13H-RC-14 | mandatory | PASS | APPLICABLE: baseline becomes 21 components, 4 exported | audit of the fallback build and of the signed APK | none | YES |
| 13H-RC-41 | mandatory | PASS | APPLICABLE | re-run on the candidate | none | YES |
| 13H-RCW-15 | mandatory | PASS | APPLICABLE IN PART: the hook scan applies to any candidate | scan of the candidate, plus the removed interactive names | none | YES |
| A13 | mandatory | PASS | APPLICABLE: baseline becomes 21 components, 4 exported | audit of the fallback build and of the signed APK | none | YES |
| J11–J14 | mandatory | PASS | APPLICABLE | re-run on the candidate | none | YES |
| T1 | mandatory | PASS | NOT APPLICABLE: interactive logging is excluded from v1.4.0 (owner, Option B) | proof of absence (manifest, dex, broadcast) | none | NO |
| T2 | mandatory | PASS | APPLICABLE | repeat for Arc Progress and Open Water on the fallback build | none | YES |
| T3 | mandatory | PASS | NOT APPLICABLE: interactive logging is excluded from v1.4.0 (owner, Option B) | proof of absence (manifest, dex, broadcast) | none | NO |
| T4 | mandatory | PASS | NOT APPLICABLE: interactive logging is excluded from v1.4.0 (owner, Option B) | proof of absence (manifest, dex, broadcast) | none | NO |
| T5 | mandatory | PASS | NOT APPLICABLE: interactive logging is excluded from v1.4.0 (owner, Option B) | proof of absence (manifest, dex, broadcast) | none | NO |
| T6 | mandatory | PASS | NOT APPLICABLE: interactive logging is excluded from v1.4.0 (owner, Option B) | proof of absence (manifest, dex, broadcast) | none | NO |
| T7 | mandatory | PASS | APPLICABLE IN PART: mandatory for the fallback by spec § 6.10 | T7 test on the fallback, API 24-36 | none | YES |
| T8 | mandatory | PASS | APPLICABLE IN PART: an explicit tap is the only activity start | fallback tap, render, alarm and broadcast cases | none | YES |
| T9 | mandatory | PASS | APPLICABLE | repeat for Arc Progress and Open Water on the fallback build | none | YES |
| T10 | mandatory | PASS | APPLICABLE | repeat for Arc Progress and Open Water on the fallback build | none | YES |
| T11 | mandatory | PASS | APPLICABLE | repeat for Arc Progress and Open Water on the fallback build | none | YES |
| T12 | mandatory | PASS | APPLICABLE | repeat for Arc Progress and Open Water on the fallback build | none | YES |
| T13 | mandatory | PASS | APPLICABLE IN PART: one database owner per process still holds | source test: no native database access, one engine | none | YES |
| T14 | mandatory | PASS | APPLICABLE: baseline becomes 21 components, 4 exported | audit of the fallback build and of the signed APK | none | YES |
| T15 | mandatory | PASS | APPLICABLE: baseline becomes 21 components, 4 exported | audit of the fallback build and of the signed APK | none | YES |
| T16 | mandatory | PASS | NOT APPLICABLE: interactive logging is excluded from v1.4.0 (owner, Option B) | proof of absence (manifest, dex, broadcast) | none | NO |
| T17 | mandatory | PASS | APPLICABLE IN PART: an uncertain state must still be honest | kept uncertain wording; no outcome is claimed | none | YES |
| T18 | mandatory | PASS | APPLICABLE | repeat for Arc Progress and Open Water on the fallback build | none | YES |
| T19 | mandatory | PASS | NOT APPLICABLE: interactive logging is excluded from v1.4.0 (owner, Option B) | proof of absence (manifest, dex, broadcast) | none | NO |
| T20 | mandatory | PASS | NOT APPLICABLE: interactive logging is excluded from v1.4.0 (owner, Option B) | proof of absence (manifest, dex, broadcast) | none | NO |
| 13G § 6 copy | mandatory | OWNER DECISION | APPLICABLE: open owner decision | owner answer (PHASE_13I_OWNER_DECISIONS.md) | owner | YES |
| 13H-12I-03 | optional | NOT RUN | APPLICABLE | none required; keep the verdict | none | NO |
| 13H-12I-04 | optional | NOT RUN | APPLICABLE | none required; keep the verdict | none | NO |
| 13H-13C-01 | optional | OWNER DECISION | APPLICABLE: open owner decision | owner answer (PHASE_13I_OWNER_DECISIONS.md) | owner | NO |
| 13H-AWS-04 | optional | PASS | APPLICABLE | regression suites | none | NO |
| 13H-BRIEF-03 | mandatory | PASS | APPLICABLE: baseline becomes 21 components, 4 exported | audit of the fallback build and of the signed APK | none | YES |
| 13H-BRIEF-04 | mandatory | PASS | APPLICABLE | repeat on the candidate | none | YES |
| 13H-RC-43 | mandatory | OWNER DECISION | APPLICABLE: open owner decision | owner answer (PHASE_13I_OWNER_DECISIONS.md) | owner | YES |
| 13H-RC-46 | optional | NOT RUN | APPLICABLE | none required; keep the verdict | none | NO |
| 13H-RC-47 | optional | OWNER DECISION | APPLICABLE: open owner decision | owner answer (PHASE_13I_OWNER_DECISIONS.md) | owner | NO |
| 13H-RM-05 | mandatory | PASS | APPLICABLE | re-run on the candidate | none | YES |
| 13H-STATE-01 | mandatory | PASS | APPLICABLE | re-run on the candidate | none | YES |
| C13 | mandatory | OWNER DECISION | APPLICABLE: open owner decision | owner answer (PHASE_13I_OWNER_DECISIONS.md) | owner | YES |
| C-G1–C-G12 / D-G1–D-G13 / B1–B9 | optional | OWNER DECISION | APPLICABLE: open owner decision | owner answer (PHASE_13I_OWNER_DECISIONS.md) | owner | NO |
| D12 | mandatory | OWNER DECISION | APPLICABLE: open owner decision | owner answer (PHASE_13I_OWNER_DECISIONS.md) | owner | YES |
| E11 | mandatory | OWNER DECISION | DECIDED: Option B, "Open Water" | OW-1 to OW-7 | owner | YES |
| G13G-1 | mandatory | OWNER DECISION | APPLICABLE: open owner decision | owner answer (PHASE_13I_OWNER_DECISIONS.md) | owner | YES |
| I1–I8 (13G) | mandatory | OWNER DECISION | APPLICABLE: open owner decision | owner answer (PHASE_13I_OWNER_DECISIONS.md) | owner | YES |
| J6 implementation | optional | OWNER DECISION | APPLICABLE: open owner decision | owner answer (PHASE_13I_OWNER_DECISIONS.md) | owner | NO |
| J7 | optional | OWNER DECISION | APPLICABLE: open owner decision | owner answer (PHASE_13I_OWNER_DECISIONS.md) | owner | NO |
| M10 | mandatory | OWNER DECISION | APPLICABLE: open owner decision | owner answer (PHASE_13I_OWNER_DECISIONS.md) | owner | YES |
| P21 V1 (17:48:00) | optional | PASS | APPLICABLE | regression suites | none | NO |
| 13H-AWS-05 | mandatory | NOT RUN | APPLICABLE | Phase 13I, later checkpoints | signing | YES |
| 13H-RC-01 | mandatory | NOT RUN | APPLICABLE | Phase 13I, later checkpoints | signing | YES |
| 13H-RC-04 | mandatory | NOT RUN | APPLICABLE | Phase 13I, later checkpoints | signing | YES |
| 13H-RC-12 | mandatory | NOT RUN | APPLICABLE | Phase 13I, later checkpoints | signing | YES |
| 13H-RC-13 | mandatory | NOT RUN | APPLICABLE | Phase 13I, later checkpoints | signing | YES |
| 13H-RC-15 | mandatory | NOT RUN | APPLICABLE | Phase 13I, later checkpoints | signing | YES |
| 13H-RC-16 | mandatory | NOT RUN | APPLICABLE | Phase 13I, later checkpoints | Gate P or 13I documents | YES |
| 13H-RC-17 | mandatory | NOT RUN | APPLICABLE | Phase 13I, later checkpoints | signing | YES |
| 13H-RC-27 | mandatory | NOT RUN | APPLICABLE | phone run if authorized, or your explicit acceptance as NOT RUN / partial where eligible | signing, physical, owner | YES |
| 13H-RC-28 | mandatory | NOT RUN | APPLICABLE | phone run if authorized, or your explicit acceptance as NOT RUN / partial where eligible | signing, physical, owner | YES |
| 13H-RC-29 | mandatory | NOT RUN | APPLICABLE | phone run if authorized, or your explicit acceptance as NOT RUN / partial where eligible | signing, physical, owner | YES |
| 13H-RC-30 | mandatory | NOT RUN | APPLICABLE | phone run if authorized, or your explicit acceptance as NOT RUN / partial where eligible | signing, physical, owner | YES |
| 13H-RC-40 | mandatory | NOT RUN | APPLICABLE | Phase 13I, later checkpoints | Gate P or 13I documents | YES |
| 13H-RC-44 | mandatory | NOT RUN | APPLICABLE | Phase 13I, later checkpoints | Gate P or 13I documents | YES |
| Q2 [signed] | mandatory | NOT RUN | APPLICABLE IN PART: a signed cold start still applies, without the '+1' | on the signed candidate | signing | YES |
| Q10 [signed] | mandatory | NOT RUN | APPLICABLE: aapt2 audit of the signed APK: 21 components, 4 exported | on the signed candidate | signing | YES |
| Q14 [signed] | mandatory | NOT RUN | APPLICABLE: per-step zero network on the signed build | on the signed candidate | signing | YES |
| RR11 | mandatory | NOT RUN | NOT APPLICABLE: needsUpdate exists only for headless commands; the signed upgrade itself stays (13H-RC-17, WF-A12 [device]) | none | signing | NO |
| RR16 [signed] | mandatory | NOT RUN | NOT APPLICABLE: token behaviour is interactive only; the display after force-stop stays under RO8 | none | signing | NO |
| WF-A12 [device] | mandatory | NOT RUN | APPLICABLE | phone run if authorized, or your explicit acceptance as NOT RUN / partial where eligible | signing, physical, owner | YES |
| 13H-12I-05 | mandatory | NOT RUN | APPLICABLE | phone run if authorized, or your explicit acceptance as NOT RUN / partial where eligible | physical, owner | YES |
| 13H-AUD-01 | optional | NOT RUN | APPLICABLE | none required; keep the verdict | none | NO |
| AC N5 [device] | optional | NOT RUN | APPLICABLE | none required; keep the verdict | none | NO |
| U-1 | mandatory | NOT RUN | APPLICABLE | phone run if authorized, or your explicit acceptance as NOT RUN / partial where eligible | physical, owner | YES |
| U-4 (1 s cutoff) | optional | NOT RUN | APPLICABLE | none required; keep the verdict | none | NO |
| U-4 (OxygenOS sound / loudness) | optional | NOT RUN | APPLICABLE | none required; keep the verdict | none | NO |
| U-4 (wired headphones) | mandatory | NOT RUN | APPLICABLE | phone run if authorized, or your explicit acceptance as NOT RUN / partial where eligible | physical, owner | YES |
| U-8 (sound start) | optional | NOT RUN | APPLICABLE | none required; keep the verdict | none | NO |
| 13H-A11Y-3 | mandatory | PASS | APPLICABLE: closed correction | regression suites | none | YES |
| 13H-TZ-1 | mandatory | PASS | APPLICABLE: closed correction | regression suites | none | YES |
| 13H-A11Y-4 | mandatory | PASS | APPLICABLE: closed correction | regression suites | none | YES |
| 13H-REM-1 | mandatory | OWNER DECISION | APPLICABLE: see PHASE_13I_RISKS.md | 13I-A investigation done; owner decision | owner | YES |
| 13H-PICK-LIVE | optional | OWNER DECISION | DECIDED at Gate 13H | none | none | NO |
| 13H-PICK-PORTRAIT | mandatory | OWNER DECISION | DECIDED at Gate 13H | none | none | NO |
| 13H-F6 | mandatory | PASS | APPLICABLE | re-run on the candidate | none | YES |
| 13H-F7 | mandatory | PASS | APPLICABLE | re-run on the candidate | none | YES |
