# Phase 13C: NextRep v1.4.0 core screen UI/UX redesign

Release: **v1.4.0 Arc Companion**. Theme: **Simpler, Smarter, Closer.**

This phase applies the Phase 13B design system to the core screens
(Today, habit cards, the setup funnel, Journey and Calendar, Weekly
Review, Insights, Journal, History, Achievements, Summary and Share),
following [UI_UX_V1_4_SPEC.md](UI_UX_V1_4_SPEC.md) § 6 and its C1–C13
criteria. It changes presentation, copy and navigation between existing
routes only. No rule, stored value, route path, tracking call,
dependency, permission, native component or version changes.

**Status: IN PROGRESS** (branch `phase/13c-v1.4-core-ui-ux`; no PR yet).
Sections 4–26 are written as the work lands.

## 1. Verified baseline

Verified on 6 December 2026 against GitHub (`gh`, `git ls-remote`) and
the source at `origin/main`, before any change.

| Item | Expected | Found | Source |
|---|---|---|---|
| PR #34 (Phase 13A) | merged | merged (`751df2f`) | `gh pr view 34` |
| PR #35 (Phase 13B) | merged | merged (`7ae4b6c`) | `gh pr view 35` |
| PR #36 (Phase 13E1) | merged | merged 2026-12-06 07:26:19 UTC | `gh pr view 36` |
| 13E1 final reviewed head | `98838c96404467ea378bac6454d5af688ee67adc` | the same (`headRefOid`) | `gh pr view 36` |
| 13E1 PR-head CI | 47614275461, both jobs passed | `pull_request` on `98838c9`: "Format, analyze and test" success, "Android builds and permission audit" success | `gh run view` |
| `main` | `cec64f467d062aab849e883f1b14b872bc436ab5` | the same (`origin/main`) | `git ls-remote` |
| Post-merge CI | 47622871638, both jobs passed | `push` on `cec64f4`: both jobs success | `gh run view` |
| Open PRs | none | none | `gh pr list` |
| Latest release | v1.3.0 | v1.3.0, Latest; tag object `e2a2442` → `bba684b` | `gh release view`, `git ls-remote --tags` |
| Release commit | `bba684be890ea784d3e595d5b712a61b13659a82` | the same | tag peel |
| Published APK SHA-256 | `a706759703f8894c2ef33772bb7d48a04e23fb0685b0e0639ffce8997754ec7f` | the same (asset digest) | `gh release view --json assets` |
| Permanent signer SHA-256 | `65b70cd096d1bbf2c0f50ee02f4b55974625cc4cdbead739225f0675afc8f0ba` | as recorded in [PHASE_12I.md § X](PHASE_12I.md#x-publication-outcome-gate-p); not re-read (no signing material is used in this phase) | records |
| Version | `1.3.0+4` | `version: 1.3.0+4` | `pubspec.yaml` |
| Application ID | `com.nextrep.nextrep` | the same | `android/app/build.gradle.kts` |
| Database schema | v7 | `schemaVersion => 7` | `lib/core/database/app_database.dart` |
| Backup writer / readers | format 4 / formats 1–4 | `BackupFormat.formatVersion = 4`; readers 1–4 | `lib/domain/backup/backup_document.dart` |
| Achievements | 32 | 32 definitions | `lib/domain/achievement/achievement_catalog.dart` |
| Android permissions | 7 | 7 (merged manifest audit) | CI audit |
| Android components | 19 | 19 | CI audit |
| Flutter tests | 2,702 passed, 0 failed, 0 skipped | 2,702 passed (13E1 final tree, § 27 of its record) | [PHASE_13E1.md § 27](PHASE_13E1.md#27-final-tree-test-results) |
| JVM tests | 87 passed | 87 | the same |

The full-suite counts are re-run on this branch before any product change
in § 22.

## 2. Owner authorization and phase scope

The owner merged Phase 13E1 and authorized Phase 13C. UI/UX improvement
is the primary objective of v1.4.0.

**Allowed:** core-screen presentation; approved navigation improvements
using existing routes; adoption of the 13B design system; the Today
dashboard and habit-card redesigns; setup funnel simplification and a
setup removal confirmation; Journal and History visual simplification;
Journey presentation with a session-local view selection; Weekly Review
accessibility and presentation; Insights and Summary improvements;
approved class-A copy removals; the 13B accessibility findings assigned
to 13C (R1–R5); tests, emulator qualification and documentation.

**Not allowed:** a Settings hub, `/settings` or `/settings/hydration`;
Focus Guard or Hydration Coach settings redesigns; the 13D help
migration (including removing Focus Guard's "How it works" card);
Android widgets; Weekly Focus; new tracking actions; log-to-goal;
database or backup changes; XP, streak, achievement or Perfect Day rule
changes; reminder scheduler changes; new dependencies, permissions or
native components; a version increment; signing or publication.

**Isolation.**

- Worktree `~/labs/NextRep-13C` on branch `phase/13c-v1.4-core-ui-ux`,
  created from the verified `origin/main` `cec64f4`. Existing branches,
  worktrees and the trusted checkout were inspected first. The trusted
  signing checkout `~/labs/NextRep` was not touched: it stays on its
  own branch, clean. The new worktree has no `android/key.properties`.
- One disposable AVD, `NextRep13C_API36` (Pixel 7 profile, API 36),
  with synthetic data seeded by a temporary entrypoint that is never
  committed. The personal emulator and the owner's phone are not
  addressed.
- No permanent signing key, signing secret, personal backup, journal or
  usage history is read.

## 3. Phase 13E1 merge record

Recorded in [PHASE_13E1.md § 31](PHASE_13E1.md#31-gate-13e1-outcome-merge-record),
[PROJECT_STATE.md](../PROJECT_STATE.md), the roadmap and the widget
spec's status:

- PR #36 merged as `cec64f4` (reviewed head `98838c9`); independent
  technical review complete; PR-head and post-merge CI green;
- Arc Progress **GO** for 13E2; Quick Hydration **GO** for 13E3 on
  [ANDROID_WIDGET_SPEC.md](ANDROID_WIDGET_SPEC.md) revision 5: A2
  (one shared engine per process), S3 render-token replay protection,
  `FLAG_CANCEL_CURRENT`, non-exported widget components;
- E1–E15 with their outstanding owner-dependent obligations;
- preserved: the physical OxygenOS privacy qualification before
  interactive logging ships; RR1–RR17 and the applicable A / W
  criteria; E14 reassessed at Gate 13I; E15; the inconclusive
  17:48:00 ABA record uncounted; the re-probe limitations;
- **the "54 old-token checks" reconciled** from the kept JSONL records
  without reopening the probe: 6 runs × 13 checks = **78**, 0
  transactions. 54 was an arithmetic error in the total.

No widget probe was restored or re-run, and no widget production code
is part of this phase.
