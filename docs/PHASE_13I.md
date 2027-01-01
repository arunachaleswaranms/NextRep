# Phase 13I: v1.4.0 release qualification

**Status: checkpoints 13I-A to 13I-D and the planning of 13I-E are accepted.
The first phone session (P-01 to P-03, 2 January 2027) is done and waits for
review: two checks passed, and one failed on the size of a button. The other
phone checks each wait for the owner's authorization.** The signed candidate `1.4.0+5` is
unchanged, local and not published. What still blocks the release:
[PHASE_13I_RELEASE_MATRIX.md](PHASE_13I_RELEASE_MATRIX.md). No tag or
release was touched. Phase 13I is **not ready to merge or release**.

| Checkpoint | State |
|---|---|
| 13I-A, preflight and proposals | accepted; the owner's answers are in [PHASE_13I_OWNER_DECISIONS.md](PHASE_13I_OWNER_DECISIONS.md) § 0 |
| 13I-B, implementation and pre-signing qualification | accepted by the owner on 31 December 2026: [PHASE_13I_QUALIFICATION.md](PHASE_13I_QUALIFICATION.md), [PHASE_13I_CHANGES.md](PHASE_13I_CHANGES.md), [PHASE_13I_RELEASE_MATRIX.md](PHASE_13I_RELEASE_MATRIX.md) |
| A11Y-1, before signing | accepted by the owner on 31 December 2026: [the finding](PHASE_13I_RISKS.md#a11y-1-a-flutter-accessibility-error-behind-the-keyboard-found-30-december-2026), [what was run](PHASE_13I_QUALIFICATION.md#12-before-signing-a11y-1) |
| 13I-C, version and signed candidate | accepted by the owner on 1 January 2027, on conditions, all met, and the closure accepted the same day ([closure](PHASE_13I_QUALIFICATION.md#15-closing-checkpoint-13i-c-1-january-2027)): [the candidate](PHASE_13I_CANDIDATE.md), [what was run](PHASE_13I_QUALIFICATION.md#13-checkpoint-13i-c-before-the-freeze). It is local and not published |
| 13I-D, signed upgrade on emulators | accepted by the owner on 1 January 2027: [what was run](PHASE_13I_QUALIFICATION.md#16-checkpoint-13i-d-the-signed-upgrade-1-january-2027) |
| 13I-E, phone checks and the gates | planning accepted; **session A run on 2 January 2027** ([results](PHASE_13I_QUALIFICATION.md#18-session-a-on-the-phone-2-january-2027)); sessions B, C and D aren't authorized: [the runbook](PHASE_13I_PHYSICAL_RUNBOOK.md), [Gate 13I](PHASE_13I_PLANS.md#5-gate-13i-what-it-needs), [Gate P](PHASE_13I_PLANS.md#6-gate-p-publication) |

The rest of this page is the 13I-A record, kept as it was reviewed.

| Part of checkpoint 13I-A | Where |
|---|---|
| 1. Repository preflight | § 1 |
| 2. Release applicability register | [PHASE_13I_APPLICABILITY.md](PHASE_13I_APPLICABILITY.md) |
| 3. Open Water implementation proposal | [PHASE_13I_OPEN_WATER.md](PHASE_13I_OPEN_WATER.md) §§ 1–4, 6–9 |
| 4. Exact proposed component inventory | [PHASE_13I_OPEN_WATER.md](PHASE_13I_OPEN_WATER.md) § 5 |
| 5. Historical owner-approval register | [PHASE_13I_OWNER_DECISIONS.md](PHASE_13I_OWNER_DECISIONS.md) |
| 6–8. H5, R-W6 and R-W11 investigations | [PHASE_13I_RISKS.md](PHASE_13I_RISKS.md) |
| 9–10. Release and physical qualification plans | [PHASE_13I_PLANS.md](PHASE_13I_PLANS.md) |

## 1. Preflight (28 December 2026)

| Check | Result |
|---|---|
| `origin/main` | `cf379c3a9e23ce3bde0688315f76a311b267823e`, as expected |
| PR #43 | merged; reviewed head `abc521b`; the merged tree is identical to it |
| Post-merge CI | [52324257165](https://github.com/arunachaleswaranms/NextRep/actions/runs/52324257165) on `cf379c3`: both jobs successful, 3,940 Flutter tests passed, 22 components, 4 exported |
| Open PRs, `v1.4.0` tag | none |
| Source | 1.3.0+4, `com.nextrep.nextrep`, schema 8, backup writer 5 |
| Published v1.3.0 | downloaded and checked: SHA-256 `a7067597…54ec7f`, signer `65b70cd0…f0ba`, 1.3.0 (4), 7 permissions, 19 components |
| Signing workflow | documented in [ANDROID_SIGNING.md](ANDROID_SIGNING.md): `prepare_android_release.sh`, in the signing checkout only. That checkout is clean; its `key.properties` is git-ignored with mode 600. **Its content was not opened** |
| Work location | a new worktree with no signing configuration. The Phase 13H worktree and the signing checkout weren't used |

## 2. Gate 13H decisions

Recorded in [PHASE_13I_OWNER_DECISIONS.md](PHASE_13I_OWNER_DECISIONS.md)
§ 2. They authorized the 13H development merge, not the permanent
acceptance of any other release risk.

## 3. Applicability

| 13H verdict | Rows | Applicable | In part | Decided | Not applicable | Still blocks release |
|---|---|---|---|---|---|---|
| PASS | 163 | 97 | 18 | 1 | 47 | 85 |
| FAIL | 3 | 0 | 0 | 0 | 3 | 0 |
| NOT RUN | 57 | 52 | 1 | 0 | 4 | 25 |
| INCONCLUSIVE | 16 | 13 | 1 | 0 | 2 | 6 |
| OWNER DECISION | 18 | 15 | 0 | 3 | 0 | 11 |
| N/A | 3 | 1 | 0 | 0 | 2 | 0 |
| **Total** | **260** | **178** | **20** | **4** | **58** | **127** |

The 13H totals are unchanged: PASS 163, FAIL 3, NOT RUN 57, INCONCLUSIVE
16, OWNER DECISION 18, N/A 3, INVALID 0, total 260. RR16, F3 and F5 remain
FAIL in the record and don't apply to a release without interactive
logging.

## 4. Conflicts between governing documents

| # | Conflict | Proposed reading |
|---|---|---|
| 1 | ANDROID_WIDGET_SPEC § 6.10 says the fallback "needs no marker"; RO3, A3 and A17 require a read-only widget to honour one | no marker is ever created; the reader stays (OW-7) |
| 2 | ANDROID_WIDGET_SPEC § 9.1 lets phone checks be accepted as NOT RUN at Gate 13I; PHASE_13E2 § 34.1 says they are still required before release | settled on 30 December 2026: [PHASE_13I_PLANS.md § 3](PHASE_13I_PLANS.md#3-which-clause-governs-the-phone-checks-f3) |
| 3 | R-W6's and R-W11's re-acceptance is written as a condition for *interactive logging*. The risks partly remain without it | decide them for the selected configuration ([PHASE_13I_RISKS.md](PHASE_13I_RISKS.md)) |
| 4 | ANDROID_WIDGET_SPEC § 6.8 says API 36 widgets do nothing after Force stop; a real tap wakes NextRep, writing nothing | correct the spec in 13I-B |
| 5 | RELEASE_CHECKLIST expects exactly 22 components | 21 once Open Water is implemented (OW-2) |

## 5. What was run

Three disposable emulators (API 24, 31, 36) with synthetic data; the 13H
final release build, whose `lib/` and `android/` are identical to
`cf379c3`; and two throwaway builds from detached worktrees, one with
fault points and one with a reordered scheduler. Neither throwaway change
is on this branch. No full test suite was re-run, because this checkpoint
changes only documents; `main`'s CI covers the code.

## 6. Limits of this evidence

- Emulators only. OxygenOS may treat background work differently.
- The Mac was busy during the runs, so timings are upper-end estimates,
  not performance figures.
- Several of my own cases were flawed and were repeated. The flawed
  records are kept and marked INVALID in `raw/corrections.jsonl`.
- Open Water isn't built, so its force-stop and navigation behaviour is
  inferred from the existing widget-body tap, which uses the same kind of
  PendingIntent. It must be tested once implemented.

## 7. Evidence

`~/nextrep-qualification/13i/`, with `index.html` and a sanitized ZIP. It
wasn't uploaded. All 13H evidence is untouched.

## 8. Decisions needed before anything is implemented

| # | Decision | Recommendation |
|---|---|---|
| 1 | Open Water, OW-1 to OW-7 | approve |
| 2 | R-W6 | approve the one-file scheduler correction for 13I-B |
| 3 | H5 | accept as a documented limitation, with a release note |
| 4 | R-W11 | logging half not applicable; accept the rest as an Android limitation |
| 5 | Copy and earlier gates: 13G-COPY, G13G-1, I1–I8, C13, M10, D12, RC-43 | approve or confirm |
| 6 | PHYS: which phone checks to run, and which clause governs the rest | the short session of the plan, then decide the rest |

Answered on 28 December 2026; the "PHYS" clause question on 30 December. The
phone checks themselves are still undecided.
