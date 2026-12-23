# Phase 13H — v1.4.0 integration, accessibility, reliability and regression hardening

**Status: in progress on `phase/13h-v1.4-integration-hardening`
(worktree `~/labs/NextRep-13H`). Not merged. Not a release, a version
bump, a signing or a publication.**

## 1. Owner authorization and verified baseline

### 1.1 Authorization (as given by the owner)

The owner merged Phase 13G PR #42 following independent technical
verification and authorized Phase 13H for:

- automated tests, disposable emulators and iOS simulators;
- physical OnePlus / OxygenOS accessibility and UI testing;
- physical widget launcher, lock-screen and privacy testing;
- physical performance, battery-management and reliability testing.

Not authorized: physical audio, headphone and vibration testing;
production signing; the signed upgrade rehearsal; a physical signed
in-place upgrade; a version bump; destructive testing on personal data;
publication; Phase 13I. Automated audio regression tests and safe
synthetic emulator audio checks stay within the automated scope.

The owner's merge of PR #42 is recorded. The individual Gate 13G
decisions (the copy of [PHASE_13G.md § 6](PHASE_13G.md#6-copy-for-owner-approval),
the interpretations I1–I8 and G13G-1) were not separately stated by the
owner and are **not** recorded as approved; no independent visual
inspection by the owner is claimed.

### 1.2 Preflight (23 December 2026, before any 13H change)

| Check | Result |
|---|---|
| Remote fetched | `origin/main` = `732c8fd94d76b81f1e33fc3e5c27879558e1611e`; no commit after it |
| PR #42 | MERGED 23 Dec 2026 14:34:59 UTC, squash `732c8fd`, head `84fc7206d62f836d8c9dcde6b6ed490f77fcfd29` |
| Merge commit shape | one parent, `dee43a2` (the Phase 13F merge); `84fc720` descends from `dee43a2` |
| Tree identity | `732c8fd^{tree}` = `84fc720^{tree}` = `36a2b2ae5eb30279b286ac9f9c3af8246bd014ec` |
| Final PR-head CI [50205266559](https://github.com/arunachaleswaranms/NextRep/actions/runs/50205266559) | success on `84fc720`: "Format, analyze and test" success, "Android builds and permission audit" success |
| Post-merge CI [51357584092](https://github.com/arunachaleswaranms/NextRep/actions/runs/51357584092) | push on `732c8fd`; still running at the first check, so the worktree was created only after it completed: "Format, analyze and test" success (14:35:19–14:55:18 UTC), "Android builds and permission audit" success (14:55:25–15:04:22 UTC) |
| Signing checkout | `~/labs/NextRep` clean, untouched; all 13H work in `~/labs/NextRep-13H` (no `android/key.properties`) |
| Baseline facts | version `1.3.0+4`; package `com.nextrep.nextrep`; schema v8; backup writer 5, readers 1–5; latest published release v1.3.0 |
| Baseline counts (from the 13G record, re-counted on this host in § 20) | Flutter 3,593; dedicated Phase 13G suites 149; JVM 300 |
