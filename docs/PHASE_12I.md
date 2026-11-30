# Phase 12I: NextRep v1.3.0 release qualification

## A. Objective and boundary

Qualify **NextRep v1.3.0** (the v1.3 roadmap, Phases 12E1–12H, PRs
#24–#31) for release: the exact release source, a candidate signed with
the permanent key, a real signed v1.2.0 → v1.3.0 in-place upgrade (schema
v6 → v7), data preservation, backup compatibility, Focus Guard, sounds,
accessibility and the release documents.

Release qualification only: **no feature, permission, dependency,
schema, backup-format or signing change**. App code changed only for the
version (`1.3.0+4`).

| Gate | What | Status |
|---|---|---|
| I (emulator and desktop) | Source, automated suite, signed candidate, reproducibility, signed upgrade rehearsal, backups, Focus Guard, functional regression | **done here** (§§ C–P) |
| I (physical) | Owner-authorized signed in-place upgrade on the owner's OnePlus; U-1, U-2, U-4, U-8 | **Executed 29–30 Nov 2026** (owner-authorized; [§ V](#v-physical-oneplus-qualification-gate-i-execution)): upgrade, migration, preservation, sounds heard by the owner, display, Focus Guard, update check and reboot PASS; **U-1 and U-2 (TalkBack) NOT RUN, owner-elected deferral**; wired headphones and the Perfect Day sound NOT RUN. **APPROVED WITH DOCUMENTED DEFERRALS by the owner on 30 Nov 2026** ([§ W](#w-gate-i--owner-final-decision-30-november-2026)); TalkBack U-1 / U-2 waived for v1.3.0, not passed |
| Review and merge | Independent review of the Phase 12I PR; owner merge | not started |
| P | Rebuild of merged `main`, byte identity, tag, draft, publication | **not authorized; not started** ([§ T](#t-publication-boundary-gate-p)) |

Results use **PASS**, **FIXED AND RETESTED**, **DEFERRED WITH REASON**,
**NOT RUN**, **NOT REPRODUCIBLE** and **BLOCKER**; the owner's Gate I
decisions add **WAIVED** and **OWNER-ACCEPTED LIMITATION** ([§ W](#w-gate-i--owner-final-decision-30-november-2026)),
which never turn an item into a PASS. Every PASS below was measured in this phase,
on this phase's source or candidate; nothing is carried over from an
earlier phase's evidence.

## B. Verified baseline

Checked before any change, on 25 November 2026:

| | |
|---|---|
| PR #31 (Phase 12H) | **merged** 25 Nov 2026 02:47 UTC; final head `67602902055001193d8b4547739665aaa2b05182`; squash commit `138fc6faffdf08e14ea97ea0cb222510a9108eb8` = `origin/main` |
| Post-merge CI | run [45535474488](https://github.com/arunachaleswaranms/NextRep/actions/runs/45535474488) on `138fc6f` (push to `main`): success; "Format, analyze and test" success, "Android builds and permission audit" success |
| Open PRs | none |
| Gate H | H-1 … H-6 approved, including C-1 and C-2 ([PHASE_12H.md § 14](PHASE_12H.md#14-copy-and-tone-decisions)) |
| Releases | v1.2.0 Latest (published 18 Oct 2026), v1.1.0, v1.0.0; **no `v1.3.0` tag or GitHub Release** (`git ls-remote --tags`, `gh release list`) |
| Source | `pubspec.yaml` `1.2.0+3`; package `com.nextrep.nextrep`; schema v7; backup write 4, read 1–4; 32 achievements; the seven approved permissions |
| Worktrees | all 15 clean, nothing unpushed. The signing checkout `~/labs/NextRep` was on `phase/11b-smart-hydration` at `15392ce`, clean and in sync, with `android/key.properties` (mode 600, git-ignored) |

Work happened in a new worktree `~/labs/NextRep-12I` on
`phase/12i-v1.3-release-qualification` from `138fc6f`. It has no
`key.properties`.

## C. Qualification matrix

| # | Requirement | Method | Evidence | Result | Remaining risk | Owner authorization |
|---|---|---|---|---|---|---|
| 1 | Version `1.3.0+4`; package, signer, schema, format, permissions unchanged | source diff, new release test, `aapt2` | § D, § F | PASS | — | — |
| 2 | Full automated suite green | format, analyze, `flutter test`, JVM | § E | PASS (2,460 / 87) | — | — |
| 3 | iOS builds and smoke | simulator build, release no-codesign, integration tests on iPhone 17 simulator | § E3 | PASS for the builds and the 1.3-relevant smokes; 4 historical smokes **DEFERRED** (pre-existing, identical on `138fc6f`) | stale historical integration tests | — |
| 4 | Candidate signed by the permanent key | release script in the trusted checkout; independent `apksigner` | § F | PASS | — | given (signing checkout detach, 25 Nov) |
| 5 | Same 7 permissions and merged components as v1.2.0 | `aapt2` diff against the published v1.2.0 APK | § F | PASS | — | — |
| 6 | Byte-reproducible | two clean signed builds, `cmp` | § G | PASS | holds for this fixed environment only | — |
| 7 | Real signed v1.2.0 → v1.3.0 upgrade, v6 → v7, every row kept | published v1.2.0 + synthetic data on a disposable AVD, `adb install -r`, `adb root` DB diff | § H | PASS (1,187 rows identical) | — | — |
| 8 | Backup compatibility (format 3 in, format 4 out, v1.2.0 refuses 4) | genuine v1.2.0 export; restore on the upgraded app; v1.2.0 on a second AVD | § I | PASS | — | — |
| 9 | Focus Guard after the upgrade (native gate 7, natural run) | Usage Access, chosen apps, natural JobScheduler run | § J | PASS | — | — |
| 10 | Functional regression of the minified signed candidate | real UI on two disposable AVDs, DB checks | § K | PASS (items not run listed) | see § K "not run" | — |
| 11 | D-1, D-2, C-1, C-2 on the signed candidate | real UI, pixel contrast, DB | § L | PASS | — | — |
| 12 | Sounds: silent, DND, ringer, off, preview, no focus | `dumpsys audio` playback events; on the phone, the owner listening | § M, § V5 | PASS (emulator); PASS on the phone, heard by the owner (wired headphones and Perfect Day sound NOT RUN) | U-1 deferred by the owner | given (Gate I, 29–30 Nov) |
| 13 | Manual update check with an installed candidate | per-UID netstats, live GitHub | § K | PASS | — | — |
| 14 | Physical OnePlus signed upgrade, TalkBack, headphones, OxygenOS, timings | owner-authorized `adb install -r` over wireless debugging; private UI baseline and backups; owner listening | § V | PASS for the items run (§ V13); **U-1, U-2 NOT RUN: waived by the owner for v1.3.0** (§ W) | U-1, U-2 waived for v1.3.0 (not run); Focus Guard's background nudge on OxygenOS not observed (owner-accepted limitation) | given 29–30 Nov 2026; **Gate I approved with documented deferrals, 30 Nov 2026** ([§ W](#w-gate-i--owner-final-decision-30-november-2026)) |
| 15 | Release documents | review | § Q | PASS | — | — |
| 16 | Secrets and artifacts kept out of Git | diff and tracked-file audit | § S | PASS | — | — |
| 17 | No publication | — | § T | held | — | **Gate P** |

## D. Version bump

| | Before | After |
|---|---|---|
| `pubspec.yaml` | `version: 1.2.0+3` | `version: 1.3.0+4` |
| `lib/app/app_info.dart` | `appVersion = '1.2.0'` | `appVersion = '1.3.0'` |
| Android versionName / versionCode | 1.2.0 / 3 | **1.3.0 / 4** (`flutter.versionName` / `flutter.versionCode`; the built APK checked by `aapt2`, § F) |
| iOS `CFBundleShortVersionString` / `CFBundleVersion` | 1.2.0 / 3 | **1.3.0 / 4** (built `Runner.app` read with `PlistBuddy`) |

Not changed: package id, `namespace`, signing, `AndroidManifest.xml`,
`pubspec.lock`, schema v7, format 4, achievements, any feature.

Every reference to the old version was reviewed:

- **This build → 1.3.0.** `integration_test/phase11d_about_smoke_test.dart`
  and `phase11e_ios_smoke_test.dart` read the installed app on the
  simulator and now expect "Version 1.3.0", "Build 4";
  `phase11d_about_flow_test` "this build" (from `pubspecVersion()`)
  likewise; the About screen's doc comment example.
- **The published v1.2.0 → kept, retargeted.**
  `test/app/phase11f_release_test.dart` described "this build" as 1.2.0.
  Its checks that pinned **this source** to 1.2.0 (pubspec 1.2.0+3,
  `appVersion` 1.2.0, a fresh export recording 1.2.0) moved, with the same
  strictness and the new values, to the new
  `test/app/phase12i_release_test.dart`. What stays in the 11F file is the
  published v1.2.0 install (a fake installed 1.2.0 (3)): its update-check
  answers against GitHub, its About screen and its version comparisons,
  which v1.2.0 users still run, plus one check that this source is past
  v1.2.0. Net −2 tests there, +17 in the new file. Nothing was weakened:
  every removed assertion has a 1.3.0 counterpart.
- **History → kept.** Backup fixtures, migration fixtures, the fake
  installed v1.1.0 of the 11D / 11E suites, release notes and phase
  records.

### Release-identity tests (`test/app/phase12i_release_test.dart`, 17)

| Item | Test |
|---|---|
| Version | `pubspec.yaml` is `1.3.0+4`; `appVersion` is `1.3.0` and parses to 1.3.0 |
| Android | versionName / versionCode from `pubspec.yaml`; `applicationId` and `namespace` `com.nextrep.nextrep`; no `applicationIdSuffix` or `versionNameSuffix` |
| Invariants | schema 7; backup write 4, read {1, 2, 3, 4}; 32 achievements; the source manifest requests exactly `INTERNET`, `RECEIVE_BOOT_COMPLETED`, `PACKAGE_USAGE_STATS` and removes `FOREGROUND_SERVICE`, `ACCESS_NETWORK_STATE` (the merged seven are checked on the APK) |
| Ordering | v1.2.0 < v1.3.0 by version and tag; v1.3.1, v1.10.0 newer; v1.2.9 older |
| Installed | the v1.3.0 APK reports 1.3.0 (4) through `PlatformInstalledAppSource` |
| Before publication | latest v1.2.0 → `NewerBuildInstalled` (never available or up to date); a v1.2.0 draft or prerelease → invalid |
| After publication | latest v1.3.0 → `UpToDate` |
| Synthetic future | v1.3.1, v1.4.0, v1.10.0 with both assets → available, official page; v1.4.0 missing either asset, an asset still uploading, or v1.3.0's files → not ready; drafts, prereleases, `-rc1`, no `v`, string `"false"`, a foreign page → invalid |
| About | "Version 1.3.0" / "Build 4"; no request in 5 minutes; one request per tap; "This build is newer than the latest published release." / "Installed: v1.3.0 · Latest published: v1.2.0"; after publication "Latest published: v1.3.0"; v1.4.0 "available" |
| Backups | a fresh export records `appVersion` 1.3.0, format 4, product NextRep, validates; restored on a fresh install and re-exported, its `data` is identical |

CI: the "Release qualification tests" step now also runs
`phase12i_release_test.dart` and `phase11f_release_test.dart` (both were
already in "All tests"). Nothing else in CI changed.

## E. Automated qualification

On the candidate source `9ce26ee` in `~/labs/NextRep-12I`. Environment:
Flutter 3.47.5 (framework `6a19cca564`), Dart 3.13.4, OpenJDK 21.0.12.1
(Homebrew), Android build-tools 36.0.0, Xcode 27.0, macOS 27.2.

| Gate | Result |
|---|---|
| `dart format --output=none --set-exit-if-changed .` | **PASS**: 421 files, 0 changed |
| `flutter analyze` | **PASS**: no issues |
| `flutter test` (all) | **PASS: 2,460 / 2,460**, 0 failed, 0 skipped (2,445 at the 12H head + 17 new − 2 moved; § D) |
| `./gradlew :app:testDebugUnitTest --rerun-tasks` | **PASS: 87 / 87** (FocusGuardCheck 30, FocusGuardStore 18, UsageEventsCalculator 23, CompletionSounds 16) |
| `dart run tool/sounds/generate_completion_sounds.dart --check` | **PASS**: 6 files, 125,064 bytes, reproduce |
| `flutter build apk --debug` | **PASS** |
| `flutter build apk --release` (no key: debug-signed compile and audit artifact, never installed or distributed) | **PASS** (68.1 MB) |
| The release script's own gates in the signing checkout, twice | format clean, analyze clean, **2,460 / 2,460** each time |

### E2. Focused suites (from the same full run, per CI step)

| CI step | Tests |
|---|---|
| Migrations v1 → v7 | 79 / 79 |
| Backup formats (write 4; read 1–4) | 132 / 132 |
| Lifecycle foundation | 72 / 72 |
| Weekly Review | 169 / 169 |
| Calendar | 96 / 96 |
| Phase 12D (ordering, saved setup, Confirm & Start) | 160 / 160 |
| Phase 12E2 (Freeze and Resume) | 146 / 146 |
| Phase 12F (Restart and Delete) | 220 / 220 |
| Phase 12G (completion sounds, incl. G-R1 stale requests dropped) | 127 / 127 |
| Phase 12H (integration, reconciliation, migration chain, genuine legacy backups, layouts, midnight, restart on a resume day) | 125 / 125 |
| Focus Guard | 104 / 104 |
| Manual update check, network boundary, routes | 192 / 192 |
| Release qualification (identity 1.3.0+4, 11F, lifecycle, accessibility, dates) | 71 / 71 |
| Hydration Coach (3 files) | 69 / 69 |
| Layout sweeps (7 files) | 448 / 448 |

### E3. iOS

| Check | Result |
|---|---|
| `flutter build ios --simulator --debug` | **PASS** |
| `flutter build ios --release --no-codesign` | **PASS**; `Runner.app` 1.3.0 / 4 |
| `integration_test/phase11d_about_smoke_test.dart` (iPhone 17 simulator) | **PASS**: "Version 1.3.0, Build 4, no update check offered" |
| `integration_test/phase11e_ios_smoke_test.dart` | **PASS** (Arc, habits, Hydration Coach UI, no Focus Guard, About 1.3.0 (4), backup screen, 0 HTTP clients) |
| `day_one_smoke_test`, `phase2_smoke_test`, `phase7_release_smoke_test` | **PASS** |
| `phase3_smoke_test`, `phase4_smoke_test`, `phase5_smoke_test`, `phase6_smoke_test` | **DEFERRED WITH REASON: pre-existing.** They fail on stale expectations from before v1.1 ("0/15" and "Achievements: 6 / 15" from when there were 15 achievements, a Phase 5 tap target at line 171, "Last night · 23:10"). Re-run on the untouched baseline `138fc6f` (version 1.2.0+3): **the same four fail at the same lines**. CI never runs `integration_test/`, and the 12I version change doesn't touch them. Recommend refreshing them in a later phase; not a release blocker |
| `phase12h_performance_test` (`flutter drive --profile`) | NOT RUN (informational timings; U-8 belongs on the phone) |

## F. Signed candidate (permanent key)

### F1. Signing environment

With the owner's explicit permission (25 November 2026), the trusted
signing checkout `~/labs/NextRep` was detached at the candidate commit
`9ce26ee70472694988f7fb0aeefbd7766e6128bc` (reachable through the shared
object store; nothing pushed for it):

- before: branch `phase/11b-smart-hydration` at `15392ce`, clean, in sync;
  `android/key.properties` mode 600, git-ignored
  (`android/.gitignore:12`), keys `keyAlias`, `keyPassword`, `storeFile`,
  `storePassword` (names only; **no value was read, printed or copied**);
- its staged v1.2.0 files in `build/release-candidate/` were first copied
  to a private folder outside every repository
  (`~/nextrep-release-candidates/`, mode 700) and verified (`shasum -c`
  OK), because `flutter clean` deletes `build/`;
- `JAVA_HOME` = OpenJDK 21 (the recorded release environment);
  `flutter clean` then `tool/release/prepare_android_release.sh`, twice;
- after: back on `phase/11b-smart-hydration` at `15392ce`, clean,
  `key.properties` untouched (mtime 8 Oct); the v1.2.0 staged files put
  back beside the new candidate. Generated, git-ignored build files there
  now reflect the 1.3.0 build and are regenerated by the next Flutter
  command.

The release script was read before use: it requires a clean tree and
`key.properties`, runs the gates, builds, and verifies signer, package,
version, the exact permission set, forbidden permissions and binds,
foreground services, WebView, the Focus Guard provider (present, not
exported) and the R8 constructors, then stages the APK and its checksum.
It never reads the password, creates keys, tags, pushes or uploads.

### F2. Independent verification of the staged APK

`apksigner verify --verbose --print-certs`, `aapt2 dump badging /
permissions / xmltree`, `apkanalyzer dex packages`, `unzip -v`, compared
with the **published** v1.2.0 APK:

| Check | Result |
|---|---|
| Signature | **verifies**; APK Signature Scheme v2 only (v1, v3, v3.1, v4 not used; minSdk 24) |
| Signers | exactly **1**: `CN=Arunachaleswaran M S, OU=NextRep` (not `CN=Android Debug`), RSA 4096 |
| Certificate SHA-256 | **`65b70cd096d1bbf2c0f50ee02f4b55974625cc4cdbead739225f0675afc8f0ba`** = the permanent certificate (and v1.2.0's) |
| Identity | `package: name='com.nextrep.nextrep' versionCode='4' versionName='1.3.0'`; minSdk **24**, targetSdk **36**, compileSdk 36 (the existing configuration); label NextRep; native code arm64-v8a, armeabi-v7a, x86_64; not debuggable |
| Permissions | `aapt2 dump permissions` **identical to v1.2.0's**: `INTERNET`, `RECEIVE_BOOT_COMPLETED`, `PACKAGE_USAGE_STATS`, `WAKE_LOCK`, `VIBRATE`, `POST_NOTIFICATIONS`, `com.nextrep.nextrep.DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION` (7) |
| Forbidden | none of the release script's forbidden permissions; no Accessibility, VPN or notification-listener service; no `SystemForegroundService` / `foregroundServiceType`; no `WebViewActivity`; no `usesCleartextTraffic` or `networkSecurityConfig` attribute; no `ACCESS_NETWORK_STATE` |
| Components | **19, identical to v1.2.0** (name, exported, permission, process, enabled): `MainActivity` exported (launcher); `SystemJobService` exported, `BIND_JOB_SERVICE`; `DiagnosticsReceiver` and `ProfileInstallReceiver` exported, `DUMP`; **`FocusGuardCheckProvider` not exported, process `:focus_guard`**; every other provider, service and receiver not exported |
| R8 | kept: `androidx.work.impl.WorkDatabase_Impl <init>()`, `FocusGuardWorker <init>(Context, WorkerParameters)`, `FocusGuardCheckProvider <init>()` |
| Sounds | six WAVs under `assets/flutter_assets/assets/sounds/`, all **Stored** (uncompressed): 11,244, 28,844, 14,444, 28,844, 12,844, 28,844 bytes |

**PASS.**

## G. Reproducibility

| | |
|---|---|
| Source | `9ce26ee70472694988f7fb0aeefbd7766e6128bc` |
| Toolchain | Flutter 3.47.5 / Dart 3.13.4, OpenJDK 21.0.12.1, Android build-tools 36.0.0 (`apksigner`, `aapt2`), macOS 27.2 |
| Configuration | `flutter build apk --release` through the release script; R8 on; no `--obfuscate`; signed by the permanent key |
| Signer | `65b70cd0…f0ba` |
| Build 1 | `flutter clean` + script (gates 2,460 / 2,460): **68,142,073 bytes**, SHA-256 **`a706759703f8894c2ef33772bb7d48a04e23fb0685b0e0639ffce8997754ec7f`**; copied to `~/nextrep-release-candidates/v1.3.0-build1/` before the next clean |
| Build 2 | `flutter clean` + script (gates 2,460 / 2,460): 68,142,073 bytes, SHA-256 `a706759703f8894c2ef33772bb7d48a04e23fb0685b0e0639ffce8997754ec7f` |
| `cmp` | **byte-identical**; the two `.sha256` files are identical too |

**PASS** for this fixed local environment (same commit, key and
toolchain). It isn't a claim of universal reproducibility. The candidate
stays private and git-ignored (outside the repository and in the signing
checkout's `build/release-candidate/`); it was not uploaded or shared.

## H. Signed v1.2.0 → v1.3.0 upgrade rehearsal (disposable emulator)

### H1. Device and safety

| | |
|---|---|
| AVD | **`NextRep12I_API36`**, created for this phase (`system-images;android-36;google_apis;arm64-v8a` r7, `pixel_7`), `emulator-5560`, Android 16 (API 36), Asia/Kolkata; emulator 37.1.11. Deleted at the end of the phase |
| Second AVD | `NextRep12I_v120_API36` (`emulator-5562`), for v1.2.0's refusal of format 4 and the fresh install (§§ I, K). Deleted at the end |
| Other devices | none attached. The other project's AVD was not started. The owner's phone was not connected or touched |
| Data | synthetic only (invented habits and reflections) |
| Commands | every `adb` call named the serial explicitly. `adb root` only on these AVDs, to read the database (release builds aren't debuggable) |

### H2. Before the upgrade (official v1.2.0, its own app and services)

1. **Published v1.2.0:** `gh release download v1.2.0`; `shasum -a 256 -c`
   OK; 66,360,265 bytes, `e3847628…de3e2`, byte-identical to the staged
   copy in the signing checkout; `apksigner` one signer `65b70cd0…f0ba`;
   `aapt2` `com.nextrep.nextrep` 1.2.0 (3).
2. Installed on `emulator-5560`: `firstInstallTime` **2026-11-25
   09:18:29**, `signatures:[487b1b9c]`, no past signatures.
3. **Seed:** `tool/screenshots/generate_screenshot_backup.dart` run from a
   detached worktree at **tag `v1.2.0`** (`8ab0c43`) with
   `SCREENSHOT_DATE=2026-11-25`. It builds the data through v1.2.0's own
   services and exports a format-3 file: a completed Seasonal Arc 2025
   (late join on 15 Oct, a custom habit "Stretch", Sleep Before on,
   Perfect, partial, missed and Minimum Days, achievements, reflections)
   and an active Rolling Arc on Day 20. Restored through v1.2.0's
   onboarding **Restore from a backup**.
4. In v1.2.0's UI: Water goal 8 → 10 glasses, minimum 3 → 4, **from
   tomorrow** (revision); English Practice switched **on from tomorrow**
   (revision; Meditation stays off); No Junk Food completed (+15 XP, 1,935
   → 1,950); **daily reminder on** at 08:00 (notification permission
   allowed), evening reflection off; **Hydration Coach on, Supportive**,
   08:00–20:00; **Focus Guard**: Usage Access granted on the system page,
   Clock and Calendar chosen, a **7-minute** budget, switched on (one
   WorkManager job, enqueued 09:25:33).
5. **Pre-upgrade backup** in v1.2.0 (Data & Backup → Export → Downloads):
   format **3**, appVersion 1.2.0, 194,875 bytes, SHA-256 `ec2df17c…67b7`
   (identical on the device and the Mac; the Mac copy kept read-only,
   outside the repository). Checked with v1.3.0's own `BackupCodec` and
   `BackupValidator` (counts only): decode and validate OK.

   | Arc | habits | revisions | progress | day modes | XP rows (XP) | unlocks | reflections |
   |---|---|---|---|---|---|---|---|
   | Seasonal 2025, completed | 8 | 0 | 398 | 7 | 448 (7,575) | 26 | 36 |
   | Rolling from 6 Nov 2026, active | 8 | 2 | 104 | 2 | 116 (1,950) | 15 | 11 |

   Reminder times 08:00 / 21:00, window 08:00–20:00, Supportive; Focus
   Guard budget 7, 2 apps.
6. **v6 database** (`adb root`, `pull`): `user_version` **6**,
   `journal_mode` delete, `integrity_check` ok, `foreign_key_check` empty;
   11 tables, **1,187 rows**: `winter_arc_sessions` 2, `habits` 16,
   `habit_revisions` 2, `daily_habit_progress_entries` 502, `day_modes` 9,
   `xp_transactions` 564, `achievement_unlocks` 41, `daily_reflections` 47,
   `reminder_preferences` 1, `focus_guard_preferences` 1,
   `focus_guard_selected_apps` 2. One Focus Guard job; notification
   permission granted; `GET_USAGE_STATS: allow`.

### H3. The upgrade

Candidate re-verified (`shasum -c` OK), then
`adb -s emulator-5560 install -r NextRep-v1.3.0-android.apk` (no `-d`,
no uninstall, no `pm clear`) → **Success** (09:28:14).

| After the install | |
|---|---|
| Package / version | `com.nextrep.nextrep` **1.3.0 (4)** |
| `firstInstallTime` | 2026-11-25 09:18:29 (**unchanged**) |
| `lastUpdateTime` | 2026-11-25 09:28:14 |
| Signer | same (`signatures:[487b1b9c]`, no past signatures) |
| Installed `base.apk` | SHA-256 `a7067597…54ec7f` = the candidate |
| Before first launch | database still `user_version` 6 (the native worker leaves it alone; addendum C6) |
| Permissions | notification permission and Usage Access kept |

First launch: `WARM` 842 ms (Android had started the process for
`MY_PACKAGE_REPLACED`); no crash, no `E/flutter`.

### H4. Real v6 → v7 migration, row by row

The v7 file after the first launch, compared with the v6 snapshot by a
script that selects every v6 column of every v6 table, ordered by all
columns:

| | |
|---|---|
| `user_version` | 6 → **7** |
| Integrity / foreign keys | `ok` / none |
| v6 tables | **all 11 identical, 1,187 rows, every value** |
| DDL changes | only `winter_arc_sessions` gains `"closed_on" TEXT NULL` |
| New objects | `arc_freezes` (empty), `feedback_preferences` (empty), `one_open_freeze` index; their SQL matches [PHASE_12E1.md](PHASE_12E1.md#schema-v7-one-additive-step) |
| `closed_on` | NULL on both Arcs |
| `sqlite_sequence` | unchanged (`winter_arc_sessions` 2, `xp_transactions` 564) |
| Removed objects | none |

No legitimate difference was needed to explain: nothing was rewritten,
re-dated, duplicated or awarded by the upgrade.

### H5. The app after the upgrade

- Today identical to before: Day 20 of 92, 1,950 XP, Level 8 (200 / 250),
  Perfect streak 1 · best 4 · 14 total, 4 of 6 done, 15 of 32
  achievements; plus the new Sound & Feedback button.
- **Sound & Feedback:** on, Ice Crystal (the approved defaults with no
  row); opening the screen wrote no row.
- **Reminders (upgrade ≠ restore):** still on. 43 pending alarms, counted
  by `origWhen`: the daily reminder at 08:00 for 26 Nov – 8 Dec (13) and
  Hydration Coach Supportive, 5 a day within 08:00–20:00, for 26 Nov – 1
  Dec (30); none on 25 Nov, where Water was already met. (A plain line
  count of the receiver's tag also counts alarm-statistics lines, so it
  isn't comparable before and after.) One Focus Guard job, the one v1.2.0
  had enqueued.
- About: **Version 1.3.0 · Build 4**.

**Signed update continuity and data preservation: PASS.**

## I. Backup compatibility after the signed upgrade

Kept separate from § H: the upgrade preserved the data without any
restore.

| # | Check | Result |
|---|---|---|
| 1 | v1.3.0 inspects the genuine v1.2.0 format-3 file | **PASS**: the app's preview (2 Arcs, 1 completed, active 6 Nov 2026 – 5 Feb 2027, 47 reflections, 41 achievements); the codec on the Mac (§ H2) |
| 2 | Restores it on the upgraded device (by then a different state: a restarted, deleted and re-paused history, § K) | **PASS**: two confirmations ("Replace current data? This device has 2 Arcs and 36 reflections…", **Replace Data**) |
| 3 | Restored Arc data equals the source | **PASS**: normalised comparison with the v6 snapshot (Arcs keyed by kind and start date, since a restore assigns new ids; XP row ids ignored): `winter_arc_sessions`, `habits`, `habit_revisions`, progress (502), day modes (9), XP (564), unlocks (41), reflections (47) **identical**; `arc_freezes` empty, `closed_on` null |
| 4 | Reminders, Hydration Coach and Focus Guard off | **PASS**: daily reminder and Hydration Coach off with 08:00 / 21:00, 08:00–20:00 and Supportive kept; Focus Guard off with its 7-minute budget and both apps (same order) kept; 0 jobs, 0 alarms, 0 notifications |
| 5 | No XP, achievement or sound | **PASS**: XP and unlock rows equal the source although the device date was two days later; **0** playback starts during the restore (`dumpsys audio`) |
| — | Sound setting from an older format | **PASS**: format 3 has none, so this device's own setting (off, Summit Spark) was kept |
| 6 | A new v1.3.0 export is format 4 | **PASS**: right after the upgrade, format **4**, appVersion 1.3.0, 194,949 bytes, decode and validate OK. Against the pre-upgrade file, every Arc is identical apart from format 4's `freezes: []`; `reminders` and `focusGuard` identical; `feedback` null (no row yet) |
| 7 | v1.2.0 refuses a genuine format-4 file and changes nothing | **PASS** on `emulator-5562`: the **published** v1.2.0, the v1.2.0 synthetic seed restored, then the post-upgrade format-4 file picked in Restore Backup → "**Can't use this file.** That backup was made by a newer version of NextRep. Update the app to restore it. Nothing was changed." The v1.2.0 database file is **byte-identical** before and after (v6, 1,187 → same rows) |
| — | Formats 1 and 2 | automated: the genuine v1.0 / v1.1 files restore in `phase12h_backup_test`, `backup_v4_test` and the 11F file (§ E2, backup step 132 / 132). Not re-run on the device |

## J. Focus Guard after the upgrade

| Check | Result |
|---|---|
| Native store accepts schema 7 (real) | **PASS**: the post-upgrade natural run (below) opened the migrated v7 file in `:focus_guard` and claimed `last_nudged_on` |
| Old / unsupported schema fail closed | **PASS (JVM, not native on a device)**: `FocusGuardStoreTest` `theGateAcceptsExactlySchema7`, `aSchema6DatabaseIsLeftAlone`, `aNewerSchemaIsLeftAlone`, `schema7ReadsAndClaimsAsBefore` (87 / 87). The device-level v6 window (after install, before first launch) was not hit by a run in this rehearsal |
| Usage Access respected | **PASS**: `GET_USAGE_STATS: allow` kept across the update; the run measured the chosen apps |
| Apps and budget persist | **PASS**: rows identical (§ H4); the screen shows Clock, Calendar and 7 min |
| **Natural background run after the upgrade** | **PASS**: Clock in the foreground from 09:29:59. The job v1.2.0 had enqueued became eligible at 09:40:32; JobScheduler **started it on its own at 09:48:20** (`START #u0a213/0`, no `cmd jobscheduler run`), about 30 s after NextRep was brought to the foreground; `:focus_guard` process started; `WM-WorkerWrapper: Worker result SUCCESS … FocusGuardWorker`; `last_nudged_on` = 2026-11-25 in the v7 database |
| Notification | **PASS**: exactly one, channel and tag `focus_guard`, id 1: "You've reached today's 7-minute Focus Guard budget. Time to come back to your Arc?" |
| No launch, overlay or network | **PASS**: no activity started by the run; app UID bytes unchanged by it (§ K, update check) |
| Reminders and Hydration still work | **PASS** (§ H5, § K) |
| Boot, force-stop, relaunch | **PASS** (§ K): reboot without opening the app → 1 job and 43 alarms back (`BOOT_COMPLETED`); force-stop → 0 / 0, reopen → 1 / 46; database unchanged throughout |

Distinction kept: the schema gate's refusal paths are JVM results; the
schema-7 acceptance is a real native background run.

## K. Signed candidate functional regression

Minified, signed candidate on `emulator-5560` (upgraded data) and
`emulator-5562` (fresh install). Real taps through uiautomator; persisted
state read with `sqlite3`.

| Area | Result |
|---|---|
| Initial launch (fresh install) | **PASS**: 5562, v1.2.0 uninstalled there first (that disposable AVD only; its v1.2.0 role was done), candidate installed, `COLD` 1,092 ms, onboarding |
| Cold launch | **PASS**: `COLD` 696 ms and 721 ms after a kill / force-stop; data unchanged |
| About | **PASS**: Version 1.3.0 · Build 4 |
| Setup, ordering, saved setup, Confirm & Start | **PASS**: Move up (Learning 3 → 2) and a drag by the handle (Water → 1) each saved at once (`habits.sort_order`); Save for Later → "Your Arc Setup Is Saved · Rolling 92-Day · 7 habits · 4 on"; a cold relaunch reopens the hub; Review Setup lists the order, the minimums, the 3 habits off and reminders; Confirm & Start shows "Day 1: Today, Wednesday 25 November 2026" / "Day 92: Wednesday 24 February 2027"; after confirming, Day 1 and Today in the chosen order |
| Today habit completion | **PASS**: Stretch 0 → 5 → 10 min (+15 XP once), bedtime 23:30 (+15) |
| Perfect Day | **PASS**: "PERFECT DAY", 6 of 6, +30 bonus, 1,950 → 2,010 XP, Level 9 |
| Minimum Day | **PASS**: on the restarted Arc; minimum goals (Water 4, from the carried revision); `day_modes` row |
| Weekly Arc Review | **PASS**: Week 3 (Days 15–21): 25 of 30, 83 %; consistency 80 %; 465 XP; 3 Perfect, 1 Minimum; today kept apart |
| Arc Consistency Calendar | **PASS**: 13 week blocks; Week 3 "4 of 5 days full, this week. Opens the week review" |
| Journey, Journal, Insights | **PASS**: Journey summary; Journal today and past; Insights 9,585 XP = 7,575 + 2,010. **Read-only**: database content hash unchanged after visiting all of them |
| Freeze scheduling | **PASS**: Today ⋮ Pause Arc → sheet → `arc_freezes (2, 2026-11-26, open)`; banner; future reminders removed (0 alarms); **Cancel pause** → row deleted, 43 alarms back; paused again |
| Frozen state | **PASS**: emulator date set to 26 Nov → "Arc paused · Paused since today, Thursday 26 November 2026 · You stopped after Day 20 of 92" with Resume Arc and Restart |
| Resume | **PASS**: 27 Nov → "Today, Friday 27 November 2026, becomes Day 21 of 92. Your new last day is Saturday 6 February 2027. You paused for 1 day." → Day 21; pause `[26 Nov, 27 Nov)`; `end_date` 5 Feb → 6 Feb 2027; 47 alarms; the revisions dated the paused 26 Nov took effect after the pause (7 on, Water 10) |
| Restart | **PASS**: § L (D-2, C-2): old Arc `ended`, `closed_on` 27 Nov, pause kept; new Arc 27 Nov – 26 Feb 2027, 8 habits, 0 XP |
| Ended Arc History | **PASS**: "Rolling Winter Arc, 6 Nov – 27 Nov 2026, ended early · day 21 of 92. Paused 1 day. Level 9, 2010 XP…"; summary "WINTER ARC ENDED EARLY · Ended early · Day 21 of 92 · Paused 1 day" |
| Optional typed DELETE | **PASS**: offered after the restart (Keep it chosen), then from the ended Arc's summary (Arc options → Delete Arc) → typed DELETE → only that Arc and its rows removed (pause, habits, XP, reflections); the completed Arc and the new Arc untouched; integrity ok |
| Sound & Feedback | **PASS**: preview Summit Spark (1 playback); selection and switch stored (`feedback_preferences`); § M |
| Reminders | **PASS** (scheduling): on, 08:00, alarms planned; restored off by a restore; on again → 43. Delivery of a reminder: NOT RUN in 12I |
| Hydration Coach | **PASS** (scheduling): on, Supportive, 5 a day within the window, none once Water was met, none on paused dates |
| Focus Guard | **PASS**: § J |
| Data & Backup | **PASS**: § I |
| Manual update check | **PASS**: app UID 10213 (`dumpsys netstats --poll`, UID stats): 0 / 0 bytes after the upgrade, migration, Today and 25 s on About; **one tap → 10,418 rx / 1,295 tx**, unchanged 30 s later and through every later step on that boot; answer from the live GitHub API: "**This build is newer than the latest published release.** Installed: v1.3.0 · Latest published: v1.2.0". No download, no installer. The fresh install on 5562: 0 / 0 |
| Background / foreground | **PASS**: HOME and return, state kept |
| Process death and relaunch | **PASS**: `am kill` and `force-stop` → cold relaunch, same Today, database content hash identical, no `FATAL` / `E/flutter` |
| Reboot | **PASS**: § J |
| Large text and reduced motion | **PASS** (one screen): 2× font scale and all animator scales 0 on the fresh install → Today lays out without clipping, header buttons on their own row (screenshot checked); full sweeps are automated (§ E2) |

**Not run in 12I** (covered by automated suites or earlier phases, and
not a release blocker): real delivery and tap routing of a reminder or
Hydration nudge; Seasonal Arc start and late join on a device; share
cards; achievement celebrations; notification-permission denial;
TalkBack on the emulator (12H did explore-by-touch; a device pass is
U-2).

Note: the manual clock moves (26 and 27 Nov) made UsageStats carry the
previous day's Clock time into "today" on Focus Guard's card ("18 of 7
minutes"): an emulator clock-jump artifact, not a product defect.
Automatic time was restored afterwards.

## L. Phase 12H fixes on the signed candidate

| Fix | Check | Result |
|---|---|---|
| **D-1** readable destructive buttons | screenshot pixels inside the red button: **Replace Data** (restore, 5560) and **Cancel Setup** (dialog, 5562) → text (7, 11, 24) on (255, 92, 138) = **6.68 : 1**, dark text | **PASS** |
| **D-2** Restart on the resume day, nothing logged | resumed on 27 Nov, nothing logged; Habits → Restart with this setup → offered, "Your current Arc ends at Day 21 of 92." → RESTART → `status ended`, **`closed_on` 2026-11-27** (the resume date), pause row `[26 Nov, 27 Nov)` **kept**; history "Paused 1 day" | **PASS** |
| **C-1** hub button | the saved-setup hub shows **"Cancel Setup"** | **PASS** |
| **C-2** Restart's habit count | "A new Rolling 92-Day Arc starts today on Day 1 with your **8 habits (7 on)**, goals and order." (8 habits; 7 on at their latest configuration, English Practice having been switched on); the new Arc has 8 habits | **PASS** |

## M. Completion sounds and accessibility (emulator)

Evidence is Android's own playback record (`dumpsys audio`: NextRep's
`SoundPool` player, `USAGE_ASSISTANCE_SONIFICATION`, and
`event:started`). Nobody listened on the emulator; the owner listened
on the phone (§ V5).

| Check | Playback starts | Result |
|---|---|---|
| Habit completion (Stretch reaching 10 min), normal ringer | 1 (none for the 5-minute step or taps past the target) | PASS |
| The completion that makes Perfect Day | 1 (none for the level-up) | PASS |
| Preview (Summit Spark) | 1 | PASS |
| Sounds switched off, then a completion | 0 | PASS |
| Ringer **SILENT**, completion | 0 | PASS |
| **Do Not Disturb** (priority), the Perfect Day completion | 0 | PASS |
| Normal ringer again, re-completion | 1 | PASS |
| Restore | 0 | PASS |
| Audio focus requested by NextRep | none | PASS |
| XP after undo / redo | 567 rows, 567 distinct keys, 9,585 XP: no duplicate | PASS |

| Device item (owner's phone) | Status |
|---|---|
| Vibrate ringer, music playing (no ducking), headphones / Bluetooth, OxygenOS, the 1 s "never late" rule (U-4) | PASS on the phone, heard by the owner, except wired headphones and the Perfect Day sound (NOT RUN) and the 1 s rule (NOT REPRODUCIBLE): [§ V5](#v5-completion-sounds-on-the-phone-u-4) |
| TalkBack speech continuity with a sound (U-1); swipe order and double-tap (U-2); confirmations, ordering alternatives, Perfect Day announcement by a listener | **NOT RUN: owner-elected deferral** (§ V13) |
| Real-device timings (U-8) | cold launch 421 ms (first after the upgrade) and 476 ms (after the reboot); sound start 58–129 ms after the tap (§ V13) |

## N. Permission, dependency and network audit

- **Permissions:** exactly the seven of v1.2.0 (§ F2), from an unchanged
  `AndroidManifest.xml` (byte-identical to `main`).
- **Dependencies:** `pubspec.yaml` changes only in its `version:` line;
  `pubspec.lock` byte-identical to `main`; nothing under `android/`,
  `ios/` or `assets/` changed.
- **Network:** no new network code; the only request is the user-tapped
  update check (§ K); the network-boundary and completion-sound boundary
  suites pass.
- **No** analytics, telemetry, automatic download or installer.

## O. Source changes in this phase

| Commit | Content |
|---|---|
| `984d086` | chore: bump NextRep to v1.3.0 (`pubspec.yaml`, `app_info.dart`, an About doc comment) |
| `9ce26ee` | test: qualify v1.3.0 release version and compatibility (new `phase12i_release_test.dart`; 11F test retargeted at the published v1.2.0; two iOS smokes and the 11D flow test expect 1.3.0 (4); the CI release step runs both release-identity files). **Signed candidate source** |
| later | documentation only (Markdown isn't packaged) |

## P. Environment and artifacts kept outside Git

- Candidates: `~/nextrep-release-candidates/v1.3.0-build1/`, `…-build2/`
  (mode 700 folder, outside every repository) and the signing checkout's
  git-ignored `build/release-candidate/`. The published v1.2.0 APK and the
  staged v1.2.0 copy sit beside them for comparison.
- Synthetic backups and database snapshots: the session's scratch folder,
  outside the repository; none committed.
- The temporary `v1.2.0`-tag worktree used for the seed and the baseline
  iOS check is removed at the end; the two AVDs are deleted.

## Q. Release documents

- New: [releases/v1.3.0.md](releases/v1.3.0.md) (status: release
  candidate, not published), this file.
- Updated: [README.md](../README.md) (status, the v1.3.0 features as
  coming, updating and backup formats), [CHANGELOG.md](../CHANGELOG.md)
  ("1.3.0 — release candidate (not yet published)", with privacy and
  compatibility), [PRIVACY.md](../PRIVACY.md) (1.3.0 wording, the same
  permissions, deletion), [DIRECT_DISTRIBUTION.md](DIRECT_DISTRIBUTION.md)
  (v1.3.0 over v1.2.0, schema upgrade, no downgrade, format 4 refused by
  v1.2.0), [RELEASE_CHECKLIST.md](RELEASE_CHECKLIST.md) (a fresh v1.3.0
  record), [PROJECT_STATE.md](../PROJECT_STATE.md).
- Nothing claims that v1.3.0 is published.

## R. Gate I: physical-device authorization request

**Status: authorized and executed** on 29–30 November 2026; results in
[§ V](#v-physical-oneplus-qualification-gate-i-execution); **approved with documented deferrals** on 30
November 2026 ([§ W](#w-gate-i--owner-final-decision-30-november-2026)). The request below was first put to the owner on 25
November 2026, after the emulator qualification and with PR #32 open. The
owner's decision then: **"Not now: keep Gate I pending."** At that time nothing was
installed on, removed from or changed on any physical device; the phone
was not connected (`adb devices` and `adb mdns services` empty). The
request stands for a later decision; it authorizes nothing by itself.

| | |
|---|---|
| Candidate | `NextRep-v1.3.0-android.apk`, **68,142,073 bytes**, SHA-256 **`a706759703f8894c2ef33772bb7d48a04e23fb0685b0e0639ffce8997754ec7f`**, source `9ce26ee` |
| Signer | one signer, certificate SHA-256 `65b70cd096d1bbf2c0f50ee02f4b55974625cc4cdbead739225f0675afc8f0ba` (the installed v1.2.0's) |
| Target device | the owner's OnePlus **CPH2707** (Android 16, OxygenOS), to be confirmed on connection by `ro.product.manufacturer`, `ro.product.model`, `ro.serialno` and `ro.kernel.qemu` empty; serial and addresses not recorded |
| Expected installed | `com.nextrep.nextrep` **1.2.0 (3)**, its `base.apk` byte-identical to the published v1.2.0 asset (`e3847628…de3e2`), signer `65b70cd0…f0ba`, `firstInstallTime` recorded first |
| Expected migration | schema v6 → v7 on first launch: adds `arc_freezes`, `feedback_preferences` and `closed_on`; changes no existing row. Sounds start on (Ice Crystal); reminders, Hydration Coach and Focus Guard stay as set |
| Before anything else | an **Export Backup** in v1.2.0 (format 3) to `Download/`, checked with the app's codec (counts only), copied to the Mac's private backup folder read-only and re-hashed after every step |
| Preservation checks | private UI baseline of Today, Journey, Journal, Insights, History, Achievements, Reminders, Focus Guard; after the update: the same screens, a post-update format-4 export normalised against the pre-update file (Arcs identical, only format-4 additions), `firstInstallTime` unchanged, same signer, installed APK = candidate |
| Actions that modify the phone | (1) the backup export (a new file in `Download/`); (2) `adb -s <verified serial> install -r` of the candidate; (3) launching v1.3.0 (runs the migration); (4) temporary test actions if wanted: Sound & Feedback changes and previews, ringer / DND / vibrate changes, TalkBack on and off, font size, a test habit completion (adds XP for that day), screen timeout raised then restored. Each restored afterwards where possible |
| Never | uninstall, `pm clear`, restore, downgrade, permission revocation by shell, deleting an Arc, Restart or Pause on the owner's real Arc (unless the owner asks for it) |
| Rollback limits | **no downgrade**: Android refuses v1.2.0 over v1.3.0, and v1.2.0 can't read a v1.3.0 backup. The way back to v1.2.0 is uninstall (deleting the data) + install v1.2.0 + restore the **pre-update format-3 backup**: hence the off-device copy first. Test XP added on a real day stays in the history |
| Tests planned | the signed in-place update and preservation; smoke of every v1.3 feature (read-only where possible: Weekly Review, Calendar; ordering and saved setup only if the owner has no running Arc or wants it); sounds on normal ringer, silent, vibrate, DND, with music playing, with headphones or Bluetooth if available, habit and Perfect Day sounds, previews, sounds off, rapid repeats, the 1 s cutoff if reproducible (U-4); TalkBack swipe order, double-tap, confirmations, ordering alternatives, the Perfect Day announcement and **speech continuity during a sound, judged by the owner listening** (U-1, U-2); large text and reduced motion; optional profile timings (U-8); the manual update check (expected "newer than the latest published v1.2.0") |
| Stop conditions | device identity, installed version, installed APK hash or signer not as expected; the backup fails to export or verify; `install -r` fails or reports a signing conflict (**stop, never uninstall**); onboarding, a crash or missing data after the update; any difference in the preserved data; anything the owner asks to stop |
| Results | each item PASS, FAIL, UNRESOLVED or NOT RUN; a person must confirm audibility and speech continuity; no energy measurement substitutes for listening; no private data in logs, docs or the PR |

The owner authorized it on 29 November 2026 and the remaining tests on
29–30 November, except TalkBack, which they elected to defer (§ V).

## S. Secret, artifact and data audit

Before the PR, the branch diff and every tracked file were checked for
keystores (`*.jks`, `*.keystore`), `key.properties`, passwords, tokens,
APKs, `.sha256` artifacts, backups (`*.nextrep`), databases
(`*.sqlite`), device dumps, logcat captures and personal data.

**PASS:** no such file is tracked (the only `.nextrep` files are the three
existing synthetic test fixtures); the added lines mention `keyAlias`,
`keyPassword`, `storeFile` and `storePassword` only as names, with no
value; no email address, device serial, network address, token or
private path to a backup appears. The documents carry only public values
(the certificate fingerprint, the candidate's hash and size) and
synthetic examples. Candidates, backups and database snapshots stay
outside the repository (§ P).

## T. Publication boundary (Gate P)

Not done, and not authorized: no tag `v1.3.0`, no GitHub Release or
draft, no asset upload, no public link to the candidate, no change to
`releases/latest`. The only physical installation is the owner-authorized
Gate I upgrade of the owner's own phone (§ V).

The planned order after this PR:

1. Independent review of the Phase 12I PR.
2. Owner's Gate I decision: **done**, approved with documented deferrals
   on 30 Nov 2026 ([§ W](#w-gate-i--owner-final-decision-30-november-2026)). It authorizes neither the merge nor
   publication.
3. Owner merges.
4. Post-merge CI green.
5. Rebuild the merged `main` with the permanent key (`flutter clean` +
   release script) and compare with `a7067597…54ec7f`. Documentation-only
   commits after `9ce26ee` don't change the APK; a mismatch stops
   publication for investigation.
6. **Separate Gate P authorization.**
7. Only then: annotated tag, draft release with the APK and `.sha256`,
   downloaded and compared, published; unauthenticated public
   verification and `releases/latest`.

## U. Known limitations

- **TalkBack on the phone not run (U-1, U-2)**: **waived by the owner for
  v1.3.0** (§ W); not a pass. TalkBack was only exercised on the
  emulator in Phase 12H (explore-by-touch; swipe order and speech
  continuity couldn't be judged there).
- Not run on the phone: wired headphones and the Perfect Day sound
  (**owner-accepted as not run**), and ordering / saved setup / Pause /
  Restart / Delete on the owner's real Arc (emulator only). The 1 s sound
  cutoff was **not reproducible** there (owner-accepted; automated
  coverage retained).
- **OxygenOS delayed Focus Guard's background check** while NextRep was
  closed; it ran, and the nudge came, when the app was opened (§ V8). A
  timely nudge with NextRep closed was not demonstrated on the phone.
  **Owner-accepted limitation**, stated in the release notes.
- Four historical iOS integration smokes (phases 3–6) are stale and fail
  the same way on the baseline (§ E3); **owner-accepted as pre-existing**
  (no iOS release planned).
- From Phase 12H, unchanged: U-3 reorder drag animation under reduced
  motion (H-3); U-5 iOS sound and VoiceOver (no iOS release); U-6 G-R1
  residual (≤ ~300 ms, non-router transition); U-7 a clock set back on
  the scheduling day can't be detected offline.
- Focus Guard waits for the first launch after an update (the v6 file is
  left alone until migrated).
- Reproducibility is shown for one fixed environment.

No **BLOCKER** is open.

## V. Physical OnePlus qualification (Gate I execution)

**Authorized by the owner on 29 November 2026** after the Go/No-Go report
(V2): the in-place install of exactly
`a706759703f8894c2ef33772bb7d48a04e23fb0685b0e0639ffce8997754ec7f`, the
first launch and migration, the preservation check and a format-4 export.
On 29–30 November the owner separately approved the remaining tests
(temporary single-habit completions, audio modes changed by the owner,
display settings, a live Focus Guard test, the update check and one
reboot) and **elected to skip all TalkBack testing**. Nothing was
uninstalled, cleared, downgraded or restored; no Arc was paused,
restarted or deleted. Device serial, network addresses, habit names,
progress values, reflections, the owner's app list and other apps' data
are **not recorded here**; screenshots and dumps stayed in a private
scratch folder and were not committed.

### V1. Device, connection and installed app

| | |
|---|---|
| Device | OnePlus **CPH2707**, Android **16** (API 36), OxygenOS build `CPH2707_16.0.5.1301(EX01)`; `ro.build.type` user, release-keys; `ro.kernel.qemu` empty: a physical phone |
| Connection | the owner's existing wireless debugging; two transports (IP and mDNS) confirmed to be the same phone by a hash of `ro.serialno`; every command addressed the mDNS transport explicitly. It dropped once for a few seconds and came back; identity was re-checked before continuing |
| Installed before | `com.nextrep.nextrep` **1.2.0 (3)**, enabled; pulled `base.apk` SHA-256 `e3847628…de3e2` = **the published v1.2.0 asset**; one signer `65b70cd0…f0ba` (v2), `signatures:[487b1b9c]`, no past signatures; `firstInstallTime` 2026-10-08 22:02:50, `lastUpdateTime` 2026-10-17 20:39:26 |
| Permissions before | notifications granted (user set); Usage Access app-op `ignore` (left so by the Phase 11F restore); no NextRep job; no pending alarm |
| Data before (private baseline) | one active Rolling Arc, no past Arcs; full UI text of Today, Journey, Journal, Insights, History, Achievements, Reminders and Focus Guard captured privately. Reminders: daily and evening reflection on, Hydration Coach on; Focus Guard off, no apps, 1 h |
| Note | opening v1.2.0 for the baseline was the first launch in weeks: **v1.2.0 itself** awarded the day-14 achievement and re-planned its reminder horizon (0 → 59 alarms). Both happened before the backup and are part of the baseline. One stray tap landed on a habit's decrease button at 0 (no effect; no progress row in the backup) |

### V2. Pre-upgrade backup and the Go/No-Go checkpoint

| | |
|---|---|
| Export | v1.2.0's own Data & Backup → Export Backup → system picker → `Download/` (no existing file overwritten) |
| File | **format 3**, appVersion 1.2.0, 2,888 bytes, SHA-256 `ab144ef2…c8e4` |
| Off-device copy | the owner's private backup folder on the Mac, **read-only (mode 400)**, outside every repository; SHA-256 identical to the phone's; re-hashed after every later step: unchanged |
| Validation | v1.3.0's `BackupCodec.decode` and `BackupValidator.validate` (counts only): checksum OK, valid; counts equal the UI baseline. Negative control: an in-memory copy with one byte changed was rejected |
| Candidate | re-verified from `~/nextrep-release-candidates/v1.3.0-build1/` (byte-identical to build 2): 68,142,073 bytes, `a7067597…54ec7f`, one signer `65b70cd0…f0ba`, 1.3.0 (4), the same 7 permissions and 19 components as v1.2.0, Focus Guard provider not exported in `:focus_guard`, no foreground service; key outside the worktree and history |
| Checkpoint | the report above, the actions that modify the phone and the rollback limit (no downgrade; the way back is uninstall + v1.2.0 + this format-3 file) were put to the owner, who replied **"GO"** for this exact SHA-256 |

### V3. Signed in-place upgrade

`adb -s <verified transport> install -r NextRep-v1.3.0-android.apk` (no
`-d`, no uninstall, no `pm clear`) → **Success** (17:50:24–17:52:30,
streamed over wireless adb).

| After the install | |
|---|---|
| Package / version | `com.nextrep.nextrep` **1.3.0 (4)** |
| `firstInstallTime` | 2026-10-08 22:02:50 (**unchanged**) |
| `lastUpdateTime` | 2026-11-29 17:52:29 |
| Signer | unchanged (`signatures:[487b1b9c]`, no past signatures) |
| Installed `base.apk` | pulled again: SHA-256 `a7067597…54ec7f` = the candidate |
| Data directory | same CE and DE inodes (not recreated) |
| Permissions | notifications still granted; Usage Access unchanged |
| Side effects | OxygenOS showed its own "installed" screen with a storage clean-up offer; only **Close** was tapped. `MY_PACKAGE_REPLACED` started the notification receiver; the 59 alarms remained |

First launch: process start for the activity, **Displayed +421 ms**
(cold); no onboarding, no NextRep entry in the crash buffer, no
`E/flutter`. **PASS.**

### V4. Real v6 → v7 migration and data preservation

The phone isn't rooted and the release build isn't debuggable, so the
database file was **not** read (nothing was done to get around that). The
migration is shown by the app opening the existing data on 1.3.0 and by
the exports below.

- **Screens:** the same screens' text diffed against the private
  baseline: Today, Journal, Insights, History's Arc card, Reminders
  (times, all three switches, mode, window) and Focus Guard **identical**.
  Additions only: Today's Sound & Feedback and More options buttons,
  History's Sound & Feedback entry, Journey's Path / Calendar switch and
  Week review. Journey's past days read "No progress" instead of
  "Missed": the documented v1.3 wording ([releases/v1.3.0.md](releases/v1.3.0.md)); every past day, chapter and milestone present.
- **New defaults:** Sound & Feedback on, Ice Crystal (no stored row).
- **Scheduling:** 59 pending alarms with the same per-day distribution
  before and after; no job (Focus Guard off). About: Version 1.3.0 · Build 4.
- **Format-4 export** right after the upgrade: format **4**, appVersion
  1.3.0, 2,933 bytes, SHA-256 `f766afce…52b8` (phone = Mac copy, mode
  400); decode and validate OK; negative control rejected.
- **Normalised comparison** with the pre-upgrade format-3 file (key paths
  only, values not printed): after removing `formatVersion`,
  `appVersion`, `exportedAt`, `checksum` and format 4's documented
  additions (`freezes: []`, `closedOn: null`, `feedback: null`),
  **136 / 136 leaf values identical**.

**No user data was lost. No restore was done on the phone.** PASS.

### V5. Completion sounds on the phone (U-4)

Evidence per test: what the app requested, Android's own playback record
(`dumpsys audio`: NextRep's `SoundPool` player, `USAGE_ASSISTANCE_SONIFICATION`,
`event:started`), and **what the owner heard**, asked right after each
step. Audibility comes from the owner only.

| Test | Requested | Android started | Owner heard | Result |
|---|---|---|---|---|
| Previews, normal ringer: Ice Crystal, Summit Spark, Warm Ember | 3 | 3 (73–120 ms after the tap) | all 3; volume good; themes distinct | PASS |
| A real habit's intermediate steps (2 taps), then the completing tap | 1 (the completion) | 1 (58 ms) | — (first run not judged; redone) | — |
| Redo after undo (three decreases, three increases, one more) | 1 | 1 (58 ms) | **one, on the completing tap** | PASS |
| A tap past the target (value capped, still complete) | 0 | 0 | — | PASS |
| Rapid input: 6 alternating taps in 366 ms | ≤ 1 | 1 | **one** | PASS (final state complete, XP +15 once) |
| Completion then Home at once; reopen 6 s later | 1 | 1 (81 ms), nothing later | one, at the tap; nothing on return | PASS |
| Completion then another tab at once; back 6 s later | 1 | 1 (98 ms), nothing later | one, at the tap | PASS |
| Summit Spark chosen (selection previews it, as specified), then a completion | 2 | 2 (completion 117 ms) | 2 | PASS |
| Warm Ember chosen, then a completion | 2 | 2 (completion 129 ms) | 2 | PASS |
| Sounds off: preview tap and a completion | 0 | 0 | nothing | PASS |
| Sounds on again, Ice Crystal chosen | 1 | 1 | 1 | PASS |
| Vibrate (set by the owner), preview | 0 | 0 | silent, no vibration | PASS |
| Silent, preview | 0 | 0 | silent | PASS |
| Do Not Disturb with silent, preview | 0 | 0 | silent | PASS |
| Do Not Disturb with Ring selected, preview | 0 | 0 | silent | PASS (see note) |
| Music playing on the speaker (a media app, `USAGE_MEDIA`), 2 previews | 2 | 2 (88, 63 ms) | both, over the music; **music unaffected** | PASS: no event on the music player, no ducked player, no focus request |
| Bluetooth earbuds (A2DP; the system stream routed to `bt_a2dp`), preview | 1 | 1 (88 ms) | **in the earbuds**; volume fine; music unaffected | PASS |
| Wired headphones | — | — | — | **NOT RUN** (none available) |
| Audio focus requested by NextRep, any test | none | — | — | PASS |
| **Perfect Day sound** (any theme) | — | — | — | **NOT RUN**: needs every habit complete; nothing real to log and a temporary Perfect Day was not approved |
| 1 s "never late" cutoff | — | — | — | **NOT REPRODUCIBLE** on this phone: every save started its sound 58–129 ms after the tap; the late and cancelled paths stay covered by `completion_feedback_test` |

Notes:

- On OxygenOS, turning Do Not Disturb on makes the ringer mode reported to
  apps SILENT even with Ring selected (internal NORMAL, external SILENT),
  so the app's ringer and DND branches can't be told apart on this phone;
  the outcome (silence) is right either way, and DND's policy here also
  muted the system stream.
- The playback record's timestamps are Android's; the tap times come from
  the phone's clock just before `input tap`, so the latencies include
  input injection (an upper bound).
- Navigating away right after a tap never produced a late sound; the
  cancellation-before-start path itself can't be reached by hand on this
  phone because the save finishes before the navigation.

### V6. Habit records changed by the tests

Approved by the owner beforehand: one habit, completed and undone
repeatedly to drive the tests above, ending at its real value.

- The tests left that habit **complete on 29 November** while the session
  paused overnight; at midnight the day closed, and past days can't be
  edited, so **29 November keeps one completion of that habit: +15 XP, the
  "First Rep" achievement and a 1-day streak on it**. This differs from
  the approved "undo afterwards"; it was reported to the owner the next
  morning, who **accepted it**. Nothing was done to work around it (no
  restore, no clock change).
- Undo on the same day revoked that habit's XP and today-dated
  achievement each time, and redo granted them once: the ledger ended at
  exactly one 15-XP award (no duplicate across the undo / redo cycles and
  the rapid burst).
- Sound & Feedback was changed and restored to on / Ice Crystal, which now
  stores a preference row (format 4 exports it as `feedback`).
- No other habit, goal, order, reminder or Hydration setting changed.

### V7. Display and reduced motion

Font scale 2.0 and all animator scales 0, then landscape; restored to 1.0,
auto-rotate on, rotation 0 and scales 1.0, each read back.

| Screen | Result |
|---|---|
| Today (header, progress card, habit cards) | PASS: header buttons on their own row; cards wrap; − / + full size |
| ⋮ → Pause Arc sheet | PASS: scrolls to **Pause from tomorrow** / **Not now**; Not now tapped; no pause created |
| Habits → Restart with this setup | PASS: the stated end day is the previous challenge day, with nothing logged today: the rule of `lastLivedDay` (D-2 logic: the previous challenge day unless today has activity or is a resume day); the habit count in the C-2 wording; **Restart Arc** disabled until RESTART is typed; Cancel used |
| Delete Arc warning | **NOT RUN on the phone**: for a running Arc, deletion is offered only after a confirmed restart; covered on the emulator (§ K, typed DELETE) |
| Weekly review | PASS: the day strip wraps to two rows; the test day shows as Partial with its percentage; read-only footer |
| Calendar | PASS |
| Journey header | PASS: by design it takes at most half the screen and scrolls within itself (source comment in `journey_screen.dart`); at 2× (portrait and landscape) the cut line is the scroll edge, and scrolling inside the header reveals the level / XP row and Week review. No explicit scroll indicator besides the cut line (cosmetic note) |
| Sound & Feedback | PASS |
| Landscape at 2× and 1× | PASS: usable; Journey as above |
| Reduced motion | PASS: with animator scales 0 the Today backdrop is static (0 changed pixels sampled over 1.5 s); at 1.0 it animates (2,393) |
| Saved setup / Confirm & Start | **NOT RUN on the phone** (the Arc is running; not changed to reach them); emulator § K |

### V8. Focus Guard live test

Approved by the owner: two of the phone's own system apps as the guarded
apps, the smallest budget, then everything put back.

| Step | Result |
|---|---|
| Before | Focus Guard off, no apps, 1 h; Usage Access "Not allowed" (app-op `ignore`); the switch disabled with its explanation (missing-permission handling) |
| Allow Usage Access | NextRep's button opened the system Usage Access page for NextRep; the switch was turned on there (app-op `allow`). Nothing was granted by shell |
| Setup | two system apps chosen through the in-app search; budget **1 minute**; Focus Guard on. One WorkManager job scheduled through `SystemJobService` (first run right away: under budget, no nudge; next run eligible about 15 minutes later). No foreground service, overlay or accessibility service |
| Usage | one guarded app in the foreground for about 3 minutes, then Home |
| Natural run | once eligible, OxygenOS **held the job** while NextRep was in the background (`dumpsys jobscheduler`: only `BACKGROUND_NOT_RESTRICTED` unsatisfied). When the owner opened NextRep, WorkManager ran the work **in-process** (JobScheduler START/STOP "cancelled while waiting for bind") and posted **exactly one nudge** within a second: "You've reached today's 1-minute Focus Guard budget. Time to come back to your Arc?" (channel `focus_guard`) |
| Missing permission while on | Usage Access turned off on the system page → NextRep shows "On, but paused: Usage Access is off." PASS |
| Restore | Focus Guard switched off, both apps removed ("No apps chosen yet"), budget back to 1 h and saved; Usage Access off; no NextRep job pending |

**PASS, with a note:** the check, the budget, the single nudge and the
paused state behave as specified on the phone; with NextRep closed,
OxygenOS's background restriction deferred the check until the app was
opened. That is OxygenOS's job policy for a backgrounded app, not a
NextRep change; a purely background nudge was **not observed** on this
phone (UNRESOLVED for OxygenOS; the natural background run is shown on
the emulator, § J).

As in Phase 11F, the restore leaves Usage Access "user set" (`ignore`)
rather than never-asked; the owner was told beforehand.

### V9. Manual update check

App UID per `dumpsys netstats` (forced poll): **0 / 0** bytes before
opening the app, after opening it and after 20 s on About. **One tap** on
Check for updates → **10,992 rx / 1,251 tx bytes**, unchanged 30 s later.
The app showed "This build is newer than the latest published release.
Installed: v1.3.0 · Latest published: v1.2.0". No download, no installer.
**PASS.**

### V10. Reboot and recovery

One reboot, authorized by the owner, after every setting had been put
back.

| | Before (19:36) | After |
|---|---|---|
| Identity, version, signer, `base.apk` | the verified phone; 1.3.0 (4); `[487b1b9c]`; `a7067597…54ec7f` | the same, re-verified on reconnection; `firstInstallTime` unchanged |
| NextRep alarms | 58 (the next at 20:36 and 21:00) | 0 at boot, then **58 with identical trigger times** |
| Recovery | — | `BOOT_COMPLETED` started NextRep's `ScheduledNotificationBootReceiver` about 2.5 minutes after the reboot, **before the app was opened** |
| Jobs | none (Focus Guard off) | none |
| Notifications permission, Usage Access | granted; `ignore` | granted; `ignore` |
| Cold launch | — | process started for the activity; **476 ms** to first frame; no crash, no `E/flutter` |
| App | — | the same Arc, day, XP and achievements as before the reboot; Focus Guard off, Usage Access "Not allowed", no apps, 1 h; Reminders text identical to the baseline |

`adb reboot` was sent over wireless debugging; the phone was back on the
same transport 90 s later. **PASS.**

### V11. Settings restored

Read back after the reboot: ringer normal, Do Not Disturb off (its
scheduled rule untouched), screen timeout at its original value, font
scale 1.0, auto-rotate on and rotation 0 (the owner had changed
auto-rotate themselves in the meantime), all three animator scales 1.0,
no accessibility service enabled, no NextRep notification and no NextRep
job. Volume levels differ from the first-day snapshot; the owner chose
to keep the current levels. Usage Access is denied, with Android's
"user set" history (V8). **PASS.**

### V12. Final preservation check

A last **format-4** export after the reboot (v1.3.0's own Export Backup,
a new file in `Download/`, nothing overwritten): 3,416 bytes, SHA-256
`d3b1ec43…b668`, phone = Mac copy (mode 400); decode and validate OK;
negative control rejected. Compared path by path with the format-4 file
taken right after the upgrade (V4), after removing `exportedAt` and
`checksum`:

| | |
|---|---|
| Original data | **all 134 values identical** (every Arc, habit, goal, reminder and Hydration value from before the tests) |
| From the authorized tests only | one progress row on 29 November (V6), its one 15-XP ledger row, the "First Rep" achievement earned on 29 November; the sound preference (on, Ice Crystal); Focus Guard's stored settings (1 h, no apps) |
| Anything else | none: no activity on 30 November, no other change |

The three backups (pre-upgrade format 3, post-upgrade format 4, final
format 4) are kept on the phone and in the owner's private folder,
re-hashed unchanged. **PASS.**

### V13. Results by item

| Item | Result |
|---|---|
| Device identity, installed official v1.2.0 = published asset, signer, first-install time | PASS |
| Pre-upgrade format-3 backup, verified, kept on and off the phone | PASS |
| Owner's Go/No-Go for the exact SHA-256 | given |
| Signed in-place `install -r`: same signer, `firstInstallTime` unchanged, data directory kept | PASS |
| Real v6 → v7 migration, data preserved (screens; 136 / 136 values) | PASS |
| Physical smoke of the v1.3 features (Weekly Review, Calendar, Journey, Sound & Feedback, Pause sheet, Restart page; read-only on the real Arc) | PASS; ordering, saved setup, Confirm & Start, Pause, Restart and Delete not run on the real Arc (emulator § K) |
| U-4 sounds: ringer, vibrate, silent, DND, music, Bluetooth, off, previews, rapid input, navigation | PASS, heard by the owner |
| U-4 wired headphones | NOT RUN (none available) |
| U-4 Perfect Day sound | NOT RUN (needs a real Perfect Day) |
| U-4 1 s "never late" cutoff | NOT REPRODUCIBLE (58–129 ms) |
| **U-1** TalkBack speech continuity during a sound | **NOT RUN, owner-elected deferral** |
| **U-2** TalkBack swipe order, double-tap, announcements | **NOT RUN, owner-elected deferral** |
| U-8 timings | cold first launch after the upgrade 421 ms, after the reboot 476 ms; completion sound start 58–129 ms after the tap |
| Large text, landscape, reduced motion | PASS |
| Focus Guard live: permission, apps, budget, one nudge, paused state, restore | PASS; a purely background nudge with NextRep closed was not observed on OxygenOS (V8) |
| Manual update check | PASS |
| Reboot recovery | PASS |
| Settings restored | PASS |
| Final preservation | PASS |
| Defects found | none |

No BLOCKER. No code changed, so the qualified APK is still exactly
`a7067597…54ec7f`.

## W. Gate I — Owner Final Decision (30 November 2026)

**The owner explicitly approved Phase 12I Gate I for NextRep v1.3.0 on
30 November 2026: APPROVED WITH DOCUMENTED DEFERRALS.** The decision
accepts the physical OnePlus qualification completed on 29–30 November
2026 (§ V) and the exceptions below. It follows the owner's 25 November
decision to defer the physical upgrade ("Not now", § R) and the
authorization of 29 November (§ V2).

| Item | Evidence | Owner decision |
|---|---|---|
| Physical signed v1.2.0 → v1.3.0 upgrade | § V3 (PASS) | **APPROVED** |
| v6 → v7 migration and data preservation | § V4, § V12 (PASS) | **APPROVED** |
| Physical audio and Bluetooth results | § V5 (PASS, heard by the owner) | **APPROVED** |
| TalkBack U-1: speech continuity during completion sounds | NOT RUN | **WAIVED for v1.3.0; NOT RUN** |
| TalkBack U-2: swipe order and double-tap activation | NOT RUN | **WAIVED for v1.3.0; NOT RUN** |
| Physical Perfect Day completion sound | NOT RUN (§ V5) | **ACCEPTED AS NOT RUN**; automated and emulator coverage (§ M) retained |
| Wired headphones | NOT RUN (§ V5) | **ACCEPTED AS NOT RUN**; none available during qualification |
| One-second never-late cutoff | NOT REPRODUCIBLE on the phone (§ V5) | **ACCEPTED AS NOT REPRODUCIBLE**; automated coverage (`completion_feedback_test`) retained |
| OxygenOS Focus Guard background delay | § V8 | **ACCEPTED WITH DOCUMENTED LIMITATION** |
| Four historical iOS integration smoke failures | § E3 | **ACCEPTED AS PRE-EXISTING**; no iOS release planned |
| **Gate I overall** | §§ C–V | **APPROVED WITH DOCUMENTED DEFERRALS** |
| Phase 12I merge | — | **NOT AUTHORIZED** by this decision |
| Gate P publication | § T | **NOT AUTHORIZED** |

What this decision does and doesn't mean:

1. **TalkBack U-1 and U-2 remain untested on a phone.** The waiver applies
   to v1.3.0 release qualification only. It does not establish that
   TalkBack works correctly with NextRep, and it does not prevent future
   testing. Nothing above records them as PASS.
2. **OxygenOS background delay.** On the owner's OnePlus the Usage Access
   flow, the scheduled worker, the usage measurement, exactly one
   budget-reached nudge, the paused state without Usage Access and the
   restore of the original settings all behaved as specified. But
   OxygenOS held the scheduled background check while NextRep stayed
   closed, and the check ran when NextRep was opened. A timely nudge
   with NextRep closed was **not demonstrated**. This is an observed
   Android / OxygenOS background-scheduling limitation, not evidence that
   the app always runs on time; the release notes say so to users.
3. **Data preservation.** The real-device upgrade kept the owner's
   original data: 136 / 136 values identical between the pre-upgrade
   format-3 and the post-upgrade format-4 backups (§ V4), and all 134
   original values unchanged in the final format-4 backup after the
   tests and the reboot (§ V12). The only additions came from the
   owner-approved tests (§ V6).
4. **No further device work** is needed for this decision: no further
   install, backup, restore, reboot or setting change on the phone.
5. **No defect** in the application was found during the physical
   qualification; no packaged code changed after the candidate source
   `9ce26ee`, and the qualified APK stays `NextRep-v1.3.0-android.apk`,
   68,142,073 bytes, SHA-256
   `a706759703f8894c2ef33772bb7d48a04e23fb0685b0e0639ffce8997754ec7f`,
   signer `65b70cd096d1bbf2c0f50ee02f4b55974625cc4cdbead739225f0675afc8f0ba`.
6. **Gate I does not authorize merging or publication.** Merging PR #32
   needs the independent review and the owner's merge decision;
   publication needs a separate Gate P authorization (§ T).

## X. Publication outcome (Gate P)

Appended after publication on 30 November 2026. Sections A–W above are
the qualification record as merged in PR #32 and are left unchanged: they
describe the state before the merge, when Gate P was not authorized.

**Authorization (owner, 30 November 2026, after the merge, in order):**

1. A read-only post-merge preflight, which stopped at the signing
   checkpoint.
2. Permission to detach the signing checkout `~/labs/NextRep` at
   `bba684b` for one clean signed build, then restore it. The rebuild had
   to match `a7067597…54ec7f` exactly, or stop.
3. Release-note corrections in the **GitHub Release body only**, with no
   documentation PR before publication.
4. Gate P release preparation: the annotated tag `v1.3.0` on `bba684b`,
   a **draft** release with the corrected body and exactly the two files,
   and a download-and-compare audit.
5. Final publication of that draft as a full, stable release marked
   latest.

None of these included the OnePlus.

### X1. Merged source

| | |
|---|---|
| PR #32 | merged by the owner 2026-11-30 15:24:09 UTC → `main` `bba684be890ea784d3e595d5b712a61b13659a82` (squash); tree identical to the final PR head `e3d1988853c0a244d28ae0c90c97a7ca1778550a`. No GitHub review is recorded on the PR; the owner's merge decision is the record |
| PR-head CI | run [46443814346](https://github.com/arunachaleswaranms/NextRep/actions/runs/46443814346) on `e3d1988`: "Format, analyze and test" success, "Android builds and permission audit" success |
| Post-merge CI | run [46449901323](https://github.com/arunachaleswaranms/NextRep/actions/runs/46449901323) (push) on `bba684b`: both jobs success |
| Source vs. candidate | `9ce26ee..bba684b` changes 8 Markdown files only (CHANGELOG, PRIVACY, PROJECT_STATE, README, DIRECT_DISTRIBUTION, PHASE_12I, RELEASE_CHECKLIST, releases/v1.3.0); no code, test, asset, Gradle, manifest, lockfile or script. The only bundled asset folder is `assets/sounds/` |

### X2. Signed rebuild of merged `main`

| | |
|---|---|
| Checkout before | `~/labs/NextRep` on `phase/11b-smart-hydration` at `15392ce`, clean, in sync, no stash; `android/key.properties` mode 600, git-ignored, its keystore outside the repository (names checked, values never read or printed) |
| Kept aside first | the staged v1.2.0 and v1.3.0 files copied to `~/nextrep-release-candidates/pre-gateP-staged/` (mode 700), `shasum -c` OK, before `flutter clean` |
| Environment | unchanged: Flutter 3.47.5 (`6a19cca564`), Dart 3.13.4, OpenJDK 21.0.12.1, build-tools 36.0.0 (no upgrade) |
| Build | detached at `bba684b`; `flutter clean`, then `tool/release/prepare_android_release.sh`: format 421 files / 0 changed, analyze no issues, `flutter test` **2,460 / 2,460**, signed build, the script's own verification of build and staged copy, `shasum -c` OK; exit 0 |
| Result | **68,142,073 bytes, SHA-256 `a706759703f8894c2ef33772bb7d48a04e23fb0685b0e0639ffce8997754ec7f`**; `cmp` **byte-identical** to the qualified 12I builds 1 and 2; `.sha256` file identical |
| Independent audit | APK Signature Scheme v2, exactly one signer, certificate SHA-256 `65b70cd096d1bbf2c0f50ee02f4b55974625cc4cdbead739225f0675afc8f0ba`; `com.nextrep.nextrep` 1.3.0 (4), minSdk 24, targetSdk 36, not debuggable; the **7 permissions** and **19 components** identical to the published v1.2.0 APK; `FocusGuardCheckProvider` `exported=false`, process `:focus_guard`; no foreground service, WebView activity, Accessibility, VPN or notification-listener service; R8 keeps the three constructors; six sounds stored uncompressed (125,064 bytes) |
| Checkout after | back on `phase/11b-smart-hydration` at `15392ce`, clean, in sync; `key.properties` untouched (mode 600, mtime 8 Oct); `build/release-candidate/` holds the same four files as before, byte for byte. Git-ignored build outputs were regenerated by the build |
| Kept outside Git | `~/nextrep-release-candidates/v1.3.0-main-bba684b/` (APK, `.sha256`, script log; the log holds no signing value) |

### X3. Release body

The body is `docs/releases/v1.3.0.md` as tagged (`bba684b`), with four
changes made in the Release only:

1. The "release candidate, not yet published" status block is removed.
2. The four repository-relative links point to
   `https://github.com/arunachaleswaranms/NextRep/blob/v1.3.0/…`.
3. The sounds bullet now says a person listened to the **habit** sounds
   on the phone.
4. New bullets say the **Perfect Day sound** and **wired headphones**
   were not tested on a phone, the **one-second late-sound cutoff** could
   not be reproduced there (automated tests cover it), and **TalkBack U-1
   / U-2 were not run and were waived for v1.3.0, not a pass**.

The OxygenOS Focus Guard delay, the safe-update steps and the backup
compatibility table are kept word for word. The file at the tag keeps
its original text; the post-publication record PR aligns the file on
`main` with the Release.

### X4. Tag and draft

| | |
|---|---|
| Pre-check | `origin/main` `bba684b`; no `v1.3.0` tag (local or remote), release or draft; the staged APK re-verified (`shasum -c`, `cmp` with build 1) |
| Tag | annotated `v1.3.0`, message "NextRep v1.3.0", created 2026-11-30 16:30:15 UTC; tag object `e2a2442`, dereferences to `bba684b`; pushed without force |
| Draft | release id `463640175`, "NextRep v1.3.0", draft, not prerelease, created 16:30:15 UTC from the existing tag; assets uploaded 16:30:30 UTC |
| Assets | exactly two: `NextRep-v1.3.0-android.apk` 68,142,073 bytes, digest `sha256:a7067597…54ec7f`; `NextRep-v1.3.0-android.apk.sha256` 93 bytes, digest `sha256:23f6b6e3c1c53e795fb977fdc496f0c1750950e9dab38111dc168b14dc8c527c` |
| Draft audit | both assets downloaded to a new folder: `shasum -c` OK; `cmp` byte-identical to the qualified candidate and the rebuild; one signer `65b70cd0…f0ba`; 1.3.0 (4); the same 7 permissions. Draft body identical to the prepared body |
| Draft links | `blob/v1.3.0/` PRIVACY, README and DIRECT_DISTRIBUTION: 200; the PRIVACY and README anchor headings present at the tag. Not public: `releases/latest` still v1.2.0; the tag's release and download URLs 404 without a token |

### X5. Publication and public verification

| | |
|---|---|
| Pre-check | draft unchanged (title, tag, body, two assets, APK digest); tag still `e2a2442` → `bba684b`; signer re-checked on the downloaded draft bytes |
| Published | **2026-11-30 16:47:50 UTC**, `draft=false`, `prerelease=false`, `make_latest=true`: [NextRep v1.3.0](https://github.com/arunachaleswaranms/NextRep/releases/tag/v1.3.0) |
| `releases/latest` (no token) | `tag_name` v1.3.0, "NextRep v1.3.0", not draft or prerelease, exactly the two assets with the digests above |
| Public download (no token, new folder) | APK 68,142,073 bytes, SHA-256 `a706759703f8894c2ef33772bb7d48a04e23fb0685b0e0639ffce8997754ec7f`; `cmp` **byte-identical** to the qualified candidate; the public `.sha256` validates it (`shasum -c` OK) and is identical to the staged file; one signer `65b70cd0…f0ba` |
| Public APK audit | 1.3.0 (4), minSdk 24, targetSdk 36; the same 7 permissions and 19 components as v1.2.0; Focus Guard provider not exported, `:focus_guard`; no forbidden service; six sounds stored |
| Refs | tag `v1.3.0` `e2a2442` → `bba684b`; `main` `bba684b`; four release tags, no draft left |
| Links | `blob/v1.3.0/` PRIVACY, README, DIRECT_DISTRIBUTION: 200 (a brief 503 from GitHub right after publication; 200 on retry) |

**PASS.** The published APK is the physically qualified candidate, byte
for byte, so no device check was repeated.

### X6. Release-page anchor (`#updating-from-v120`)

Checked after publication in a desktop browser on the public page
(signed out, which is what visitors see):

- The link "Updating from v1.2.0" near the top of the Release has
  `href="#updating-from-v120"`. Clicking it changes the address to
  `…/releases/tag/v1.3.0#updating-from-v120`, but **the page doesn't
  scroll** (it stays at the top; the heading is about 4,270 px down).
- **Cause:** GitHub renders Release-body headings without ids. The
  heading is a bare `<h2>Updating from v1.2.0</h2>`, and no element has
  the id `updating-from-v120` or `user-content-updating-from-v120`. None
  of the headings on the v1.2.0 Release page has an id either, so its
  `#updating-from-v110` link behaves the same. In the repository file
  (`blob/v1.3.0/docs/releases/v1.3.0.md`), GitHub does add
  `user-content-updating-from-v120`, and the link works there.
- **Result: FAIL (cosmetic).** The section is on the same page, a few
  screens below the link.
- **Smallest fix:** replace `See [Updating from v1.2.0](#updating-from-v120).`
  with plain text, `See **Updating from v1.2.0** below.`, or link to the
  repository copy
  (`https://github.com/arunachaleswaranms/NextRep/blob/v1.3.0/docs/releases/v1.3.0.md#updating-from-v120`).
- That would need an **edit of the published Release body**, which needs
  separate owner authorization. It was **not** made. The tag and APK
  are unaffected. [DIRECT_DISTRIBUTION.md](DIRECT_DISTRIBUTION.md#for-the-maintainer)
  now tells the maintainer to avoid in-page links in Release bodies.

### X7. Post-publication phone update check

**NOT RUN: optional post-publication phone update check** (not
authorized). § V left the qualified candidate installed on the OnePlus
(the same bytes as the published APK). The phone was not connected,
checked or changed for publication.

### X8. Unchanged by publication

The accepted Gate I deferrals stand as recorded in § W:

- TalkBack U-1 / U-2: not run, waived for v1.3.0.
- The Perfect Day sound and wired headphones: not run on the phone.
- The one-second cutoff: not reproducible on the phone; automated
  coverage kept.
- The OxygenOS Focus Guard background delay: accepted limitation.
- The four historical iOS smokes: pre-existing.

The published notes state each of these limitations to users.
