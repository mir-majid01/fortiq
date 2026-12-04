# Fortiq Remaining Fixes Checklist

**Updated:** 2026-12-03 (third pass: Base Intelligence, Defending Clan Castle, Settings + theme)  
**Execution rule:** complete each item with tests/analyzer, review it, update the handover, then continue. No fake production data or rights-uncleared public release.

## Confirmed / complete

- [x] Native Fortiq splash, launcher icon, dark Android/iOS launch surfaces, Android 12 safe-zone scale, and canonical image tests.
- [x] Onboarding completion persists across relaunch — confirmed by the user on the physical device.
- [x] Public source repository, issue tracker, design/audit docs, and private remote-test APK channel.

## Complete

- [x] Remove Profile and fabricated Community/fake Follow UI.
- [x] Reduce production bottom navigation to Home / Explore / Collections.
- [x] Persist favourites and handle stale/unavailable favourite IDs.
- [x] Update navigation, favourites, responsive, and golden tests.

## Real catalogue (rights manifest + packaged export)

- [x] Add per-source rights manifest and lossless source metadata model.
- [x] Decode Home/Builder village from the official link payload; never guess Builder Hall level.
- [x] Preserve source type, tags, description, attribution, image URL, link, and added date.
- [x] Clear the `clash-bases` source for content and previews under its MIT licence, retaining attribution and the unofficial disclosure.
- [x] Add `tool/build_catalogue.py`, which validates the upstream export and writes the versioned `assets/data/cleared_catalogue.json`.
- [x] Package **5,345** real bases (5,194 Home Village TH4–TH19, 151 Builder Base BH4–BH10); production no longer shows an empty catalogue.
- [x] Add the BaseMelon source (TH19 + Builder Hall layouts) to the rights manifest as a second cleared source: metadata and official links only, previews hotlinked, project-owner approval recorded.
- [x] Fix village decoding: `HV`/`WB` are Home Village, `BB`/`BB2` are Builder Base, and the Builder Hall level comes from the `BB2` payload — the Builder Base section never lists Home Village layouts.
- [x] Scope the Builder feed strictly to the selected Builder Hall and show an explicit empty state for halls with no official links (BH3).
- [x] Fail the APK build if the packaged catalogue is empty, has duplicate IDs, includes an uncleared source, has a record without an HTTPS thumbnail, or packages a multi-megabyte preview without a lightweight rendition.
- [x] Fail the build on duplicate/malformed records instead of silently dropping them at runtime.
- [x] Keep the legacy `clash_bases_catalog.json` out of the repository and APK packaging.
- [x] Final audit: 5,345 records; 5,345 cleared; 5,345 valid official links; unique id/link/image; every sampled preview host and thumbnail rendition returned HTTP 200.
- [x] Ship a lightweight thumbnail rendition per record (host renditions where available, public weserv.nl resize proxy for the 67 multi-megabyte originals) and decode grid cards at the painted size.

## Real previews and game links

- [x] Add cached remote preview widget with loading/error/retry states.
- [x] Never use procedural art as a real-base substitute.
- [x] Add release Android `INTERNET` permission.
- [x] Pass official Clash share URLs unchanged.
- [x] Add browser/copy/store fallback without claiming in-game import success.
- [x] Test image loading/cache/errors, compact error layout, and URL forwarding.

## Taxonomy and Collections

- [x] Map source categories explicitly and preserve original values.
- [x] Keep unknown classifications unclassified.
- [x] Add defensive tags only with source evidence/documented process.
- [x] Verify real-entry search/filter/sort and empty states.
- [x] Verify favourite persistence, duplicates, unfavourite, and missing entries.
- [x] Scope real Home feeds to the selected hall and add catalogue loading feedback.
- [x] Add direct unsave to available Collections cards.

## In-app updater

- [x] Design approved and published.
- [x] Implementation plan published and queued.
- [x] Add release metadata service and semantic/build comparison.
- [x] Add detailed update page: current/latest version, date, size, checksum, patch notes.
- [x] Add real streamed download progress, speed/ETA, cancel, retry, and checksum verification.
- [x] Add Android package-installer handoff and iOS App Store explanation.
- [x] Add offline/rate-limit/no-release/checksum/install error recovery.
- [x] Add updater service/widget/navigation tests.
- [x] Add tagged GitHub Release workflow for APK + `.sha256` + notes behind the rights-approval variable.

## Lawful user import

- [x] Parse only official HTTPS OpenLayout links and preserve the original URL.
- [x] Require a user-owned preview and copy it into app-private storage.
- [x] Persist imported metadata with a versioned local key across relaunch.
- [x] Merge imports with rights-cleared records and reject duplicate content.
- [x] Add Explore empty-state import entry and validation/persistence tests.

## Theme foundation (prerequisite for Settings)

- [x] Replace the static `AppColors`/`AppTypography` classes with context-driven theme extensions (`context.palette`, `context.typography`, `context.spacing`) so one theme change repaints every screen, the bottom navigation, dialogs and bottom sheets at once.
- [x] Keep the dark palette pixel-identical to the approved design and add a separately designed light palette (not an inverted dark screen) with gold / jade / azure accents.
- [x] Add the compact/comfortable density scale and wire it into the shared card and row spacing.
- [x] Add `tool/gen_theme_contract.py` → `test/theme_contract_test.dart` to lock 35 colour tokens and 42 text styles against accidental drift.
- [x] Freeze the approved pre-refactor theme source in `tool/fixtures/pre-refactor-theme/` so the contract test can be regenerated from a clean checkout (`tool/freeze_pre_refactor_theme.py` refreshes it from git history).
- [x] Migrate all 26 referencing files (184 colour and 116 typography references) and delete `lib/app/theme/app_colors.dart`.
- [x] Remove the last two hardcoded colours found in the light-theme audit: the Home hairline border (now the `borderHairline` token, `0x0DFFFFFF` in dark and a visible dark hairline in light) and the default icon colour (now `context.palette.textPrimary`).
- [x] Lock both fixes with tests (`test/settings_test.dart`) and add the hairline to the permanent theme contract.

## Base Intelligence

- [x] Add `lib/data/models/base_intelligence.dart`, `lib/data/intelligence/base_intelligence_builder.dart`, `lib/data/intelligence/intelligence_repository.dart` and the packaged `assets/data/base_intelligence.json`.
- [x] Keep the curated dataset separate from the upstream catalogue and join by stable base ID, so a catalogue refresh can never overwrite reviewed data.
- [x] Merge evidence in strict priority order: source metadata → creator-supplied → reviewed editorial → unavailable; unknown values render as "Unavailable" and are never guessed.
- [x] Derive defensive priorities and resisted strategies only from the real upstream tag vocabulary (`anti-2-star`, `anti-3-star`, `anti-everything`, `air`, `everything`, `stars`); a bare `anti` tag yields no claim.
- [x] Ship 56 curated entries (9 FWA "Rising Dawn" layouts + 47 creator-published defensive compositions), each with a design explanation and the verification status "Fortiq reviewed"; 47 carry strengths, 9 carry an intended use.
- [x] Add the expandable "Base Intelligence" panel to the Base Detail screen between the source line and the fixed bottom bar.

## Defending Clan Castle

- [x] Add `lib/data/models/clan_castle_defence.dart`, `lib/data/clan_castle/clan_castle_dataset.dart`, the packaged `assets/data/clan_castle_defence.json` and `tool/build_clan_castle_dataset.py`.
- [x] Validate every composition: housing totals recomputed from the roster, never above the verified Town Hall capacity, unknown troop IDs rejected, unknown values stored as `null` and never as `0`.
- [x] Ship 22 compositions — 20 exactly as published by the attributed community guides (including the TH6 guide composition that underfills the Clan Castle) and 2 explicitly labelled Fortiq-inferred (TH15, TH17).
- [x] Keep Town Halls 1–2, 14, 16, 18 and 19 empty and show the exact empty-state string "No verified defensive Clan Castle composition has been added for this base yet."
- [x] State plainly that a Clash of Clans share link does not carry the defending troops, so the presets are never presented as a reading of this layout's Clan Castle.
- [x] Draw troop icons as original geometric glyphs from the app palette; no third-party troop artwork is bundled or hotlinked.
- [x] Record the five dataset sources in `assets/data/catalogue_rights.json` under the new `datasetSources` array and acknowledge them in About.

## Settings

- [x] Add the discoverable gear entry to the Home header (key `home-settings`, semantics label "Open settings") without reintroducing a Profile tab or touching the bottom navigation.
- [x] Build the four sections — Appearance, Catalogue & sync, App behaviour, About Fortiq — each with a heading and a one-line explanation instead of a flat switch list.
- [x] Persist every preference under `fortiq.settings.v1` and apply it through a single `ValueListenableBuilder<AppSettings>` in `FortiqApp`.
- [x] Implement the real catalogue facts: current source, base count, last successful sync, sync status, network state, preview-cache and temporary-file sizes, refresh, clear cached images, clear temporary files (both with confirmation).
- [x] Keep favourites, collections and imported previews out of every cache-clearing path.
- [x] Show no notification controls: the app has no notification service.
- [x] Implement only preferences the app really honours — haptics, confirm before opening external links, preview image quality, default Explore sorting, default village, reduced motion, restore defaults.
- [x] Build the About screen with the app logo, version, build number, developer (`mir-majid01`), the GitHub profile and repository links, per-package licences, dataset credits, the unofficial fan-content disclaimer and the no-affiliation notice.

## Final verification and delivery — third pass (2026-12-03)

- [x] `flutter analyze --no-fatal-infos`: exit 0, **0 errors, 0 warnings** (113 info-level diagnostics only).
- [x] Full `flutter test`: **294 tests green**, including the golden captures. The goldens were re-captured because the Home header now carries the Settings gear and the Detail screen now carries the Base Intelligence and Defending Clan Castle sections. The later light-theme polish changes only colours that are identical in dark mode, so no golden moved.
- [x] New suites: `test/base_intelligence_test.dart` (8), `test/clan_castle_test.dart` (10), `test/settings_test.dart` (25), generated `test/theme_contract_test.dart` (4).
- [x] Fix the catalogue load so it no longer waits on the preference store: the sync timestamp is published in memory immediately and the disk write is best-effort in the background.
- [x] Fix the preference restore so it no longer undoes an in-session village/hall/sort choice.
- [x] Add the missing `SharedPreferences.setMockInitialValues({})` to the five suites that drive the app state without a preference mock.
- [x] Extend `.github/scripts/verify_apk.py` to require the packaged `base_intelligence.json` and `clan_castle_defence.json`, to reject an intelligence entry without a verification status or a design explanation, and to recompute every Clan Castle housing total against the verified capacity (heroes are checked separately: no housing space, never in the roster, never in a composition).
- [x] Android debug build: **170,755,546 bytes**, SHA-256 `7eaa033515488253a070caedbfab98b59b9881f33d845fa59aa1bf30f5fabd82`; `verify_apk.py` passes with 5,345 catalogue bases, 2 cleared sources, 56 curated intelligence entries, 22 Clan Castle compositions, 49 standard troops and 6 heroes.
- [x] Published and CI-green: commit `bb3a636` on `main`, CI run [47102386354](https://github.com/mir-majid01/fortiq/actions/runs/47102386354) — analyze, tests, debug APK build, APK rights/integrity verification, SHA-256 and the artifact upload all succeeded.
- [x] Add the real issue tracker (`https://github.com/mir-majid01/fortiq/issues`) to About, so "report an incorrect listing" has a destination that actually exists.
- [x] Coverage actually shipped — **56** bases carry reviewed intelligence (9 FWA "Rising Dawn" layouts + 47 creator-published defensive compositions, all "Fortiq reviewed" with a design explanation); **165** further catalogue bases carry a specific upstream anti-star/air/everything tag, so they show a derived defensive priority and resisted strategy; the remaining bases show "Unavailable". Clan Castle: **22** compositions (20 source-published, 2 Fortiq-inferred) covering TH 3, 4, 5, 6, 7, 8, 13, 15 and 17; every other hall shows the empty-state string.
- [ ] Publish the third-pass build: the repository copy is synced, the commit `bb3a636` is on `main` and CI run 47102386354 is green. The private test release is still the owner's call.

## Research pass — fourth pass (2026-12-03, Obscura)

- [x] Install the official `h4ckf0r0day/obscura` Windows stealth release `v0.2.8`, verify its SHA-256 against the release `SHA256SUMS`, install it versioned under the user profile and put it on the user PATH.
- [x] Fix the Clan Castle level: the level is the one the Town Hall unlocks, not the level one above it. Rebuild the table from the wiki's Clan Castle statistics table (permanent revision 626623) and cross-check it against the page text. All 19 housing capacities were already correct and are unchanged.
- [x] Fix the deployment-order copy: equal-cost troops are ordered by an internal game ID, not chosen at random. State the wiki's three criteria, the Guard/Sleep rule, and stop calling a community-wiki source "Official".
- [x] Replace the two 404 Supercell attribution URLs with revision-pinned wiki pages (Clan Castle 626623, Hero Hall 626892) and rewrite the Hero Banner claim to the rule the Hero Hall page actually documents, including that a Hero Banner only exists from Town Hall 7.
- [x] Show the Clan Castle behaviour note even when a Town Hall has no attributable preset, so the empty state still has context.
- [x] Cite the wiki's own advice for the Ruin Witch's `limited` eligibility note.
- [x] Confirm with Obscura that the BaseMelon records genuinely carry no creator field, so "Source unavailable" is correct rather than a tooling gap.
- [x] Confirm the upstream `nschmeller/clash-bases` snapshot is unchanged, so the packaged catalogue and the 56 curated intelligence entries are still accurate.
- [x] Re-check the Clan Castle statistics table and the Deployment Order section against the page's current revision 626623: the Town Hall level column, all 15 rows and the deployment-order criteria all match the table Fortiq now ships.
- [x] Stop throwing away the BaseMelon source-page URL that `tool/fetch_basemelon.py` already captures: keep it as `source_url` in the catalogue, expose it as `BaseLayout.sourcePageUrl`, and show a "View source page" link on the Detail screen that honours the confirm-before-external-link preference.
- [x] Re-check six BaseMelon source pages with Obscura: every one resolves to its own listing page and the title matches the record name.
- [x] Lock the corrected facts in `test/clan_castle_test.dart`: the full Town Hall → (level, capacity) table, the housing cost of all 49 rostered troops, the Ruin Witch's status, every source reference and every source URL, plus a rendered assertion for "Level 11" at Town Hall 15 and the removal of the "at random" claim.
- [x] Repeat the capacity/level table and the live-URL allow-list in `.github/scripts/verify_apk.py` so a bad APK fails CI.
- [x] `flutter analyze --no-fatal-infos`: exit 0, **0 errors, 0 warnings** (114 info-level diagnostics only).
- [x] Full `flutter test`: **307 tests green** (294 + 6 Clan Castle regression tests + 6 source-page tests + 1 empty-state context test).
- [x] Document the local build quirk: an incremental Gradle build adds ~33 MB of zip padding to the APK, so a canonical size needs `flutter clean` first. The content is identical either way and both pass `verify_apk.py`.
- [ ] Re-verify the Settings gear, the light theme, the Base Intelligence panel and the Defending Clan Castle panel on the physical device — the Infinix X6876 is disconnected, so no screenshot can be taken yet.

## Release pass (2026-12-04, GitHub CI)

- [x] Create a **stable release keystore** (RSA 4096, alias `fortiq`, valid 30 years) and keep it outside the repository at `C:\Users\HP\AppData\Local\Fortiq\signing\fortiq-release.jks`. The keystore and its passwords are stored as GitHub Actions secrets (`FORTIQ_RELEASE_KEYSTORE_BASE64`, `FORTIQ_RELEASE_STORE_PASSWORD`, `FORTIQ_RELEASE_KEY_PASSWORD`, `FORTIQ_RELEASE_KEY_ALIAS`); a copy of the credentials is kept next to the keystore and must be backed up by the owner.
- [x] Make the Android build use it: `android/app/build.gradle.kts` reads `android/key.properties` (gitignored) and falls back to the debug key when the file is absent, so a plain checkout still builds a runnable release APK.
- [x] Build the release APK in CI: decode the keystore secret, write `android/key.properties`, run `flutter build apk --release`, then verify rights/integrity with `verify_apk.py` and the signature with the new `verify_release_signature.py` before uploading the artifact.
- [x] Verify the signature: the release certificate must be embedded in the APK, and when `apksigner` is available the signature is verified cryptographically and the signer digest is compared with the repository variable `FORTIQ_RELEASE_CERT_SHA256` (`2179710947E07C10BB0C77DDAE76AF9BB6DDB962DEF31279934E58F44C9C6C78`).
- [x] Publish both APKs on the tag: the release job attaches `app-release.apk` (+ checksum) and keeps `app-debug.apk` (+ checksum) so builds that predate the release asset still find an update.
- [x] Teach the updater to prefer the signed release APK: `app-release.apk` is used when it and its checksum are published, otherwise the updater falls back to `app-debug.apk`, and a release APK without its checksum is never selected. Covered by three new tests.
- [x] Bump the app version to `0.2.0+20` so the release tag can carry the build number the updater compares against.
- [x] Set the repository variables `PUBLIC_RELEASE_APPROVED=true` and `FORTIQ_RELEASE_CERT_SHA256`.
- [x] Clean debug build re-verified: **170,758,730 bytes**, SHA-256 `ea73c263d614533081d9ac5bd614c5dfe0535cb93d80b494600419de76464840`; `verify_apk.py` passes with 5,345 catalogue bases, 2 cleared sources, 56 curated intelligence entries, 22 Clan Castle compositions, 49 standard troops and 6 heroes.
- [x] Publish the release: tag `v0.2.0+20` on commit `cafd107`, CI run [47347763068](https://github.com/mir-majid01/fortiq/actions/runs/47347763068) green — the build job and the publish job both succeeded, and the GitHub Release carries `app-release.apk` (56,511,930 bytes), `app-release.apk.sha256`, `app-debug.apk` (170,688,278 bytes) and `app-debug.apk.sha256`.
- [x] Re-download the published release APK and verify it on this machine: SHA-256 matches the published checksum asset (`219dc219b686d2e6ffae39a03ff9b402f5044b3123444d9ae6bfbb2f22514dd8`), `verify_apk.py` passes, `apksigner` reports the release certificate, and `aapt2` reads `versionCode='20' versionName='0.2.0'`.
- [x] Confirm the `releases/latest` payload the in-app updater reads is a stable, non-draft release carrying `app-release.apk` and its checksum, so the updater selects the signed release build.
- [x] Fix the two release-tooling defects CI found: the signature verifier split the apksigner output on the first colon and captured the label instead of the digest, and the publish job never checked out the repository so its re-verification step could not find the script.
- [ ] Install the release APK on the physical device. It is signed with the release key, so the installed debug build must be uninstalled first (`adb uninstall com.fortiq.fortiq`) — the in-app updater cannot cross that signature change.

## Final verification and delivery

- [x] `flutter analyze --no-fatal-infos`: 0 errors, 0 warnings, info-level diagnostics only.
- [x] Full `flutter test`: 246 non-golden tests green (goldens excluded from CI; all nine pass locally — the Home hall strip was regenerated for TH19 and every other golden is pixel-identical).
- [x] Golden comparisons pass against the approved sample/reference renders.
- [x] Trigger GitHub CI and validate the new debug APK/checksum: run 45997481648 (TH19 + Builder Base + fast previews), 170,508,560 bytes, SHA-256 `71b819c84614e594f15aed7b198e159f9c9426191b2a67e87398a1cbe8279ed3`; packaged catalogue verified at 5,345 bases from 2 cleared sources with an HTTPS thumbnail on every record. The final `main` commit is CI-green too (run 45999143254).
- [x] Publish and verify private test build 7 (TH19, real Builder Base, fast previews): <https://github.com/mir-majid01/fortiq-test-builds/releases/tag/v0.1.3-test7> — 170,508,560 bytes, SHA-256 `71b819c84614e594f15aed7b198e159f9c9426191b2a67e87398a1cbe8279ed3`.
- [x] Publish and verify private test build 6 (real catalogue): <https://github.com/mir-majid01/fortiq-test-builds/releases/tag/v0.1.2-test6> — 170,460,516 bytes, SHA-256 `55c13b79121b1c011dbc6aa16f28620aa0544e6426ca67ddebd35cca228b01df`.
- [x] Publish and verify private test build 5: <https://github.com/mir-majid01/fortiq-test-builds/releases/tag/v0.1.1-test5>.
- [x] Historical private test build 4: CRC clean, 195,208,931 bytes, SHA-256 recorded: <https://github.com/mir-majid01/fortiq-test-builds/releases/tag/v0.1.0-test4>.
- [x] Device-check branded splash and persisted onboarding on Infinix X6876.
- [x] Device-check the earlier honest empty catalogue state (now superseded by the packaged real catalogue).
- [x] Device-check the real catalogue, favourites, links, previews, import, and updater when a live Mobile Use/Canvas surface is available. The user manually installed and verified test build 7 (`v0.1.3-test7`) on a physical device on 2026-11-27: Town Hall 19 layouts appear, the Builder Base section lists real Builder Hall layouts (never Home Village bases), and previews load quickly.
- [ ] Optional deeper pass on the same build over import, filters, Collections, updater states, and relaunch persistence.
- [x] Record current device-tool boundary: Mobile Use inventory and doctor both report zero live Canvas surfaces/broker records; no raw-ADB bypass used.
- [ ] Publish a public APK after the current release check. The second pass is device-verified and CI-green; the remaining gate is the rights-approval repository variable `PUBLIC_RELEASE_APPROVED=true` plus a stable `v*` tag, which is the owner's decision to make.
- [x] Update `HANDOVER.md` with exact evidence and remaining limitations.
