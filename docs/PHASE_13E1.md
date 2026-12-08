# Phase 13E1: NextRep v1.4.0 Android widget feasibility and security qualification

Theme: **Arc Companion — Simpler, Smarter, Closer.** This phase checks
whether the two widgets planned in
[ANDROID_WIDGET_SPEC.md](ANDROID_WIDGET_SPEC.md) can be built, using
the approved criteria (§ 9). The two widgets are:

- the read-only **Arc Progress** widget;
- the interactive **Quick Hydration** widget ("+1 glass" of Water).

It follows the temporary-probe model of Phase 11A. A debug-only probe
was built in an isolated worktree and qualified on disposable emulators
with synthetic data, then removed completely. **This PR changes
Markdown files only.**

**Status: MERGED** (PR #36, squash merge `cec64f4` on 6 December 2026,
reviewed head `98838c9`; PR-head CI 47614275461 and post-merge CI
47622871638 green, both jobs). The Gate 13E1 outcome is recorded in
§ 31. The report below is the record as written before the gate; its
decisions are marked PROPOSED where they were proposed. The verdicts
are feasibility decisions about a design on debug builds. They are not
production qualification. v1.4.0 is not published; the version stays
`1.3.0+4`.

**Review corrections** (the independent review of PR #36, findings
F1–F3) are recorded in § 29. They change documentation only. No probe
was re-run. Two statements of this report that its own run records
don't support are corrected where they appear: P22's force-stop and
data-clear sentence, and P21's count (§ 9).

**Targeted Q4 re-probe** (§ 30). The re-review set the interactive
verdict to NO-GO pending Q4 early evidence, and authorized a narrow,
debug-only re-probe on disposable emulators. Its results:

- **Force-stop by token** (API 31 and 36, a real `am force-stop`, an
  external holder): 48 of 48 valid runs.
- **`pm clear`:** 6 of 6 valid runs.
- **Controlled P21 V1 under both flags:** 12 of 12 valid runs.
- **Date-gating boundaries:** 36 of 36 valid runs.
- **No consumed token committed.** The probe was reconstructed, re-run
  and removed again. **This PR still changes Markdown files only.**

The verdicts after the re-probe are in § 30.9.

## 1. Verified baseline

Verified on 5 December 2026 against GitHub and the source, before any
probe work.

| Item | Expected | Verified | Evidence |
|---|---|---|---|
| PR #34 (Phase 13A) | merged | merged (`751df2f`, 4 Dec 2026) | `gh pr view 34` |
| PR #35 (Phase 13B) | merged | merged **2026-12-05 09:03:35 UTC**, merge commit `7ae4b6c806b707f25cf1d84fdb31eb13546c2bd4` | `gh pr view 35` |
| Reviewed 13B head | `bbf203974f6bcff95ac5665137430488abcf9347` | same (`headRefOid`) | `gh pr view 35` |
| 13B PR-head CI | 47474189763, both jobs | **success**, head `bbf2039` | `gh run view 47474189763` |
| `main` | `7ae4b6c806b707f25cf1d84fdb31eb13546c2bd4` | same, at the start and at the end of the phase | `git rev-parse origin/main` |
| Post-merge CI | 47502256060 | **success** (push, head `7ae4b6c`): "Format, analyze and test" ✓ 09:22:43 UTC; "Android builds and permission audit" ✓ 09:31:19 UTC. Probe work started only after both jobs were green | `gh run view 47502256060` |
| Open PRs | none | **none** | `gh pr list --state open` |
| Latest release | v1.3.0 | **v1.3.0**, full release (not draft or prerelease), published 2026-11-30 16:47:50 UTC | `gh release view v1.3.0` |
| Release tag | `bba684be890ea784d3e595d5b712a61b13659a82` | `refs/tags/v1.3.0` → annotated tag object `e2a2442d…`, which peels to `bba684be890ea784d3e595d5b712a61b13659a82` | `git ls-remote` |
| Published APK | `a706759703f8894c2ef33772bb7d48a04e23fb0685b0e0639ffce8997754ec7f` | `NextRep-v1.3.0-android.apk`, 68,142,073 bytes, the same digest; `.sha256` asset 93 bytes. Not downloaded, signed or modified | `gh release view` asset digests |
| Signer | `65b70cd096d1bbf2c0f50ee02f4b55974625cc4cdbead739225f0675afc8f0ba` | recorded; no signing material read or used | — |
| Version, package | `1.3.0+4`, `com.nextrep.nextrep` | same | `pubspec.yaml`, `android/app/build.gradle.kts` |
| Schema, backup | v7; writer 4, readers 1–4 | same | `lib/core/database/app_database.dart`, `lib/domain/backup/backup_document.dart` |
| Achievements, permissions, components | 32, 7, 19 | same as the Phase 13B record; CI's permission audit is green on `7ae4b6c` | CI |
| Test baselines | Flutter 2,702; JVM 87 | the final-tree runs are in § 27 | — |

## 2. Approved scope

- **Authorized:** a temporary, debug-only feasibility probe, removed
  before the final head:
  - widget providers, RemoteViews layouts and a command receiver;
  - an engine and coordinator experiment;
  - snapshot and marker experiments;
  - probe-only Dart entry points and a probe-only repository variant;
  - synthetic fixtures and debug fault injection;
  - a second disposable test app for the unauthorized-intent tests;
  - test harnesses and emulator qualification.
- **Not authorized:**
  - production widget code, manifest entries, components or routes;
  - schema, backup, dependency, permission, CI, version or signing
    changes;
  - physical-device work, including the owner's OnePlus;
  - release signing or publication;
  - Phase 13C or any other implementation.
- **Gate 13B outcome** (recorded in [PHASE_13B.md § 19](PHASE_13B.md#19-gate-13b-outcome-review-merge-and-phase-13e1-authorization)
  and `PROJECT_STATE.md`):
  - the independent review is complete, and F1 and F2 were accepted;
  - PR #35 was merged as `7ae4b6c`, with post-merge CI 47502256060
    green;
  - the owner authorized Phase 13E1.
- **Deferrals preserved, none implemented here:**
  - X2 accessibility gaps R1–R5 close in 13C and 13D;
  - physical TalkBack stays NOT RUN;
  - the persistent Undo SnackBar behaviour stays unchanged pending 13C;
  - the framework animation limitations stay documented;
  - encrypted backups stay DEFERRED;
  - Weekly Focus stays CONDITIONAL.

## 3. Toolchain

| Tool | Version |
|---|---|
| Flutter | 3.47.5 stable (framework `6a19cca564`, engine `ab598368`), Dart 3.13.4 |
| JDK | OpenJDK 21.0.12.1 (Homebrew `openjdk@21`) |
| Android Gradle Plugin / Kotlin | 9.1.0 / 2.4.0 (unchanged) |
| Android emulator | 37.1.11.0 (build 15917651), arm64 system images |
| Build tools | aapt2 and apksigner from build-tools 36.0.0 |
| Host | macOS (Apple silicon), 10 cores |

The probe added **no dependency**: `pubspec.yaml`, `pubspec.lock` and
the Gradle files' dependency blocks were never changed. A single
temporary `sourceSets` block let the debug probe sources build into a
`profile` (AOT) APK for the timing runs (§ 17).

## 4. Worktree and emulator isolation

- **Trusted signing checkout** `~/labs/NextRep`: never modified. It was
  used only for read-only `git` and `gh` queries. No build ran there,
  and `android/key.properties` was never read.
- **Worktree** `~/labs/NextRep-13E1`, branch
  `phase/13e1-v1.4-widget-feasibility`, created from `7ae4b6c`. There
  is no `key.properties`, so every APK was debug-signed.
- **v1.2.0 fixture worktree** `~/labs/NextRep-13E1-v120fixture`
  (detached at tag `v1.2.0`). It built the old-schema (v6) debug APK
  for P6, signed with the local debug key (`5317210b…167d`), and was
  removed afterwards.
- **Evidence** was kept outside the repository, in
  `~/labs/NextRep-13E1-evidence/`:
  - JSONL run records per emulator;
  - drivers, logs and screenshots;
  - the attacker app's source.
  It contains synthetic data only.
- **Disposable AVDs**, all created for this phase, with synthetic data
  only, started with `-wipe-data`, and deleted at the end:

  | AVD | Port | API | Image | Launcher |
  |---|---|---|---|---|
  | NR13E1_API36 | 5560 | 36 | `google/sdk_gphone64_arm64` 16 (BE2A.250530.026.F3) | Pixel Launcher `com.google.android.apps.nexuslauncher` 16 (907) |
  | NR13E1_API34 | 5562 | 34 | `sdk_gphone64_arm64` 14 (UE1A.230829.050) | Pixel Launcher 14 (907) |
  | NR13E1_API31 | 5564 | 31 | `sdk_gphone64_arm64` 12 (SE1A.220630.001.A1) | Pixel Launcher 12 (906) |
  | NR13E1_API26 | 5566 | 26 | `sdk_gphone_arm64` 8.0.0 (OSR1.180418.028.A3) | Pixel Launcher OMR1-4113793 (205) |
  | NR13E1_API24 | 5568 | 24 | `sdk_google_phone_arm64` 7.0 (NYC) | AOSP Launcher3 `com.android.launcher3` (7.0) |

- **Never touched:**
  - `emulator-5554`, a personal AVD, was never addressed: every
    command named its own port;
  - the owner's OnePlus, the official NextRep installation, personal
    backups, reflections and usage history;
  - signing secrets, the permanent key, and every published APK.
- **The test app** was a separate package with its own UID and no
  permissions, signed with a throwaway keystore, installed only on the
  disposable API 36 AVD and removed with it.

## 5. Actual architecture tested

**Architecture A2** was tested: one cached Flutter engine per process,
shared by MainActivity and the widget path.

**Engine** (`ProbeEngine`):

- `FlutterEngineCache` key `nextrep_shared_engine`;
- headless entrypoint argument `nextrep-widget-headless`;
- `MainActivity.provideFlutterEngine` returns the cached engine;
- `shouldDestroyEngineWithHost()` is `false`.

**Coordinator** (`WidgetCoordinator`):

- one process-level object with one serial executor, which runs C, P
  and X jobs;
- a queue bounded at 8;
- `goAsync()`, a 4 s soft timeout (M3), and an 8 s guard that finishes
  the broadcast.

**Files** in `Context.noBackupFilesDir/widgets/`:

- `snapshot.json`, built by Dart in a job;
- `command.json`, the durable marker;
- every write is atomic: temporary file → `FileDescriptor.sync()` →
  `rename` → directory `fsync`.

**Render token:** 16 bytes from `SecureRandom`, Base64url without
padding (22 characters).

**Providers:**

- `ArcProgressProbeProvider` and `QuickHydrationProbeProvider`;
- both `android:exported="false"`, both `widgetCategory="home_screen"`
  only;
- `RemoteViews` rendered from the snapshot alone.

**Action receiver:**

- `WidgetActionProbeReceiver`, not exported, with no intent filter;
- an explicit, immutable `PendingIntent` per instance, keyed by request
  code = widget id;
- `FLAG_CANCEL_CURRENT` by default, with `FLAG_UPDATE_CURRENT` and
  `FLAG_ONE_SHOT` switchable for P13, P20 and P22.

**Dart side** (`lib/probe/widget_probe.dart`):

- A method-channel bridge.
- The H9 `schemaGate`, which reads `PRAGMA user_version` before
  anything opens the database.
- The **canonical command**, `HabitTrackingService.perform(water,
  increment, date, sessionId)`, run on the app's own
  `ProviderContainer`. It goes through a probe-only repository variant
  that runs H7, H8 and the render-version check **inside**
  `commitDay`'s transaction, and records the typed stage (`BEGIN`, the
  in-transaction checks, `SAVEPOINT`, the first write, `COMMIT`).
- The snapshot builder, which uses the existing read models.
- `ReminderService.reconcile`.

**Debug-only harnesses** (never part of the security evidence):

- `ProbeHarnessReceiver` (not exported): modes, fault switches, latches
  and dumps;
- `ProbeHolderReceiver`, in a `:holder` process, which keeps copies of
  the PendingIntents the provider created, as a stale launcher would.

**Probe modes**, persisted in `no_backup/widgets_probe/modes.json`,
let the approved rule and the proposed correction run side by side on
the same build:

- `markerRule` (spec | any);
- `futureRule` (spec | current);
- `inTxn` (on | off);
- `guard` (main | worker);
- `h9render` (notice | persist);
- `boundCheck` (off | on);
- `m8delete` (off | on).

**Removed before the final head:**

- the five tracked files the probe modified:
  - `lib/main.dart`;
  - `lib/app/app.dart`;
  - `MainActivity.kt`;
  - the debug `AndroidManifest.xml`;
  - `android/app/build.gradle.kts`;
- the untracked `lib/probe/`, `android/app/src/debug/kotlin/` and
  `android/app/src/debug/res/`.

## 6. A2 and A1 findings

**A2 was selected. A1 was not investigated**, because A2 met every
criterion it was tested against, and the spec allows A1 only if A2
fails.

| A2 question | Finding | Evidence |
|---|---|---|
| Plugins without an activity | `GeneratedPluginRegistrant` registered every plugin in a headless engine. `main()` ran, the database opened, notifications re-planned and the snapshot was built, with no crash and no UI-only side effect (no dialog, permission request or navigation was started without a view) | traces `engine created headless=true … dart ready after 3448 ms` (API 34), then `MARKER written`, `C REPLY outcome=committed`, `PUBLISH`, `reconcile -> Ok` |
| Canonical action without a rendered view | yes. The glass is `HabitTrackingService.perform` inside the app's container; the same rows, XP and achievements as Today (§ 8) | Q1 records |
| MainActivity attaches to the existing engine | yes. Opening the app after a headless command reused the cached engine (`count=1`; no second engine, no second database open); the UI showed the committed value at once | traces, P23 `launch` cases |
| Startup work without a view | `main()`'s launch work (database open, reminder reconcile, the arc refresh) runs headless. It is idempotent and harmless, but adds to cold time (§ 17) | traces |
| Database ownership | one `AppDatabase` per process, owned by the one engine. Never two engines: `engine created … count=1` in every process; the probe refuses to build a second | traces, P23, X2 |
| Reminders, achievements, sounds | reminders re-planned identically (§ 14). Achievements are **not** synced by the widget path (the app's `achievementSync` runs on a UI listener); the next launch stores them **dated on the day they were earned** (H12, confirmed). No sound plays headless (sounds are UI-triggered) | Q1achievementDate, P10 |
| Execution budget | **fits on an AOT build with margin, provided the deadline isn't on the main looper** (§ 17). Engine creation (`FlutterLoader.ensureInitializationComplete` + `FlutterEngine(...)`) must run on the main thread and blocks it. A goAsync guard posted with a main-thread `Handler` can't fire during it. On a debug build's first start after an install (~120 MB `flutter_assets` extracted) this produced a real **"bg anr" kill** (P6). Correction proven: schedule the guard on its own thread | P6 records, § 12 |
| Freezer after `finish()` | when the 8 s guard finishes a broadcast before the job ends, the cached-app freezer can suspend the process mid-job (`cgroup.freeze=1` seen on API 36, 2 of 6 X2 holds). It resumes only when something unfreezes the app. **Safety holds** (the marker blocks every command; nothing is repeated). **Liveness doesn't:** the widget stays uncertain until the app runs again. The API 34 stall seen early in qualification was exactly this sequence (soft timeout → guard → freeze → kill), on a contended host. It wasn't reproducible otherwise, and no write was lost or doubled | X2 records, HANG records |

## 7. Read-only widget evidence

The Arc Progress widget rendered **only** from `snapshot.json`. The
Kotlin renderer has no database access, no `DayRules`, no
`HabitHistory` and no lifecycle arithmetic: it picks the snapshot's
entry for the device's local date, or shows a stale or unavailable
state (RO2, source inspection).

| State (spec § 4.3) | Observed render (API 34, Pixel Launcher; Arc widget · Water widget) | "+1" |
|---|---|---|
| No snapshot (process started by a broadcast, never launched) | "NextRep · Open NextRep" · "Water · Open NextRep" | no |
| No Arc | "Start your Winter Arc · as of Sat 5 Dec" · "Open NextRep" | no |
| Setup in progress | "Your setup is saved · Open NextRep to start" · "Open NextRep" | no |
| Rolling, active | "Day 1 of 92 · 0 of 4 habits today · as of Sat 5 Dec" · "Water, 0 of 8 glasses today" | yes |
| Seasonal, late join (seeded 5 Dec) | "Day 66 of 92 · 0 of 4 habits today" (counted from 1 Oct) · "0 / 8" | yes |
| Seasonal seeded before the season (25 Sep 2027) | the Arc stays in setup: "Your setup is saved" · "Open NextRep" | no |
| One glass logged | "Water, 1 of 8 glasses today" | yes |
| Minimum Day | "0 of 4 habits today · Minimum Day" · "1 of 3 glasses today" | yes |
| Goal reached | "1 of 4 habits today" · "8 of 8 glasses today, goal reached" | no |
| Pause scheduled for tomorrow | "… Pause starts tomorrow" · goal reached | no (at goal) |
| Midnight into the pause, alarm render only (no publish) | "Paused after Day 1 of 92 · Resume in NextRep · as of Sun 6 Dec" · "Open NextRep" | no |
| Paused (published) | the same | no |
| Resumed | "Day 2 of 92 · 0 of 4 habits today" · "0 of 8" | yes |
| Restart | the new Arc starts at once: "Day 1 of 92" (no lasting "Ended early" view) | yes |
| Stale (8 days beyond the snapshot horizon) | "Open NextRep to update · Last updated Sun 6 Dec" · "Open NextRep to update" | no |
| Malformed snapshot (`not json {`) | "Open NextRep" · "Open NextRep" (unavailable, never a count) | no |
| Ended / completed (day 95) | "Winter Arc complete · as of Wed 10 Mar" · "Open NextRep" | no |
| Command marker present (§ 10) | day line kept; "Open NextRep to update" instead of today's habits · "Open NextRep to check today's Water" | no |
| H9 `needsUpdate` (§ 12, P6) | "Open NextRep to finish updating" | no |

**Not rendered as their own states:** "Ended early" (Restart replaces
the Arc at once) and "Seasonal before its participation start"
(`ArcNotStarted`). Seeding a Seasonal Arc before 1 October left it in
setup. The renderer has no code for either state, because it prints
the snapshot's Dart-built `dayTitle` verbatim (RO2). These two states
stay in the stage I lifecycle matrix (spec § 10).

Seventeen `ROstate` records were taken on API 34, with screenshots
`5562-RO-*.png`.

**Midnight.** The inexact, non-wakeup RTC alarm (`AlarmManager.set(RTC,
…)`) re-rendered both widgets from the existing snapshot at the date
change. The Arc widget moved to the next day's entry. It showed stale
text when no entry existed.

**Layouts.**

- Compact and resizable layouts worked on API 31, 34 and 36.
- On **API 26** (Pixel Launcher OMR1) and **API 24** (Launcher3), the
  launcher placed the widget at about 2×2 or 2×1 cells. Option bundles
  measured, for example, `minW=141 minH=132 maxW=265 maxH=268` (API 26)
  and `minW=225 minH=59 maxW=427 maxH=116` (API 24). The single probe
  layout wrapped there.
- **Finding:** below API 31, production needs a narrow layout chosen
  from `OPTION_APPWIDGET_MIN_WIDTH`, because responsive `RemoteViews`
  mappings exist only from API 31.

**Visual feasibility.**

- Native resources can mirror the Phase 13B Winter tokens: dark text on
  the accent (6.95:1 as measured in 13B), and the progress drawable on
  the surface at least 3:1.
- Every probe text and control had a content description.
- The "+1 glass" target measured at least 48 dp (for example, the
  button bounds `[518,248][728,354]` at 2.625 density, 80 × 40 dp, with
  48 dp touch padding).
- This is feasibility, not artwork. Final contrast, font-scale (1.3×,
  2×) and TalkBack checks are RO9 and A11 obligations at stages I and
  R.

## 8. Interactive Water tracking evidence

The widget's glass is `HabitTrackingService.perform(habitId: 'water',
action: increment, date: today, sessionId: active)`, run in NextRep's
own engine and container.

- There is no Kotlin habit rule, no native SQLite access and no second
  XP engine.
- The Intent supplies no goal, count or XP. Its `value` and `stamp`
  extras are only the render-version precondition. The service decides
  the increment.

**Q1 parity** (synthetic data, API 36). The same action was made from
the widget and from Today on identical fixtures. The persisted state was
compared afterwards:

| Scenario | Water progress | Completion | XP ledger | Achievements | Result |
|---|---|---|---|---|---|
| First glass (0 → 1 of 8) | same | same | none | none | identical |
| Goal glass (7 → 8) | same, `completed=1` | same | `habit_completed:water:<date>` +15, the same row | same | identical persisted effects |
| Minimum Day (2 → 3, Minimum target 3) | same, completed | same | +15, same | same | identical |
| Perfect Day by a widget glass | same | same | Perfect Day XP row present, the same key | same | identical |

The harness's `identical` flag compared row identities, including
`updated_at` seconds. It reported `false` for the goal and Minimum Day
cases. That came only from the timestamps of the two independent
fixtures; the XP keys, amounts, completion flags and values matched.

**Not tested as separate cases:**

- **Effective target, goal revision, renamed Water, Water disabled:**
  covered in § 11.
- **Reminder reconciliation:** § 14.

**Achievements (H12).** The widget path doesn't run the app's
achievement sync. After a widget glass on 5 Dec, an app launch on 6 Dec
stored `first_rep` dated **2026-12-05**. The unlock is deferred to the
next launch and correctly dated (two runs).

## 9. S3 replay and durability evidence

**Mechanism under test.** The command is checked in this order:

1. receiver checks (H2);
2. the C job;
3. any marker → refuse (corrected M7, § 10);
4. token ≠ current → refuse;
5. command date ≠ the snapshot's generation date → refuse (correction,
   § 10);
6. write `command.json` (consumes the token);
7. the transaction (H8 inside);
8. read storage;
9. publish with a new token;
10. delete the marker;
11. reconcile.

Every file write is atomic, as listed in § 5.

| Probe | Runs | Result |
|---|---|---|
| **P13** repeated sends of the tapped PendingIntent, 1, 5 and 20 times, before and after the re-render | 9 (API 36) | Before the re-render: exactly **one commit per token**; the other sends were refused as `O1 tokenNotCurrent` with no write. After the re-render with `FLAG_CANCEL_CURRENT`: every send returned `CANCELED`, nothing was delivered |
| **P14** 10 taps in about 5 s on the launcher (`input tap`), warm and cold, both flags | 15 (API 34) | one commit per render every time (value +1). Warm: the first tap's render hid "+1" and cancelled the token (M8), so later taps hit no live PendingIntent (1–2 deliveries). Cold: 9–10 deliveries, 8–9 refused (`tokenNotCurrent`). The final render equalled storage; nothing was shown as logged without a commit |
| **P15** two and three instances, taps alternating with updates and rapidly | 4 (API 31) | alternating with updates: 6 taps → 6 commits, all instances `6 / 8`. Rapid alternation: one commit per render token across instances, every instance re-rendered to storage |
| **P17** process killed during `goAsync()` before the commit (K1, K2) | 12 (API 36 ×6, API 31 ×6) | **no redelivery** on either API (no new process within 40 s, no second `RECEIVE`). K1: unchanged, a later tap logged one glass. K2: the marker recovered, the token was refused. At most one commit |
| **P20** token handling per launcher | 3 + P15 | Instance tokens are independent (request code = widget id); refreshing one instance doesn't touch another's PendingIntent. No tap arrived twice. A spent `FLAG_ONE_SHOT` token returns `CANCELED` for every later send |
| **P21** render-version reuse (ABA) | 11 (API 36) | V1 (same-second increment and decrement, probe clock pinned), V2 (clock set back before a Today "−"), V3 (data cleared, then an earlier backup restored into a fresh database). In every case **the render version recurred and a version-only check would have accepted it** (`versionOnlyCheckWouldAccept: true`). The consumed token was **refused** (`O1 tokenNotCurrent`), and the stored value didn't change. **Correction (review):** the 11 records are 4 V1, 3 V2 and 3 V3 runs, plus one version-only companion. The refusals are **3 of 3 per variant** (9 runs). The first V1 record (17:48:00) was made by an earlier revision of the driver, which didn't set the PendingIntent flag mode (the later revision sets `FLAG_CANCEL_CURRENT` before each run). Its resend through the held PendingIntent was delivered and **committed** (5 → 6). That run's trace wasn't kept, so the token it carried can't be established. A held PendingIntent that is still deliverable after its instance re-rendered carries the newest extras under `FLAG_UPDATE_CURRENT` (P22), which would make it a fresh token's legitimate commit. That is an inference, not evidence. The record is **not counted** and is reported for review (§ 29). **(re-probe, § 30.5)** V1 re-run under control: 12 of 12 valid runs, both flags, API 31 and 36, each fully traced. The consumed token was refused in every run. Under `FLAG_UPDATE_CURRENT` the held PendingIntent delivered the **current** token and committed once (a new logical command), which reproduces the 17:48:00 record's observable shape. Under `FLAG_CANCEL_CURRENT` it was `CANCELED`. The 17:48:00 record stays uncounted, its token unestablished |
| **P22** superseded tokens, both flags, uncertain and goal renders, force-stop, data clear | 3 + 12 + § 10 | `FLAG_CANCEL_CURRENT`: an old view's PendingIntent returns `CANCELED`, nothing is delivered. **`FLAG_UPDATE_CURRENT`: a superseded view dispatches the newest extras** (recorded: `oldPiLabel token=54YHvz` delivered `token=54YHvzQS1B8H…`, the current one, which committed). During a marker no transaction runs. **Flag chosen: `FLAG_CANCEL_CURRENT`**. **Correction (review):** the earlier sentence "after force-stop or a data clear nothing is written" isn't supported by a P22 run and is withdrawn. The P22 records are the superseded-view sends (3) and the removed-widget runs (12, § 9 below); none sent a held token across a real force-stop or a `pm clear`. Force-stop was exercised only by P7, with the **current, unconsumed** token, which was delivered and committed (§ 17). The data-clear evidence is P21 V3: an emulated clear (the main process killed, the database and widget files deleted, the holder kept alive), then an earlier backup restored, with a **consumed** token: the held PendingIntent returned `CANCELED` and the token's extras were refused (`tokenNotCurrent`), 3 of 3. Consumed, superseded and cancelled tokens across a force-stop, and any token across `pm clear`, are **NOT RUN**; they are mandatory regressions (spec W58). **(re-probe, § 30.3, § 30.4)** Now run, API 31 and 36, a real `am force-stop` and a real `pm clear`, the PendingIntents held by an external package. Every token class was covered (current, consumed with a marker, consumed after recovery, superseded, cancelled, removed instance, pre-clear). No stale token wrote anything, and the current token wrote at most once |

**Durability.**

- K5 (a kill between the temporary file's write and its rename) always
  left the old snapshot intact and readable.
- No run ever left a torn `snapshot.json` or `command.json`.
- The `.tmp` file was cleaned up by the next write.
- No guarantee was downgraded.

**Removed widgets.**

- A removed instance's PendingIntent **stays deliverable**. With the
  approved design, sending it after `onDeleted` **committed a glass**:
  4 of 4 runs (API 31), including a live-token case. **Review
  note:** the run records hold 5 such sends, all committed: one manual
  run and four driver records (the driver's first repetition was
  recorded twice).
- **Correction (proven):**
  - H2 also requires `widgetId` to be bound to the Quick Hydration
    provider (`AppWidgetManager.getAppWidgetIds`): 3 of 3 sends
    `DROPPED (H2): widgetId … not bound`, unchanged. **Review note:**
    these are the 3 valid runs of 5 with this setting. One failed in
    the driver before any send (an `IndexError`). In another the drag removed a different
    instance, so the sent widget was still bound and its send committed
    legitimately. Neither is counted.
  - Every removed-widget send carried the render's current token,
    because all instances share one token. So the approved design's
    commits were current-token commits.
  - **Not run:** a removal between a command's receipt and its
    execution. The spec now defines that case (§ 6.5, "Removal during
    a command"), and W53 makes it a mandatory test.
  - M8 also cancels a removed instance's "+1" in `onDeleted`: 3 of 3
    sends `CANCELED`.
  - Both are kept as defence in depth.

## 10. Date-boundary and marker findings (mandatory conditions A–C)

Runs were made on API 34 with the approved rules and with the proposed
corrections, on the same build (`markerRule`, `futureRule`). Each case
ran at least three times unless stated.

### A. Outstanding marker across date changes

- **A1, midnight, with the approved rule: FAIL (3 of 3).**
  - A K4 kill left a marker dated D (the glass committed, the outcome
    unknown).
  - After midnight, the approved C7 expiry ("a marker dated before `T`
    no longer affects any render") let the D+1 render offer "+1"
    **with the snapshot's still-current token**. That token had already
    been consumed by D's marker.
  - The tap passed the token check (the snapshot was never rotated) and
    **committed on D+1**.
  - So a consumed token became reusable merely because its marker's
    date differed from today's. That is exactly what condition A
    forbids, and it breaks H5.
- **Correction (smallest safe rule):**
  - **any** marker, whatever its date, makes every render uncertain;
  - every command is refused while it exists (M6, M7, C3);
  - it is removed only by a job's recovery publish (M4, M5), which
    rotates the token;
  - C7's date-based expiry is withdrawn.
- **A1 with the correction: PASS (3 of 3).** After midnight there was
  no "+1". A tap with the consumed token was refused
  (`O1 markerPresent`), then recovery ran. After the recovery the token
  was refused (`tokenNotCurrent`).
- **A2, time zone change into the next date:**
  - approved rule: "+1" offered on the next date's entry;
  - correction: uncertain, no "+1".
- **A3, clock rollback:** both rules show "Open NextRep to update"
  (the snapshot is dated later than today). No "+1"; a held token is
  refused.
- **A4, forward then back:**
  - **approved rule:** forward two days offered "+1" from a future entry
    with no Water stamp, and the tap **committed a glass dated two days
    ahead**; it stayed as a future row after the clock went back;
  - **corrected rule:** forward showed no "+1"; after the clock went
    back, the current render offered "+1" and logged one glass on the
    true date.
- **A5, a command spanning midnight:**
  - the marker was written on D;
  - the latch held the command before `BEGIN` across midnight;
  - both rules gave `refused staleDay` inside the transaction, with no
    write.
  - With the correction, the marker also blocks every other command
    until recovery.

### B. Future-dated snapshot entries

- **Approved rule:** in A4, a future entry let the receiver accept the
  command; a write dated in the future resulted.
- **Correction:**
  - "+1" is offered only when the snapshot's `generatedOn` equals the
    device's local date **and** today's Water entry has a non-null
    stamp;
  - future entries are display-only;
  - the receiver refuses a command whose date isn't the snapshot's
    generation date (`O1 notGenerationDate`) **before** it writes a
    marker or consumes the token.
- **With the correction: 3 of 3 refused (`notGenerationDate`), no
  write, no marker.** **(re-probe, corrected)** Those 3 refusals were
  harness-direct commands dated D+1 with the current token (record
  `S14 B-futureDated`), which is case D1 of spec § 6.4.1.
  - In the other scenarios (midnight while the app was closed, a time
    zone change, clock advancement, clock rollback, a future entry
    without a stamp) the corrected render offered **no "+1"**, so
    nothing was tapped (A1–A4).
  - A launcher holding a token from another day's render is refused by
    the token check or after its marker (`staleDay`), not by
    `notGenerationDate`. That is now shown directly: § 30.7, cases D1
    and D2, 24 of 24.
- The approved code path still refused these inside the transaction
  (`staleDay`), but only after consuming the token and writing a marker.

### C. Stale launcher views during recovery

- A marker was left, and a recovery job was held:
  - by a slow build;
  - by "engine not ready";
  - by a timeout.
- The stale "+1" PendingIntent was then sent three times from the
  holder process.
- **3 of 3 under each rule: no transaction**, `O1 markerPresent`; the
  widgets showed uncertain with no "+1" throughout.
- The receiver and coordinator, not the view, enforce the rule (M7).

**Rollback liveness.** After a clock rollback, a launcher keeps showing
the last (later-dated) render, possibly with "+1", until something
re-renders (HANG variant C).

- A tap there is refused, and nothing is written. **(re-probe,
  corrected)** The A3 records don't show this: their stale-copy sends
  returned no result, and their outcome lines are the earlier K4
  commit. It is now shown by § 30.7 D2 (`b-future`): the marker is
  written, `staleDay` before `BEGIN`, and nothing is written.
- Recommendation for 13E2: re-render on `ACTION_TIME_CHANGED` and
  `ACTION_TIMEZONE_CHANGED`. This isn't proven here; see § 25.

**Verdict for conditions A, B and C:**

- **resolved by the corrections above**, each proven on the emulator;
- the approved wording **fails** A and B and is corrected in
  [ANDROID_WIDGET_SPEC.md](ANDROID_WIDGET_SPEC.md);
- with the corrections, no unresolved condition remains.

## 11. Transactional eligibility

Probe-only repository variant (`inTxn=on`):

- the arc, the date, Water being on, and the render version are checked
  inside `commitDay`'s transaction;
- a debug latch held the command between receipt and `BEGIN` while the
  harness changed the data.

| Case | Expected | Observed |
|---|---|---|
| Today changed Water after the render (inc, or dec from 2) | refused, no write | `refused staleVersion` ×5 (inTxn on). With inTxn **off** the same race **committed** against the changed row: the in-transaction check is necessary |
| Restart committed between receipt and commit | refused | `refused arcCompleted` ×3 (the old arc ended); with inTxn off it **committed** to the old session |
| Restore between receipt and commit | refused | `refused arcCompleted` (the restored data replaced the session) |
| Restart / restore **with** the X invalidation (production order) | X runs after C | the X request queued behind the held C job; the C job then refused or ended; no old token or session wrote afterwards (X2) |
| Arc deletion during a held command | X after C, nothing written afterwards | X2 `deleteArc` ×2: as expected |
| Cancel Setup | — | **N/A by construction**: a setup has no active session and no snapshot token, so no command can exist (H7 refuses with no session); the X job is the same deletion path |
| Date change across the command | refused | `staleDay` (§ 10, A5) |
| Water off for today | refused, honest text | `refused habitDisabled` ×3; the widget shows "Water isn't in today's habits" and no "+1" |
| Water disabled / goal revised **during** a held command | committed (correct) | the edit is a revision effective **from the next day** (`HabitTrackingService.editHabit`), so today's glass is still valid, as on Today |
| Built-in Water renamed | committed | identity is `water`; the widget keeps the fixed "Water" label, never the personal title |
| A custom habit named "Water" | not touched | only `habitId == 'water'` is addressed |
| Built-in Water removed | refused | `habitDisabled` / no Water entry → no "+1" |
| Minimum Day | committed against the Minimum target | Q1 Minimum Day case |
| Goal reached | refused, no write | the service returns unchanged; "+1" isn't offered at the goal |
| Paused, ended or completed Arc | refused | `arcCompleted` / no "+1" in those states (§ 7) |

No refused command wrote progress or awarded XP: every refused run's
Water row and XP ledger were unchanged.

## 12. Fault-injection outcomes

Each point ran at least three valid times, on API 36 (K1–K7, F1, F2)
and API 34 (F3–F5). Every run recorded:

- the token, the marker, the transaction stage and the stored Water;
- the XP rows and the display;
- the recovery, and any second transaction.

| Point | Runs | Database | Display | Recovery and resend | Result |
|---|---|---|---|---|---|
| K1 before the marker | 4 | unchanged by the killed command | "Logging…" until the next render | token not consumed; the next tap logged exactly one glass | as spec |
| K2 after the marker, before `BEGIN` | 3 | unchanged | "Open NextRep to check today's Water" (O6) | the next process recovered the marker; the tapped token was refused | as spec |
| K3 inside the transaction | 3 | unchanged (rolled back) | O6 | as K2 | as spec |
| K4 after `COMMIT` | 3 valid (+3 earlier) | +1 | O6, never "failed" | recovered the stored value, a new token; the tapped token refused | as spec |
| K5 during the snapshot write | 3 valid (+3) | +1 | O6; the old snapshot intact | as K4 | as spec |
| K6 after the publish, before the marker delete | 3 valid (+1) | +1 | O6 (conservative) | the next job deleted the marker and rotated again | as spec |
| K7 during reminder reconciliation | 3 | +1 | the probe showed "Open NextRep to check…" on the tapped instance: the kill fell before the post-publish render reached the launcher. **Review correction:** that is the specified display. The published value appears only once its render reaches the launcher. Until then the last view stays (no "+1", never "failed") | marker already deleted; the resend was refused (`tokenNotCurrent`); no repeat; pending-list results below | as spec (revised C8, K7) |
| K8 (A1 hand-over) | — | — | — | **N/A**: A1 wasn't used (spec: "A1 only") | N/A |
| F1 snapshot I/O error after a commit | 3 | +1 | O4 "Glass logged · Open NextRep to refresh", no count, no "+1"; marker kept | the next job published and deleted it | as spec |
| F2 `reconcile` error | 3 | +1 | the published value | outcome stays committed; the pending list unchanged (25 / 13 before and after) | as spec |
| F3 error before the first write (`BEGIN` busy, read error) | 6 + 6 (F3pre) | unchanged | O2 "Couldn't log a glass", after a read | marker deleted after the republish | as spec |
| F4 error at a write statement | 5 | unchanged (rolled back) | O6, never "Couldn't log" | read after the end, a new token, no repeat | as spec |
| F4 error at `COMMIT` (before / after it took effect) | 3 + 3 | unchanged / +1 | O6 | stored value read after the end; no repeat | as spec |
| F5 reply lost after a commit | 3 | +1 | O6, then the stored value | waited for the transaction's end (M3); no repeat | as spec |
| F5 reply late after a commit (12 s, beyond the 4 s soft timeout) | 3 valid (+1 that didn't fire) | +1 | O6, then the stored value | the job kept its marker and waited for the late reply (M3), then published and deleted the marker; one glass, no repeat; a resend of the consumed token was refused | as spec |

**No path re-ran an uncertain increment.** Every resend of a consumed
token after K2–K7 or F1–F5 was refused. Recovery read storage only
after the engine reported the transaction's end, or after the process
died (SQLite rolls back a hot journal before the next read).

**K7 and the notification plugin's pending list.**

- `ReminderService.reconcile` cancels, then re-schedules.
- A kill between the two left the plugin's list **empty** in 1 of 3
  runs (25 Hydration and 13 Arc entries → 0 / 0). The list was never
  corrupt or unparseable.
- The same exposure exists for a kill during an in-app reconcile; it
  isn't specific to the widget.
- **Recovery:** the empty list was reproduced deliberately, 3 times
  on API 34 (process stopped, the plugin's `scheduled_notifications`
  set to `[]`). The next app launch's reconcile restored the full plan
  (24 Hydration and 13 Arc entries) within about 14 s each time
  (`K7recoveryEmpty`).
- Four more K7 kills (`K7recovery`) fell outside the cancel-to-schedule
  window and left the list intact.
- An earlier attempt was invalid and is recorded as such: the device
  was asleep, so no frame was drawn and the launch path never ran.
- The spec's "its old or new form" is corrected to "its old form, its
  new form, or empty, restored by the next reconcile" (R-W6).
- **Why the window exists (review).** A process's first `schedule` in
  `LocalNotificationScheduler` cancels every pending notification, then
  schedules the plan. A cold widget command always runs in a new
  process, so every cold tap that commits passes through that window.
  The app's own cold launch does too (v1.3.0 behaviour).
- **User impact (review).** While the list is empty, no NextRep
  reminder fires:
  - no daily reminder and no reflection reminder (planned 14 days
    ahead);
  - no Hydration Coach nudge (planned 7 days ahead);
  - none after a reboot either, because the plugin restores from the
    same list.

  Nothing else is affected: not the glass, its XP or the widget's data.
  The plan returns at the next reconcile: the app's launch or resume,
  midnight with the app open, a preference change, or the next widget
  command that commits or recovers. **Nothing bounds how long that
  takes** if the user doesn't open NextRep. This is an operational
  risk, not a data-integrity one. It needs explicit acceptance at Gate
  13E1 (E14) and again at Gate 13I with a production fault-injection
  result (spec W59).
- **Display (review).** A K7 kill can fall after the publish but before
  that render reaches the launcher. The tapped instance then keeps its
  last view ("Logging…" or the uncertain text), with no "+1" and never
  "failed", until a safe refresh: the next render from the snapshot. No
  definitive "logged" display is claimed before the launcher has
  received it (spec C8, W31).

## 13. Concurrency findings

**P23, refresh during a command.**

- **Setup:** a debug latch held the command at three points:
  - after the marker;
  - after the commit;
  - after the publish.
- **Injected while held:**
  - the app's launch;
  - pause and resume;
  - a Today commit;
  - midnight;
  - Arc resolution;
  - an invalidation.
- **Result: 24 of 24 PASS (API 36).**
  - Every P and X job ran after the C job (the traces show
    `P request queued` while held).
  - The marker survived until its own job deleted it.
  - The widgets rendered uncertain throughout.
  - The final snapshot equalled storage.
  - A Today commit made during the hold landed on top of the widget's
    commit (expected 2, stored 2).

**P16, Today "+" interleaved with widget taps** (3 runs, API 31).

- There was no lost update: final = Today increments + widget commits
  (5, 6, 5 as expected).
- A widget command whose render had been overtaken by a Today commit
  was refused (`staleVersion`).
- There was one engine, and Today re-read on resume.

**M9, no out-of-order publication** (3 runs).

- A slow P job (6 s after its read) was followed by a queued P job.
- The older build published first; the newer one followed with a
  rotated token.
- An older snapshot never overwrote a newer one.

**Queue overflow** (3 valid runs; M8 off so that 12 sends were
delivered).

- 12 sends gave 8 queued and 4 dropped (queue bound 8).
- One commit; the other queued commands were refused (`tokenNotCurrent`).
- The final value was +1.

**Engines, locks and deadlocks.**

- There was one engine per process in every trace. No two engines did
  NextRep work.
- No hidden fallback ran a command in another engine.
- **Lock order:** coordinator job → engine (method channel, main
  thread) → database transaction (Dart isolate). The coordinator never
  holds a lock the main thread or the isolate needs.
- No deadlock was observed in any run.
- The one stall (API 34) was the freezer case of § 6, not a deadlock.

**Multiple instances.**

- Two and three Quick Hydration instances, on API 24, 26, 31, 34 and
  36, all re-rendered to the stored value after each commit (P15, P1).

## 14. Reminder reconciliation

**P10** (API 31, Hydration Coach on, synthetic configurations, device
clock pinned). The same Water action was made from Today and from the
widget, and compared through:

- `dumpsys notification`;
- `dumpsys alarm`;
- the plugin's pending list.

| Scenario | Today | Widget | Result |
|---|---|---|---|
| Normal (3 → 4 of 8) | 24 Hydration + 37 total pending, 38 alarms | identical (24 / 37 / 38), no differing entry | identical |
| Goal reached (7 → 8) | the remaining nudges cancelled | identical | identical |
| Nudges before and at the goal (09:00) | at 2: ids 301–303; at 6: 303 only; at 8: none | at 8 by the widget: none | identical |
| Minimum Day target | the Minimum target governs the cancel | identical | identical |
| Coach disabled | no Hydration entries | no Hydration entries; logging still worked (no dependency on the Coach) | identical |
| Process restart after a widget log | — | the next launch's reconcile re-planned from storage | identical |
| Reconciliation failure (F2) | — | the commit stays committed; the list unchanged | as spec |
| Kill during reconciliation (K7) | — | § 12 | as corrected |

## 15. Unauthorized-intent tests (P9, Q10)

**Real cross-UID evidence.**

- **The second app** was a separate package, UID 10214, with **no
  permissions** and a throwaway signature:
  - an explicit "+1" broadcast to the action receiver was never
    delivered (non-exported component; nothing in NextRep's trace,
    Water unchanged);
  - `APPWIDGET_UPDATE` to a provider got `Permission Denial: not
    allowed to send broadcast android.appwidget.action.APPWIDGET_UPDATE`
    (a protected broadcast);
  - the deep links `nextrep://water/plus`,
    `https://nextrep.app/today?log=water` and `/settings` only opened
    or resumed MainActivity. The trace shows `P:resume` alone; there was
    no command and no write.
- **`adb shell`, unrooted (uid 2000):**
  - an explicit "+1" to the receiver, an implicit "+1" in the package,
    and a broadcast to the harness receiver were not delivered (the
    shell isn't the app's UID); Water and XP were unchanged;
  - `APPWIDGET_UPDATE` was denied (protected).
  - `run-as` works only because the probe is a debuggable build; the
    release APK isn't debuggable (`aapt2` checked in CI).
- **Legitimate host delivery:** launcher taps arrive with the
  launcher's callingUid and run the command (P1, P14).

**Instrumentation only** (root `am broadcast`, inside the device; not
security evidence). This tests the receiver's own validation, H2:

- a wrong action, no action, a missing or extra key, wrong types,
  `value` out of 0..50, a negative stamp, an invalid date (`2026-02-30`,
  malformed), and a token of the wrong length or alphabet: **every one
  `DROPPED (H2)`**, no write;
- a well-formed command with a fabricated token: `O1 tokenNotCurrent`;
- an unbound widget id (with the H2 correction): dropped.

**Other properties:**

- **No background activity launch:** the widget path never starts an
  activity; "Open NextRep" taps are explicit activity PendingIntents.
- **Immutability:** every PendingIntent is `FLAG_IMMUTABLE` and
  explicit (`dumpsys activity intents` showed `IMMUTABLE` with the
  component set).

## 16. Privacy and backup exclusion

**Content.**

- The widgets show only:
  - "NextRep" and "Water";
  - the Arc day and the habit counts;
  - the date stamp;
  - Water's count and target.
- There are no habit titles: a renamed Water still shows "Water". There
  is no journal, reflection, usage history, Focus Guard data or backup
  content.
- The snapshot contains only these values plus ids, the token and the
  dates (format 1).

**Lock screen and hub (P8).**

- Both providers declare `widgetCategory="home_screen"` only (`0x1`).
- On API 34 and 36, the only bound host was the Pixel Launcher (host id
  1024).
- API 36 offers no hub (communal) surface on this image:
  `sysui_flag_communal_service_enabled: false`, `isOnGlanceableHub=false`,
  and `dumpsys communal` reports no service. The hub is therefore **NOT
  RUN** (no supporting image), as the spec allows.
- Neither widget was offered anywhere but the home screen.
- **Physical OxygenOS lock-screen and hub qualification is NOT RUN.**
  It is required before interactive logging may ship, and it isn't
  inferred from a Pixel emulator.

**Backup exclusion (RO6).**

- Method: API 34, local transport:
  - `bmgr transport com.android.localtransport/.LocalTransport`;
  - `bmgr backupnow com.nextrep.nextrep`, which returned `Success`
    (2 runs).
- At backup time, the run-2 state included `no_backup/widgets/command.json`
  and `snapshot.json`.
- **The backup listing contained neither file, nor anything under
  `no_backup/`.** `app_flutter/nextrep.sqlite` was present, as
  designed by the existing backup rules.
- The debug build's 120 MB `flutter_assets` exceeded the transport
  quota, so it was removed before the backup. Release builds don't
  extract it.
- Device-to-device transfer follows the same `no_backup` exclusion; it
  isn't tested on a device.

## 17. Performance and battery measurements

**Method** (P3):

- **Build:** a `profile` (AOT) build of the probe, on the API 36 AVD,
  with the guard on the worker thread.
- **Taps:** real launcher taps (`input tap` on the "+1" bounds).
- **Timestamps:** taken from the device clock and the probe trace:
  - tap → `RECEIVE`;
  - engine start or reuse;
  - the transaction;
  - the publish;
  - `C TIMING total` → render.
- **Cold:** `kill -9` before each tap. **Warm:** a live process.
- **p95:** the 95th percentile, by nearest rank.

**Result** (fresh API 36 AVD, profile build, 22:00–22:42 on 5 Dec;
each sample taken only when the host's 1-minute load was ≤ 8 on 10
cores; recorded load 5.4–7.9; 30 samples per mode; every sample
committed):

| Mode | tap → receive | receive → rendered | tap → rendered | engine start or reuse | transaction | publish |
|---|---|---|---|---|---|---|
| warm (n = 30) | 316 / 520 / 2,087 ms | **832 / 1,344 / 1,583 ms** | 1,358 / 1,872 / 3,786 ms | 100 / 365 / 1,054 ms | 294 / 465 / 691 ms | 63 / 260 / 330 ms |
| cold (n = 30) | 1,967 / 2,574 / 2,631 ms | **1,383 / 1,657 / 1,665 ms** | **3,395 / 4,190 / 4,415 ms** | 733 / 978 / 1,005 ms | 183 / 266 / 360 ms | 93 / 188 / 208 ms |

Values are median / p95 / max. "tap → receive" for a cold tap includes
the process start. "engine" is headless engine creation plus Dart
readiness (cold: engine created in about 0.5 s, Dart ready about 0.6 s
later).

- **Against the 10 s limit:** the worst cold tap reached the rendered
  snapshot in 4.4 s, counted from the tap itself. That leaves at least
  5.6 s of margin (p95 margin 5.8 s), and the 8 s guard never fired.
- **Not a universal guarantee:** this is one emulator on an Apple
  silicon host. A slow phone, a debug build, or the first start after
  an update (asset extraction) are slower. That is why the guard runs
  off the main thread and the marker covers anything that outlives it
  (§ 6). Physical timing is a stage R check: NOT RUN.
- Raw samples: `runs-5560.jsonl` (`P3run2`, `P3v2`).

**Earlier run, recorded but not used for the verdict.** On 5 Dec,
17:21–17:35, the host ran other heavy work at the same time (another
process drove the load average far above the core count). It used an
older profile build with the guard on the main thread, 20 runs per
mode:

| Mode | tap → receive | receive → rendered (median / p95 / max) | engine | transaction |
|---|---|---|---|---|
| warm | 209 / 1,104 / 1,104 ms | 2,021 / 3,893 / 3,893 ms | 13.5 ms median | 470 ms median |
| cold | 1,886 / 3,588 / 3,588 ms | 3,555 / 11,848 / 11,848 ms | 978 ms median | 420 ms median |

**Execution limit.**

- A widget tap's broadcast arrives as a **foreground** broadcast
  (`flg=0x10000010`).
- With `goAsync()`, the receiver has **10 s** before a "bg anr" kill
  (API 31–36 behaviour). This is not the 60 s background limit.
- The production design keeps the commit inside that limit and puts the
  guard on its own thread.
- No universal timeout guarantee is claimed.

**Background states** (P7, P11, freezer).

- **App in the foreground or background, process killed:** taps
  committed (P1 on every API).
- **Force-stopped package:**
  - the widget's PendingIntent was **still delivered** on API 24, 26
    and 31;
  - the tap cleared the stopped state (`stopped=false`) and committed;
  - spec § 6.8 ("taps do nothing until the app is opened") is
    **wrong** and is corrected.
  - **Exactly what was tested (review):** one `P7forcestop` run per
    API (24, 26, 31; not 34 or 36). Each was `am force-stop`, then a
    real launcher tap on the "+1" of the render shown before the stop.
    That render's token was the **current, unconsumed** token: the
    trace shows the new process's coordinator, `RECEIVE`, the command
    with that token, a headless engine, and a commit (2 → 3, 3 → 4,
    3 → 4).
  - **Not tested:** a consumed, superseded or cancelled token across a
    force-stop, and any held token across `pm clear`. The related
    evidence comes from other conditions:
    - consumed tokens were refused after process deaths (K2–K7, P17);
    - cancelled tokens returned `CANCELED` (P13, P20, P22);
    - an emulated data clear refused a consumed token (P21 V3).
  - **(re-probe, § 30.3)** Now tested by token with a real
    `am force-stop` and an external holder.
    - API 31 kept NextRep's PendingIntents and delivered the held
      current token (one commit each).
    - API 36 **removed every NextRep PendingIntent at force-stop**, so
      every held copy, the current one included, returned `CANCELED`.
    - Consumed, superseded, cancelled and removed-instance tokens wrote
      nothing on either API, including those delivered on API 31.
  - **Force-stop is not a safety mechanism.** Nothing in the design
    relies on the stopped state. The receiver and the coordinator
    enforce every write check from durable state, the same as after any
    process death (spec § 6.8, R-W11, W58).
- **Reboot:**
  - every API delivered `APPWIDGET_ENABLED` and `APPWIDGET_UPDATE` to
    both providers after boot (API 24 traced as pid 2040: Arc
    `ENABLED`, `UPDATE [5]`; Water `ENABLED`, `UPDATE [4]`);
  - the render came from the existing snapshot, dated;
  - a cold tap after the reboot committed (API 24: 2 → 3, engine 1,069
    ms).
- **Standby buckets:** an app with a bound widget is pinned to
  **ACTIVE** (bucket 10). `am set-standby-bucket … rare` and
  `restricted` were ignored while a widget was bound.
- **Cached-app freezer:** § 6. Safety holds; liveness depends on the
  job ending before the guard.
- **Rapid taps:** P14 (§ 9).

**Battery** (P11, API 34).

- `dumpsys alarm` showed exactly **one** NextRep alarm, `RTC` (non-wakeup),
  `origWhen=2026-12-06 00:00:00`, `window=+1h`, `repeatInterval=0`
  (the inexact midnight render), besides the app's existing
  notification alarms.
- There were no wake locks attributed to NextRep in `batterystats` over
  the run, and no job, service, foreground or expedited work.
- Manufacturer battery managers aren't covered. The OxygenOS battery
  manager is a physical, R-stage check: NOT RUN.

## 18. Zero-network evidence (P12, Q14)

**Method:**

- per-UID `dumpsys netstats` deltas (rx and tx bytes) for NextRep's UID
  10192 on API 34;
- the About update check was never invoked;
- other UIDs' traffic is excluded by UID.

**Two runs, each step 0 bytes rx and 0 bytes tx:**

- 20 s idle baseline;
- a warm tap;
- `kill -9` plus a cold tap;
- publish and render;
- the midnight render action;
- a tap in airplane mode, which committed with no connectivity.

**Limitations.** These are netstats bucket granularity and emulator
networking only; the release build is measured per step at stage R.

## 19. P1–P24 results

| # | Result | Architecture | API / launcher | Evidence | Observed | Limitations / deviations |
|---|---|---|---|---|---|---|
| P1 | **PASS** | A2 | 24 Launcher3; 26, 31, 34, 36 Pixel Launcher | `P1*` records, shots | both providers `exported="false"`: discovery, placement (pin request on 26+, picker drag on 24), update, resize, 2–3 instances, removal and taps worked everywhere | OxygenOS launcher NOT RUN (physical); narrow layout needed below 31 |
| P2 | **N/A** | — | — | P1 | P1 passed, so the permission-protected exported alternative wasn't needed (spec: "If not") | — |
| P3 | **PASS** | A2 | 36 Pixel Launcher | § 17, `P3v2` | cold tap → rendered p95 4.19 s, max 4.42 s; warm p95 1.87 s; 30 + 30 samples, all committed; 8 s guard never fired | emulator only (phone NOT RUN); A1 not measured (not used) |
| P4 | **PASS** | A2 | 34, 36 | § 6 traces | every plugin initialized headless; `main()`'s launch work ran without a view, no UI side effect | — |
| P5 | **N/A** | — | — | § 6 | A1 not used; A2 met the criteria (spec: "A2 then A1"; A1 only if A2 fails) | — |
| P6 | **PASS (with correction)** | A2 | 31 Pixel Launcher | P6 records | a v1.2.0 install (schema v6) upgraded by the probe; the widget path before the first launch: `schemaGate user_version=6 expected=7` → no migration (`user_version` stayed 6), no write, "Open NextRep to finish updating". The normal launch then migrated v6 → v7 with data preserved | corrections: worker-thread guard (the main-thread guard ANR'd on the first post-update start), and H9 as a persisted state |
| P7 | **PASS** | A2 | 24, 26, 31, 34, 36 | P7 records | updates after reboot on every API; force-stop doesn't block taps (corrects § 6.8): a tap on the current, unconsumed token committed after `am force-stop`; renders stay dated | force-stop: one run each on 24, 26 and 31 only, current token only (§ 17); force-stop is not a safety mechanism. **(re-probe)** API 36 cancels every NextRep PendingIntent at force-stop, so the tap does nothing there until the next render (§ 30.3) |
| P8 | **PASS** | — | 34, 36 Pixel Launcher | P8 record | home screen only; no lock-screen or hub offer | hub NOT RUN (no supporting image); OxygenOS NOT RUN |
| P9 | **PASS** | A2 | 36 | P9 records | cross-UID and shell sends never reached the receiver; protected updates denied; deep links don't write; malformed extras dropped | — |
| P10 | **PASS** | A2 | 31 | P10 records | pending lists and alarms identical to Today | — |
| P11 | **PASS** | A2 | 34 | P11 records | one non-wakeup inexact RTC alarm; no wake lock, job or service; bucket pinned to ACTIVE | OEM managers NOT RUN |
| P12 | **PASS** | A2 | 34 | P12 records | 0 bytes per step, including airplane mode | emulator netstats granularity |
| P13 | **PASS** | A2 | 36 | P13 records | one commit per token; refused sends write nothing | — |
| P14 | **PASS** | A2 | 34 | P14 records | one commit per render, cold and warm; final render = storage | `input tap` cadence about 2 taps/s, not 3.3 |
| P15 | **PASS** | A2 | 31 (+24, 26) | P15 records | one commit per token across instances; all re-render | — |
| P16 | **PASS** | A2 | 31 | P16 records | no lost update; one engine | scripted, not split screen |
| P17 | **PASS** | A2 | 36, 31 | P17 records | no redelivery after a death during `goAsync()`; at most one commit | — |
| P18 | **PASS** | A2 | 36, 34 | § 12 | K1–K7, F1, F2 as § 6.6 (K7 note); resends refused | K8 N/A (A1 only) |
| P19 | **PASS** | A2 | 36, 34 | Q3, X2, § 10 | after midnight, Restart, restore, deletion and a Today change: nothing written, republished | Cancel Setup N/A by construction (§ 11) |
| P20 | **PASS** | A2 | 31 | P20, P15 | instance tokens independent; no double arrival; spent `FLAG_ONE_SHOT` → `CANCELED` | Pixel Launcher only |
| P21 | **PASS** (re-probe confirmed) | A2 | 36 | P21 records | V1–V3 recur the version; version-only accepts; the token refuses (3 of 3 per variant) | one earlier-driver V1 record committed on resend with an unestablished token; not counted (§ 9, § 29). **(re-probe)** V1 re-run: 12 of 12, both flags, API 31 and 36, fully traced (§ 30.5) |
| P22 | **PASS** (re-probe, § 30.8) | A2 | 36, 31 | § 9 | `FLAG_CANCEL_CURRENT` delivers nothing stale; `FLAG_UPDATE_CURRENT` delivers the newest extras (recorded); during a marker, no transaction | removed-widget PendingIntent committed → H2 bound check + M8 cancel in `onDeleted`. **Its force-stop part is NOT RUN** (no held consumed or superseded token sent across a force-stop); its data-clear part is shown only by P21 V3's emulation (review, § 9). **(re-probe)** Force-stop by token: 48 of 48 valid on API 31 and 36; `pm clear`: 6 of 6 (§ 30.3, § 30.4). API 24, 26 and 34 not re-probed |
| P23 | **PASS** | A2 | 36 | P23 records | 24 of 24 | — |
| P24 | **PASS** | A2 | 34 | § 12 | O2 only before the first write; O6 after; no repeat; late and lost replies waited for (M3) | — |

## 20. RO1–RO9 results

Stage E only. Stages I and R are not claimed.

| # | Criterion | E (13E1) | Evidence | I / R |
|---|---|---|---|---|
| RO1 | provider works `exported="false"` | **PASS** | P1 on 24, 26, 31, 34, 36 | A13 at 13E2; OxygenOS (physical) NOT RUN |
| RO2 | renders only from the snapshot | **PASS** | source inspection (§ 7) | A1, A2, A12 |
| RO3 | honest staleness | **PASS** (corrected marker rule) | ROstate, midnight re-render, § 10 | A3, A4, A10, A15 |
| RO4 | snapshot deleted before restore, Restart, deletion, Cancel Setup | not an E criterion (probe X jobs behaved as designed, X2) | — | A5, A6 at 13E2 |
| RO5 | home screen only | **PASS** | P8 | OxygenOS (physical) NOT RUN |
| RO6 | snapshot and marker not backed up | **PASS** | `bmgr` local transport, 2 runs | A7 |
| RO7 | zero network | **PASS** | P12 | A14; release per step |
| RO8 | no extra wake-ups; reboot and force-stop documented | **PASS** | P7, P11 | A14; matrix |
| RO9 | accessibility | not an E criterion | labels and 48 dp feasible (§ 7) | A11; TalkBack on the phone NOT RUN |

## 21. Q1–Q15 results

Stage E on the emulator. Every row is mandatory. The § 14 conditions
are included in Q4, Q8 and Q9.

| # | Criterion | E result | Evidence |
|---|---|---|---|
| Q1 | one canonical tracking path | **PASS** | § 8, traces, source inspection |
| Q2 | safe database and engine lifecycle | **PASS** | P4, § 6 (one engine, one database, plugins headless) |
| Q3 | transactional eligibility | **PASS** | § 11 (probe repository variant refuses inside the transaction, including a Restart committed between receipt and commit) |
| Q4 | replay and duplicates | **PASS** (with the § 9 and § 10 corrections) | P13, P17, P18, P21, P22; condition A. Every condition Q4 names is shown; its data clear by emulation. P22's force-stop part is NOT RUN and one P21 record isn't counted (§ 29: for review). **(re-probe)** PASS at E: force-stop by token and a real `pm clear` run; V1 under both flags reproduced and traced; no consumed token committed (§ 30.8) |
| Q5 | rapid taps | **PASS** | P14 |
| Q6 | concurrent app and widget operations | **PASS** | P16, P23, M9 |
| Q7 | multiple instances | **PASS** | P15, P20, P22 |
| Q8 | process death, unknown outcomes, marker ownership | **PASS** (corrected marker rule) | P18, P23, P24; condition C |
| Q9 | stale commands | **PASS** (corrected future-entry rule) | P19; condition B. **(re-probe)** Date gating defined and tested at its boundaries (spec § 6.4.1; § 30.7, 36 of 36) |
| Q10 | no unauthorized intent writes | **PASS** | P9 |
| Q11 | no headless migration | **PASS** (persisted H9 state) | P6 |
| Q12 | reminder reconciliation | **PASS** | P10, K7, F2. The list was never corrupt; empty after a K7 kill in 1 of 3 runs until the next reconcile: an operational risk (R-W6, E14), not a failure of Q12 |
| Q13 | lock-screen and hub privacy | **PASS** at E (emulator) | P8; OxygenOS NOT RUN (required at R, in 13H, before interactive logging ships) |
| Q14 | zero network | **PASS** | P12 |
| Q15 | battery and background limits | **PASS** | P3 (cold p95 4.19 s of 10 s), P11, § 17 (standby buckets, freezer recorded; OEM manager NOT RUN, physical) |

## 22. Separate GO / NO-GO verdicts

**(re-probe)** The re-review accepted the Arc Progress GO and set the
interactive verdict to **NO-GO pending Q4 early evidence**. The
verdicts after the targeted re-probe are in **§ 30.9**, and they
replace verdict 2 below. The text below is the original record.

**1. Arc Progress widget: GO** for 13E2.

- RO1, RO2, RO3, RO5, RO6, RO7 and RO8 are PASS at stage E on the
  emulator.
- The physical OxygenOS items are NOT RUN.
- It depends on no Quick Hydration criterion.
- It needs the narrow pre-31 layout and the corrected marker rule.

**2. Interactive Quick Hydration widget: GO** for 13E3, for the design as
corrected in spec revision 4.

- **Every Q criterion is PASS at stage E on the emulator** (§ 21).
- The approved S3 mechanism and the recovery rules were demonstrated:
  - P13, P17, P18, P21, P22 and P24;
  - conditions A, B and C;
  - 3 or more runs per fault point.
- There is no unresolved security or data-integrity finding. **(Review)**
  Two evidence questions are put to the independent reviewer rather
  than resolved here: the uncounted P21 record and the force-stop cases
  that weren't run (§ 29.4). Each
  failure of the approved wording (conditions A and B, the removed-widget
  PendingIntent, the main-thread guard, the transient H9 notice) has a
  minimal correction that was proven on the same build.
- The GO is for that corrected contract, which this PR writes into the
  spec. If the owner doesn't adopt the corrections (E8, E9), the verdict
  for the approved wording is **NO-GO** (it fails conditions A and B),
  and E11's fallback applies.
- The owner's approvals still needed are:
  - E2;
  - the corrections recorded under E8 and E9;
  - G7a and G7b as already recommended.
- The approved wording alone fails conditions A and B, and fails the
  removed-widget case.
- A GO authorizes **building** the path in 13E3. It qualifies nothing
  and authorizes no shipping.
- **Known operational risks** (none a data-integrity risk):
  - liveness after the 8 s guard, where the freezer can leave the widget
    uncertain until the app runs;
  - main-thread engine start on slow devices;
  - the stale "+1" after a clock rollback (taps refused);
  - none of these was observed within budget on the AOT build (§ 17);
  - **(review)** a K7 kill can leave no reminder pending until the next
    reconcile, with no upper bound if the app isn't opened (R-W6, E14);
  - **(review)** force-stop doesn't disable the widget: a tap on a
    current render logs a glass (R-W11, E15).
- The shipping rule (spec § 9.4) still applies, notably the required
  OxygenOS lock-screen and hub check.

No conditional GO is given.

## 23. Final proposed component inventory

These components would be added in 13E2 and 13E3 (proposed, not
applied). Every one runs in the main process. None has an
`android:permission`, because none is exported. Data lives in
`noBackupFilesDir/widgets/`.

| Class | Type | Exported | Intended caller | Data access | Purpose | Security boundary | Release assertion |
|---|---|---|---|---|---|---|---|
| `ArcProgressWidgetProvider` (13E2) | receiver (`AppWidgetProvider`), filter `APPWIDGET_UPDATE`, meta-data `appwidget-provider` | **false** | the system AppWidget service; the app's own explicit midnight alarm PendingIntent | reads `snapshot.json`, `command.json` | read-only render | non-exported; protected update broadcast; renders never write (M6) | present, `exported=false`, `widgetCategory=home_screen` only |
| `QuickHydrationWidgetProvider` (13E3) | receiver (`AppWidgetProvider`) | **false** | the system AppWidget service | reads both files; creates the explicit, immutable "+1" PendingIntents (`FLAG_CANCEL_CURRENT`); cancels them on hide and in `onDeleted` (M8) | render and token hygiene | as above | present, `exported=false`, `home_screen` only |
| `WidgetActionReceiver` (13E3) | receiver, **no intent filter** | **false** | only the app's own explicit PendingIntents, sent by the launcher | hands the command to the coordinator (H2, H3) | "+1" commands | non-exported, explicit, immutable; H2 validation including the bound-widget check | present, `exported=false`, no intent filter |
| `WidgetCommandCoordinator` (13E2 P/X; 13E3 C) | process object (not a component) | — | — | sole owner of both files and the token (M1) | serial jobs | — | — |
| time-change handling (13E2, recommended) | either an intent filter for `TIME_SET` / `TIMEZONE_CHANGED` on the Arc provider, or one non-exported receiver | false | system | triggers a render (no write) | re-render after rollback or a zone change | system-only protected broadcasts | must be proven in 13E2 (not probed) |

**Component count.** The Phase 12I baseline is 19.

- **13E2:** +1, the Arc provider (time changes handled on it), giving
  **20**; or **21** with a separate time-change receiver.
- **13E3:** +2, the Hydration provider and the action receiver, giving
  **22** (or 23).
- The release audit must assert the new exact count, not 19.

**Permissions** stay the exact seven. No `RECEIVE_BOOT_COMPLETED`, exact
alarm, foreground service or new permission is needed: widget updates
after boot come from the AppWidget service.

## 24. Future CI audit plan

Proposed; not applied in this documentation-only phase.

- **Exported allowlist:** extend the release workflow's `aapt2 dump
  xmltree` audit with an exact component allowlist.
  - Each widget receiver must be `exported=false`.
  - `WidgetActionReceiver` must have no `<intent-filter>`.
  - Each provider's filter may contain only `APPWIDGET_UPDATE` (plus
    the time-change actions if chosen).
  - The `appwidget-provider` XML must declare
    `widgetCategory="home_screen"` and no `keyguard` value.
- **Exact component count:** 20 (or 21) after 13E2, 22 (or 23) after
  13E3, in both CI and the release script.
- **Permissions:** the exact seven, unchanged.
- **Source tests:**
  - no `FLAG_MUTABLE`;
  - no implicit PendingIntent;
  - no `FLAG_UPDATE_CURRENT` for "+1";
  - no main-looper `Handler` for the goAsync guard;
  - no `RECEIVE_BOOT_COMPLETED`, `setExact`, `WAKEUP` alarm, service or
    job;
  - no SQLite access from Kotlin;
  - files only under `noBackupFilesDir`.
- **Minified build:** the headless entrypoint and the plugin registrant
  must survive R8. The interactive path is re-run on the minified build
  (stage R).

## 25. Known limitations

- **Emulators only:**
  - the owner's OnePlus and OxygenOS (lock screen, hub, launcher,
    battery manager) are **NOT RUN**, because they weren't authorized;
  - phone TalkBack is NOT RUN;
  - the hub is NOT RUN (no image supports it).
- **Debug and profile builds:** stages I and R re-prove every criterion
  on product code and on the signed, minified build.
- **Liveness after the guard** (freezer). An unusually slow command can
  leave the widget uncertain until the app runs again. Safety holds.
- **Rollback stale view.** A later-dated launcher view can show "+1"
  after a clock rollback until re-rendered. Taps are refused. A
  time-change re-render is recommended but not probed.
- **K7.** The plugin's pending list can be empty until the next
  reconcile. This is existing app behaviour, not specific to the
  widget, but every cold widget command passes through the same window.
  While the list is empty, no NextRep reminder fires (§ 12; spec R-W6).
  The widget may also stay uncertain until a safe refresh.
- **Timing** depends on the host. The early contended P3 run is
  recorded, not used.
- **Cadence:** `input tap` cadence was about 2 taps/s (P14).
- **P16** was scripted, not split screen.
- **Force-stop:** taps still work where the platform keeps the
  PendingIntent. This is a correction to the spec, not a defect.
  **(re-probe)** Every token class is now run across a real force-stop
  and a real `pm clear` on API 31 and 36 (§ 30.3, § 30.4).
  - API 36 cancels every NextRep PendingIntent at force-stop, so a "+1"
    shown before the stop does nothing until the next render.
  - API 24, 26 and 34 weren't re-probed (§ 30.10).
- **Removal between receipt and execution:** NOT RUN (spec W53).
- **Persisted `needsUpdate` across later renders:** shown for the
  render after the job only. Launcher updates, the midnight alarm and a
  reboot over the withdrawn snapshot are NOT RUN (spec W54).
- **Time-change re-render:** recommended, NOT RUN (spec A16, 13E2).
- **P21:** one earlier-driver record isn't counted (§ 9). **(re-probe)**
  Its token stays unestablished. V1 is now reproduced under both flags
  and fully traced (§ 30.5).
- **Achievements:** a widget glass defers its unlock to the next app
  launch (correctly dated).

## 26. Probe cleanup verification

Done on 5 December 2026, before the final validation.

**Restored and removed:**

- **Tracked files restored from `7ae4b6c`** with `git checkout 7ae4b6c
  --`:
  - `lib/main.dart`;
  - `lib/app/app.dart`;
  - `android/app/src/main/kotlin/com/nextrep/nextrep/MainActivity.kt`;
  - `android/app/src/debug/AndroidManifest.xml`;
  - `android/app/build.gradle.kts` (the temporary `profile` source
    sets).
- **Untracked probe code deleted:**
  - `lib/probe/` (the Dart bridge, the in-transaction repository
    variant, fault points and the harness);
  - `android/app/src/debug/kotlin/` (providers, the action receiver,
    the coordinator, the engine, the harness and holder receivers);
  - `android/app/src/debug/res/` (layouts, provider XML, drawables,
    strings).
  - `android/app/src/debug/` again holds only its original
    `AndroidManifest.xml`.
- **Never committed:** no probe code was committed, so the branch
  history contains no probe commit to keep private.
- **Fixture worktree** `~/labs/NextRep-13E1-v120fixture` removed
  (`git worktree remove`).

**Verified identical to `7ae4b6c`:**

- `git diff 7ae4b6c` over every tracked file under `lib/`, `android/`
  and `ios/`: no change;
- `pubspec.yaml`, `pubspec.lock`, `.github/`, `tool/`, `test/` and
  `integration_test/`: no change.

**No residue:**

- A search of `lib/`, `android/app/src/` and `ios/` for the probe's
  identifiers (`widget_probe`, `ProbeEngine`, `WidgetCoordinator`,
  `nextrep-widget-headless`, `probe_widget`) finds nothing.
- The only ignored files left are Flutter's standard generated ones
  (`GeneratedPluginRegistrant`, `Generated.xcconfig`, the Gradle
  wrapper, `local.properties`), the same as on a fresh checkout. No
  generated artifact is tracked.
- **Final diff from `7ae4b6c`:** `PROJECT_STATE.md`,
  `docs/ANDROID_WIDGET_SPEC.md`, `docs/PHASE_13B.md`,
  `docs/PHASE_13E1.md` (new) and `docs/V1_4_ROADMAP.md`, all Markdown.

**Devices:**

- The five `NR13E1_*` AVDs were shut down and deleted (`avdmanager
  delete avd`).
- `emulator-5554` was never addressed.
- The test app and its throwaway keystore exist only in the evidence
  directory, outside the repository.

**Evidence kept outside the repository** in
`~/labs/NextRep-13E1-evidence/`: the JSONL run records, drivers, logs
and screenshots. It holds synthetic data only, and no signing material
apart from the test app's throwaway key.

## 27. Final-tree test results

Run on the cleaned final tree (documentation-only diff from `7ae4b6c`).
These are not probe-build results.

Run on 5 December 2026 against working tree `7ae4b6c` + the five
Markdown files, after `flutter clean`. Toolchain as in § 3 (Flutter
3.47.5, OpenJDK 21). No `android/key.properties` exists in the
worktree, so the release build fell back to the debug key, as CI's does
(`CN=Android Debug`). No signing material was read or used.

| Step | Command | Result |
|---|---|---|
| Dependencies | `flutter pub get` | exit 0 |
| Format | `dart format --output=none --set-exit-if-changed .` | exit 0, no changes |
| Analyze | `flutter analyze` | exit 0, no issues |
| Completion sounds | `dart run tool/sounds/generate_completion_sounds.dart --check` | exit 0 |
| Full Dart suite | `flutter test` | **2,702 passed, 0 failed, 0 skipped** |
| Debug build | `flutter build apk --debug` | exit 0 |
| Release build | `flutter build apk --release` | exit 0 (R8, debug key) |
| JVM unit tests | `./gradlew :app:testDebugUnitTest` | **87 passed, 0 failed, 0 skipped** |
| Release permission audit | CI's audit steps, run locally on `app-release.apk` | pass |
| Sounds stored uncompressed | `unzip -v` on the release APK | 6 `.wav`, all `Stored` |

**Suites inside the full run:**

- **design system:**
  - `test/app/design_system_source_test.dart`;
  - `test/shared/design_system_components_test.dart`;
  - `test/integration/design_system_screens_test.dart`.
- **domain:** everything under `test/domain/`.
- **migration:**
  - `test/data/migration_test.dart`;
  - `test/data/arc_restart_test.dart`;
  - `test/data/weekly_review_rollback_test.dart`.
- **backup:** `test/domain/backup_format_test.dart`.

**Release audit details:**

- **Permissions:** exactly the expected 7:
  - `INTERNET`;
  - `RECEIVE_BOOT_COMPLETED`;
  - `PACKAGE_USAGE_STATS`;
  - `WAKE_LOCK`;
  - `VIBRATE`;
  - `POST_NOTIFICATIONS`;
  - `com.nextrep.nextrep.DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION`.
- **Forbidden items:** none of the forbidden permissions, no
  Accessibility, VPN or notification-listener service, no foreground
  service and no WebView activity.
- **Focus Guard:** the provider is present and not exported.
- **R8 keep rules:** WorkManager's are intact.
- **Components:** 19 manifest components (1 activity, 3 providers, 12
  receivers, 3 services), unchanged. No `appwidget-provider`, no
  `APPWIDGET_UPDATE` filter and no widget component.
- **Identity:** `com.nextrep.nextrep`, versionCode 4, versionName
  1.3.0.

**Invariants on the final tree:**

- schema `7` (`AppDatabase.schemaVersion`);
- backup `formatVersion = 4` (`lib/domain/backup/backup_document.dart`);
- `version: 1.3.0+4` (`pubspec.yaml`);
- no new routes: `lib/` is byte-identical to `7ae4b6c`;
- `git diff --check` is clean.

**v1.3.0 unchanged** (re-checked after the run):

- `refs/tags/v1.3.0` is still tag object `e2a2442`, peeling to
  `bba684b`.
- The release is still published (not a draft or pre-release), dated
  2026-11-30T16:47:50Z.
- **Assets:**
  - `NextRep-v1.3.0-android.apk`: 68,142,073 bytes, SHA-256
    `a7067597…54ec7f`;
  - `NextRep-v1.3.0-android.apk.sha256`: 93 bytes.

**CI on the PR head** is recorded in the PR, not in this file, because
this commit can't contain its own CI result.

## 28. Gate 13E1 owner decisions

Each decision is **PROPOSED**. None is recorded as accepted.
**(Gate 13E1 record)** The outcome after the merge is in § 31.4.

| # | Decision | Evidence | Risks | Recommendation | Dependencies |
|---|---|---|---|---|---|
| E1 | Arc Progress feasibility | § 7, § 20 | narrow pre-31 layout; OxygenOS not run | **GO** for 13E2 | E7, E8 |
| E2 | Interactive Quick Hydration feasibility | § 8–§ 15, § 21 | freezer liveness; main-thread engine start on slow phones; OxygenOS required before shipping; **(review)** R-W6, R-W11 | **(re-probe)** **GO** for 13E3, for the corrected design (spec revision 5, § 30.9; previously revision 4 with the review corrections, § 29); NO-GO for the approved wording without E8 and E9. **(Review)** The GO stands only if the reviewer accepts § 29.4: if P22's force-stop part or the uncounted P21 record is judged mandatory evidence at stage E, Q4 can't be PASS and the verdict is NO-GO until a re-probe, which isn't authorized here | E3–E10, E14, E15, G7a, G7b |
| E3 | Engine architecture | § 6 | main-thread engine init (seconds on slow devices) | **A2** (one cached engine per process); A1 not needed | — |
| E4 | Replay mechanism and tap semantics | § 9 | rapid taps collapse; an interrupted tap may be lost | **S3 render token**, at most one commit per token; accepted semantics as RG | G7a |
| E5 | Uncertain-outcome recovery | § 12 | the widget uncertain until a job runs | outcomes O1–O6, C1–C7 (C7 corrected), never repeat, storage first | G7b |
| E6 | PendingIntent strategy | P13, P20, P22 | `FLAG_UPDATE_CURRENT` lets stale views send the newest extras | **`FLAG_CANCEL_CURRENT`**, immutable, explicit, request code = widget id; cancel on hide **and in `onDeleted`** | — |
| E7 | Provider and receiver export | P1, P9 | — | all `exported="false"`; no permission-protected exported provider (P2 N/A); action receiver with no intent filter | — |
| E8 | Snapshot and marker contract | § 9, § 10, § 12 | — | format 1 under `noBackupFilesDir`; atomic writes; **corrections:** any marker blocks; H2 bound check; H9 persisted `needsUpdate`; worker-thread guard; narrow layout | — |
| E9 | Date-boundary conditions A–C | § 10 | — | adopt: any-marker rule; "+1" only when `generatedOn` = today with a stamped Water entry; refuse `date ≠ generatedOn` before the marker; recommend time-change re-render | E8 |
| E10 | Remaining physical evidence | § 16, § 25 | shipping blocked without it | **(review, stage reconciled)** physical checks are stage R only (spec § 9.1). Authorize them for **13H**, on the release-stage build: the OnePlus OxygenOS lock-screen and hub check (required for interactive logging), plus OxygenOS RO1 and RO5, phone Q5, Q8 and Q15, the OEM battery manager and TalkBack. The signed in-place upgrade follows in 13I. Anything not run by Gate 13I is NOT RUN there: Q13 then blocks interactive logging, and the rest needs explicit acceptance. None is required at 13E2 or 13E3 | owner |
| E11 | Interactive fallback or deferral | spec § 6.10 | the fallback must never look like logging | not needed if E2 is approved. If E2, E8 or E9 is declined, or the OxygenOS check isn't authorized before 13I: the labelled **"Open Water"** widget (opens Today at Water; never logs) in v1.4.0, with direct logging deferred to v1.5 | E2, E10 |
| E12 | Weekly Focus in the provisional scope | not tested here | schema v8 / format 5 | remains **CONDITIONAL**; decided at its later roadmap gate (Gate 13E3) | roadmap |
| E13 | Authorization to begin Phase 13C | this PR | — | recommended after this PR's independent review and the owner's approval; 13C doesn't depend on the widget verdicts | review |
| E14 | **(review)** Reminder interruption risk (R-W6) | § 12 K7, spec C8, W59 | a process death in the cancel-to-schedule window empties the pending list: no NextRep reminder fires until the next reconcile, with no upper bound if the app isn't opened; the window is pre-existing (v1.3.0 cold launch), and the widget adds cold reconciles | **accept explicitly** for building 13E3, with W31 and W59 mandatory, and **decide again at Gate 13I** on the release-stage W59 result. A scheduler that doesn't cancel before scheduling would close the window, but it changes existing reminder code; it is a candidate for 13E3 or 13H, decided by the owner and not assumed here | owner; E2 |
| E15 | **(review)** Force-stop semantics (R-W11) | § 17, spec § 6.8 | force-stop doesn't reliably disable the widget; **(re-probe)** every token class now proven on API 31 and 36 (§ 30.3); on API 36 force-stop cancels the PendingIntents, so a tap does nothing until the next render | accept that force-stop isn't a barrier or a safety mechanism; W58 mandatory at 13E3; re-confirmed at Gate 13I | owner; E2 |

## 29. Independent review corrections (F1–F3)

Review of head `012c3325aa7f0ddb08e77c9de26f91d82824e1cc` (CI run
47549654031: both jobs passed). The reviewer accepted these:

- the early feasibility verdicts;
- A2;
- the S3 mechanism;
- the evidence-driven security corrections;
- the documentation-only cleanup.

The reviewer also confirmed that exactly five Markdown files differ from
`7ae4b6c`. Three findings were raised; their resolutions follow.

**Rules for this correction:**

- **Documentation only.** No probe code was restored, no product code
  changed, no device was used, and no probe was re-run.
- Facts below that the report didn't already state were read from the
  existing run records in `~/labs/NextRep-13E1-evidence/` (the JSONL
  files and drivers), without changing them.
- Every earlier result is kept, including failures, limitations and
  corrections. Where the records didn't support a sentence, the sentence
  is corrected in place and the change is listed here.

### 29.1 F1: explicit production regression requirements

- **Index.** Spec § 11.1 is new. It lists every 13E1 correction and
  observation as a mandatory regression requirement (RR1–RR17) with its
  criteria at stage I and stage R.
- **New criteria.**
  - **A16:** the time-change and time-zone-change re-render, which 13E2
    must prove.
  - **A17:** date boundaries on the Arc widget.
  - **W44–W59** (13E3) cover: the marker across midnight; time zone
    changes; clock rollback, and forward then back; a command spanning
    midnight; render and receiver gating on `generatedOn` (future
    entries included); a missing Water stamp; the removed-instance
    binding check; `onDeleted` cancellation; removal between receipt
    and execution; persisted `needsUpdate` across later renders; the
    worker-thread guard; the guard followed by freezing; no premature
    marker clearing and no replay; force-stop and data clear by token;
    reminder fault injection.
  - **W31** is rewritten (§ 29.3).
- **Mappings.** These are updated with the new identifiers:
  - spec § 9.3: RO3, RO8, and the RO1, RO5 and RO9 stage columns;
  - spec § 9.4: Q4, Q5, Q7, Q8, Q9, Q10, Q11, Q12, Q13 and Q15;
  - spec § 10: the App state, Instances, Faults, Day, Update and
    Reminders rows.
- **Probe logs.** No requirement relies on a probe log. The E column of
  § 11.1 is the feasibility evidence only, and "NOT RUN" there means the
  I test is the first proof.
- **A widget removed after receipt.** The rule is now defined (spec
  § 6.5, H2, H10, O1, R-W12):
  - The binding is checked again at the start of the command's job,
    before the marker.
  - A command not yet accepted is refused (`widgetNotBound`), with no
    marker, no write and no consumed token.
  - An accepted command (its marker written) completes or is recovered
    as usual: at most one glass, never repeated.
  - No delivery reaches a marker without the job-start check.

### 29.2 F2: force-stop behaviour by token

| Token held across a force-stop | Tested in 13E1? | Evidence | Result | Production requirement |
|---|---|---|---|---|
| Valid, current, unconsumed | **yes**: one `P7forcestop` run each on API 24, 26 and 31 (not 34 or 36); a real launcher tap on the render shown before the stop | P7 records (§ 17) | delivered; a new process; `stopped=false`; **one glass committed** | W58, on all four API levels |
| Consumed (its marker written) | **no** | refusal shown only after process deaths (K2–K7, P17) | NOT RUN | W58 |
| Superseded or cancelled | **no** | `CANCELED` shown only without a force-stop (P13, P20, P22) | NOT RUN | W58 |
| From before a data clear | **emulated only**, with a **consumed** token: the main process killed, the database and widget files deleted, the holder alive, then an earlier backup restored. `pm clear` itself wasn't used, because it would also kill the holder | P21 V3, 3 of 3 | the held PendingIntent `CANCELED`; the consumed token's extras refused (`tokenNotCurrent`) | W58, with `pm clear` and any held token |

**What changed.**

- P22's sentence "after force-stop or a data clear nothing is written"
  had no supporting P22 run. It is withdrawn in § 9 and § 19.
- P22 is now recorded as PASS (with correction) **for the cases run**.
  Its force-stop part is NOT RUN, and its data-clear part is shown only
  by the emulation.
- P7, § 17 and spec § 2.1, § 6.5, § 6.8, § 8, § 9.2 (P22), R-W11 and
  W58 now say the same thing:
  - **Force-stop doesn't disable the widget and isn't a safety
    mechanism.**
  - A current token logs one glass after it.
  - Every write check is enforced by the receiver and the coordinator
    from durable state.
- The report no longer claims that force-stop prevents writes.

### 29.3 F3: reminder interruption and display

Reconciled across report § 12 (the K7 row and its paragraph) and § 21
(Q12), and spec O5, K7, F2, the new C8, R-W6, W31 and the new W59:

- **The glass.** A committed glass stays committed. There is no false
  failure, and no automatic increment retry or replay. The consumed
  token is refused.
- **The display.**
  - The widget shows the published value only once the launcher has
    received that render.
  - After a kill before that, the tapped instance keeps "Logging…" or
    the uncertain text until a safe refresh: the next render from the
    snapshot, from a launch, a launcher update, the midnight alarm or
    the next job. It shows no "+1" and never "failed".
  - No criterion requires a definitive logged display that the launcher
    hasn't received. The probe's K7 display is therefore the specified
    one, not a deviation.
- **The reminder plan.**
  - The next reconcile rebuilds the plan from storage, compared id by
    id in W31 and W59.
  - Until then the plugin's pending list may be old, new or empty,
    never corrupt.
  - The window comes from the scheduler's first `schedule` in a
    process, which cancels everything before it schedules. A cold widget
    command always runs in a new process.
- **The user impact.** While the list is empty, no NextRep reminder
  fires, including after a reboot: no daily or reflection reminder (14
  days ahead) and no Hydration Coach nudge (7 days ahead). That lasts
  until the next launch, resume, midnight with the app open, preference
  change, or widget command that commits or recovers. **Nothing bounds
  it** if the user doesn't open NextRep.
- **Mandatory regression.** W59 injects a death in the window, at I and
  on the minified build at R.
- **Risk acceptance.** This is an operational risk, not a
  data-integrity one. It is put to the owner as **E14**:
  - accept it explicitly at Gate 13E1, for building;
  - decide it again at Gate 13I, on the W59 result. The shipping rule
    in spec § 9.4 now requires this.
  - A scheduler change that avoids cancel-before-schedule is noted as a
    candidate. It touches existing reminder code, so it is the owner's
    choice and isn't assumed.

### 29.4 Evidence questions put to the independent reviewer

**(re-probe)** Both questions were answered by the targeted re-probe:
force-stop in § 30.3 and § 30.4, and P21 V1 in § 30.5.

These are reported, not resolved here:

1. **P22's force-stop part is NOT RUN** (§ 29.2).
   - My assessment: Q4 stays PASS at stage E.
   - Every condition Q4's own criterion names is shown: repeated sends,
     duplicate delivery, a send after a process death, V1–V3, both
     flags, and a data clear (by emulation).
   - Force-stop isn't among those conditions.
   - P7 shows that the snapshot survives a force-stop: its token was
     still current afterwards.
   - The checks that refuse consumed and superseded tokens read only
     that durable state.
   - Even so, P22's own pass condition named force-stop, and that part
     wasn't run.
2. **One P21 record isn't counted** (§ 9).
   - The first V1 record (17:48:00) was made by an earlier driver
     revision that didn't set the PendingIntent flag mode.
   - It recorded its resend through the held PendingIntent as delivered
     and committed (5 → 6), and the run's trace wasn't kept.
   - So its token can't be established.
   - Under `FLAG_UPDATE_CURRENT` a held PendingIntent delivers the
     newest, current token (P22), which would make the commit
     legitimate. That is an inference, not evidence.
   - The 9 runs of the revised driver refused the consumed token in
     every variant (3 of 3 each).
3. **Corrected counts, not gaps:**
   - the removed-widget binding check was 3 of 3 valid runs out of 5
     (one driver error, and one run that removed a different
     instance);
   - the approved design committed in 5 of 5 removed-widget records
     (previously reported as 4 of 4).

**What follows from the reviewer's judgement.** If the reviewer treats
item 1 or item 2 as mandatory evidence at stage E:

- Q4 isn't shown at E, and under spec § 9.4 the interactive verdict is
  **NO-GO** until a targeted re-probe;
- no re-probe is authorized here;
- the Arc Progress verdict is unaffected.

**Already NOT RUN and now mandatory production tests** (none of these
is an E criterion):

- removal between receipt and execution (W53);
- the persisted `needsUpdate` state across later renders (W54);
- the time-change re-render (A16).

### 29.5 Where physical checks belong (reconciled)

These references disagreed:

- the PR description said phone Q5, Q8 and Q15 were needed "at stage
  I";
- E10 said "13H or 13I";
- the roadmap's Gate 13E2 row allowed an OnePlus launcher check "if
  authorized".

**The rule now** (spec § 9.1):

- Physical-device checks are **stage R only**. They are planned in
  13H, on the release-stage build, with the signed in-place upgrade in
  13I. Each needs the owner's authorization.
- None belongs to stage E or stage I. The 13E2 and 13E3 gates are
  decided on emulator and automated evidence.
- Q13's OxygenOS lock-screen and hub check is **required** before
  interactive logging ships.
- Every other physical item is either run or explicitly accepted as
  NOT RUN at Gate 13I.

The spec's R columns, § 10, R-W8, E10, the roadmap and the PR
description now say this.

### 29.6 Revised Gate 13E1 decisions

All are still **PROPOSED**. None is recorded as accepted.

- **E2** now depends on E14, E15 and the reviewer's view of § 29.4.
- **E10** places every physical check in 13H (stage R).
- **E14** is new: explicit acceptance of the reminder interruption risk
  (R-W6), at Gate 13E1 and again at Gate 13I.
- **E15** is new: force-stop isn't a barrier or a safety mechanism
  (R-W11).
- E1 and E3–E13 are unchanged.

### 29.7 Limitations kept explicit

All of these stand unchanged:

- the P14 cadence of about 2 taps/s;
- P16 scripted rather than split screen;
- the hub NOT RUN (no image supports it);
- device-to-device transfer not tested (only the `bmgr` local transport
  was);
- every OxygenOS and phone check NOT RUN;
- the early contended P3 run, recorded but not used.

The early GO verdicts authorize building only. They are not permission
to ship.

## 30. Targeted Q4 re-probe (13E1 re-review)

The re-review accepted these:

- F1–F3, RR1–RR17, A16–A17, W44–W59, A2, S3;
- the Arc Progress GO.

It set the interactive verdict to **NO-GO pending Q4 early evidence**,
and authorized only a narrow, temporary, debug-only re-probe:

- P22 with a real force-stop, token by token;
- a real `pm clear`;
- a controlled P21 V1 ABA, run under both flags;
- the date-gating boundaries.

This section records that re-probe. Every earlier result in §§ 1–29 is
kept as it was, except where a sentence is corrected below and marked
**(re-probe)**.

### 30.1 Isolation

- **Branch and worktree.** The existing
  `phase/13e1-v1.4-widget-feasibility` worktree at
  `~/labs/NextRep-13E1`, at head `419b4c0` before the re-probe.
- **The trusted checkout** `~/labs/NextRep` wasn't touched. No signing
  material was read or used.
- **Devices.** Two new disposable AVDs, started with `-wipe-data`:
  - `NR13E1R_API36` (`emulator-5560`, API 36, `google_apis`);
  - `NR13E1R_API31` (`emulator-5564`, API 31).
  The personal emulator on port 5554 was never addressed. No physical
  device was used.
- **Data.** Synthetic only: a seeded Arc and probe taps. The backup used
  in § 30.4 is a synthetic export, moved with `adb root` on the
  disposable emulator only.
- **Test package.** `com.example.nrhost`:
  - a disposable widget host and PendingIntent holder;
  - hand-built outside the repository, with `javac`, `d8`, `aapt2` and
    `apksigner`;
  - signed with a throw-away key generated for it;
  - `targetSdk 34`.
  It binds and deletes Quick Hydration instances through
  `AppWidgetHost`, under `appwidget grantbind` on the emulator, and it
  holds the "+1" PendingIntents that NextRep hands it, the way a
  launcher holds them. It runs in its own process, so a force-stop or
  data clear of NextRep can't kill it (its pid was checked around every
  stop and clear). It has no access to NextRep's files: it only holds
  PendingIntents, as a launcher does.
- **Unchanged in the repository:** no dependency, permission, schema,
  backup-format or version change. The final PR is Markdown only
  (§ 30.11).

### 30.2 Probe reconstruction and its differences

The original probe source was removed at the end of 13E1 (§ 26) and
wasn't kept elsewhere. It was **reconstructed** by replaying, in order,
the file-creating and file-editing operations recorded in the original
13E1 session:

- operations 0–9, 11, 13–17, 19, 22, 25, 29 and 30 by a replay script;
- operation 12 (base64 decoding of the harness's `dart` arguments)
  applied by hand, after a filtering gap was found;
- a second scan of the session found nothing else that touched probe
  files.

The replay is evidence tooling, kept outside the repository. It also
rewrote the evidence driver `faults.py`. Its content is unchanged (the
replayed edit was already present exactly once), but its modification
time changed.

Reconstructed:

- the five tracked files the probe modified (debug manifest, Gradle
  profile source sets, `MainActivity.kt`, `lib/main.dart`,
  `lib/app/app.dart`);
- `lib/probe/`, and the debug-only Kotlin and resources under
  `android/app/src/debug/`.

**Differences from the original probe**, each debug-only:

| # | Difference | Why |
|---|---|---|
| D1 | The defaults of every probe mode are the corrected design (any-marker rule, `generatedOn` gating, binding check, M8 in `onDeleted`, worker-thread guard, persisted H9, `FLAG_CANCEL_CURRENT`, M8, in-transaction checks). The original defaults were the approved wording | `pm clear` deletes the probe's `modes.json`, which would silently revert to the approved wording |
| D2 | The `handover` harness operation can target the external `nrhost` package (`FLAG_INCLUDE_STOPPED_PACKAGES`). The debug manifest gains `<queries><package android:name="com.example.nrhost"/></queries>` so the broadcast is visible to it | an in-package holder is killed by force-stop |
| D3 | Each created "+1" PendingIntent is logged with the full token, the flag mode and the PendingIntent's identity. The original logged 6 characters of the token | token-by-token evidence |
| D4 | The host-side driver also reads logcat (tag `NRProbe`) by time, not only the trace file | `pm clear` deletes the trace file |
| D5 | The receiver's `RECEIVE` line logs the extras actually delivered (`delivered=…`) | the delivered token must be recorded, not inferred |
| D6 | A debug latch after the in-transaction checks, before the write (`latchAfterCheck`; released like the existing `beforeTxn` latch). Installed before the date-gating runs only | boundary case D4 (§ 30.7) |

New drivers (outside the repository):

- `rp.py`, the shared driver;
- `fs.py`, `dc.py`, `aba.py` and `dg.py`, one per case family;
- `analyze.py`, the summaries;
- `nrhost/`, the test package.

They write separate records (`reprobe/reprobe-5560.jsonl`,
`reprobe/reprobe-5564.jsonl`). The original `runs-*.jsonl` files are
untouched.

**The app-side harness.** It is a root-uid `am broadcast` to the
non-exported receiver, with the exact extras of a held PendingIntent.
It is used **only** to show the app's own decision when the platform
didn't deliver. It goes through the receiver (H2 parse, binding check)
and the coordinator. It is never reported as PendingIntent delivery,
and every table keeps the two apart.

### 30.3 P22: actual `am force-stop` by token

**Method, per run:**

1. Render, then hand the newest "+1" PendingIntent to `nrhost`.
2. Drive the token into the case's class.
3. Record:
   - the token and marker, read with `adb root` (no NextRep process
     started);
   - the platform's PendingIntent records (`dumpsys activity intents`);
   - Water and XP.
4. Run `am force-stop com.nextrep.nextrep`, then check that NextRep has
   no process, that `nrhost` has the **same** pid, and that the package
   shows `stopped=true`.
5. `nrhost` sends the held PendingIntent. `CANCELED` means the platform
   refused it. `sent` means it was dispatched, and the trace shows
   whether NextRep's receiver ran and which token it received.
6. Separately, check the same token on the app side with a root-uid
   broadcast that carries the token's exact extras. This is the
   internal harness, not a PendingIntent. It goes through the receiver
   (H2 parse, binding check) and the coordinator.
7. Send the held PendingIntent a second time.

The corrected design ran throughout: `FLAG_CANCEL_CURRENT`, M8, the
any-marker rule, the binding check, and M8 in `onDeleted`. Two
variants turned a cancellation off so that the PendingIntent itself
would be delivered.

| Case | API | Valid runs | Held PendingIntent after force-stop | Delivered / token received | App-side check of the same token | Transactions after force-stop | Water, XP |
|---|---|---|---|---|---|---|---|
| **FS1** valid, current, unconsumed | 31 | 3 of 3 | `sent` | yes, 3 of 3; the held token (= the snapshot's) | not needed: the PendingIntent itself committed | **1 per run** (the token's one commit); second send `CANCELED` | +1 per run; XP 0 → 0 |
| | 36 | 4 of 4 (3 + 1 earlier trial run) | **`CANCELED`** | no | committed **once** | 1 per run (app-side); second send `CANCELED` | +1 per run; XP 0 → 0 |
| **FS2** consumed, marker outstanding (K4: commit, then death before publish) | 31 | 3 of 3 | `CANCELED` (M8 cancelled it at the marker render) | no | `markerPresent`, then recovery | **0** | unchanged after the consuming commit; XP unchanged |
| | 36 | 3 of 3 | `CANCELED` | no | `markerPresent`, then recovery | **0** | unchanged |
| FS2, variant `m8=off` (the PendingIntent left live) | 31 | 3 of 3 | `sent` | **yes, the consumed token** | PendingIntent: `markerPresent` → recovery; then app-side `tokenNotCurrent` | **0** | unchanged |
| | 36 | 3 of 3 | `CANCELED` (force-stop removed it) | no | `markerPresent` → recovery | **0** | unchanged |
| **FS3** consumed, recovered before the force-stop | 31, 36 | 3 + 3 | `CANCELED` | no | `tokenNotCurrent` | **0** | unchanged |
| **FS4** superseded (Today "+" after the render) | 31, 36 | 3 + 3 | `CANCELED` | no | `tokenNotCurrent` | **0** | unchanged |
| **FS5** cancelled (goal reached; "+1" hidden, M8) | 31, 36 | 3 + 3 | `CANCELED` | no | `tokenNotCurrent` | **0** | unchanged (the 15 XP came from Today's goal, before the stop) |
| **FS6** removed instance (host deleted it; M8 in `onDeleted`) | 31, 36 | 3 + 3 | `CANCELED` | no | `DROPPED (H2): widgetId … not bound` | **0** | unchanged |
| FS6, variant `m8delete=off` (`m8` also off, left over from the previous variant; recorded in each run's modes) | 31 | 3 of 3 | `sent` (twice) | **yes**, the removed instance's token (the current one) | PendingIntent and app-side: `not bound` | **0** | unchanged |
| | 36 | 3 of 3 | `CANCELED` (force-stop removed it) | no | `not bound` | **0** | unchanged |

**Totals.**

- **Runs:** 48 valid of 48 (2 APIs × 8 case and variant rows × 3),
  plus 1 earlier valid trial run of FS1 on API 36, which is reported.
  No run was invalid.
- **Consumed tokens** (FS2, FS2 `m8=off`, FS3: 18 runs; 3 delivered
  through a live PendingIntent on API 31): **0** transactions.
- **Superseded, cancelled and removed-instance tokens:** **0**
  transactions.
- **The valid current token:** exactly **one** transaction per run,
  never two. The second send was `CANCELED` in every run.

**The platform differs by API. This is evidence, not a design
assumption.**

- **API 31:** force-stop left NextRep's PendingIntent records in place
  (`dumpsys` counts equal before and after). A live PendingIntent was
  delivered, started a new process and cleared the stopped state.
- **API 36:** force-stop **removed every NextRep PendingIntent record**
  (for example 1 → 0). Every held copy then returned `CANCELED`,
  including the valid current token's. **A "+1" shown before a
  force-stop does nothing on API 36** until NextRep renders again.
  Force-stop also cancels the midnight alarm, and a stopped package
  receives no broadcasts, so in practice that render comes from the
  next launch of NextRep.
- **Not run:** API 24, 26 and 34 in this re-probe. P7 showed delivery
  on 24, 26 and 31. Where between 31 and 36 the behaviour changes is
  not established here.

**Force-stop is not the security mechanism.** On API 31 a live consumed
token (FS2 with `m8=off`) and a live removed-instance token (FS6 with
`m8delete=off`) **were delivered** after the force-stop, and the
coordinator and the receiver refused them. On API 36 the platform's
cancellation came first, and the app-side harness showed the same
refusals for every token class.

**PendingIntent identity and flags.**

- Every "+1" PendingIntent record had `requestCode` = the widget id and
  `flags=0x4000000` (`FLAG_IMMUTABLE`). `FLAG_CANCEL_CURRENT` is a
  creation flag and isn't stored in the record.
- Each held copy's label records the full token, the flag mode and the
  PendingIntent's identity at creation. `nrhost` records its own view
  of the PendingIntent and the creator package (`com.nextrep.nextrep`).
- The run records keep each PendingIntent's `toString()`, the
  `dumpsys` record lines, and the token received, as logged by the
  receiver's `delivered=` line.

### 30.4 P22: actual `pm clear com.nextrep.nextrep`

**Method, per run:**

1. `nrhost` holds four "+1" PendingIntents:
   - **consumed:** committed through its own PendingIntent;
   - **superseded:** a Today "+" after its render;
   - **cancelled:** a second instance, bound and then deleted by the
     host (M8 in `onDeleted`);
   - **valid current, unconsumed.**
2. A synthetic backup is exported and pulled to the host.
3. `pm clear com.nextrep.nextrep` runs. Then each held PendingIntent is
   sent, before any launch.
4. The app-side harness checks the pre-clear current token (root-uid
   broadcast).
5. The app is launched normally, and the synthetic backup is pushed
   back and restored through the app's own restore.
6. Every old token is checked again, on the app side and through its
   PendingIntent.
7. A new render's token is handed to `nrhost` and sent.

`nrhost` survived every clear (same pid, 4 copies held). No other app
was given access to NextRep's private files. The backup was moved with
`adb root` on the disposable emulator only.

| Check | API 31 (3 of 3 valid) | API 36 (3 of 3 valid) |
|---|---|---|
| After the clear | no `no_backup`, `app_flutter` or `files` directory; no snapshot, no marker, no database; the host's widget binding kept (`hostIds [2]`) | the same |
| Platform PendingIntent records | **kept** (4 → 4; this includes leftovers from FS6 `m8delete=off`) | **kept** (1 → 1): unlike force-stop on API 36, `pm clear` didn't remove them |
| Consumed, superseded, cancelled copies sent after the clear | `CANCELED`, not delivered: the app cancelled them before the clear | the same |
| **Valid current copy** sent after the clear | **delivered**; the pre-clear token received; `C REFUSED O1 noSnapshot`; a publish of the empty state (no Arc); **0 transactions** | the same |
| Database after those sends | a fresh database created by the engine start: no Water row, no XP | the same |
| App side, pre-clear current token, before init | `tokenNotCurrent` (a new empty-state token), 0 transactions | the same |
| Restore of the synthetic backup | Water and XP back to the pre-clear values (5, XP 0). **A new token, never one of the old ones** (`newTokenIsOld: false`, 3 of 3) | the same |
| App side, every old token after the restore | consumed, superseded, current: `tokenNotCurrent`; cancelled (removed instance): `DROPPED (H2) … not bound`; **0 transactions** | the same |
| Old PendingIntents after the restore | all 4 `CANCELED` (the post-restore render replaced the current one) | the same |
| **New valid token** after normal init | delivered; **exactly 1 commit** (5 → 6) | the same |

**Totals:** 6 valid runs of 6. Old tokens: 0 transactions in **78**
checks (per run: 4 sends after the clear, 1 app-side check before init,
4 app-side checks and 4 sends after the restore: 13 per run). **(Gate
13E1 record)** The report said 54, an arithmetic error: the kept records
hold 78 checks; see § 31.3. New tokens: 1
transaction in each of 6 runs.

**Recorded driver defect.** The driver's own `pass` field is `false` in
all 6 runs. Its log counter counted every logcat line containing
`outcome=committed`, and the `C TIMING` line repeats that text, so the
new token's single commit was counted twice. The analysis recounts from
the `C REPLY outcome=committed` lines, which are kept in each record.
Each record's Water value rose by exactly 1. The records are unchanged.

**Platform evidence, kept separate from the app's behaviour.** On both
APIs `pm clear` did **not** cancel the current PendingIntent. A
launcher's copy of the last "+1" is therefore delivered to the cleared
app. The app refused it (`noSnapshot`) because no snapshot, and so no
current token, survives a data clear. That is the safety mechanism, not
the platform.

### 30.5 P21 V1: controlled ABA, `FLAG_CANCEL_CURRENT` and `FLAG_UPDATE_CURRENT`

**Method, per run.** The same steps as the original V1, on API 31 and
API 36. Modes as in the original P21: `m8` off, the any-marker rule,
`futureRule=current`, in-transaction checks on. The PendingIntent flag
is set explicitly for each run. The holder is now `nrhost`, outside the
package (§ 30.2); the original used the `:holder` process.

1. Pin the probe clock to second *s*. Today "+". Publish and render
   token **T1** with render version (*v*, *s*).
2. Hand the newest "+1" PendingIntent to `nrhost` (label: the full T1).
3. Send it: one commit consumes T1 (*v* → *v*+1). The publish rotates
   to **T2**.
4. Today "−" in the same pinned second. The version recurs, (*v*, *s*)
   again. The publish rotates to **T3**.
5. `nrhost` resends the original PendingIntent. Record whether it was
   delivered, the extras the receiver actually got (`delivered=…`), the
   token, the decision, the transactions, and Water and XP before and
   after.
6. App side: replay T1's exact extras with a root-uid broadcast (the
   internal harness, not a PendingIntent).
7. Keep the full trace of the run, from the pin to the end.

| Flag | API | Valid runs | Version recurred in the same second | Resend of the original PendingIntent | Token the receiver got | Transactions from the resend | App-side replay of the consumed T1 |
|---|---|---|---|---|---|---|---|
| `FLAG_CANCEL_CURRENT` | 31 | 3 of 3 | yes, 3 of 3 | `CANCELED` | none (not delivered) | 0 | `tokenNotCurrent`, 0 transactions |
| | 36 | 3 of 3 | yes, 3 of 3 | `CANCELED` | none | 0 | `tokenNotCurrent`, 0 |
| `FLAG_UPDATE_CURRENT` | 31 | 3 of 3 | yes, 3 of 3 | **`sent`, delivered** | **T3**, the current token at the resend (3 of 3) | **1**: *v* → *v*+1, a new logical command | `tokenNotCurrent`, 0 |
| | 36 | 3 of 3 | yes, 3 of 3 | **`sent`, delivered** | **T3** (3 of 3) | **1** | `tokenNotCurrent`, 0 |

**Two different things, told apart by the token actually received:**

- **A replay of a consumed token.** T1's extras sent again. Refused in
  12 of 12 runs (`tokenNotCurrent`), with **0** transactions.
- **A fresh token delivered through replaced extras.**
  - Under `FLAG_UPDATE_CURRENT` the held PendingIntent is the **same
    platform record** as the newest render's button. In `nrhost`, the
    copies handed over in successive update-mode runs share one binder
    (`BinderProxy@1b763a` on API 36, `@b036f68` on API 31). Every
    cancel-mode copy has a distinct binder. `dumpsys` shows one record
    for the instance throughout.
  - Each render replaces the record's extras, so the old reference
    dispatches T3, the current, unconsumed token, and that commits once.
  - This is exactly a tap on the current render. It is not a replay,
    and T3 is consumed by it like any other token.

**`FLAG_CANCEL_CURRENT` stays the recommendation** (H1, R-W1): a held
old reference can't become a live button.

**The 17:48:00 record (preserved, not reclassified).** Under
`FLAG_UPDATE_CURRENT`, the controlled runs reproduce that record's
observable shape: the held PendingIntent `sent`, delivered, and
committed *v* → *v*+1 (5 → 6 there; 5 → 6 here). In every such run the
token received was the current one. That makes the record **consistent
with** a fresh-token commit through replaced extras under
`FLAG_UPDATE_CURRENT`. Its own trace wasn't kept, so the token it
carried remains **unestablished**, and it stays **not counted** with
that uncertainty. What it questioned, whether a consumed token can
commit, is now answered by these 12 fully traced runs and by every
other consumed-token case of this re-probe: **no consumed token ever
committed.**

### 30.6 Token and transaction evidence across the re-probe

| Token class | Where | Runs (valid) | Delivered through a PendingIntent | Transactions |
|---|---|---|---|---|
| Valid, current, unconsumed, across force-stop | FS1 | 3 (API 31) + 4 (API 36) | API 31: 3 of 3; API 36: 0 (platform `CANCELED`) | **exactly 1 per run** (the PendingIntent on 31, app-side on 36); every second send `CANCELED` |
| Consumed, marker outstanding | FS2, FS2 `m8=off` | 12 | 3 (API 31, `m8=off`) | **0** |
| Consumed, after recovery | FS3 | 6 | 0 | **0** |
| Consumed, replayed after a same-second ABA | V1, both flags | 12 | — (the replay is app-side) | **0** |
| Consumed by a `staleDay` refusal (D2), sent again | DG `b-future`, `b-past` | 12 | — | **0** |
| Superseded | FS4; data clear | 6 + 6 | 0 | **0** |
| Cancelled (goal reached, M8) | FS5 | 6 | 0 | **0** |
| Removed instance | FS6, FS6 `m8delete=off`; data clear | 12 + 6 | 3 (API 31, `m8delete=off`) | **0** |
| Any pre-clear token, after `pm clear` and after a restore | data clear | 6 (78 checks; reported as 54, § 31.3) | 6 (the current copy, both APIs) | **0** |
| A held PendingIntent under `FLAG_UPDATE_CURRENT` | V1 | 6 | 6, carrying the **current** token | **1 per run**, as a new logical command |
| New token after the data clear | data clear | 6 | 6 | **1 per run** |
| D1 (`date ≠ generatedOn`), then the same token correctly dated | DG `a-next`, `a-prev` | 12 | — | 0, then **1** |

**No consumed token committed in any run.** Every commit in the
re-probe carried the token that was current at its marker. Each record
keeps:

- the token as created and as held;
- the snapshot's token before and after;
- the token the receiver logged;
- the marker state;
- the decision lines and the `C REPLY` outcome;
- Water and XP before and after.

**Invalid and failed runs, kept in the records:**

- **Date gating, first `a-next` batch (stopped).** 5 records: 3
  invalid, 2 valid but superseded by the rerun. The driver read the
  snapshot before the publish triggered by its own Today "−" had
  landed, so "the same token correctly dated" met a token rotated by
  that publish (`tokenNotCurrent`), not by consumption. In each of the
  3, the D1 refusal itself was correct (`notGenerationDate`, no
  marker). The driver now settles after the Today change and records
  the run as invalid if the start state isn't settled. Every later run
  passed that check.
- **Data clear, driver `pass` field.** It is `false` in all 6 records
  because of the double count explained in § 30.4. Recounted from the
  kept `C REPLY` lines.
- Apart from these, every planned run was valid: 48 force-stop, 6 data
  clear, 12 V1 and 36 date-gating.

### 30.7 Date gating (H5, H7, H8, H10, W45, W46, W49)

The new spec § 6.4.1 defines cases D1–D4 and D2′ and the boundary: a
widget command writes only for its own `date`, and that `date` is the
device's date as read by the in-transaction check, not at `COMMIT`.
Results, API 31 and 36, 3 valid runs each per case:

| Case | Result |
|---|---|
| D1: current token, `date` = `generatedOn` + 1 or − 1 | 12 of 12 `notGenerationDate` before any marker; the token still current; then the same token correctly dated committed once |
| D2: snapshot generated for D+1 or D−1 (no "+1" rendered: `PI created` absent), command `date` = `generatedOn` | 12 of 12: marker written (token consumed), `staleDay` from the service's check before `BEGIN` (`events=[]`), no row for that date, recovery publish for today; the same token again `tokenNotCurrent` |
| D3: held at a latch before `BEGIN`, NextRep's clock moved to D+1, released | 6 of 6 `staleDay` inside the transaction (`events=[BEGIN, in-txn checks]`); D's row unchanged; nothing for D+1 |
| D4: held at a latch after the in-transaction checks, the clock moved to D+1, released | 6 of 6 committed once **for D**; nothing for D+1. The row's `updated_at` is the D+1 second the clock read at the write. The time stamp follows the clock, the date doesn't |

**(re-probe) Corrections to earlier statements.**

- **§ 10 B said "3 of 3 refused (`notGenerationDate`) …, tested with
  midnight while the app was closed, a time zone change, clock
  advancement, clock rollback, a future entry without a stamp, and a
  launcher holding a prior token."** The records (`S14
  B-futureDated`) show something narrower.
  - The 3 `notGenerationDate` refusals were **harness-direct** commands
    dated D+1, carrying the current token: case D1.
  - In the other scenarios (A1–A4) the corrected render offered no
    "+1", so nothing was tapped.
  - The claim is corrected in § 10 B.
- **§ 10 "Rollback liveness" said a tap on a later-dated render after a
  rollback "is refused (`staleDay` / `notGenerationDate`)".**
  - The A3 records' "stale copy" sends returned no result
    (`staleCopySend: null`).
  - Their outcome lines are the earlier K4 commit, not a stale-copy
    refusal.
  - That case is now shown by D2 (`b-future`): `staleDay` after the
    marker, nothing written.
- **Spec W45, W46, W49 and RR2, RR3, RR5, RR6** are corrected to match
  (spec revision 5).
- **Unchanged:** the any-marker rule (M7) and the transactional
  revalidation (H7, H8).

### 30.8 Updated P21, P22 and Q4

- **P21: PASS.**
  - V1 re-run under control: 12 of 12 valid, 3 per flag per API, each
    fully traced.
  - The version recurred in every run.
  - The consumed token was refused in every run.
  - Under `FLAG_UPDATE_CURRENT` the held PendingIntent carried the
    current token and committed once (a new logical command). Under
    `FLAG_CANCEL_CURRENT` it was `CANCELED`.
  - V2 and V3 stand as recorded (3 of 3 each).
  - The 17:48:00 record is kept, uncounted, with its token unestablished
    (§ 30.5).
- **P22: PASS.**
  - Superseded views: unchanged (3 runs).
  - Removed widgets: unchanged (§ 9).
  - Force-stop by token: 48 of 48 valid on API 31 and 36.
  - `pm clear`: 6 of 6 valid.
  - Nothing stale wrote anything. The current token wrote at most once.
  - Platform behaviour is recorded per API (§ 30.3, § 30.4).
  - Not re-probed: API 24, 26 and 34.
- **Q4: PASS at stage E.**
  - Every condition its criterion names is now shown directly,
    including a real data clear.
  - P22's force-stop part is run.
  - The two evidence questions of § 29.4 are answered: force-stop by
    actual runs; the uncounted P21 record by controlled, traced runs of
    both flags. That record itself stays unestablished.

### 30.9 Verdicts after the re-probe

**1. Arc Progress widget: GO for 13E2.** Unchanged and independent.
Nothing in the re-probe touches it.

**2. Interactive Quick Hydration widget: GO for 13E3, for the design
corrected in spec revision 5.** Each condition set by the re-review:

| Condition | Met? | Evidence |
|---|---|---|
| Every mandatory early criterion satisfied | yes | Q1–Q15 PASS at stage E (§ 21, with Q4 and Q9 now as § 30.8 and § 30.7) |
| The actual force-stop and data-clear cases qualified | yes | § 30.3, § 30.4: real `am force-stop` and `pm clear`, every required token class, API 31 and 36, external holder |
| Consumed tokens never commit | yes | § 30.6: 0 transactions in every consumed-token run, delivered or not |
| ABA results reproducible and fully traced | yes | § 30.5: 12 of 12, full traces kept |
| No unresolved finding | yes, with one judgement for the reviewer below | the re-probe's findings are resolved in the spec (below) |

**The re-probe's findings, and how each is resolved:**

- **API 36 force-stop cancels every NextRep PendingIntent.**
  - A platform behaviour. It affects liveness, not integrity: a "+1"
    shown before the stop does nothing until NextRep renders again.
  - Specified in § 6.8, R-W11 and W58; part of E15.
- **`pm clear` doesn't cancel the current PendingIntent** (API 31 and
  36).
  - It is delivered and refused (`noSnapshot`).
  - Specified in § 6.8 and W58.
- **The date-gating statements over-attributed refusals to
  `notGenerationDate`.**
  - Corrected with direct evidence (spec § 6.4.1; § 30.7).
  - The guarantee is now stated as of the in-transaction check, with
    D4 measured.
- **The A3 "stale copy" outcome was misattributed** (§ 30.7).
  - Corrected. The case is now shown by D2.
- **Driver defects** (the data-clear counter; the date-gating race).
  - Tooling only. Disclosed and recounted from kept records.

**The judgement for the reviewer.** The 17:48:00 V1 record remains
**unestablished**. It is not reclassified and not counted. I don't
treat it as an unresolved finding, for three reasons:

- The defect it might have indicated, a consumed token committing,
  didn't occur in any of the re-probe's traced consumed-token runs.
- The controlled `FLAG_UPDATE_CURRENT` runs reproduce its observable
  shape with a fresh, current token.
- `FLAG_CANCEL_CURRENT` stays the flag.

If the reviewer judges otherwise, the verdict is NO-GO under the gate's
own rule, and the fallback (spec § 6.10, "Open Water") or deferral
applies. The Arc verdict is unaffected either way.

**Unchanged:**

- The GO authorizes **building** the path in 13E3. It qualifies nothing
  and authorizes no shipping.
- The shipping rule (spec § 9.4), the stage I and R regressions (§ 11.1,
  W58 now as revised) and the physical stage R checks still apply.
- E2, E14 and E15 remain the owner's decisions. E15 now includes the
  API 36 behaviour.

### 30.10 Limitations of the re-probe

- **APIs.** 31 and 36 only. API 24, 26 and 34 weren't re-probed. P7
  had shown delivery after a force-stop on 24, 26 and 31. Where between
  31 and 36 the platform starts cancelling at force-stop is not
  established.
- **The holder is a test host, not a launcher.** It holds the same
  platform PendingIntent objects that a launcher would. Launcher-
  specific handling (P20) isn't re-tested.
- **The app-side checks use a root-uid broadcast** with exact extras.
  It exercises the receiver and the coordinator, not PendingIntent
  delivery, and is reported separately throughout.
- **D3 and D4 move NextRep's `Clock`, not the device clock.** D3 had
  earlier been shown with the device clock (S14 A5). D4 is shown only
  with the probe clock.
- **The build.** The probe is a reconstruction (§ 30.2) on debug builds
  only, not the minified release build. Every stage I and R test still
  applies.
- **Earlier limitations stand** (§ 25, § 29.7):
  - P14's cadence;
  - P16 scripted;
  - the hub NOT RUN;
  - device-to-device transfer;
  - every OxygenOS and physical-device check NOT RUN (stage R, 13H,
    with the owner's authorization);
  - E14 and E15 for the owner.

### 30.11 Re-probe cleanup and tree comparison

Done on 6 December 2026, after the last run.

- **Devices.**
  - NextRep and `nrhost` were uninstalled from both emulators.
  - Both emulators were stopped, and `NR13E1R_API36` and
    `NR13E1R_API31` were deleted.
  - Only the personal AVD remains; it was never addressed.
- **Worktree.**
  - The five tracked files were restored from `7ae4b6c`.
  - `lib/probe/`, `android/app/src/debug/kotlin/`,
    `android/app/src/debug/res/` and `build/` were removed.
  - `git status` then showed only Markdown changes.
- **Kept outside the repository**, in
  `~/labs/NextRep-13E1-evidence/reprobe/`:
  - the drivers;
  - the JSONL records;
  - `nrhost`'s source and APK
    (SHA-256 `8cc050a5…6ae3`);
  - the two probe APKs (`2b25f527…87f5`: D1–D5;
    `a3e1cbab…89b1`: D1–D6);
  - the reconstructed probe as a diff and an archive;
  - the reconstruction scripts;
  - the synthetic backups.
  No personal data is in them.
- **Tree comparison with `7ae4b6c`.** Exactly five paths differ, all
  Markdown:
  - `PROJECT_STATE.md`;
  - `docs/ANDROID_WIDGET_SPEC.md`;
  - `docs/PHASE_13B.md`;
  - `docs/PHASE_13E1.md` (new);
  - `docs/V1_4_ROADMAP.md`.
  No other path differs, which `git diff --stat 7ae4b6c -- .
  ':(exclude)*.md'` confirms (empty). No dependency, permission,
  schema, backup-format or version change was made.

## 31. Gate 13E1 outcome (merge record)

Recorded in Phase 13C (branch `phase/13c-v1.4-core-ui-ux`), from the
owner's Phase 13C authorization and from GitHub. No probe was restored
or re-run for this record, and no widget production code exists.

### 31.1 Merge and review

| Item | Record |
|---|---|
| PR | #36, "Phase 13E1: Android Widget Feasibility and Security Qualification", **merged** 6 December 2026 07:26:19 UTC |
| Reviewed final head | `98838c96404467ea378bac6454d5af688ee67adc` |
| Merge commit (`main`) | `cec64f467d062aab849e883f1b14b872bc436ab5` (squash) |
| PR-head CI | [47614275461](https://github.com/arunachaleswaranms/NextRep/actions/runs/47614275461): "Format, analyze and test" and "Android builds and permission audit" both success |
| Post-merge CI | [47622871638](https://github.com/arunachaleswaranms/NextRep/actions/runs/47622871638) (push, `cec64f4`): both jobs success |
| Independent technical review | complete (the review, its F1–F3 corrections in § 29, the re-review and the targeted Q4 re-probe in § 30) |
| Authorization that followed | Phase 13C (core screen UI/UX) only; it is now proposed for Gate 13C (PR open, not merged) |

### 31.2 Outcome

- **Arc Progress widget: GO for 13E2** (E1).
- **Quick Hydration widget: GO for 13E3** (E2), for the design as
  corrected in **[ANDROID_WIDGET_SPEC.md](ANDROID_WIDGET_SPEC.md)
  revision 5**.
- **Architecture A2:** one cached Flutter engine per process, used by
  every widget job (E3).
- **Replay protection S3:** a render token, at most one commit per token
  (E4).
- **PendingIntents:** `FLAG_CANCEL_CURRENT`, immutable and explicit,
  request code = widget id; cancelled on hide and in `onDeleted` (E6).
- **Components:** every widget provider and the action receiver
  `exported="false"`, the receiver with no intent filter (E7).

These GO verdicts authorize **building** in 13E2 and 13E3. They qualify
nothing and authorize no shipping. Neither 13E2 nor 13E3 is authorized
yet: the owner authorized Phase 13C only.

**Preserved unchanged:**

- the physical OnePlus OxygenOS privacy qualification (lock screen and
  hub) is **required before interactive logging ships** (E10; stage R,
  planned for 13H, needs the owner's authorization);
- every production regression requirement RR1–RR17 (spec § 11.1) and
  the applicable acceptance criteria (A1–A17 for 13E2, W1–W59 for 13E3);
- **E14**, the reminder interruption risk (R-W6), to be reassessed at
  Gate 13I on the release-stage W59 result;
- **E15**, the force-stop platform differences (R-W11): API 36 cancels
  NextRep's PendingIntents at force-stop, API 31 doesn't; force-stop is
  never a barrier or a safety mechanism; W58 mandatory;
- the **17:48:00 P21 V1 record stays inconclusive and uncounted**
  (§ 29.4, § 30.9): its token is not established and it is not
  reclassified;
- the re-probe limitations of § 30.10 and the earlier limitations of
  § 25 and § 29.7.

### 31.3 The "54 old-token checks" (reconciled from the kept records)

The re-review flagged a discrepancy in § 30.4's total. It was reconciled
from the kept JSONL records alone (read only; the probe was not
restored or re-run):

- **Records:** `~/labs/NextRep-13E1-evidence/reprobe/reprobe-5560.jsonl`
  (SHA-256 `c27b65a6…7c4e`) and `reprobe-5564.jsonl` (`a80b8084…fc16`),
  case `DC`, 3 valid runs each.
- **Per run:** `sendsAfterClear` 4 checks, `appSideBeforeInit` 1,
  `appSideAfterRestore` 4, `sendsAfterRestore` 4: **13**.
- **Total:** 6 × 13 = **78 old-token checks, 0 transactions** (summed
  from each check's own `transactions` field). 6 of the 78 were
  PendingIntent deliveries, all of the valid current copy after the
  clear, each refused (`noSnapshot`).
- **Cause:** an arithmetic error in the report (54 = 6 × 9). The method
  and the per-run list in § 30.4 were right; only the total was wrong.
  § 30.4 and § 30.6 now say 78.
- The run-level `newTokenTransactions` = 2 in every record is the known
  driver double count (§ 30.4); the new token committed exactly once
  per run. The verdicts don't change.

### 31.4 E1–E15 after the merge

"Outcome" records what the merge and the owner's authorization settled.
"Outstanding" is what still needs the owner, and when. Nothing here
authorizes 13E2, 13E3, physical work, signing or publication.

| # | Decision | Outcome at the merge | Outstanding owner-dependent obligation |
|---|---|---|---|
| E1 | Arc Progress feasibility | **GO** for 13E2 | authorize 13E2 at its turn; OxygenOS RO1 / RO5 at stage R (E10) |
| E2 | Quick Hydration feasibility | **GO** for 13E3, spec revision 5 | authorize 13E3 at its turn; shipping still needs Q1–Q15 at stages I and R, the OxygenOS check (E10), E14 and E15 |
| E3 | Engine architecture | **A2** | — |
| E4 | Replay mechanism | **S3** render token, at most one commit per token; the accepted tap semantics (RG) | — |
| E5 | Uncertain-outcome recovery | outcomes O1–O6 and C1–C7 as specified (spec § 6.6) | proven again at stages I and R (W28–W34, W55–W57) |
| E6 | PendingIntent strategy | **`FLAG_CANCEL_CURRENT`**, cancel on hide and in `onDeleted` | — |
| E7 | Export | **`exported="false"`** for every widget component | the CI exported-component allowlist and exact count land with 13E2 |
| E8 | Snapshot and marker contract | spec revision 5 (any marker blocks; H2; H9 persisted; worker-thread guard; narrow layout) | RR1–RR17 at stages I and R |
| E9 | Date-boundary conditions A–C | spec revision 5 and § 6.4.1 | A16, A17, W44–W50 at stages I and R |
| E10 | Physical evidence | stage R only, planned for 13H | **authorize** the OnePlus OxygenOS lock-screen and hub check (required before interactive logging ships), OxygenOS RO1 / RO5, phone Q5 / Q8 / Q15, the OEM battery manager and TalkBack; the signed in-place upgrade in 13I |
| E11 | Fallback or deferral | not needed while E2 is GO | applies ("Open Water" widget, or v1.5) if the OxygenOS check isn't authorized before 13I or E2's conditions fail later |
| E12 | Weekly Focus | stays **CONDITIONAL** | decided at Gate 13E3 (scope) |
| E13 | Begin Phase 13C | **authorized**; Phase 13C was carried out and is proposed (PR open, not merged; [PHASE_13C.md](PHASE_13C.md)) | Gate 13C: copy sign-off (C13) and C-G1–C-G11, all pending the owner |
| E14 | Reminder interruption risk (R-W6) | carried as written: W31 and W59 mandatory | **reassess at Gate 13I** on the release-stage W59 result; whether a scheduler change closes the window is the owner's call (13E3 or 13H) |
| E15 | Force-stop semantics (R-W11) | carried as written: not a barrier or safety mechanism; API 36 cancels at force-stop | W58 mandatory at 13E3; **re-confirm at Gate 13I** |
