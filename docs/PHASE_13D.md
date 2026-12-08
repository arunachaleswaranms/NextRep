# Phase 13D: NextRep v1.4.0 Settings, contextual help and Focus Guard experience

Release: **v1.4.0 Arc Companion**. Theme: **Simpler, Smarter, Closer.**

This phase gives NextRep one Settings hub, a dedicated Hydration Coach
screen, a guided Focus Guard set-up, honest Focus Guard reliability
wording (J1–J5), a notification-permission rationale before Android's
prompt, and the eight offline contextual-help topics of
[UI_UX_V1_4_SPEC.md](UI_UX_V1_4_SPEC.md) § 9, following its § 7.2,
§ 7.4–§ 7.6, § 8 and the D1–D12 criteria.

**Status: IN PROGRESS** (branch `phase/13d-v1.4-settings-contextual-help`).

## 1. Baseline verification and owner authorization

Verified on 8 December 2026, before any implementation.

| Item | Expected | Verified |
|---|---|---|
| `origin/main` | `a2ec699355d699afb1592430ae7d060a399b1d9b` | `a2ec699355d699afb1592430ae7d060a399b1d9b` |
| PR #37 | merged | MERGED 2026-12-08 01:46:57 UTC, merge commit `a2ec699`, head `3562c9b819937c856695bb486b2d57061a255534` |
| Final PR-head CI | 47871851491, both jobs passed | success on `3562c9b`: Format, analyze and test ✓; Android builds and permission audit ✓ |
| Post-merge CI | [47965442297](https://github.com/arunachaleswaranms/NextRep/actions/runs/47965442297) | when the phase started, the first job had passed and the Android job was still running; it was watched to completion: **success, both jobs**, on `a2ec699`, completed 02:10:54 UTC. Implementation began only after that |
| Open PRs | none | none |
| Version | `1.3.0+4` | `1.3.0+4` (`pubspec.yaml`) |
| Application ID | `com.nextrep.nextrep` | unchanged |
| Database schema | v7 | `schemaVersion => 7` |
| Backup | writer 4, readers 1–4 | `BackupFormat.formatVersion = 4`; layouts 1–4 |
| Achievements | 32 | 32 catalog entries |
| Latest release | v1.3.0 | `v1.3.0`, assets `NextRep-v1.3.0-android.apk` (`sha256:a706759703f8894c2ef33772bb7d48a04e23fb0685b0e0639ffce8997754ec7f`) and its `.sha256` |
| Flutter tests | 2,934 | **2,934 passed**, 0 failed (`flutter test`, full suite started on the clean `a2ec699` tree; the first 13D edit to `settings_rows.dart` landed while it ran, so the authoritative baseline is post-merge CI "All tests": 2,934 passed) |
| JVM tests | 87 | 87 `@Test` methods on `a2ec699`; post-merge CI `:app:testDebugUnitTest` BUILD SUCCESSFUL |
| Permissions / components | 7 / 19 | re-verified by the release audit in § 21 |

The permanent signer (`65b70cd0…f0ba`) is untouched: no signing material
exists in this worktree and nothing was signed or published.

**Worktree.** Existing branches and worktrees were inspected first (one
worktree per earlier phase, all clean; the trusted checkout
`~/labs/NextRep` on an old branch, untouched). The branch
`phase/13d-v1.4-settings-contextual-help` was created from verified
`origin/main` in `~/labs/NextRep-13D`, which has no `key.properties`.

**Authorization.** The owner verified the Phase 13C experience, merged
PR #37 and authorized Phase 13D ("Verified, merged, next.").

## 2. Phase 13C merge and handoff

Recorded in [PHASE_13C.md § 29](PHASE_13C.md#29-gate-13c-outcome-owner-verification-merge-and-phase-13d-authorization)
and [PROJECT_STATE.md](../PROJECT_STATE.md). Gate 13C was accepted as a
whole; the twelve decisions were not individually stated. Persistent
completion Undo is the existing behaviour and stays.

Carried into this phase: R1 for the settings screens, the `SettingsRow`
focus-layout defect, E32's move into "About editing habits", the class-B
help migrations, the remaining class-A removals and the Focus Guard and
Hydration Coach redesigns. Carried past this phase: physical TalkBack,
physical-device animation performance, the landscape Journey strip, the
motion deferrals and every widget feasibility condition.
