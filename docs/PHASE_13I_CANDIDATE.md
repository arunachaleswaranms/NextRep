# NextRep v1.4.0: signed release candidate

**Status: Production-signed local candidate. Not published. Remaining
physical requirements, Gate 13I and Gate P still pending.**

The owner accepted this candidate's checkpoint (13I-C) and its signed upgrade
on emulators (13I-D) on 1 January 2027. On the same day its checksum, size,
signer, package and version were read again and are as below.

There is no v1.4.0 tag, download or GitHub Release. The signed file exists
only on the signing Mac and isn't in this repository, its pull request or
its CI.

## 1. Identity

| | |
|---|---|
| Product | NextRep, "Win the Winter. Become Unstoppable." |
| Version | `1.4.0`, code 5 |
| Package | `com.nextrep.nextrep` |
| File | `NextRep-v1.4.0-android.apk` |
| Size | 69,149,453 bytes |
| SHA-256 | `d6d42118673138f39d9f5422d7c1c8a24174258650e79fd258af844d4b6ce972` |
| Signer certificate, SHA-256 | `65:B7:0C:D0:96:D1:BB:F2:C0:F5:0E:E0:2F:4B:55:97:46:25:CC:4C:DB:EA:D7:39:22:5F:06:75:AF:C8:F0:BA`, the same as v1.3.0's |
| Source commit | `5069ed429ad7ffb945837bdb798a57295f6079b2` |
| Source tree | `50de2f4cb304a3550999d34134b0ce1838812d70` |
| Built | 31 December 2026 |

## 2. How it was built

With `tool/release/prepare_android_release.sh`, all its gates on
([ANDROID_SIGNING.md](ANDROID_SIGNING.md)), in the signing checkout, at the
frozen commit. The key was used only there; its passwords were never read or
printed, and the checkout was put back on its own branch afterwards.

| | |
|---|---|
| Flutter, Dart | 3.47.5 (`6a19cca564`), 3.13.4 |
| JDK, Gradle | 21.0.12.1, 9.3.1 |
| Android Gradle Plugin, Kotlin | 9.1.0, 2.4.0 |
| Build tools, NDK | 36.0.0, 28.2.13676358 |
| Host | macOS 27.2.1, arm64 |
| `pubspec.lock`, SHA-256 | `bd95031f09c71a7882d9b63579570a7b776a8e74d4aa23b92b0291000657174a`, unchanged by the builds |
| Flags | release, minified (R8), no split per ABI, no defines |

**Three clean builds are the same file.** `build/` and `.dart_tool/` were
deleted and the build daemons stopped before each. The downloaded package
caches were kept, as for v1.3.0.

| Build | Tests before it | Size | SHA-256 |
|---|---|---|---|
| A, the candidate | 4,073 of 4,073 | 69,149,453 | `d6d42118…6ce972` |
| B | 4,073 of 4,073 | 69,149,453 | `d6d42118…6ce972` |
| C, 1 January 2027, from `edb2bcf` (one test corrected) | 4,073 of 4,073 | 69,149,453 | `d6d42118…6ce972` |

`cmp` finds no difference. C shows that correcting the test
([PHASE_13I_QUALIFICATION.md § 15](PHASE_13I_QUALIFICATION.md#15-closing-checkpoint-13i-c-1-january-2027))
didn't touch the app. Two things to know:

- **B needed two attempts.** The first stopped at its test gate, before
  building anything, on an unreliable test:
  [PHASE_13I_QUALIFICATION.md § 14.1](PHASE_13I_QUALIFICATION.md#141-the-test-that-stopped-build-b).
- **The bytes depend on the build folder.** The compiled Dart code contains
  the path of one generated file. A rebuild gives the same bytes only in the
  same folder, `~/labs/NextRep`. That path includes the Mac's user folder
  name, as it does in the published v1.3.0.

## 3. What the signed file contains

Read from the signed APK itself, not from the source.

| | |
|---|---|
| Signature | valid for Android 7.0 to 16; v2 scheme; one signer, the certificate above, RSA 4096; not a debug key |
| Android versions | min SDK 24, target and compile SDK 36 |
| Processors | arm64-v8a, armeabi-v7a, x86_64; native libraries aligned for 16 KB pages |
| Debuggable, test only | no |
| Components | 21 |
| Exported | 4: `MainActivity`, WorkManager's `SystemJobService` and `DiagnosticsReceiver`, `ProfileInstallReceiver` |
| Permissions | the same 7 as v1.3.0 |
| Interactive logging | absent: 13H's interactive build was the control for each name searched. Names shared with other code are explained in [PHASE_13I_QUALIFICATION.md § 3](PHASE_13I_QUALIFICATION.md#3-the-interactive-widget-is-gone) |
| Test hooks | none of the 11 markers used in 13I. For 8 of them a build that has the marker was the control; `QA-A11Y`, `QA-DIAGNOSTIC` and `fault_injection` had no such build |
| Private data, keys, trackers, addresses | nothing that v1.3.0 doesn't have |

## 4. How it was tried

The signed file itself, freshly installed on disposable emulators with made-up
data. No phone was used. Installing it over the published v1.3.0 came
afterwards, in 13I-D: [every row was kept](PHASE_13I_QUALIFICATION.md#16-checkpoint-13i-d-the-signed-upgrade-1-january-2027).

| Android | Cases | Last result |
|---|---|---|
| 7.0 (API 24), full list | 67 | 66 pass, **1 fails**: the update check, below |
| 7.1 (API 25) | 18 | all pass |
| 8.0 (API 26) | 18 | all pass |
| 12 (API 31) | 19 | all pass |
| 14 (API 34) | 19 | all pass |
| 16 (API 36), full list | 72 | all pass |

**One finding: on Android 7.0, "Check for updates" always fails.** GitHub's
new certificate relies on a root that Android 7.0 doesn't have. NextRep's code
for it is the same as v1.3.0's. The owner **accepted it as a documented
limitation** on 1 January 2027; the check stays FAIL:
[PHASE_13I_RISKS.md](PHASE_13I_RISKS.md#check-for-updates-fails-on-android-70-found-1-january-2027).
No other defect in the candidate was found.

What was covered, how often a case had to be repeated and why, the narrow
Journey labels, TalkBack, reminders, clock and times:
[PHASE_13I_QUALIFICATION.md § 14.2](PHASE_13I_QUALIFICATION.md#142-the-signed-candidate-on-emulators).

## 5. What is still owed

The release matrix had 16 rows waiting for signing and 43 to repeat on the
signed build.

| Of the 59 | Rows |
|---|---|
| Done in 13I-C, on the signed file or in the signing checkout | 57: 14 and 43 |
| Accepted by the owner, not run on the signed file | 13H-F7, below |
| After the owner's merge | REL-SOURCE-LINK: the merged source rebuilds this file |
| Kept for a last signed check (13I-E) | none now. A new candidate would need all of them again |

**13H-F7: equivalent evidence accepted, 1 January 2027.** It compares two
clocks inside one build, which only a special build can do; a signed one
can't. The owner accepted 13H's measurement as the evidence for the clock
itself, together with the signed file's own times (§ 14.2) for how fast it
feels. The clock code, the locked packages and the Flutter version haven't
changed since 13H. **The comparison itself never ran in the signed file**, and
13H measured on emulators only.

23 rows still block the release
([PHASE_13I_RELEASE_MATRIX.md § 2](PHASE_13I_RELEASE_MATRIX.md#2-what-blocks-the-release)):

| Waits for | Rows |
|---|---|
| The signed upgrade from v1.3.0 on emulators (13I-D) | none now |
| A signed upgrade on a phone, with the phone half of WF-A12 | 5 |
| Other phone checks | 10 |
| After the owner's merge: REL-SOURCE-LINK | 1 |
| Gate 13I, the size of Open Water's button included | 3 |
| Gate P, publication | 3 |
| CI on the final commit, recorded with the pull request | 1 |

## 6. This file and the source

- **The frozen commit is what counts.** Commits after `5069ed4` in this pull
  request change documents and one test. None of the 418 files that go into the build
  changed, and no document is packed into the app. The check is repeated for
  the final commit and kept with the evidence.
- **If a file that goes into the build changes, this candidate is void.** It
  then needs a new freeze, two new builds and the signed checks again.
- **The merge will be a new commit.** At Gate 13I its build files must be
  compared with this frozen source, and a rebuild, in the same folder, must
  give the same bytes. If either differs, this file must not be published. The
  steps: [PHASE_13I_PLANS.md § 5.1](PHASE_13I_PLANS.md#51-the-merge-and-the-link-to-the-signed-file-rel-source-link).
- **The unreliable test (§ 2)** was corrected in `edb2bcf`, as the owner
  decided. It isn't in the app, and build C gave the same file.
- **The published v1.3.0 was the baseline for 13I-D**, kept on the Mac apart
  from this file: 68,142,073 bytes, SHA-256
  `a706759703f8894c2ef33772bb7d48a04e23fb0685b0e0639ffce8997754ec7f`, 1.3.0
  (4), the same signer.
