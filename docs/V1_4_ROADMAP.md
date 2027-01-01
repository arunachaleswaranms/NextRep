# NextRep v1.4.0 roadmap: Arc Companion — Simpler, Smarter, Closer

Planned in Phase 13A ([PHASE_13A.md](PHASE_13A.md)). Feature rules are in
[UI_UX_V1_4_SPEC.md](UI_UX_V1_4_SPEC.md),
[ANDROID_WIDGET_SPEC.md](ANDROID_WIDGET_SPEC.md) and
[WEEKLY_FOCUS_SPEC.md](WEEKLY_FOCUS_SPEC.md). This roadmap is a plan.
**v1.4.0 is not released.** Its features are built and frozen; release
qualification is in Phase 13I, checkpoint by checkpoint. The published release is v1.3.0 (`1.3.0+4`, tag `v1.3.0` on `bba684b`).

**Status of this revision:** everything below is **proposed**.
Revision 2 applies the independent review's corrections F1–F4
([PHASE_13A.md § P](PHASE_13A.md#p-independent-review-corrections-revision-2))
without changing the scope or the phase order. Revision 3 clarifies the
widget's replay guarantee and its command outcomes
([PHASE_13A.md § Q](PHASE_13A.md#q-re-review-clarification-revision-3)).
The
owner accepted the broad product direction and the planning candidates
before Phase 13A. The scope, the phase order and every implementation
decision still wait for Gate 13A
([PHASE_13A.md § M](PHASE_13A.md#m-gate-13a-owner-decisions)). Until the
owner decides, no implementation phase starts.

## Product objective

v1.2.0 helped users stay on track (reminders, Hydration Coach, Focus
Guard). v1.3.0 helped them understand and shape an Arc (Weekly Review,
Calendar, Pause, Restart, sounds). v1.4.0 makes the app they already have
**easier, faster and calmer to use**, and brings it a step closer to the
home screen:

1. **Simpler.** Fewer steps for the things people do every day, one
   consistent set of components, explanations on demand instead of
   always-visible "How it works" cards.
2. **Smarter.** Honest status where the app depends on Android (Focus
   Guard's delayed checks), and an optional weekly focus if it earns its
   place.
3. **Closer.** A read-only Arc Progress widget, and (only if a probe shows
   it can be done safely) a Quick Hydration widget that logs one glass
   through the same tracking path as Today.

It keeps the Winter Arc identity, stays fully offline, and adds no
accounts, servers, analytics, telemetry, ads, cloud sync or AI.

## Scope

### Committed for v1.4.0 (subject to Gate 13A)

| Feature | Phase | Summary | Schema / backup | New Android surface |
|---|---|---|---|---|
| **Design-system foundations** | 13B | One set of shared components over the existing `WinterColors` / `WinterSpacing` / `WinterRadii` / `WinterDurations` tokens: section header, settings row, status chip, primary / secondary / destructive actions, the contextual-help button and sheet, empty / loading / error states. No visible redesign yet | none | none |
| **Core screen improvements** | 13C | Today, habit cards, the setup flow, Journey / Calendar header, Weekly Review, History / Summary: the priorities of [UI_UX_V1_4_SPEC.md § 6](UI_UX_V1_4_SPEC.md#6-screen-redesign-priorities) | none | none |
| **Settings simplification and contextual help** | 13D | One Settings hub; Reminders, Hydration Coach, Focus Guard, Sound & Feedback, Data & Backup and About reachable from it; "How it works" cards replaced where the classification allows ([UI_UX_V1_4_SPEC.md § 5](UI_UX_V1_4_SPEC.md#5-explanatory-text-inventory-and-classification)); Focus Guard's honest-status items (G12) | none | none |
| **Arc Progress widget** (read-only) | 13E2 | Arc day, progress through the Arc, habits done today, tap to open. Fed by a Dart-written snapshot; never reads the database | none (an app-private, non-backed-up snapshot file) | one widget provider (exported status decided by 13E1) |
| **Accessibility and technical debt** | 13H | Physical TalkBack U-1 / U-2, the Perfect Day sound, wired headphones, the 1 s cutoff, the OxygenOS scheduling note, and the four stale iOS smokes refreshed | none | none |

### Conditional for v1.4.0

| Feature | Phase | Condition | Fallback |
|---|---|---|---|
| **Quick Hydration widget** (interactive) | 13E3 | Gate 13E1: every interactive criterion Q1–Q15 ([ANDROID_WIDGET_SPEC.md § 9.4](ANDROID_WIDGET_SPEC.md#94-quick-hydration-widget-interactive)) PASS at the probe stage on the emulator, and the owner approves a replay mechanism that meets the required guarantee (G7a; recommended: a render token consumed before the transaction) and the handling of uncertain outcomes and marker ownership (G7b). Shipping also needs Q1–Q15 PASS at the implementation and release stages; an open security, data-integrity or privacy item, or a NOT RUN on required evidence, blocks it | (a) a clearly labelled **"Open Water"** widget action that opens NextRep on Today at the Water card (it never logs), or (b) move to v1.5. Owner decides at Gate 13E1 |
| **Weekly Focus** | 13F + 13G | Gate 13E3 (scope check): the UI, settings and widget phases are merged and the remaining cycle can absorb a migration release. History follows the evidence-guarded rule (G10b), with no promise of irreversible weeks | Move both phases to v1.5 unchanged. v1.4.0 then stays **schema v7 / backup format 4** (no migration) |

### Deferred

| Feature | Verdict | Why |
|---|---|---|
| Optional encrypted backups | **DEFER** to a separate v1.5+ feasibility phase | New cryptographic dependency or native code on two platforms, a new file envelope, forgotten-password and tamper semantics, and a restore path that must never weaken. Too large to add to a UI release safely ([PHASE_13A.md § K](PHASE_13A.md#k-optional-encrypted-backup-feasibility)) |
| Weekly Focus, if the scope check moves it | v1.5 | see above |
| Manufacturer-specific battery deep links | **DEFER** | fragile, version-dependent intents; generic guidance instead ([PHASE_13A.md § J](PHASE_13A.md#j-focus-guard-reliability)) |

### Out of scope for v1.4.0

A navigation rewrite (a fifth tab, a drawer, a new router); a new UI
library or design package; new achievements; any XP, streak, Perfect Day,
Minimum Day, goal-edit or 92-day rule change; habit editing or completion
from the Arc Progress widget; any widget control other than "+1 glass";
lock-screen widgets; Wear OS, iOS widgets or any iOS release; new kinds
of notification; a "focus reminder"; AI-generated suggestions; Focus Guard
app blocking, Accessibility, VPN, notification-listener or foreground
services, forced battery-optimisation exemptions or exact alarms; new
Android permissions; accounts, cloud sync, analytics, telemetry or any
automatic network request; store publication.

## Phase plan

The owner proposed 13B design system, 13C core screens, 13D settings and
help, 13E1 widget feasibility, 13E2 Arc Progress widget, 13E3 Quick
Hydration widget, 13F Weekly Focus persistence, 13G Weekly Focus UI, 13H
hardening and 13I release. The phase names are kept. One change is
recommended from the source
([PHASE_13A.md § L](PHASE_13A.md#l-phase-order-and-dependencies)): **13E1
runs before the screen work**, right after the foundations.

**Recommended order:**
`13A → 13B → 13E1 → 13C → 13D → 13E2 → 13E3 → 13F → 13G → 13H → 13I`

Why this order:

- **Foundations before screens.** 13B creates the shared components and
  the help sheet once, so 13C and 13D restyle each screen once. Without
  it, every screen phase would invent its own buttons and cards again,
  which is the inconsistency the audit found
  ([UI_UX_V1_4_SPEC.md § 3](UI_UX_V1_4_SPEC.md#3-design-system-audit)).
- **Widget feasibility before the screen work.** 13E1 retires the
  largest technical risk of the release (headless logging) while it is
  still cheap to change the scope. It is a probe, not product code: like
  Phase 11A it lives in a temporary, debug-only source set that is
  removed before the phase's final commit. It touches no screen, so it
  doesn't collide with 13C / 13D.
- **No persistence foundation first.** Unlike v1.3 (where Weekly Review
  and Calendar would otherwise have been built on date arithmetic that
  Freeze then replaced, the reason Phase 12E1 existed), nothing in v1.4
  is built on top of Weekly Focus's storage. The widgets keep their
  state in an app-private snapshot file, contextual help is stateless,
  and the UI work reads the existing read models. Putting schema v8
  first would make v1.4.0 a migration release before anyone knows
  whether Weekly Focus stays in it. Today's redesign (13C) reserves the
  focus line's place in its wireframe, so 13G only fills it in.
- **The canonical tracking command is built once, in 13E3**, and Today
  moves onto it in the same phase. 13C must not change how Today's
  actions reach `HabitTrackingService`, so the two phases don't edit the
  same call sites.

### 13A: planning (this PR)

Documentation only: [PHASE_13A.md](PHASE_13A.md),
[UI_UX_V1_4_SPEC.md](UI_UX_V1_4_SPEC.md),
[ANDROID_WIDGET_SPEC.md](ANDROID_WIDGET_SPEC.md),
[WEEKLY_FOCUS_SPEC.md](WEEKLY_FOCUS_SPEC.md), this roadmap and a
PROJECT_STATE entry. No code, test, device, version, APK or release.

### 13B: design system and shared UI foundations

- Token additions only where the audit found repeated raw values (a
  type ramp over the existing text theme; named spacing and radius steps
  that the existing values map onto mechanically).
- Shared components: `SectionHeader`, `SettingsRow` / `SettingsSwitchRow`,
  `StatusChip`, `WinterActionButton` (primary / secondary / destructive),
  `ContextualHelpButton` + `ContextualHelpSheet`, and the existing
  `WinterCard`, `EmptyStateView`, `LoadingView`, `FailureView` reviewed.
- Component tests: semantics, 48 dp targets, contrast, 2× text at
  360 dp, landscape, reduced motion, keyboard focus.
- **No screen changes beyond swapping in a component where the result is
  pixel-equivalent or the audit marked it as a defect.** No behaviour,
  copy or navigation change.
- Exit: [UI_UX_V1_4_SPEC.md § 11](UI_UX_V1_4_SPEC.md#11-acceptance-criteria)
  DS1–DS10; CI green; review; merge.

### 13E1: widget feasibility, native foundation design and security qualification

- A temporary, debug-only probe (removed before the final commit), on a
  disposable emulator; the owner's OnePlus only with explicit
  authorization.
- Questions it must answer ([ANDROID_WIDGET_SPEC.md § 9](ANDROID_WIDGET_SPEC.md#9-feasibility-probe-and-go--no-go-criteria-13e1)):
  can both providers be **non-exported**; can a "+1" reach **exactly one
  writer** (forwarded to the app's live engine when it exists, a single
  headless engine only when it doesn't, serialised by one process-level
  coordinator; `drift_flutter`'s `shareAcrossIsolates` is documented not
  to work across independent engines and is not relied on); time to
  commit from a cold process within a receiver's budget; migration on a
  cold headless start after an update; no corruption of the reminder
  plugin's pending-notification cache; crafted intents; launcher
  behaviour on Pixel and OxygenOS; snapshot staleness at midnight;
  force-stop and reboot; **repeated sends of one PendingIntent, rapid
  taps, several instances, app and widget together, stale commands,
  and process death at each fault point** (before, inside and after the
  commit, during snapshot publication and during reminder
  reconciliation); **a recurring render version (ABA), superseded and
  stale tokens (including extras replaced through
  `FLAG_UPDATE_CURRENT`), refreshes during a command, and errors at
  each stage of the transaction**.
- Output: **two separate verdicts**: the read-only Arc Progress widget
  (RO1–RO9) and the interactive Quick Hydration path (Q1–Q15, all
  mandatory); the final component list and the CI audit change; the
  snapshot contract. Each criterion is PASS, FAIL, NOT RUN or N/A with
  evidence; an unauthorized physical check is NOT RUN, never PASS. A GO
  for the interactive path needs the required replay guarantee shown
  with the approved mechanism (Q4). A GO is a feasibility decision on
  debug builds, **not production qualification**: it authorizes building
  13E3, not shipping it.
- Exit: the probe report; the owner's Gate 13E1 decision (13E3 path or
  fallback); probe code removed; CI green; review; merge (docs only).

**13E1 outcome (5 December 2026, proposed; [PHASE_13E1.md](PHASE_13E1.md)).**
**Gate 13E1 (6 December 2026):** PR #36 merged as `cec64f4` after the
independent review, the re-review and the targeted re-probe (PR-head CI
47614275461, post-merge CI 47622871638, green); Arc Progress **GO** for
13E2 and Quick Hydration **GO** for 13E3 on spec revision 5 (A2, S3,
`FLAG_CANCEL_CURRENT`, `exported="false"`); E1–E15 and their
outstanding obligations in
[PHASE_13E1.md § 31](PHASE_13E1.md#31-gate-13e1-outcome-merge-record).
The owner authorized 13C only. The record below is as written before
the gate. These are feasibility verdicts on debug builds and emulators,
not production qualification:

- **Arc Progress widget: GO** for 13E2. RO1, RO2, RO3, RO5, RO6, RO7
  and RO8 are PASS at stage E on API 24, 26, 31, 34 and 36; OxygenOS is
  NOT RUN.
- **Interactive Quick Hydration widget.** The re-review set it to
  NO-GO pending Q4 early evidence. **After the targeted Q4 re-probe
  (6 December 2026, [PHASE_13E1.md § 30](PHASE_13E1.md#30-targeted-q4-re-probe-13e1-re-review)):
  GO** for 13E3, for the design as corrected in
  [ANDROID_WIDGET_SPEC.md](ANDROID_WIDGET_SPEC.md) revision 5:
  - **force-stop by token, API 31 and 36:** 48 of 48 valid runs;
  - **`pm clear`:** 6 of 6;
  - **P21 V1 under both flags:** 12 of 12, fully traced;
  - **date-gating boundaries:** 36 of 36;
  - **no consumed token ever committed**;
  - **PLATFORM:** API 36 cancels NextRep's PendingIntents at
    force-stop, so a "+1" does nothing until the next render; `pm clear`
    doesn't cancel them, so the last "+1" is delivered to the cleared
    app and refused;
  - the 17:48:00 P21 record stays uncounted with its token
    unestablished; the reviewer judges whether that blocks the GO
    (§ 30.9).
  Revision 4's basis:
  - all of Q1–Q15 are PASS at stage E;
  - the approved wording alone fails mandatory conditions A and B, so
    without the corrections the verdict is NO-GO and the "Open Water"
    fallback applies.
- **Architecture:** A2, one cached engine per process. Providers and the
  action receiver are `exported="false"`; S3 render tokens;
  `FLAG_CANCEL_CURRENT`.
- **Evidence-driven corrections for 13E2 and 13E3:**
  - any command marker blocks every command, so there is no date expiry;
  - "+1" only for a snapshot generated today with a stamped Water entry;
  - a command date other than `generatedOn` is refused before its
    marker (**re-probe:** case D1 only; date gating and its boundary,
    which is the in-transaction check, not `COMMIT`, are defined in spec
    § 6.4.1);
  - an H2 bound-widget check and M8 cancellation in `onDeleted`;
  - H9 as a persisted state;
  - the goAsync guard off the main thread;
  - a narrow layout below API 31;
  - a re-render on time and time zone changes (to be proven in 13E2).
- **Review corrections (F1–F3).** Each correction has a mandatory
  production regression requirement:
  [ANDROID_WIDGET_SPEC.md § 11.1](ANDROID_WIDGET_SPEC.md#111-regression-requirements-from-13e1-13e1-review),
  with A16 and A17 for 13E2 and W44–W59 for 13E3. Also:
  - force-stop is never a safety mechanism (W58);
  - an interrupted reminder reconcile can leave no reminder pending
    until the next reconcile. That risk is decided at Gate 13E1 (E14)
    and again at Gate 13I.
- **Future dependencies:**
  - 13E2 builds the coordinator's P and X jobs and the Arc provider, so
    the component count goes 19 → 20 (or 21);
  - the CI exported-component allowlist and the exact component count
    land with 13E2;
  - 13E3, if GO, adds the Hydration provider and the action receiver
    (22 or 23 components);
  - the OnePlus OxygenOS lock-screen and hub check needs the owner's
    authorization and is **required** before interactive logging ships.
    Like every physical check, it is stage R evidence, planned for 13H;
  - Gate 13E1 is the owner's decision; nothing is authorized by this
    record.

### 13C: core screen improvements

- The priorities of [UI_UX_V1_4_SPEC.md § 6](UI_UX_V1_4_SPEC.md#6-screen-redesign-priorities),
  on the 13B components, in the order given there.
- No change to any rule, stored value, route path or tracking call.
- Exit: the 13C acceptance criteria of the UI spec; the layout sweep
  extended; emulator check at 2× / 360 dp and landscape; CI green;
  review; owner copy sign-off; merge.
- Addendum (requested by the owner after the 13C PR opened): a motion
  and emotional-engagement layer within the same boundaries, criteria
  M1–M10, including the owner's motion sign-off (M10); recorded in
  [PHASE_13C.md § 27](PHASE_13C.md#27-motion-and-emotional-engagement-addendum).

### 13D: settings simplification and contextual help

- One Settings hub reachable from every state that has a settings entry
  today; the existing settings routes kept (deep links and notification
  taps keep working).
- Each "How it works" card handled by its classification
  ([UI_UX_V1_4_SPEC.md § 5](UI_UX_V1_4_SPEC.md#5-explanatory-text-inventory-and-classification)):
  removed, moved into the help sheet, or kept visible.
- Focus Guard GO items J1–J5 of [PHASE_13A.md § J](PHASE_13A.md#j-focus-guard-reliability):
  honest delayed-check wording, a prerequisites checklist that names what
  is missing, an "Open notification settings" action, a link to the
  app's own settings page for battery use, and generic battery guidance
  in the help sheet. The conditional items J6 ("Restricted" detection)
  and J7 ("last checked" record) only if the owner approves them.
- Exit: the 13D acceptance criteria; no consent, warning or permission
  rationale moved behind a help icon (test per class C item); CI green;
  review; owner copy sign-off; merge.

### 13E2: Arc Progress widget

- The snapshot builder in Dart and its serial writer in Kotlin (the
  coordinator's publish and invalidate jobs), after every commit, day
  change, resume, restore, Restart, deletion, pause / resume; the native
  provider and
  layouts, the midnight re-render, the stale and fallback states, the CI
  component audit and the release checklist's component baseline.
- Exit: [ANDROID_WIDGET_SPEC.md § 11](ANDROID_WIDGET_SPEC.md#11-acceptance-criteria)
  A1–A17 (A16 and A17 are 13E1 regression requirements: the
  time-change re-render must be proven here); emulator matrix; CI
  green; review; merge. No physical check is part of this gate.

### 13E3: Quick Hydration widget (conditional)

- If Gate 13E1 is **GO**: the canonical tracking command
  (`HabitTrackingService.perform` keeps being the one path; its Arc and
  date eligibility, and the widget's render version, are checked
  **inside** the commit transaction, where today the eligibility check
  happens just before it), the non-exported action receiver, the render
  token and its consumption by the command marker, the process-level
  coordinator that owns the snapshot, the marker and the token (serial
  jobs), the headless entry point, and the outcome rendering of
  [ANDROID_WIDGET_SPEC.md § 6.6](ANDROID_WIDGET_SPEC.md#66-command-outcomes-and-recovery),
  the app refresh on resume, Hydration Coach reconciliation.
- If **NO-GO**: the owner's fallback from Gate 13E1, or nothing.
- Exit: W1–W59 of the widget spec, including the 13E1 regression
  requirements of § 11.1 (W44–W59); every Q criterion PASS at the
  implementation stage; the security tests; the fault-point tests;
  emulator matrix; CI green; review; merge. No physical check is part
  of this gate. **Gate 13E3 also confirms
  whether Weekly Focus stays in v1.4.0.**

### 13F: Weekly Focus persistence and backup compatibility (conditional)

- Schema **v8** (one additive table, with cleared rows), backup **format
  5** (write 5, read 1–5), structural validator rules, repository and
  service with the evidence guard and no UI
  ([WEEKLY_FOCUS_SPEC.md § 6](WEEKLY_FOCUS_SPEC.md#6-persistence)).
- Focus Guard's native schema gate moved from 7 to 8, with its JVM tests.
- Exit: migration chain v1 → v8 and v7 → v8 leaving every row identical;
  formats 1–4 restore; v1.3.0's reader refuses format 5 unchanged; CI
  green; review; merge.

### 13G: Weekly Focus UI and integration (conditional)

- Choose / replace / clear in the Weekly Review and from Today's focus
  line; the focus shown on Today and in the review; history read-only.
- Exit: the spec's acceptance criteria; CI green; review; owner copy
  sign-off; merge.

### 13H: accessibility, reliability and regression hardening

- Everything together on a real SQLite file; layout sweep over every
  changed screen; reduced motion; midnight with each screen open.
- Physical items, **each only with explicit owner authorization**:
  TalkBack U-1 / U-2 on the OnePlus, the Perfect Day sound, wired
  headphones if the owner has them, the 1 s cutoff if reproducible,
  widgets on the OxygenOS launcher (required evidence before interactive
  logging can ship,
  [ANDROID_WIDGET_SPEC.md § 9.4](ANDROID_WIDGET_SPEC.md#94-quick-hydration-widget-interactive)).
  Anything not authorized is recorded as NOT RUN.
- The widgets' release-stage criteria (RO1–RO9, Q1–Q15) on the minified
  build, including the fault points and every R row of the 13E1
  regression requirements
  ([ANDROID_WIDGET_SPEC.md § 11.1](ANDROID_WIDGET_SPEC.md#111-regression-requirements-from-13e1-13e1-review)).
- The four stale iOS smokes refreshed to the shipped behaviour, run on
  the iOS simulator (no iOS product scope).
- README, CHANGELOG "Unreleased", PRIVACY (widgets: what they show and
  where the snapshot and the command marker live).
- No new features. Defects fixed with tests.
- **Status (24 Dec 2026):** done. A physical session on an isolated QA
  package ran on the OnePlus at the owner's request (Q13 PASS, widget
  reliability, reminders, reboot, performance, landscape Journey); the
  owner declined TalkBack and large-text settings and skipped Focus Guard
  (NOT RUN), and U-1 needs physical audio (not authorized):
  [PHASE_13H.md](PHASE_13H.md). One layout change, the owner's landscape
  Journey decision (Option C), and one accessibility correction
  (13H-A11Y-2).
- **Independent review corrections F1–F5 (25 Dec 2026, same PR):** the
  bedtime picker heading shortened to "Last night's bedtime" (13H-A11Y-1
  partly closed: 2× landscape and 13H-A11Y-3 remain for the owner); the
  emulator qualification completed and the verdicts corrected
  ([PHASE_13H.md § 23](PHASE_13H.md#23-independent-review-corrections-f1f5-2425-december-2026)).
  All mandatory interactive release criteria must be satisfied. Only
  requirements explicitly eligible for owner acceptance as NOT RUN may
  be deferred through that documented mechanism. Remaining mandatory
  failures or incomplete qualification prevent interactive production
  inclusion. Further physical checks are deferred by the owner.
- **Final targeted corrections H1–H3 (27 Dec 2026, same PR):**
  - an adaptive bedtime picker closes 13H-A11Y-1 and 13H-A11Y-3;
  - the clock re-reads the time zone on every reading, which closes
    13H-TZ-1 on Android 7.0/7.1;
  - new owner decisions: 13H-A11Y-4 and 13H-REM-1;
  - RR16 availability stays FAIL, and R-W6 and R-W11 go to Gate 13I
    ([PHASE_13H.md § 24](PHASE_13H.md#24-final-targeted-corrections-h1h3-27-december-2026)).

  The F5 inclusion wording above still applies. Production release is not
  ready.
- **Final targeted corrections H4, F6 and F7 (27–28 Dec 2026, same PR):**
  - the shared adaptive picker on every time-entry screen closes
    13H-A11Y-4; live picker configuration is an owner-accepted limitation;
  - F6 (the `tzset` fallback) and F7 (the refresh's cost) are closed by
    qualification, with no production clock change;
  - H5 (13H-REM-1) is deferred to Gate 13I, and R-W6 and R-W11 are
    carried there;
  - new owner question: 13H-PICK-PORTRAIT (the compact picker in portrait
    on 393 dp phones);
  - RR16 availability stays FAIL
    ([PHASE_13H.md § 25](PHASE_13H.md#25-final-targeted-corrections-h4-f6-and-f7-2728-december-2026)).

  Gate 13I must also decide H5, R-W6 and R-W11. Production release is not
  ready.

### 13I: v1.4.0 release qualification

**Status: checkpoints 13I-A to 13I-D and the planning of 13I-E are accepted.
Phone session A ran on 2 January 2027: P-01 and P-03 passed, P-02 failed on a
button's size
([results](PHASE_13I_QUALIFICATION.md#18-session-a-on-the-phone-2-january-2027)).
The other phone checks are only planned
([runbook](PHASE_13I_PHYSICAL_RUNBOOK.md)).** The read-only "Open Water" widget is
implemented and the interactive one removed; Open Water never discards
unsaved input; reminders are scheduled before obsolete ones are cancelled.
H5, R-W11, what remains of R-W6, the update check on Android 7.0 and Focus
Guard's late background check are accepted as documented limitations. The
version is `1.4.0+5`. The remaining phone checks, Gate 13I and Gate P are open: see [PHASE_13I.md](PHASE_13I.md).

- Version bump to **`1.4.0+5`** (the only phase that changes it).
- Full automated suite, JVM tests, focused suites; format and analyze
  clean.
- Signed candidate with the permanent key in the signing checkout only,
  certificate SHA-256
  `65b70cd096d1bbf2c0f50ee02f4b55974625cc4cdbead739225f0675afc8f0ba`;
  package `com.nextrep.nextrep`.
- Exact permission audit: **the same 7 permissions**. Component audit:
  the 19 v1.3.0 components **plus exactly** the two widget providers
  (OW-2): 21, 4 exported.
- Interactive logging is in the candidate only if every Q criterion is
  PASS at its release stage with no open security, data-integrity or
  privacy item; otherwise the candidate carries the "Open Water"
  fallback or no Quick Hydration widget. Physical results are reported
  as run or NOT RUN, never inferred. The owner decides again on the
  reminder interruption risk (R-W6) and force-stop (R-W11), using the
  release-stage W58 and W59 results.
- Reproducibility: byte-identical across two clean builds.
- Signed v1.3.0 → v1.4.0 `adb install -r` rehearsal on a disposable AVD
  with synthetic data (a real v7 → v8 migration if 13F shipped, else no
  migration and every table byte-identical).
- Physical OnePlus signed in-place upgrade only after explicit owner
  authorization. The rehearsal above is mandatory by itself and doesn't
  depend on it; which phone and whose data is an open owner decision
  ([PHASE_13I_PLANS.md § 4](PHASE_13I_PLANS.md#4-the-signed-upgrade-what-is-owed-and-on-whose-phone-p-16)).
- Release notes `docs/releases/v1.4.0.md`; README, CHANGELOG, PRIVACY,
  DIRECT_DISTRIBUTION, RELEASE_CHECKLIST, PROJECT_STATE.
- Independent PR review → owner merge → **separate publication
  authorization (Gate P)**.

## Dependencies

```
13A ─Gate 13A─► 13B ─► 13E1 ─Gate 13E1─► 13C ─► 13D ─► 13E2 ─► 13E3 ─Gate 13E3 (scope)─► 13F ─► 13G ─► 13H ─► 13I ─Gate P─► publish
                                                                                    └── if Weekly Focus moves to v1.5 ──────────► 13H
```

| Phase | Needs | Why |
|---|---|---|
| 13B | Gate 13A | design direction and component list approved |
| 13E1 | Gate 13A | probe authorization; independent of 13B's code, scheduled after it so 13B starts the UI work at once |
| 13C | 13B | screens are rebuilt on the shared components |
| 13D | 13B, 13C | the help sheet and settings rows; Today's header (13C) holds the Settings entry |
| 13E2 | 13E1 | the snapshot contract and component decision |
| 13E3 | 13E1 GO, 13E2 | the snapshot writer, the provider foundation and the audit change |
| 13F | Gate 13E3 (scope) | schema and format only if Weekly Focus stays in v1.4.0 |
| 13G | 13F, 13C | storage; Today's reserved focus line |
| 13H | all of the above | |
| 13I | 13H | |

## Staged alternative

If 13E1 is NO-GO, or the cycle runs long, v1.4.0 is still a complete UI
release. Nothing below needs a redesign.

| Release | Contents | Schema / backup |
|---|---|---|
| **v1.4.0** | Design system, core screens, Settings hub and contextual help, Focus Guard honest status, Arc Progress widget, accessibility debt | v7 / format 4 (**no migration**) |
| **v1.5.0** | Weekly Focus; Quick Hydration widget if a later probe is GO; encrypted-backup feasibility | v8 / format 5 if Weekly Focus ships |

Choosing it is an owner decision at Gate 13E1 or Gate 13E3.

## Approval gates

| Gate | When | Owner decides |
|---|---|---|
| **13A** | after this PR's independent review | the fifteen decisions G1–G15 and their sub-decisions (G2a, G7a, G7b, G10b) of [PHASE_13A.md § M](PHASE_13A.md#m-gate-13a-owner-decisions); merge |
| **13B** | end of 13B | components and tokens; merge |
| **13E1** | end of 13E1 | separate verdicts for the Arc Progress widget (RO1–RO9) and interactive logging (Q1–Q15); the fallback if NO-GO; the final widget component list; merge |
| **13C** | end of 13C | screen copy and layout sign-off; motion sign-off (M10); merge |
| **13D** | end of 13D | Settings hub, removed and moved explanations, Focus Guard wording; merge |
| **13E2** | end of 13E2 | widget layouts and privacy on the emulator (physical checks are stage R, in 13H); merge |
| **13E3** | end of 13E3 | the interactive widget or its fallback; **Weekly Focus in v1.4.0 or v1.5**; merge |
| **13F** | end of 13F | migration and backup results; merge |
| **13G** | end of 13G | Weekly Focus copy; merge |
| **13H** | end of 13H | integration verdict and physical results; go to release qualification |
| **13I** | during 13I | authorization for the physical signed upgrade; then independent review and merge |
| **P** | after the 13I merge | separate publication authorization (tag, GitHub Release) |

No phase merges itself. Every PR waits for independent review and the
owner's merge. No phase begins before the gate in front of it. Physical
device work, signing and publication each need their own explicit
authorization.

## Release safety rules (all phases)

- **Identity:** package `com.nextrep.nextrep`; the permanent signing
  certificate (above); no key rotation; no new application id; no
  temporary suffix in source. Builds outside 13I happen in separate
  worktrees, never in the signing checkout.
- **Data:** every Arc, habit, revision, progress row, XP entry,
  achievement, reflection, pause, reminder, Hydration, Focus Guard and
  sound setting survives the upgrade. If 13F ships, the v7 → v8 migration
  only adds one empty table. No existing row is rewritten. Formats 1–4
  keep restoring.
- **Rules:** no change to habit limits, goal-edit timing, Minimum Day,
  Perfect Day, XP amounts and keys, streaks, levels, the 32
  achievements, pauses or the 92 challenge days. The widgets and Weekly
  Focus award nothing. A widget log earns exactly what the same log on
  Today earns, through the same code.
- **Privacy:** no new permission, dependency or network request without
  its own approval; no analytics, telemetry, accounts or cloud. Widgets
  show counts and the Water label only, never journal text; they never
  appear on the lock screen.
- **Security boundary:** every new Android component is listed with its
  exported flag, purpose and threat model
  ([ANDROID_WIDGET_SPEC.md § 7](ANDROID_WIDGET_SPEC.md#7-security-threat-model)),
  and CI's release audit names it explicitly. Anything not on the list
  fails the build.
- **Explanations:** consent, permission rationale, irreversible-action,
  data-replacement, encryption-limitation and update-compatibility text
  stays visible where the decision is made
  ([UI_UX_V1_4_SPEC.md § 5.3](UI_UX_V1_4_SPEC.md#53-must-stay-visible-class-c)).
- **Distribution:** no automatic update installation. Signing only on the
  owner's machine. Physical device work only with explicit authorization.
  Publication only with separate authorization.
- **Process:** one PR per phase; CI green on the final head; independent
  review; owner merge.
