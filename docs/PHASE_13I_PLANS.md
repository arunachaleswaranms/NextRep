# Phase 13I: release and physical qualification plans

**Status: steps A to K are done and accepted; L, M and Gate P are open**
(2 January 2027, after phone session A). The signed candidate
exists and passed on emulators, the signed upgrade included
([PHASE_13I_QUALIFICATION.md](PHASE_13I_QUALIFICATION.md)). **Of the phone
checks, P-01 to P-03 have been run
([results](PHASE_13I_QUALIFICATION.md#18-session-a-on-the-phone-2-january-2027)).
None of the others is authorized, and none was accepted as NOT RUN.**

| Looking for | Where |
|---|---|
| How each phone check is done, what it changes, how long it takes | [PHASE_13I_PHYSICAL_RUNBOOK.md](PHASE_13I_PHYSICAL_RUNBOOK.md) |
| Which clause requires each, and whether NOT RUN can be accepted | §§ 2 and 3 |
| The signed upgrade on a phone | § 4 and the runbook's § 9 |
| What Gate 13I needs, and the merge | § 5 |
| What Gate P needs, and publication | § 6 |

## 1. Release qualification plan

Each step stops for the owner where marked. Every row that ends PASS names
the commit and the APK's SHA-256.

| Step | Work | Passes when | Owner stop |
|---|---|---|---|
| **A** | preflight, registers, Open Water proposal, risk investigation | — | **yes**: decisions of [PHASE_13I.md](PHASE_13I.md) § 8 |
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

Device: the owner's OnePlus on OxygenOS, except P-15 and P-16. **Each item
needs its own authorization.** The steps, the corrected times and the phone
each check needs are in the
[runbook](PHASE_13I_PHYSICAL_RUNBOOK.md#1-decision-table); where its times
differ from older ones, the runbook counts.

"May it stay NOT RUN?" cites the clause or says there is none:

- **[W]** ANDROID_WIDGET_SPEC § 9.1 and § 9.3 allow explicit acceptance of
  NOT RUN at Gate 13I, one check at a time. PHASE_13E2 § 34.1 item 4 keeps
  every one of them owed until then. The owner approved reading the two
  together this way (§ 3).
- **[P]** Precedent only: Gate I accepted or waived the like for v1.3.0,
  and said so "for v1.3.0" (PHASE_12I § W). It carries nothing over.
- **[—]** No clause found that allows it. Leaving it unrun is a decision
  only you can make, and it would be recorded as a deviation.

| ID | Check | Requirement | Mandatory | May it stay NOT RUN? | Changes on the phone |
|---|---|---|---|---|---|
| P-01 | Arc Progress: place, resize through 2×1 / 4×1 / 2×2 / 4×2, several instances, remove | RO1 | yes | [W] | home screen only |
| P-02 | Open Water: the same, plus the button and body taps, cold and warm | RO1, T7, § 6.10 | yes | [W] | home screen only |
| P-03 | Lock screen and hub don't offer either widget | RO5, T11 | yes; Arc Progress passed in 13H, Open Water is new | [W] | none |
| P-04 | TalkBack U-2: swipe order and double-tap on the main screens and both widgets | U-2, RO9 | yes | widgets [W], app [P] | TalkBack on, then off |
| P-05 | TalkBack U-1: speech while a completion sound plays | U-1 | yes | [P] | TalkBack, media sound |
| P-06 | Large text, bold, display size, reduced motion, landscape | RC-36, E2-G2 | yes | [—]; E2-G2 is already an accepted limitation | four display settings |
| P-07 | Focus Guard live: access, measuring, one nudge, paused | RC-37 | yes | [—]; [P] for a delayed check only | Usage Access, notifications |
| P-08 | (a) widgets in each battery mode; (b) reminders with the app closed 1–3 h | (a) Q15 in part; (b) J1–J5, 13H-13A-01 | (a) **yes**; (b) no | (a) [W]; (b) not needed | battery mode of the tested app |
| P-09 | Widgets across a natural midnight, a reboot and a force-stop | RO8 | yes | [W] | one reboot |
| P-10 | Launch and frame timing | U-8, M9, RR12's launch part | no | not needed | none |
| P-11 | Battery use over a day with both widgets | Q15 / RO8 | yes, as part of RO8 | [W] | none |
| P-12 | Watch the motion and celebrations | M10 | no | not needed | none |
| P-13 | Perfect Day sound; wired headphones | 13H-12I-05, U-4 | yes | [P] | media volume |
| P-14 | Completion vibration | 13H-AUD-01 | no | not needed | vibration on |
| P-15 | Smoke test of the v1.4 screens, **with the signed candidate** | RC-31 | yes | [—] | none |
| P-16 | **Signed in-place upgrade on a phone** | RC-27 to RC-30, WF-A12 [device] | listed as mandatory; see § 4 | [—]; the roadmap allows it only with explicit authorization | replaces v1.3.0 with v1.4.0 on whichever phone is used |

**Data safety.** P-01 to P-14 use a separate package with its own name,
signer and synthetic data (`com.nextrep.nextrep.qualification`), as in
13H. The real NextRep is never opened, stopped, read or changed. An item
that needs the real app name can't be proven this way and is recorded so.

**P-15 needs the signed candidate** (corrected on 1 January 2027; this
paragraph used to include it above, against § 2.1). It runs on a separate
phone, or after P-16 on the same phone, never by itself on a phone that has
the owner's NextRep:
[why](PHASE_13I_PHYSICAL_RUNBOOK.md#91-why-p-15-needs-the-signed-file).

**P-16 is different.** § 4 separates what must be proven from whose phone
proves it. If the owner chooses their own installation, it upgrades their
real data from schema 7 to 8, and v1.3.0 can't be put back over it. That
needs all of: steps G to K passed; a fresh v1.3.0 backup exported by the owner and copied off the
phone; explicit authorization naming the APK's SHA-256; `adb install -r`
only, with no uninstall, downgrade or data clear. Stop if the signer
differs.

**Restoration.** Every setting is read and written down before it is
changed, and put back after its item. At the end: widgets removed, the QA
package uninstalled, the real app's version and update time confirmed
unchanged (except after P-16). No serial, account name or notification
text is recorded, and screenshots are cropped to NextRep.

**Suggested first session:** P-01, P-02 and P-03, about 35 minutes. It needs
no personal data and includes the only privacy check. The order of the rest
is in the
[runbook](PHASE_13I_PHYSICAL_RUNBOOK.md#10-recommended-order).

### 2.1 What each check needs (13I-B)

Every row is **NOT RUN** for the Open Water build. The Phase 13H phone
session tested the interactive build, and its results stay recorded
against that build only.

"QA package" is a separate app with its own name, signer and synthetic
data. "Candidate" says whether the row waits for the signed build.

| ID | Clause that requires it | Acceptance of NOT RUN | Candidate? | QA package enough? | Why, and safety |
|---|---|---|---|---|---|
| P-01 | spec § 9.1, § 9.3 RO1; 13E2 § 34.1 | owner, § 3 below | no | yes | placement doesn't depend on the signer |
| P-02 | spec § 6.10, § 9.3 RO1, T7 | owner, § 3 | no | yes | new in v1.4.0 |
| P-03 | spec § 9.1, § 9.3 RO5 | owner, § 3 | no | yes | privacy: see § 3 for why this is the one to run |
| P-04 | RO9, U-2 | widgets: owner, § 3; app: no clause | no | yes | restore TalkBack afterwards |
| P-05 | U-1 | no clause; precedent for v1.3.0 only | no | yes | media sound |
| P-06 | RC-36 | no clause | no | yes | four display settings, each restored |
| P-07 | RC-37 | no clause | no | yes, for behaviour | Usage Access is granted per package, so the real app's own grant isn't tested |
| P-08 | (a) Q15 in part; (b) J1–J5 and 13H-13A-01, not mandatory | (a) owner, § 3; (b) not needed | no | yes | battery mode of the QA package only |
| P-09 | RO8 | owner, § 3 | no | yes | one reboot; the owner's other apps restart too |
| P-10 | none mandatory | not needed | no | yes, minified | synthetic data |
| P-11 | RO8 / Q15 | owner, § 3 | no | yes | none |
| P-12 | M10 | not needed | no | yes | the owner's M10 approval doesn't make this PASS |
| P-13 | 13H-12I-05, U-4 | no clause | no | yes | media volume restored |
| P-14 | none mandatory | not needed | no | yes | vibration setting restored |
| P-15 | RC-31 | no clause | **yes** for the release row; a QA run is information only | no | reads no personal data |
| P-16 | RC-27 to RC-30, WF-A12 [device] | no clause | **yes** | **no**: it needs the real package name and signer, but not the owner's own installation (§ 4) | on the owner's phone it changes their data from schema 7 to 8, one way |

## 3. Which clause governs the phone checks (F3)

**Settled on 30 December 2026.** The owner approved this reading:

> The outstanding physical requirements remain tracked. For read-only widget
> requirements where the governing specification explicitly permits owner
> acceptance of NOT RUN, an individual recorded acceptance at Gate 13I may
> discharge that requirement.

It is not a waiver. Five things stay separate:

| | State |
|---|---|
| Which clause governs (F3) | **settled**: the reading above |
| The documents agree with it | **done** in this correction cycle |
| Phone checks actually run on this build | **none** |
| Individual acceptances of NOT RUN | **none** |
| Ready for production | **no** |

A check without an acceptance clause stays mandatory if its own requirement
says so. No wording was changed to make a check optional. How the reading
was reached:

| Clause | What it says | Date |
|---|---|---|
| ANDROID_WIDGET_SPEC § 9.1 | Q13's OxygenOS lock-screen check is **required before interactive logging ships**. "Every other physical item (RO1 and RO5 on OxygenOS, Q5, Q8 and Q15 on the phone, …, TalkBack, …) needs either that run or the owner's explicit acceptance of NOT RUN at Gate 13I" | 13E1 review |
| § 9.3 verdict | a physical item still NOT RUN at 13I is listed as NOT RUN, "and the owner either authorizes it or explicitly accepts it at Gate 13I" | 13E1 |
| § 9.4 | applies to **interactive** logging only. "Open Water" is qualified by § 9.3 plus T7 (§ 6.10) | 13E1 |
| PHASE_13E2 § 34.1, item 4 | "every outstanding requirement is retained … Still NOT RUN and **still required before a release carries the widget**": placement, resize, launcher, lock screen and hub, force-stop, reboot, TalkBack, device transfer | owner decision, 9 December 2026 |
| V1_4_ROADMAP 13I | physical results are "reported as run or NOT RUN, never inferred"; the signed in-place upgrade needs explicit owner authorization | 13A, updated |
| RELEASE_CHECKLIST | phone rows are listed unticked, with no rule for leaving one unticked | 13E2, 13E3 |

Each check falls in one of these groups:

| Group | Checks |
|---|---|
| A. Emulator evidence is enough by the clause | RO2, RO3, RO4, RO6, RO7, T7 |
| B. Phone run, or explicit acceptance of NOT RUN | RO1, RO5, RO8, RO9 and Q15's shared half on OxygenOS: P-01 to P-03, P-04's widget part, P-08's widget part, P-09, P-11 |
| C. Phone run with no acceptance clause | P-04's app part (U-2), P-05, P-06, P-07, P-13, P-15: leaving one unrun would be a recorded deviation |
| D. Needs the signed candidate | P-15, P-16 |
| E. Needs the real package | P-16 |
| F. Not mandatory | P-08's reminder part, P-10, P-12, P-14 |
| G. No longer applicable | Q5, Q8 and the interactive half of Q13 and Q15 |

**The conflict.** § 9.1 and § 9.3 allow the owner to accept NOT RUN. § 34.1
is later, is an owner decision, and says "still required before a release".

**The approved interpretation.** Read them together: § 34.1 says nobody may
treat the checks as waived, and § 9.1 and § 9.3 say what discharges them,
a run or the owner's explicit acceptance, **item by item**, at Gate 13I.
On that reading nothing is waived today, and silence never counts as
acceptance.

**One exception we recommend not accepting: P-03**, the lock-screen and hub
check. It is the only privacy check in the group, takes about 10 minutes,
and Phase 13H's PASS was for a different widget build. Until it is run, the
physical privacy of Open Water is **NOT RUN**.

**Still needed from the owner, one check at a time, at or before Gate 13I:**
authorize the run, or record an acceptance where the table below allows one.

### 3.1 The read-only widget checks, one by one

All are mandatory and **NOT RUN** for this build. "New evidence" is needed
for every row: the 13H phone session tested another build. A QA package is a
separate app with synthetic data. None of these rows needs the owner's own
installation.

| Requirement | Clause | May NOT RUN be accepted? | QA package enough? | Signed candidate also needed? |
|---|---|---|---|---|
| Arc Progress: placement and resize (P-01) | spec § 9.3 RO1; 13E2 § 34.1 item 4 | yes, § 9.1 | yes | on emulators: step K |
| NextRep Water: placement and resize (P-02) | spec § 6.10, § 9.3 RO1 | yes, § 9.1 | yes | on emulators: step K |
| Open Water: button and body taps, cold and warm (P-02) | spec § 6.10, T7, C5 (RO1) | yes, § 9.1 | yes | on emulators: step K |
| Lock screen and hub never offer either widget (P-03) | spec § 9.1, § 9.3 RO5, T11 | yes, § 9.1. **We recommend running it before publication instead** | yes | no: the manifest entry is the same |
| TalkBack on both widgets (P-04) | spec § 9.1, § 9.3 RO9 | yes, § 9.1, for the widgets. The app's own screens (U-2) have no such clause | yes | no |
| Midnight (P-09) | spec § 9.3 RO8, A17 | yes, § 9.1 | yes | no |
| Reboot (P-09) | spec § 9.3 RO1, RO8; 13E2 § 34.1 item 4 | yes, § 9.1 | yes | on emulators: step K |
| Force stop (P-09) | spec § 6.8; 13E2 § 34.1 item 4 | yes, § 9.1 | yes | on emulators: step K |
| Battery use (P-11) | spec § 9.3 RO8; Q15's shared half | yes, § 9.1 | yes | no |
| Backup and phone-to-phone transfer | spec § 9.3 RO6, A7; 13E2 § 34.1 item 4 | yes, § 9.1. A simulated transfer passes on an emulator | yes, with a second phone | on emulators: step K |

**Q13** as a gate for interactive logging doesn't apply: that feature isn't
in the app. The privacy it protected does, for both widgets, as RO5 and T11.

## 4. The signed upgrade: what is owed, and on whose phone (P-16)

Four different things were written as one before:

| | What | Mandatory? | State |
|---|---|---|---|
| **A** | Signed upgrade rehearsal: published v1.3.0 with synthetic data, then the signed v1.4.0 over it, **on disposable emulators** (step I) | **yes**: V1_4_ROADMAP 13I, RELEASE_CHECKLIST, 13H-RC-17 | **done**, 1 January 2027 (13I-D) |
| **B** | A signed upgrade **on a physical phone** | listed as mandatory, with a conflict: next table | NOT RUN |
| **C** | Using the owner's **own installation** for B | **no clause requires it**. It is a choice; v1.1 to v1.3 were done that way | not chosen |
| **D** | The owner's authorization before their own installation is changed | always, whatever B and C say | not given |

A doesn't need C, and passing A doesn't tick B.

| Source | What it says about B |
|---|---|
| 13H-RC-27 to RC-30 (13H matrix) | mandatory, "BLOCKING (13I)": phone identity, a backup first, `adb install -r` of the signed candidate, a real v7 to v8 migration "on owner data" |
| ANDROID_WIDGET_SPEC § 9.1 | names "the signed in-place upgrade in 13I" as release-stage phone evidence |
| WF-A12; PHASE_13F § 6.1 (WF-A12 [device]) | WF-A12 itself asks for a correct migration, on any device. 13F plans the rehearsal "then the physical OnePlus", separately authorized |
| V1_4_ROADMAP 13I | "Physical OnePlus signed in-place upgrade only after explicit owner authorization": a condition for doing it, not a statement that it may be skipped |
| RELEASE_CHECKLIST | the v1.4 sections list the rehearsal and no phone upgrade. The ticked phone upgrades belong to v1.1 to v1.3 |
| DIRECT_DISTRIBUTION | asks for no phone upgrade before publication |
| 13H-RC-31 | a smoke test of the signed build on a phone (P-15); it needs no upgrade of personal data |

**How we treat it: B stays mandatory and blocks the release**, because the
matrix says so and no clause allows NOT RUN to be accepted for it.

**B doesn't need the owner's phone.** A separate test phone with the
published v1.3.0, synthetic data and the signed candidate would cover RC-27
to RC-29, WF-A12 [device] and the migration itself. Only RC-30's words "on
owner data" would then be unmet.

**Open owner decision (REL-P16-CONFLICT), for Gate 13I:** run B on a separate
test phone and accept synthetic data for RC-30; run it on the owner's own
installation, with D; or record a deviation for not running it. Nothing is
authorized now.

The three ways side by side, what each settles and risks, and the steps:
[runbook § 9.2](PHASE_13I_PHYSICAL_RUNBOOK.md#92-p-16-what-the-owner-decides-rel-p16-conflict).

## 5. Gate 13I: what it needs

Gate 13I is the owner's final review and the permission to merge. **It is
pending. Nothing below is ticked by planning.**

| # | Needed | State on 2 January 2027 |
|---|---|---|
| 1 | every mandatory check passed, or settled in the way its clause allows | 15 phone rows not run; REL-OW-PHONE is FAIL |
| 2 | each acceptance of NOT RUN recorded by name | none recorded |
| 3 | each deviation reviewed and recorded | none recorded. One is now needed, or a correction: the [button's size](PHASE_13I_RISKS.md#open-water-is-drawn-smaller-than-48-dp-on-oxygenos-found-2-january-2027) |
| 4 | physical privacy settled (P-03) | PASS on 2 January 2027, waiting for review |
| 5 | REL-P16-CONFLICT answered | open |
| 6 | the candidate unchanged | yes: `d6d42118…6ce972`, checked today |
| 7 | no open data-loss or security defect | none known |
| 8 | release notes complete | limits accepted so far are in; whether the button's size belongs there is open |
| 9 | both CI jobs green on the exact final commit | checked for each pushed commit; the result is in the pull request |
| 10 | independent final review | not started |
| 11 | the owner's explicit permission to merge | not given |

**REL-P16-CONFLICT needs six answers:** which phone; made-up or the owner's
data; whether made-up data satisfies "on owner data"; whether the OnePlus
is required; for the owner's own app, the exact permission and the backup
steps; and what remains unproven.

**Also put to the owner at this gate**

| Question | Why |
|---|---|
| Is the simulated phone-to-phone transfer enough? | PHASE_13E2 § 34.1 lists device transfer as still required. Row A7 is PASS on an emulator's simulation; no check between two phones is planned, and no row blocks on it |
| May a fix found by a phone check wait for a later release? | any change to the app needs a new freeze, a new signed candidate and the affected checks again |

### 5.1 The merge, and the link to the signed file (REL-SOURCE-LINK)

The candidate was built from `5069ed4`. Later commits changed documents and
one test. Three identical builds of that source don't show what the *merged*
source builds. After the owner merges:

1. Write down the merge commit. It doesn't exist yet, and none is assumed.
2. Check that it follows `cf379c3`, or whatever `main` is by then, in the
   way the owner chose to merge.
3. The merged tree is the same as the reviewed head's tree.
4. Between `5069ed4` and the merge, nothing changed in `lib`, `android`,
   `ios`, `assets`, `pubspec.yaml`, `pubspec.lock` or `tool/release`.
5. Nothing else came in with the merge.
6. Both CI jobs are green on the merge commit.
7. **With its own permission:** a clean production build of the merge commit,
   in the signing checkout only, with `prepare_android_release.sh`.
8. Compare it with the candidate, byte for byte.
9. Check its signer.
10. Record commit, tree and checksum together. Only then is REL-SOURCE-LINK
    done.

**If anything differs: stop.** Keep the candidate and the other file. Find
the exact input or tool that changed. Publish neither. An independent review
then decides whether a new freeze and candidate are needed, and which checks
run again. The same version and the same signer don't replace the same bytes.

## 6. Gate P: publication

**Separate, and not authorized.** v1.3.0 stays the published release. An
earlier release's permission doesn't carry over.

### 6.1 Before

- [ ] Gate 13I passed; merged by the owner; CI green on the merge commit
- [ ] § 5.1 done: the merged source gives the same file
- [ ] Checksum, size, signer, package and version checked again
- [ ] Every phone row run, accepted by name, or a recorded deviation
- [ ] Release notes reviewed: the backup warning, every accepted limit, and
      **every check that wasn't run, named as not run** (13H-RC-40)
- [ ] Size and SHA-256 added to the notes (13H-RC-16)
- [ ] The path inside the APK reviewed (§ 6.4)
- [ ] The owner's explicit permission to publish

### 6.2 Publishing

As for v1.3.0 ([PHASE_12I.md § X](PHASE_12I.md#x-publication-outcome-gate-p),
[DIRECT_DISTRIBUTION.md](DIRECT_DISTRIBUTION.md)). None of this exists yet, a
draft included.

| | Must be exactly |
|---|---|
| Tag | `v1.4.0`, annotated "NextRep v1.4.0", on the merge commit |
| Release | "NextRep v1.4.0", first as a draft, then full and latest; never a pre-release |
| File 1 | `NextRep-v1.4.0-android.apk`, 69,149,453 bytes, SHA-256 `d6d42118673138f39d9f5422d7c1c8a24174258650e79fd258af844d4b6ce972` |
| File 2 | `NextRep-v1.4.0-android.apk.sha256` |
| Anything else attached | nothing |
| Text | `docs/releases/v1.4.0.md` without its status block; links point to the files at the tag; size and checksum added |

The draft's two files are downloaded and compared with the candidate before
it goes public.

### 6.3 After

- [ ] The release page opens without signing in, with exactly the two files
- [ ] The public download has the same checksum, signer, package and version
- [ ] `releases/latest` answers `v1.4.0`
- [ ] **Check for updates** in a published v1.3.0 offers v1.4.0, and v1.4.0
      says it is the latest. Android 7.0 can still fail, as the notes say
- [ ] README, DIRECT_DISTRIBUTION, CHANGELOG, PRIVACY and PROJECT_STATE name
      v1.4.0 as published, schema 8 and backup format 5, in a separate pull
      request. Until then they name v1.3.0

### 6.4 For the owner to review: a path inside the APK

The compiled code contains the path of one generated file on the signing
Mac. That path includes the Mac's user-folder name.

| | |
|---|---|
| New? | no; the published v1.3.0 has it too |
| A key, password or token? | no |
| Who can see it | anyone who takes the APK apart |
| Can it be removed from this file? | no. It needs another build setup, a new candidate and new checks |
| Same file again? | proven three times, always in the same folder. In another folder the bytes would differ; that isn't claimed |
| State | **open. The owner hasn't accepted it for v1.4.0** |

**What we recommend:** accept it for v1.4.0, as it reveals no secret and is
already public in v1.3.0, and plan a neutral build folder for a later
release.
