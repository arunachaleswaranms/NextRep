# Phase 13I: release and physical qualification plans

**Status: PROPOSED.** Neither plan is authorized. Nothing here has
touched the owner's phone, the signing key or a release.

## 1. Release qualification plan

Each step stops for the owner where marked. Every row that ends PASS names
the commit and the APK's SHA-256.

| Step | Work | Passes when | Owner stop |
|---|---|---|---|
| **A** (this one) | preflight, registers, Open Water proposal, risk investigation | — | **yes**: decisions of [PHASE_13I.md](PHASE_13I.md) § 8 |
| **B** Implement | "Open Water" as approved, plus only the risk corrections approved | the tests of the proposal's § 7; each removed test listed with its reason; no shared assertion weakened | — |
| **C** Audit | components, permissions, exported list, dex and `libapp.so` scan with the 13H build as positive control | 21 / 4 / 7 exactly; zero interactive names | any other count stops the phase |
| **D** Fallback qualification | RO1–RO9 and T7 for both widgets on API 24, 26, 31, 34, 36, minified build | every row PASS on emulators; phone rows stay as they are | — |
| **E** Regression | full Flutter and JVM suites, every focused CI step, format, analyze, Android and iOS builds, iOS smokes | all green; counts reconciled against 3,940 / 300 by name | — |
| **F** Version and documents | `1.4.0+5`, `appVersion`, `docs/releases/v1.4.0.md`, README, CHANGELOG, PRIVACY, DIRECT_DISTRIBUTION, RELEASE_CHECKLIST, PROJECT_STATE | documents match the build; the restore warning is verbatim | **yes**: review before signing |
| **G** Sign | in `~/labs/NextRep` only, with `prepare_android_release.sh`, after `flutter clean` | one signer, `65b70cd0…f0ba`; package `com.nextrep.nextrep`, 1.4.0 (5) | **yes**: permission to detach the signing checkout |
| **H** Reproduce | a second clean build of the same commit | byte-identical SHA-256 | a difference stops the phase |
| **I** Signed upgrade | published v1.3.0 with data made by v1.3.0 itself → `adb install -r` candidate, disposable AVD | real v7 → v8; every v7 row identical; only the documented additions; same signer and first-install time; reminders, sound and Focus Guard kept; widgets work after the first launch | — |
| **J** Backup | formats 1–5 restore; v1.3.0 refuses a format 5 file and changes nothing | as stated | — |
| **K** Candidate smoke | minified signed APK: core flow, widgets, reminders, zero network until "Check for updates" | all PASS | — |
| **L** Phone | only the items of § 2 the owner authorizes | as § 2 | **yes**, item by item |
| **M** Gate 13I | independent review, owner decision, owner merge, post-merge CI, byte-identical rebuild of `main` | — | **yes** |
| **Gate P** | tag and publication | separate authorization | **yes** |

**Signing safety.** Only the signing checkout holds `key.properties`
(git-ignored, mode 600). The 13I worktree has none, so everything built
there is debug-signed. The script never reads the password. The key isn't
copied, exported or rotated, and staged files from earlier releases are
kept aside before `flutter clean`. The signing checkout is on
`phase/11b-smart-hydration`, clean; it is detached at the candidate commit
and put back afterwards, as for v1.3.0.

**Release-note warning, verbatim:** Backups made by v1.4.0 can't be
restored into v1.3.0. Keep a backup made before updating if you might go
back.

## 2. Physical qualification plan

Device: the owner's OnePlus on OxygenOS. **Each item needs its own
authorization.** Times are estimates of the owner's hands-on time, from
the 13H session (45 minutes for its partial set).

"May it stay NOT RUN?" cites the clause or says there is none:

- **[W]** ANDROID_WIDGET_SPEC § 9.1 and § 9.3 allow explicit acceptance of
  NOT RUN at Gate 13I. PHASE_13E2 § 34.1 item 4 says the same checks are
  "still required before a release carries the widget". The two disagree
  (PHASE_13H § 2, item 5), so accepting NOT RUN also needs you to say the
  spec's clause governs.
- **[P]** Precedent only: Gate I accepted or waived the like for v1.3.0,
  and said so "for v1.3.0" (PHASE_12I § W). It carries nothing over.
- **[—]** No clause found that allows it. Leaving it unrun is a decision
  only you can make, and it would be recorded as a deviation.

| ID | Check | Requirement | Mandatory | May it stay NOT RUN? | Changes on the phone | Time |
|---|---|---|---|---|---|---|
| P-01 | Arc Progress: place, resize through 2×1 / 4×1 / 2×2 / 4×2, several instances, remove | RO1 | yes | [W] | home screen only | 5 min |
| P-02 | Open Water: the same, plus the button and body taps, cold and warm | RO1, T7, § 6.10 | yes | [W] | home screen only | 5 min |
| P-03 | Lock screen and hub don't offer either widget | RO5, T11 | yes; Arc Progress passed in 13H, Open Water is new | [W] | none | 3 min |
| P-04 | TalkBack U-2: swipe order and double-tap on the main screens and both widgets | U-2, RO9 | yes | widgets [W], app [P] | TalkBack on, then off | 25 min |
| P-05 | TalkBack U-1: speech while a completion sound plays | U-1 | yes | [P] | TalkBack, media sound | 5 min |
| P-06 | Large text, bold, display size, reduced motion, landscape | RC-36, E2-G2 | yes | [—]; E2-G2 is already an accepted limitation | four display settings | 15 min |
| P-07 | Focus Guard live: access, measuring, one nudge, paused | RC-37 | yes | [—]; [P] for a delayed check only | Usage Access, notifications | 30 min |
| P-08 | Reminders with the app closed 1–3 h, and in each battery mode | J1–J5, Q15 | no; Q15's part is [W] | [W] for Q15 | battery mode of the tested app | 3 h, mostly waiting |
| P-09 | Widgets across a natural midnight, a reboot and a force-stop | RO8 | yes | [W] | one reboot | overnight, 10 min hands-on |
| P-10 | Launch and frame timing | U-8, M9, RR12's launch part | no | not needed | none | 10 min |
| P-11 | Battery use over a day with both widgets | Q15 / RO8 | yes, as part of RO8 | [W] | none | one day, 5 min hands-on |
| P-12 | Watch the motion and celebrations | M10 | no | not needed | none | 5 min |
| P-13 | Perfect Day sound; wired headphones | 13H-12I-05, U-4 | yes | [P] | media volume | 10 min |
| P-14 | Completion vibration | 13H-AUD-01 | no | not needed | vibration on | 2 min |
| P-15 | Smoke test of the v1.4 screens | RC-31 | yes | [—] | none | 15 min |
| P-16 | **Signed in-place upgrade** of the real installation | RC-27 to RC-30, WF-A12 | yes | [—]; the roadmap allows it only with explicit authorization | replaces v1.3.0 with v1.4.0 | 20 min |

**Data safety.** P-01 to P-15 use a separate package with its own name,
signer and synthetic data (`com.nextrep.nextrep.qualification`), as in
13H. The real NextRep is never opened, stopped, read or changed. An item
that needs the real app name can't be proven this way and is recorded so.

**P-16 is different.** It upgrades the owner's real data from schema 7 to
8, and v1.3.0 can't be put back over it. It needs all of: steps G to K
passed; a fresh v1.3.0 backup exported by the owner and copied off the
phone; explicit authorization naming the APK's SHA-256; `adb install -r`
only, with no uninstall, downgrade or data clear. Stop if the signer
differs.

**Restoration.** Every setting is read and written down before it is
changed, and put back after its item. At the end: widgets removed, the QA
package uninstalled, the real app's version and update time confirmed
unchanged (except after P-16). No serial, account name or notification
text is recorded, and screenshots are cropped to NextRep.

**Suggested minimum if you want one short session:** P-01, P-02, P-03,
P-04 and P-15, about 55 minutes. They cover what is new in v1.4.0 and what
emulators can't show. P-16 follows separately, once a signed candidate has
passed step K.
