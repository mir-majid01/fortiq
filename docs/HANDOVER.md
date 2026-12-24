# FORTIQ — Flutter Implementation Handover

**Read this fully before touching code.** It contains the product context, the
approved design contract, the architecture, the completed implementation state,
and the final verification evidence.

---

## 1. What we are building

**Fortiq** is a real Flutter mobile app (Android + iOS) for discovering Clash
of Clans base layouts. The approved design already exists as 7 HTML artboards
exported from a design tool — you are **implementing, not redesigning**.
Fidelity to those artboards is the acceptance bar.

The three sources of truth, all on disk:

| Path | What it is |
|---|---|
| `C:\Users\HP\Desktop\Fortiq\reference\` | The design export: `Splash.dc.html`, `Onboarding.dc.html`, `Main.dc.html` (Home), `Explore.dc.html`, `Filters.dc.html`, `Detail.dc.html`, `BasePreview.dc.html`, `canvas.json` (artboard notes). `_runtime/` is the export tool's JS — **not** part of the design. |
| `C:\Users\HP\Desktop\Fortiq\fortiq\` | The Flutter app (this is the deliverable). |
| `C:\Users\HP\Desktop\Fortiq\clash-bases\` | Local upstream export used to build the packaged catalogue. `fortiq/tool/build_catalogue.py` validates and converts its 5,162-record `bases.json` and merges the BaseMelon records from `fortiq/tool/data/basemelon_bases.json` into `fortiq/assets/data/cleared_catalogue.json` (5,373 records as of 2026-12-22). |

Supporting artifacts: `C:\Users\HP\Desktop\Fortiq\shots\ref_*.png` are
headless-Chrome renders of the reference artboards;
`fortiq\test\goldens\*.png` are matching Flutter renders. Compare them
side-by-side (Read tool) to verify fidelity.

Public repository: <https://github.com/mir-majid01/fortiq>. Issues #1–#8 track
native branding, persistence, fake social/profile removal, rights-gated real
catalogue integration, previews/deep links, taxonomy/Collections, the in-app
updater, and final release verification. Public APKs must be distributed only
through GitHub Releases after the rights review passes.

Private remote-testing releases: <https://github.com/mir-majid01/fortiq-test-builds>.
These are personal debug builds.
Latest device-test build (TH19 + real Builder Base + fast previews):
<https://github.com/mir-majid01/fortiq-test-builds/releases/tag/v0.1.3-test7>.
Previous build: <https://github.com/mir-majid01/fortiq-test-builds/releases/tag/v0.1.2-test6>.

### Maintenance update — 2026-12-24 (updater redirect fix, Filter button fixes, real TH/BH/CC troop icons)

- **Released `v0.3.0+21` (`835d650`) & release-notes extraction fix**:
  - Published `v0.3.0+21` as Latest stable release (`app-arm64-v8a-release.apk` 19.6 MB, `app-armeabi-v7a-release.apk` 17.2 MB, `app-release.apk` 35.0 MB, `app-debug.apk` 170.8 MB + `.sha256` files).
  - Updated live `v0.3.0+21` release notes from the full annotated tag body and patched `.github/workflows/fortiq-ci.yml` to extract annotated tag bodies via `git cat-file -p "refs/tags/$RELEASE_TAG" | sed '1,/^$/d'` (falling back to `git tag -l --format='%(contents)'` for lightweight tags).
- **In-app updater download fix & detail spacing**:
  - Added `release-assets.githubusercontent.com` to `trustedUpdateHosts` in `lib/features/updates/models/update_info.dart` (GitHub 302-redirects release APK and `.sha256` downloads there, previously failing with `"The update URL is not a trusted HTTPS GitHub URL."`).
  - Widened `_Detail` label width (`76 → 82` + `8px` gap) in `lib/features/updates/update_screen.dart` so `SHA-256` no longer crowds the digest.
  - Note: builds already running `v0.3.0+21` still hold the old host allowlist, so installing the next release (`v0.3.1+22`) once requires opening the release page; subsequent in-app updates download directly.
- **Filter button fixes (two stacked root causes + freshness & perf)**:
  - `lib/features/explore/explore_screen.dart` (`_ResultToolbar`): added `onTap` to `Semantics(key: Key('explore-filters'))` and replaced the static `< 350` breakpoint with exact `TextPainter` measurement plus `Flexible(child: countLabel)` so `Filters` never overflows past 390px when showing `6,042+` bases.
  - `lib/features/filters/filters_sheet.dart`: fixed fatal `UnsupportedError: Cannot modify an unmodifiable list` caused by `..sort()` cascading onto the `const` fallback style list whenever `sourceStyles` is empty (true on all 6,213 real catalogue entries).
  - `lib/data/models/filters.dart`: `Freshness` now checks `b.updatedAt ?? b.addedAt` so freshly harvested `2026-12` layouts match recent-date filters.
  - `lib/data/repositories/queries.dart` & `lib/app/state/app_state.dart`: added sort-free `countBases(...)` and switched `countMatchingFilters` to it so chip taps in `FiltersSheet` skip sorting all 6,213 records.
- **Real Town Hall, Builder Hall, and CC troop/hero icons (ClashKingAssets)**:
  - Added `lib/core/assets/clash_assets.dart` (`ClashAssets`, `HallIconImage`) hotlinking verified Cloudflare-cached WebP icons from `https://assets.clashk.ing/` (84/84 HTTP 200: TH1–TH19, BH1–BH10, all 55 CC troops & heroes) via `CachedNetworkImage` with `memCacheWidth`/`memCacheHeight` so APK size stays lean.
  - Updated `TroopGlyph` (retaining `TroopGlyphPainter` as placeholder/error fallback), `HallBadge` (`FeaturedBaseCard`, `TrendingCard`, `ExploreBaseCard` grid/list, `BaseDetailScreen` `_SimilarCard`, `CompareBasesScreen`), `HallChip` (`HomeScreen`), `FiltersSheet` (removed fixed `width: 56`), and `ClanCastleGuideScreen`.
  - Added ClashKingAssets + Supercell Fan Content Policy attribution to `AboutScreen`, `NOTICE.md`, and `fortiq/README.md`.
- **Verification**: `flutter analyze --no-fatal-infos` exits 0 (**0 errors, 0 warnings, 119 infos**). `test/explore_controls_test.dart` and `test/filters_sheet_test.dart` pass (**12/12**); end-to-end probe against the full 6,213-base `cleared_catalogue.json` at `390×844` confirmed `Filters` sits at `Rect(20.0, 227.0, 370.0, 271.0)`, opens `FiltersSheet` with 0 exceptions, filters `TH 18` to `Show 803`, and updates Explore cleanly.

### Maintenance update — 2026-12-23 (round 2: 6,213 bases, top-site prioritization, header/splash polish, empty-section hiding, device-matched updater)

- **Top-site catalogue expansion (`5,599 → 6,213` validated bases, +614 net-new playable layouts)**:
  - Expanded latest playable layouts (skipping FWA, letter-wall, meme, and troll art; removed leftover `cclc-th19-troll_3`) using `tool/fetch_latest_top_sites.py` and `tool/fetch_org_and_com.py`, preserving real sitemap `<lastmod>` dates (`2026-12`).
  - Final counts across **5 credited sources**: `clash-bases` (5,162), `clashofclanslayouts` (454, +340 new TH18/TH17/TH16), `cocbases` (379, +275 new TH18/TH17/TH16), `basemelon` (211), and `clashofclans-layouts` (7). That is **840 layouts from the three newest top sites** (**1,051 combined with `basemelon`**).
  - Village breakdown: **6,042 Home Village** (TH4–TH19, incl. **262 TH19**, **803 TH18**, **700 TH17**, **419 TH16**), **171 Builder Base** (BH4–BH10), **6,207 distinct lighter thumbnails**. All `verify_apk.py` checks pass (`(6213, 5)`, `56`, `(22, 49, 6)`), and **24/24** sampled live image/thumbnail HEAD checks returned HTTP 200.
- **Playable top-site prioritization & FWA/letter-wall demotion**:
  - Updated `lib/data/repositories/queries.dart` and `lib/app/state/app_state.dart` to demote novelty/FWA/wall-art layouts (`-200`) and prioritize non-novelty fresh top-site layouts (`+80`) ahead of older reviewed entries (`+60`), breaking ties by newest date and hall level. Top 12 Explore `Top rated` results are now all `2026-12-22` playable TH18 Legend/CWL/War layouts.
- **Header & Splash polish**:
  - Shifted Home header Settings & Update buttons further right (`EdgeInsets.fromLTRB(20, 0, 10, 0)`, visual right edge at `12px` while keeping `44×44` tap targets).
  - Replaced the Splash screen's thin loading line with `_DetailedLoadingBar` (`196×8` bordered track, tactical tick marks, multi-stop gold sweep + sheen when motion is enabled, phase text, and tabular percentage).
- **Hide empty Base Intelligence & Defending CC panels**:
  - Wrapped `BaseIntelligenceSection` and `ClanCastleSection` in `BaseDetailScreen` so either panel (and its spacing) is omitted when no curated/creator strategy or published Town Hall CC composition exists (e.g., TH18 and Builder Base no longer show empty CC accordions).
- **Device ABI-matched in-app updater**:
  - Added `MethodChannel("fortiq/device_info")` (`supportedAbis` → `Build.SUPPORTED_ABIS`) in `MainActivity.kt`.
  - Updated `UpdateInfo`, `UpdateService`, `UpdateController`, and `UpdateScreen` to parse all verified APK+`.sha256` pairs, highlight the single **Recommended for your device** build (`arm64-v8a` / `armeabi-v7a` split → universal ARM → debug), hide extras behind a collapsible **`Other builds (N)`** section, guard short SHA-256 truncation, and wrap headers cleanly at 320px / 2× text scale.
- **Verification**: `flutter analyze --no-fatal-infos` exits 0 (**0 errors, 0 warnings, 118 infos**). **323 non-golden tests** pass (including new ABI selection, `UpdateScreen`, empty-panel `BaseDetailScreen`, novelty-ranking, and `6,213`-base catalogue tests; `test/goldens_test.dart` remains a Windows baseline gate).

### Maintenance update — 2026-12-23 (nav/header fixes, lightweight release APKs, top-site catalogue expansion)

- **UI glitch fixes**:
  - `AppBottomNav` previously flipped to left-aligned horizontal scrolling and hid the sliding active gold pill whenever system font scale exceeded `1.0` (`scaledLabel > 11`), reproducing the user's screenshots. It now measures real rendered tab label widths with `TextPainter` so tabs stay evenly spaced across the full bar with the sliding pill active at normal Android font scales (including `1.25x`).
  - `_HomeHeader` adjusted to `EdgeInsets.fromLTRB(20, 0, 18, 0)` so the top-right `40×40` button sits flush with the `20px` right margin (removing the extra `2px` offset from the `44×44` tap box), and Explore header icon buttons gained `ExpandedTapArea.toTarget(size: 38)` without changing their `20px` flush right alignment.
  - `queries.dart` now breaks `topRated`/`reviewed` richness ties by `hallLevel` descending before date, preventing `FWA Rising Dawn (TH10–TH15)` from crowding out higher-TH showcases.
- **Release APK size optimization** (prior fat universal APK was **55 MB** — 19.2 MB `x86_64`, 17.9 MB `arm64-v8a`, 15.9 MB `armeabi-v7a`, 1.5 MB everything else):
  - Enabled R8 `isMinifyEnabled = true`, `isShrinkResources = true`, `proguard-rules.pro`, `androidResources.localeFilters += "en"`, and `packaging.resources.excludes`.
  - Updated `.github/workflows/fortiq-ci.yml` to build obfuscated, symbol-split ARM-only `app-release.apk` (dropping `x86_64`) **plus** per-ABI `app-arm64-v8a-release.apk` and `app-armeabi-v7a-release.apk` splits; updated `.github/scripts/verify_apk.py` to accept any `lib/<abi>/libflutter.so`.
- **Top CoC base site research & catalogue expansion (`5,373 → 5,599` validated bases)**:
  - Researched top sites: `clashchamps.com` and `clashcodes.com` return HTTP 403 (respected, not bypassed); `cocbases.com`, `clashofclanslayouts.org`, and `clashofclans-layouts.com` serve public pages with official `link.clashofclans.com` OpenLayout links and HTTPS WebP/JPG images plus native lightweight thumbnails.
  - Added `tool/fetch_top_sites.py` and extended `tool/build_catalogue.py` for repeatable `--extra <source_id>=<path>`. Collected **+226 net-new verified layouts**: `cocbases` (+104), `clashofclanslayouts` (+114, incl. +20 real Builder Hall layouts), `clashofclans-layouts` (+8).
  - Total: **5,599 bases** across **5 attributed sources** (`5,428` Home Village TH4–TH19 with **263 TH19** layouts, **171 Builder Base** BH4–BH10, `5,593` lighter thumbnails). BH3 still has no official `OpenLayout` link (only `OpenGlobalChat` on `.org`). All 24 sampled live image/thumbnail HEAD checks returned HTTP 200.

### Maintenance update — 2026-12-22 (catalogue refresh, motion system, UI/feature polish)

- **Catalogue refreshed to 5,373 validated bases** (`assets/data/cleared_catalogue.json`):
  5,162 `clash-bases` (upstream unchanged at `83784bf7`) + 211 BaseMelon
  (+28 new **Town Hall 19** layouts, now **60 TH19** total; **5,222 Home Village**
  TH4–TH19, **151 Builder Base** BH4–BH10, 5,367 lighter thumbnails). Verified
  all newly added `sm_crop.jpg` URLs (10/10 HTTP 200) and `verify_apk.py` checks
  (`(5373, 2)`, 56 intelligence entries, `(22, 49, 6)` Clan Castle table).
- **Motion & shared components**: added `lib/core/widgets/fortiq_motion.dart`
  (`FortiqMotion`, `FortiqPressable`, timer-free `Interval`-based `FortiqEntrance`,
  `FortiqShimmer`, `FortiqAnimatedCounter`, `fortiqPageRoute`), respecting
  `MediaQuery.disableAnimationsOf(context)`. Upgraded buttons, badges
  (including spring-pop `HeartButton`), chips (borders in `foregroundDecoration`
  preserving exact 34px/38px/56×36px visuals), frosted `AppBottomNav` with
  sliding pill & Collections count badge, shimmer preview placeholders,
  expanding section dots, and `CatalogueLoading` skeleton.
- **Taxonomy, search & state**: added `SavedCollection` model, explicit
  `Progress`/`Fun`/`Anti Air`/`Anti Everything` category mapping, `LayoutSlot`,
  new sorts (`reviewed`, `hallHigh`, `nameAsc`), multi-token search with
  richness tie-breaking, and persisted custom collections, notes, recently
  viewed (max 30), and recent searches (max 8).
- **Screens & new tools**: added `ClanCastleGuideScreen` (TH1–TH19 capacities,
  presets, deployment rules) and `CompareBasesScreen` (side-by-side diff of 2
  bases). Upgraded Home (pull-to-refresh, time-aware greeting + stat pills,
  full TH/BH strip, Clan Castle banner), Explore (Grid/List toggle, active
  filter pills, animated counter, scroll-to-top FAB, recent searches), Filters
  (slot/source/reviewed filters, tappable toggle rows, live `Show X Results`
  count), Base Detail (Hero parallax, frosted bar, folder/note/compare strip,
  editable notes, tappable tags, copy checkmark, similar carousel), Collections
  (folders, recent scope, link-pack export, compare tray), Import (live link
  validation + real image preview), Splash, Onboarding (swipeable `PageView`,
  light-mode `textOnImage` fix on Featured card + front onboarding card), and
  Settings (catalogue breakdown + Clan Castle guide + clear history).
- **Verification**: `flutter analyze --no-fatal-infos` exits 0 (**0 errors,
  0 warnings, 118 infos**). All **316 non-golden tests** pass (including new
  `test/enhancements_test.dart`; `test/goldens_test.dart` remains a Windows
  baseline check and mismatches Linux font/raster metrics). Temporary visual
  audit renders were inspected in dark & light themes and removed before wrap-up.

### Maintenance update — 2026-11-26

- Native splash/logo/launcher work is complete and reviewed: 125 tests passed
  at that checkpoint, analyzer had 0 errors/0 warnings, and the Android 12 crest
  scale matches Flutter. Physical cold-start visuals remain unverified.
- SharedPreferences onboarding persistence is complete and reviewed: 142 tests
  passed, analyzer had 0 errors/0 warnings, and completion is read on cold start.
  The user confirmed on the physical device that onboarding no longer reappears
  after relaunch.
- Profile/fake Community removal and persistent favourites are complete and
  reviewed. Production navigation is Home / Explore / Collections; favourites
  persist through `shared_preferences` and stale IDs remain removable.
- The rights-gated catalogue mapper is complete and reviewed. Production uses
  `ClashBasesCatalogRepository`, preserves source metadata, detects only
  documented HV/WB payloads, and rejects unsupported schemas/duplicates.
  Sample data is injected only by tests.
- Historically the app shipped an empty cleared dataset because zero sources
  were cleared. That changed on 2026-11-27: see the maintenance update below.
- Final Task 4 verification: `flutter analyze --no-fatal-infos` exited 0 with
  0 errors/0 warnings; `flutter test --reporter expanded` passed 167 tests,
  including 19 rights-gated catalogue tests and all nine golden comparisons.
- The updater design is approved and published on the public repository.
- Overnight completion added real cached/local previews, compact error states,
  official-link recovery, evidence-based taxonomy, hall-scoped Home feeds,
  direct Collections unsave, loading feedback, and lawful user-owned imports.
- Production now uses `CompositeBaseRepository`: rights-cleared remote records
  plus private user imports.
- The GitHub Releases updater is implemented with stable-release parsing,
  semantic/build comparison, HTTPS host allowlists, real streamed progress,
  cancellation, byte-count/SHA-256 verification, cache reuse, installer handoff,
  and a detailed dark/gold update page. It never claims installation completed.
- CI builds and verifies APKs on Linux; platform-sensitive goldens remain a
  Windows-only gate. Tagged stable publication is gated by the repository
  variable `PUBLIC_RELEASE_APPROVED=true` after rights review.

### Maintenance update — 2026-11-27

> Superseded by the second-pass update below: the catalogue now ships 5,345
> records, and the Builder Base section no longer lists Home Village war bases.

- Fixed the empty production catalogue. The advertised catalogue now ships
  **5,162 real bases** (3,065 Home Village TH4–TH18, 2,097 Builder Base
  BH4–BH18) instead of showing “Catalogue unavailable”.
- Added `fortiq/tool/build_catalogue.py`, which validates the MIT-licensed
  upstream export and writes the lossless, versioned
  `assets/data/cleared_catalogue.json`. Validation enforces unique `id`, `link`,
  and `image` values; official `link.clashofclans.com` share URLs; matching
  TH/BH payloads; and HTTPS preview URLs, so the runtime duplicate check cannot
  throw.
- The rights manifest now records `clash-bases` as cleared for both content and
  previews, with the MIT licence, attribution, and unofficial disclosure
  retained. Preview images stay hotlinked from their original public URLs
  rather than being copied into the app.
- Updated the catalogue tests to assert the real packaged catalogue, the
  cleared rights evidence, and an injected empty source for the honest
  unavailable state. `flutter analyze --no-fatal-infos` exits 0 with 0
  errors/0 warnings; the full non-golden suite passes **239 tests**; all nine
  goldens still pass because they inject the sample repository.
- Remaining caveat: preview images are third-party hotlinks, so a host can
  still fail or rate-limit. The app keeps its loading/error/retry states and
  the base record, link, and filters continue to work.

### Maintenance update — 2026-11-27 (second pass: TH19, Builder Base, preview speed)

Three defects reported against the live catalogue are fixed and verified.

1. **Town Hall 19 was missing.** The MIT feed stops at TH18.
   `fortiq/tool/fetch_basemelon.py` collects the TH19 and Builder Hall layouts
   from the public BaseMelon sitemap (polite, one request per second, cached on
   disk). The packaged catalogue now ships **5,345 records** (5,162 from
   `clash-bases` + 183 from BaseMelon), including **32 Town Hall 19 layouts**.
   BaseMelon is recorded as a second cleared source in
   `assets/data/catalogue_rights.json` (metadata + official links only,
   previews hotlinked, project-owner approval retained).
2. **The Builder Base section showed Home Village bases.** The upstream `WB`
   OpenLayout marker is a *home-village war base*, but it was mapped to
   `Village.builder`, so the Builder tab listed 2,097 war bases labelled
   "BH 4–BH 18". The mapper now reads `HV`/`WB` → Home Village and
   `BB`/`BB2` → Builder Base, taking the Builder Hall level from the `BB2`
   payload number. The catalogue now contains **151 real Builder Hall layouts**
   (BH4=22, BH5=24, BH6=15, BH7=33, BH8=13, BH9=18, BH10=26) and **5,194 Home
   Village** layouts (TH4–TH19), with 0 unknown-village records.
   *Known gap:* **Builder Hall 3 has no official share links in any cleared
   source** — BaseMelon, bases-coc and clashbases.com publish BH3 preview
   images but no `link.clashofclans.com` OpenLayout URL. Because Fortiq only
   ships layouts that can be opened in the game, BH3 now shows an explicit
   "No Builder Hall 3 layouts yet" state instead of another hall's layouts.
   The Builder feed is strictly scoped to the selected Builder Hall.
3. **Previews loaded too slowly.** Every record now carries a `thumbnail`
   rendition: the source host's own smaller file where one exists
   (`-400w.webp`, `sm_crop.jpg`, `?width=400`, imgur `m.jpg`,
   `-300x300.webp`), and the public weserv.nl resizer for the hosts that
   publish one multi-megabyte original and no rendition (47 GitHub PNGs at
   ~3.5 MB and 20 oneclash `/layout/` previews → ~20 KB each). Grid cards load
   the rendition, decode it at the painted size (`memCacheWidth`) and skip the
   fade-in; the detail view still uses the full preview and a failed rendition
   falls back to it automatically. 5,339 of 5,345 records have a smaller
   rendition; the 6 archived Shopify previews keep their original URL because
   that host answers 502 for `_400x400` and 404 for the proxy request.

### Final verification evidence — 2026-11-27 (second pass)

- `python tool/build_catalogue.py --source ..\clash-bases\bases.json --extra
  tool\data\basemelon_bases.json --out assets\data\cleared_catalogue.json`:
  wrote **5,345 records** (3,017,843 bytes); 5,194 Home Village, 151 Builder
  Base, 0 unknown; payload markers 3,079 `HV` / 2,115 `WB` / 151 `BB2`.
- `python tool/probe_catalogue.py` reproduces the same runtime summary from
  the packaged asset.
- `python tool/verify_thumbnails.py --catalogue assets/data/cleared_catalogue.json
  --per-host 3`: every sampled rendition resolves and is smaller than the full
  preview (oneclash ~26 KB, BaseMelon ~64 KB, bases-coc ~25 KB, imgur ~18 KB,
  blueprintcoc ~56 KB, Shopify ~47 KB).
- All **67** proxy-routed renditions verified live: HTTP 200, average
  **20.6 KB**, maximum **33.6 KB**.
- `flutter analyze --no-fatal-infos`: exit 0, **0 errors, 0 warnings**.
- `flutter test` (every non-golden suite): exit 0, **246 tests passed**,
  including the new Builder-Hall scoping, Builder empty-state, thumbnail
  fallback, and packaged-thumbnail assertions. The nine goldens were
  re-captured for the TH19 hall strip and pass; a pixel comparison against the
  previous captures (`tool/compare_goldens.py`) shows the only change is the
  hall-chip row (y 185–222, x 66–377) — the other seven screens are
  byte-identical.
- `verify_apk.py` additionally fails the build if a packaged record has no
  HTTPS thumbnail or if a multi-megabyte preview is packaged without a
  lightweight rendition.

### CI and device-test build — 2026-11-27 (second pass)

- GitHub Actions run **45997481648** (commit `4277af9`, branch `main`) passed
  every step: analyze, tests, debug APK build, APK rights/integrity
  verification, SHA-256, and artifact upload.
- The downloaded artifact was re-verified locally with
  `.github/scripts/verify_apk.py`: **catalogue_bases=5345**,
  **cleared_sources=2**, `catalogue_thumbnails=verified`,
  `rights_uncleared_catalogue=absent`.
- Private test build published:
  <https://github.com/mir-majid01/fortiq-test-builds/releases/tag/v0.1.3-test7>
  — `app-debug.apk`, **170,508,560 bytes**, SHA-256
  `71b819c84614e594f15aed7b198e159f9c9426191b2a67e87398a1cbe8279ed3`
  (GitHub's asset digest matches the locally computed checksum). The release
  also ships `app-debug.apk.sha256` referencing the asset name so the download
  can be checked with `sha256sum -c`.
- Sideload only; debug-signed; not a public release.
- **Manual device verification (2026-11-27, user-confirmed):** the user
  installed and exercised this build on a physical device and confirmed that
  the three second-pass changes work correctly — Town Hall 19 layouts appear,
  the Builder Base section shows real Builder Hall layouts (never Home Village
  bases), and previews load quickly. The connected-device item below is
  therefore closed for this build.
- `main` after the follow-up documentation commits (`0c431f2`) is also CI-green:
  run **45999143254** passed analyze, tests, build, and APK verification. The
  follow-up commits touch documentation and one test-file line break only, so
  the published APK corresponds to the same application sources.

### Feature pass — 2026-12-02: Base Intelligence, Defending Clan Castle, Settings

Three additions landed on top of the existing app. Nothing was removed: the
catalogue, favourites, Collections, Explore filters, importer and updater all
behave exactly as before, the bottom navigation is still Home / Explore /
Collections, and no Profile tab was reintroduced.

#### 1. Theme foundation (prerequisite for Settings)

The palette and typography moved from static classes to context-driven theme
extensions so a theme change repaints every screen at once:

| File | What it holds |
|---|---|
| `lib/app/theme/app_palette.dart` | `FortiqPalette`, `AppAccent`, `FortiqPaletteExtension`, `context.palette` |
| `lib/app/theme/app_typography.dart` | `FortiqTypography`, `FortiqTypographyExtension`, `context.typography` |
| `lib/app/theme/app_theme.dart` | `buildFortiqTheme({brightness, accent, density})`, `fortiqSystemUiFor(brightness)` |
| `lib/app/theme/app_spacing.dart` | `FortiqSpacing`, `context.spacing` (0.8 scale in compact) |

`lib/app/theme/app_colors.dart` was deleted and all 26 files that referenced
it were migrated (184 colour and 116 typography references). The dark palette
is pixel-identical to the approved design, and the light palette is a separate
design (background `#F3F5F8`, white surfaces, text `#13161B` / `#59616D`,
gold accent `#8A6212`, jade `#1F6B4B`, azure `#245C9E`) — not an inverted dark
screen. Accents available: gold, jade, azure.

`tool/gen_theme_contract.py` generates `test/theme_contract_test.dart`, which
locks 35 colour tokens and 42 text styles so a future refactor cannot silently
move a value. The approved pre-refactor source it reads is frozen in
`tool/fixtures/pre-refactor-theme/` (as `.txt`, so the analyzer never sees a
second copy of the deleted classes), and
`tool/freeze_pre_refactor_theme.py` refreshes it from git history. The
generator therefore runs from a clean checkout with no private path.

A light-theme audit after the migration found exactly two colours that were
still hardcoded and would have broken on a white surface: the Home hairline
border (`0x0DFFFFFF`) and the default icon colour (`0xFFF2F4F7`). The border is
now the `borderHairline` token — the exact same value in dark mode, a visible
dark hairline in light mode — and an icon without an explicit colour now
resolves to `context.palette.textPrimary` through
`FortiqIcon.resolveColor(context, color)`. Both are locked by tests.

#### 2. Base Intelligence

`lib/data/models/base_intelligence.dart` +
`lib/data/intelligence/base_intelligence_builder.dart` +
`lib/data/intelligence/intelligence_repository.dart` +
`assets/data/base_intelligence.json` (56 curated entries, dataset version
`2026-11-27`).

The builder merges evidence in strict priority order: **source metadata →
creator-supplied → reviewed editorial → unavailable**. Fields that no source
supports are `null` and render as "Unavailable"; Fortiq never invents a trap,
Tesla, coverage or anti-attack claim.

The curated dataset is stored separately from the upstream catalogue and joined
by stable base ID, so a catalogue refresh can never overwrite it.

Facts for the current catalogue (5,345 bases):

- **56 bases carry reviewed intelligence**: 9 Farm War Alliance "Rising Dawn"
  layouts (TH10–TH18) and 47 community layouts whose creator published a
  defensive composition in the upstream description.
- Every one of the 56 has a design explanation and the verification status
  "Fortiq reviewed"; 47 carry strengths; 9 carry an intended use
  (War / Farming); 0 carry invented defensive-priority or resisted-strategy
  claims, because the upstream tag vocabulary does not support them.
- A further **165 catalogue bases** carry a specific upstream tag
  (`anti-2-star` 56, `anti-3-star` 58, `anti-everything` 56 — no overlap with
  the 56 curated entries), so the builder derives a real defensive priority and
  resisted strategy for them. Every other base shows "Unavailable" for the
  unsupported fields rather than a generic answer.

The panel is rendered by
`lib/features/base_detail/widgets/base_intelligence_section.dart` inside the
existing expandable-section component, between the verified/community line and
the fixed bottom bar.

#### 3. Defending Clan Castle

`lib/data/models/clan_castle_defence.dart` +
`lib/data/clan_castle/clan_castle_dataset.dart` +
`assets/data/clan_castle_defence.json` (dataset version `2026-12-03`) +
`lib/core/widgets/troop_glyph.dart` +
`lib/features/base_detail/widgets/clan_castle_section.dart`.

The dataset holds 55 roster entries (49 standard troops and 6 heroes), 19
verified Town Hall capacities, 5 attributed sources and **22 compositions**:

- **20 source-published** — troop counts exactly as published by the
  Winter1203, VexMania and Micah Martins community guides, including the
  TH6 guide composition that underfills the Clan Castle (15 of 20 housing
  spaces), which Fortiq preserves as written rather than "correcting".
- **2 Fortiq-inferred** — TH15 and TH17 pairings that Fortiq derived from the
  published capacity and housing costs. They are labelled "Inferred", never
  "Published".

Rules the code enforces: the housing total is computed from the roster and
never exceeds the verified capacity for that Town Hall; unknown values are
`null`, never `0`; heroes use a Hero Banner and occupy no housing space; no
composition claims a game version, because no authoritative static
game-version catalogue exists. Town Halls 1–2, 14, 16, 18 and 19 have **no**
attributable composition and therefore show the exact empty-state string:

> No verified defensive Clan Castle composition has been added for this base yet.

The panel also states plainly that a Clash of Clans share link does not carry
the defending troops, so the published presets are never presented as a
reading of this particular layout's Clan Castle.

The Clan Castle **level** and the housing capacity are both published per
Town Hall by the Clash of Clans Wiki Clan Castle statistics table (permanent
revision 626623). The level is the one the Town Hall *unlocks*, so Town Hall
5 has a level 2 Clan Castle and Town Hall 18 a level 14 one. See
"Research pass — 2026-12-03" below for the correction that was needed.

Troop icons are original geometric glyphs painted from the app palette.
Fortiq does not bundle or hotlink any third-party troop artwork.

#### 4. Settings

Reachable from the gear in the Home header (key `home-settings`, semantics
label "Open settings"). The bottom navigation is unchanged and no Profile tab
exists (`home-profile` / "Open profile" stay absent).

| Section | What it offers |
|---|---|
| Appearance | Theme (Dark / Light / System), accent colour (gold / jade / azure), density (comfortable / compact), reduced motion |
| Catalogue & sync | Current source, base count, last successful sync, sync status, network state, preview-cache and temporary-file sizes, refresh catalogue, clear cached images, clear temporary files (both with confirmation) |
| App behaviour | Haptics, confirm before opening external links, preview image quality (Automatic / Reduced / Full), default Explore sorting, default village, restore defaults |
| About Fortiq | Version, build, developer, credits, licences, legal notices |

Everything is persisted under `fortiq.settings.v1` in `LocalStore` and applied
through the single `ValueListenableBuilder<AppSettings>` in `FortiqApp`, so one
change repaints the shell, the bottom navigation, dialogs and bottom sheets at
once. No notification controls are shown because the app has no notification
service.

"Refresh catalogue" is honest about what it does: it re-reads the **bundled**
rights-cleared snapshot and rebuilds the local index. The sync timestamp only
advances when the read succeeded, and a failure leaves the previous data in
place with an explicit error.

Cache clearing never touches favourites, collections or imported previews.
"Clear cached images" deletes the `flutter_cache_manager` image files;
"Clear temporary files" deletes Fortiq's working files and superseded update
downloads but keeps a verified, install-ready APK.

`lib/features/settings/about_screen.dart` credits the developer
(`mir-majid01`), links to <https://github.com/mir-majid01> and to the public
repository <https://github.com/mir-majid01/fortiq>, lists every open-source
package with its licence, keeps the developer credit separate from the
upstream catalogue authors, and repeats the unofficial fan-content /
no-affiliation disclosure. The five Clan Castle dataset sources are recorded in
`assets/data/catalogue_rights.json` under the new `datasetSources` section and
acknowledged in About. "Report an issue" opens the real tracker at
<https://github.com/mir-majid01/fortiq/issues>, so an incorrect listing has a
destination that actually exists.

#### 5. Verification

- `flutter analyze --no-fatal-infos`: **0 errors, 0 warnings** (113 info-level
  diagnostics only: the pre-existing `package:flutter/material.dart`
  deprecation notes and style hints).
- New tests: `test/base_intelligence_test.dart` (8),
  `test/clan_castle_test.dart` (10), `test/settings_test.dart` (25) and the
  permanent `test/theme_contract_test.dart` (4).
- Full `flutter test`: **294 tests green**, including the golden captures.
  The goldens were re-captured because the Home header now carries the
  Settings gear and the Detail screen now carries the two new sections;
  every other capture is unchanged.
- `flutter build apk --debug`: succeeds; the APK is verified by
  `.github/scripts/verify_apk.py`, which now also requires the packaged
  `assets/data/base_intelligence.json` and `assets/data/clan_castle_defence.json`
  and re-checks the intelligence entries and every Clan Castle housing total
  against the verified capacities. The local debug APK is
  **170,755,546 bytes**, SHA-256
  `7eaa033515488253a070caedbfab98b59b9881f33d845fa59aa1bf30f5fabd82`
  (5,345 catalogue bases · 2 cleared sources · 56 curated intelligence entries
  · 22 Clan Castle compositions · 49 standard troops · 6 heroes).
  Note for local builds on a small machine: `android/gradle.properties` asks
  for an 8 GB heap, which kills the Gradle daemon on a 4 GB machine. Build
  with `GRADLE_OPTS='-Dorg.gradle.jvmargs=-Xmx1100m -Dorg.gradle.daemon=false
  -Dkotlin.daemon.jvm.options=-Xmx512m'` instead.
  Note for local builds on any machine: an **incremental** Gradle build
  inserts about 33 MB of extra zip padding between the Kotlin metadata
  entries, so the same source yields a ~204 MB APK instead of the canonical
  ~170.8 MB one. The content is identical — the same 601 entries with the
  same compressed sizes — and both pass `verify_apk.py`, but the canonical
  figure only comes out of a clean build. Run `flutter clean` before a build
  whose size is going to be published or compared.
- Published: commit `bb3a636` on `main`, CI run
  [47102386354](https://github.com/mir-majid01/fortiq/actions/runs/47102386354)
  green — analyze, tests, debug APK build, APK rights and integrity
  verification, SHA-256 and the artifact upload all succeeded.

#### 6. Two defects found and fixed while verifying this pass

1. **The catalogue load waited on the preference store.** `AppState.load()`
   awaited the catalogue-sync timestamp write, so a slow or unavailable
   `SharedPreferences` held the whole catalogue behind the loading spinner.
   The in-memory timestamp is now published immediately and the disk write is
   best-effort in the background — the first screenful of bases never waits
   on a preference write.
2. **Restoring the stored preferences undid an in-session choice.** The
   restore path re-applied the stored *default* village and sort, so a lazy
   restore (triggered by the first favourite edit) threw the user back to the
   default village and broke the memoised Builder feeds. Defaults now reach
   the live session only when they actually changed, and never after the user
   has already picked a village, a hall or a sort in that session.

The five test files that drive the app state without a preference mock
(`detail_screen_test.dart`, `explore_controls_test.dart`,
`home_controls_test.dart`, `filters_sheet_test.dart`, `goldens_test.dart`)
now call `SharedPreferences.setMockInitialValues({})` like every other suite.

One behaviour changed for the better while wiring this up: the curated
datasets now load **behind** the catalogue instead of inside it. A slow or
unreadable packaged asset can therefore no longer hold the catalogue behind a
loading spinner; the detail screen fills in when the data arrives.

#### 7. Research pass — 2026-12-03: Obscura verification and three corrections

The `h4ckf0r0day/obscura` stealth browser was installed (official Windows
prebuilt release `v0.2.8`, SHA-256 verified against the release
`SHA256SUMS`) and used to re-check every external claim the app makes. It
surfaced three real defects, all now fixed.

**Defect 1 — the Clan Castle level was wrong for Town Halls 5–18.**
`tool/build_clan_castle_dataset.py` assumed `level = TH - 1` with clamping.
The Clan Castle level is the level the Town Hall *unlocks*, so Town Hall 5
still has a level 2 Clan Castle, Town Hall 7 a level 3 one and Town Hall 18 a
level 14 one. The table was rebuilt from the Clash of Clans Wiki Clan Castle
statistics table, permanent revision **626623** (2026-11-19), whose "Town Hall
Level Required" column was cross-checked against the page text: a level 11
Clan Castle is the one available at Town Hall 15, and a level 13 Clan Castle
the one available at Town Hall 17. All 19 **housing capacities were already
correct** and are unchanged, so no composition's capacity validation moved.
Because the old levels were always too high, the wrong values also pushed the
siege-machine thresholds forward: the app would have allowed a siege machine
from Town Hall 8 instead of the published Town Hall 10.

**Defect 2 — the deployment order was described as random.** The panel said
troops with the same housing cost are "chosen at random". The wiki's
Deployment Order section states that the order is set by three criteria:
lowest housing space first, then an internal ID for equal-cost troops — so a
troop added to the game earlier leaves first — then lowest level first for
the same troop. The copy now says exactly that, and the two dead Supercell
citations were replaced. The note also no longer claims to be "Official",
because the surviving source is the community wiki, and it now states the
Guard/Sleep rule the wiki states: Guard Mode makes the housed troops defend
the village, Sleep Mode keeps them safe.

**Defect 3 — two attribution URLs returned 404.** Both pinned Supercell
blog posts (`.../2023/01/10/clan-castle-troops-and-spells/` and
`.../2019/05/08/heroes-and-pets/`) now return "Page not found"; five
URL-shape variants were tried and all 404. They are replaced by
revision-pinned wiki pages: the Clan Castle page (626623) for the level,
capacity, deployment-order, Guard/Sleep and troop-cost facts, and the
Hero Hall page (626892, 2026-11-27) for the Hero Slot/Hero Banner rule. The
Hero Banner claim was also rewritten to match what the page actually
documents — the Hero Hall grants one Hero Slot at Town Hall 4 and one more at
Town Halls 9, 11 and 13, so a village holds four Hero Slots, and a defending
Hero Slot takes the form of a Hero Banner from Town Hall 7 — instead of
asserting a Clan-Castle-specific limit the page does not state.

The behaviour note also moved out of the "has compositions" branch, so a
Town Hall with a verified Clan Castle but no attributable preset still
explains the capacity, the deployment order and the hero rule instead of
showing an empty state with no context.

The Ruin Witch's eligibility note now cites the wiki's own advice ("the player
should never use the Ruin Witch in the Clan Castle") instead of Fortiq's
unverified opinion, and its `limited` status is unchanged.

**Research that confirmed the app is right.** Obscura rendered the BaseMelon
base pages with JavaScript; the raw HTML contains **zero** matches for
`creator|builder|designer|author|Created by|Designed by|uploaded by`, so
"Source unavailable" for all 183 BaseMelon records is factually correct
rather than a tooling gap. The upstream `nschmeller/clash-bases` repository is
unchanged (`bases.json` SHA-256 `BC2E21…`), so the packaged catalogue and the
56 curated intelligence entries are still accurate. Obscura could not reach
`clashofclans.fandom.com` at all — the Cloudflare challenge never completes
and no cookie is set, so the wiki research ran through the harness's own
fetch instead.

**A fact the catalogue was throwing away.** The BaseMelon fetcher captures the
page each listing was written on, but `tool/build_catalogue.py` dropped it, so
the packaged catalogue had no way to point a reader at the source of a listing
whose creator field is empty. The build now keeps it as `source_url`, the
mapper exposes it as `BaseLayout.sourcePageUrl` (separate from
`sourceUrl`, which keeps the upstream record URL unchanged), and the Detail
screen shows a **View source page** link that honours the "confirm before
opening external links" preference. All 183 BaseMelon listings carry one; a
sample of six was re-checked with Obscura and every one resolved to its own
listing page, with a title that matches the record name. The catalogue grew
from 3,017,843 to 3,033,061 bytes.

**Regression cover.** `test/clan_castle_test.dart` now locks the full
Town Hall → (level, capacity) table, the housing cost of all 49 rostered
troops, the Ruin Witch's status, every source reference and every source URL,
and renders the panel to assert it shows "Level 11" for Town Hall 15 and no
longer claims troops are chosen at random.
`.github/scripts/verify_apk.py` repeats the same capacity/level table and the
live-URL allow-list, and now also fails an APK whose catalogue has dropped
every source page URL, so a bad APK fails CI rather than shipping.

---

#### 8. Release pass — 2026-12-04: the signed release APK now comes from CI

The long-standing blocker was signing. Every CI run built with the Android
debug key that the runner generates on the fly, so each build had a different
signature: a new APK could never install over the previous one, and the
in-app updater could never move a device forward. A stable release key fixes
both problems.

**The key.** A 4096-bit RSA keystore was generated with `keytool` (alias
`fortiq`, 30-year validity, certificate SHA-256
`2179710947E07C10BB0C77DDAE76AF9BB6DDB962DEF31279934E58F44C9C6C78`). It lives
outside the repository at
`C:\Users\HP\AppData\Local\Fortiq\signing\fortiq-release.jks`, with the
passwords in `fortiq-release-signing.txt` beside it. **Back that file up**:
losing the keystore means no future APK can update an installed release. The
same material is held as GitHub Actions secrets on the repository
(`FORTIQ_RELEASE_KEYSTORE_BASE64`, `FORTIQ_RELEASE_STORE_PASSWORD`,
`FORTIQ_RELEASE_KEY_PASSWORD`, `FORTIQ_RELEASE_KEY_ALIAS`), so CI can sign
without anyone handing over a file.

**The build.** `android/app/build.gradle.kts` now reads `android/key.properties`
— gitignored, written by CI from the secrets — and falls back to the debug key
when that file is absent, so a plain checkout still produces a runnable
release APK for `flutter run --release`. CI decodes the keystore, writes the
properties file, runs `flutter build apk --release`, and then puts the result
through the same rights/integrity gate as the debug APK.

**The signature check.** `.github/scripts/verify_release_signature.py` requires
the release certificate to be embedded in the APK and, when `apksigner` is
available, verifies the signature cryptographically and compares the signer
digest with the repository variable `FORTIQ_RELEASE_CERT_SHA256`. An APK
signed with the wrong key fails CI instead of being published.

**The updater.** `UpdateInfo.fromJson` now prefers `app-release.apk` and its
checksum, falls back to `app-debug.apk` for releases that only published the
debug asset, and never selects a release APK whose checksum asset is missing.
The tag therefore attaches both APKs: the signed release build for new
installations and updates, and the debug build for devices still running a
build that predates the release asset.

**The version.** `pubspec.yaml` moves from `0.1.1+2` to `0.2.0+20`. The
updater derives the build number from the `+N` suffix of the release tag, so
the release is tagged `v0.2.0+20`.

**One consequence to know.** The release APK is signed with the release key and
the installed build is signed with the debug key, so the release cannot be
installed over it — Android refuses the signature change. The device needs one
`adb uninstall com.fortiq.fortiq` before the release build is installed. Every
release after that upgrades cleanly.

**The release that was published.** Tag `v0.2.0+20` on commit `cafd107`, CI
run [47347763068](https://github.com/mir-majid01/fortiq/actions/runs/47347763068)
green — the build job and the publish job both succeeded. The GitHub Release
carries `app-release.apk` (56,511,930 bytes), `app-release.apk.sha256`,
`app-debug.apk` (170,688,278 bytes) and `app-debug.apk.sha256`.

The published release APK was downloaded again and checked on this machine:
its SHA-256 matches the published checksum asset
(`219dc219b686d2e6ffae39a03ff9b402f5044b3123444d9ae6bfbb2f22514dd8`),
`verify_apk.py` passes, `apksigner` reports the release certificate, and
`aapt2` reads `versionCode='20' versionName='0.2.0'` for
`com.fortiq.fortiq`. The `releases/latest` payload — the one the in-app
updater reads — is a stable, non-draft release that carries the release APK
and its checksum, so the updater now selects `app-release.apk`.

Two CI defects were found and fixed while shipping it, both in the release
tooling rather than in the app: the signature verifier split the apksigner
output on the first colon and captured the label instead of the digest
(newer build-tools print `Signer #1: certificate SHA-256 digest:`), and the
publish job never checked out the repository, so its re-verification step
could not find the script. Both are fixed and covered by the green run.

---

## 2. Environment (Windows, Git Bash)

```bash
# Flutter is NOT on PATH. Always call it like this:
export PUB_CACHE=/c/flutter-sdk/.pub-cache
/c/flutter-sdk/flutter/bin/flutter.bat <command>
# (run from C:\Users\HP\Desktop\Fortiq\fortiq)
```

- Flutter **3.50.1 stable** (Dart 3.14) at `C:\flutter-sdk\flutter`. Do not
  prepend its `bin` to PATH — that shadows `head`/`sed` in Git Bash.
- Android SDK: `C:\Users\HP\AppData\Local\Android\Sdk` (licenses accepted;
  NDK 28.2.13676358 was auto-installed by Gradle).
- Java: `JAVA_HOME="C:\Program Files\Android\Android Studio\jbr"` (JBR 21) —
  set it for Gradle builds.
- First Gradle build downloads AGP/Gradle — needs network, takes ~5–15 min.
- Headless Chrome (for reference renders):
  `"C:\Program Files\Google\Chrome\Application\chrome.exe"`.
- Serve the reference folder for Chrome: `python -m http.server 8791` inside
  `C:\Users\HP\Desktop\Fortiq\reference` (scripts don't run from `file://`).

**Analyzer note:** Flutter 3.50 deprecates `package:flutter/material.dart` in
favor of `material_ui`. Every file emits an info-level
`deprecated_member_use`. **Leave these** — migrating is a separate decision,
not part of this handover. Current baseline: **0 errors, 0 warnings, 110
infos** (Flutter 3.50 deprecations, prefer-const suggestions, and existing
test/API deprecations). Use `flutter analyze --no-fatal-infos` for a successful
exit while retaining the required zero-error/zero-warning gate.

---

## 3. Architecture

Dependency-light by design: **no state-management or routing packages**.
Runtime dependencies are `flutter_native_splash`, `share_plus`,
`shared_preferences`, `url_launcher`, `cached_network_image`, `image_picker`,
`path_provider`, `dio`, `package_info_plus`, `crypto`, and `flutter_markdown`;
the Android installer uses a native `MethodChannel` plus `FileProvider` rather
than a third-party plugin. Dev dependencies include `flutter_lints` and `image`.
Fonts are bundled TTFs (no google_fonts).

```
fortiq/lib/
  main.dart                      # entry; sets SystemUiOverlayStyle
  app/
    app.dart                     # FortiqApp: splash → onboarding → MainShell (AnimatedSwitcher)
    router.dart                  # MainShell = IndexedStack of 3 tabs
    tabs.dart                    # AppTab constants (home/explore/collections)
    state/app_state.dart         # THE state container (ChangeNotifier) — see §4
    theme/
      app_colors.dart            # every colour token (values lifted from the HTML)
      app_typography.dart        # every TextStyle (Manrope = display, Inter = body)
      app_theme.dart             # ThemeData wiring
  core/
    icons/svg_path.dart          # minimal SVG path parser (M L H V C S Q T A Z, rel/abs)
    icons/fortiq_icons.dart      # all reference stroke icons as path data + FortiqIcon painter
    icons/fortiq_emblem.dart     # the 3-path gold shield logo painter
    widgets/
      state_scope.dart           # InheritedNotifier<AppState> → StateScope.of(context)
      buttons.dart               # PrimaryButton, GhostButton, OverlayIconButton(required label)
      chips.dart                 # PillChip, HallChip, SegmentedToggle, ToggleSwitch
      badges.dart                # HallBadge, HeartButton, PreviewScrim
      app_bottom_nav.dart        # floating pill nav (SafeArea-aware)
      tab_page.dart              # shared TabPage scaffold + nav used by all three tabs
      expanded_tap_area.dart     # NEW — 44×44 hit targets without visual change
      section_header.dart, creator_avatar.dart, game_actions.dart
  features/
    splash/, onboarding/, home/ (+widgets/), explore/ (+widgets/),
    filters/, base_detail/, base_preview/, collections/,
    shared/placeholder_tab.dart
  data/
    models/base_layout.dart      # BaseLayout, Creator, Village(+unknown), source metadata
    models/catalogue_rights.dart # fail-closed per-source redistribution evidence
    models/filters.dart          # ExploreFilters (village is `Village?` now), Freshness, BaseSort
    repositories/base_repository.dart  # interface + composite production provider
    repositories/composite_base_repository.dart # cleared remote + private imports
    repositories/imported_base_store.dart # versioned user-owned metadata/previews
    repositories/queries.dart    # queryBases(): filter + search + sort pipeline
    sources/sample_base_source.dart    # 86 HV + 18 BB test-only placeholder bases
    sources/clash_bases_source.dart    # cleared-catalogue loader + lossless mapper
    sources/open_layout_link.dart      # strict official OpenLayout parser
  features/
    import/import_base_sheet.dart       # user-owned link + preview import
    updates/                           # release service, downloader, controller, UI
```

### Rendering the base previews (critical to understand)

`features/base_preview/base_preview.dart` is a **Dart port of the design's
procedural generator** — the reference draws isometric bases with a seeded
LCG (`st=(seed*7919+12345)%233280; st=(st*9301+49297)%233280; st/233280`),
an iso projection `P(x,y,z)=[50+(x-y)*.66, 53+(x+y)*.66*.5−z]`, 4 themes
(`seed%4`), 6 building palettes, 3 wall rings, 16 trees, and a vignette.
The Dart port is **bit-compatible**: the same seed renders the same art.
Geometry is cached per seed (`PreviewGeometry.forSeed`). Tests assert exact
building/tree counts per seed against a Python replica. **Do not "improve"
the painter — any change breaks fidelity.** `BasePreview` fills its parent;
callers wrap in `ClipRRect`.

---

## 4. State & data flow

`AppState extends ChangeNotifier`, provided by `StateScope`
(`StateScope.of(context)`). Explore results are **memoised**
(`_results` invalidated by `_invalidateResults()` on any query/filter/sort/
data change) — never compute them inside build without the cache.

- **Search**: `AppState.searchController` (a `TextEditingController`) is the
  single source of truth. `setSearch(v)` also dismisses the keyboard;
  `clearSearch()` clears. `searchSuggestions` (names + creators) recomputed
  lazily.
- **Filters**: `AppState.filters` (an `ExploreFilters`). The sheet edits a
  `copy()` draft and commits via `applyFilters(draft)`. Quick chips mutate
  `filters` directly then call `notifyFilterChanged()`.
  **`ExploreFilters.village` is `Village?`** — `null` means *both villages*
  (the Explore "All" chip); `Village.home` is the default/first-paint state.
  `activeGroupCount` drives the Filters-button badge.
- **Home handoff**: `openExploreFromHome({category})` resets filters to the
  Home selection (village + hall level, optional category) and switches to
  the Explore tab. **Home no longer touches search.**
- **Village switching on Home** also swaps the feed: curated design content
  exists only for Home Village; Builder Base uses derived picks
  (`_builderFeed` best-rated, `_builderRecent` newest). Real Home entries are
  derived from the selected hall and ordered by recency; sample/golden curation
  remains unchanged.
- **Favourites**: a persistent `Set<String>` in AppState, restored before edits
  from `LocalStore`; writes are serialized and failures roll back optimistically
  changed state. `CollectionsScreen` renders saved bases and keeps stale IDs
  visible as removable unavailable entries. There is no follow state.
- **Production data source**: `repositoryProvider()` returns
  `CompositeBaseRepository`. Its remote side loads the packaged, attributed
  `clash-bases` catalogue (5,162 records with content and preview redistribution
  cleared in the rights manifest); its local side stores user-initiated
  official-link imports with user-owned previews in app-private storage. The
  bundled sample repository is injected explicitly by reference/golden tests
  only.
- **Deep links**: real catalogue entries carry official
  `link.clashofclans.com` URLs → `GameActions.openInGame` launches via
  `url_launcher`. Sample bases have `gameLink == null` → an honest fallback
  bottom sheet (never fake success). Copy-link uses `Clipboard` + SnackBar;
  share uses `share_plus`.

---

## 5. Design contract (the fidelity rules)

Reference artboard: **390×844** (Home full-scroll artboard is 1500 tall).
Translate HTML → widgets. Never WebView, never screenshots, never redesign.

### Colour tokens (read them from the theme, never inline hex)
`lib/app/theme/app_colors.dart` was removed in the 2026-12-02 theme pass.
Every colour now comes from the active theme through `context.palette`
(`lib/app/theme/app_palette.dart`), so one theme change repaints every
screen, the bottom navigation, dialogs and bottom sheets. The dark palette is
unchanged: background `#0B0D10` · Surface `#11151A` · Card `#171C23` · Gold
`#D6A84F` · Gold-bright (emblem) `#E6BF68` · On-gold text `#14100A` · Text
`#F2F4F7` · Secondary text `#929BA8` · Card-subtle text `#C9CFD8` · On-image
text `#E3E7ED` · Success `#6DAE8B` · Borders white @ .06/.07/.08/.10/.14 ·
Gold washes @ .10/.12/.18 · Nav bg `rgba(23,28,35,.96)` · Scrim `#050607` ·
Segment selected `#1E2530` (Home) / `#252D3A` (sheet) · Inactive chip
`#2A323D` · Badge backdrop `rgba(11,13,16,.8)`. The light palette is a
separate design (background `#F3F5F8`, white surfaces, text `#13161B` /
`#59616D`, gold accent `#8A6212`, jade `#1F6B4B`, azure `#245C9E`).
`tool/gen_theme_contract.py` regenerates `test/theme_contract_test.dart`,
which locks the 35 colour tokens and 42 text styles.

### Typography
**Manrope** (500/600/700/800 bundled) = headings, brand, prominent numbers.
**Inter** (400/500/600/700 bundled) = body, labels. Key styles (all pre-built
in `app_typography.dart`): brand wordmark 32/15/14px w800 with .2–.24em
tracking (optically centre with matching left padding); Explore title 24/800;
greeting 22/800; section titles 17/700 Manrope; card titles 15/600 Inter;
featured title 22/800; detail title 26/800 h1.1; onboarding 30/800 h1.12 +
15/400 h1.55 body; badges 11–12/700 tabular figures (`FontFeature.tabularFigures()`
wherever numbers align, e.g. "TH 17", "86 bases").

### Component geometry that must not drift
- Bottom nav: floating pill, h68, r20, inset 16 horizontal, **28px above
  bottom (or above the safe inset when larger)** — `AppBottomNav` handles
  this; 5 items, 22px icons, 11px labels, 4px active dot under label.
- Featured card h300 r16; trending card w256, image h192 r14; explore grid
  2 columns, gap 12h/14v, preview h166 r14, `childAspectRatio: 166/216`;
  recent rows: 72×72 thumb r10, card r14 bg surface.
- Chips: quick chips h34 r999 px14 13/600; hall chips h38 px14 r10 (sheet:
  56×36 r10); segmented toggles 3px-inset containers, 9px-radius segments.
- Filter sheet: top-rounded 20, bg surface, handle 36×4, groups labelled
  12/600 +1.2 tracking in `#929BA8`, fixed bottom action bar (Reset ghost +
  Show Results gold, both h52 r12), content scrolls, bar pinned.
- Detail: preview 470px full-bleed with 4-stop gradient
  (`rgba(11,13,16,.55)→transparent 20%→transparent 66%→#0B0D10 100%`),
  metadata block starts at y436 (overlaps gradient), zoom button right:20
  top:396, bottom bar = gold Open in Game (h54, flex) + 54×54 copy button.
- Previews always get scrims from `PreviewScrim` with the reference's exact
  stops (featured: .4/0/.5/.94 @ 0/.26/.58/1; trending: transparent→.8 @
  .62/1; onboarding: .3/0/.85 @ 0/.25/1).

### Pro-dev UI rules already established (keep them)
- **Touch targets**: the design uses 30–40px icon buttons. `OverlayIconButton`
  now requires a `label` (a11y) and wraps in `ExpandedTapArea.toTarget`
  (hit area padded to 44×44, visuals unchanged). Keep this pattern for any
  small control.
- **Safe areas**: content lives inside `SafeArea(bottom: false)`; the nav and
  sheet action bars use `SafeArea(top: false, minimum: ...)`. Scrollable
  content must pad its bottom by `TabPage.contentBottomPadding(context)`
  (= nav height + max(system inset, 28) + 24).
- **Keyboard**: tab scaffolds keep default `resizeToAvoidBottomInset: true`
  (search field stays visible); the filter sheet is `isScrollControlled` and
  internally scrollable.
- **Performance**: `const` constructors everywhere, memoised results,
  `RepaintBoundary` + `isComplex` on preview painters, geometry cache,
  list builders with separators, no rebuild storms (AppState notifies once
  per action).
- **A11y**: Semantics labels on all icon-only controls; `Semantics(button:
  true)` on text CTAs; chips/nav items are labelled.
- **Splash/Onboarding sizing**: splash positions are fractional
  (top 37.7% of height, bar at bottom 84); onboarding card stack scales by
  fraction of available space and the page switches to a scroll layout below
  600px height.

---

## 6. Known design inconsistencies and the resolutions taken (do not relitigate)

1. **TH levels per base differ between artboards** (Trending shows Hollow
   Crown TH16/Iron TH16/Ashfall TH15; Explore shows all TH17 under a TH17
   filter). → Canonicalised to **Explore** (all TH17) so the Filters state is
   logically consistent. Trending badges therefore read TH 17.
2. **Preview seeds differ between artboards** (Hollow Crown seed 5 in
   Trending vs seed 12 in Explore; Ashfall 11 vs 15). → One canonical seed
   per base (5, 8, 11). Same art everywhere for a given base.
3. **Featured subtitle**: reference reads "Anti 3 Star · by Kaiden" (the
   secondary tag) → implemented as `categories.last`.
4. **Detail stats "Updated 2d ago"** vs featured "New · 2h ago" for the same
   base → detail transforms `New · X` → `Updated X`.
5. **Explore reference shows only 4 results + 2 skeleton cards** (loading
   placeholders). The app shows the real (86) results; skeletons appear only
   while a source loads.
6. **Onboarding front-card art in the export renders seed 6's theme** (export
   runtime stacking quirk). Markup says front = seed 3 → we follow the markup
   (consistent Obsidian Ring art everywhere), back card = seed 6 at 50%.
7. **Onboarding pages 2–3 are not designed** (canvas says "1 of 3", 3 dots).
   Pages 2–3 exist with placeholder copy in the same voice — flagged in code.
8. **Standalone `BasePreview.dc.html` renders 2× zoomed** — export-runtime
   artifact. In-context usage (cards) is the ground truth and matches our
   painter exactly.
9. **The 1500px Home artboard keeps its fixed nav at the 844px viewport
   position** — an export-layout artifact. The app anchors the nav to the real
   viewport bottom, so `home_full.png` intentionally differs there.
10. **Explore's reference is a static mock** with an active-filter badge, a
    filled first heart, four results, and two skeleton cards. The app ships
    functional default state (no active badge, unfilled hearts, real results);
    skeletons appear only while loading.

---

## 7. CURRENT STATE — completed implementation

The §7.2 compile migration and the subsequent interaction/UI refactor are
complete. The app builds against the shared `AppState`/`TabPage` architecture;
the approved procedural painter and reference artboards were not modified.

### 7.1 State, navigation, and data
- `AppState` owns the shared search controller, memoised Explore results,
  village/hall invariants, filters, persistent favourites, three-tab selection,
  and disposal-safe catalogue loading with retry.
- `MainShell` retains Home / Explore / Collections in an `IndexedStack`; every
  tab uses `TabPage`, route-local `ScaffoldMessenger`, keyboard resizing,
  safe-area padding, and bottom-nav clearance.
- Home category/View-all handoffs open scoped Explore results without resetting
  shared search. Explore All/Home/Builder, TH/BH, category, sort, badge, and
  filter-draft behavior are covered by end-to-end tests.
- Production uses the packaged real catalogue: **5,345 credited records**
  (5,162 from the MIT-licensed `clash-bases` export + 183 from BaseMelon) are
  rights-cleared in the manifest and mapped losslessly. That is 5,194 Home
  Village layouts (TH4–TH19) and 151 Builder Base layouts (BH4–BH10); no
  record resolves to an unknown village. Sample data remains test-only and
  every generated entry is marked `isSample: true`.

### 7.2 Interactions, accessibility, and responsive behavior
- All icon controls have descriptive semantics and 44×44 hit targets without
  changing their approved visual dimensions. Chips, segmented tabs, switches,
  cards, recent rows, filters, and Detail actions have isolated state semantics.
- Copy/share/open-game actions report success, dismissal, unavailability, or
  the honest sample-link fallback exactly once. Share uses the invoking render
  box origin; copy uses the clipboard.
- Detail supports nullable real-catalogue stats, explicit source attribution,
  save state, fixed actions, and preview zoom. Missing style metadata does not
  render an empty chip. Filters support draft/reset/apply, a named close control,
  safe-area footer, and one whole-row verified switch.
- Default 390×844 geometry is preserved. Narrow widths and large text adapt the
  bottom nav, Explore toolbar, Detail CTA, Filters verified row, and segmented
  controls; segmented controls scroll only when scaled labels cannot fit.
- Filters uses the documented sheet segment color (`#252D3A`), compact group
  spacing, and a pinned 52px action row so all controls are visible at the
  reference artboard size while remaining scrollable at larger text sizes.

### 7.3 Verification coverage
- 14 end-to-end flow tests cover navigation, retained state, search handoff,
  filters, favourites, fallbacks, copy/share, zoom, retry, and disposal.
- Dedicated control, Detail, Home, Explore, Filters, secondary-tab, SVG, state,
  and golden tests cover semantics, touch edges, safe areas, and empty/error
  states.
- Five responsive tests cover 320px/2× text, landscape, short onboarding,
  compact Detail actions, and compact Filters.
- New suites for the 2026-12-02 feature pass:
  `test/base_intelligence_test.dart` (8 tests: evidence priority, unknown
  handling, no invented claims),
  `test/clan_castle_test.dart` (10 tests: housing maths, capacity limits,
  published-versus-inferred labelling, empty halls, hero handling),
  `test/settings_test.dart` (23 tests: model, persistence, theme modes,
  accent, density, reduced motion, every Settings section, the Home gear and
  the About links) and the generated `test/theme_contract_test.dart`
  (3 tests locking 35 colour tokens and 42 text styles).

---

## 8. Verification workflow (run in this order)

```bash
cd /c/Users/HP/Desktop/Fortiq/fortiq
export PUB_CACHE=/c/flutter-sdk/.pub-cache
FLUTTER=/c/flutter-sdk/flutter/bin/flutter.bat

# 1. Static analysis — must be 0 errors / 0 warnings (deprecation infos OK)
$FLUTTER analyze --no-fatal-infos

# 2. Tests — 290 green: preview/data/query/SVG/state tests, widget controls,
#    end-to-end flows, rights-gated catalogue, responsive/safe-area cases,
#    the Base Intelligence / Clan Castle / Settings suites, and the golden
#    captures
$FLUTTER test

# 3. Re-capture Flutter renders for visual comparison
$FLUTTER test test/goldens_test.dart --update-goldens   # → test/goldens/*.png
```

Visual comparison protocol (do not skip):
1. Reference renders already exist in `C:\Users\HP\Desktop\Fortiq\shots\`
   (`ref_Splash/Onboarding/Main/Explore/Filters/Detail/BasePreview.png`).
   If missing, serve `reference/` on `:8791` and capture with headless Chrome:
   `chrome --headless=new --disable-gpu --hide-scrollbars
   --force-device-scale-factor=1 --window-size=390,844 --virtual-time-budget=5000
   --screenshot=<out.png> http://localhost:8791/<Artboard>.dc.html`
2. Read each pair of PNGs and diff: composition, spacing, typography,
   colours, radii, badge/chip geometry, nav placement, sheet layout, preview
   proportions. Fix mismatches in the Flutter code (never by editing the
   reference), then re-run steps 1–3.

### Final verification evidence — 2026-11-27 (real catalogue enabled, first pass)

> Historical checkpoint. The current numbers are in the second-pass evidence
> above: 5,345 records, 5,194 Home Village, 151 Builder Base, plus the
> thumbnail renditions.

- `python tool/build_catalogue.py --source ..\clash-bases\bases.json --out
  assets\data\cleared_catalogue.json`: wrote **5,162 records** (2,505,588
  bytes). Every record passed validation: unique `id`/`link`/`image`, official
  `link.clashofclans.com` URL, matching TH/BH payload, and HTTPS preview URL.
- Composition: 3,065 Home Village (TH4–TH18) and 2,097 Builder Base
  (BH4–BH18); types War 2,117, Farm 1,015, Trophy 760, Home Village 497,
  Progress 380, Hybrid 274, Fun 119.
- `flutter analyze --no-fatal-infos`: exit 0, **0 errors, 0 warnings**.
- `flutter test` (every non-golden suite): exit 0, **239 tests passed**.
  Goldens are unchanged because they inject `SampleBaseRepository`.
- `catalogue_rights.json` now clears `clash-bases` for content and previews,
  with the MIT licence text, attribution, and unofficial disclosure retained.
- Preview hosts sampled live on 2026-11-27 and returned HTTP 200 images:
  `media.oneclash.com`, `img.basemelon.com`, `raw.githubusercontent.com`,
  `bases-coc.com`, `blueprintcoc.com`, `i.imgur.com`, `cdn.shopify.com`.
  Images remain hotlinked from the original public URLs.
- Runtime probe against the packaged asset: **5,162** loaded bases, **207**
  Home Village TH16 entries for the default feed, **2,097** Builder Base
  entries, **0** unknown-village entries, a real featured base, and
  `catalogueUnavailable == false`.
- GitHub Actions run
  <https://github.com/mir-majid01/fortiq/actions/runs/45966907616> passed
  analysis, every non-golden test, the Android build, and APK verification.
- CI APK: **170,460,516 bytes**, SHA-256
  `51f2088356b1771e03874cdd27ea5041304eb632b56b1397ccc445a6b1314542`.
  Local revalidation reports `catalogue_bases=5162`, `cleared_sources=1`, and
  no `clash_bases_catalog.json`.
- `verify_apk.py` now fails the build if the packaged catalogue is empty, has
  duplicate IDs, or contains a record from an uncleared source, so the original
  “Catalogue unavailable” regression cannot ship again.
- Private test build 6 was uploaded from CI run 45967950573 and verified through
  the GitHub Releases API: **170,460,516 bytes**, SHA-256
  `55c13b79121b1c011dbc6aa16f28620aa0544e6426ca67ddebd35cca228b01df`,
  <https://github.com/mir-majid01/fortiq-test-builds/releases/tag/v0.1.2-test6>.

### Final verification evidence — 2026-11-26 (overnight completion, historical)

- `flutter analyze --no-fatal-infos`: exit 0, **0 errors, 0 warnings, 133
  infos**. The Flutter 3.50 `material.dart` migration remains intentionally out
  of scope.
- `flutter test --reporter expanded`: exit 0, **239 tests passed**, including
  all nine Windows golden comparisons.
- Review and regression fixes covered compact real-preview errors, stale
  updater cache invalidation when checksum metadata changes, build-number
  parsing from stable tag metadata, Home selected-hall scoping, direct
  Collections unsave, catalogue loading feedback, and incidental-substring
  taxonomy rejection.
- Final catalogue audit at that checkpoint: **5,162** upstream records, **0**
  rights-cleared, **0** usable cleared previews, **5,162** structurally valid
  official links, and **5,162** excluded unresolved records. Superseded by the
  2026-11-27 clearance above.
- GitHub Actions run
  <https://github.com/mir-majid01/fortiq/actions/runs/45959058351> passed
  analysis, non-golden tests, Android build, APK rights/integrity verification,
  SHA-256 generation, and artifact upload.
- CI APK: **170,117,716 bytes**, SHA-256
  `c8143fdfd9782e9f6a8de41cf34e09e8eaab5ec1ceb0f21791a1d38fd139bc14`.
  Local revalidation passed ZIP CRC, required entries, and absence of
  `clash_bases_catalog.json`.
- Private test build 5 was uploaded and verified through the GitHub Releases API;
  remote APK size/digest match the CI artifact exactly:
  <https://github.com/mir-majid01/fortiq-test-builds/releases/tag/v0.1.1-test5>.

### Final verification evidence — 2026-11-26 (Task 4, historical)

- `flutter analyze --no-fatal-infos`: exit 0, **0 errors, 0 warnings, 110
  infos**. The Flutter 3.50 `material.dart` migration remains intentionally out
  of scope.
- `flutter test --reporter expanded`: exit 0, **167 tests passed**, including
  19 rights-gated catalogue tests and all nine golden comparisons.
- Direct Task 4 review found and fixed three real-entry edge cases: empty
  category captions no longer crash Home, source attribution is shown without a
  fabricated person, and missing style metadata no longer renders an empty chip.
  Unsupported catalogue schema versions now fail closed.
- `flutter build apk --debug`: exit 0.
  Artifact: `fortiq/build/app/outputs/flutter-apk/app-debug.apk`, **195,208,931
  bytes**, SHA-256
  `238638e8aabb15a774f1ba67a38815aba41e24faa8be8da9a7a1022b982898a6`.
- APK ZIP CRC validation passed. `AndroidManifest.xml`, `classes.dex`,
  `resources.arsc`, and `lib/arm64-v8a/libflutter.so` are present. The package
  contains `assets/data/catalogue_rights.json` and
  `assets/data/cleared_catalogue.json`; it does **not** contain
  `clash_bases_catalog.json`.
- Connected-device validation: installed successfully on Infinix X6876
  (`1541831584021235`). Home, Explore, and Collections were exercised through
  the real accessibility tree. Home/Explore show “Catalogue unavailable” and
  “No rights-cleared bases are available.” Collections shows its honest empty
  state. Onboarding remained completed after relaunch; no onboarding screen
  reappeared. The launch capture showed the branded Fortiq splash.
- Private test build 4 was uploaded and verified through the GitHub Releases
  API. The remote APK asset size and SHA-256 match the local artifact exactly:
  <https://github.com/mir-majid01/fortiq-test-builds/releases/tag/v0.1.0-test4>.

Android build (after everything is green):

```bash
cd /c/Users/HP/Desktop/Fortiq/fortiq
export JAVA_HOME="/c/Program Files/Android/Android Studio/jbr"
export PUB_CACHE=/c/flutter-sdk/.pub-cache
/c/flutter-sdk/flutter/bin/flutter.bat build apk --debug
# → build/app/outputs/flutter-apk/app-debug.apk
```

The current CI artifact is distributed through private test build 5 linked in
the overnight evidence above. Local Gradle is not the delivery gate; GitHub
Actions owns the reproducible Android build.

---

## 9. Remaining product work and boundaries

1. **Rights stewardship** — the `clash-bases` source is cleared and packaged
   with attribution, MIT notice, and hotlinked previews. If a source's terms
   change, flip its manifest entry back to `unresolved`; the loader will exclude
   it without code changes. Lawful user-owned imports remain available.
2. **Connected-device verification** — the user manually installed and verified
   test build 7 (`v0.1.3-test7`) on a physical device on 2026-11-27: Town Hall
   19 layouts appear, the Builder Base section lists real Builder Hall
   layouts, and previews load quickly. A deeper pass over import, filters,
   Collections, updater states, and relaunch persistence on this build is
   still optional; Mobile Use reports zero live Canvas surfaces and zero
   broker records, so no raw-ADB substitute was used.
3. **Public release** — set repository variable
   `PUBLIC_RELEASE_APPROVED=true` and push a stable `v*` tag. CI publishes
   `app-debug.apk`, `app-debug.apk.sha256`, and tag notes only when that gate is
   enabled.
4. **Notifications** — a real notification integration remains future work;
   the Home action now opens the implemented Updates page, and Settings shows
   no notification controls because the app has no notification service.
5. **Onboarding pages 2–3** — placeholder design copy was replaced with honest
   product behavior; final marketing copy can be refined later.
6. **Curated intelligence coverage** — 56 of the 5,345 catalogue bases carry
   reviewed intelligence and 22 Clan Castle compositions are published. Every
   other base honestly reports "Unavailable" / the empty-state string rather
   than a generic guess. Widening that coverage needs new attributable sources
   (a creator-published defensive composition or a reviewed layout analysis),
   never a filled-in template.
7. **Device pass for the new features** — the Settings gear, the light theme,
   the accent and density switches, the Base Intelligence panel and the
   Defending Clan Castle panel still need a human look on a physical device.
   Mobile Use reports zero live Canvas surfaces, so this stays with the user.

---

## 10. Definition of done

- [x] `flutter analyze --no-fatal-infos`: 0 errors, 0 warnings; only retained info-level diagnostics.
- [x] `flutter test`: all 246 non-golden tests pass, including catalogue/rights/import/updater coverage; the nine goldens pass (the Home hall strip was regenerated for TH19 — every other golden is pixel-identical).
- [x] Goldens reviewed against `shots/ref_*.png`; remaining differences are the documented §6 export/mock resolutions.
- [x] Production catalogue ships 5,345 credited real bases (5,194 Home Village TH4–TH19, 151 Builder Base BH4–BH10); analyzer/tests green on 2026-11-27.
- [x] GitHub Actions builds and verifies the APK, which packages `catalogue_rights.json` and `cleared_catalogue.json` and omits the legacy unresolved JSON.
- [x] Automated interaction coverage: three-tab navigation, search/suggestions/clear, village + TH/BH selection, category chips, filter draft/reset/apply/badge, sorting, persistent favourites, Detail/back, copy/share feedback, preview zoom/reset, retry, and Open in Game fallback.
- [x] Connected-device smoke test covered branded launch and persisted onboarding on the earlier build; the user manually verified test build 7 (`v0.1.3-test7`) on a physical device on 2026-11-27 — TH19 layouts, Builder Base hall layouts, and preview speed all confirmed working.
- [x] No dead buttons; missing integrations surface explicit fallbacks or placeholder copy.

## 11. Working agreements

- Reproduce the reference; when something is ambiguous, follow the HTML
  markup first, the rendered artboard second, and record the choice in code
  comments + this file.
- Keep placeholder data clearly marked (`isSample: true`) and never invent
  real ratings/creators/stats.
- Small verifiable steps; run analyze after each screen-level change; report
  files changed and what remains.
