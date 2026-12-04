# Phase 13B: NextRep v1.4.0 design system and shared UI foundations

Theme: **Arc Companion — Simpler, Smarter, Closer.** Implements the
design-system part of [UI_UX_V1_4_SPEC.md](UI_UX_V1_4_SPEC.md) (§ 3, § 4,
§ 9, § 10 and the acceptance criteria DS1–DS10 of § 11), as scheduled in
[V1_4_ROADMAP.md](V1_4_ROADMAP.md#13b-design-system-and-shared-ui-foundations).
Authorized by the owner after Gate 13A
([PHASE_13A.md § R](PHASE_13A.md#r-gate-13a-outcome-review-merge-and-phase-13b-authorization)).

**Status: PROPOSED** (PR open, not merged). Sections 3 onwards are
filled in by the phase's later commits.

## 1. Verified baseline

Verified on 4 December 2026 against GitHub and the source, read-only,
before any change.

| Item | Expected | Verified | Evidence |
|---|---|---|---|
| PR #34 (Phase 13A) | merged | merged **2026-12-04 19:16:00 UTC**, merge commit `751df2fc2160d5e80253cf63ef138a81b6611017` | `gh pr view 34` |
| Reviewed final PR head | `7c4319de9f79d4f6caa31322eda65dea79377c8f` | same (`headRefOid`) | `gh pr view 34` |
| PR-head CI | run 47397564557, both jobs passed | **success**: "Format, analyze and test" ✓, "Android builds and permission audit" ✓ | `gh run view 47397564557` |
| `main` | `751df2fc2160d5e80253cf63ef138a81b6611017` | same; unchanged at the start and the end of the baseline check | `git rev-parse origin/main` |
| Post-merge CI | run 47406495451 | **success** (push, head `751df2f`): "Format, analyze and test" ✓ 19:37:33 UTC, "Android builds and permission audit" ✓ 19:44:58 UTC. Implementation started only after both were green | `gh run view 47406495451` |
| Open PRs | none unexpected | **none** | `gh pr list --state open` |
| Latest release | v1.3.0 | **v1.3.0** (Latest), unchanged | `gh release list` |
| Release commit | `bba684be890ea784d3e595d5b712a61b13659a82` | recorded in [PHASE_12I.md § X](PHASE_12I.md#x-publication-outcome-gate-p); tag not touched | — |
| Published APK SHA-256 | `a706759703f8894c2ef33772bb7d48a04e23fb0685b0e0639ffce8997754ec7f` | recorded; no APK downloaded, signed or published in 13B | [PHASE_12I.md § X](PHASE_12I.md#x-publication-outcome-gate-p) |
| Signer SHA-256 | `65b70cd096d1bbf2c0f50ee02f4b55974625cc4cdbead739225f0675afc8f0ba` | recorded; no signing material used | — |
| Version | `1.3.0+4` | `version: 1.3.0+4` | `pubspec.yaml:19` |
| Package | `com.nextrep.nextrep` | `namespace` and `applicationId` | `android/app/build.gradle.kts:24`, `:38` |
| Schema | v7 | `schemaVersion => 7` | `lib/core/database/app_database.dart:67` |
| Backup | writer 4, readers 1–4 | `formatVersion = 4`, `readableVersions = {1, 2, 3, 4}` | `lib/domain/backup/backup_document.dart:45`, `:49` |
| Achievements | 32 | pinned at 32 | `test/app/phase12i_release_test.dart:116` |
| Permissions / components | 7 / 19 | CI's exact-set audit of the release APK (7 permissions); 19 components recorded by Phase 12I for the official APK | `.github/workflows/flutter-ci.yml` |
| Baseline test suite | — | **2,460 passed, 0 failed, 0 skipped** (`flutter test`, Flutter 3.47.5, in the 13B worktree at `751df2f`) | local run |

**Worktree isolation.** The trusted signing checkout `~/labs/NextRep`
was inspected without reading secrets: branch
`phase/11b-smart-hydration` at `15392ce`, clean, nothing unpushed,
`android/key.properties` present (not opened). It was not modified. All
18 existing worktrees were clean with nothing unpushed. No branch or
directory named for 13B existed. Phase 13B works in
`~/labs/NextRep-13B` on `phase/13b-v1.4-design-system`, created from
`751df2f`; it holds no `key.properties`, so any release build there is
signed with the debug key.

## 2. Approved scope

**Allowed:** design tokens; theme configuration; typography; shared UI
components; contextual-help infrastructure (no real content);
accessibility improvements covered by DS1–DS10; mechanical replacement
of duplicated presentation components; shared test infrastructure;
component and regression tests; documentation.

**Not allowed (and not done):** screen redesigns; new routes; the
Settings hub; removing or moving explanatory copy; Focus Guard or
Hydration Coach product changes; Android widgets; Weekly Focus; database
or backup changes; habit, XP, achievement or streak rule changes; new
dependencies; new Android permissions or components; signing or release
configuration; a version increment.
