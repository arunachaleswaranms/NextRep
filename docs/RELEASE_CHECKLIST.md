# Release checklist

> **Distribution model (Phase 9):** NextRep ships as a signed APK on GitHub
> Releases ([DIRECT_DISTRIBUTION.md](DIRECT_DISTRIBUTION.md)). For a
> release, run a fresh **Direct distribution** record below (copy the
> latest one; never tick an item from an earlier release) plus the Code
> section. The iOS, TalkBack, VoiceOver and Store items below are Phase 7–8
> history. Store publication is not planned, so they don't block a release.
>
> **From v1.2.0 (Phase 11D):** the release permission set includes
> `INTERNET`, for the manual update check only; the release script and CI
> require exactly that set. Publish the GitHub Release as a full release
> with both assets attached, or the in-app check reports it as not ready
> ([DIRECT_DISTRIBUTION.md](DIRECT_DISTRIBUTION.md#checking-for-updates-from-the-app)).

## Direct distribution: v1.4.0 (Phase 13I)

A fresh record for v1.4.0, started in checkpoint 13I-C on 2026-12-31.
Nothing is carried over from v1.3.0. Tick an item only with evidence for
**this** release's source, in
[PHASE_13I_CANDIDATE.md](PHASE_13I_CANDIDATE.md) or
[PHASE_13I_RELEASE_MATRIX.md](PHASE_13I_RELEASE_MATRIX.md).

Source and identity

- [x] `pubspec.yaml` `1.4.0+5`; `appVersion` `1.4.0`; planned tag `v1.4.0` (not created)
- [x] `applicationId` `com.nextrep.nextrep`, minSdk 24, targetSdk 36; no suffix in the source
- [x] Schema **v8**, backup write **5** / read 1 to 5; 32 achievements; dependencies and Flutter 3.47.5 unchanged
- [x] The signing checkout's `key.properties` is git-ignored, mode 600, never read or printed; the key wasn't rotated

Automated, on the candidate's source

- [x] Format, analyze, full `flutter test`, JVM tests, every focused CI suite
- [x] iOS simulator and unsigned release builds, live simulator smokes
- [x] Both CI jobs on the candidate's commit

Signed candidate

- [x] Published v1.3.0 authenticated: checksum, signer, 1.3.0 (4)
- [x] One signer `65:B7:0C:D0:…:F0:BA`, `com.nextrep.nextrep` 1.4.0 (5), not debuggable
- [x] 21 components, 4 exported, 7 permissions; no interactive path, no diagnostic hook
- [x] Three clean builds byte-identical
- [x] Fresh installs on disposable emulators, Android 7.0, 7.1, 8.0, 12, 14 and 16
- [ ] **Check for updates** gets an answer on every supported version: **fails on Android 7.0**, accepted by the owner as a documented limitation, and the release notes say so ([why](PHASE_13I_RISKS.md#check-for-updates-fails-on-android-70-found-1-january-2027))

Upgrade (checkpoint 13I-D)

On emulators with made-up data ([what was run](PHASE_13I_QUALIFICATION.md#16-checkpoint-13i-d-the-signed-upgrade-1-january-2027)):

- [x] Published v1.3.0 with its own synthetic data → `adb install -r` of the candidate: real v7 → v8, every row kept, on Android 7.0, 7.1, 8.0, 12, 14 and 16
- [x] Reminders, sound, Hydration Coach and Focus Guard settings kept
- [x] Formats 1 to 5 restore; v1.3.0 refuses a format 5 file and changes nothing

Phone, Gate 13I and Gate P

- [x] Limits accepted by the owner are in the release notes: time zones, interrupted updates, force-stop, Android 7.0's update check, Focus Guard's late reminder
- [x] P-01, Arc Progress on OxygenOS, and P-03, the locked phone: PASS, with the QA build, 2 January 2027 ([results](PHASE_13I_QUALIFICATION.md#18-session-a-on-the-phone-2-january-2027))
- [ ] P-02, NextRep Water on OxygenOS: run, **FAIL** on the button's size in two sizes; the owner decides ([finding](PHASE_13I_RISKS.md#open-water-is-drawn-smaller-than-48-dp-on-oxygenos-found-2-january-2027))
- [ ] Phone checks P-04 to P-16, one by one: planned, **none run or authorized** ([runbook](PHASE_13I_PHYSICAL_RUNBOOK.md))
- [ ] The signed upgrade on a phone: which phone and whose data (REL-P16-CONFLICT)
- [ ] Gate 13I: independent review, owner merge, post-merge CI; the merged source gives the same file ([steps](PHASE_13I_PLANS.md#5-gate-13i-what-it-needs))
- [ ] The path inside the APK reviewed by the owner ([§ 6.4](PHASE_13I_PLANS.md#64-for-the-owner-to-review-a-path-inside-the-apk))
- [ ] Gate P: tag, release with both assets, public download checked ([steps](PHASE_13I_PLANS.md#6-gate-p-publication))

## Direct distribution: v1.3.0 (Phase 12I)

A fresh record for v1.3.0, started in Phase 12I on 2026-11-25. Nothing is
carried over from v1.2.0 or from an earlier v1.3 phase. Tick an item only
with evidence in [PHASE_12I.md](PHASE_12I.md) for **this** release's
source.

Source and identity

- [x] `pubspec.yaml` `1.3.0+4`; `appVersion` `1.3.0`; planned tag `v1.3.0` (not created)
- [x] `applicationId` `com.nextrep.nextrep`, minSdk 24, targetSdk 36; no temporary suffix in the source
- [x] Schema **v7**, backup write **4** / read 1, 2, 3, 4; 32 achievements; no new permission or dependency; `AndroidManifest.xml` and `pubspec.lock` unchanged from `main`
- [x] `android/key.properties` in the signing checkout points at the permanent key (git-ignored, mode 600, values never read or printed); the key was not rotated

Automated (candidate source `9ce26ee`)

- [x] `dart format --output=none --set-exit-if-changed .` (421 files, 0 changed), `flutter analyze` (no issues)
- [x] `flutter test` 2,460 / 2,460 and `./gradlew :app:testDebugUnitTest` 87 / 87
- [x] Focused suites: migrations v1 → v7, backups 1–4, Weekly Review, Calendar, 12D, 12E2, 12F, 12G (incl. G-R1), 12H, Focus Guard, update check and network boundary, release qualification incl. `phase12i_release_test`
- [x] Completion sounds reproduce from source (6 files, 125,064 bytes)
- [x] `flutter build apk --debug`, `flutter build apk --release` in a worktree without the key (debug-signed, never distributed)
- [x] `flutter build ios --simulator`, `flutter build ios --release --no-codesign` (1.3.0 / 4), iOS About and v1.2 smokes on the simulator
- [ ] Historical iOS integration smokes of phases 3–6: stale, fail identically on the baseline `138fc6f` (deferred; not a blocker; **owner-accepted as pre-existing** at Gate I, no iOS release planned)

Signed candidate

- [x] Owner permission to detach the signing checkout; `flutter clean`, then `tool/release/prepare_android_release.sh` on `9ce26ee`; checkout restored to its branch afterwards
- [x] One signer `65:B7:0C:D0:…:F0:BA` (not `CN=Android Debug`), v2 scheme, `com.nextrep.nextrep` 1.3.0 (4), staged APK and `.sha256`
- [x] Independent audit against the published v1.2.0 APK: permissions identical (7), components identical (19), Focus Guard provider not exported, R8 constructors kept, six sounds stored uncompressed, not debuggable
- [x] Byte-identical across two clean builds of `9ce26ee`: 68,142,073 bytes, `a706759703f8894c2ef33772bb7d48a04e23fb0685b0e0639ffce8997754ec7f`
- [x] Size and SHA-256 in [releases/v1.3.0.md](releases/v1.3.0.md)
- [x] Rebuilt on merged `main` `bba684b` (its tree is identical to the PR's final head `e3d1988`; docs only after `9ce26ee`): `flutter clean` + release script, 2,460 / 2,460, byte-identical to builds 1 and 2 ([PHASE_12I.md § X2](PHASE_12I.md#x2-signed-rebuild-of-merged-main))

Emulator (disposable AVDs, synthetic data)

- [x] Published v1.2.0 (checksum, signer, 1.2.0 (3)) with data made by v1.2.0's own services and UI → genuine format-3 export → `adb install -r` of the signed candidate: Success, same signer, `firstInstallTime` unchanged
- [x] Real v6 → v7: every v6 row of 11 tables identical (1,187), only `closed_on` added (null), new tables empty, integrity and foreign keys clean
- [x] Sounds default on / Ice Crystal; reminders, Hydration Coach and Focus Guard kept (not a restore)
- [x] Focus Guard: a natural JobScheduler run after the upgrade, `:focus_guard` reads schema 7, one nudge; reboot and force-stop recovery
- [x] Format-3 restore after the upgrade: Arc data identical, reminders / Hydration / Focus Guard off, no XP, achievement or sound; device sound setting kept; new exports format 4
- [x] v1.2.0 refuses a genuine format-4 file and changes nothing (database byte-identical)
- [x] Minified smoke of the signed candidate: fresh install, setup ordering, saved setup, Confirm & Start, Today, Minimum and Perfect Day, Weekly Review, Calendar, Journey, Journal, Insights, Pause / Cancel / paused / Resume, Restart, ended history, typed DELETE, Sound & Feedback, reminders, Hydration, Focus Guard, Data & Backup, background, process death
- [x] D-1 (6.68 : 1 dark text on Replace Data and Cancel Setup), D-2 (restart on the resume day keeps the pause), C-1 ("Cancel Setup"), C-2 ("8 habits (7 on)")
- [x] Sounds: one playback per completion, Perfect Day once, preview, none when off, on silent, on Do Not Disturb or on restore; no audio focus
- [x] Per-UID network: zero bytes until **Check for updates** is tapped; one request; "newer than the latest published v1.2.0"

Physical Android (OnePlus): **Gate I executed 29–30 Nov 2026** (owner-authorized; [PHASE_12I.md § V](PHASE_12I.md#v-physical-oneplus-qualification-gate-i-execution)); **Gate I APPROVED WITH DOCUMENTED DEFERRALS by the owner on 30 Nov 2026** ([§ W](PHASE_12I.md#w-gate-i--owner-final-decision-30-november-2026)). Merge and publication not authorized by it

- [x] Device identity, installed official v1.2.0 (3) byte-identical to the published asset, its signer, first-install time
- [x] Pre-upgrade backup exported in v1.2.0 (format 3), verified, kept on the phone and off-device
- [x] `adb install -r` of the signed candidate (no `-d`, no uninstall, no data clear): Success, same signer, `firstInstallTime` unchanged
- [x] Real v6 → v7 migration: the same user data as the pre-upgrade backup (136 / 136 values)
- [x] Physical smoke of the v1.3 features, read-only on the owner's real Arc (ordering, saved setup, Pause, Restart and Delete: emulator only)
- [x] Sounds on ringer, silent, vibrate, Do Not Disturb, with music and with Bluetooth, heard by the owner (U-4)
- [ ] Wired headphones: **NOT RUN** (none available); owner-accepted as not run
- [ ] Perfect Day completion sound on the phone: **NOT RUN** (needs a real Perfect Day); owner-accepted as not run, automated and emulator coverage retained
- [ ] One-second never-late cutoff on the phone: **NOT REPRODUCIBLE** (58–129 ms); owner-accepted, automated coverage retained
- [ ] TalkBack swipe order, double-tap, speech continuity during a sound (U-1, U-2): **NOT RUN; WAIVED by the owner for v1.3.0 only** (not a pass)
- [x] Phone timings (U-8): cold launch 421 / 476 ms; sound start 58–129 ms
- [x] Large text, landscape, reduced motion; Focus Guard live (permission, measurement, one nudge, paused state, restore); update check; one reboot; settings restored; final format-4 preservation check
- [x] OxygenOS delayed Focus Guard's background check while NextRep was closed (it ran when the app opened): **owner-accepted limitation**, stated in the release notes; a timely nudge with the app closed was not demonstrated

Documents and review

- [x] Release notes [releases/v1.3.0.md](releases/v1.3.0.md) (status at merge: release candidate, not published; aligned with the published Release body after publication)
- [x] README, CHANGELOG, PRIVACY, DIRECT_DISTRIBUTION, PROJECT_STATE updated; [PHASE_12I.md](PHASE_12I.md)
- [x] Secret audit: no keystore, `key.properties`, password, token, APK, `.sha256`, personal backup, database or device dump tracked ([PHASE_12I.md § S](PHASE_12I.md#s-secret-artifact-and-data-audit))
- [x] Previously verified exact-head CI: run [46437486342](https://github.com/arunachaleswaranms/NextRep/actions/runs/46437486342) on `9282497`, both jobs successful (before the Gate I sign-off commit)
- [x] Both CI jobs ("Format, analyze and test", "Android builds and permission audit") successful on the **final PR head** `e3d1988`: run [46443814346](https://github.com/arunachaleswaranms/NextRep/actions/runs/46443814346)
- [x] Owner: Gate I decision: **approved with documented deferrals** (30 Nov 2026)
- [x] Owner: merge. PR #32 merged 30 Nov 2026 15:24 UTC → `bba684b` (squash; tree identical to `e3d1988`)
- [ ] Independent review recorded on PR #32: **none recorded on GitHub** (no review or review comment); the merge was the owner's decision
- [x] Post-merge CI on `bba684b`: run [46449901323](https://github.com/arunachaleswaranms/NextRep/actions/runs/46449901323), both jobs successful

Publication: separate owner authorization (Gate P), **authorized and done 30 Nov 2026**. Evidence: [PHASE_12I.md § X](PHASE_12I.md#x-publication-outcome-gate-p). Release: [NextRep v1.3.0](https://github.com/arunachaleswaranms/NextRep/releases/tag/v1.3.0), release id `463640175`, published **2026-11-30 16:47:50 UTC**, APK SHA-256 `a706759703f8894c2ef33772bb7d48a04e23fb0685b0e0639ffce8997754ec7f`

Release requirements (done, with evidence)

- [x] On merged `main` (`bba684b`): `flutter clean` + release script; 68,142,073 bytes, SHA-256 byte-identical to `a7067597…54ec7f`; signing checkout restored to its branch afterwards
- [x] Permanent signing certificate: one signer `65b70cd0…f0ba` (v2), on the rebuild, the draft assets and the public download
- [x] Exactly the 7 permissions and 19 components of v1.2.0; Focus Guard provider not exported; R8 constructors kept; six sounds stored (rebuild and public download)
- [x] Annotated tag `v1.3.0` ("NextRep v1.3.0", object `e2a2442`) on `bba684b`, pushed without force
- [x] Draft release created from the tag with the corrected body; exactly `NextRep-v1.3.0-android.apk` and `NextRep-v1.3.0-android.apk.sha256` uploaded; both downloaded and compared byte for byte
- [x] Published as a full release (not draft, not prerelease), marked latest
- [x] `releases/latest` API (unauthenticated): `tag_name` v1.3.0, exactly the two assets
- [x] Public download (unauthenticated): APK byte-identical to the qualified candidate, SHA-256 `a7067597…54ec7f`, the public `.sha256` validates it, signer `65b70cd0…f0ba`
- [x] Published body states the accepted limitations: TalkBack U-1 / U-2 waived (not a pass), habit sounds heard vs. the untested Perfect Day sound, wired headphones not tested, one-second cutoff not reproducible, OxygenOS Focus Guard delay, update and backup compatibility ([§ X3](PHASE_12I.md#x3-release-body))
- [x] Release-body links to `blob/v1.3.0/` resolve (200)
- [x] No application-code change after the candidate source `9ce26ee` (Markdown only), so the published APK is the physically qualified one
- [x] Tag and `main` unchanged after publication (`v1.3.0` → `bba684b`; `main` `bba684b`)

Open after publication (not release requirements)

- [ ] In-page link `#updating-from-v120` on the Release page: **FAIL (cosmetic)**. GitHub gives Release headings no ids, so it doesn't scroll. Fixing it needs a Release-body edit, which is not authorized ([§ X6](PHASE_12I.md#x6-release-page-anchor-updating-from-v120))
- [ ] On an upgraded phone: About → Check for updates → "Latest published: v1.3.0": **NOT RUN, optional post-publication phone update check** (not authorized)

Accepted testing exceptions (not passes; unchanged by publication, see Physical Android above): TalkBack U-1 / U-2 **NOT RUN, waived for v1.3.0**; Perfect Day sound on the phone **NOT RUN**; wired headphones **NOT RUN**; one-second cutoff **NOT REPRODUCIBLE** on the phone (automated coverage kept); OxygenOS Focus Guard background delay **accepted limitation**; four historical iOS smokes **pre-existing**, no iOS release planned.

## Direct distribution: v1.2.0 (Phase 11F)

A fresh record for v1.2.0, started in Phase 11F on 2026-10-16. Nothing is
carried over from v1.1.0. Tick an item only with evidence in
[PHASE_11F.md](PHASE_11F.md) for **this** release's source.

Source and identity

- [x] `pubspec.yaml` `1.2.0+3`; `appVersion` `1.2.0`; planned tag `v1.2.0` (not created during qualification; created at publication, below)
- [x] `applicationId` `com.nextrep.nextrep`, minSdk 24; no temporary suffix in the source
- [x] Schema **v6**, backup write **3** / read 1, 2, 3; 32 achievements; no new feature, permission or dependency
- [x] `android/key.properties` points at the permanent key (git-ignored, never printed); the key was not rotated

Automated

- [x] `dart format --output=none --set-exit-if-changed .` (305 files, 0 changed), `flutter analyze` (no issues)
- [x] `flutter test` 1265 / 1265 and `./gradlew :app:testDebugUnitTest` 67 / 67
- [x] Focused suites: migrations v1 → v6, backups 1 / 2 / 3, Focus Guard, update check, release qualification, Phase 11E, Phase 11F release tests
- [x] `flutter build apk --debug`, `flutter build apk --release` in a worktree without the key (debug-signed, never distributed)
- [x] `flutter build ios --simulator`, `flutter build ios --release --no-codesign`, iOS simulator smokes

Signed candidate

- [x] `flutter clean`, then `tool/release/prepare_android_release.sh` on the candidate commit: one signer `65:B7:0C:D0:…:F0:BA` (not `CN=Android Debug`), `com.nextrep.nextrep` 1.2.0 (3), exactly the 7 approved permissions, components, R8 constructors, staged APK and `.sha256`
- [x] Independent `apksigner` / `aapt2` / `apkanalyzer` audit of the staged APK
- [x] Byte-identical across two clean builds of `bc4009f` (`e3847628…de3e2`), and again on the PR head `c59a051` (docs only after it)
- [x] Size and SHA-256 written into [releases/v1.2.0.md](releases/v1.2.0.md)

Emulator (disposable AVD)

- [x] Published v1.1.0 (signed) with real data → `adb install -r` of the signed candidate: Success, `firstInstallTime` unchanged, schema v5 → v6, every v5 row unchanged, opt-ins off, reminders kept
- [x] Minified smoke of the signed candidate: About 1.2.0 (3), Today, habits, XP, Journal, Hydration Coach, Focus Guard (Usage Access, a real background check), notification taps, backup export and restore, relaunch
- [x] Per-UID network: zero bytes until **Check for updates** is tapped; one request; "newer than the latest published v1.1.0"

Physical Android (OnePlus CPH2707, Android 16): run 17–18 October 2026 with the owner's explicit authorization

- [x] Device identity, installed official v1.1.0 (2) byte-identical to the published asset, its signer `65b70cd0…f0ba`, first-install time 2026-10-08 22:02:50
- [x] Pre-upgrade backup exported in v1.1.0 (format 2), checksum and validator OK, kept on the phone and off-device (read-only)
- [x] `adb install -r` of the signed candidate (no `-d`, no uninstall, no data clear): Success, same signer, `firstInstallTime` unchanged
- [x] Real v5 → v6 migration: same user data as the pre-upgrade backup; Hydration Coach and Focus Guard off; reminders as before
- [x] Physical smoke: Today, Journey, Journal, Insights, History, Achievements, Reminders, Data & Backup, About, background / resume, force-stop / relaunch, reboot (OxygenOS delivered `BOOT_COMPLETED` ~10 min late; recovery followed it)
- [x] Physical Hydration Coach, Focus Guard and notification checks (real deliveries of all four kinds, tap routing, natural Focus Guard runs, permission revoke / regrant); settings restored afterwards
- [x] Physical manual update check: zero bytes until the tap, one request (9,437 / 1,490 bytes), "newer than the latest published v1.1.0"
- [x] Post-upgrade backup: format 3, checksum OK, equivalent data; original backup kept

Documents and review

- [x] Release notes [releases/v1.2.0.md](releases/v1.2.0.md) with the verified size, SHA-256 and physical result
- [x] README, CHANGELOG, PRIVACY, DIRECT_DISTRIBUTION, PROJECT_STATE updated; [PHASE_11F.md](PHASE_11F.md)
- [x] Secret audit: no keystore, `key.properties`, password, token, APK, `.sha256`, personal backup or device dump tracked
- [x] CI green on the final PR head (run 39093437696 on `308a0d6`, both jobs)
- [x] Owner: independent review, then merge (PR #20 → `8ab0c43`; main CI run 39096524587 green, both jobs)

Publication: separate owner authorization (Gate D), done 2026-10-18. Evidence: [PHASE_11F.md](PHASE_11F.md#aj-publication-outcome-gate-d)

- [x] On merged `main` (`8ab0c43`): `flutter clean` + release script (1265 / 1265); SHA-256 `e3847628…de3e2`, byte-identical to the qualified candidate
- [x] Tag `v1.2.0` (annotated) on `8ab0c43`; draft with exactly `NextRep-v1.2.0-android.apk` and `NextRep-v1.2.0-android.apk.sha256`, downloaded and compared, then published as a full (not draft, not pre-) GitHub Release "NextRep v1.2.0"
- [x] `releases/latest` API (unauthenticated): `tag_name` v1.2.0, `draft` false, `prerelease` false, both assets uploaded; publicly downloaded APK byte-identical, SHA-256 and signer match
- [ ] On the upgraded phone: About → Check for updates → "You're using the latest published version. Latest published: v1.2.0" (authorized; **NOT RUN**, the phone wasn't reachable over wireless adb)

## Direct distribution: v1.1.0 (Phase 10D)

Done for v1.1.0 in Phase 10D on 2026-10-12, on the PR head. Evidence:
[PHASE_10D.md](PHASE_10D.md).

- [x] `pubspec.yaml` version is the release (`1.1.0+2`; `app_info.dart` matches); the planned tag is `v1.1.0` (not created)
- [x] `applicationId` is still `com.nextrep.nextrep`
- [x] Schema and backup format unchanged (v5, export format 2, import 1 and 2)
- [x] `android/key.properties` points at the permanent release key and is git-ignored; the key was not rotated
- [x] Gates: format clean, analyze clean, `flutter test` 769 / 769, coverage 93.8%, migrations 39, backup 76, release qualification 39, Phase 10A 78 / 10B 63 / 10C 102
- [x] `flutter clean`, then `tool/release/prepare_android_release.sh`: one signer `65:B7:0C:D0:…:F0:BA` (not `CN=Android Debug`), `com.nextrep.nextrep` 1.1.0 (2), minSdk 24, targetSdk 36, permission audit (no network, exact-alarm, storage, media, contacts, accounts, camera, microphone or usage access), staged APK and `.sha256`
- [x] Byte-identical across two clean builds of the same commit in the fixed local environment (`f6bf2a3a…a2d779`), and again on the final head
- [x] `flutter build apk --debug`, `flutter build ios --simulator`, `flutter build ios --release --no-codesign`
- [x] Physical Android (OnePlus CPH2707, Android 16): the installed official v1.0.0 verified byte-identical to the published asset, backup exported first, `adb install -r` of v1.1.0 → Success, `firstInstallTime` unchanged, same signer, data intact with no restore
- [x] Physical smoke: cold launch, Today, Journey, Journal, Insights, History, Achievements (6 categories, 32), reminders, Data & Backup, force-stop / relaunch, background / resume
- [x] Physical share: Today's Progress (privacy switches), My Arc, Achievement; native chooser, cancel, no duplicate chooser, WhatsApp picker reached and backed out (nothing sent)
- [x] Share output carries no repository link: card footer "Made with NextRep" only, caption without a URL; corrected candidate installed over the earlier v1.1.0 build (`adb install -r` Success, data intact) and the three cards and caption re-checked on the phone
- [x] Physical backup after the update: format 2, checksum valid, data identical to the pre-update backup
- [x] Emulator: v1.0.0 → v1.1.0 backfill (one combined celebration for the active Arc, completed Arc silent, historical dates, XP unchanged), Minimum Day return to full targets, Sleep Before copy, the six templates in setup and the 12-habit limit
- [x] Release notes in `docs/releases/v1.1.0.md`, with the APK size and SHA-256
- [x] README, CHANGELOG, PRIVACY, DIRECT_DISTRIBUTION, PROJECT_STATE updated
- [x] Secret audit: no keystore, `key.properties`, password, token, APK, personal backup or device dump tracked
- [x] CI green on the final PR head (see PR for the current run)
- [ ] TalkBack human pass (deferred; not a blocker)
- [ ] Owner: after review and merge, rebuild on `main`, confirm the SHA-256, tag `v1.1.0` and publish the GitHub Release with the APK, its `.sha256` file and the release notes

## Direct distribution: v1.0.0 (Phase 9)

Done for v1.0.0 in Phase 9 on 2026-10-08. Evidence:
[PHASE_9.md](PHASE_9.md).

- [x] `pubspec.yaml` version is the release (`1.0.0+1`); the planned tag is `v<versionName>`
- [x] `applicationId` is still `com.nextrep.nextrep`
- [x] Schema and backup format unchanged, or migrated and tested (v5, format 2)
- [x] `android/key.properties` points at the permanent release key and is git-ignored ([ANDROID_SIGNING.md](ANDROID_SIGNING.md))
- [x] `flutter clean`, then `tool/release/prepare_android_release.sh`: gates, build, signer (not `CN=Android Debug`, certificate `65:B7:0C:D0:…:F0:BA`), package and version, permission audit, staged APK and `.sha256`
- [x] Physical Android: `adb install -r` of a same-key build over the previous install keeps the data (signed update continuity)
- [x] Physical Android smoke: cold launch, Today, Journey, Journal, Insights, History, backup screen, reminders, force-stop / relaunch
- [x] Release notes in `docs/releases/v<version>.md`, with the APK SHA-256
- [x] README, CHANGELOG and PROJECT_STATE updated
- [x] CI green on the release commit (run 37811403687 on `b1aeb05`)
- [ ] Owner: after merge, tag `v<version>` and publish the GitHub Release with the APK, its `.sha256` file and the release notes
- [ ] Owner: keystore backed up in two secure places, password in a password manager

## Store-release record (Phases 7–8)

Run this top to bottom for every store release. Tick an item only after
doing it for **this** build. Items ticked below were done in Phase 8 on
2026-10-06, on the commit named in [PROJECT_STATE.md](../PROJECT_STATE.md).
Evidence for each is in [PHASE_8.md](PHASE_8.md). Physical Android items
were done in Phase 8.5 on 2026-10-07/08, on a OnePlus CPH2707 (Android 16).
Evidence for those is in
[PHASE_8_5_PHYSICAL_ANDROID.md](PHASE_8_5_PHYSICAL_ANDROID.md).

Unticked items are still open, and some can only be done by the owner (an
account, a key, a physical device). Emulator and simulator runs never tick
a physical item.

Environment: Flutter 3.47.5 / Dart 3.13.4. Android builds use JDK 21
(`JAVA_HOME=/opt/homebrew/opt/openjdk@21/libexec/openjdk.jdk/Contents/Home`).

## Code

- [x] `dart format --output=none --set-exit-if-changed .`
- [x] `flutter analyze` (no issues)
- [x] `flutter test` (all green)
- [x] Migration suite, v1 → v5:
  `flutter test test/data/migration_test.dart test/data/migration_v3_test.dart test/data/migration_v4_test.dart test/data/migration_v5_test.dart`
- [x] Backup suite, format 1 and 2:
  `flutter test test/domain/backup_format_test.dart test/domain/backup_v2_test.dart test/data/backup_restore_test.dart test/data/backup_v2_restore_test.dart`
- [x] Release qualification:
  `flutter test test/app/day_change_test.dart test/domain/date_edges_test.dart test/features/phase7_lifecycle_test.dart test/features/phase7_accessibility_test.dart`
- [x] `flutter test --coverage`
- [x] No table change in Phase 8, so no `build_runner` run was needed
- [ ] CI green on the release commit (Flutter CI: quality, Android builds and permission audit). Record the run in PROJECT_STATE.md.
- [x] Secret audit: no keystore, `key.properties`, password, private key, provisioning profile, API key or token tracked

## Android

- [x] `flutter build apk --debug`
- [x] `flutter build apk --release` (debug-signed: compile and QA only)
- [x] `flutter build appbundle --release` (debug-signed: **not uploadable**)
- [x] Release permission audit: `aapt2 dump permissions build/app/outputs/flutter-apk/app-release.apk`
  - `INTERNET`, `SCHEDULE_EXACT_ALARM`, `USE_EXACT_ALARM` and `MANAGE/READ/WRITE_EXTERNAL_STORAGE` are absent
- [ ] **Signing**: the upload key is in `android/key.properties`, and `keytool -printcert -jarfile app-release.aab` shows the upload key, not `CN=Android Debug` ([ANDROID_SIGNING.md](ANDROID_SIGNING.md))
- [x] Emulator (API 36), release build:
  - in-place upgrade from schema v5 data, and from a Phase 5 (schema v4) release
  - fresh install
  - core flow, notifications, document-picker backup, 2× text, "Remove animations"
- [x] Physical Android device, release build of this commit: install over the previous version, cold launch, background / resume, force stop / relaunch (Phase 8.5; same version and schema, so no migration ran on the device)
- [x] Physical: notification permission, a delivered reminder, a tap from the background and from a cold start, revoked permission, reboot recovery (Phase 8.5)
- [x] Physical: backup export through the document picker (Files), restore, a corrupted copy refused (Phase 8.5)
- [ ] Physical: backup export to Drive through the document picker
- [x] Physical: keyboard, landscape, large text, reduced motion (animator scales 0), Journey and Today scrolling, themed icon (Phase 8.5)
- [x] Physical: `flutter run --profile` frame check of Today and the Journey (Phase 8.5: no frame over 16.7 ms, none over the 90 Hz budget while scrolling)

## Android Arc Progress widget (from v1.4.0, Phase 13E2)

Phase 13E2 qualified the read-only widget on emulators
([PHASE_13E2.md](PHASE_13E2.md)). A release carrying it re-verifies these
on its own candidate; nothing here is ticked for a release yet.

- [ ] CI "Release component and widget audit" green on the candidate's head: exactly **21** components (22 in development builds with the interactive widget, Phases 13E3–13H; 21 since it was removed in 13I-B), `ArcProgressWidgetProvider` not exported, in the main process, APPWIDGET_UPDATE / TIME_SET / TIMEZONE_CHANGED only, `home_screen` only, `updatePeriodMillis` 0, no configuration activity; exported allowlist and the seven permissions unchanged
- [ ] `tool/release/prepare_android_release.sh` runs the same audit on the signed APK
- [ ] Minified (R8) release build on an emulator: add the widget, publish, render, tap opens NextRep; no crash
- [ ] A16: time forward, past the horizon, before generation, back; a time zone to the next and the previous date; each re-renders from the existing snapshot with the process cold, and reschedules midnight
- [ ] A17: a fixture marker keeps today uncertain across midnight, zones and rollback; the marker and snapshot files unchanged
- [ ] Natural midnight with the app closed renders the next day and arms the following alarm
- [ ] Backup exclusion: `bmgr` local-transport backup of the release build holds no `widgets/` file; NextRep's export holds no widget field
- [ ] Restore, Restart, Arc deletion and Cancel Setup delete the snapshot first (trace shows X before the operation)
- [ ] Zero network for the app's UID across the steps; one inexact RTC alarm, no jobs
- [ ] 1.0×, 1.3× and 2× text at 2×1, 4×1, 4×2 and 2×2: no clipped row; every render dated
- [ ] **Physical (owner's phone, OxygenOS):** home-screen placement, resize, launcher behaviour, lock screen and hub never offer the widget; force-stop and reboot behaviour
- [ ] **Physical TalkBack:** the widget's single spoken label (title, date, detail) and the tap action
- [ ] Interactive Water widget: **absent** (see the next section)

## Android NextRep Water widget (from v1.4.0, Phase 13I-B)

Read-only: today's Water and an "Open Water" button. It replaced the
interactive widget of Phase 13E3, which isn't in the app
([PHASE_13I_QUALIFICATION.md](PHASE_13I_QUALIFICATION.md)). A release
carrying it re-verifies these on its own signed candidate; nothing here is
ticked for a release yet.

- [ ] CI "Release component and widget audit" green: exactly **21** components by name, **4** exported (unchanged), seven permissions unchanged, `QuickHydrationWidgetProvider` not exported, `WidgetActionReceiver` absent, `MainActivity` filtering on MAIN only
- [ ] The same audit on the signed APK (`tool/release/prepare_android_release.sh`), and the CI search of dex and `libapp.so` for the interactive path
- [ ] No fault hook in the candidate: no `fault13ib` or `NextRepFault` in the source or the APK
- [ ] Minified (R8) signed candidate on an emulator: add the widget, tap Open Water cold and warm: Today opens at the Water card, nothing is written
- [ ] With an unsaved habit edit open, a tap on Open Water brings NextRep back with the edit still there, and nothing is saved; after Cancel, the next tap opens Today
- [ ] Both previews are whole in Android 12's widget picker
- [ ] The shell and an unprivileged app send `OPEN_WATER` with hostile extras: NextRep opens Today, database unchanged
- [ ] After Force stop: taps write nothing; opening NextRep restores widgets and reminders
- [x] Signed upgrade rehearsal on a disposable emulator with synthetic data (v1.3.0 → candidate): widgets work after the first launch
- [ ] Signed upgrade on a phone: **owner decision open** ([PHASE_13I_PLANS.md § 4](PHASE_13I_PLANS.md#4-the-signed-upgrade-what-is-owed-and-on-whose-phone-p-16)); the emulator rehearsal doesn't tick this
- [ ] Backup exclusion: `bmgr` backup holds no `widgets/` file; the export holds no widget field
- [ ] Zero network for the app's UID across widget taps
- [ ] Text 1.0×, 1.3× and 2× and Larger display: "Open Water" never below 48 dp, withheld rather than clipped
- [ ] **Physical (owner's phone, OxygenOS):** placement, resize, cold and warm taps, lock screen and hub never offer it, reboot, force-stop
- [ ] **Physical TalkBack:** "NextRep Water…" and the "Open Water in NextRep" action

## Android reminders (from v1.4.0, Phase 13I-B)

- [ ] A process killed while re-planning reminders on a cold start leaves reminders pending, on the candidate; the next launch restores the exact plan
- [ ] Release notes carry the time-zone, force-stop and interrupted re-plan limits (accepted for v1.4.0: H5, R-W11, R-W6)

## Accessibility behind the keyboard (from v1.4.0, A11Y-1)

- [ ] On the signed candidate, on an emulator with TalkBack on: open Journey (path, then calendar), write in the Journal and type a bedtime; every screen is still spoken afterwards
- [ ] When Flutter is next upgraded: check that the version has [flutter#192724](https://github.com/flutter/flutter/pull/192724), then run `test/features/phase13i_hidden_journey_test.dart`

## iOS

- [x] `flutter build ios --simulator`
- [x] `flutter build ios --release --no-codesign`
- [x] Simulator integration tests (`flutter test integration_test -d <simulator> --no-uninstall`)
- [ ] Physical iPhone: install (blocked until signing exists), notification permission, a delivered reminder, a notification tap
- [ ] Physical iPhone: backup export and import through Files, the bedtime picker, background / resume, performance
- [ ] **Signing**: Apple Developer team, distribution certificate, App Store provisioning profile for the final bundle id

## Product

Each of these is covered by automated tests (widget and integration) and
was also run by hand on the emulator's release build in Phase 8. A manual
pass on a physical device is still required.

- [x] Onboarding (fresh install → Today), and restore from onboarding
- [x] Rolling Arc (start, Day 92 → 93 close-out, summary, new arc)
- [x] Seasonal Arc (preseason setup, Oct 1 join, Dec 31 → Jan 1 close-out, expired setup)
- [x] Late join (neutral pre-join days, season day numbers)
- [x] Custom habits (setup, 12-habit limit, duplicates)
- [x] timeBefore / Sleep Before Target
- [x] Minimum Day
- [x] Perfect Day
- [x] Backup export
- [x] Restore (preview, confirmation, rollback, reminders off, format 1 and 2)
- [x] Journal
- [x] Insights
- [ ] Manual product pass on a physical device

## Accessibility

- [x] Semantics: labels, states and tap actions (`phase7_accessibility_test.dart`; the node tree checked on the emulator)
- [x] Text scale 1.3× and 2× on the priority screens (widget tests; 2× on the emulator)
- [x] Reduced motion (widget tests; "Remove animations" on the emulator)
- [x] Touch targets (`androidTapTargetGuideline` on Today)
- [ ] TalkBack pass on a physical Android device (adb input can't drive TalkBack's gestures). Phase 8.5: onboarding, Arc choice and habit setup were done by the owner; the node tree of every other screen was checked on the phone; the rest of the human pass is open
- [ ] VoiceOver pass on an iPhone

## Store (not planned; Phase 7–8 history)

- [ ] **Identifiers**: final Android `applicationId` and iOS bundle id chosen (currently `com.nextrep.nextrep`; see [STORE_READINESS.md](STORE_READINESS.md))
- [ ] **Version**: release `version:` in `pubspec.yaml` chosen and the build number set (currently `1.0.0+1`, the scaffold value)
- [x] Icon (launcher, adaptive and themed, iOS set, store icons)
- [ ] Screenshots: Play phone drafts captured (1080 × 2160, synthetic, not uploaded); iPhone 6.9" and iPad 13" not captured ([STORE_METADATA.md](STORE_METADATA.md#screenshots))
- [ ] Play feature graphic (concept only)
- [x] Metadata drafted ([STORE_METADATA.md](STORE_METADATA.md))
- [x] Privacy description ([PRIVACY.md](../PRIVACY.md)), still accurate in Phase 8
- [ ] Privacy policy published at a public URL, with a contact address and the publisher's name
- [ ] Android system-backup decision recorded (keep, or `allowBackup="false"`)
- [ ] Play Data safety and App Store privacy details filled in
- [ ] **Production signing** (Android upload key; iOS distribution)
