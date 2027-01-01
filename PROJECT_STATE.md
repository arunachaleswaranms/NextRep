# PROJECT_STATE

_Last updated: 2027-01-02 (Phase 13I phone session A done on PR #44, draft, unmerged, for independent review: with a separate test app and made-up data on the owner's OnePlus, P-01 (Arc Progress) and P-03 (locked phone) passed; P-02 (NextRep Water) changed no record by any tap but **failed on size**: OxygenOS draws "Open Water" 45.7 and 42.9 dp high in two of four sizes, below 48 dp, and the owner decides ([docs/PHASE_13I_QUALIFICATION.md § 18](docs/PHASE_13I_QUALIFICATION.md#18-session-a-on-the-phone-2-january-2027)); 13I-E planning accepted; the test app removed, the owner's NextRep untouched, the signed candidate unchanged; 23 rows still block the release; sessions B, C and D, Gate 13I and Gate P open). Before that, 2027-01-01 (Phase 13I checkpoints 13I-C and 13I-D accepted; 13I-E planned only on PR #44, draft, unmerged: the phone checks P-01 to P-16 are written down in [docs/PHASE_13I_PHYSICAL_RUNBOOK.md](docs/PHASE_13I_PHYSICAL_RUNBOOK.md) and **none is run or authorized**; Focus Guard's late background check accepted as a documented limitation and added to the release notes; Gate 13I and Gate P steps prepared, both pending; the signed candidate unchanged, not published; 26 rows still block the release). Before that, the same day (Phase 13I checkpoint 13I-D done on PR #44, since accepted: the published v1.3.0 updated in place by the signed v1.4.0 on six Android emulators with made-up data, schema 7 to 8, every row kept, backups of formats 1 to 5 checked, v1.3.0 refuses format 5 unchanged ([docs/PHASE_13I_QUALIFICATION.md § 16](docs/PHASE_13I_QUALIFICATION.md#16-checkpoint-13i-d-the-signed-upgrade-1-january-2027)); 13I-C accepted and closed: one unreliable test corrected, a third clean build byte-identical; the update check on Android 7.0 accepted as a documented limitation; 26 rows still block the release; no phone, merge, tag or publication). Before that, the same day (Phase 13I checkpoint 13I-C done on PR #44, draft, unmerged, for independent review: version `1.4.0+5`, A11Y-1 correction accepted, Journey's switch label corrected at 2× text, a production-signed local candidate from `5069ed4`, two clean builds byte-identical, tried on six Android emulators ([docs/PHASE_13I_CANDIDATE.md](docs/PHASE_13I_CANDIDATE.md)); one open finding, "Check for updates" fails on Android 7.0 because of GitHub's new certificate; not published; the signed upgrade (13I-D), phone checks, Gate 13I and Gate P open; nothing published, production release not ready). Before that, 2026-12-31 (Phase 13I on PR #44, draft, unmerged: checkpoint 13I-B accepted by the owner with corrections B-F1 to B-F4; the accessibility error A11Y-1 explained as a Flutter 3.47 defect ([flutter#195316](https://github.com/flutter/flutter/issues/195316)), present in v1.3.0 too, and no longer set off by NextRep, whose hidden Journey isn't built again when only the height changes ([docs/PHASE_13I_RISKS.md](docs/PHASE_13I_RISKS.md)); REL-DRAFT-REMINDER deferred by the owner; phone checks and the signed upgrade on a phone deferred again, none waived; for independent verification; version still `1.3.0+4`, nothing signed or published, production release not ready; checkpoint 13I-C not authorized). Before that, 2026-12-30 (Phase 13I checkpoint 13I-B on PR #44, draft, unmerged, corrected after its review: Open Water never discards unsaved input (B-F1), a current release matrix (B-F2, [docs/PHASE_13I_RELEASE_MATRIX.md](docs/PHASE_13I_RELEASE_MATRIX.md)), reminder wording and R-W6's limits accepted (B-F3), Arc Progress's picker preview (B-F4); the interactive widget replaced by "Open Water", which only opens Today at the Water card; reminders re-planned schedule-first (R-W6); H5 and R-W11 owner-accepted limitations; Minimum Day wording; qualified on emulators, no phone, for independent verification in [docs/PHASE_13I_QUALIFICATION.md](docs/PHASE_13I_QUALIFICATION.md); version still `1.3.0+4`, nothing signed or published, production release not ready). Before that, 2026-12-28 (Phase 13I checkpoint 13I-A: PR #43 is merged as `cf379c3`; release applicability, the "Open Water" proposal, the owner-decision register and the H5, R-W6 and R-W11 investigations are ready for review in [docs/PHASE_13I.md](docs/PHASE_13I.md); nothing implemented, version still `1.3.0+4`, nothing signed, production release not ready). Before that, 2026-12-28 (Phase 13H final targeted corrections H4, F6 and F7 applied on PR #43, PR then open and unmerged: H4 closed by the shared adaptive time picker, F6 and F7 closed by qualification with no production clock change, H5 deferred to Gate 13I, live picker configuration an owner-accepted limitation; RR16 availability still FAIL; production release not ready). Before that, 2026-12-27 (Phase 13H final targeted corrections H1–H3 applied on PR #43, PR open and unmerged: H1 and H2 closed by an adaptive bedtime picker, H3 closed by re-reading the time zone on every clock reading; RR16 availability still FAIL; interactive inclusion requires every mandatory interactive criterion; production release not ready). Before that, 2026-12-25 (Phase 13H independent review corrections F1–F5 applied on PR #43: F1 and F2 partly closed, F3–F5 closed). Before that, 2026-12-24 (Phase 13H qualified for Gate 13H, PR open and unmerged: see the Phase 13H section; physical OnePlus session on an isolated QA package on 24 Dec: Q13 PASS). Before that, 2026-12-23 (Phase 13G merged: PR #42 squash-merged as `732c8fd` on 23 Dec 2026 14:34:59 UTC after the owner's merge following independent technical verification; final PR-head CI 50205266559 on `84fc720` and post-merge CI 51357584092 green, both jobs; merged tree `36a2b2a` identical to the PR head; Phase 13H, integration, accessibility, reliability and regression hardening, authorized by the owner and in progress on `phase/13h-v1.4-integration-hardening`. Before it: Phase 13G independent review corrections F1–F3 applied on PR #42: the Weekly Review row's spoken label names the week, the WF-A1–WF-A21 traceability matrix, the requested visual evidence; merge approval held for re-verification and the owner's Gate 13G approval. Before it: Phase 13F merged: PR #41 squash-merged as `dee43a2` on 13 Dec 2026 after the owner's merge, final PR-head CI 49079194354 on `0ee06f5` and post-merge CI 49099110088 green, both jobs, merged tree identical to the PR head (`8ff84cb`); Phase 13G, the Weekly Focus UI, implemented and verified on `phase/13g-v1.4-weekly-focus-ui`, PR open for independent technical verification and owner copy approval. Before it: Phase 13E3 merged: PR #40 squash-merged as `643f9cc` on 13 Dec 2026 after the owner's approval for merge, final PR-head CI 49068049140 on `68f52ea` and post-merge CI 49071039025 green, both jobs, merged tree identical to the PR head; Phase 13F, Weekly Focus persistence (schema v8, backup format 5, no UI), implemented and verified on `phase/13f-v1.4-weekly-focus-persistence`; independent review corrections F1–F2 done; PR #41 open for re-verification and owner merge. Before it: Phase 13E3, the interactive Quick Hydration widget, implemented and qualified on emulators; the independent review's corrections F1–F5 and R-W6 done on the same PR; the final review's F1-R concern disproven by tests with no production change; Gate 13E3 approved by the owner for development on 12 Dec 2026 after the final independent technical review of head `78523ea`, with Weekly Focus included in v1.4.0 (E3-G11). Before it: Phase 13E2 merged: PR #39 squash-merged as `576a3eb` on 11 Dec 2026 after its final independent review, final PR-head CI 48254469719 and post-merge CI 48790750310 green, both jobs; Gate 13E2 approved with Option A for E2-G2; Phase 13E3, the interactive Quick Hydration widget, authorized by the owner and in progress on `phase/13e3-v1.4-quick-hydration-widget`). **Latest published release: v1.3.0** (tag
`v1.3.0` on `bba684b`, PR #32), published 30 November 2026 as
[NextRep v1.3.0](https://github.com/arunachaleswaranms/NextRep/releases/tag/v1.3.0);
v1.2.0, v1.1.0 and v1.0.0 before it. The v1.2 roadmap (Phases 11A–11F,
PRs #15–#20), the v1.2.0 publication record (PR #21), the v1.3 roadmap
(Phases 12A–12I, PRs #22–#32) and the v1.3.0 post-publication records
(PR #33) are merged. `main` is `732c8fd`, version `1.3.0+4`. Phase 12I
qualified the release (Gate I **approved with documented deferrals**, 30
Nov 2026; TalkBack U-1 / U-2 waived for v1.3.0, not passed). After the
merge, the owner separately authorized Gate P, which was executed and
verified the same day: the merged `main` rebuilt byte-identical to the
qualified candidate and was published with it. **Phase 13A (v1.4.0
planning) is merged** (PR #34, `751df2f`, 4 Dec 2026; post-merge CI
47406495451 green, both jobs) after its independent review (F1–F4
corrected at specification level) and re-review. **Gate 13A** is a
planning approval: the owner authorized **Phase 13B** (design system
and shared UI foundations) only. **Phase 13B is merged** (PR #35,
`7ae4b6c`, 5 Dec 2026; post-merge CI 47502256060 green, both jobs)
after its independent review (F1 and F2 accepted). The owner authorized
**Phase 13E1** (widget feasibility probe). **Phase 13E1 is merged**
(PR #36, `cec64f4`, 6 Dec 2026; PR-head CI 47614275461 and post-merge
CI 47622871638 green, both jobs) after its independent review, re-review
and the targeted Q4 re-probe: Arc Progress **GO** for 13E2, Quick
Hydration **GO** for 13E3 on spec revision 5. These are feasibility
verdicts, not qualification. **Phase 13C is merged** (PR #37, `a2ec699`,
8 Dec 2026; final PR-head CI 47871851491 and post-merge CI 47965442297
green, both jobs): the owner verified it ("Verified, merged, next."),
accepting Gate 13C as a whole (decisions not individually stated;
persistent completion Undo kept) and authorizing **Phase 13D** (Settings,
contextual help and Focus Guard experience) only. **Phase 13D is
merged** (PR #38, `aaf2d7d`, 8 Dec 2026; final PR-head CI 47996186646 and
post-merge CI 48002916524 green, both jobs) after its final independent
review: the owner accepted it as a whole and authorized **Phase 13E2**
(the read-only Arc Progress widget) only. **Gate 13E2 is approved**
(9 Dec 2026, E2-G1–E2-G11, Option A for E2-G2), including E2-G11
(authorization to begin Phase 13E3). **Phase 13E2 is merged** (PR #39,
`576a3eb`, 11 Dec 2026; final PR-head CI 48254469719 on `3a29176` and
post-merge CI 48790750310 green, both jobs) after its final independent
review, and the owner authorized **Phase 13E3** (the interactive Quick
Hydration widget). **Gate 13E3 is approved** (12 Dec 2026, E3-G1–E3-G12;
Weekly Focus in v1.4.0, E3-G11; R-W6 open for 13I). **Phase 13E3 is
merged** (PR #40, `643f9cc`, 13 Dec 2026; final PR-head CI 49068049140 on
`68f52ea` and post-merge CI 49071039025 green, both jobs) after its
independent repository verification, and the owner authorized **Phase
13F** (Weekly Focus persistence) strictly within the approved
specification. **Phase 13F is merged** (PR #41, `dee43a2`, 13 Dec 2026;
final PR-head CI 49079194354 on `0ee06f5` and post-merge CI 49099110088
green, both jobs; merged tree `8ff84cb` identical to the PR head) after
its independent review corrections F1–F2, and the owner authorized
**Phase 13G** (Weekly Focus UI) strictly within the approved v1.4.0
specifications. **Phase 13G is merged** (PR #42, `732c8fd`, 23 Dec 2026;
final PR-head CI 50205266559 on `84fc720` and post-merge CI 51357584092
green, both jobs; merged tree `36a2b2a` identical to the PR head): the
owner merged it after independent technical verification. The owner's
merge is recorded; the individual Gate 13G decisions (the copy, I1–I8,
G13G-1) were not separately stated and are not recorded as approved.
The owner authorized **Phase 13H** (v1.4.0 integration, accessibility,
reliability and regression hardening) for automated tests, disposable
emulators and iOS simulators, and for physical OnePlus accessibility and
UI testing, physical widget launcher, lock-screen and privacy testing,
and physical performance, battery-management and reliability testing.
Physical audio, headphone and vibration testing, production signing, the
signed upgrade rehearsal, a physical signed in-place upgrade, a version
bump, destructive testing on personal data, publication and Phase 13I
were **not** authorized then. The owner has since merged PR #43, selected
the "Open Water" fallback instead of interactive logging, and authorized
**Phase 13I checkpoints 13I-A and 13I-B**, since accepted, and the A11Y-1
investigation before signing, since accepted, and checkpoint 13I-C: the
version `1.4.0+5`, a signed candidate and its emulator checks, since
accepted, and checkpoint 13I-D: the signed upgrade on emulators, since
accepted, and the planning of 13I-E, since accepted, and phone session A (P-01 to P-03) with a test app. A phone upgrade, other phone testing and
publication each wait for the owner.
v1.4.0 is not published._

| | |
|---|---|
| PUBLISHED | **v1.3.0 (4)**: [GitHub Release](https://github.com/arunachaleswaranms/NextRep/releases/tag/v1.3.0) (release id `463640175`), published 2026-11-30 16:47:50 UTC, full (not draft or prerelease), latest; tag `v1.3.0` → `bba684b`; signed APK 68,142,073 bytes, SHA-256 `a706759703f8894c2ef33772bb7d48a04e23fb0685b0e0639ffce8997754ec7f`, the same as the qualified candidate. v1.2.0 (3), v1.1.0 (2) and v1.0.0 (1) before it |
| PUBLICATION VERIFIED (v1.3.0) | **Gate P approved, executed and verified** (30 Nov 2026): post-merge CI green (both jobs); merged-`main` signed rebuild byte-identical; draft assets audited; public unauthenticated download byte-identical, checksum OK, signer `65b70cd0…f0ba`, the same 7 permissions and 19 components; `releases/latest` → `v1.3.0` with exactly the two assets. See [docs/PHASE_12I.md § X](docs/PHASE_12I.md#x-publication-outcome-gate-p) |
| RELEASE PAGE (v1.3.0) | The in-page link `#updating-from-v120` doesn't scroll: GitHub gives Release headings no ids. Cosmetic; a fix needs an authorized Release-body edit. [§ X6](docs/PHASE_12I.md#x6-release-page-anchor-updating-from-v120) |
| PUBLICATION VERIFIED (v1.2.0) | Public download byte-identical to the qualified candidate, checksum OK, signer `65b70cd0…f0ba`; `releases/latest` API → `v1.2.0` with both assets (18 Oct 2026). See [docs/PHASE_11F.md](docs/PHASE_11F.md#aj-publication-outcome-gate-d) |
| ANDROID PHYSICAL (v1.2.0) | **PASS** (17–18 Oct 2026, owner-authorized): the official v1.1.0 on the OnePlus CPH2707 updated in place by the signed candidate (the same bytes as the published APK); real v5 → v6, all user data preserved; Hydration Coach, Focus Guard, notifications, update check and format-3 backup qualified; settings restored. v1.2.0 stayed installed until the Phase 12I upgrade to the v1.3.0 candidate |
| ANDROID PHYSICAL (v1.3.0) | **PASS for the items run; TalkBack U-1 / U-2 NOT RUN, waived for v1.3.0** (on the candidate, byte-identical to the published APK; 29–30 Nov 2026, owner-authorized; Gate I approved with documented deferrals on 30 Nov 2026): the official v1.2.0 on the OnePlus CPH2707 updated in place by the signed candidate `a7067597…54ec7f`; real v6 → v7, all user data preserved; sounds heard by the owner, display, Focus Guard, update check and a reboot qualified; settings restored. U-1 / U-2 not run (owner-elected deferral). The candidate stays installed. See [docs/PHASE_12I.md § V](docs/PHASE_12I.md#v-physical-oneplus-qualification-gate-i-execution) |
| POST-PUBLICATION UPDATE CHECK ON THE PHONE (v1.3.0) | **NOT RUN: optional post-publication phone update check** (not authorized) |
| POST-PUBLICATION UPDATE CHECK ON THE PHONE (v1.2.0) | **NOT RUN** by the qualification: authorized, but the phone wasn't reachable over wireless adb on 18 October. The owner later reported running it (owner-reported, not instrumented) |
| STORE SUBMISSION | **NOT APPLICABLE / NOT PLANNED** |

NextRep is distributed as a signed Android APK on GitHub Releases
([docs/DIRECT_DISTRIBUTION.md](docs/DIRECT_DISTRIBUTION.md)), for personal
use, friends and anyone who finds the public repository, and as source
under the MIT license. Google Play, the App Store and TestFlight are not
planned. TalkBack was deliberately deferred and doesn't block this model.

## Repo

- Remote: https://github.com/arunachaleswaranms/NextRep (public, MIT)
- `main`: `732c8fd` (squash merge of PR #42, Phase 13G, 23 December 2026
  14:34:59 UTC, final head `84fc720`, merged tree `36a2b2a` identical to
  it; final PR-head CI run
  [50205266559](https://github.com/arunachaleswaranms/NextRep/actions/runs/50205266559)
  and post-merge CI run
  [51357584092](https://github.com/arunachaleswaranms/NextRep/actions/runs/51357584092)
  green, both jobs), on top of `dee43a2` (squash merge of PR #41, Phase 13F, 13 December 2026
  10:36 UTC, final head `0ee06f5`, merged tree `8ff84cb` identical to it;
  final PR-head CI run
  [49079194354](https://github.com/arunachaleswaranms/NextRep/actions/runs/49079194354)
  and post-merge CI run
  [49099110088](https://github.com/arunachaleswaranms/NextRep/actions/runs/49099110088)
  green, both jobs), on top of `643f9cc` (squash merge of PR #40, Phase 13E3, 13 December 2026
  05:19 UTC, final head `68f52ea`, merged tree identical to it; final
  PR-head CI run
  [49068049140](https://github.com/arunachaleswaranms/NextRep/actions/runs/49068049140)
  and post-merge CI run
  [49071039025](https://github.com/arunachaleswaranms/NextRep/actions/runs/49071039025)
  green, both jobs), on top of `576a3eb` (squash merge of PR #39, Phase 13E2, 11 December 2026
  13:18 UTC, final head `3a29176`; final PR-head CI run
  [48254469719](https://github.com/arunachaleswaranms/NextRep/actions/runs/48254469719)
  and post-merge CI run
  [48790750310](https://github.com/arunachaleswaranms/NextRep/actions/runs/48790750310)
  green, both jobs), on top of `aaf2d7d` (squash merge of PR #38, Phase 13D, 8 December 2026
  06:31 UTC, reviewed head `5d4e54d`; final PR-head CI run
  [47996186646](https://github.com/arunachaleswaranms/NextRep/actions/runs/47996186646)
  and post-merge CI run
  [48002916524](https://github.com/arunachaleswaranms/NextRep/actions/runs/48002916524)
  green, both jobs), on top of `a2ec699` (squash merge of PR #37, Phase 13C, 8 December 2026
  01:46 UTC, reviewed head `3562c9b`; PR-head CI run
  [47871851491](https://github.com/arunachaleswaranms/NextRep/actions/runs/47871851491)
  and post-merge CI run
  [47965442297](https://github.com/arunachaleswaranms/NextRep/actions/runs/47965442297)
  green, both jobs), on top of `cec64f4` (squash merge of PR #36, Phase 13E1, 6 December
  2026 07:26 UTC, reviewed head `98838c9`; PR-head CI run
  [47614275461](https://github.com/arunachaleswaranms/NextRep/actions/runs/47614275461)
  and post-merge CI run
  [47622871638](https://github.com/arunachaleswaranms/NextRep/actions/runs/47622871638)
  green, both jobs), on top of `7ae4b6c` (squash merge of PR #35, Phase
  13B, 5 December 2026; post-merge CI run
  [47502256060](https://github.com/arunachaleswaranms/NextRep/actions/runs/47502256060)
  green, both jobs), on top of `751df2f` (squash merge of PR #34, Phase 13A, 4 December 2026
  19:16 UTC, reviewed head `7c4319d`; PR-head CI run
  [47397564557](https://github.com/arunachaleswaranms/NextRep/actions/runs/47397564557)
  and post-merge CI run
  [47406495451](https://github.com/arunachaleswaranms/NextRep/actions/runs/47406495451)
  green, both jobs), on top of `6cfec77` (squash merge of PR #33, the v1.3.0 post-publication
  records, 1 December 2026 02:06 UTC; post-merge CI run
  [46558508833](https://github.com/arunachaleswaranms/NextRep/actions/runs/46558508833)
  green, both jobs), on top of `bba684b` (squash merge of PR #32, Phase
  12I, 30 November 2026, final head `e3d1988`; PR-head CI run
  [46443814346](https://github.com/arunachaleswaranms/NextRep/actions/runs/46443814346)
  and post-merge CI run
  [46449901323](https://github.com/arunachaleswaranms/NextRep/actions/runs/46449901323)
  green, both jobs), on top of `138fc6f` (squash merge of PR #31, Phase
  12H, 25 November 2026, final head `6760290`; post-merge CI run
  [45535474488](https://github.com/arunachaleswaranms/NextRep/actions/runs/45535474488)
  green, both jobs), on top of `20712d2` (PR #30, Phase 12G, 24 November
  2026, final head `a1147a4`; post-merge CI run
  [45388828817](https://github.com/arunachaleswaranms/NextRep/actions/runs/45388828817)
  green, both jobs), `a9e5607` (PR #29, Phase 12F; CI run
  [45109820746](https://github.com/arunachaleswaranms/NextRep/actions/runs/45109820746)
  green, both jobs), `b751dff` (PR #28, Phase 12E2; CI run
  [45047072621](https://github.com/arunachaleswaranms/NextRep/actions/runs/45047072621)
  green, both jobs), on top of `dcde6b3` (PR #27, Phase 12D; CI run
  [44994020321](https://github.com/arunachaleswaranms/NextRep/actions/runs/44994020321)
  green), `fa5ad0f` (PR #26, Phase 12C), `f10fd75` (PR #25,
  Phase 12B), `7e5ece4` (PR #24,
  Phase 12E1), `933960c` (PR #23,
  the Phase 12A Addendum), `64d77e0` (PR #22, the Phase 12A plan),
  `28db2af` (PR #21, the v1.2.0 publication record) and `8ab0c43` (squash
  merge of PR #20, Phase 11F; CI run
  [39096524587](https://github.com/arunachaleswaranms/NextRep/actions/runs/39096524587)
  green, both jobs). Tags `v1.0.0` (`b3f9c5c`), `v1.1.0` (`7e563e2`),
  `v1.2.0` (`8ab0c43`) and `v1.3.0` (`bba684b`, annotated, object
  `e2a2442`). PRs #1–#20 are Phases 1–11F; #21 the publication
  record; #22 Phase 12A; #23 the Phase 12A Addendum; #24 Phase 12E1;
  #25 Phase 12B; #26 Phase 12C; #27 Phase 12D; #28 Phase 12E2; #29
  Phase 12F; #30 Phase 12G; #31 Phase 12H; #32 Phase 12I; #33 the v1.3.0
  post-publication records. #34 Phase 13A (merged
  4 Dec 2026 as `751df2f`; post-merge CI
  [47406495451](https://github.com/arunachaleswaranms/NextRep/actions/runs/47406495451)
  green, both jobs). #35 Phase 13B (merged 5 Dec 2026 09:03:35 UTC as
  `7ae4b6c`, reviewed head `bbf2039`, PR-head CI 47474189763 and
  post-merge CI
  [47502256060](https://github.com/arunachaleswaranms/NextRep/actions/runs/47502256060)
  green, both jobs). #36 Phase 13E1 (merged 6 Dec 2026 07:26:19 UTC as
  `cec64f4`, reviewed head `98838c9`, PR-head CI 47614275461 and
  post-merge CI
  [47622871638](https://github.com/arunachaleswaranms/NextRep/actions/runs/47622871638)
  green, both jobs). #37 Phase 13C (merged 8 Dec 2026 as `a2ec699`).
  #38 Phase 13D (merged 8 Dec 2026 as `aaf2d7d`). #39 Phase 13E2
  (merged 11 Dec 2026 13:18:38 UTC as `576a3eb`, reviewed implementation
  head `f1de0e4`, owner-approval head `3a29176`; final PR-head CI
  [48254469719](https://github.com/arunachaleswaranms/NextRep/actions/runs/48254469719)
  and post-merge CI
  [48790750310](https://github.com/arunachaleswaranms/NextRep/actions/runs/48790750310)
  green, both jobs). **`main` is now `732c8fd`.**

## Phase 13H (v1.4.0 integration, accessibility, reliability and regression hardening, PR open)

Branch `phase/13h-v1.4-integration-hardening` (worktree
`~/labs/NextRep-13H`) from `732c8fd`. Full record:
[docs/PHASE_13H.md](docs/PHASE_13H.md). **Not merged.** Authorized
scope: automated tests, disposable emulators, iOS simulators, and
physical OnePlus accessibility / UI, widget launcher / lock-screen /
privacy and performance / battery / reliability testing on an isolated
qualification package with synthetic data. Not authorized: physical
audio, headphones and vibration, production signing, the signed upgrade
rehearsal, a physical signed upgrade, a version bump, destructive testing
on personal data, publication, Phase 13I.

**Result (24 Dec 2026), for Gate 13H:** the v1.4 features qualified
together on a real database file and at midnight on every screen; every
screen and sheet swept for layout and accessibility; the owner's
landscape Journey decision (Option C) implemented; four sheet titles made
headings (13H-A11Y-2); the minified widgets qualified on emulators API
24, 26, 31, 34 and 36 (R-W11 measured on API 34) and under injected
faults on API 36 and 34; a dev-key v1.3.0 → v1.4 upgrade on an emulator;
the four stale iOS smokes refreshed (nine pass); component audit 22 / 4 /
7. Final counts: Flutter 3,789 (3,788 pass, 1 skipped finding test),
JVM 300. **Physical session (24 Dec, after the PR was opened, at the
owner's request)** on an isolated "NextRep QA" package on the OnePlus
(OxygenOS 16), the owner's own installation untouched: **Q13 PASS** (the
OxygenOS lock-screen widget picker doesn't offer NextRep; nothing on the
locked keyguard); widgets placed, every valid tap committed once (warm,
cold, burst, Restrict mode, cached, after a reboot), force-stop commits
0; reminders delivered and restored identically after a reboot; zero
network; cold launch 278 ms / hot 65 ms medians, 0 janky frames;
landscape Journey (Option C) confirmed on the phone. The owner declined
TalkBack and the large-text settings and skipped Focus Guard; those rows
stay NOT RUN.

**Independent review corrections F1–F5 (24–25 Dec 2026, same PR):**
authorized with the owner's decisions to accept the landscape Journey
Option C, shorten the bedtime picker heading, keep the Quick Hydration
fail-closed timeouts, defer every further physical check, finish the
emulator qualification and correct the evidence classifications
([PHASE_13H.md § 23](docs/PHASE_13H.md#23-independent-review-corrections-f1f5-2425-december-2026)).
F1 is partly closed: the heading is now "Last night's bedtime" and the
overlap is gone in every required configuration except 800 × 360 at
2×; 13H-A11Y-3 (568 × 320 action row clipped) is a new, pre-existing
finding. F2 is partly closed: 100 valid cold commands committed once up
to host load 32 with the timeouts unchanged, but the seven historical
refusals stand, so integrity is PASS and availability FAIL (carried to
Gate 13I). F3 ran the remaining emulator rows on the R8 and fault
builds (API 24–36) and found 13H-TZ-1 (API 24: a live process keeps its
start-up time zone). F4 corrected the verdicts (matrix 252 → 254 rows, 70 changed: PASS 122 → 157, FAIL 1 → 6, NOT RUN 79 → 57, INCONCLUSIVE 30 → 16, OWNER DECISION 17 → 15). F5
applied the inclusion wording below.

**Final targeted corrections H4, F6 and F7 (27–28 Dec 2026, same PR):**
authorized by the owner for these findings only. Physical testing stays
deferred
([PHASE_13H.md § 25](docs/PHASE_13H.md#25-final-targeted-corrections-h4-f6-and-f7-2728-december-2026)).

- **H4 (13H-A11Y-4): CLOSED.** The habit editor, habit setup, Reminders
  and Active hours now open the shared adaptive picker. At 568 × 320 with
  1×, 1.3× and 2× text, its actions and fields can be tapped, and nothing
  is written before Save. This was checked by widget tests and 10 killed
  mutants, and on the final R8 build on API 24 and API 36. The picker now
  measures the window it opens in. As a result, 393 dp phones and the
  iPhone 17 open the compact picker in portrait, an open owner question
  (13H-PICK-PORTRAIT).
- **Live picker configuration:** OWNER ACCEPTED LIMITATION (the mode is
  chosen when the picker opens).
- **F6: CLOSED.** `tzset` is part of bionic's stable interface from
  Android 7.0, for every shipped ABI. The device test passes on API 24,
  25, 26, 34 and 36 and on the iOS simulator. If the symbol were missing,
  the clock would fall back to the v1.3.0 behaviour (documented as not
  fail-closed). Any other error is refused before a write.
- **F7: CLOSED.** The refresh adds 16–22 ns to a clock read on API 24,
  25 and 36. That is at most about 0.15 µs per operation, and cold start
  moves within its spread. No timeout changed.
- **H5 (13H-REM-1): DEFERRED TO GATE 13I.** R-W6 and R-W11 are carried
  to Gate 13I.
- **Matrix:** 256 → 260 rows (13H-PICK-LIVE, 13H-PICK-PORTRAIT, 13H-F6,
  13H-F7). PASS 160 → 163, FAIL 4 → 3 (RR16, F3, F5), OWNER DECISION
  16 → 18.
- **Tests:** Flutter 3,940, dedicated 13H 340, 13G 149, JVM 300, iOS
  smokes 9.

**Final targeted corrections H1–H3 (27 Dec 2026, same PR):** authorized
by the owner for three findings only. Physical testing stays deferred,
and R-W6 and R-W11 are carried to Gate 13I
([PHASE_13H.md § 24](docs/PHASE_13H.md#24-final-targeted-corrections-h1h3-27-december-2026)).

- **H1 (13H-A11Y-1) and H2 (13H-A11Y-3): CLOSED.** The bedtime picker
  keeps Material's dial where its header holds the controls and the
  measured heading. Everywhere else, including 800 × 360 at 2× and
  568 × 320, it opens a compact numeric picker. The heading, fields and
  actions stay reachable, with the keyboard up too. This was checked on
  every layout and text size, on the API 24 and API 36 emulators, and by
  15 killed mutants.
- **H3 (13H-TZ-1): CLOSED.** On Android 7.0/7.1 the C library loaded the
  time zone once per process. After a live zone change, Today, habit
  writes, widget tokens and reminder plans used the old zone, and on API
  24/25 writes landed on the wrong date. `SystemClock.now()` now calls
  `tzset()` first. Stale taps are refused, and writes, widgets, the week
  and reminders follow the device. This was verified on the final R8 build
  on API 24, 25, 26, 34 and 36 and on the iOS simulator.
- **New findings for the owner:** 13H-A11Y-4 (Material's picker on four
  other screens has the 568 × 320 defect) and 13H-REM-1 (reminders follow
  a zone change at the next launch or resume, pre-existing).
- **Matrix:** 254 → 256 rows (13H-A11Y-4 and 13H-REM-1 added), 21
  changed. PASS 157 → 160, FAIL 6 → 4 (RR16, F3, F5, 13H-A11Y-4), OWNER
  DECISION 15 → 16.

**Interactive widget inclusion:** All mandatory interactive release
criteria must be satisfied. Only requirements explicitly eligible for
owner acceptance as NOT RUN may be deferred through that documented
mechanism. Remaining mandatory failures or incomplete qualification
prevent interactive production inclusion. Q13's pass on the OxygenOS
phone is QA-package evidence, not release readiness. No fallback has
been selected or implemented. Owner decisions still open:
13H-PICK-PORTRAIT, 13H-W-1 (availability), 13H-REM-1 (H5, Gate 13I),
whether the owner-deferred physical rows may be accepted as NOT RUN,
the pending Gate 13G copy and other recorded decisions; R-W6 and R-W11
at Gate 13I. Production release not ready
([PHASE_13H.md § 21–§ 25](docs/PHASE_13H.md#22-gate-13h-verdicts-and-owner-decisions)).

## Phase 13G (v1.4.0 Weekly Focus UI, merged)

Branch `phase/13g-v1.4-weekly-focus-ui` (worktree `~/labs/NextRep-13G`)
from `dee43a2`. Full record: [docs/PHASE_13G.md](docs/PHASE_13G.md).
**Merged:** PR #42 squash-merged as `732c8fd` (23 Dec 2026 14:34:59 UTC)
by the owner after independent technical verification; final PR-head CI
[50205266559](https://github.com/arunachaleswaranms/NextRep/actions/runs/50205266559)
on `84fc720` and post-merge CI
[51357584092](https://github.com/arunachaleswaranms/NextRep/actions/runs/51357584092)
green, both jobs ("Format, analyze and test", "Android builds and
permission audit"); `732c8fd^{tree}` = `84fc720^{tree}` = `36a2b2a`,
verified before Phase 13H began
([docs/PHASE_13H.md § 1](docs/PHASE_13H.md#1-owner-authorization-and-verified-baseline)).
The individual Gate 13G decisions (the copy, I1–I8, G13G-1) were not
separately stated by the owner and are not recorded here as approved.
As written before the merge: the independent verification at `898aebc`
accepted the architecture, security boundaries, 13F integration, CI
timeout and CI run 50128984559, and held merge approval for corrections
F1–F3, now applied ([§ 9](docs/PHASE_13G.md#9-independent-review-corrections-gate-13g-f1f3));
it waits for re-verification and the owner's Gate 13G approval. Scope: the roadmap's 13G, strictly
within [WEEKLY_FOCUS_SPEC.md](docs/WEEKLY_FOCUS_SPEC.md) §§ 7–8 on the
merged 13F persistence.

- **Built:**
  - Today: the focus row directly below the This week line; a "FOCUS" text chip on the focus habit's card; the paused card's read-only "Week N focus: X";
  - the picker sheet: a draft until Save focus / Clear focus, the suggestion from the last complete week's Room to grow (labelled, never selected), the 13D save-sheet protections, copy for every blocker;
  - the Weekly Review row with the review's own tally, editable only in the active Arc's current week.
- **No change to:** version `1.3.0+4`, schema v8, backup format 5, the 13F service and evidence guard (F1 kept: the clock is read inside the transaction), dependencies, the 22 components, 4 exported, 7 permissions, both widgets, Focus Guard, hydration, notifications, sounds, R-W6, R-W11. No new persistent state; no focus-aware headline.
- **Review corrections (18 Dec 2026):** F1 — the Weekly Review row's spoken label now names the week, the habit, "turned off today", the tally and whether today is counted (6 regression tests, failing before and passing after); F2 — the full WF-A1–WF-A21 matrix, inherited 13F and new 13G evidence separated; F3 — the nine requested screenshots (emulator, synthetic data; high contrast by a rendering harness, NOT RUN on the emulator), outside the repository in `~/nextrep-qualification/13g/f3/`.
- **Evidence:** 149 new tests (suggestion, picker sheet, whole-app Today/Review over Drift, 7-layout and accessibility sweep), added to CI; viewing writes nothing and a focus write touches only `weekly_focus` (table snapshots); stale requests across midnight, a clock change and a restore write nothing; 18 mutation probes (15 caught, 1 redundant inner layer, 2 equivalent); screenshots on a disposable API 36 AVD with synthetic data.
- **Tests:** Flutter **3,593** (from 3,444: +149, 0 removed; from `898aebc`'s 3,587: +6, 1 retitled), JVM **300**. Format, analyze, the debug and release (R8) builds, the component audit and the iOS simulator build are clean. Two existing tests scroll to a button the new row moved below the fold (no assertion changed).
- **For Gate 13G:** the copy ([§ 6](docs/PHASE_13G.md#6-copy-for-owner-approval)) and the interpretations I1–I8 ([§ 3](docs/PHASE_13G.md#3-interpretations-for-gate-13g)), including G13G-1 (a choose row in the Review's current week; the reviewer recommends Option A, not yet approved by the owner).
- **Not run (out of scope):** physical devices, TalkBack and a hardware keyboard on a device (13H); the release candidate, version bump, signing and publication (13I).

## Phase 13F (v1.4.0 Weekly Focus persistence, merged)

Branch `phase/13f-v1.4-weekly-focus-persistence` (worktree
`~/labs/NextRep-13F`) from `643f9cc`. Full record:
[docs/PHASE_13F.md](docs/PHASE_13F.md). **Merged:** PR #41 squash-merged
as `dee43a2` (13 Dec 2026 10:36 UTC) after the independent review's
corrections F1–F2; final PR-head CI
[49079194354](https://github.com/arunachaleswaranms/NextRep/actions/runs/49079194354)
on `0ee06f5` and post-merge CI
[49099110088](https://github.com/arunachaleswaranms/NextRep/actions/runs/49099110088)
green, both jobs ("Format, analyze and test", "Android builds and
permission audit"); `dee43a2^{tree}` = `0ee06f5^{tree}` = `8ff84cb`,
verified before Phase 13G began. Scope: the roadmap's 13F,
strictly within [WEEKLY_FOCUS_SPEC.md](docs/WEEKLY_FOCUS_SPEC.md) §§ 6,
9 and 10.

- **Built:**
  - schema **v8**: one additive table, `weekly_focus`, with cleared rows; one transactional v7 → v8 step;
  - the Weekly Focus rules, repository and service: current week only, with the evidence guard WF-7 (a)–(d), and no UI;
  - backup format **5**: write 5, read 1–5, with the structural validator rules;
  - Focus Guard's native schema gate, 7 → 8.
- **No change to:** version `1.3.0+4`, any screen or copy, the 22 components, 4 exported, 7 permissions, dependencies, signing, XP, achievements or reminders.
- **Evidence:**
  - migration v1 → v8 and v7 → v8: every row identical;
  - a genuine v1.3.0 schema-v7 file upgraded with all 14 tables byte-identical;
  - formats 1–4 restore, including a **genuine v1.3.0 format-4 fixture**, committed for the first time;
  - v1.3.0's own reader refuses format 5, changing nothing;
  - § 5.1 S1–S10 tested, with S1 and S6 the documented limitations;
  - 16 of 16 mutation probes caught.
- **Independent review (PR #41 at `78dd30f`):** direction, schema v8, format 5, architecture and security boundaries accepted; merge held for F1–F2, both corrected ([§ 7](docs/PHASE_13F.md#7-independent-review-corrections-f1f2)):
  - F1: the clock is now read inside the write's transaction, after the evidence, so a request delayed across midnight, a week boundary or a clock change is judged when it runs. 7 real-transaction tests fail on the old service and pass on the new one;
  - F2: the baseline is 3,355 (the merged 13E3 tree), not 3,344. By test name: +89 new, 0 removed, 20 retitled; the 11 F1-R tests are unchanged and pass.
- **Tests:** Flutter **3,444** (from 3,355), JVM **300** (from 299). Format, analyze, the debug and release (R8) builds, the component audit and the iOS simulator build are all clean.
- **Not run (out of scope):**
  - the UI (13G);
  - the device upgrade v7 → v8 (13H / 13I, separately authorized);
  - the v1.4.0 release notes' line that v1.4.0 backups can't be restored into v1.3.0 (13I).
- **Retained:** R-W6 (open for 13I) and every physical-device and release-stage requirement.

## Phase 13E3 (v1.4.0 interactive Quick Hydration widget, merged)

Branch `phase/13e3-v1.4-quick-hydration-widget` (worktree
`~/labs/NextRep-13E3`) from `576a3eb`. Full record:
[docs/PHASE_13E3.md](docs/PHASE_13E3.md). **Merged:** PR #40 squash-merged as `643f9cc` on 13 Dec 2026 after the owner's approval for merge; final PR-head CI 49068049140 on `68f52ea` and post-merge CI 49071039025 green, both jobs; `643f9cc^{tree}` = `68f52ea^{tree}` ([§ 30](docs/PHASE_13E3.md#30-merge-record-pr-40)). **Gate 13E3 (E3-G1–E3-G12) APPROVED by the owner for development** (12 Dec 2026, after the final independent technical review of head `78523ea`; [§ 29](docs/PHASE_13E3.md#29-gate-13e3-outcome-owner-approval)). The independent review of `caa74a0` held the merge; its corrections are recorded in [§ 27](docs/PHASE_13E3.md#27-independent-review-corrections-f1f5-r-w6).

- **Built:** the Quick Hydration widget, whose "+1 glass" logs one glass through Today's canonical `perform`. It rests on:
  - A2: one cached Flutter engine, started headless for commands;
  - H8: Arc, date, Water and render-version checks inside the commit transaction;
  - S3: a 128-bit render token, consumed by a durable command marker written before `BEGIN`;
  - a serial C/P/X coordinator, honest outcomes (O1–O6) and the H9 headless schema gate.
- **No change to:** version `1.3.0+4`, schema v7, backup writer 4 / readers 1–4, 32 achievements, the 7 permissions, the 4 exported components, dependencies, signing, or the Arc layouts and Option A exception.
- **Inventory:** **22** components (+ `QuickHydrationWidgetProvider`, `WidgetActionReceiver`, both not exported; the receiver has no intent filter); CI's audit enforces it.
- **Tests:** Flutter **3,355** (from 3,243; 3,308 before the review, 3,344 before F1-R), JVM **299** (from 211; 280 before the review). Analyze, format, debug and release (R8) builds, and the iOS simulator build all clean.
- **Emulator qualification (stage I):**
  - API 36, 34, 31, 26 and 24: W1–W59 individually (§ 20; W34 N/A under A2). W9, open before the review, is closed by § 27.1;
  - Q1–Q15 stage I (§ 21), RR1–RR17 (§ 22), and the Arc A16/A17 regression with both widgets and a real marker (§ 23);
  - K1–K7, F1–F5, MW, X1–X3; force-stop and data clear on 5 APIs;
  - § 32 unauthorized broadcasts on 5 APIs; zero network on the minified build;
  - performance: cold median 1.3 s / max 4.1 s to commit, warm 0.11 s.
- **Defect found and fixed:** `0da0293`, a failure notice now ends when the user opens NextRep.
- **Independent review corrections (§ 27):**
  - F1: W9's second showing was a stale UI dump in the harness. Two real defects were fixed: a card spent unseen in the background, and per-epoch achievement queues re-celebrating;
  - F2: reminder reconciliation is serialized across app epochs (one engine-wide queue);
  - F3: no marker recovery in a process whose engine went away without a reply;
  - F4: dp-sized widget text, a live-process configuration re-render, the Minimum Day 2×1 wording, and a bottom-row fit fix found on the launcher;
  - F5: W35 V1 same-second ABA, a genuine schema-6 database (W54), the nine W58 token classes on API 26/31/34/36, and Perfect Day through the widget; marker `startedAt` in Unix seconds;
  - R-W6 clarified and still open for 13I.
- **Final review, F1-R (§ 28):** a held pre-restore achievement sync can't write into restored data. A restore never reuses an arc id, and every sync step is keyed by the id it resolved first, so a stale insert is refused by the foreign key and a stale revocation finds no rows. 11 tests read the rows immediately after the release (today's and historical unlocks, restored and ended arcs, failures, no deadlock); with ids reused (a mutation probe), 9 fail. No production change. The review accepted F1–F5, F4 subject to E3-G2.
- **Not run (owner obligations):** every physical-device check (13H), including the OxygenOS lock screen and hub (Q13) and physical TalkBack; the signed upgrade rehearsal (13I); minified fault injection; the R-W6 reassessment at 13I. A text-scale change reaches the widget only through a live, non-cached process; cached and dead processes keep the dp-sized fit until the next render (E3-G2).
- **Gate 13E3 decisions:**
  - E3-G2: the cached/dead-process text-scale limitation, the Minimum Day layout and the read-only fallback accepted;
  - E3-G5: the fail-closed marker recovery quarantine accepted;
  - E3-G7: the reminder interruption risk accepted for continued development only, with R-W6 open for final reconsideration at 13I;
  - E3-G10: interactive stage-I GO.
- **Still required:** physical-device, accessibility, privacy, minified fault-injection and signed-upgrade qualification.
- **Weekly Focus:** included in v1.4.0 (E3-G11), subject to the approved specification and separate Phase 13F qualification. Phase 13F authorized after the merge.
- **Retained after the merge:** R-W6 (open for 13I) and every physical-device and release-stage requirement above; none is run or waived by the merge.

## Phase 13E2 (v1.4.0 Android Arc Progress widget, merged)

**Status: MERGED** (PR #39, `576a3eb`, 11 Dec 2026; final PR-head CI
48254469719 and post-merge CI 48790750310 green, both jobs). Gate 13E2
(E2-G1–E2-G11) approved by the owner on 9 Dec 2026 with Option A for
E2-G2; final independent review complete (the merged tree equals the
final PR tree, and the approval commit changed only this file and
`docs/PHASE_13E2.md`); Phase 13E3 authorized. See
[docs/PHASE_13E2.md](docs/PHASE_13E2.md), § 32 for the corrections, § 33
for the compact closure, § 34 for the gate outcome and § 35 for the
merge record. The Option A exception (A11 and RO9 qualified for the
2×1, Larger, 200 % cell) belongs to the Arc Progress widget only and is
not inherited by the Quick Hydration widget. Every physical-device
obligation stays outstanding.

- **Gate 13E2 outcome**
  ([§ 34](docs/PHASE_13E2.md#34-gate-13e2-outcome-owner-approval)):
  the owner approved E2-G1–E2-G11 on head `f1de0e4` (PR-head CI
  48229737911 green, both jobs). **E2-G2: Option A**: the compact 2×1
  widget at 200 % text with display size Larger is an accepted documented
  limitation (counted states show the day and date, counts spoken only;
  uncertain shows "Open app" and the date); A11 for that cell stays not
  PASS, recorded as owner-accepted. The § 33.1 fallback wording is
  approved. Every outstanding physical-device qualification requirement
  is retained (OxygenOS placement, launcher, lock screen and hub,
  force-stop and reboot; physical TalkBack; TalkBack audio; device
  transfer) and stays required before a release carries the widget.
  E2-G11 approved; Phase 13E3 not begun. No implementation change for
  this record.

- **Compact widget accessibility closure** (reviewed head `eea081f`;
  [§ 33](docs/PHASE_13E2.md#33-compact-widget-accessibility-closure-f1--321)):
  where no style holds a state's essentials, a final compact fallback
  (12 sp at the user's scale, 6 dp side padding, no decoration) tries the
  state's own wordings with the date beside the counts on one line, then
  short state labels over the date. No card is blank or date-only while
  a label fits; the spoken summary keeps the full wording. Actual
  RemoteViews: the Larger 4×1 (real, 300 × 81 dp) and the API 26 2×1 at
  2× now complete in every state; the Larger 2×1 at 2× shows every
  state's label and date, needs-update an action (was blank). The one
  remaining measured cell (E2-G2, § 33.5): 2×1 with display size Larger
  at 2× holds two 12 sp rows, so counted states show the day and date
  (counts spoken only) and uncertain shows "Open app" and the date;
  **accepted by the owner (Option A)**. Fallback labels **approved**. Flutter 3,243 and JVM 211 (197 + 14) tests pass; audits
  unchanged (7 permissions, 20 components).

- **Final independent review corrections** (reviewed head `e002a62`;
  [§ 32](docs/PHASE_13E2.md#32-final-independent-review-corrections-f1f4--7)):
  F1 large text keeps date > Arc day > habit count > indicators >
  decoration, with a 12 sp floor, a compact layout and notation-only
  compact wording, nothing clipped; **owner decision required** for the
  cells that still can't hold everything at 2× text (2×1 and 4×1 with
  display size Larger, pre-31 2×1), § 32.1. F2 one serial render path
  (`SerialRenderer`) with the alarm under its lock; § 7 one read
  transaction per snapshot; F3 failure boundaries (JVM, Dart, and 12 of
  12 process-death runs across Restore, Restart, finished-Arc deletion
  and Cancel Setup); F4 light/dark wallpaper, emulator TalkBack summary,
  update without launch, data clear, uninstall and reinstall. A16/A17
  repeated PASS on API 24, 26, 31, 34, 36. Flutter 3,243 and JVM 197
  tests pass; audits unchanged (7 permissions, 20 components).

- Authorized by the owner after Phase 13D's merge, for the read-only Arc
  Progress widget and the production snapshot and coordinator foundation
  only. Baseline `main` `aaf2d7d` (PR-head CI 47996186646 and post-merge
  CI 48002916524 green, both jobs; re-verified). Branch
  `phase/13e2-v1.4-arc-progress-widget`, worktree `~/labs/NextRep-13E2`;
  the signing checkout untouched; disposable emulators and synthetic data
  only.
- **Built:** Dart snapshot format 1 (seven dates from `generatedOn`, built
  from Today's read models, no new rule); `WidgetCommandCoordinator` with
  serial P (publish) and X (invalidate) jobs; atomic `snapshot.json` in
  `noBackupFilesDir/widgets/`; `ArcProgressWidgetProvider` (not exported,
  main process) with narrow, wide and large layouts (size maps on API
  31+, options before); every § 4.3 state; one inexact `set(RTC)` midnight
  alarm; TIME_SET / TIMEZONE_CHANGED re-render; an explicit immutable
  tap `PendingIntent`; publication triggers; invalidation before Restore,
  Restart, Arc deletion and Cancel Setup; a CI and release-script
  component audit (20 components).
- **Qualified on emulators** (API 24, 26, 31, 34, 36): A1–A17 as in
  § 32.8 and § 33.7 (A11 not PASS for the § 33.5 cell, accepted by the owner), with the
  NOT RUN items listed (physical OxygenOS, physical TalkBack, TalkBack
  audio, device transfer). A16 and A17 ran with real system time broadcasts and a
  cold process on all five APIs.
- **Unchanged:** version `1.3.0+4`, app ID, schema v7, backup writer 4
  (readers 1–4), 32 achievements, seven permissions, the exported
  allowlist, dependencies, tracking rules; the v1.3.0 APK, checksum and
  tag. Components 19 → 20.
- **Not built (13E3 or later):** Quick Hydration widget,
  `WidgetActionReceiver`, +1 Water, a headless engine, transaction guards,
  marker creation, render tokens, widget Undo, Weekly Focus.
- **Limitations** ([§ 29](docs/PHASE_13E2.md#29-explicit-limitations),
  [§ 32.10](docs/PHASE_13E2.md#3210-limitations-after-the-corrections),
  [§ 33.9](docs/PHASE_13E2.md#339-limitations-after-the-closure)):
  the midnight alarm is inexact and on API 24–30 may arrive hours late
  (every render stays dated); force-stop display differs by API; the
  § 33.5 large-text cell (owner-accepted); a data clear leaves the last views until the
  next render; text-scale changes re-fit at the next render.

## Phase 13D (v1.4.0 Settings, contextual help and Focus Guard experience, merged)

See [docs/PHASE_13D.md](docs/PHASE_13D.md). Authorized by the owner after
Gate 13C ("Verified, merged, next."). Baseline `main` `a2ec699`
(post-merge CI 47965442297 green, both jobs, verified before
implementation); branch `phase/13d-v1.4-settings-contextual-help`
(worktree `~/labs/NextRep-13D`, no signing material; the trusted
checkout is untouched). Disposable emulators with synthetic data only.
**Status: MERGED** (PR #38, `aaf2d7d`, 8 Dec 2026 06:31 UTC, reviewed
head `5d4e54d`; final PR-head CI 47996186646 and post-merge CI
48002916524 green, both jobs). The owner accepted Phase 13D as a whole
after its final independent review and authorized Phase 13E2; the
individual Gate 13D decisions were not stated one by one. J6 and J7 stay
conditional and unimplemented. Merge record:
[§ 27](docs/PHASE_13D.md#27-gate-13d-outcome-merge-record).

- **Delivered:** the Settings hub (`/settings`, five groups, read-only
  statuses, opening it changes nothing), one Settings action from
  Today (active and paused), History, Summary and the saved-setup hub;
  Hydration Coach's own screen (`/settings/hydration`) with a
  one-change active-hours sheet; a notification rationale beside each
  reminder switch; Focus Guard's ordered four-step setup with J1–J5;
  a two-method native bridge to NextRep's own notification and app
  settings pages; the eight offline help topics and the class-B / A
  copy migrations; the settings-row focus fix (R1 closed).
- **Not implemented:** J6, J7 (conditional, D-G10 / D-G11); J8–J10
  deferred; J11–J14 absent.
- **Final review corrections** ([§ 26](docs/PHASE_13D.md#26-final-independent-review-corrections-f1f3)):
  F1, the rationale no longer promises a prompt ("Android may ask you
  to allow it. You can also enable notifications in system settings.",
  with Open notification settings beside it; iOS equivalent; a failed
  capability check reads as unknown); F2, a drag, fling or the drag
  handle could close the active-hours sheet mid-save (they bypass
  `PopScope`): the sheet now draws its own handle and absorbs drags
  while saving, every dismissal path tested; F3, the settings bridge
  run on disposable emulators API 24 (app-details fallback), 26
  (notification page, no prompt) and 34 (prompt, denial, permanent
  denial, fresh session, recovery), besides 36.
- **Results:** 3,175 Flutter tests (3,152 before F1–F2; baseline
  2,934), 93 JVM tests (87), analyze clean, debug / release / iOS
  simulator builds, release audit 7 permissions / 19 components
  unchanged; version `1.3.0+4`, schema 7, backup 4 unchanged. Four iOS
  smokes broken on `main` by 13C's setup labels were refreshed;
  `phase3`–`phase6` stay deferred.
- **Limitations:** API 25, 27–33, 35 and physical devices not run (to
  13H); physical TalkBack NOT RUN; the landscape Journey viewport
  remains a pre-release item for 13H.

## Phase 13C (v1.4.0 core screen UI/UX redesign, merged)

See [docs/PHASE_13C.md](docs/PHASE_13C.md). Authorized by the owner after
Gate 13E1. Baseline `main` `cec64f4` (post-merge CI 47622871638 green,
both jobs); branch `phase/13c-v1.4-core-ui-ux` (worktree
`~/labs/NextRep-13C`, no signing material; the trusted checkout is
untouched). Disposable emulator with synthetic data only. **Status: MERGED**
(PR #37, `a2ec699`, 8 Dec 2026; PR-head CI 47871851491 and post-merge CI
47965442297 green, both jobs). The owner verified the experience and
authorized Phase 13D: "Verified, merged, next." Gate 13C was accepted as
a whole; the twelve decisions were not individually stated. Persistent
completion Undo stays (C-G8). Carried forward: R1 settings tiles and the
`SettingsRow` focus-layout defect, E32's help move (all 13D); physical
TalkBack, physical-device animation performance and the landscape
Journey strip (13H); the motion deferrals; every 13E1 widget condition.
See [§ 29](docs/PHASE_13C.md#29-gate-13c-outcome-owner-verification-merge-and-phase-13d-authorization).

- **Changed:** the 13B design system on Today (three header actions,
  More and an interim Settings menu, a This week line, habits first, no
  Focus Guard promo), the habit cards (name-first spoken labels, no
  spoken emoji, stacked controls above 1.3×), the setup funnel (one
  Review path; Confirm & Start still the only start; removal confirms),
  Journey (session-local Path / Calendar; per-segment focus), Weekly
  Review, Insights, Journal, History, Achievements, Summary (Insights
  link) and Share. Presentation, copy and navigation between existing
  routes only.
- **Motion addendum (owner-requested, § 27):** shared motion tokens and
  curves; Today's one-off opening reveal; completion feedback (press,
  drawn check, card wash, + / − pulse, badge fill); a "+XP" chip only on
  an actual award; a burst on the existing celebration cards; a bar
  toward the next milestone; Journey's view fade and marker press; pages
  open in place under reduced motion. All after the save, never
  replayed, off under reduced motion; Flutter APIs only, no new timer.
- **Final review corrections (§ 28):**
  - **F1:** a revoked award's "+XP" chip clears at once; a failed Undo
    revokes nothing.
  - **F2:** every effect, press feedback included, settles when reduced
    motion turns on mid-run; nothing replays when motion returns.
  - **F3:** Habit Setup names such as "Meditation" wrap only between
    words at 360 dp. Journey chapter headings, titles and statuses wrap
    in full at 2×, with measured row heights. Both are measured in bold
    when Bold text is on.
  - Both layout items leave the 13D handoff.
  - The landscape Journey strip (about 60 dp, unchanged since v1.3) is
    recorded for the owner.
- **Unchanged:** rules, stored values, routes, Today's tracking calls,
  celebration eligibility,
  dependencies, permissions (7), components (19), signing, version
  `1.3.0+4`, schema v7, backup format 4 (readers 1–4), 32 achievements.
- **Results:** C1–C12 PASS (C4 for 13C's scope, E32 kept as a recorded
  conflict); **C13 PENDING OWNER**. R1 (13C part) and R2–R5 PASS; R1
  for the settings-screen tiles is 13D's. M1–M9 PASS (M9 on a disposable
  emulator in profile mode: no frame-timing or cold-launch regression);
  **M10 PENDING OWNER**. 2,934 Flutter tests (2,913 + 21 correction
  tests) and 87 JVM tests pass; analyze clean; debug, release and iOS
  simulator builds; release permission and component audit passed.
  Emulator evidence at 2× / 360 dp, landscape, 3-button navigation, Bold
  text and high contrast, plus ten motion recordings, kept outside the
  repository.
  Physical TalkBack and physical-device performance NOT RUN (not
  authorized).
- **Gate 13C:** accepted by the owner as a whole on 8 Dec 2026
  (C-G1–C-G12 not individually stated; C-G8: persistent Undo kept);
  Phase 13D authorized
  ([§ 29](docs/PHASE_13C.md#29-gate-13c-outcome-owner-verification-merge-and-phase-13d-authorization)).

## Phase 13E1 (v1.4.0 Android widget feasibility and security qualification, merged)

**Gate 13E1 outcome (6 Dec 2026,
[§ 31](docs/PHASE_13E1.md#31-gate-13e1-outcome-merge-record)):**

- PR #36 merged as `cec64f4` (reviewed head `98838c9`); the independent
  technical review is complete; PR-head CI 47614275461 and post-merge
  CI 47622871638 green, both jobs;
- **Arc Progress widget: GO for 13E2. Quick Hydration widget: GO for
  13E3**, on [ANDROID_WIDGET_SPEC.md](docs/ANDROID_WIDGET_SPEC.md)
  revision 5: A2 (one shared engine per process), S3 render tokens,
  `FLAG_CANCEL_CURRENT`, every widget component `exported="false"`;
- these verdicts authorize building only, at each phase's own
  authorization; the owner authorized 13C only;
- preserved: the physical OxygenOS privacy qualification is required
  before interactive logging ships (E10, 13H); RR1–RR17 and the
  applicable A / W criteria; E14 (reminder interruption risk) to be
  reassessed at Gate 13I; E15 (force-stop platform differences); the
  17:48:00 P21 ABA record inconclusive and uncounted; the re-probe
  limitations (§ 30.10);
- **the "54 old-token checks" is reconciled from the kept records:**
  78 checks (6 runs × 13), 0 transactions; 54 was an arithmetic error
  (§ 31.3). No probe was restored or re-run;
- E1–E15 with their outstanding owner obligations:
  [§ 31.4](docs/PHASE_13E1.md#314-e1e15-after-the-merge).

The record below is as written before the gate.

See [docs/PHASE_13E1.md](docs/PHASE_13E1.md).

**Setup:**

- **Baseline:** `main` `7ae4b6c` (post-merge CI 47502256060 green, both
  jobs).
- **Branch:** `phase/13e1-v1.4-widget-feasibility`, worktree
  `~/labs/NextRep-13E1`. There is no signing material; the trusted
  checkout was untouched.
- **Probe:** temporary and debug-only (A2: one cached engine per
  process; a serial coordinator; S3 render tokens), removed before the
  final head. **The PR is documentation only.**
- **Devices:** five disposable AVDs (API 24, 26, 31, 34, 36), synthetic
  data, all deleted afterwards. No physical device, no signing, no
  release.

**Status: PROPOSED** (PR open, not merged). Every Gate 13E1 decision
(E1–E13) is the owner's.

**Results:**

- **Arc Progress: GO** for 13E2. RO1, RO2, RO3, RO5, RO6, RO7 and RO8
  are PASS at stage E. Both providers worked `exported="false"` on
  every tested API.
- **Quick Hydration: GO** for 13E3, for the design as corrected in
  [ANDROID_WIDGET_SPEC.md](docs/ANDROID_WIDGET_SPEC.md) revision 5
  (re-probe, § 30.9; previously revision 4).
  Q1–Q15 are PASS at stage E. The approved wording fails mandatory
  conditions A and B, so it is NO-GO without the corrections.
- **Corrections, all proven on the emulator:**
  - any marker blocks every command (no date expiry);
  - "+1" only for a snapshot generated today with a stamped Water
    entry;
  - `date ≠ generatedOn` is refused before the marker;
  - an H2 bound-widget check, and M8 cancellation in `onDeleted` (a
    removed widget's PendingIntent committed a glass);
  - H9 as a persisted state;
  - the goAsync guard off the main thread (the main-looper guard
    ANR'd);
  - force-stop doesn't block taps (spec § 6.8 was wrong). Only a
    current, unconsumed token was tested (API 24, 26 and 31). Force-stop
    is not a safety mechanism;
  - a narrow layout below API 31.
- **Timing:** P3 on a profile build: cold tap → rendered p95 4.19 s,
  max 4.42 s, against the 10 s foreground-broadcast limit.
- **Network:** zero bytes.
- **Backup:** the snapshot and the marker are excluded (`bmgr`).
- **NOT RUN (physical, not authorized):** OxygenOS lock screen, hub and
  launcher (required before interactive logging ships); phone Q5, Q8
  and Q15; TalkBack. All physical checks are stage R evidence, planned
  for 13H.
- **Review corrections (F1–F3, documentation only, no re-run;
  [§ 29](docs/PHASE_13E1.md#29-independent-review-corrections-f1f3)):**
  - every 13E1 correction has a mandatory production regression
    requirement (spec § 11.1: RR1–RR17, criteria A16, A17 and
    W44–W59);
  - force-stop is described per token; the consumed, superseded,
    cancelled and data-clear cases are NOT RUN and are mandatory (W58);
  - an interrupted reminder reconcile is described as observed: the
    commit stands; the widget may stay uncertain until a safe refresh;
    the pending list may be empty, which means no reminder fires until
    the next reconcile;
  - that risk is proposed for explicit acceptance at Gate 13E1 and again
    at Gate 13I (E14), with force-stop semantics as E15;
  - two evidence questions are put to the reviewer (§ 29.4): P22's
    force-stop part wasn't run, and one P21 record isn't counted.
- **Proposed components** (not applied): 19 → 20 (or 21) → 22 (or 23);
  CI gains an exported-component allowlist and an exact component count.
- **Targeted Q4 re-probe (6 Dec 2026;
  [§ 30](docs/PHASE_13E1.md#30-targeted-q4-re-probe-13e1-re-review)).**
  - **Scope:** authorized after the re-review (which accepted F1–F3,
    RR1–RR17, A16–A17, W44–W59, A2, S3 and the Arc GO, and set the
    interactive verdict to NO-GO pending Q4 early evidence). The probe
    was reconstructed in the 13E1 worktree, debug-only (differences
    D1–D6), and run on two new disposable AVDs (API 31 and 36) with
    synthetic data.
  - **Holder:** a disposable external test package (throw-away key)
    held the PendingIntents.
  - **Force-stop by token:** 48 of 48 valid runs.
  - **`pm clear`:** 6 of 6.
  - **V1 ABA under both flags:** 12 of 12.
  - **Date-gating boundaries:** 36 of 36.
  - **No consumed token committed.** The current token committed at
    most once.
  - **PLATFORM:** API 36 cancels NextRep's PendingIntents at
    force-stop; `pm clear` doesn't.
  - **Date gating defined** in spec § 6.4.1. W45, W46, W49 and
    RR2/3/5/6 are corrected.
  - **Disclosed:** one driver race (3 invalid runs, rerun) and one
    driver counter defect (recounted from kept records).
  - **Cleanup:** the probe, the test package and the AVDs were removed.
    The PR is still Markdown only.
- **Final-tree validation:** in [§ 27](docs/PHASE_13E1.md#27-final-tree-test-results).

## Phase 13B (v1.4.0 design system and shared UI foundations, merged)

**Gate 13B outcome (5 Dec 2026):**

- the independent review and re-review are complete; F1 and F2 were
  accepted;
- PR #35 was merged as `7ae4b6c` (reviewed head `bbf2039`, PR-head CI
  47474189763 and post-merge CI 47502256060 green, both jobs);
- the owner authorized Phase 13E1;
- deferrals are preserved:
  - X2 gaps R1–R5 close in 13C and 13D;
  - physical TalkBack stays NOT RUN;
  - the Undo SnackBar behaviour stays unchanged pending 13C;
  - the animation limitations stay documented;
  - encrypted backups stay DEFERRED;
  - Weekly Focus stays CONDITIONAL.

See [docs/PHASE_13B.md § 19](docs/PHASE_13B.md#19-gate-13b-outcome-review-merge-and-phase-13e1-authorization).
The status line below is the record as written before the gate.

See [docs/PHASE_13B.md](docs/PHASE_13B.md). Baseline `main` `751df2f`
(PR #34 merged 4 Dec 2026; post-merge CI 47406495451 green, both jobs);
branch `phase/13b-v1.4-design-system` (worktree `~/labs/NextRep-13B`,
no signing material). Authorized by the owner after Gate 13A. Design
tokens, theme fixes, shared components, the contextual-help component
(no content yet), mechanical consolidation and shared test support. No
behaviour, copy, navigation, schema, backup, dependency, permission,
component, signing or version change. **Status: PROPOSED** (PR open, not
merged); no 13E1 or 13C work is authorized.

**Qualification (5 Dec 2026):** DS1–DS10 **PASS**
([§ 12](docs/PHASE_13B.md#12-ds1ds10-acceptance-matrix)). The scheme's
text on the accent and danger colours rose from 2.61 / 2.71:1 to
6.95 / 6.68:1 (the time picker's selection measured 2.61 → 6.95 on the
emulator); a high-contrast palette lifts card borders to ≥ 3:1. Shared
components ([§ 6](docs/PHASE_13B.md#6-component-inventory-and-apis):
`StatusChip`, `WinterProgressBar`, `WinterActionButton`, the dialogs,
settings rows, `LoadingView.inline`, …), `WinterText` roles and spacing / radius / layout / size tokens; the
contextual-help button and sheet with no content. Five pills and four
bars consolidated (share pill pixel-identical), every spinner labelled,
41 local button-size overrides removed; source scans guard DS2, DS3 and
DS6. `flutter test` **2,578 passed** (2,460 + 118); analyze and format
clean; debug and debug-key release APKs built; 87 JVM tests; 7
permissions, 19 components; iOS simulator build. Visual check on a
disposable API 36 AVD (deleted) with synthetic data: before / after at
1×, 2×, landscape and high contrast; reduced motion not observable on
screen captures, TalkBack NOT RUN. Gate 13B decisions B1–B7 are listed
in [§ 17](docs/PHASE_13B.md#17-gate-13b-owner-decisions) (notably: the
standard palette's outlines stay < 3:1; on Android the high-contrast
palette follows only the Android 14+ colour-contrast setting; the Undo
SnackBar's persistence is preserved for 13C to decide).

**Independent review corrections (5 Dec 2026,
[§ 18](docs/PHASE_13B.md#18-independent-review-corrections-f1-f2)):**

- **F1:** the help sheet is one route named "About {topic}", announced
  once. It sits inside Flutter's own "Dialog" route scope, which is not
  announced as well. Its heading takes focus on open, and Tab reaches
  Close. This is proved by semantics and keyboard tests, including
  Flutter's TalkBack refocus; TalkBack on a device is NOT RUN.
- **F2:** the measurements are rendered-pixel tests, in both palettes,
  of every control indicator.
  - Control edges get a new `controlOutline`, 3.30–4.31:1, up from
    1.24–1.63:1. Decorative borders are unchanged.
  - The selected switch thumb is 6.95:1 (it was 2.61:1).
  - The navigation pill is 3.22:1 (it was 1.41:1).
  - A keyboard focus ring of at least 13.86:1 now shows on themed
    controls, tappable cards and the settings rows.
  - Known gaps R1–R5 are assigned to 13C and 13D, so X2 is not fully
    met: list-tile, custom-tappable and navigation-bar focus tints
    measure 1.32–1.86:1.
  - A theme-animation crash between the standard and high-contrast
    themes, found by these tests, is fixed.
- `flutter test` **2,702 passed** (2,578 + 124).
- Gate decisions B1–B9.

## Phase 13A (v1.4.0 Arc Companion planning, merged; Gate 13A: planning approval)

**Gate 13A outcome (4 Dec 2026):** independent review and re-review
completed; F1–F4 corrected at specification level; PR #34 merged as
`751df2f` (reviewed head `7c4319d`, PR-head CI 47397564557 and
post-merge CI 47406495451 green, both jobs). The owner authorized Phase
13B on the basis of the recommended decisions. This is a planning
approval, not an implementation approval for any other phase and not a
production qualification. Quick Hydration widget: **CONDITIONAL** (Gate
13E1). Weekly Focus: **CONDITIONAL** (scope decision at Gate 13E3).
Encrypted backups: **DEFERRED**. Three mandatory additional probe
conditions are carried into 13E1 as future requirements
([docs/PHASE_13A.md § R](docs/PHASE_13A.md#r-gate-13a-outcome-review-merge-and-phase-13b-authorization)).
The status line below is the record as written before the gate.

Documentation only: [docs/PHASE_13A.md](docs/PHASE_13A.md),
[docs/V1_4_ROADMAP.md](docs/V1_4_ROADMAP.md),
[docs/UI_UX_V1_4_SPEC.md](docs/UI_UX_V1_4_SPEC.md),
[docs/ANDROID_WIDGET_SPEC.md](docs/ANDROID_WIDGET_SPEC.md),
[docs/WEEKLY_FOCUS_SPEC.md](docs/WEEKLY_FOCUS_SPEC.md). Baseline `main`
`6cfec77` (PR #33 merged 1 Dec 2026, CI 46558508833 green, both jobs);
branch `phase/13a-v1.4-product-planning` (worktree `~/labs/NextRep-13A`).
No production code, test, dependency, permission, manifest, schema,
backup-format, CI, version or signing change; no APK, tag, release,
emulator or device used. **Status: PROPOSED.** Every decision waits for
Gate 13A (G1–G15 and the sub-decisions G2a, G7a, G7b, G10b); no
implementation phase is authorized.

- **Theme:** "Arc Companion — Simpler, Smarter, Closer"; UI/UX
  improvement first.
- **Committed (proposed):** design-system foundations (13B), core screens
  (13C), a Settings hub and contextual help replacing Focus Guard's "How
  it works" card (13D), the read-only Arc Progress widget (13E2),
  accessibility and debt (13H). Class-C text (consent, permission
  rationale, irreversible actions, data replacement, encryption limits,
  update guidance, privacy) stays visible.
- **Conditional:** the interactive Quick Hydration widget (13E3), only if
  every interactive criterion (Q1–Q15) passes at the 13E1 probe stage and
  the owner approves its command semantics (G7a) and uncertain-outcome
  handling (G7b); it ships only if the criteria also pass at the
  implementation and release stages; otherwise a labelled "Open Water"
  fallback or v1.5;
  Weekly Focus (13F, 13G), which needs schema **v8** and backup format
  **5** (unreadable by v1.3.0), confirmed or moved to v1.5 at Gate 13E3.
  **Gate 13E3 (12 Dec 2026): included in v1.4.0**, subject to the
  approved specification and separate Phase 13F qualification.
  Without it, v1.4.0 stays schema v7 / format 4.
- **Deferred:** optional encrypted backups (a separate feasibility
  phase); manufacturer-specific battery deep links.
- **Focus Guard:** honest delayed-check status and actionable settings
  (GO); no exemptions, foreground services or new permissions (NO-GO).
- **Order:** `13A → 13B → 13E1 → 13C → 13D → 13E2 → 13E3 → 13F → 13G →
  13H → 13I`.
- Correction recorded: `drift_flutter`'s `shareAcrossIsolates` does not
  work across independent Flutter engines; the widget design requires
  one engine doing NextRep work.
- **Revision 2 (independent review of PR #34, head `76b7721`, CI
  47263296997 green):** the product direction was accepted; four
  findings were corrected in the documents
  ([docs/PHASE_13A.md § P](docs/PHASE_13A.md#p-independent-review-corrections-revision-2)).
  F1: the widget's "at most once" claim is withdrawn; recommended
  semantics were at most one commit per render version, checked in the
  transaction (replaced in revision 3).
  F2: commit, refresh and reminder outcomes are separated; an
  interrupted command renders as uncertain, never as failed; recovery
  reads storage and never repeats a glass. F3: separate GO / NO-GO
  criteria for the read-only (RO1–RO9) and interactive (Q1–Q15)
  widgets, with probe, implementation and release stages; NOT RUN is
  never PASS; a 13E1 GO is not qualification. F4: Weekly Focus no longer
  promises irreversible weeks; only the device's current week is
  written, refused on stored evidence of a clock rollback, with cleared
  rows kept as evidence.
- **Revision 3 (re-review of revision 2, head `2b8269b`, CI 47356867437
  green):** F3 and F4 accepted; F1 and F2 clarified
  ([docs/PHASE_13A.md § Q](docs/PHASE_13A.md#q-re-review-clarification-revision-3)).
  F1: the render version can recur (same-second writes, a clock moved
  back, a restore with kept ids), so it is now a staleness check only.
  The recommended replay mechanism is a random render token per render,
  consumed by the command marker before the transaction: at most one
  commit per token, whatever the clock. Gate 13E1 must show this (Q4),
  or the "Open Water" fallback applies. F2: an exception alone doesn't
  establish a rollback, so unknown outcomes are recovered from storage
  and never repeated. One serial coordinator owns the snapshot, the
  marker and the token, so refreshes and stale launcher views can't
  bypass an active command.

## Phase 12I (v1.3.0 release qualification, merged and published)

Matrix, evidence, the Gate I request and the publication boundary:
[docs/PHASE_12I.md](docs/PHASE_12I.md). Baseline `main` `138fc6f` (PR #31
merged 25 Nov 2026, CI 45535474488 green, both jobs); branch
`phase/12i-v1.3-release-qualification` (worktree `~/labs/NextRep-12I`).
Only the version changes in app code; no feature, schema, format,
permission, dependency or signing change.

- **Version:** `1.3.0+4` (`984d086`); release-identity tests
  `phase12i_release_test.dart` (17) and the 11F file retargeted at the
  published v1.2.0 (`9ce26ee`, the **signed candidate source**).
- **Automated:** format clean, analyze clean, **2,460 / 2,460** Flutter
  tests, **87 / 87** JVM; debug and release builds; iOS simulator and
  no-codesign builds (1.3.0 / 4); iOS About and v1.2 smokes pass; four
  stale historical smokes (phases 3–6) fail identically on the baseline
  (deferred).
- **Signed candidate** (owner-authorized detach of the signing checkout,
  restored afterwards): one signer `65b70cd0…f0ba`, 1.3.0 (4), the same 7
  permissions and 19 components as v1.2.0, Focus Guard provider not
  exported, R8 constructors kept, six sounds stored. **68,142,073 bytes,
  SHA-256 `a706759703f8894c2ef33772bb7d48a04e23fb0685b0e0639ffce8997754ec7f`,
  byte-identical across two clean builds.** Private; not uploaded.
- **Signed upgrade rehearsal** (disposable AVD, synthetic data): published
  v1.2.0 → `adb install -r` → real v6 → v7, **all 1,187 v6 rows
  identical**, `firstInstallTime` and signer unchanged; reminders,
  Hydration and Focus Guard kept; a natural Focus Guard run on schema 7.
  Format-3 restore after it: Arc data identical, opt-ins off, no XP or
  sound. v1.2.0 refuses a genuine format-4 file unchanged.
- **Regression:** the full v1.3 feature set on the signed candidate; D-1,
  D-2, C-1, C-2 rechecked; sounds silent on silent and DND; zero network
  until the update check ("newer than the latest published v1.2.0").
- **Gate I (physical OnePlus, 29–30 Nov 2026, owner-authorized):** the
  official v1.2.0 updated in place by the candidate (`install -r`, same
  signer, `firstInstallTime` unchanged); real v6 → v7 with **136 / 136**
  backup values identical; sounds on ringer, vibrate, silent, DND, music
  and Bluetooth **heard by the owner**, no audio focus; large text,
  landscape, reduced motion; Focus Guard live (one nudge, paused state;
  OxygenOS deferred the background check until the app opened); update
  check; reboot recovery (58 alarms, identical times); settings restored;
  final format-4 check: original data identical, only the authorized test
  changes added. **U-1, U-2 (TalkBack) NOT RUN**; wired headphones and
  the Perfect Day sound not run; the 1 s cutoff not reproducible. No new
  application defect. [docs/PHASE_12I.md § V](docs/PHASE_12I.md#v-physical-oneplus-qualification-gate-i-execution).
- **Gate I decision (30 Nov 2026): APPROVED WITH DOCUMENTED DEFERRALS.**
  Upgrade, migration / data preservation and audio / Bluetooth approved;
  TalkBack U-1 / U-2 **waived for v1.3.0, not passed**; Perfect Day sound
  and wired headphones accepted as not run; the 1 s cutoff accepted as
  not reproducible; the OxygenOS Focus Guard background delay accepted
  as a documented limitation (known; in the release notes); the four
  historical iOS smokes accepted as pre-existing. It authorizes neither
  the merge nor publication. [docs/PHASE_12I.md § W](docs/PHASE_12I.md#w-gate-i--owner-final-decision-30-november-2026).
- **At the Gate I decision** (30 Nov 2026), PR #32 was still open and
  Gate P not authorized; the bullets above are the qualification record.
- **Merged** afterwards as PR #32 (30 Nov 2026 15:24 UTC, `bba684b`, tree
  identical to the final head `e3d1988`; no GitHub review recorded on the
  PR). PR-head CI 46443814346 and post-merge CI 46449901323 green, both
  jobs.
- **Gate P (separate owner authorization, 30 Nov 2026, after the
  merge): approved, executed and verified.**
  - `flutter clean` + release script on `bba684b` (2,460 / 2,460) gave
    the same bytes as the qualified candidate; the signing checkout was
    restored.
  - Annotated tag `v1.3.0` on `bba684b`; draft `463640175` with the
    corrected body and exactly the two assets, downloaded and compared.
  - Published 16:47:50 UTC as a full, latest release.
  - Unauthenticated `releases/latest`, public download, checksum, signer,
    permissions and components verified.
  - The Release body (not the tagged file) adds the Perfect Day /
    wired-headphone / one-second-cutoff / TalkBack disclosures.
  - The in-page `#updating-from-v120` link doesn't scroll on the Release
    page (cosmetic; not fixed).
  - Phone update check NOT RUN (optional, not authorized).
  - [docs/PHASE_12I.md § X](docs/PHASE_12I.md#x-publication-outcome-gate-p).

## Phase 12H (v1.3.0 integration, accessibility, migration and regression, merged)

Matrix, evidence, decisions and the 12I handoff:
[docs/PHASE_12H.md](docs/PHASE_12H.md). Baseline `main` `20712d2` (PR #30
merged, CI 45388828817 green); branch
`phase/12h-v1.3-integration-hardening` (worktree `~/labs/NextRep-12H`). No
new feature, schema, backup format, permission, dependency, network or
version change (one Restart rule clarified by defect D-2, decision H-1);
no phone, no signing, no release.

- **Together:** the seven v1.3 features in one flow on a real SQLite file
  with process reconstruction (saved setup → reorder → reopen → start →
  log → review / calendar → Freeze scheduled → paused → Resume → a second
  pause → Restart → ended history → typed deletion), plus Seasonal late
  join and Week 13 / Day 92 / a 400-day pause.
- **Same numbers everywhere:** a checker comparing Today, Journey,
  Calendar, all 13 reviews, Summary / History, Insights and the raw XP
  ledger with the spec's identities, read-only; the spec's §§ 12.5.1 /
  12.5.2 examples reproduced exactly on real Drift; 16 generated histories.
- **Migration:** whole chains v1 → v7 and v3 → v7, every pre-existing row
  and value compared; v6 → v7 kept. **Backups:** genuine format 1, 2 and
  (new, written by v1.2.0's own code) 3; two complex format-4 round trips
  with every table compared; v1.2.0's own reader refuses format 4.
- **Accessibility:** a 75-test sweep of the remaining v1.3 surfaces (7
  layouts, guidelines, reduced motion on 11 screens), destructive
  consequences announced before confirmation, midnight with 7 more screens
  open. Emulator TalkBack by explore-by-touch on every v1.3 surface; a
  completion sound emitted with TalkBack on; speech continuity and swipe
  order unresolved (12I).
- **Defects fixed:** D-1 Cancel Setup / Replace Data text 2.7:1 → 6.7:1;
  D-2 Restart refused on a resume day (now ends on that day, like Day 1).
- **Results:** 2,436 Flutter tests pass (2,311 + 125 new), 87 JVM; 7 of 7
  mutations detected; release audit = the same 7 permissions; profile
  timings recorded (not gated). CI timeout 20 → 30 min.
- **Gate H (24 November 2026):** the owner approved H-1 (a restart on a
  resume date counts that date as lived), H-2 (D-1's dark text), H-3
  (reorder drag animations kept for v1.3), H-4 (30-minute CI timeout),
  H-5 (copy C-1 and C-2) and H-6 (TalkBack, headphones, OxygenOS and
  physical-device items deferred to 12I), and accepted the unchanged
  limitations. Copy: C-1 the hub's button now "Cancel Setup"; C-2
  Restart says "7 habits (4 on)" from each habit's latest configuration
  (what Restart copies); C-3 and C-5 kept; C-4 deferred. 2,445 Flutter
  tests pass (9 new), 87 JVM. See
  [docs/PHASE_12H.md § 20](docs/PHASE_12H.md#20-gate-h-corrections-c-1-c-2).
- **Still open for 12I:** U-1 TalkBack speech with a completion sound,
  U-2 TalkBack swipe order on a device, U-4 headphones / OxygenOS / the
  1 s rule on a phone, U-8 phone timings.
- **Merged:** PR #31 squash-merged on 25 November 2026 as `138fc6f`
  (final head `67602902055001193d8b4547739665aaa2b05182`); post-merge CI
  run [45535474488](https://github.com/arunachaleswaranms/NextRep/actions/runs/45535474488)
  green, both jobs ("Format, analyze and test"; "Android builds and
  permission audit"). Gate H approved, H-1 … H-6 including the copy
  corrections C-1 and C-2. Final head: 2,445 Flutter tests, 87 JVM tests.
  U-1, U-2, U-4 and U-8 handed to 12I.

## Phase 12G (v1.3.0 completion sounds, merged)

Contracts, sound sources, qualification evidence and the Gate G checklist:
[docs/PHASE_12G.md](docs/PHASE_12G.md). Baseline `main` `a9e5607` (PR #29
merged, CI 45109820746 green); branch `phase/12g-v1.3-completion-sounds`
(worktree `~/labs/NextRep-12G`). No schema, migration, backup format,
permission, dependency, notification channel, XP, streak, achievement or
version change; the existing `feedback_preferences` row and format-4
backup field are reused. No phone, no signing, no release.

- **Sounds:** six original files (three sets × habit / Perfect Day),
  16-bit mono WAV, 125,064 bytes in total, synthesised by
  `tool/sounds/generate_completion_sounds.dart` (Dart SDK only; CI checks
  they reproduce). Artistic acceptance pending the owner's listening.
- **Engine:** `CompletionFeedback` plays only on a saved incomplete →
  complete transition from `TodayScreen._perform` (the commit's ledger);
  Perfect Day sound instead of the habit sound; one sound per 500 ms (and
  never over one still playing), one per habit per 3 s, dropped not
  queued; monotonic clock; never awaited by the action; haptics unchanged.
- **Native:** Android `SoundPool` (sonification attributes, one stream,
  no audio focus, explicit silence on silent / vibrate / any Do Not
  Disturb) on its own channel `com.nextrep.nextrep/completion_sound`; iOS
  `AVAudioPlayer`, ambient session (build and launch smoke only).
- **Settings:** Sound & Feedback (`/settings/sound`) from Today, the hub,
  Arc History and About. Today's header now wraps its buttons under the
  title when they don't fit (a defect the extra button caused at 360 dp).
- **Qualification:** 99 new Flutter tests (2,283 pass), 16 new JVM tests
  (87 pass), 4 of 4 mutations detected; an independent pre-PR review
  (two small fixes); disposable API 36 emulator with
  the device's real audio output captured over the emulator's gRPC
  `streamAudio`: audible in normal ringer mode, nothing emitted in silent,
  vibrate and all three Do Not Disturb modes, music not ducked or paused,
  rapid taps one sound, Perfect Day one sound, R8 release build plays.
  TalkBack audibility, headphones, iOS playback and OxygenOS unresolved.
- **Review correction G-R1 (stale playback):** a sound waiting for its
  setting read could still play after the user left Today (another tab,
  a pushed page), the Arc was restarted or ended, a restore replaced the
  app epoch, or the app went to the background; likewise a preview after
  leaving Sound & Feedback. Each request now carries its screen's
  `SoundOrigin`, cancelled (for good) when the router's top page or tickers
  leave that screen, the app leaves `resumed`, the epoch or (Today) the
  Arc changes, or the screen is disposed; the engine checks it after the
  read and immediately before playback. A cancelled request takes no
  throttle window and marks no Perfect Day. 28 new tests (2,311 Flutter
  pass), 10 of 10 guard mutations detected, an independent cold review,
  and a disposable-emulator check (completion or choice followed at once
  by navigation or Home: saved, no sound; controls sound). Native players,
  sounds and stored data unchanged.
- **Gate G (owner): APPROVED on 24 November 2026** (recorded in Phase
  12H from the owner's brief): all six original sounds after listening;
  the names Ice Crystal, Summit Spark and Warm Ember; sounds on by
  default with Ice Crystal selected; the remaining Gate G implementation
  decisions of [docs/PHASE_12G.md](docs/PHASE_12G.md#gate-g-outcome); the
  documented device-qualification deferrals (TalkBack audibility,
  headphones, OxygenOS, iOS playback) carried to 12H / 12I. G-R1
  resolved.
- **Merged** as PR #30 (`20712d2`, 24 November 2026; final head
  `a1147a4`); post-merge CI run 45388828817 green, both jobs. No release
  was created.

## Phase 12F (v1.3.0 Restart and optional Arc deletion, merged)

Contracts, wording and evidence: [docs/PHASE_12F.md](docs/PHASE_12F.md).
Baseline `main` `b751dff` (PR #28 merged, CI 45047072621 green); branch
`phase/12f-v1.3-restart-delete` (worktree `~/labs/NextRep-12F`). No
schema, migration, backup format, Focus Guard native, permission,
dependency, XP, achievement or version change; no phone, no signing, no
release.

- **Restart:** "Restart with this setup" (Habits, paused Today; Seasonal:
  "Start a Rolling Arc with this setup"), typed RESTART (trimmed,
  case-sensitive). One Drift transaction re-checks everything (the active
  unfinished arc, not over today, the date and last day shown, the clock
  guard), ends the old arc on its **last lived day** (`closed_on`),
  removes an open freeze, and starts a Rolling arc on Day 1 today with
  each habit's latest configuration (pending revision included); read
  back and rolled back on any mismatch. The old arc keeps every other row.
- **Delete:** a separate typed-DELETE screen after a restart that chose
  "Delete my old Arc…", or from any finished arc's summary (replaces the
  v1.2 dialog, O11). One transaction by the arc's id; never an active
  arc; nothing stored if the user leaves.
- **History:** "Ended early · Day N of 92" in Arc History and the Summary;
  never completed, no Summit; reviews to `closedOn`.
- **Qualification:** 210 new tests (2,183 Flutter, 71 JVM pass); failure
  injection at every write; 48 generated histories against an oracle;
  layout sweep 10 scenes × 7 layouts (two defects found and fixed);
  mutation check 16/17 detected (1 equivalent); disposable API 36
  emulator journey (Keep, scheduled and paused restarts, kill between
  restart and deletion, DELETE, 2×/landscape/small screen), AVD deleted.
- **Merged** as PR #29 (`a9e5607`, 23 November 2026; final head
  `c76dc7b`); post-merge CI run 45109820746 green, both jobs.

## Phase 12E2 (v1.3.0 Freeze and Resume, merged)

Contracts, wording and evidence: [docs/PHASE_12E2.md](docs/PHASE_12E2.md).
Baseline `main` `dcde6b3` (PR #27 merged); branch
`phase/12e2-v1.3-freeze-resume` (worktree `~/labs/NextRep-12E2`). No
schema, migration, backup format, Focus Guard native, permission,
dependency, XP, achievement or version change; no phone, no signing, no
release.

- **Freeze:** "Pause Arc" (Today ⋮ and Habits) for an active Rolling Arc,
  never Seasonal, never on Day 92, never while scheduled or paused; always
  from tomorrow; refused with the dates named while the phone's date is
  behind the history (clock guard re-checked in the transaction).
  Scheduled banner with Cancel pause until midnight.
- **Paused Today:** "Arc paused", since / duration, last lived day, the
  next day number, Resume Arc, links to Journey, Journal and Arc History;
  Focus Guard's card stays. Nothing can be tracked, edited or reflected on
  a paused date. A date moved back into a past pause shows "Continues on".
- **Resume:** today becomes the next challenge day; the end date moves by
  the paused dates; one transaction; nothing shown as resumed before it
  is stored. Reminders re-planned straight after each action.
- **One transaction per action** (`WinterArcRepository.changeFreezes`):
  at most one `arc_freezes` row and, on Resume, `end_date`; read back and
  validated, or rolled back.
- **Proof:** 126 new tests (53 real-Drift transaction tests incl. failure
  injection, 2,000 generated histories, 11 whole-app flows, a full-table
  read-only gate, a 49-case layout sweep plus guideline and semantics
  checks); 12 of 12 deliberate defects detected; emulator qualification on
  a disposable API 36 AVD (midnight with the app open, kill, reboot,
  reminders 55 → 5 → 0 → 55, the pending goal revision applying on the
  resume date, Focus Guard untouched).
- **Gate E2 review (22 November 2026):** wording accepted except one
  change (R3: "Saved. Applies on your next challenge day."). **R1:** Cancel
  pause now only on the scheduling day, with the clock guard and the clock
  not earlier than the request or the Arc's latest recorded write, all
  inside the transaction; residual limitation documented (a clock set back
  to later on the scheduling day, after the last write, can't be detected
  offline). **R2:** date ranges read "– pause scheduled" until the pause
  begins. 22 more tests (148 in total for 12E2); 1,973 Flutter and 71 JVM
  tests pass.
- **Gate E2 (owner): APPROVED on 22 November 2026**, after the review
  corrections (head `b1f4173`, CI run 45025404878 green): the Freeze and
  Resume behaviour qualified on the emulator, the pause wording with the
  R3 change, the R1 Cancel rules with their residual limitation, the R2
  date ranges, and Resume on the first paused date removing the empty
  pause. It was pending until that sign-off. See
  [docs/PHASE_12E2.md](docs/PHASE_12E2.md#gate-e2-outcome).
- **Merged** as PR #28 on 22 November 2026 (`b751dff`, final head
  `bc11022`); post-merge CI run 45047072621 green. No release.

## Phase 12D (v1.3.0 habit ordering, saved setup, Confirm & Start, merged)

Contracts, copy and evidence: [docs/PHASE_12D.md](docs/PHASE_12D.md).
Baseline `main` `fa5ad0f` (PR #26 merged); branch
`phase/12d-v1.3-setup-control` (worktree `~/labs/NextRep-12D`). No schema,
backup, Focus Guard native, permission, dependency, XP, achievement or
version change; no phone, no signing, no release.

- **Order:** `HabitRepository.reorderSetupHabits` (one transaction, exact
  id set, setup only) behind drag, Move up / Move down and screen-reader
  actions; failures restore the stored order.
- **Saved setup:** the existing `setup` session; Save for Later writes
  nothing; the hub `/setup/saved` is a setup's launch home; Review Setup
  `/setup/review` is read-only; Confirm & Start `/setup/confirm` is the only
  UI that starts an Arc, with the shown date checked by the service.
- **Proof:** 141 new tests (transactions and rollback, process death,
  formats 1–4, dates and Seasonal rules, midnight, double confirmation,
  read-only gate, routes, 64-case layout and guideline sweep, 3 D1
  contrast tests); 1,825 Flutter and 71 JVM tests pass locally.
- **Independent review:** D1 fixed (primary-button text now about
  6.9:1, was 2.61:1; contrast tested with no exemptions); Rolling editor
  header "Your 92-day Arc begins when you confirm the start."; reduced-
  motion reorder animation recorded for 12H, not resolved.
- **Independent technical re-review:** passed; D1 resolved
  (owner-reported, 22 November 2026).
- **Gate D (owner): APPROVED on 22 November 2026**, after the review
  corrections (head `f91643e`): the Gate C-consistent "Days with nothing
  logged show as No progress.", "Your 92-day Arc begins when you confirm
  the start." and all other setup, ordering, Save for Later, Review Setup
  and Confirm & Start wording. It was pending until that sign-off. See
  [docs/PHASE_12D.md](docs/PHASE_12D.md#gate-d-outcome).
- **Merged** as PR #27 (`dcde6b3`, 22 November 2026, final head
  `d764419`); post-merge CI run 44994020321 green (both jobs). No
  release.

## Phase 12C (v1.3.0 Arc Consistency Calendar, merged)

Contracts, copy and evidence: [docs/PHASE_12C.md](docs/PHASE_12C.md).
Baseline `main` `f10fd75`; branch `phase/12c-v1.3-arc-calendar`
(worktree `~/labs/NextRep-12C`). Read-only: no schema, backup, Focus
Guard, permission, dependency, XP, achievement, route, tab or version
change; no phone, no signing, no release.

- **Calendar** (`ArcCalendar`, `ArcCalendarView`): a Path | Calendar
  switch on the Journey (not persisted) shows the loaded `JourneyOverview`
  as 13 Arc-week blocks of 92 cells (Week 13: 8), each cell the Journey's
  own `JourneyDay` (no second classifier); headings with dates and settled
  full-day counts open the 12B review routes; pause rows between days;
  ended Arcs' later days "Not reached"; late-join days neutral.
- **Proof:** every table identical after every Calendar operation
  (active, completed, ended, paused and late-joined Arcs); zero extra
  `loadArc`, session, progress or achievement reads on switching; state
  equality with the Journey for 2,000+ generated calendars; outlines
  ≥ 3:1 and text ≥ 4.5:1 against `surface`; a 35-run layout sweep.
- **Gate C (owner): APPROVED on 19 November 2026.** "Missed" → "No
  progress" (copy only; the state stays `missed`), "Pause starts [date]",
  "No finished days yet" and all other Calendar wording, as implemented at
  `db1f40c`. See
  [docs/PHASE_12C.md](docs/PHASE_12C.md#gate-c-outcome).
- **Independent technical review:** passed (owner-reported). Merged as
  PR #26 (`fa5ad0f`, 18 November 2026).

## Phase 12B (v1.3.0 Weekly Arc Review, merged)

Contracts, copy and evidence: [docs/PHASE_12B.md](docs/PHASE_12B.md).
Baseline `main` `7e5ece4`; branch `phase/12b-v1.3-weekly-review`
(worktree `~/labs/NextRep-12B`). Read-only: no schema, backup, Focus
Guard, permission, dependency, XP, achievement or version change; no
phone, no signing, no release.

- **Arc weeks** (`ArcWeeks`): 13 weeks (Week 13 = Days 85–92), dates from
  the freeze-aware `dateOfDay`; day classes neutral / not reached /
  upcoming / open / settled and week statuses before joining / not reached
  / complete / in progress / paused / upcoming (spec § 12.3).
- **Weekly Review** (`WeeklyReview`, `WeeklySummaryRules`): settled-day
  totals (habit completion, consistency, full, Perfect and Minimum Days,
  ledger XP), Today so far apart, exact-ratio highlights, nine summary
  kinds with the approved copy. Opened from the Journey header ("Week N
  review"): `/journey/review?week=N` and `/arc/:id/review?week=N`.
- **Proof:** every table identical after every review operation; one
  `loadArc` per load; XP and day partitions (§§ 12.5.1–12.5.2) on worked
  examples, generated Arcs of every status and real-Drift clock rollbacks.
- **Gate B (owner): APPROVED on 18 November 2026.** The summary copy as
  implemented at `79e05ee`, including all three 12B decisions (ended Arc
  HIGH without "summit", the empty paused week, the full STEADY
  in-progress sentence). See
  [docs/PHASE_12B.md](docs/PHASE_12B.md#gate-b-outcome).
- **Merged** as PR #25 (`f10fd75`) on 18 November 2026. No release.

## Phase 12E1 (v1.3.0 lifecycle foundation, merged)

Contracts, findings and evidence: [docs/PHASE_12E1.md](docs/PHASE_12E1.md).
Baseline `main` `933960c`; branch `phase/12e1-v1.3-lifecycle-foundation`.
No user-facing feature, screen, setting or sound; nothing can create a
freeze or an ended Arc yet. Version `1.2.0+3`; no release, no phone.

- **Schema v7**, one additive v6 → v7 step: `arc_freezes` (one open
  interval per Arc), `winter_arc_sessions.closed_on`,
  `feedback_preferences`. The step is atomic (DDL and `user_version`
  together): a failed upgrade leaves v6 intact and is retried.
- **Backup format 4** (write 4, read 1–4): `ended`, `closedOn`,
  `freezes`, `feedback`. Formats 1–3 keep their frozen fields and
  statuses; they restore with no pause and keep the device's sound
  setting. Restore stays one transaction.
- **Domain:** `WinterArcStatus.ended` (never completed, no Summit);
  `ArcFreeze` intervals; the freeze-aware mapping (`dateOfDay`,
  `dayNumberOf`, `isParticipatingOn`, `participatingDatesThrough`,
  `isOverOn`, `positionOn`, `isOpenOn`); every § F1 reader and § F2
  status site reviewed; the AD19 clock guard (read-only). Zero-freeze
  results are exactly v1.2.0's (property tests).
- **Focus Guard** native gate 6 → 7 (exact version), JVM-tested.
- Tests: 5 new files; old tests changed only in version constants.
- **Review corrections R1, R2** (after `85f78b7`): an ended Arc's Journey
  marks no day as today (its last day is settled, even on its own date)
  and its trail never reaches the Summit; achievement sync, reconcile and
  the catalog backfill never write to an ended Arc. Active and completed
  behaviour unchanged. See
  [docs/PHASE_12E1.md](docs/PHASE_12E1.md#independent-review-corrections-r1-r2).

## Phase 12A Addendum (v1.3.0 Arc Control and Personalization, merged)

Documentation only:
[docs/PHASE_12A_ADDENDUM.md](docs/PHASE_12A_ADDENDUM.md),
[docs/ARC_CONTROL_SPEC.md](docs/ARC_CONTROL_SPEC.md), § 12 of
[docs/ARC_MOMENTUM_SPEC.md](docs/ARC_MOMENTUM_SPEC.md) and a revised
[docs/V1_3_ROADMAP.md](docs/V1_3_ROADMAP.md). No production code, test,
dependency, permission, schema, backup-format or version change; no
device, emulator, APK or audio asset. Baseline `main` `64d77e0`. The
expanded scope is **proposed** until the owner passes Gate A2.

- **Five features added to the v1.3.0 plan** (target name unchanged, Arc
  Momentum): habit ordering in setup; saved setup with a start
  confirmation; Freeze / Resume for Rolling Arcs; Restart with the same
  setup and an optional deletion of the old Arc; completion sounds.
- **Ordering:** reuses `habits.sort_order`; one new repository write;
  setup only. No schema or backup change.
- **Saved setup:** the persisted `setup` session already is the draft
  (saved on every change, reopened at launch, Day 1 assigned at Start,
  seasonal rules enforced in the domain). New: a saved-setup hub, Review
  Setup and Confirm & Start. No schema or backup change.
- **Freeze:** feasible without rewriting history. Freeze intervals are
  stored; the day number is derived; a freeze starts at the next local
  midnight; resuming makes today the next day and moves the last day
  later. Paused dates are not days of the Arc. Never for Seasonal Arcs.
  Focus Guard stays independent.
- **Restart:** one transaction ends the current Arc as `ended` (kept,
  "Ended early", never "Completed", no Summit) and starts a new Rolling
  Arc on Day 1 from the current effective setup, after typing RESTART.
  A Seasonal Arc restarts as a Rolling Arc.
- **Deleting the old Arc:** optional, never preselected, a separate step
  after the restart with its own typed DELETE; whole-Arc deletion, as
  exists today for completed Arcs.
- **Sounds:** on a saved incomplete → complete transition only;
  throttled; three original sets; a native player with no new dependency
  recommended; follows the phone's silent mode (to be measured on
  devices).
- **Database migration: YES, schema v7** (additive: `arc_freezes`,
  `winter_arc_sessions.closed_on`, `feedback_preferences`). **Backup
  format: YES, format 4** (write 4, read 1–4; v1.2.0 rejects it safely).
  Focus Guard's native schema gate (`FocusGuardStore.SCHEMA_VERSION`)
  must move to 7 with it.
- **Weekly Review and Calendar:** rules unchanged; dates come from a
  day ↔ date mapping; paused and ended states added (spec § 12). The XP
  ledger split is preserved.
- **Recommended order:** 12E1 (foundation) → 12B → 12C → 12D → 12E2 →
  12F → 12G → 12H → 12I, with a staged v1.3.0 / v1.4.0 fallback. Version
  stays `1.2.0+3` until 12I (`1.3.0+4`).
- Sixteen owner decisions (O1–O16) wait at Gate A2.
- **Independent review of `1ca8510`: three findings, resolved in the
  documents.** F1: a freeze starts tomorrow (`today + 1`) whatever goal
  edits are pending; goal revisions are configuration, not activity, and
  are never re-dated. F2: an ended Arc's `closed_on` is its last lived
  day, never a date with only a pending revision and never after today.
  Both Freeze and Restart are refused, storing nothing, while the phone's
  date is earlier than the latest logged day. F3: the XP ledger split is
  restated for every Arc status (an ended Arc has no open day), with a
  proof and worked examples. Required regression tests are listed for
  the later phases.
- **Independent review of `fc2384b`: finding F4, resolved in the
  documents.** The day-count, consistency and Perfect Day identities are
  restated on one partition of the elapsed dates (settled and open), with
  `openToday` false for ended Arcs and paused dates, so an ended Arc's
  last day is counted once. Completed-Arc rollback behaviour is kept.
- **Independent review of `f456fa1`: finding F5, resolved.** Three
  acceptance criteria (addendum F4-1, spec R19 and R9) reworded to match
  spec § 12.5.2: an ended Arc's `closedOn` counts only once the local
  date has reached it. No rule or formula changed.

## Phase 12A (v1.3.0 Arc Momentum planning, merged)

Documentation only: [docs/PHASE_12A.md](docs/PHASE_12A.md),
[docs/ARC_MOMENTUM_SPEC.md](docs/ARC_MOMENTUM_SPEC.md),
[docs/V1_3_ROADMAP.md](docs/V1_3_ROADMAP.md). No production code, test,
dependency, permission, schema, backup-format or version change; no
device, emulator or APK used.

- **Guaranteed for v1.3.0:** Weekly Arc Review (12B) and Arc Consistency
  Calendar (12C), both read-only views of existing history.
- **Week model:** Arc-relative weeks. 13 weeks; Week 13 = Days 85–92.
  Pre-join days are neutral, future days never count, and today is shown
  "so far", outside the totals.
- **Metrics:** headline "Habit completion" (completed / scheduled
  habit-days). "Consistency" keeps its app-wide meaning (full days / days)
  for the week. XP is read from the ledger. Deterministic, local summary
  rules; nothing generated or stored.
- **Calendar:** a Path / Calendar switch in Journey, 13 week blocks,
  using the existing `JourneyDayState` (no second classifier) and zero
  extra queries.
- **Database migration: NO. Backup-format change: NO** (schema v6, format
  3 kept).
- **Weekly Focus: DEFER** (it would need schema v7 + backup format 4).
  **Android widget: DEFER** (a separate v1.4 feasibility phase).
- Roadmap 12B–12F with approval gates A–G, as merged in PR #22
  (`64d77e0`). The Phase 12A Addendum above proposes the expanded plan.
- Author and committer of every commit:
  `Arunachaleswaran M S <arunachaleswaranms@gmail.com>` (repo-local
  config). No AI or co-author trailers.

## Phase 11F (v1.2.0 release qualification, merged and published)

Record, evidence and gates: [docs/PHASE_11F.md](docs/PHASE_11F.md). No
feature, permission, dependency, schema or backup-format change.

- Version **1.2.0+3** (`appVersion` 1.2.0); package `com.nextrep.nextrep`,
  minSdk 24; schema **v6**; backup write **3** / read 1, 2, 3; signer
  unchanged.
- Release notes [docs/releases/v1.2.0.md](docs/releases/v1.2.0.md); README,
  CHANGELOG, PRIVACY, DIRECT_DISTRIBUTION and a fresh v1.2.0 section in the
  release checklist.
- New `test/app/phase11f_release_test.dart` (17): release identity, the
  platform's installed version, v1.2.0 against a GitHub that lists v1.1.0
  (newer build), v1.2.0 (up to date) or a synthetic v1.3.0 (available /
  not ready), invalid metadata, no request before a tap, backups from this
  build.
- Signed candidate (permanent key, `bc4009f`): `NextRep-v1.2.0-android.apk`,
  66,360,265 bytes, SHA-256
  `e384762832a8c3fa697e84fc4951c9adfd48fa65c7bce52e66723b4883bde3e2`,
  byte-identical across two clean builds.
- Emulator (a disposable API 36 AVD; `emulator-5554` and its official
  v1.1.0 untouched): the published v1.1.0 with real v5 data updated in
  place by the signed candidate; every v5 row identical after v6.
- Physical OnePlus CPH2707 (Android 16), owner-authorized, 17–18 October:
  verified format-2 backup first; `adb install -r` of the signed candidate
  over the official v1.1.0 (same signer, `firstInstallTime` unchanged);
  user data identical before and after (screens and normalized backups);
  format-3 export; Hydration Coach and Focus Guard (real deliveries,
  natural runs, Usage Access and notification revoke / regrant,
  force-stop, reboot) and all four notification kinds; update check 0
  bytes until the tap. No defect. OxygenOS delivered `BOOT_COMPLETED`
  ~10 min after boot (recovery followed it). Settings restored.
- Merged as PR #20 (`8ab0c43`), main CI green. Published 18 October 2026
  after the owner's separate authorization: `flutter clean` + release
  script on `8ab0c43` (1265 / 1265) gave the same bytes as the qualified
  candidate; annotated tag `v1.2.0` on `8ab0c43`; draft with the two
  assets verified, then published as a full release. Unauthenticated
  public download, checksum, signer and `releases/latest` verified. The
  phone's post-publication update check was NOT RUN (phone not
  reachable).

## Phase 11E (integration and regression qualification, merged)

Matrix, evidence and the Phase 11F handoff:
[docs/PHASE_11E.md](docs/PHASE_11E.md). No feature added. Merged as PR #19
(`af0c883`).

- Qualified the merged v1.2 source as one app: core Arc, habits, XP and
  Minimum Day; Smart Hydration; Focus Guard; the manual update check;
  every notification family at once; migrations, backups and restore;
  dates, midnight, time zones and the Android lifecycle; privacy,
  permissions and builds.
- New CI suites in `test/integration/` (104 tests): the cross-feature
  restore on a real SQLite file (worker claim SQL from Kotlin, no HTTP
  client, a restore meeting a held write lock fails as a whole), the real plugin-backed scheduler
  never removing a shown notification of any family, lifecycle and dates
  with everything on, the 34-step combined journey, and a layout sweep of
  the integrated screens. iOS simulator smoke
  `integration_test/phase11e_ios_smoke_test.dart`.
- **One defect, fixed (D1, P2):** Focus Guard's budget row at 2× text on a
  phone broke "Combined daily budget" mid-word for budgets like "1 h 30
  min"; the value now moves under the title at large text. No P0 / P1.
- `flutter test` 1248 / 1248 (1144 + 104); native JVM 67 / 67.
- API 36 emulator (isolated `.qualification` package, official v1.1.0
  byte-identical before and after): natural Focus Guard nudge once a day,
  Hydration delivery, four families together, warm and cold taps, restore,
  reboot, force-stop, revocations, midnight, clock and zone changes, D1
  before / after, one manual check = the only app traffic. iOS builds and
  simulator smokes PASS. Physical device: deferred to Phase 11F.
- Version **1.1.0+2**, schema **v6**, backup format **3**, permissions,
  package and signer: unchanged.

## Phase 11D (About and manual update check, merged)

Contracts and evidence: [docs/PHASE_11D.md](docs/PHASE_11D.md).

- **About NextRep** at `/settings/about`, reachable in every state (History
  tab and standalone Arc History headers, a completed Arc's summary,
  onboarding, setup) and never redirected: identity, **Version / Build from
  the installed package** (`package_info_plus`, not `appVersion`), update
  guidance, privacy, the official repository, open-source licenses.
- **Manual-only check (Android):** one HTTPS GET to
  `api.github.com/repos/arunachaleswaranms/NextRep/releases/latest`, only
  on the user's tap; never at launch, resume, date change, in the
  background, from reminders, Hydration Coach, Focus Guard or restore.
  Single-flight, 10 s total, 256 KiB cap, no redirects, no credentials, no
  retries, nothing persisted. Tested by counting requests through the real
  controller and feed.
- Strict validation: stable `vX.Y.Z` tags only, `draft` / `prerelease`
  false, official `html_url`; the browser page is built from the validated
  version and opened externally only on tap. Newer release without
  `NextRep-vX.Y.Z-android.apk` and `.sha256` uploaded = "not ready yet".
  Distinct states for up to date, update available, newer build, no
  release, network, rate limit, GitHub error and invalid release.
- iOS: no feed is provided; About shows the version and that releases are
  Android only.
- Release permissions: 11C's set **plus `INTERNET`** (manual check only);
  url_launcher's in-app WebView removed. CI and the release script require
  the exact set and still forbid network state, foreground services,
  installs, every-package visibility, overlays, exact alarms, storage,
  media, contacts, accounts, camera and microphone.
- PRIVACY, README and DIRECT_DISTRIBUTION now describe the opt-in check;
  published v1.0.0 / v1.1.0 still have no `INTERNET`.
- Version **1.1.0+2**, schema **v6**, backup format **3**: unchanged.
- `flutter test` 1144 / 1144; native JVM 67 / 67. API 36 emulator:
  zero app traffic until a tap, live check "latest published v1.1.0",
  offline failure and retry, external browser, Focus Guard and Hydration
  Coach offline (isolated `.qualification` package; official v1.1.0
  untouched). iOS simulator run PASS. Physical device: not connected.

## Phase 11C (Focus Guard, merged)

Contracts, architecture and evidence: [docs/PHASE_11C.md](docs/PHASE_11C.md).

- **Focus Guard** (Android), off by default: the user picks apps from a
  launcher-only picker (`MAIN/LAUNCHER` `<queries>`, no
  `QUERY_ALL_PACKAGES`) and sets **one combined daily budget** (default
  60 min). It never blocks apps. Settings at `/settings/focus-guard`; a
  Today card shows `38 / 60 min`, remaining time and Shield strong / Near
  today's limit (≥ 80 %) / Budget reached. Visual only: no XP, streak,
  achievement or Perfect Day effect.
- Usage Access (AppOps) and notifications are separate and both shown.
  Settings are opened only from the user's tap. Today's usage comes from
  `UsageStatsManager.queryEvents` (local midnight → now), access checked
  before and after; unavailable is shown as such, never "0 min". No usage
  is stored.
- **Native WorkManager** job (`focus_guard_check`, unique, periodic
  15 min, KEEP) → a non-exported provider in a separate `:focus_guard`
  process reads Drift's own `nextrep.sqlite` (schema v6) with Android's
  SQLite; the main process never opens the DB natively.
- **One nudge per local day**: the notification is prepared, then the
  day claimed by an atomic, forward-only compare-and-set on
  `focus_guard_preferences.last_nudged_on`, then posted. A claim is never
  given back (an ambiguous `notify` failure keeps it); settings saves
  never overwrite it; denied notifications don't consume the day. Only
  exception: after a full restore, a user who turns Focus Guard on again
  may get a new nudge that day. Channel
  `focus_guard`; tap payload `focus_guard` → Today (home without an
  active Arc).
- Restore keeps apps and budget, leaves Focus Guard off and cancels the
  job. Schema **v6**, backup format **3**, version **1.1.0+2**: unchanged.
- Settings also reachable from Arc History, and from onboarding while it
  is on, so it can always be turned off without an active Arc.
- Qualifying the minified build found a startup crash (R8 full mode
  stripped Room's `WorkDatabase_Impl` constructor); fixed with
  `android/app/proguard-rules.pro`, and CI and the release script now
  check the release dex for it.
- API 36 emulator: 26-step matrix PASS on an isolated `.qualification`
  package (official v1.1.0 untouched), including a natural periodic run,
  one real nudge per day, revocation, reboot, kill, force-stop and day
  rollover. Physical device: deferred (not connected). iOS builds PASS.
- `flutter test` 976 / 976; native JVM tests 67 / 67.
- Release permissions: v1.1.0's plus `PACKAGE_USAGE_STATS` and
  `WAKE_LOCK`; WorkManager's `FOREGROUND_SERVICE`, `ACCESS_NETWORK_STATE`
  and `SystemForegroundService` removed. CI and the release script now
  audit an exact permission allowlist and the merged components.

## Phase 11B (Smart Hydration and v1.2 persistence, merged)

Contracts, algorithm and evidence: [docs/PHASE_11B.md](docs/PHASE_11B.md).

- **Hydration Coach**, off by default, in Reminders: Gentle / Balanced
  (default) / Supportive = up to 3 / 4 / 5 nudges a day; active hours
  08:00 – 20:00 by default, a same-day window of 8 to 18 hours.
- Paces against the Arc's **built-in Water habit** (stable id `water`, any
  title; a custom "Water" never counts) and its effective target per date
  via `DayRules`: revisions, enabled state, Minimum Day. No separate goal.
- Checkpoints `min(mode, target)` from 15 % to 90 % of the window, each
  expecting its share; ±15 min deterministic FNV-1a variation; nudges only
  when behind pace, still ahead and not within 45 min of a Water log.
- One reconciliation plans daily + reflection + hydration; re-run after
  every change to the active Arc. Hydration horizon 7 days: **≤ 63**
  pending. Payload `hydration` → Today; channel `hydration_coach`.
- **Schema v6** (additive v5 → v6) and **backup format 3** (write 3, read
  1 + 2 + 3). Restore turns every reminder, Hydration Coach and Focus Guard
  off. Focus Guard tables and backup shape exist; the feature is Phase 11C.
- Version **1.1.0+2**; release permissions and manifest identical to
  v1.1.0. `flutter test` 902 / 902.
- API 36 emulator: official v1.1.0 updated in place (live v5 → v6), a real
  hydration nudge delivered on time and opening Today, re-planning after
  logs, Minimum Day and Undo as specified. No physical device used.

## Phase 11A (v1.2 foundation and Focus Guard feasibility, merged)

Evidence, contracts and designs: [docs/PHASE_11A.md](docs/PHASE_11A.md).
No product feature, screen, setting, notification or permission.

- **v1.2 scope locked:** Smart Hydration (11B) and About + manual Check for
  updates (11D) guaranteed; Focus Guard (11C) was conditional.
- **FOCUS GUARD: GO.** On the API 36 emulator and the OnePlus (Android 16):
  Usage Access detected, granted and revoked through the real system
  switch; today's usage from UsageStats events (+62 s for a 60 s session,
  live, never backwards); a picker list equal to every launchable app
  (122 / 122) with a narrow `MAIN/LAUNCHER` `<queries>`, without
  `QUERY_ALL_PACKAGES`; WorkManager periodic checks every ~15 minutes
  with no foreground service, exact alarm or battery exemption (31
  overnight runs on the emulator); safe no-op after revocation; reboot
  restores the job; force-stop suspends it until NextRep is opened.
- Android answers usage queries without access with empty data, and
  revocation doesn't restart the app: access is re-checked around every
  query and nothing is cached.
- Platform-neutral foundation in `lib/domain/focus_guard/` and
  `lib/data/focus_guard_codec.dart`, tested with fakes (31 tests); not wired
  into the app, nothing persisted.
- The debug-only probe (separate `.feasibility` package) is in the branch
  history (`2013edd`) and removed (`7120e16`). Release manifest identical to
  v1.1.0.
- Version **1.1.0+2**, schema **v5**, backup write 2 / read 1 + 2: all
  unchanged. Schema v6 and backup format 3 are designed, not built.

## Phase 10D (v1.1.0 release qualification, released)

Evidence: [docs/PHASE_10D.md](docs/PHASE_10D.md). No product feature; one
review correction removed the repository link from share cards and their
caption.

- Version **1.1.0+2** (versionName 1.1.0, versionCode 2). Same application
  id, signing key, schema v5 and backup format 2.
- Release script and CI permission audit also reject media, contacts,
  accounts, camera, microphone and usage-access permissions.
- Signed candidate `NextRep-v1.1.0-android.apk`, 63,684,809 bytes, SHA-256
  `f6bf2a3a5f32a1d53c12d54764361a42f5201ac5d3a60bec2907e15ea2a2d779`,
  byte-identical across clean builds in the fixed local environment.
- Physical: the official v1.0.0 on the OnePlus updated in place
  (`adb install -r`, `firstInstallTime` unchanged, same signer); data
  intact without a restore; backups before and after hold identical data;
  share sheet and WhatsApp picker reached (nothing sent). The corrected
  candidate was installed over the earlier v1.1.0 build (`adb install -r`,
  Success, data intact) and its three cards and share caption re-checked:
  "Made with NextRep" only, no link.
- Emulator: backfill on a real v1.0.0 → v1.1.0 update (one combined
  celebration, completed Arc silent, historical dates, XP unchanged),
  templates in setup, Minimum Day return.
- PRIVACY.md covers share cards; release notes in
  [docs/releases/v1.1.0.md](docs/releases/v1.1.0.md).

## Phase 10C (v1.1, merged)

Evidence and rules: [docs/PHASE_10C.md](docs/PHASE_10C.md).

- **Six optional templates**: Hair Care, Skin Care, Eat Fruit, Nuts /
  Seeds, Stretch / Mobility and Reading. They have stable ids and their
  own icons and accents. They aren't starters. They're added only during
  setup, through the existing template path; a running Arc never gains a
  habit.
- **32 achievements** (15 before) in six categories: Progress,
  Consistency, Resilience, Habit Mastery, Reflection and Journey. New:
  14 / 30 / 50-day streaks, 25 Perfect Days, 7 Minimum Days, 14 / 30
  reflections, Day 14 / 60 / 75, and activity mastery keyed off built-in
  habit ids (No Junk Food runs; Workout, Water and Learning totals; Sleep
  Before). Still 0 XP.
- **Backfill:** the first achievement sync of an app session (and after a
  restore) reconciles every started Arc against the full catalog, dated
  when its history earned each one. Only the **active** Arc's newly
  backfilled catalog achievements may be celebrated, together, once, in one
  card. Completed Arcs are backfilled silently, including the latest
  completed Arc when it is shown as home. A Summit discovered during an
  actual close-out keeps its normal close-out celebration. Idempotent, with no migration flag. Phase 10A's provisional
  current-day unlocks hold for all 32.
- The Achievements screen is grouped under category headings.
- A v1.1 backup holding a new unlock can't be restored into v1.0, whose
  validator rejects unknown keys (an existing rule). v1.0 backups restore
  on v1.1.

## Phase 10B (v1.1, merged)

Evidence and rules: [docs/PHASE_10B.md](docs/PHASE_10B.md).

- **Share cards**, always started by the user and handed to the system
  share sheet (`share_plus` 13.3.1): Today's Progress and My Arc from a new
  Share progress button on Today, and an unlocked achievement from its new
  detail sheet. Locked achievements can't be shared.
- Every card is a **1080 × 1350 PNG** from a fixed canvas, byte-identical
  on any device or text size. Built from persisted read models; sharing
  writes nothing.
- Today's Progress has non-persisted switches for habit names, XP & level
  and streak. No card ever carries reflections, moods, logged times
  (bedtime), reminder settings or calendar dates.
- The PNG is staged in app-private cache and deleted when the sheet closes;
  no storage, media, contacts or photo permission. Release permissions are
  unchanged from v1.0.0.
- **Motion:** the Minimum Day target change eases instead of snapping
  (keyed to target and mode, not to + / −); the share preview reveals once.
  Both honour reduced motion. Journey and celebrations are unchanged.

## Phase 10A (v1.1, merged)

Evidence and rules: [docs/PHASE_10A.md](docs/PHASE_10A.md).

- **Minimum Day is reversible while it is still today.** There is an Undo
  on the activation snackbar and a confirmed "Return to full targets" on
  the banner. Progress is kept; completion and XP are re-settled by
  `DayRules` (a Perfect Day bonus if every full target is met). Past days
  never change.
- **Today's achievement unlocks are provisional.** One that today's history
  no longer earns is removed; unlocks dated before today, and unknown keys,
  are never removed.
- **Sleep Before Target reads as "Last night's bedtime"**, counted for
  today, with an explanation. Its date semantics are unchanged. Custom
  clock-time habits keep neutral wording.
- Water / social-media reminders are v1.2 planning.

## Environment

- Flutter 3.47.5 stable / Dart 3.13.4 at `~/development/flutter` (not on
  PATH)
- Android builds: `JAVA_HOME=/opt/homebrew/opt/openjdk@21/libexec/openjdk.jdk/Contents/Home`;
  `apksigner` and `aapt2` from build-tools 36.0.0
- Physical Android: OnePlus CPH2707, Android 16 (API 36), wireless adb
- Emulator: AVD `RideLink_API36` → `emulator-5554`
- iOS: Xcode 27 beta, Swift Package Manager, iPhone 17 simulator (iOS 27)
- Integration tests: always pass `--no-uninstall`

## Release

| | |
|---|---|
| Version | Published: `1.3.0+4` (versionName 1.3.0, versionCode 4), latest; 1.2.0 (3), 1.1.0 (2) and 1.0.0 (1) before it |
| Tag | `v1.0.0` on `b3f9c5c`; `v1.1.0` on `7e563e2`; `v1.2.0` on `8ab0c43` (annotated, "NextRep v1.2.0"); `v1.3.0` on `bba684b` (annotated, "NextRep v1.3.0", object `e2a2442`) |
| Android `applicationId` | `com.nextrep.nextrep` (kept for update continuity) |
| Database schema | **v5** in v1.1.0; **v6** since Phase 11B, first released with v1.2.0; **v7** since Phase 12E1, first released with v1.3.0 |
| Backup | export `formatVersion` **2** in v1.1.0; from Phase 11B (v1.2.0): writes **3**, reads 1, 2 and 3; from Phase 12E1 (released in v1.3.0): writes **4**, reads 1–4 |
| License | MIT, © 2026 Arunachaleswaran M S |
| Signing certificate | `CN=Arunachaleswaran M S, OU=NextRep`, RSA 4096, valid 2026-10-08 to 2056-09-30 |
| Certificate SHA-256 | `65:B7:0C:D0:96:D1:BB:F2:C0:F5:0E:E0:2F:4B:55:97:46:25:CC:4C:DB:EA:D7:39:22:5F:06:75:AF:C8:F0:BA` |
| v1.0.0 APK | `NextRep-v1.0.0-android.apk`, 63,140,933 bytes, minSdk 24, targetSdk 36 |
| v1.0.0 APK SHA-256 | `03c76da2131d234877e68e9c19f47888b5b7e31a8e639e838e7f9851798c94b9` (reproducible) |
| v1.1.0 candidate | `NextRep-v1.1.0-android.apk`, 63,684,809 bytes, minSdk 24, targetSdk 36 |
| v1.1.0 candidate SHA-256 | `f6bf2a3a5f32a1d53c12d54764361a42f5201ac5d3a60bec2907e15ea2a2d779` (byte-identical across clean builds, fixed environment) |
| Release permissions | v1.1.0: `POST_NOTIFICATIONS`, `VIBRATE`, `RECEIVE_BOOT_COMPLETED`, app-private `DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION`; INTERNET, exact-alarm, storage, media, contacts, accounts, camera, microphone and usage-access permissions absent |
| Release permissions (v1.2.0) | v1.1.0's plus `PACKAGE_USAGE_STATS`, `WAKE_LOCK` (11C) and `INTERNET` (11D, manual update check only): exactly 7, audited on the signed and on the published APK |
| v1.2.0 APK | `NextRep-v1.2.0-android.apk`, 66,360,265 bytes, minSdk 24, targetSdk 36; qualified from `bc4009f`, rebuilt byte-identical from `main` `8ab0c43` (docs-only difference) |
| v1.2.0 APK SHA-256 | `e384762832a8c3fa697e84fc4951c9adfd48fa65c7bce52e66723b4883bde3e2`; **published** 2026-10-18 with its `.sha256`, public download verified |
| v1.3.0 APK | `NextRep-v1.3.0-android.apk`, 68,142,073 bytes, minSdk 24, targetSdk 36, the same 7 permissions; qualified from `9ce26ee` (Phase 12I), rebuilt byte-identical from `main` `bba684b` (docs-only difference) |
| v1.3.0 APK SHA-256 | `a706759703f8894c2ef33772bb7d48a04e23fb0685b0e0639ffce8997754ec7f` (byte-identical across three clean builds, fixed environment); **published** 2026-11-30 with its `.sha256` ([release](https://github.com/arunachaleswaranms/NextRep/releases/tag/v1.3.0), id `463640175`), public download verified |

The keystore and `android/key.properties` live only on the owner's machine
and are git-ignored. Key rules:
[docs/ANDROID_SIGNING.md](docs/ANDROID_SIGNING.md). Evidence:
[docs/PHASE_9.md](docs/PHASE_9.md).

## Results

| Gate | v1.3.0 (Phase 12I) | v1.2.0 (Phase 11F) | Phase 11D | Phase 11C | Phase 11B | Phase 11A | v1.1.0 (Phase 10D) | Phase 10C | Phase 10B | Phase 10A | v1.0.0 |
|---|---|---|---|---|---|---|---|---|---|---|---|
| format / analyze | clean / no issues | clean / no issues | clean / no issues | clean / no issues | clean / no issues | clean / no issues | clean / no issues | clean / no issues | clean / no issues | clean / no issues | clean / no issues |
| `flutter test` | **2460 / 2460** (+ 87 native JVM) | **1265 / 1265** (+ 67 native JVM) | **1144 / 1144** (+ 67 native JVM) | **976 / 976** (+ 67 native JVM) | 902 / 902 | **800 / 800** | **769 / 769** | 766 / 766 | 693 / 693 | 635 / 635 | 605 / 605 |
| Migrations / backup | 79 / 132 (v7; 1+2+3+4) | 52 / 90 (v6; 1+2+3) | 52 / 90 (v6; 1+2+3) | 52 / 90 (v6; 1+2+3) | 52 / 90 (v6; 1+2+3) | 39 / 76 | 39 / 76 | 39 / 76 | 39 / 71 | 39 / 71 | 39 / 70 |
| APK debug | PASS | PASS | PASS | PASS | PASS | PASS | PASS | PASS | PASS | PASS | PASS |
| APK release | **PASS, release key, reproducible** (7 permissions, = v1.2.0) | **PASS, release key, reproducible** (7 permissions) | PASS, 11C's + `INTERNET` | PASS, v1.1.0 + `PACKAGE_USAGE_STATS`, `WAKE_LOCK` | PASS, permissions = v1.1.0 | PASS, permissions = v1.1.0 | **PASS, release key, reproducible** | PASS (local) | PASS (local) | not built | PASS |
| iOS simulator / no-codesign build | PASS / PASS (+ About and v1.2 smokes; 4 stale historical smokes deferred) | PASS / PASS (+ 4 simulator smokes) | PASS / PASS (+ simulator run) | PASS / PASS | PASS / PASS | PASS / PASS | PASS / PASS | PASS (local) | PASS (local) | not run | PASS |
| Signed update continuity (physical, `adb install -r`, same key) | emulator rehearsal **PASS** v1.2.0 → v1.3.0 (v6 → v7, every row kept); **physical PASS** (OnePlus, data kept) | **PASS** v1.1.0 → v1.2.0, data kept; emulator rehearsal PASS | n/a (11F) | n/a (11F) | n/a | n/a | **PASS** v1.0.0 → v1.1.0, data kept | n/a | n/a | n/a | **PASS**, data kept |
| Physical smoke | **PASS** (sounds heard, Focus Guard, update check, reboot; TalkBack deferred by the owner) | **PASS** (incl. Hydration Coach, Focus Guard, notifications, update check) | deferred (not connected) | deferred (not connected) | not run | feasibility only (probe package) | **PASS** (incl. share sheet) | n/a | n/a | n/a | **PASS** |

Coverage of handwritten lib: 93.8% at v1.1.0 (93.3% at v1.0.0).
Earlier results: integration 7 / 7 on emulator-5554 and on the iPhone 17
simulator (Phase 8); iOS simulator and no-codesign release builds PASS
(Phase 8).

## Devices

- **Physical Android: PASS.** OnePlus CPH2707, Android 16.
  - Phase 8.5 ([evidence](docs/PHASE_8_5_PHYSICAL_ANDROID.md)): the full
    functional matrix, real notifications, reboot recovery, document-picker
    backups, 2× text, reduced motion and profile performance.
  - Phase 9 ([evidence](docs/PHASE_9.md#physical-android)): the
    release-key v1.0.0 install, signing switch, signed update continuity
    and smoke.
  - Phase 10D ([evidence](docs/PHASE_10D.md#physical-android)): the
    v1.0.0 → v1.1.0 in-place update, data survival, share cards and the
    system share sheet, backups before and after, 2× text and reduced
    motion.
  - Phase 11F ([evidence](docs/PHASE_11F.md#p-physical-oneplus-pre-upgrade-state)):
    the v1.1.0 → v1.2.0 in-place update with the signed APK later
    published, real v5 → v6 migration, data preservation, Hydration
    Coach, Focus Guard, notifications, the update check and format-3
    backups.
- **TalkBack:** deferred by the owner; not a blocker for direct
  distribution. Onboarding, Arc choice and habit setup were done with
  TalkBack in Phase 8.5; the node tree of every other screen was checked.
- **iOS:** source compatible; simulator builds and integration tests pass.
  No iOS release is planned, so physical iPhone, VoiceOver and Apple
  signing are not needed.

## Store documents

[docs/STORE_READINESS.md](docs/STORE_READINESS.md) and
[docs/STORE_METADATA.md](docs/STORE_METADATA.md) are kept as the Phase 7–8
record. Their open gates (identifiers for store registration, Play feature
graphic, screenshots, Data safety, App Store privacy, a hosted privacy
policy, Play App Signing, Apple signing) are **not current blockers**.

The Android system-backup policy is unchanged (`allowBackup` unset) and is
disclosed in [PRIVACY.md](PRIVACY.md).

## Remaining actions (owner)

1. Post-publication update check on the installed v1.2.0: authorized but
   NOT RUN by the qualification
   ([docs/PHASE_11F.md](docs/PHASE_11F.md#aj-publication-outcome-gate-d)).
   The owner has since reported doing it (owner-reported, not
   instrumented).
2. Publication-record PR #21: merged (`28db2af`).
3. Phase 12A: merged as PR #22 (`64d77e0`).
4. Phase 12A Addendum: independent review of the PR, then Gate A2
   ([docs/V1_3_ROADMAP.md](docs/V1_3_ROADMAP.md#approval-gates)): decide
   O1–O16
   ([docs/PHASE_12A_ADDENDUM.md](docs/PHASE_12A_ADDENDUM.md#m-owner-decisions-gate-a2)),
   merge. No implementation phase starts before that. (Done: Gate A2
   approved; Phases 12E1–12H merged as PRs #24–#31.)
5. Phase 12I: independent review of the PR; **Gate I**, the explicit
   decision on the physical OnePlus signed upgrade
   ([docs/PHASE_12I.md § R](docs/PHASE_12I.md#r-gate-i-physical-device-authorization-request));
   merge; then a **separate Gate P** authorization before any tag or
   release. (Done: Gate I approved with documented deferrals; merged as
   PR #32; Gate P executed and verified on 30 Nov 2026.)
6. Phase 13A: independent re-review of the revised planning PR (#34);
   **Gate 13A**: decide G1–G15 and the sub-decisions G2a, G7a, G7b, G10b
   ([docs/PHASE_13A.md § M](docs/PHASE_13A.md#m-gate-13a-owner-decisions));
   merge. No v1.4 implementation phase starts before that. (Done: PR #34
   merged as `751df2f`; Gate 13A recorded as a planning approval; Phase
   13B authorized.)
7. Phase 13B: independent review of the PR; Gate 13B
   ([docs/PHASE_13B.md](docs/PHASE_13B.md)); merge. Phase 13E1 and 13C
   need their own authorization. (Done: PR #35 merged as `7ae4b6c`;
   Phase 13E1 authorized.)
8. Phase 13E1: independent review of the PR; **Gate 13E1**: decide
   E1–E13
   ([docs/PHASE_13E1.md § 28](docs/PHASE_13E1.md#28-gate-13e1-owner-decisions)),
   including whether to adopt the spec corrections (E8, E9), the
   physical OxygenOS check in 13H (E10), and the risk acceptances E14
   and E15; merge. Phase 13C needs its own authorization.
9. Phase 13D: Gate 13D (D-G1–D-G13) and D12 copy sign-off, including
   the F1 notification copy
   ([docs/PHASE_13D.md § 25–§ 26](docs/PHASE_13D.md#25-gate-13d-decisions));
   merge. Phase 13E2 needs its own authorization. (Done: PR #38 merged
   as `aaf2d7d`; Phase 13D accepted as a whole; Phase 13E2 authorized.)
10. Phase 13E2: independent review of PR #39; **Gate 13E2**: decide
    E2-G1–E2-G11
    ([docs/PHASE_13E2.md § 31](docs/PHASE_13E2.md#31-gate-13e2-decisions)),
    including the § 33.5 large-text cell and the fallback wording.
    (Gate decided 9 Dec 2026: all approved, Option A for E2-G2, physical
    obligations retained,
    [§ 34](docs/PHASE_13E2.md#34-gate-13e2-outcome-owner-approval). PR
    #39 then merged as `576a3eb` on 11 Dec 2026 after the final
    independent review; Phase 13E3 authorized,
    [§ 35](docs/PHASE_13E2.md#35-merge-record-pr-39).)
11. Phase 13E3: the interactive Quick Hydration
    widget, qualified on emulators, with the independent review's
    corrections,
    [docs/PHASE_13E3.md](docs/PHASE_13E3.md); Gate 13E3 (E3-G1–E3-G12)
    approved by the owner for development after the final independent
    technical review of `78523ea`; Weekly Focus included in v1.4.0
    (E3-G11), subject to its specification and Phase 13F qualification.
    (Done: PR #40 merged as `643f9cc` on 13 Dec 2026, post-merge CI
    green; R-W6 and every physical-device and release-stage requirement
    retained; Phase 13F authorized,
    [§ 30](docs/PHASE_13E3.md#30-merge-record-pr-40).)
12. Phase 13F (merged, PR #41, `dee43a2`): Weekly Focus persistence,
    schema v8 and backup format 5 without UI,
    [docs/PHASE_13F.md](docs/PHASE_13F.md). The owner then authorized
    Phase 13G.
13. Phase 13G: the Weekly Focus UI,
    [docs/PHASE_13G.md](docs/PHASE_13G.md). (Done: PR #42 merged by the
    owner as `732c8fd` on 23 Dec 2026 after independent technical
    verification; post-merge CI 51357584092 green, both jobs. The
    individual Gate 13G decisions — copy, I1–I8, G13G-1 — were not
    separately stated; Phase 13H authorized.)
14. Phase 13H (PR open, unmerged): integration, accessibility, reliability and
    regression hardening,
    [docs/PHASE_13H.md](docs/PHASE_13H.md). Independent technical
    verification of the PR, the Gate 13H decisions (§ 22 of the record),
    then the owner's merge. Physical rows the owner declined or that were
    not run (TalkBack, large text, Focus Guard on the phone) remain open.
    Phase 13I needs its own authorization.
