# Brainvolve production quality audit

- **Baseline date** 2026-12-01 (Asia/Saigon)
- **Last verified date** 2026-12-03 (Asia/Saigon)
- **Release decision** No-go
- **Audit target** `C:/Users/Winka/Projects/Brainvolve` as supplied at session start

The public executable catalog has **25 of 155 required games**, including all 25 required free titles, and **0 production-accepted games**. One hundred eleven premium games are implemented and exercised in debug previews. Their mobile release entries are locked. All 20 Memory, 20 Logic, 15 Attention and 20 Mathematics mechanics are implemented. The remaining 19 premium games need gameplay implementation. The present no-go rests on incomplete reference acceptance and modes, verified data coverage across the production scope, production purchase and entitlement handling, and signed and physically tested distributions. [Current release gates](RELEASE_CHECKLIST.md) · [Reference acceptance](REFERENCE_ACCEPTANCE.md) · [Task manifest](task_manifest.json)

## Scope and evidence

The workspace name is Brainvolve. The only supplied product specification calls the product Cognivia and declares its authority in §01. This audit uses Cognivia as the in-app brand under §02. The two supplied specification copies were byte-for-byte identical (SHA-256 `04A1DD7A3D0330142A113FE9412990B9DB49CC473A4515B7BA75BD4CE9A52BA3`). The baseline had no Git metadata, application source, build artifacts, tests, screenshots, task manifest, completion claims, or previous reports. The absence findings below apply to this workspace. Any separate implementation requires its own audit against the same directive. [Production directive](../COGNIVIA_MASTER_PROMPT.md)

The catalog was counted from the directive’s table rows using `^\| ([A-Z]{3}\d{2}) .*? \|`. It has 155 rows, 155 unique IDs, 25 `[F]` markers, and the family totals 20, 20, 15, 20, 15, 10, 15, 15, 15, 10. At intake the observed playable count was **0** and the verified production-accepted count was **0**. The audit found no available implementation in which to identify reskins, fake controls, or fabricated evidence.

| Baseline verification | Observed result |
| --- | --- |
| `Get-ChildItem -Force -Recurse` | Exactly `COGNIVIA_MASTER_PROMPT.md` and `COGNIVIA_MASTER_PROMPT.txt`. |
| `git rev-parse --show-toplevel` and `git worktree list` | Both reported that the directory was outside a Git repository. |
| `flutter --version` | Stable Flutter 3.44.9 and Dart 3.12.2. |
| `flutter analyze` | Printed “No issues found!” after scanning an empty application source tree. This gives no source-quality evidence. |
| `flutter test` | Reported that the `test` directory was missing. No tests executed. |
| `flutter run -d emulator-5558`, `flutter build web` | Both stopped because `pubspec.yaml` was missing. No baseline screen rendered. |
| `flutter devices`, `adb devices -l` | Android 15 API 35 x86_64 emulator, Windows, Chrome and Edge available. No physical mobile device or iOS host observed. |

P0 blocks release. P1 denotes a critical quality gap. P2 denotes a significant improvement. P3 denotes minor polish. The empty baseline gives no reliable evidence for P2 or P3 screen-level defects. Missing-file references in findings identify affected paths required or proposed by the directive.

## Prioritized findings

| Priority | Open or in progress | Release implications |
| --- | ---: | --- |
| P0 | 5 | Catalog and mode coverage, procedural validation for the remaining catalog, full production data coverage, live store entitlements, and signed and physically tested distributions. [Catalog](#aud-002) · [Procedural correctness](#aud-003) · [Data integrity](#aud-004) · [Subscriptions](#aud-005) · [Platforms](#aud-006) |
| P1 | 10 | Reference experience, adaptive training and progression, independent language review, art and audio depth, device testing, catalog and framework completeness, personal insights and first-run setup. [Reference acceptance](REFERENCE_ACCEPTANCE.md) · [Framework](#aud-037) · [Onboarding](#aud-041) |
| P2 | 1 | Source verification passed for the replaced iOS launch image. Apple runtime evidence remains pending. [Launch assets](#aud-040) |
| P3 | 0 | The outdated sound setting description was repaired and inspected in the Vietnamese UI. [Sound copy](#aud-039) |

### Current coverage against the production directive

| Area | Verified on the implemented reference build | Open production evidence |
| --- | --- | --- |
| Architecture and maintainability, §07–08 | Pure Dart rules, typed catalog and expansion stores, shared write recovery, and common setup, pause, review and results for Number Sequence, Odd One Out and Focus Target | Shared orchestration across the rest of the game types and production-scale profiling. [AUD-037](#aud-037) |
| Playable count, uniqueness and depth, §09–10 | All 25 free games exercised from rendered controls. One hundred eleven premium games have playable debug previews and locked mobile release entries | Gameplay for 19 more premium games, premium access, most modes, human replay and depth review, and the ten-reference acceptance gate. [Reference acceptance](REFERENCE_ACCEPTANCE.md) |
| Procedural correctness and solvability, §11 | Versioned rules and seed replay, independent brute-force or constructive checks for the implemented types, and rendered puzzles solved from visible information | Full catalog, documented curated fallbacks, batch tooling and generation timing budgets. [Game registry](GAME_REGISTRY.md) |
| Adaptation and scoring, §12–13 | Opt-in tier suggestions for Memory Grid and Quick Addition, a separate arithmetic assessment, all-game score replay, original scales in history, comparable personal bests and recent trends, and measured time in all ten references | Adaptive engine across the remaining families, multiskill assessment and calibration, per-round export, skill balance and advanced trends. [Adaptive difficulty](ADAPTIVE_DIFFICULTY.md) · [Scoring](SCORING_MODEL.md) |
| UI, interaction, consistency and animation, §05–06 and §15 | EN/VI primary navigation, skippable setup, optional arithmetic assessment and opt-in Android reminders, narrow and desktop renders, actual keyboard and touch input, reduced-motion hooks, staged tutorials, and timed cue state tests | iOS reminder validation, comparative playtesting, approved visual baselines, consistent interaction motion tokens and measured hardware input-to-display latency. [AUD-041](#aud-041) · [Accessibility matrix](ACCESSIBILITY_MATRIX.md) · [QA report](QA_REPORT.md) |
| Art licensing and audio, §16–17 | Provenance for bundled Roboto, SQLite runtime, original procedural visuals and three WAV files. Chrome decoded outcome samples in all ten reference games. Android AudioService observed native sound output | Complete art and audio inventory, expansion-game audio playback checks, native listening and latency, dynamic garden ambience, category palettes, music, audio routes and haptics. [Asset manifest](../assets/manifest.json) · [Audio guide](AUDIO_GUIDE.md) |
| Garden and progression, §14 | Four editable decor types with validated reachability, undo, durable local rewards, capped XP, local three-activity Daily Training, and transfer | Full mastery, flexible goals, campaigns, more biomes and items, zoom and focused visual/physical review. [Garden](GARDEN_ECONOMY.md) · [Daily Training](DAILY_TRAINING.md) · [Journey](PROGRESSION.md) |
| Offline and integrity, §18 | Cold offline Chrome, Edge and Firefox play, native restart, transactional migration to schema v14, scoped v1–v18 imports, low-quota rollback, stale-write rejection and numbered CSV/JSON history files | Partitioned restorable progress archives, device storage interruption, iOS runtime, opt-in diagnostic export and remaining domain coverage. [Storage](STORAGE_AND_MIGRATIONS.md) |
| Subscription, §19 | Isolated Android billing connectivity and signed development bundle feasibility | Live prices, verified entitlement lifecycle, non-debug store configuration, sandbox purchase/restore on both mobile platforms and commercial release approval. [Subscription policy](SUBSCRIPTION_POLICY.md) |
| Localization and accessibility, §20 | Typed EN/VI, separate language content, 200% text on exercised routes, accessible controls and shape/text channels | Native language review, pseudo-localization, physical screen reader and keyboard/switch traversal, and sensory alternatives per game. [Accessibility matrix](ACCESSIBILITY_MATRIX.md) |
| Performance, platform and automated quality, §21–22 | Release-mode Chrome, Edge and Android emulator, actual Windows import and history export, local Chrome pack size and timing, independent oracles, UI and persistence tests | Physical frame and memory, battery and thermal data, desktop scaling and screen readers, CI, reviewed goldens and iOS build and runtime. [QA report](QA_REPORT.md) |
| Release and production artifacts, §23–25 | Prioritized findings, actual screen captures, manual QA commands, game registry, source provenance and machine-readable evidence | Production acceptance, device and owner review, external credentials, legal/store materials, and full release artifacts. [Release checklist](RELEASE_CHECKLIST.md) |

<a id="aud-001"></a>

### AUD-001 · P0 · No runnable application or source provenance

- **Evidence and reproduction** Run the baseline inventory, Git, Flutter launch, and web build commands above from the workspace root.
- **Affected paths** `.git/`, `pubspec.yaml`, `lib/main.dart`, platform runners, lockfile, build scripts, and `docs/ARCHITECTURE.md` were absent.
- **Expected** A reproducible app build from identifiable source with pure Dart game logic, explicit application and platform boundaries, and maintainable dependency setup (§07, §08, §24–25).
- **Actual** There was no app to compile and no revision to identify. Architectural maintainability could not be evaluated.
- **Remediation** Bootstrap a clean Flutter project as §01 directs. Verify real builds and an end-to-end gameplay slice. Preserve the intake inventory and record source provenance for subsequent audits.

<a id="aud-002"></a>

### AUD-002 · P0 · The required playable catalog and mode matrix are absent

- **Evidence and reproduction** Compare the verified §10 table count with the source tree and attempt to launch a game via the baseline app command.
- **Affected paths** `lib/games/`, `docs/GAME_REGISTRY.md`, and the per-game specs and mode compatibility matrix were absent.
- **Expected** At least 155 distinct, complete, playable mechanics across ten families, exactly 25 free at launch, verified tutorials and results, meaningful difficulty, and supported training/play modes (§08–10, §23–24).
- **Actual** Zero runnable games, zero verified accepted games, and no game actions or modes to compare for depth or duplication.
- **Remediation** Build and review the ten reference games before expanding the registry. Require stable IDs, per-game specifications, executable mechanics, tutorials, and acceptance evidence before counting a title.

Chrome reran the compiled Web edition after adding Paper Folding. Offline package `a5b422f45d1d` covers 56 files and 37,862,845 uncompressed bytes. The harness derived the expected free entries from §10 and compared them with all 25 rendered Games controls. The public Web catalog matched all names and skills and had no premium entries. A separate offline pass shut down the origin, opened a new tab from the cache, resumed round 2 and wrote an additional checkpoint to SQLite. [Catalog evidence](audit-evidence/web-release-free-catalog-en.png) · [Offline recovery](audit-evidence/web-release-offline-retest-en.png) · [Catalog harness](../tools/qa/web_smoke.py)

<a id="aud-003"></a>

### AUD-003 · P0 · Procedural correctness, solvability, and scoring lack executable evidence

- **Evidence and reproduction** Inventory `lib/games/`, `lib/domain/`, `tools/`, and `test/`. Try `flutter test` and inspect for a generator replay command and failing-seed corpus.
- **Affected paths** Game rules, generators, independent solvers and oracles, score policies, replay tools, and the regression corpus were absent.
- **Expected** Bounded, versioned deterministic generation, acceptable solution sets, uniqueness where required, bounded and versioned per-game scoring, and release validation across at least 1,000 seeds per procedural game (§08, §11–13, §22, §24).
- **Actual** No challenges or scores could be produced, validated, replayed, or checked for impossible or ambiguous states.
- **Remediation** Implement rules and scoring independently of rendering. Add seed replay, property tests, independent validators, and failure fixtures alongside each mechanic.

<a id="aud-004"></a>

### AUD-004 · P0 · Offline persistence, data integrity, backup, and recovery are absent

- **Evidence and reproduction** Inventory persistence and migration paths. Try to start a session, complete it, and relaunch offline using the baseline application command. The launch command fails before those scenarios can start.
- **Affected paths** `lib/core/storage/`, `docs/STORAGE_AND_MIGRATIONS.md`, persistence schema, migration fixtures, backup/import, and recovery integration tests were absent.
- **Expected** Offline play and progress, atomic idempotent completion/rewards, versioned migrations, safe validated backup/restore, and free data access (§08, §18, §24).
- **Actual** No store, session checkpoint, completion transaction, or recovery path was present. Corruption, interruption, and duplicate rewards could not be exercised.
- **Pre-fix reproduction** In the Android release-mode build, complete scored round one, open round two, then force-stop and relaunch `com.example.cognivia`. Reopening the game returned to setup and discarded the run held in widget memory.
- **Remediation** Establish a local storage capability and a transaction contract. Prove offline cold launch, completion, restart, repeated completion, export/import, and migration with fault-injection tests.
- **Verified since the audit** Memory Grid and Logic Grid commit local checkpoints and reopen their completed results. Chrome rejected a stale Memory Grid answer from a second tab. Android and Chrome exercised checksummed file backup and restore. A v1 fixture migrated to the current schema without changing sessions. Chrome cold-opened from the release cache with the origin down and wrote another round. Storage for the remaining games, wider platform coverage, and physical-device recovery keep AUD-004 open. [Storage design and tests](STORAGE_AND_MIGRATIONS.md)

The archive-limit test built 10,000 completions from actual Memory Grid and Pattern Matrix decisions with tied timestamps and mixed measured and unknown time. Native SQLite restored the checksummed file and merged it a second time without inserting or updating any row. History and both serialized formats held 10,000 unique sessions. The day summary counted 5,050 measured records with 5,150,000 ms. The next completed game still saved and replayed at 500/500. At 10,001 records, the single-file progress backup still reports its limit. Numbered score-history files now cover that case under AUD-044. Physical storage interruption and multipart restoration of raw progress remain open. [Reproduction](../test/progress_backup_test.dart) · [History finding](#aud-044)

A compiled Windows Dart probe used the production SQLite storage path and a disposable database. It terminated the writer after 500 inserts in a replacement transaction while a 26,112-byte rollback journal existed. A fresh connection reopened the original portable archive byte for byte, the 500/500 result, the exact unfinished answer and Vietnamese setting. Retrying the same input committed all 750 imported completions. Physical mobile interruption and multi-file raw restore remain open. [Native interruption probe](../tools/qa/interrupted_progress_restore.dart)

<a id="aud-005"></a>

### AUD-005 · P0 · Purchase and entitlement capability is absent

- **Evidence and reproduction** Inspect dependencies, platform runners, entitlement modules, and release configuration. The baseline lacks even the project manifest required to reach a purchase flow.
- **Affected paths** `pubspec.yaml`, Android and iOS configuration, `lib/features/purchases/`, entitlement policy, and store test evidence were absent.
- **Expected** Native billing and StoreKit, localized live pricing, truthful introductory offers, restore/manage, explicit failure states, verified offline expiry and documented free desktop/Web editions (§19, §24).
- **Actual** No checkout, adapter, entitlement cache, or free/premium behavior exists in the baseline. There is no evidence of fake checkout either.
- **Remediation** Implement adapter contracts and local state tests first. Verify commercial purchase and restore with approved store configuration and sandbox credentials before launch.

<a id="aud-006"></a>

### AUD-006 · P0 · Platform and commercial release gates lack evidence

- **Evidence and reproduction** Run the baseline build commands and inventory platform runners, distribution assets, and legal/release documentation. Enumerate available devices with `flutter devices`.
- **Affected paths** `android/`, `ios/`, `windows/`, `web/`, `docs/RELEASE_CHECKLIST.md`, release scripts, and platform evidence were absent.
- **Expected** Separately evidenced builds and checks for Android/iOS and Windows/Web, plus signed release readiness, privacy/terms, store disclosures, original app icon, age rating, attribution, and rollback (§02, §21, §24–25).
- **Actual** No build artifacts or release materials were supplied. The host cannot establish iOS signing, StoreKit, physical touch/audio, or screen-reader results.
- **Remediation** Build and exercise the platforms available locally, document the capability matrix, and obtain owner-approved identifiers, legal materials, signing, and macOS/physical-device checks before commercial release.

<a id="aud-007"></a>

### AUD-007 · P1 · No app UI, accessibility, or interaction baseline

- **Evidence and reproduction** Attempt to launch the app and inventory mockups, design tokens, locale resources, and accessibility tests. The absent project manifest prevents rendering any screen.
- **Affected paths** `lib/app/`, feature screens, `lib/core/design/`, `lib/l10n/`, mockups, `docs/DESIGN_SYSTEM.md`, and `docs/ACCESSIBILITY_MATRIX.md` were absent.
- **Expected** A coherent Playful Intelligence system with complete navigation and states, responsive layouts, immediate input feedback, semantics, keyboard access, reduced motion, and non-color cues (§05–06, §08, §15, §20, §24).
- **Actual** UI/UX, visual consistency, animation quality, hit targets, input latency, focus, accessibility, and recovery could not be observed.
- **Remediation** Build and render reference screens. Exercise gameplay, navigation, semantics, narrow/expanded layouts, text scale, keyboard focus, and physical touch. Record visual review for every game before acceptance.

<a id="aud-008"></a>

### AUD-008 · P1 · Adaptive training, insights, progression, and Mind Garden are absent

- **Evidence and reproduction** Inventory training, scoring aggregation, progression and garden modules. Attempt play-to-reward and the garden flow after launch.
- **Affected paths** `lib/domain/training/`, `lib/domain/progression/`, `lib/features/insights/`, `lib/features/garden/`, and corresponding architecture and economy docs were absent.
- **Expected** Bounded per-game adaptation, explainable varied plans, truthful local insights, ten mastery tracks, earned idempotent progression, and editable persistent garden layouts with accessible controls (§09, §12–14, §24).
- **Actual** No promotion algorithm, history, reward ledger, decor, inventory, placement, or layout restoration could be inspected or executed.
- **Remediation** Wire real attempts into per-game estimates and persisted results before exposing metrics. Verify difficult-player simulations, reward idempotency, placement rules, undo, inventory consistency, and restart restoration.

<a id="aud-009"></a>

### AUD-009 · P1 · Localization and language content have no implementation or review trail

- **Evidence and reproduction** Search for `*.arb`, localization configuration, locale datasets, lexical asset licenses, and review records. Attempt a locale switch in the baseline app.
- **Affected paths** `l10n.yaml`, `lib/l10n/`, `assets/content/`, `docs/LOCALIZATION_GUIDE.md`, and locale tests were absent.
- **Expected** Complete typed EN and VI localization, independently reviewed native language games, locale-aware grapheme and spelling handling, text expansion, and actual locale visual QA (§11, §20, §24).
- **Actual** Zero localization keys, datasets, or native-speaker reviews were supplied. Clipping and answer quality could not be evaluated.
- **Remediation** Generate typed localization from the first reachable screen. Establish locale-specific review and license metadata, compare screenshots, and test Unicode normalization and answer acceptance.

<a id="aud-010"></a>

### AUD-010 · P1 · Art, audio quality, and redistribution rights are unevidenced

- **Evidence and reproduction** Inventory runtime assets, sources, production manifests, and licenses. Attempt to inspect a contact sheet or play audio in the baseline app.
- **Affected paths** `assets/`, `assets/manifest.json`, attribution, asset tools, audio source files, and `docs/AUDIO_GUIDE.md` were absent.
- **Expected** Original reviewed art and audio, documented source and redistribution rights, audio lifecycle and independent controls, and physical listening tests (§15–17, §24–25).
- **Actual** No assets, licenses, playback behavior, or listening results were available. There was no evidence of a license violation in the supplied files.
- **Remediation** Start with owned vector artwork and original sounds. Record provenance before bundling and test clarity, overlap, timing, audio interruption, and sensory alternatives.

<a id="aud-011"></a>

### AUD-011 · P1 · Automated coverage and performance verification are missing

- **Evidence and reproduction** Run `flutter test` and inspect `test/`, `integration_test/`, profiling scripts, and reports. Baseline `flutter analyze` does not execute tests.
- **Affected paths** `test/`, `integration_test/`, `tools/qa/`, CI configuration, coverage outputs, profiles, and `docs/QA_REPORT.md` were absent.
- **Expected** Rule/property/widget/integration coverage, approximately 85% line coverage for pure domain logic as a planning gate, and representative device evidence including p95 frame duration, memory, cold launch, and bundle size (§21–22, §24).
- **Actual** Zero automated tests ran, coverage was unmeasurable, and no hardware-validated performance evidence existed.
- **Remediation** Gate each new feature on targeted regression tests and run the whole suite at milestones. Profile a real workload in profile/release mode on representative mobile hardware with reproducible procedures.

## Findings from the first runnable increment

<a id="aud-012"></a>

### AUD-012 · P1 · Web cold launch fetched a third-party font

- **Evidence and reproduction** In the first release Web build, serve `build/web` on localhost and block external requests. Chrome recorded a request to `fonts.gstatic.com/s/roboto/v32/KFOmCnqEu92Fr1Me4GZLCzYlKw.woff2` even with `--no-web-resources-cdn`. Flutter's CanvasKit font loader initiates this request if its `FontManifest` lacks a family named Roboto.
- **Affected files** [Dependency and asset configuration](../pubspec.yaml), [theme](../lib/core/design/cognivia_theme.dart), and [Chrome regression](../tools/qa/web_smoke.py).
- **Expected** The served build renders the inspected EN/VI paths using only locally served resources. The font carries redistribution and attribution documentation.
- **Actual** The first build depended on an external font fetch for its default text rendering.
- **Remediation and verification** Bundled an unmodified Roboto variable font and its OFL notice. Verified all 90 distinct Vietnamese catalog code points against the font cmap. The Chrome smoke test exercises both locales and fails if it observes any external request. [Font provenance and hashes](../assets/manifest.json)

<a id="aud-013"></a>

### AUD-013 · P2 · Memory Grid changed position between phases

- **Evidence and reproduction** On the first Android build, start a self-paced round and hide the marks. The board's first tile row moved from about y=768 to y=796 physical pixels, then to y=749 on feedback. A focused widget test at 390 × 820 reproduced the preview-to-recall jump from y=284 to y=294 logical pixels.
- **Affected files** [Memory Grid screen](../lib/games/memory/memory_grid_screen.dart), [Flutter regression](../test/memory_grid_flow_test.dart), and [Android smoke check](../tools/qa/android_smoke.py).
- **Expected** Every tile on a displayed board keeps its viewport position when marks disappear or the answer is graded, at unchanged viewport and scroll offset.
- **Actual** Centering the entire phase and letting instruction copy determine its height moved the board when the phase changed.
- **Remediation and verification** Anchored the game area to the viewport and reserved the measured maximum height of the localized phase instructions. The geometric regression now passes. The Android harness compares semantic tile bounds for the preview, recall and feedback in each round.

## Verified remediation

The first increment created a Flutter application under the directive's Cognivia brand and added one free reference game, MEM01 Memory Grid. The current count is **1 playable, 1 free, 0 production-accepted**. The other 154 mechanics, the 25-game free tier, and all commercial gates remain part of the acceptance criteria. AUD-001, AUD-012, and AUD-013 are resolved within their stated scope. Five P0 findings remain open or in progress.

| Verification | Observed result |
| --- | --- |
| `flutter analyze --no-pub` and Dart format check | Clean. |
| `flutter test --no-pub --coverage --reporter expanded` | 11 passed. Tests check 1,000 seeds per tier, unique in-range targets, exact and imperfect scoring, invalid input, five-round completion, practice, pause/resume, stable tile geometry, keyboard selection, and large-text Vietnamese. LCOV reported 46/46 covered executable lines in the Memory Grid rules file. |
| `dart run tools/validation/replay_memory_grid.dart 1 starter` | Deterministically printed five boards and 500 points for exact answers. Seed `0` returned usage and exit status 64. |
| `flutter build apk --release --no-pub --target-platform android-arm64,android-x64` | Built a 33,771,643-byte APK. Local build uses the generated debug signing configuration. |
| `python tools/qa/android_smoke.py --emulator emulator-5558` | Android 15 API 35 x86_64 emulator showed `Active default network: none`. Release-mode cold launch, five perfect rounds, stable semantic tile bounds, score 500/500, and normal background/resume passed. The smoke harness restored emulator network settings. |
| `flutter build web --no-pub --no-web-resources-cdn` and `python tools/qa/web_smoke.py` | Chrome 158.0.8127.88. Desktop EN keyboard launch and all five rounds passed with score 500/500. Dark VI at 393 × 796 rendered and played practice with localized cell labels. Zero external requests or runtime errors on both paths. Compilation emitted a Cupertino icon-family notice. The served flow and an offline relaunch are separate checks. |
| `flutter build windows --release --no-pub` | Build passed on Windows 11. The executable created a native Cognivia window with a 1265 × 682 client area under a hidden-window probe. Native gameplay and desktop display scaling remain unverified. |
| iOS | Runner files generated, including EN and VI declarations and launcher graphics. Build, render, VoiceOver, and StoreKit remain unverified on this Windows host. |

Visual review covered the landing page, preview, recall, answer feedback, and results. The tested boards have distinct marked, selected, missed, and extra states with shape cues. Audio and haptics are absent, so audio quality, animation polish beyond platform transitions, real-device frame times, touch latency, and assistive technology remain open. The pace selector and three manual tiers work. Adaptive estimation remains open. [Android landing](audit-evidence/android-home.png) · [Android preview](audit-evidence/android-preview.png) · [Android recall](audit-evidence/android-recall.png) · [Android feedback](audit-evidence/android-feedback.png) · [Android results](audit-evidence/android-results.png) · [Chrome desktop](audit-evidence/web-home-en.png) · [Chrome Vietnamese dark practice](audit-evidence/web-mobile-practice-vi-dark.png)

The platform runners use provisional `com.example.cognivia` mobile identifiers and generated launch resources. Android release-mode QA used debug signing. The license notice and font binary were both present in the built APK. The screenshot evidence covers the single reference game. The production catalog and architecture, licensed asset libraries, legal materials, subscription sandbox cases, device performance profiles, and full acceptance matrix remain open. [Asset provenance](../assets/manifest.json) · [Game registry](GAME_REGISTRY.md)

The [task manifest](task_manifest.json) preserves intake and current counts and finding status. The [handoff](NEXT_ACTIONS.md) gives the next implementation task, exact verification commands, and missing release evidence.

## Checkpoint remediation verification

The follow-up increased coverage to 19 unit and widget tests. The Memory Grid rules and original 3,000-board generator corpus remain exercised. Fresh Android, Web, and Windows release-mode builds succeeded. Android and Chrome both reopened the completed 500/500 result. Windows packaged the SQLite runtime and created its native window. iOS runtime verification remains open. There is still one playable title and zero production-accepted titles. [Android recovery screen](audit-evidence/android-saved-session.png) · [Chrome recovery screen](audit-evidence/web-saved-session-en.png)

## Backup, migration, and offline Web verification

The backup increment passed 28 tests. The new tests reject malformed, modified, oversized, and inconsistent data, prove idempotent merges, and confirm that restore preserves the prior database after an aborted write and a real SQLite page-quota error. The v1 fixture migrates the completion index and keeps local recency after importing older data. Android exported through the system file picker and re-imported the same file without duplicate rows. Chrome downloaded an actual backup and imported it into a fresh profile. A separate Chrome test opened a new tab after its HTTP server stopped, recovered the same round 2 and committed an answer offline. This Windows build included the native dialog adapter. Later verification exercised the Windows adapter through the operating system's release-mode dialogs. [Android backup preview](audit-evidence/android-backup-preview.png) · [Chrome backup preview](audit-evidence/web-backup-preview-en.png) · [Offline Web checkpoint](audit-evidence/web-offline-checkpoint-en.png) · [Windows retest](#windows-file-dialogs)

## LOG01 verification

Logic Grid raised the catalog to **2 playable, 2 free, 0 production-accepted**. It uses assignment deduction and displays the clues throughout the puzzle. That increment passed 33 tests. An independently implemented oracle proved a unique solution for 3,000 Logic Grid seeds across the three tiers, in addition to the 3,000 existing Memory Grid cases. LCOV recorded 116 of 117 executed domain lines for that Logic Grid implementation. Chrome and Android solved independently parsed visible clues through the game controls and scored 100/100. Chrome also rendered the narrow Vietnamese dark board. Memory Grid's Chrome recovery, backup and disconnected-origin smoke tests still passed after adding the new game. [Chrome proof](audit-evidence/web-logic-grid-solved-en.png) · [Android proof](audit-evidence/android-logic-grid-solved.png) · [Vietnamese board](audit-evidence/web-logic-grid-vi-dark.png)

## LOG01 recovery and version 2 backup verification

The LOG01 follow-up passed 36 automated tests. Close Chrome during a started puzzle or force-stop the Android app after entering one house and one pet. Open Logic Grid, select **Resume**, then verify both assignments. The integration harness solved the remaining visible clues, restarted again and saw 100/100 under **View last result** on both platforms. The Android document picker exported a v2 file containing sessions from both reference games and merged it back without duplicate writes. The Chrome Memory Grid recovery, backup and disconnected-origin flows also passed. Test fixtures cover upgrading v1 to v3, preserving Logic Grid on a v1 backup replace, rejecting stale writes, restoring partial grades, recomputing earned scores and rolling back SQLite quota failures. Checkpoint storage for future games and the platform matrix remain open under AUD-004. [Chrome recovered assignment](audit-evidence/web-logic-grid-restored-en.png) · [Android recovered assignment](audit-evidence/android-logic-grid-restored.png) · [Migration and backup](STORAGE_AND_MIGRATIONS.md)

## ATT02 verification

Color Conflict raised the count to **3 playable, 3 free, 0 production-accepted**. Its rule alternates between choosing the ink color and reading the written word. Timed play uses a per-card deadline and reports a median correct-response time separately from accuracy. The automated suite passed 44 tests, including 1,000 decks per tier, exact deadline ties, duplicate input, app lifecycle pause, contrast in both themes, keyboard interaction and Vietnamese at 200% text size. LCOV hit all 69 executable lines of the pure ATT02 rules. Chrome followed both tutorial rules, solved 12 scored cards at 100/100, exercised an actual timeout and rendered a dark narrow Vietnamese shape-cue example. Android paused and resumed the same card and solved the 12-card session at 100/100. These runs use Chrome desktop emulation and an Android emulator. [Web result](audit-evidence/web-color-conflict-result-en.png) · [Timed feedback](audit-evidence/web-color-conflict-timeout-en.png) · [Vietnamese shape cues](audit-evidence/web-color-conflict-shape-vi-dark.png) · [Android result](audit-evidence/android-color-conflict-result.png)

<a id="aud-014"></a>

### AUD-014 · P0 · Color Conflict loses progress after process termination

- **Evidence and pre-fix reproduction** In the initial Color Conflict build, answer a card and advance. Reload Chrome or force-stop the Android application and reopen Color Conflict from Home. The run resided in widget state. The rendered result identified its current-session retention scope. [Result evidence](audit-evidence/web-color-conflict-result-en.png)
- **Affected files** [Game screen](../lib/games/attention/color_conflict_screen.dart), [rules and response evaluation](../lib/games/attention/color_conflict_rules.dart) and [backup format](../lib/core/storage/progress_backup.dart).
- **Expected** Committed answers, selected mode and completed results survive a restart. A timed card interrupted before commitment is presented again with a new active exposure budget (§05, §08, §18 and §24).
- **Actual** In-app pause preserves the prompt. Process termination discards the run and result. Version 2 backup covers only Memory Grid and Logic Grid.
- **Remediation** Commit each checked response and the completed run atomically in SQLite. Revalidate the seed and raw answer and timing records on open, protect against concurrent writers, add versioned backup coverage and verify process-death recovery in both timed and self-paced play.
- **Verified fix** Chrome and Android reopened the exact next unanswered card, then reopened the saved 100/100 result after a second restart. Chrome also recorded a timed deadline and showed card two with the deadline still active after reload. The Android document picker exported and merged a version 3 file containing all three games without duplicate writes. Forty-eight tests passed, including stale writes, safe retry, v1 and v2 restore scope, invalid timing records and rollback across games. Windows compiled and opened a native window. [Chrome recovery](audit-evidence/web-color-conflict-recovery-en.png) · [Android recovery](audit-evidence/android-color-conflict-recovery.png) · [Saved result](audit-evidence/web-color-conflict-persisted-result-en.png) · [Android backup v3](audit-evidence/android-backup-v3-preview.png)

## MAT01 verification

Quick Addition raised the catalog to **4 playable, 4 free, 0 production-accepted**. Its mechanic requires constructing an exact numeric answer. The 53-test suite includes a separate integer carry oracle, 3,000 generated decks, keyboard entry, invalid input, skip accounting, pause and a Vietnamese widget at 200% text size. Chrome rejected decimal input and entered exact sums on 12 rendered questions through keyboard events. Android entered independently computed sums through the native text field. Both saw 100/100. Chrome rendered the Vietnamese practice screen in narrow dark mode. The Windows release process opened a native window. [Chrome practice feedback](audit-evidence/web-quick-addition-practice-en.png) · [Chrome result](audit-evidence/web-quick-addition-result-en.png) · [Android result](audit-evidence/android-quick-addition-result.png) · [Vietnamese practice](audit-evidence/web-quick-addition-vi-dark.png)

The multi-ABI Android QA APK measured 40,892,402 bytes. The assembled Windows release directory measured 32,965,132 bytes. The versioned Web offline manifest covered 36 resources totaling 36,174,993 uncompressed bytes. These local artifact sizes accompany the platform evidence. Device install footprint, cold-start distributions, frame times, memory growth and battery behavior remain open under AUD-011.

<a id="aud-015"></a>

### AUD-015 · P2 · Keyboard focus was lost after invalid Quick Addition entry

- **Evidence and pre-fix reproduction** In Chrome, open Quick Addition practice, type `4.5` and press Enter. After the validation error, press Ctrl+A and type `45`. The active editor still displayed `4.5` and the correction did not reach the input.
- **Affected files** [Quick Addition screen](../lib/games/math/quick_addition_screen.dart) and [browser smoke](../tools/qa/quick_addition_smoke.py).
- **Expected** Reject the invalid format and keep keyboard focus in the current answer editor so the player can correct it without reaching for a pointer.
- **Actual** Flutter's default editing-complete action moved focus before the game handled invalid input.
- **Remediation and verification** Handle the editing-complete action explicitly and relinquish focus after a valid answer. The Chrome release-build test verifies that the field stays focused after Enter rejects `4.5`, then uses Ctrl+A, `45` and Enter to show the correct result. [Rendered feedback](audit-evidence/web-quick-addition-practice-en.png)

<a id="aud-016"></a>

### AUD-016 · P0 · Quick Addition history is scoped to the open session

- **Evidence and pre-fix reproduction** Play two scored questions in the initial Quick Addition build and reload or relaunch. Opening Quick Addition starts at the setup screen. The result screen explicitly describes its retention scope. [Initial result](audit-evidence/web-quick-addition-result-en.png)
- **Affected files** [Quick Addition screen](../lib/games/math/quick_addition_screen.dart), [game rules](../lib/games/math/quick_addition_rules.dart) and [backup scope](../lib/core/storage/progress_backup.dart).
- **Expected** Retain committed answers and completed results across an offline restart and include the game in export and restore (§08, §18 and §24).
- **Actual** The game holds scores in widget-owned memory and version 3 backups cover the other three reference games.
- **Remediation** Add a typed reference-session snapshot for MAT01, retain skips and answer order, recompute results on restore, and add versioned backup scope. Test a reload, a completed-result reopen and stale writes before marking the finding resolved.
- **Verified fix** Chrome and Android recovered the exact next expression and reopened the 100/100 result after another restart. Chrome restored keyboard focus on resume. The Android document picker exported and merged a v4 file holding completed sessions from all four games. Sixty automated tests passed. Scope tests preserved Quick Addition when replacing from a v3 or Memory-only scoped backup, rejected undeclared or duplicate game rows, and validated skip recovery and stale writes. [Chrome recovery](audit-evidence/web-quick-addition-recovery-en.png) · [Android recovery](audit-evidence/android-quick-addition-recovery.png) · [Persisted result](audit-evidence/web-quick-addition-persisted-result-en.png) · [Scoped backup](audit-evidence/android-backup-v4-preview.png)

## SPA01 verification

Mental Rotation raised the catalog to **5 playable, 5 free, 0 production-accepted**. It asks the player to distinguish rotation from reflection in original connected tile shapes. An independent geometry oracle checked 3,000 cases across three difficulty tiers for one exact rotation match, one reflection decoy, legal shapes and distinct alternatives. The automated suite passed 62 tests. Chrome selected the verified reflection in the tutorial and displayed the correct option with an animated turn. The image at the end of the turn matched the designated shape. The widget suite checked the static reveal when reduced motion is enabled. Chrome and Android each solved all eight scored shapes at 100/100, and Chrome rendered the narrow dark Vietnamese practice board. Windows compiled and opened the native window. [Rotation feedback](audit-evidence/web-mental-rotation-reveal-en.png) · [Vietnamese practice](audit-evidence/web-mental-rotation-vi-dark.png) · [Android result](audit-evidence/android-mental-rotation-result.png)

<a id="aud-017"></a>

### AUD-017 · P0 · Mental Rotation results are held in the active game screen

- **Evidence and pre-fix reproduction** Open the initial Mental Rotation build, answer a scored puzzle and close or reload the app. Setup opens without an unfinished session. The result screen labels its current-session retention scope. [Initial result](audit-evidence/web-mental-rotation-result-en.png)
- **Affected files** [Mental Rotation screen](../lib/games/spatial/mental_rotation_screen.dart), [rule engine](../lib/games/spatial/mental_rotation_rules.dart) and [backup handler](../lib/core/storage/progress_backup.dart).
- **Expected** The next puzzle and any committed choices or result survive a process restart and can be exported and restored (§08, §18 and §24).
- **Actual** Pause preserves the current puzzle while its route is open. The widget owns the run. The backup scope covers four games and excludes SPA01.
- **Remediation** Register SPA01 with the existing reference-session table and scoped backup structure. Persist its seed, tier and ordered option indexes. Replay and verify a resumed puzzle and completed result on Chrome and Android before closing this finding.
- **Verified fix** Chrome restored the exact reference shape and all options in the same order. The Android emulator restored the same puzzle after force-stop. Both reopened the 100/100 result after another restart. Android exported and merged a v4 backup containing completed sessions from all five games. The 64-test suite verified existing v4 exports leave the new game untouched when replacing, and covered duplicate writes, stale writes and invalid option indexes. [Chrome recovery](audit-evidence/web-mental-rotation-recovery-en.png) · [Android recovery](audit-evidence/android-mental-rotation-recovery.png) · [Persisted result](audit-evidence/web-mental-rotation-persisted-result-en.png) · [Five-game backup](audit-evidence/android-backup-five-games.png)

## SPD01 verification

Reaction Tap raised the catalog to **6 playable, 6 free, 0 production-accepted**. The player reacts to a shape and text signal after a seeded wait. The score counts on-time responses, with median in-app response time and false starts displayed separately. The 72-test run included 3,000 seeded plans, exact deadline boundaries, a fake-clock check that excludes preparation time, duplicate input protection, inactive-state cancellation and untimed Vietnamese practice at 200% text. Chrome registered a pointer false start, re-armed after pause and accepted all eight live responses using pointer and keyboard events. The Android emulator harness detected rendered pixels changing to the signal and tapped all eight trials at 100/100. The reported median measures the harness and the observed app path. Physical display and touch latency, screen readers and audio signals remain unverified. [Waiting state](audit-evidence/web-reaction-tap-wait-en.png) · [False start](audit-evidence/web-reaction-tap-early-en.png) · [Vietnamese signal](audit-evidence/web-reaction-tap-vi-dark.png) · [Android results](audit-evidence/android-reaction-tap-result.png)

<a id="aud-018"></a>

### AUD-018 · P0 · Reaction Tap discards completed trials and timing after restart

- **Evidence and pre-fix reproduction** Finish a scored trial, close or reload and reopen the initial build. The scored run lived in widget memory. The result screen identified its current-session retention. [Initial result](audit-evidence/web-reaction-tap-result-en.png)
- **Affected files** [Reaction Tap screen](../lib/games/speed/reaction_tap_screen.dart), [trial timing rules](../lib/games/speed/reaction_tap_rules.dart) and [backup handler](../lib/core/storage/progress_backup.dart).
- **Expected** Recover committed hits, false starts, misses and timing after restart. Restart an interrupted trial with a fresh wait. Include supported results in export and restore (§08, §18 and §24).
- **Actual** Backgrounding cancels and re-arms the current trial while the route stays open. Process termination discards the in-memory run. Backup v4 covers the five previous games.
- **Remediation** Persist seeded, versioned raw outcomes with validated sub-deadline durations, guard repeated writes and check Android and Chrome restart with the same scored result.
- **Verified fix** Chrome reload and Android force-stop during an uncommitted trial recovered exactly one completed trial and re-armed the second. Both reopened the same 100/100 score and exact median after a second restart. Android exported and merged a scoped v4 file with completed sessions from all six games. The 74-test suite covered stale-write rejection, out-of-range latencies, older v4 restore scope and median replay. [Chrome recovery](audit-evidence/web-reaction-tap-recovery-en.png) · [Android recovery](audit-evidence/android-reaction-tap-recovery.png) · [Saved score](audit-evidence/web-reaction-tap-persisted-result-en.png) · [Six-game backup](audit-evidence/android-backup-six-games.png)

## LAN01 verification

Word Builder raised the count to **7 playable, 7 free, 0 production-accepted**. The complete suite passed 80 tests. Independent tile counting checked 6,000 seeded trays for valid grapheme multiplicities, repeatability and reachable goals, with 3,000 checks per language. Chrome and Android used the rendered tiles to build 12 valid English words at 100/100. Chrome also rejected a duplicate and verified `bà` in narrow dark Vietnamese practice. The glyph validation checked all lower- and uppercase spellings against the bundled font. Language content is recorded in the asset manifest. [English board](audit-evidence/web-word-builder-active-en.png) · [Vietnamese board](audit-evidence/web-word-builder-vi-dark.png) · [Android result](audit-evidence/android-word-builder-result.png) · [Reference acceptance](REFERENCE_ACCEPTANCE.md)

<a id="aud-019"></a>

### AUD-019 · P0 · Word Builder loses accepted words and results after restart

- **Evidence and reproduction** In the initial Word Builder build, find an accepted word in a scored tray and reload or force-stop. Reopening the game returns to setup. A completed result is available during the open session. [Initial result](audit-evidence/web-word-builder-result-en.png)
- **Affected files** [Word Builder screen](../lib/games/language/word_builder_screen.dart), [word validation](../lib/games/language/word_builder_rules.dart) and [scoped backup](../lib/core/storage/progress_backup.dart).
- **Expected** Preserve accepted words, completed trays and scores across offline restarts, keep the selected content language, and include saved progress in portable backup (§08, §18 and §24).
- **Actual** The route owns the run and accepted words. Process termination discards them. Backups cover the six earlier games.
- **Remediation** Commit each accepted word and finished tray. Validate stored words against the original generated tiles and versioned lexicon before rendering, and preserve Word Builder when replacing from an older backup scope.
- **Verified fix** Chrome and the Android emulator restored the exact next tray state with one accepted word. Both reopened the 100/100 result after another restart. Android exported and merged a v4 backup with completed sessions across all seven games. Eighty-two tests passed, including locale, accepted words, stale writes and wrong-spelling or duplicate import checks. [Chrome recovery](audit-evidence/web-word-builder-recovery-en.png) · [Android recovery](audit-evidence/android-word-builder-recovery.png) · [Saved result](audit-evidence/web-word-builder-persisted-result-en.png) · [Seven-game backup](audit-evidence/android-backup-seven-games.png)

<a id="aud-020"></a>

### AUD-020 · P1 · Word Builder vocabulary lacks independent language review

- **Evidence and reproduction** Select English or Vietnamese independently, build a word from visible tiles and compare its eligibility to the bounded lists in the source. `dart run tools/validation/replay_word_builder.dart 7 vietnamese starter` shows the exact rule vocabulary for a deterministic run. The automated oracle checks spelling representation and tile fit.
- **Affected files** [Bilingual content](../lib/games/language/word_builder_content.dart), [provenance manifest](../assets/manifest.json) and [reference acceptance](REFERENCE_ACCEPTANCE.md).
- **Expected** A licensed, versioned lexicon for each supported language with native-speaker review for word forms, accent conventions, sensitive terms and vocabulary depth (§10, §12 and §20).
- **Actual** LAN01 has an original finite reference compilation of 243 English and 307 Vietnamese entries. Automated checks verify encoding, glyphs and tile fit. Independent human review and production breadth are outstanding.
- **Remediation** Commission and record independent reviewers for both languages. Publish admission rules for inflected forms, Vietnamese monosyllables and regional spellings, then expand and regression-test the dataset before content acceptance.


## PRB02 verification

Water Sort raised the verified count to **8 playable, 8 free and 0 production-accepted**. All 89 automated tests passed. An independent replay conserved all liquid units and solved 3,000 generated arrangements across three tiers. A separate breadth-first oracle found shortest solutions for 20 starter boards during tests and solved the rendered release puzzles through the real tube controls. Chrome and Android reopened a 100/100 result. The recorded construction path sets the scoring allowance. A shorter solution also earns full points. Tap/click, keyboard controls, localized tube contents, per-layer symbols and a reset confirmation were exercised. [Rules checks](../test/water_sort_rules_test.dart) · [Chrome active board](audit-evidence/web-water-sort-active-en.png) · [Vietnamese dark board](audit-evidence/web-water-sort-vi-dark.png) · [Android result](audit-evidence/android-water-sort-result.png)

<a id="aud-021"></a>

### AUD-021 · P0 · Water Sort loses the arrangement and result on restart

- **Evidence and reproduction** On the initial playable build, open Water Sort, make a legal pour and reload or force-stop. Reopen Water Sort. Repeat after solving. [Initial result](audit-evidence/web-water-sort-result-en.png)
- **Affected files** [Game flow](../lib/games/problem_solving/water_sort_screen.dart), [session validation](../lib/games/problem_solving/water_sort_session.dart), [transactional storage](../lib/core/storage/reference_progress_sql.dart) and [backup format](../lib/core/storage/progress_backup.dart).
- **Expected** The game recovers the exact current arrangement, move count, undo state and completed score after process termination. Scoped export and import preserve those records.
- **Actual** The original arrangement, moves and result existed only within the live route.
- **Remediation** Save a versioned generation seed and legal action history. Replay and validate every action, enforce stale-write protection, and verify the exact state after restart and backup recovery.
- **Verified fix** Chrome and the Android emulator restored the same arrangement after one pour. Chrome also restored undo and kept the spent pour in the counter. Both reopened the 100/100 score. Android DocumentsUI exported and merged ten sessions with completed runs from all eight games. Automated checks rejected forged completion, invalid move history and stale writes. [Chrome recovery](audit-evidence/web-water-sort-recovery-en.png) · [Android recovery](audit-evidence/android-water-sort-recovery.png) · [Saved result](audit-evidence/web-water-sort-persisted-result-en.png) · [Eight-game backup](audit-evidence/android-backup-eight-games.png)

<a id="aud-022"></a>

### AUD-022 · P2 · Water Sort move counter overflows with enlarged Vietnamese text

- **Evidence and reproduction** Run the focused widget test with Vietnamese at 200% text scale in a 320 px viewport with one hundred or more pours. The original setup rendered a horizontal overflow of 60 px once the count message grew.
- **Affected files** [Water Sort content and counter](../lib/games/problem_solving/water_sort_screen.dart) and [layout regression](../test/water_sort_screen_test.dart).
- **Expected** The move count can wrap, and all tubes and interactions remain reachable.
- **Actual** A fixed headline row allowed the localized count to extend past its available width.
- **Remediation and retest** Use a wrapping headline with adaptive height. The focused test and complete suite passed, and the Vietnamese dark screen was inspected in a narrow Chrome viewport. [Vietnamese screen](audit-evidence/web-water-sort-vi-dark.png)


## PAT01 verification

Pattern Matrix raised the count to **9 playable, 9 free and 0 production-accepted**. A separate oracle exhausted all candidate cells for 3,000 matrices across three tiers and both axes. Each matrix had exactly one solution within its published grammar. The Chrome release build solved ten advanced matrices from the rendered clues and the Android emulator solved six starter matrices. Both restored the next board and option order after restart and reopened 100/100. The Android document picker exported and merged eleven sessions, including completed runs from all nine games. An unscored example, explanations per attribute, positional semantics and Vietnamese text at 200% were exercised. All 95 checkpoint tests passed. A fresh Windows release also opened the native app window. [Oracle](../test/pattern_matrix_rules_test.dart) · [Browser and Android harness](../tools/qa/pattern_matrix_smoke.py) · [Chrome board](audit-evidence/web-pattern-matrix-active-en.png) · [Chrome explanation](audit-evidence/web-pattern-matrix-review-en.png) · [Android recovery](audit-evidence/android-pattern-matrix-recovery.png) · [Nine-game backup](audit-evidence/android-backup-nine-games.png)

<a id="aud-023"></a>

### AUD-023 · P1 · Pattern Matrix was unreachable in the narrow layout

- **Evidence and reproduction** Open the first PAT01 build on the Android emulator. Scroll the home screen through Progress backup. The accessibility tree contained the other eight game launches and the backup button. On desktop Chrome the same build exposed Pattern Matrix.
- **Affected files** [Home layout](../lib/app/cognivia_app.dart) and [real runtime launch checks](../tools/qa/pattern_matrix_smoke.py).
- **Expected** Every playable title is reachable in each supported viewport.
- **Actual** Wide and narrow home layouts carried duplicate button lists. The first PAT01 implementation added its button to the wide list.
- **Remediation and retest** Build the controls from one ordered list consumed by both layouts. The Android emulator launched and finished the game. A narrow Chrome viewport also opened the Vietnamese board. [Android board](audit-evidence/android-pattern-matrix-active.png) · [Vietnamese board](audit-evidence/web-pattern-matrix-vi-dark.png)

<a id="aud-024"></a>

### AUD-024 · P1 · Pattern Matrix had corrupt Vietnamese labels and incomplete Web button names

- **Evidence and reproduction** On the first rendered PAT01 release builds, inspect the Vietnamese route strings and the English Web accessibility tree. The Android tree contained strings such as `Row 1, column 1: 2 ? triangle`. After correcting the localization literals, a Chrome inspection still found no named button roles for the four choices until the labels were attached inside the buttons.
- **Affected files** [English strings](../lib/l10n/app_en.arb), [Vietnamese strings](../lib/l10n/app_vi.arb), [option semantics](../lib/games/patterns/pattern_matrix_screen.dart) and [locale regressions](../test/pattern_matrix_screen_test.dart).
- **Expected** Both languages display valid glyphs and expose a named, actionable choice for every option.
- **Actual** A Windows text-writing step replaced new non-ASCII characters with question marks. Web option descriptions were exposed separately from their button role.
- **Remediation and retest** Preserve UTF-8 in localization writes and test representative Vietnamese literals. Place labels on the existing Material buttons' contents so the role and name merge. Chrome used the named buttons to solve the advanced run and exposed localized Vietnamese option names. Android exposed the same English descriptions. [Chrome board](audit-evidence/web-pattern-matrix-active-en.png) · [Vietnamese board](audit-evidence/web-pattern-matrix-vi-dark.png)


## MUL01 verification

Dual Task completes the playable reference set at **10 playable, 10 free and 0 production-accepted**. An independent check verified target and parity balance and overlapping cue windows across 3,000 seeded schedules. The automated suite passed 103 tests. Chrome and the Android emulator each solved eight pairs at 100/100, recovered the exact next pair after restart, and reopened the completed result. Chrome additionally exercised two actionable staggered cues with an actual timing window, rendered the Vietnamese dark view, and relaunched offline with its origin stopped. The v4 Android round-trip included all ten games. [Rules tests](../test/dual_task_rules_test.dart) · [Runtime harness](../tools/qa/dual_task_smoke.py) · [Timed review](audit-evidence/web-dual-task-timed-review-en.png) · [Vietnamese board](audit-evidence/web-dual-task-vi-dark.png) · [Android result](audit-evidence/android-dual-task-result.png) · [Ten-game backup](audit-evidence/android-backup-ten-games.png)

<a id="aud-025"></a>

### AUD-025 · P2 · Dual Task cues initially appeared while their choices looked disabled

- **Evidence and reproduction** Load a self-paced Dual Task pair and capture the first frame where the number and spatial signal appear. The first Chrome implementation rendered both cues with low-contrast disabled buttons during their visual transition. [First implementation](audit-evidence/web-dual-task-initial-en.png)
- **Affected files** [Dual Task cue controls](../lib/games/multitasking/dual_task_panels.dart), [frame timing](../lib/games/multitasking/dual_task_screen.dart) and [timing and layout tests](../test/dual_task_screen_test.dart).
- **Expected** The choices look actionable in the same rendered frame as their cues. Timed scoring starts from each cue's rendered frame and ignores paused time.
- **Actual** Cue visibility and Material's enabled-state fade updated independently. The cue was visible with controls still styled as disabled.
- **Remediation and retest** Derive cue and choice visibility from the same state and remove the visual enable animation in both response panels. Keep post-frame domain validation and the separate time windows. The new render shows both active controls at full contrast, and the timed-pause test preserves the pre-pause latency while excluding the interrupted sample. [Corrected screen](audit-evidence/web-dual-task-active-en.png) · [Timed feedback](audit-evidence/web-dual-task-timed-review-en.png)


<a id="aud-026"></a>

### AUD-026 · P1 · Runtime catalog and filters depended on duplicated screen configuration

- **Evidence and reproduction** At revision 0bd2944, inspect the hand-wired launches in the app shell and the separate game-name switch in the backup preview. The home listed direct launches. There was no searchable Games route or shared skill and mode metadata. The earlier missed narrow PAT01 route shows the runtime impact of catalog drift.
- **Affected files** [App navigation](../lib/app/cognivia_app.dart), [game definitions](../lib/games/framework/game_definition.dart), [localized names](../lib/l10n/game_copy.dart), [Games screen](../lib/features/library/game_library_screen.dart) and [scoped backup preview](../lib/features/backup/progress_backup_screen.dart).
- **Expected** A stable typed game registry drives navigable games and accurately reports their metadata and availability (§05, §08 and §09).
- **Actual** The earlier app repeated game labels between screens, passed every store separately through the home presentation layer, and offered no search or capability filters.
- **Remediation in place** Registered the ten verified IDs with skills, free access, input and cue types, version information and relevant modes. An exhaustive route switch now binds their existing implementations. Home, the library and backup names share the definitions. Chrome verified all ten unique titles, the untimed filter and an accent-insensitive Vietnamese search that opened Pattern Matrix. The Android emulator also reached all ten titles and launched Dual Task. All 106 automated tests passed. Duration and difficulty search, favorites and recent play, the rest of the catalog and supported modes remain open. [Desktop library](audit-evidence/web-game-library-en.png) · [Vietnamese search](audit-evidence/web-game-library-search-vi-dark.png) · [Android library](audit-evidence/android-game-library.png)


## AUD-005 follow-up · Native billing feasibility

An isolated, locally signed x64 Android release with the maintained Flutter plugin compiled, installed and returned Play Billing availability on the API 35 emulator. The probe package is distinct from the Cognivia application and only checks connectivity. One attempt timed out during emulator startup contention. A sequential retry and the current probe both reported availability. Product discovery, offers, purchase, restore, acknowledgement, verification and revocation still lack store-backed evidence. AUD-005 remains a P0. [Executable probe](../tools/qa/probe_native_billing.py) · [Rendered connectivity result](audit-evidence/android-play-billing-probe.png) · [Subscription policy and dependencies](SUBSCRIPTION_POLICY.md)


<a id="aud-027"></a>

### AUD-027 · P1 · App preferences reset on termination

- **Evidence and reproduction** In the pre-settings build, switch the home language to Vietnamese, force-stop, and relaunch. The UI returns to the system language. Theme, text scale and reduced motion only follow system values.
- **Affected files** [App shell](../lib/app/cognivia_app.dart), [settings controls](../lib/features/settings/settings_screen.dart) and [SQLite migration](../lib/core/storage/memory_sql_store.dart).
- **Expected** User-selected preferences persist offline, respect system accessibility settings, and leave saved game progress intact.
- **Actual** The language picker wrote only to widget state. The app exposed no local theme, text or motion preferences.
- **Remediation and retest** Persist all four preferences in schema v4, report write failures and allow retry. Chrome and Android recovered the same Vietnamese dark settings, larger text and reduced motion after restart. Android preserved 14 snapshots and the backup round-trip across all ten games during upgrade. The browser regression verified keyboard navigation, storage degradation and relaunch from the offline cache. All 111 automated tests passed. [Chrome settings](audit-evidence/web-settings-recovery-vi-dark.png) · [Android settings](audit-evidence/android-settings-recovery-vi-dark.png) · [Startup and restart checks](../tools/qa/settings_smoke.py)


## AUD-008 follow-up · Memory Grid difficulty suggestion

Memory Grid now reads its latest comparable completed self-paced sessions and proposes at most one tier change. The player must apply the suggestion and can still start any tier manually. Two severe failures can suggest recovery. Moving up requires at least three comparable completed sessions and the filtered score threshold. Chrome independently completed fifteen boards across three perfect Starter sessions, reloaded to reconstruct the recommendation, and applied it to reach a five-mark Standard board. The 116-test suite includes increasing, inconsistent, novice, repeated-failure and separately timed histories. The shared adaptive engine, training plans, target-rate playtesting, progression and Mind Garden remain open. [Policy](ADAPTIVE_DIFFICULTY.md) · [Browser evidence](audit-evidence/web-memory-difficulty-recommendation-en.png) · [Standard board](audit-evidence/web-memory-difficulty-standard-en.png)

## AUD-008 follow-up · Quick Addition difficulty suggestion

Quick Addition now derives adjacent tier suggestions from distinct completed decks at the most recent comparable tier. Three distinct decks with at least 90% correct on each can suggest promotion. Two distinct decks with at most 50% correct on each can suggest recovery. Scoring uses exact counts through the normal replay rules. Repeated seeds and ongoing attempts contribute no evidence. Chrome answered 36 Starter questions correctly, reloaded, opted into Standard, confirmed manual override, and completed two 16-question decks with all questions skipped. The app then offered Starter and opened its 12-question deck after consent. A targeted unit regression covers tier boundaries and incomplete and repeated decks. Target-rate playtesting and broader adaptation remain open. [Policy](ADAPTIVE_DIFFICULTY.md) · [Browser reproduction](../tools/qa/quick_addition_adaptive_smoke.py) · [Promotion capture](audit-evidence/web-addition-promotion-en.png) · [Recovery capture](audit-evidence/web-addition-recovery-en.png)


## AUD-010 follow-up · Original audible feedback

The first audio increment includes three original short PCM clips with reproducible source and recorded SHA-256 hashes. Memory Grid uses outcome-specific cues and a completion cue. Settings provides an independent opt-in with preview. Chrome finished actual playback from both the preview and game feedback and restored the enabled setting after reload. Android AudioService recorded a native SoundPool voice starting from the release build's preview. Windows compiled and opened the native window with its local audio bridge. The iOS bridge remains unbuilt in this environment. All 118 automated tests passed. Physical listening and timing, audio in the other nine games, music, haptics, category palettes, and garden ambience remain open. [Audio guide](AUDIO_GUIDE.md) · [Assets](../assets/manifest.json) · [Chrome audio settings](audit-evidence/web-feedback-sound-settings-en.png) · [Android audio settings](audit-evidence/android-feedback-sound-settings.png)


<a id="aud-028"></a>

### AUD-028 · P1 · Saved results only exposed the latest result per game

- **Evidence and reproduction** On the pre-history revision, complete multiple sessions and reopen the game. The route shows only its latest result. Older records are present in a backup but cannot be browsed in the app.
- **Affected files** [History query](../lib/core/storage/completed_game_history_sql.dart), [history screen](../lib/features/insights/history_screen.dart) and [session database](../lib/core/storage/memory_sql_store.dart).
- **Expected** The free edition can browse completed sessions, with original game scores, locale-aware dates, difficulty and timed status.
- **Actual** SQLite preserved older raw inputs. No player-facing history combined the two session schemas.
- **Remediation and retest** Added indexed, bounded history pages for the ten game formats. Recompute results from saved inputs and filter by title. A same-timestamp regression crosses both tables without skipping or duplicating a result. Chrome and Android each completed a real 500/500 session and opened the saved row. Chrome also verified the empty state and title filter. [Chrome evidence](audit-evidence/web-session-history-en.png) · [Android evidence](audit-evidence/android-session-history.png)

Personal bests now compare completed sessions within one game's difficulty, timing rules, cue or language variant and scoring version. Equal scores retain the newer completion. Chrome solved a real 500/500 Memory Grid session, reloaded and found its self-paced Starter record, and verified an empty record view for unplayed Logic Grid. A two-page test checks that unlike records stay in their own groups. [Aggregation](../lib/features/insights/personal_records.dart) · [Chrome personal best](audit-evidence/web-personal-bests-en.png)

The free History route exports completed results as CSV and versioned JSON from one SQLite snapshot, for all games or the selected title. Exports retain session ID, game ID, UTC completion, tier, timing, variant, scoring version, score and maximum. The Chrome harness downloaded and parsed both files from a newly played 500/500 record. Android DocumentsUI saved four matching rows in both formats. An automated test exports 105 rows across a page boundary. Existing progress backup continues to carry the underlying game inputs and supports restore. [Contract and limits](HISTORY_EXPORT.md) · [Chrome export screen](audit-evidence/web-history-export-en.png)

Insights now shows local activity for the last 7, 30 or 365 dates, with a count of completed sessions, active dates and per-date completions. A single indexed SQLite query covers both completed-game schemas. An unfinished game, practice without a saved entry, and records later than the requested instant contribute nothing. The query uses local calendar boundaries, and the screen identifies the device time zone as the basis for display. Chrome moved from an empty state to one completed session after actual five-round play, then loaded the two longer windows offline. The Android emulator recovered 10 saved completions on one day after force-stop. SQL tests cover matching timestamps across schemas, midnight endpoints and the current-time boundary. A 320 px Vietnamese widget test exercises 200% text, retry and an empty window. Measured training minutes, per-round CSV metrics, skill balance, heatmaps and comparable score trends remain open. [Browser and Android verification](../tools/qa/primary_navigation_smoke.py) · [Chrome activity](audit-evidence/web-training-activity-en.png) · [Vietnamese empty state](audit-evidence/web-training-activity-empty-vi-dark.png) · [Android activity](audit-evidence/android-training-activity.png)

New Memory Grid sessions now record visible board preview and recall time. The 7-, 30- and 365-day summaries show measured time and coverage among completed sessions. Chrome paused for 6.5 seconds, reopened the exact first board, completed five rounds at 500/500 and recorded 2,748 ms over 10,329 ms of wall time. The year view loaded offline. A fresh narrow dark Vietnamese profile imported the v8 file and showed the same duration. The Android API 35 release recovered the same board after seven seconds on Home and a force-stop, finished at 500/500 and reopened Insights with 25 seconds measured in 1 of 14 completions. DocumentsUI exported the exact 25,241 ms and one separately scoped assessment, then re-imported the v8 file with no duplicate writes. Existing results keep unknown time. The nine other reference games, comparable score trends and the wider Insights requirements remain open. [Chrome harness](../tools/qa/training_time_smoke.py) · [Chrome Insights](audit-evidence/web-training-time-en.png) · [Vietnamese restore](audit-evidence/web-training-time-vi-dark-restored.png) · [Android mixed history](audit-evidence/android-training-time.png) · [Android v8 preview](audit-evidence/android-training-time-backup-v8.png)

Free history CSV and JSON now include exact recorded milliseconds when the snapshot contains measured time. JSON version 2 uses null for unknown time and CSV leaves the cell empty. The older format remains valid for completely unmeasured snapshots. In a second Chrome replay, CSV, JSON and the v8 backup matched, with the same duration displayed offline and after import. Android exported 25,241 ms through both native file destinations and retained unknown duration for the 13 other completions. [History export contract](HISTORY_EXPORT.md) · [Version and null handling tests](../test/history_export_test.dart) · [Android history export](audit-evidence/android-history-active-time-export.png)

Ordinary Quick Addition now contributes active question time. The Chrome release paused for four seconds, reopened the exact second question and finished at 100/100. It exported 1,295 measured milliseconds over 7,047 ms of wall time. A fresh Chrome profile restored the v9 file and reproduced the value in CSV and JSON and in the offline activity summary. The Android emulator backgrounded and force-stopped at the second question, resumed it exactly and reopened the completed 100/100. DocumentsUI exported 80,103 ms for Quick Addition, 25,241 ms for Memory Grid and one unmeasured assessment in its separate scope. Re-import wrote no duplicates. A separate Chrome assessment still scored 92/100 without adding history or XP and transferred through the existing v7 assessment format. [Quick Addition reproduction](../tools/qa/quick_addition_smoke.py) · [Restored Insights](audit-evidence/web-quick-addition-time-restored.png) · [Android checkpoint](audit-evidence/android-quick-addition-time-checkpoint.png) · [Android v9 preview](audit-evidence/android-training-time-backup-v9.png) · [Assessment reproduction](../tools/qa/addition_assessment_smoke.py)

Logic Grid active time now follows the same Insights and export contract. Chrome classified clues, recovered both saved assignments after a deliberate pause and reload, solved the remaining board at 100/100 and reopened the score. The v10 backup and CSV and JSON exports contained the same 7,932 ms over a 13,313 ms wall-time interval. The 365-day summary refreshed offline. The guided practice remained outside the scored history. Android recovered both assignments after backgrounding and force-stop, then reopened the 100/100 result. DocumentsUI exported 39,254 ms for Logic Grid with the two other measured games and one separate assessment. Re-importing all 16 completed sessions produced no duplicate writes. [Logic Grid harness](../tools/qa/logic_grid_smoke.py) · [Offline summary](audit-evidence/web-logic-grid-training-time.png) · [Android checkpoint](audit-evidence/android-logic-grid-time-restored.png) · [Android v10 backup](audit-evidence/android-training-time-backup-v10.png)

The game filter in Insights and Session history now exposes basic Score trends. It groups by title, tier, timing, cue or language variant, scoring version and maximum points. Recent scores retain their original scale and read from oldest to newest. Chrome showed insufficient data after one completed Memory Grid session, then reopened real 500/500 and 0/500 in order with networking disabled. Android rendered the four saved comparable Starter, self-paced completions. A 320 px Vietnamese widget test checked 200% text and chronological score order. Advanced comparisons and physical screen-reader verification remain open. [Browser and Android harness](../tools/qa/history_smoke.py) · [One-session state](audit-evidence/web-score-trends-single-session.png) · [Offline score sequence](audit-evidence/web-score-trends-comparable-en.png) · [Android sequence](audit-evidence/android-score-trends-comparable.png)

## AUD-011 follow-up · Measured local Web baseline

In an unthrottled loopback release test, five fresh Chrome contexts reached the enabled home launch in a median 422.4 ms. Memory Grid setup was actionable at a median 678.8 ms. The benchmark recorded 211 visible animation-frame intervals during five solved rounds. The p95 interval was 5.6 ms, with a 27.9 ms maximum. It collected no LCP value from the rendered CanvasKit app. These are desktop browser measurements. Physical mobile frame duration, sustained memory and battery behavior still need device measurements. [Raw measurements](audit-evidence/web-local-performance.json) · [Method and limitations](QA_REPORT.md#local-web-performance-baseline)


## AUD-008 follow-up · Persistent Mind Garden starter

The free starter includes an editable 5 × 6 plot with four original decor designs. Ferns and stones are available immediately. Flowers unlock after completion in one primary skill family, and a two-cell pond unlocks after three. Verified progress cannot duplicate inventory. Players can preview placement, select an item from the labeled list, move or store it, rotate a pond, and undo the previous committed edit. SQLite prevents stale edits and preserves placement and undo across restart. Chrome earned flowers through a real Memory Grid completion, rejected an overlap, preserved three artifacts through reload and undid the last placement. Android restored and undid a fern after force-stop. The suite passed 123 tests, including collision, boundary, invalid import, 200% Vietnamese text and unlock consistency. Full XP, campaigns, garden backup, expansion, hardware accessibility, and physical audio remain open. [Garden rules](GARDEN_ECONOMY.md) · [Chrome layout](audit-evidence/web-mind-garden-restored-en.png) · [Android layout](audit-evidence/android-mind-garden-restored.png)


<a id="aud-029"></a>

### AUD-029 · P0 · Garden layout was excluded from manual backups

- **Evidence and reproduction** In the first garden build, place an item and export progress. Import into a fresh browser profile. Version 4 carries the supported games and their sessions. The garden starts empty.
- **Affected files** [Backup encoding](../lib/core/storage/progress_backup.dart), [garden validation](../lib/features/garden/garden_backup.dart), [atomic restore](../lib/core/storage/garden_sql.dart), [backup preview and confirmation](../lib/features/backup/progress_backup_screen.dart).
- **Expected** A supported backup can transfer placed decor, durable undo and earned inventory, with an explicit impact preview and atomic restore. Older backup files preserve existing garden data.
- **Actual** The local garden survived restarts through SQLite. Manual transfers covered game sessions only.
- **Remediation and retest** Use version 5 when a garden document is present. Chrome independently earned flowers, placed three items, downloaded the actual checksummed file, and restored the exact layout and undo in a fresh profile. The Android system picker exported and re-imported a v5 file containing a placed item. Unit tests covered legacy scope, duplicate merge and forged checksums with collision and unauthorized placement. All 125 tests passed. [Chrome file preview](audit-evidence/web-garden-backup-preview-en.png) · [Chrome fresh-profile restore](audit-evidence/web-garden-backup-restored-en.png) · [Android file preview](audit-evidence/android-backup-garden-v5.png)


## AUD-008 follow-up · Local Journey progression

Journey displays locally earned experience, account-local level and two starter milestones. Awards commit atomically with completion and are unique per game and session. Policy v1 gives 10 XP up to 50 per UTC day. A completed sixth session remains playable and retains its result. Existing completions and imported sessions enter the same bounded ledger, and repeated restore or a lost acknowledgment cannot duplicate an award. Chrome completed Memory Grid once, earned 10 XP, and opened the same Journey and garden inventory after reload. Android populated Journey from saved native history after a schema v7 upgrade. All 128 tests passed, including native duplicate writes, UTC rollover, cap and old-version preservation. Mastery, long-term goals, standalone reward portability and campaign content remain open. [Policy](PROGRESSION.md) · [Chrome Journey](audit-evidence/web-journey-earned-en.png) · [Android Journey](audit-evidence/android-journey-earned.png) · [Release checklist](RELEASE_CHECKLIST.md)

<a id="aud-030"></a>
### AUD-030 · P1 · Logic Grid lacked a playable tutorial and its first guided build misrouted a browser tap

- **Evidence and reproduction** On `75f3992`, open Logic Grid and inspect setup. The only play action starts a scored puzzle. On the first guided Chrome build, complete the two highlighted clues and activate **House for Kai, Choose** using the semantic target. Its reported bounds overlapped the stale **Done with practice** target. The tap exited to setup before opening Kai’s house menu.
- **Affected files** [Logic Grid screen](../lib/games/logic/logic_grid_screen.dart), [runtime capability](../lib/games/framework/game_definition.dart), [Chrome and Android harness](../tools/qa/logic_grid_smoke.py) and [widget regression](../test/logic_grid_screen_test.dart).
- **Expected** A first-time player can learn deduction on a separate unscored puzzle, act on the visible clue and finish using correctly positioned accessible controls. Practice leaves the scored difficulty, checkpoint, history and XP intact.
- **Actual** The previous implementation offered static setup instructions and graded scored clues. The first guided render reused semantic geometry when the two guided choices expanded into the full board.
- **Remediation and retest** Add a deterministic lesson with two staged clues, corrective feedback and an independently solvable board. Render only the actionable choice during the guided steps and rebuild the accessibility subtree at each stage change. Chrome deliberately chose a wrong house, recovered, solved the remaining clues and returned to setup with no saved result. It also completed and reopened a distinct scored puzzle at 100/100 after reload. Android completed the native practice layout. [First practice cue](audit-evidence/web-logic-grid-practice-first-en.png) · [Solved practice on Chrome](audit-evidence/web-logic-grid-practice-solved-en.png) · [Solved practice on Android](audit-evidence/android-logic-grid-practice-solved.png)

## AUD-010 follow-up · Feedback audio across ten references

All nine other references now use the original optional outcome and completion palette. Playback starts after a visible choice or durable result, and timed modes keep active measuring windows free from newly triggered feedback. Chrome performed real practice actions in all ten references and observed a decoded WAV reach its `ended` event in each. The harness checked silence before Reaction Tap's response and after only one Dual Task channel, and observed zero playback requests with sound muted. Android verified a native SoundPool preview after installing the release APK. Physical latency and listening quality, richer per-category assets, haptics, music, ambience and interruption testing remain open. [Observed Chrome media events](audit-evidence/web-reference-audio.json) · [Playback policy and source](AUDIO_GUIDE.md)

<a id="aud-031"></a>
### AUD-031 · P1 · Pattern Matrix practice requested a third-party font

- **Evidence and reproduction** Before the font fix, open Chrome with outbound requests blocked, launch **Pattern Matrix**, then choose **Practice**. CanvasKit requests a Noto Sans Symbols WOFF2 from `fonts.gstatic.com`. The bundled Roboto character map lacks U+2192, used in three cycle strings in each language.
- **Affected files** [English strings](../lib/l10n/app_en.arb), [Vietnamese strings](../lib/l10n/app_vi.arb), [pattern instructions](../lib/games/patterns/pattern_matrix_screen.dart), [browser coverage](../tools/qa/pattern_matrix_smoke.py).
- **Expected** English and Vietnamese practice instructions render from bundled resources after a cold offline launch and trigger no request to an outside host.
- **Actual** With the font host blocked, Chrome logged a failed request while presenting practice. Earlier scored-flow verification did not exercise these practice strings.
- **Remediation and retest** Express the same ordered cycles in words. All 440 strings in each catalog now map to bundled Roboto glyphs. With third-party requests blocked, Chrome exercised all ten practice routes, displayed the Vietnamese practice at 393 px in dark mode, and passed the cold offline regression. [Rendered practice](audit-evidence/web-pattern-matrix-practice-vi-dark.png) · [Outcome playback evidence](audit-evidence/web-reference-audio.json)

## AUD-008 follow-up · Durable Daily Training

Daily Training now allocates three seeded self-paced Starter sessions from the nine eligible reference games. SQLite records each slot, assignment and exact checkpoint ID. A completed Free Play session cannot satisfy an unlinked activity. Skip and replacement preserve existing checkpoints. Chrome replaced an activity, cold-relaunched while the origin was stopped, resumed the same board, scored 500/500 and reopened the final summary with one completed and two skipped activities. Android force-stopped, resumed the exact second board and scored 500/500. The 393 px Vietnamese dark screen was rendered. Tests cover stale revisions, local date rollback and exact linking for both Memory Grid and reference-game storage. Cross-device plan transfer and the remaining training modes are open. [Policy and scope](DAILY_TRAINING.md) · [Recovered Chrome plan](audit-evidence/web-daily-training-resumed-en.png) · [Recovered Android plan](audit-evidence/android-daily-training-resumed.png) · [Reviewed Vietnamese layout](audit-evidence/web-daily-training-vi-dark.png)

<a id="aud-032"></a>
### AUD-032 · P2 · Adding a home activity moved backup outside the desktop accessibility viewport

- **Evidence and reproduction** On the first Daily Training build, open Home at 1280 × 800, play a Memory Grid session, and select **Done**. The accessible tree exposes Journey as the last home action. **Progress backup** is below the initial viewport in the full-width vertical stack.
- **Affected files** [Home layout](../lib/app/cognivia_app.dart) and [desktop backup verification](../tools/qa/web_smoke.py).
- **Expected** The desktop layout exposes the main play and training actions, library and progress controls at the tested size. Buttons wrap for smaller screens and larger text.
- **Actual** Adding an action moved backup out of the initial accessible tree and made the long list push the illustration down the page.
- **Remediation and retest** Keep Memory Grid and Daily Training next to the hero, wrap the other reference games and progress links, and position the original artwork beside the opening content on desktop. Chrome verified keyboard launch, the backup round trip and a narrow Vietnamese view on the release build. [Desktop home](audit-evidence/web-home-en.png) · [Narrow home](audit-evidence/web-mobile-home-vi-dark.png)

<a id="aud-033"></a>
### AUD-033 · P0 · Manual backup dropped Daily Training and standalone Journey records

- **Evidence and reproduction** On `d094006`, finish a daily activity and skip another, export progress, and import into a separate profile. The backup contains game data and eligible garden data. The payload omits plan state. If an older restore replaced the completed input rows, the associated Journey points disappear on transfer.
- **Affected files** [Backup envelope](../lib/core/storage/progress_backup.dart), [progression validation](../lib/core/storage/progression_backup.dart), [atomic transfer](../lib/core/storage/progression_backup_sql.dart), [restore and preview](../lib/features/backup/progress_backup_screen.dart).
- **Expected** A scoped backup restores daily assignments and states, matching unfinished checkpoints, and earned rewards, with preview, merge, replace and cross-version compatibility.
- **Actual** The previous export could replay rewards from completed game inputs. The daily plan and standalone reward ledger existed only in the original database.
- **Remediation and retest** Add a version 6 scope with strict plan and reward validation, immutable local award identities, UTC cap checks and exact checkpoint reconciliation. Old scopes preserve local plans. Chrome wrote a real file with the origin offline and restored one completed and two skipped activities and the same 10 XP in a fresh profile. Android exported and reopened five Journey records and three daily activities through DocumentsUI. Automated cases prove restore after raw history was replaced, checkpoint resume, idempotence, cap and invalid data with a fresh checksum. [Storage and restore](STORAGE_AND_MIGRATIONS.md) · [Chrome preview](audit-evidence/web-progression-backup-preview-en.png) · [Android preview](audit-evidence/android-progression-backup-preview.png)

<a id="aud-034"></a>
### AUD-034 · P0 · Players could not reset all local progress

- **Evidence and reproduction** On `afa6bcb`, play a game and open **Settings** or **Progress backup**. The available controls export, merge or replace records. Confirmed replacement still preserves earned Journey awards and scoped local data.
- **Affected files** [Local database](../lib/core/storage/memory_sql_store.dart), [user-facing storage controls](../lib/features/backup/progress_backup_screen.dart), [backup store contract](../lib/core/storage/progress_backup.dart).
- **Expected** A player can explicitly reset local gameplay, daily plans, XP and the garden, and can cancel before deletion. The operation is atomic and the app states which data is affected.
- **Actual** The app supported per-session discard and scoped restore. It had no end-to-end reset for the local progress domains.
- **Remediation and retest** Add **Reset local progress** with an explicit destructive confirmation and default keyboard focus on Cancel. Reset the five progress tables in one transaction. Chrome canceled with a real 500/500 result present, then confirmed in its disposable profile and reopened empty history, Journey, Daily Training and garden. The user's chosen dark preference stayed active and a saved v6 file restored the result. Unit tests verify stale-session rejection, repeated reset and rollback when the last deletion fails. [Storage contract](STORAGE_AND_MIGRATIONS.md) · [Rendered confirmation](audit-evidence/web-local-reset-confirmation-en.png)

<a id="aud-035"></a>
### AUD-035 · P0 · Android bundle builds implicitly used the QA application identity and key

- **Evidence and reproduction** Before the signing split, inspect `android/app/build.gradle.kts` and invoke `flutter build appbundle --release`. The only configured application ID is `com.example.cognivia`, and the release build type uses the debug signing config.
- **Affected files** [Android Gradle configuration](../android/app/build.gradle.kts), [generated artifact and key ignores](../android/.gitignore), [signing and verification instructions](ANDROID_SIGNING.md).
- **Expected** Store bundles require an approved application identity and signing inputs, and QA APKs can remain installable for local tests with a recognizable version suffix.
- **Actual** The default release path carried the local QA identity and debug signer regardless of distribution intent.
- **Remediation and retest** Make distribution mode explicit for bundles. Reject missing identity or signing inputs and an Android debug certificate. Verify an isolated, locally signed bundle using a test identity and JDK signature checks over all 84 payload entries. Android tooling confirmed the local APK package and `-qa` suffix. Owner-approved store identity, signing, billing and store evidence remain open under AUD-006. [Signing contract and exact inputs](ANDROID_SIGNING.md)

<a id="aud-036"></a>
### AUD-036 · P1 · Primary product destinations lacked a persistent navigation shell

- **Evidence and reproduction** On `2e86d52`, open the app and follow the Games, Daily Training, Session history and Journey launchers. Each opens a separate route. Switching destinations requires returning to the original home screen. The specified five primary destinations have no persistent selector.
- **Affected files** [App shell](../lib/app/cognivia_app.dart), [navigation](../lib/app/primary_navigation.dart), [Insights entry](../lib/features/insights/history_screen.dart), [localized navigation](../lib/l10n/app_vi.arb).
- **Expected** Home, Train, Games, Insights and Journey are reachable from a consistent primary navigation surface. Deep play and modal actions retain their normal Back behavior, and all five destinations expose localized semantics.
- **Actual** Each implemented surface had a working direct route. No common navigation remained available between primary destinations.
- **Remediation and retest** Add the five local destinations to a shared tab shell and keep the existing home routes. Chrome entered Train with the keyboard, completed a game from Games, then read its actual score in Insights and XP in Journey. The widget regression verifies Vietnamese and 200% text at 320 px, including system Back to Home. The Android release exposes all five tab names through the native accessibility tree. [Browser harness](../tools/qa/primary_navigation_smoke.py) · [Rendered Insights](audit-evidence/web-primary-navigation-insights-en.png) · [Rendered Vietnamese training](audit-evidence/web-primary-navigation-train-vi-dark.png)

<a id="aud-037"></a>
### AUD-037 · P1 · The lifecycle contract still depends on per-game screen state machines

- **Evidence and reproduction** At `f4596d8`, inspect the ten reference screens for `_load` or equivalent, pause/resume, save status, discard and result transitions. The ten screen sources span 596–820 lines each. In at least Color Conflict, Quick Addition, Mental Rotation, Reaction Tap, Word Builder and Water Sort, the screen embeds its own retry handling, storage status and preparation state alongside presentation.
- **Affected files** [Game screens](../lib/games/), [typed framework](../lib/games/framework/game_definition.dart), [storage adapters](../lib/core/storage/reference_game_store.dart), [app route factory](../lib/app/cognivia_app.dart).
- **Expected** Shared lifecycle contracts cover setup, tutorial, pause/resume, scoring, persistence, error recovery and result reporting while keeping mechanics and timing explicit.
- **Actual** The catalog, rules, storage compare-and-write and history have shared boundaries. Screen-level orchestration remains independent and has already required repeated per-game fixes and recovery work.
- **Remediation** Migrate verified screens incrementally to typed lifecycle components for common states, capture stale writes and interruptions in contract tests, and preserve mechanic-specific timing and visual feedback. [Framework and mode matrix](GAME_FRAMEWORK.md)

All ten reference games now use one typed checkpoint recovery state for save serialization, unavailable storage, retryable write failures and stale-session conflicts. Pattern Matrix and Dual Task can repeat the exact operation after a failure. A stale revision requires reloading the durable checkpoint. Tests cover overlapping writes, failure, exact retry and stale retry removal. Chrome replayed the migrated paths, including the actual Color Conflict deadline, the two timed Dual Task channels, the Logic Grid tutorial and exact reload, and cold offline Memory Grid recovery. The Android API 35 emulator independently recovered Quick Addition, Water Sort, Color Conflict, Pattern Matrix, Dual Task and Logic Grid after force-stop and reopened each saved 100/100. It also played five offline Memory Grid rounds and reopened the 500/500 result. Per-game clocks and pause and result orchestration remain in the screens. [Shared recovery contract](../lib/games/framework/session_storage_state.dart) · [Regression](../test/session_storage_state_test.dart)

Memory Grid uses a shared monotonic clock for measured practice time and commits an absolute total on pause and accepted answers. It stops at submission and excludes feedback, practice and time spent in the app background. Reopening only restores a committed interval total. The score and exposure clocks retain their existing rules. The widget regression simulated 45 seconds in the background and several longer pauses and feedback periods, then verified 13,000 ms from the active intervals and a 500/500 score. SQLite tests cover exact write retry, stale writes, schema v12 recovery and v8 restore. A sudden termination can lose the interval since the last saved pause or answer. Platform lifecycle callbacks may be skipped during an abrupt kill. [Clock implementation](../lib/games/framework/active_training_clock.dart) · [Lifecycle regression](../test/memory_grid_flow_test.dart) · [Flutter lifecycle behavior](https://api.flutter.dev/flutter/dart-ui/AppLifecycleState.html)

Quick Addition reuses that monotonic clock through the generic checkpoint store. The deterministic widget regression retained exactly 3,000 ms across pause, feedback, background and reopening. The storage regression merged a v9 archive twice, summed 8,600 ms from the two measured game formats and rejected measured time in an assessment row even when the checksum matched. The remaining eight game screens and their mode-specific time policies still need coverage. [Quick Addition lifecycle](../test/quick_addition_screen_test.dart) · [Versioned restore and aggregation](../test/quick_addition_storage_test.dart)

After restart, Android Insights showed 1 minute 45 seconds from 2 of 15 completions. The exact 105,344 ms total matched the real CSV, JSON and v9 file. [Android coverage summary](audit-evidence/android-training-time-two-games.png) · [Native history file check](../tools/qa/history_smoke.py)

Logic Grid saves elapsed time with checked and unchecked assignments and serializes pause-only writes through the same compare-and-write store. Time spent reviewing an incorrect check is excluded until a correction selector opens. The deterministic widget test confirmed the 75/100 and 100/100 scores and exactly 3,100 ms after excluding 30 seconds of pause and 15 seconds of feedback. A separate storage test restored the unchanged revision and assignments through v10, completed the restored board at 100/100 and rejected a stale time writer. [Logic Grid widget test](../test/logic_grid_screen_test.dart) · [Logic Grid storage test](../test/logic_session_storage_test.dart)

Color Conflict uses a separate prompt-exposure total in self-paced and timed play. Chrome deliberately paused, reopened the same card and scored 100/100 in both modes. The real v11 files held 1,395 and 1,385 measured ms, compared with 5,281 and 5,516 ms of wall time. Insights matched the saved summaries after a window change offline. The timed result still uses the original accuracy scale and a latency median limited to eligible cues. The widget regression verifies that a 10-second background interval adds zero time and the exact 5.5-second deadline still expires. [Color Conflict and Dual Task harness](../tools/qa/recovered_latency_smoke.py) · [Offline time summary](audit-evidence/web-color-conflict-active-time-insights.png) · [Self-paced result](audit-evidence/web-color-conflict-active-time-self-paced.png)

The Android API 35 emulator restored the same self-paced card after force-stop and completed it at 100/100. A native DocumentsUI export contained 52,523 measured ms for Color Conflict. Reimporting that v11 file preserved the 17 completed sessions and the separate assessment without duplicates. After another force-stop, Insights showed 3 min 17 sec from 4 of 17 completions, matching the 197,121 ms sum in the archive. [Android v11 import preview](audit-evidence/android-training-time-backup-v11.png) · [Android activity after force-stop](audit-evidence/android-training-time-four-games.png)

Mental Rotation stores measured decision time on pause, Back and selection. The widget regression retained exactly 3,100 ms with practice, two 10-second interruptions and 32 seconds of rotation feedback excluded. The storage regression replayed the original score and accepted an exact retry while rejecting a conflicting elapsed value at the same answer revision. Chrome opened the same shapes after Back and reload, reached 100/100, and matched the v12 archive's 1,472 ms over 8,047 ms of wall time to the offline Insights total. The narrow dark Vietnamese layout rendered localized shape descriptions. [Lifecycle test](../test/mental_rotation_screen_test.dart) · [Storage test](../test/mental_rotation_storage_test.dart) · [Chrome activity](audit-evidence/web-mental-rotation-active-time-insights.png)

Android recovered the exact next puzzle after force-stop and reopened the finished 100/100. DocumentsUI exported 16,864 measured ms for Mental Rotation in a v12 file and merged all 18 completions without duplicate writes. Insights recovered the sum of 213,985 ms and displayed 3 min 33 sec for 5 of 18 completions after another force-stop. The real CSV and JSON files both contained 18 matching rows and the exact measured sum. Older rows kept unknown duration. [Android and Chrome game harness](../tools/qa/mental_rotation_smoke.py) · [Android activity](audit-evidence/android-training-time-five-games.png) · [Android backup harness](../tools/qa/android_backup_smoke.py) · [Native export harness](../tools/qa/history_smoke.py)

Reaction Tap measures armed wait and response time, including the foreground portion of an interrupted trial. Pause persists that duration without creating a scored response. A recovered trial re-arms under the original rules. Deterministic tests kept interrupted time at revision zero and excluded eight background seconds. Finishing exactly at the deadline still produced a missed response with no median. Chrome solved eight trials at 100/100, matched the displayed median to the eight saved response samples, and showed 19,183 ms from a v13 file in Insights offline after 23,766 ms of wall time. Narrow dark Vietnamese accepted a pointer response. The Android emulator reopened 100/100 and its original median after force-stop. [Game harness](../tools/qa/reaction_tap_smoke.py) · [Widget regression](../test/reaction_tap_screen_test.dart) · [Stored phase and latency regression](../test/reaction_tap_storage_test.dart) · [Chrome activity](audit-evidence/web-reaction-tap-active-time-insights.png)

Android DocumentsUI merged its v13 file without duplicates and preserved 23,604 ms for Reaction Tap. The 19 completed sessions remained available after force-stop. Insights displayed the aggregate 3 min 57 sec from the six sessions with measured time. Both native history exports matched the exact 237,589 ms and retained unknown time for older records. [Android activity](audit-evidence/android-training-time-six-games.png) · [Native backup harness](../tools/qa/android_backup_smoke.py) · [Native history harness](../tools/qa/history_smoke.py)

Word Builder commits active composition time with each accepted word and on pause, while review, wall time in the background and practice stay outside the total. The widget regression retained 4,200 ms across 12 accepted words, a restored first tray, a ten-second pause and four three-second reviews. The storage regression merged a v14 Vietnamese draft twice and retained the same accented word, tiles and 1,400 ms. Chrome reopened the same English tray, rejected a duplicate and scored 100/100. It matched 3,288 ms from v14 to offline Insights after 9,235 ms of wall time. Narrow dark Vietnamese accepted `bà` through the rendered letter buttons. [Game harness](../tools/qa/word_builder_smoke.py) · [Widget regression](../test/word_builder_screen_test.dart) · [Stored Vietnamese draft](../test/word_builder_storage_test.dart) · [Chrome activity](audit-evidence/web-word-builder-active-time-insights.png)

The Android release restored the saved Word Builder tray and reopened 100/100 after force-stop. Its native v14 backup kept 123,078 ms for Word Builder and merged 20 sessions without duplicates. Insights reopened 6 minutes from 7 of 20 completions, matching 360,667 ms in the archive. [Android v14 activity](audit-evidence/android-training-time-seven-games.png)

Water Sort saves active time alongside legal pours and undo, stops when the board is solved, and preserves accumulated time when restarting the board. Browser recovery kept the exact poured arrangement, restored undo and solved the board via an independent seven-pour path after undo. The real v15 archive held 1,679 measured ms over 7,110 ms of wall time and matched offline Insights. The narrow dark Vietnamese screen rendered shape-coded tubes. Widget and SQLite regressions preserved the 98/100 undo example and the original 100/100 reset-and-replay example. [Water Sort harness](../tools/qa/water_sort_smoke.py) · [Chrome activity](audit-evidence/web-water-sort-active-time-insights.png) · [Widget regression](../test/water_sort_screen_test.dart) · [Storage regression](../test/water_sort_storage_test.dart)

Android solved the restored board in five independent pours and reopened 100/100 after force-stop. The native v15 file kept 24,987 ms for Water Sort and merged 21 sessions without duplicates. The aggregate 385,654 ms matched the recovered Insights display of 6 min 25 sec from 8 of 21 completions. [Android v15 activity](audit-evidence/android-training-time-eight-games.png)

Pattern Matrix now pauses and checkpoints a scored puzzle when the app becomes inactive, including when the current matrix has no answer. The widget regression excluded a 10-second background interval, 24 seconds of feedback and a practice round. It retained exactly 2,750 measured ms and the original 83/100 after one wrong choice. Chrome moved past a real pause, reopened the exact second matrix, solved ten Advanced matrices at 100/100 and matched 1,823 ms from v16 to offline Insights after 7,765 ms of wall time. The narrow dark Vietnamese screens showed localized rules and options. Android independently solved six Starter matrices and reopened the exact result after force-stop. [Pattern Matrix harness](../tools/qa/pattern_matrix_smoke.py) · [Lifecycle regression](../test/pattern_matrix_screen_test.dart) · [Chrome activity](audit-evidence/web-pattern-matrix-active-time-insights.png)

Android's native v16 file kept 12,698 ms for Pattern Matrix and merged 22 sessions without duplicates. After restart, Insights matched the 398,352 ms total and showed 6 min 38 sec from 9 of 22 completions. [Android v16 activity](audit-evidence/android-training-time-nine-games.png)

Dual Task now records active visible-pair time independently of the two response windows. The self-paced widget test saved a pause without committing a pair and recovered 1,500 ms after excluding a 10-second background interval. The timed test froze the original deadline and kept the already recorded response while omitting latency for the interrupted cue. The v17 SQLite test restored both modes at 100/100 with their proper median values. Chrome solved both full modes at 100/100, resumed the exact second pair, matched 10,496 ms timed and 1,646 ms self-paced to offline Insights, and verified that all 14 eligible timed samples still agreed with the two displayed medians. [Dual Task harness](../tools/qa/recovered_latency_smoke.py) · [Timed activity](audit-evidence/web-dual-task-active-time-timed.png) · [Self-paced activity](audit-evidence/web-dual-task-active-time-self-paced.png) · [Dual Task lifecycle tests](../test/dual_task_screen_test.dart)

Android independently solved eight Dual Task pairs, recovered the same next pair and reopened 100/100 after force-stop. Its v17 file kept 33,925 ms for the self-paced run. Reimport preserved 23 completed sessions and the separate assessment without duplicate writes. After another force-stop, Insights showed 7 min 12 sec from 10 of the 23 completions. Both actual history files matched the 23 records and the exact 432,277 ms total. Older sessions kept unknown time. [Android v17 activity](audit-evidence/android-training-time-ten-games.png) · [Native archive harness](../tools/qa/android_backup_smoke.py) · [Native history harness](../tools/qa/history_smoke.py)

<a id="aud-038"></a>
### AUD-038 · P1 · Shared UI ignored high contrast preferences

- **Evidence and reproduction** On `f4596d8`, open **Settings** and inspect visual accessibility choices. Toggle the device contrast preference on a supported platform. The settings schema and `MaterialApp` expose only the regular light and dark themes.
- **Affected files** [Theme](../lib/core/design/cognivia_theme.dart), [app theme selection](../lib/app/cognivia_app.dart), [settings control](../lib/features/settings/settings_screen.dart), [stored preferences](../lib/core/storage/app_settings.dart), [contrast tests](../test/high_contrast_theme_test.dart).
- **Expected** Players can choose a stronger palette, and a supported device high-contrast request also applies. Text and meaningful UI outlines meet the audited contrast targets in both brightness modes.
- **Actual** Reduced motion and text scaling were configurable. Contrast depended on the regular theme and the app did not respond to the platform high-contrast flag.
- **Remediation and retest** Add persisted opt-in with schema v10 and use Flutter's system high-contrast theme hook. Test six text pairs at 7:1 and the outline pair at 3:1 in each brightness mode. The widget test verifies the system flag selects the matching palette. Chrome reload and the Android API 35 emulator force-stop recovered the selected preference alongside Vietnamese, dark appearance and large text. This verifies the tested shared palette roles. Individual game artwork and physical assistive technology need separate review. [Flutter system setting handling](https://api.flutter.dev/flutter/widgets/MediaQueryData/highContrast.html) · [W3C text contrast](https://www.w3.org/WAI/WCAG21/Techniques/general/G17) · [W3C non-text contrast](https://www.w3.org/WAI/WCAG22/Understanding/non-text-contrast.html)

<a id="aud-039"></a>
### AUD-039 · P3 · Sound settings copy still described Memory Grid only

- **Evidence and reproduction** Open **Settings** in English or Vietnamese after `2b81e36`. The sound help mentions Memory Grid only, while the audio harness observes playback in all ten references. The Vietnamese help also uses a different translated title from the game library.
- **Affected files** [English strings](../lib/l10n/app_en.arb), [Vietnamese strings](../lib/l10n/app_vi.arb), [sound verification](../tools/qa/feedback_audio_smoke.py).
- **Expected** Both languages clearly describe the feedback sound toggle for the games it affects.
- **Actual** The copy still describes the first single-game audio increment.
- **Remediation and retest** Update both catalogs to describe short sounds for game feedback and results. Open the localized Settings route and verify the new visible text. [Rendered Vietnamese settings](audit-evidence/web-settings-contrast-vi-dark.png)

<a id="aud-040"></a>
### AUD-040 · P2 · The iOS launch image remained an invisible template asset

- **Evidence and reproduction** At `427ceee`, inspect the launch storyboard's `LaunchImage` asset and decode the three scale PNGs. All three are 1 × 1 transparent images. The storyboard still displays the template white surface.
- **Affected files** [iOS launch storyboard](../ios/Runner/Base.lproj/LaunchScreen.storyboard), [asset source](../tools/asset_pipeline/render_app_icons.py) and [provenance manifest](../assets/manifest.json).
- **Expected** The native launch screen references the same original branding as the installed Cognivia app, with visible density-scaled assets and reproducible provenance.
- **Actual** The shipped source contained no visible information for the storyboard image.
- **Remediation and retest** Generate branded 88, 176 and 264 pixel PNGs from the original logo source. Verify the dimensions, nonempty alpha and pinned hashes, and the 88-point storyboard resource. Native rendering and verification on an Apple build host remain open under AUD-006. [Asset validator](../tools/asset_pipeline/validate_assets.py)

<a id="aud-041"></a>
### AUD-041 · P1 · First-time players lack the required onboarding flow

- **Evidence and reproduction** Start the Web release at `5657bf5` in a fresh browser profile. The selected primary destination is Home and a Memory Grid launch is available immediately. Open Settings to view language and accessibility. Inspect the production route factory and settings model for a first-run assessment, goals and session-length flow.
- **Affected files** [App entry and routes](../lib/app/cognivia_app.dart), [preferences](../lib/core/storage/app_settings.dart), [settings](../lib/features/settings/settings_screen.dart), [Daily Training](../lib/features/training/daily_training_screen.dart), [reminder screen](../lib/features/training/training_reminder_screen.dart), [Android scheduler](../android/app/src/main/kotlin/com/example/cognivia/TrainingReminder.kt), [iOS notification adapter](../ios/Runner/AppDelegate.swift).
- **Expected** A first-run path offers language, goals, preferred session duration and accessibility. Optional baseline play and reminders can be skipped. The app explains scores and their limits, preserves choices and offers meaningful free play before any paywall (§05).
- **Actual** A fresh profile opens Home without a first-run experience. The app offers language, accessibility controls and a direct free game. Goals, preferred duration, baseline and reminder setup are missing from the first-time journey.
- **Remediation** Add a skippable first-run path with local persistence and Settings re-entry. Use preferences to drive a real training recommendation. Exercise completion, skip, interruption, restart and first free play in both languages.

The first-run Home entry now opens editable language, goal, preferred-time and accessibility controls. Players can leave or skip the setup and play a free game from Home. The finish and skip buttons stay available while the form scrolls. Setup explains the interpretation of scores and applies a deterministic free-game suggestion. Chrome selected Logic with a three-minute target, solved a scored matrix, reloaded, resumed the saved Pattern Matrix session through Train and changed the target in Settings. A fresh narrow Vietnamese profile skipped setup and kept the free game accessible after reload. Android opened the accessibility preferences and restored the same three-minute Logic choice and recommendation after force-stop. The v10 migration retained language, high contrast and the active checkpoint. A 320 px Vietnamese test exercised setup and skip at 200% text. The optional baseline assessment, reminders and broader recommendation logic remain open. [Setup source](../lib/features/training/training_setup_screen.dart) · [Verification](../tools/qa/training_setup_smoke.py) · [Desktop setup](audit-evidence/web-training-setup-en.png) · [Vietnamese setup](audit-evidence/web-training-setup-vi-dark.png) · [Android setup](audit-evidence/android-training-setup.png)

The first assessment slice adds 12 self-paced Starter addition questions. It can be opened during setup or from Train, and a retake uses a new seed. Only the completion screen displays the correct-answer count and score. Chrome resumed the exact second question using the offline release cache, finished at 92/100 after one intentional skip, and opened the same saved result after importing a real v7 file into a fresh profile. Insights remained empty and Journey remained at 0 XP in the assessment-only profile. The Android emulator force-stopped and restored the second question, completed the attempt at 100/100 and reopened the saved result. Android DocumentsUI exported and re-imported a real v7 file containing one completed assessment alongside 13 ordinary sessions with zero duplicate writes. The v11-to-v12 migration preserves existing settings and free-play checkpoints. Tests also cover stale writes, malformed archives, scope replacement and the narrow Vietnamese UI at 200% text. Multiskill assessment, calibration and local reminders remain open. [Assessment scoring](SCORING_MODEL.md#arithmetic-assessment) · [Offline and restore harness](../tools/qa/addition_assessment_smoke.py) · [Chrome result](audit-evidence/web-assessment-result-en.png) · [Vietnamese overview](audit-evidence/web-assessment-overview-vi-dark.png) · [Android recovery](audit-evidence/android-assessment-recovery.png) · [Android backup preview](audit-evidence/android-assessment-backup-preview.png)

Training setup and Settings now offer daily reminders as a separate opt-in. On the API 35 Android release emulator, opening the screen and canceling the time picker created no alarm. Denying the real system permission left reminders off and exposed a Settings recovery link. A subsequent grant saved 13:39 local time. Force-stop and reopen preserved that time, and changing it to 13:35 replaced the pending alarm. With the app in the background and no default network, Android posted a Cognivia notification at 13:36 and scheduled one alarm for 13:35 the next day. Tapping the notification reopened Cognivia. Turning reminders off removed the next alarm. A 320 px widget test reached the cancel control in Vietnamese at 200% text. [Android settings after denial](audit-evidence/android-training-reminder-permission-denied.png) · [Scheduled reminder](audit-evidence/android-training-reminder-scheduled.png) · [System delivery, cropped to Cognivia](audit-evidence/android-training-reminder-system-delivery.png) · [Reproduction](../tools/qa/training_reminder_smoke.py)

The Chrome release rendered the unavailable state from both entry points and left browser notification permission unset. Windows uses the same capability check. The iOS source schedules a repeating calendar notification, with permission and cancellation handled by the platform adapter. An Apple-host build and delivery, Android device reboot and time-zone changes, physical-device testing and refresh of already scheduled message text after a language change remain unverified or open. Android timing follows the system's inexact window. Multiskill assessment and calibration remain open. [Chrome evidence](audit-evidence/web-training-reminder-unavailable.png) · [iOS adapter](../ios/Runner/AppDelegate.swift) · [Android alarm guidance](https://developer.android.com/develop/background-work/services/alarms) · [Apple local notification guidance](https://developer.apple.com/documentation/usernotifications/scheduling-a-notification-locally-from-your-app)

<a id="aud-042"></a>
### AUD-042 · P1 · Process recovery included repeated cues in response-time medians

- **Evidence and reproduction** At `c3149b3`, start a timed Color Conflict session, answer a card, show the next card, and reload the tab. Resume and answer the same card. In timed Dual Task, show both channels of a pair, reload before completing it, resume and answer both. The regression tests read saved response flags and latency samples after the exact screen path.
- **Affected files** [Color Conflict lifecycle](../lib/games/attention/color_conflict_screen.dart), [Dual Task lifecycle](../lib/games/multitasking/dual_task_screen.dart), [Color Conflict rules](../lib/games/attention/color_conflict_rules.dart), [Dual Task rules](../lib/games/multitasking/dual_task_rules.dart).
- **Expected** The recovered prompt or pair remains playable and its correct answers earn the normal points. A potentially repeated stimulus contributes no response-time sample. Fresh subsequent stimuli still contribute valid measurements (§13, §21).
- **Actual** Color Conflict set the recovered card's eligibility to true. Dual Task created a fresh unmarked timing trial for the same pair. The failing widget regressions observed an eligible recovered Color Conflict timing sample and a 791 ms Dual Task sample after reopening.
- **Remediation and retest** Exclude the currently recovered stimulus from response-time samples and continue with normal deadlines and scoring. Both new widget regressions passed. Chrome solved both full timed sessions at 100/100 and compared the displayed median to the eligible values from real backups. The evidence contains 11 valid eligible Color Conflict responses and 14 valid Dual Task channel measurements, with the recovered samples excluded. Legacy records retain their original stored flags. Physical input-to-display timing remains open. [Chrome reproduction](../tools/qa/recovered_latency_smoke.py) · [Color Conflict result](audit-evidence/web-color-conflict-restored-latency.png) · [Dual Task result](audit-evidence/web-dual-task-restored-latency.png)

<a id="aud-043"></a>
### AUD-043 · P1 · A stale measured answer could be acknowledged as an exact retry

- **Evidence and reproduction** At `89a401e`, retain one measured Quick Addition, Logic Grid or Color Conflict snapshot. Submit one answer or assignment using that snapshot and record the returned elapsed total. Repeat the same decision from the original snapshot with a different elapsed total. Use the ordinary SQLite game store and read its result.
- **Affected files** [Shared snapshot compare-and-write](../lib/core/storage/reference_progress_sql.dart), [game checkpoint stores](../lib/core/storage/reference_game_store.dart), [Logic snapshot](../lib/games/logic/logic_session.dart).
- **Expected** The store acknowledges a replay only when the saved gameplay decision and committed time match the request. A different elapsed total on the same revision produces the existing conflict, allowing the screen to reload the committed snapshot (§18).
- **Actual** The stale writes returned a successful snapshot with the first writer's total. The red regressions received successful sessions in all three games for 2,200 ms after 2,100 ms in Quick Addition, 1,700 ms after 1,500 ms in Logic Grid, and 1,300 ms after 1,200 ms in Color Conflict. The second caller could continue with a clock total that differed from its durable checkpoint.
- **Remediation and retest** Compare the elapsed total for all measured reference retries in the shared save path. The same SQLite cases now reject the stale writes. Exact retries still return the original session. Legacy snapshots with unknown time keep their existing behavior. [Quick Addition regression](../test/quick_addition_storage_test.dart) · [Logic regression](../test/logic_session_storage_test.dart) · [Color regression](../test/color_conflict_storage_test.dart)

<a id="aud-044"></a>
### AUD-044 · P1 · History export stopped after 10,000 completed sessions

- **Evidence and reproduction** At `60c599c`, import 10,000 valid results into a fresh profile and complete another session for the same title. Open **Session history**, choose that title, and select **Export history**. SQLite recorded the new result while the export request threw `HistoryExportTooLarge`. Filtering to the title still exceeded the limit.
- **Affected files** [History export screen](../lib/features/insights/history_export_screen.dart), [SQLite history](../lib/core/storage/completed_game_history_sql.dart), [History formats](../lib/features/insights/history_export.dart), [Platform file names](../lib/core/storage/backup_files.dart).
- **Expected** Players can retrieve every completed result in free CSV or JSON files within the file bounds. Switching parts preserves exact ordering, scores and recorded or unknown duration (§05, §18–19).
- **Actual** The screen displayed only a size error. One title could hit the bound on its own. Players could still play and view the most recent result.
- **Remediation and retest** The screen offers numbered parts in the existing formats. It advances only after a successful save and asks the player to restart if the database history changes between parts. Chrome imported 10,001 tied fixtures derived from a real completed 500/500 Memory Grid game, turned off its network and downloaded matching 10,000 + 1 CSV and JSON rows. SQLite tested mixed titles and conflicting writes through a second connection. The Windows native probe saved both numbered formats with the proposed filenames. The upgraded Android API 35 profile still exported its 23 actual completions and the exact 432,277 ms. Large restorable progress backups remain separately open under AUD-004. [SQLite boundary](../test/progress_backup_test.dart) · [Cancel and navigation](../test/history_export_screen_test.dart) · [Chrome first part](audit-evidence/web-history-numbered-first.png) · [Chrome last part](audit-evidence/web-history-numbered-last.png)

<a id="sequence-recall-verification"></a>
## AUD-002 follow-up · MEM02 Sequence Recall

- **Evidence and reproduction** Open **Play Sequence Recall** from Home or find **Sequence Recall** in Games. In Starter, record the three visible cues and enter the first digit using a keyboard. Reload the cached release offline, reopen the game, resume and verify that only the first answer slot is filled. Complete five rounds, reopen the result and transfer it to a fresh profile using Progress backup. [Runtime harness](../tools/qa/sequence_recall_smoke.py)
- **Affected files** [Rules](../lib/games/memory/sequence_recall_rules.dart), [screen](../lib/games/memory/sequence_recall_screen.dart), [checkpoint](../lib/games/memory/sequence_recall_session.dart), [archive codec](../lib/core/storage/progress_backup.dart) and [manifest](task_manifest.json).
- **Expected** MEM02 requires ordered recall with variable length, pace and alphabet. Exact answers earn full credit. The game is permanently free and production acceptance includes the normal tutorial, localization, accessibility and device gates.
- **Actual and retest** Eleven games now launch from the registered catalog. Chrome solved the five visible sequences at 100/100, retained the exact mid-answer state offline and opened 100/100 after a real backup transfer. Automatic presentation and dark Vietnamese unscored practice passed. The Android API 35 emulator recovered the unfinished answer and the actual 100/100 result after force-stop. Automated checks covered 3,000 decks, inaccurate ordering, strict replay, retry, versioned scope handling and recorded history. [Android result](audit-evidence/android-sequence-result.png) · [Offline recovery](audit-evidence/web-sequence-recovered-en.png) · [Vietnamese practice](audit-evidence/web-sequence-practice-vi-dark.png) · [v18 transfer](audit-evidence/web-sequence-backup-v18-en.png)
- **Remaining remediation** Add compatible modes, calibrate tiers through human play, and verify real-device screen readers, audio and performance. AUD-002 remains a P0.

<a id="card-match-verification"></a>
## AUD-002 follow-up · MEM03 Card Match

- **Evidence and reproduction** Open **Play Card Match**, start a scored board and flip one face-down tile. Reload the cached release offline, resume and verify that the first card retains its icon and position. Continue through six matches and transfer the scored result with Progress backup. [Browser harness](../tools/qa/card_match_smoke.py)
- **Affected files** [Rules](../lib/games/memory/card_match_rules.dart), [screen](../lib/games/memory/card_match_screen.dart), [checkpoint](../lib/games/memory/card_match_session.dart) and [history query](../lib/core/storage/completed_game_history_sql.dart).
- **Expected** Each selected symbol appears on exactly two cards, a turn reveals two distinct positions, and three layouts provide a progression in difficulty. The scored session maintains a valid board after interruption (§10, §18).
- **Actual and retest** An independent count verified 3,000 deals. Browser automation mapped matching symbols from revealed cards, verified recovery of the exact first reveal, and calculated the score from the observed attempt count. Completion replay, the fresh-profile v18 import and the Vietnamese two-pair practice passed. The Android API 35 emulator independently verified 67/100 and recovered the reveal and result after force-stop. [Offline card](audit-evidence/web-card-match-recovered-en.png) · [Android score](audit-evidence/android-card-match-result.png) · [Practice](audit-evidence/web-card-match-practice-vi-dark.png)
- **Remaining remediation** Continue the required catalog, human tier calibration and broader mode support. Verify assistive technology and timing on physical devices. AUD-002 remains a P0.

<a id="number-sequence-verification"></a>
## AUD-002 follow-up · LOG02 Number Sequence

- **Evidence and reproduction** Open **Play Number Sequence**, select Advanced and infer the next term from the displayed rule and numbers. Choose an incorrect option and reload the cached release offline. Resume and compare the chosen term, the correct term and the explanation with the first review. Complete the remaining rounds and transfer the result using Progress backup. [Runtime harness](../tools/qa/number_sequence_smoke.py)
- **Affected files** [Rules](../lib/games/logic/number_sequence_rules.dart), [screen](../lib/games/logic/number_sequence_screen.dart), [checkpoint](../lib/games/logic/number_sequence_session.dart) and [manifest](task_manifest.json).
- **Expected** LOG02 uses disclosed rule families, meaningful tier differences and a unique answer among the offered terms. The game preserves review state, exact scoring and measured time.
- **Actual and retest** The independent oracle checked 3,000 decks. Chrome retained the deliberately missed answer across offline reload, solved nine more Advanced puzzles and verified 90/100. It reopened the same result after a real v18 transfer. Dark Vietnamese practice showed a worked result. The Android API 35 emulator recovered the grade and final 100/100 after force-stop. [First grade recovered](audit-evidence/web-number-sequence-recovered-review-en.png) · [Android result](audit-evidence/android-number-sequence-result.png) · [Vietnamese practice](audit-evidence/web-number-sequence-practice-vi-dark.png)
- **Remaining remediation** Complete the required catalog, calibrate the tiers, add compatible modes and verify assistive technology on physical devices. AUD-002 remains a P0.

<a id="odd-one-out-verification"></a>
## AUD-002 follow-up · LOG04 Odd One Out

- **Evidence and reproduction** Open **Play Odd One Out**, select Advanced and compare every shape, quantity and fill. Select a distractor, reload the offline release and resume. Verify the same accepted decision, board and explanation, then complete and transfer the result. [Browser harness](../tools/qa/odd_one_out_smoke.py)
- **Affected files** [Board rules](../lib/games/logic/odd_one_out_rules.dart), [visual and descriptive cues](../lib/games/logic/odd_one_out_screen.dart), [common choice lifecycle](../lib/games/framework/choice_training_screen.dart) and [checkpoint](../lib/games/logic/odd_one_out_session.dart).
- **Expected** Every board offers one defensible outlier using the visible properties. Tiers increase property and board complexity. Review explains the criterion and preserves both the answer and exact score.
- **Actual and retest** An independent exhaustive check found exactly one outlier on every board in 3,000 seeded decks. Chrome rendered ten Advanced boards, recovered the deliberate miss and final 90/100, restored a v18 result into a fresh profile and ran dark Vietnamese practice. The Android API 35 emulator solved six Starter boards at 100/100 and recovered the explanation and result after force-stop. The shared choice-screen change also passed the Number Sequence Web regression. [Board](audit-evidence/web-odd-one-out-board-en.png) · [Android grade](audit-evidence/android-odd-one-out-recovered.png) · [Vietnamese practice](audit-evidence/web-odd-one-out-practice-vi-dark.png)
- **Remaining remediation** Complete the other required mechanics, add compatible modes and verify human tier calibration, physical accessibility and performance. AUD-002 remains a P0.

<a id="mini-sudoku-verification"></a>
## AUD-002 follow-up · LOG06 Mini Sudoku

- **Evidence and reproduction** Open **Play Mini Sudoku**, start a 4×4, and enter a pencil mark with the keyboard. Reload the cached web release offline. Resume, verify the exact notes, use one hint and fill the remaining cells. Reopen the completed 92/100 and transfer it with Progress backup. [Runtime harness](../tools/qa/mini_sudoku_smoke.py)
- **Affected files** [Generator and solver](../lib/games/logic/mini_sudoku_rules.dart), [grid and input](../lib/games/logic/mini_sudoku_screen.dart), [checkpoint](../lib/games/logic/mini_sudoku_session.dart) and [v18 archive codec](../lib/core/storage/progress_backup.dart).
- **Expected** The 4×4, 6×6 and 9×9 boards have a single solution, their given cells are fixed, and the user's edits survive exact checkpoint recovery. Session scoring replays every supported move.
- **Actual and retest** The automated corpus checked 225 boards and independently verified uniqueness on 45. Chrome solved a rendered 4×4, preserved pencil marks across an offline reload, charged the eight-point hint and reopened the final score offline and after v18 transfer. It completed the Vietnamese practice and scrolled the 9×9 to the last column on a 393 px dark screen. The Android API 35 emulator independently verified 92/100 and recovered the note and result after force-stop. [Pencil mark](audit-evidence/web-mini-sudoku-note-en.png) · [Android score](audit-evidence/android-mini-sudoku-result.png) · [Narrow 9×9](audit-evidence/web-mini-sudoku-nine-scrolled-vi-dark.png)
- **Remaining remediation** Continue the required catalog and mode matrix. Verify full-size play and the screen reader path on physical devices and add broader difficulty calibration. AUD-002 remains a P0.

<a id="focus-target-verification"></a>
## AUD-002 follow-up · ATT01 Focus Target

- **Evidence and reproduction** Open **Play Focus Target**, select Advanced and choose one tile matching the visible sample. Reload offline, resume and verify the marked tile and sample. Finish seven boards with one deliberate false positive and compare the result with the number of actual matches. Transfer it using Progress backup. [Runtime harness](../tools/qa/focus_target_smoke.py)
- **Affected files** [Rules](../lib/games/attention/focus_target_rules.dart), [board](../lib/games/attention/focus_target_screen.dart), [checkpoint](../lib/games/attention/focus_target_session.dart) and [round lifecycle](../lib/games/framework/choice_training_screen.dart).
- **Expected** The challenge offers the exact announced target count amid similar distractors. Only the required traits determine a match. The checkpoint retains every selected position and the grade distinguishes true and false selections.
- **Actual and retest** A separate oracle checked the target count and distractor similarity in 3,000 seeded decks. Chrome compared the visible traits on seven Advanced boards, scored exactly one false positive, preserved partial selection offline and reopened 97/100 after v18 transfer. The Android API 35 emulator reopened a selected tile and a 100/100 Starter result after force-stop. Number Sequence and Odd One Out both passed fresh regressions through the generalized round controller. [Advanced board](audit-evidence/web-focus-target-board-en.png) · [Recovered Android selection](audit-evidence/android-focus-target-recovered.png) · [Vietnamese practice](audit-evidence/web-focus-target-practice-vi-dark.png)
- **Remaining remediation** Complete the catalog and supported modes, validate human difficulty and replay depth, and run physical accessibility and performance tests. AUD-002 remains a P0.

<a id="visual-search-verification"></a>
## AUD-002 follow-up · ATT03 Visual Search

- **Evidence and reproduction** Open **Play Visual Search**, select Advanced and find the sole glyph with the same marked positions as the sample. Pick the wrong option near the end of the grid, reload offline, resume and inspect the preserved board and feedback. Finish the remaining rounds and transfer the result. [Runtime harness](../tools/qa/visual_search_smoke.py)
- **Affected files** [Generator](../lib/games/attention/visual_search_rules.dart), [glyph renderer](../lib/games/attention/visual_search_screen.dart), [checkpoint](../lib/games/attention/visual_search_session.dart) and [choice replay](../lib/games/framework/choice_run.dart).
- **Expected** Each board has one exact match and distinct distractors. Larger arrays and closer distractors increase difficulty. Scores depend on the exact choices, including positions above nine.
- **Actual and retest** An independent check verified 3,000 seeded decks. Chrome compared the exposed glyphs on ten Advanced boards and verified 90/100 after one intentional miss. The graded board persisted offline and transferred through v18. The Android API 35 emulator completed Starter at 100/100 and recovered both the review and result after force-stop. [Web grade](audit-evidence/web-visual-search-recovered-en.png) · [Android result](audit-evidence/android-visual-search-result.png) · [Vietnamese practice](audit-evidence/web-visual-search-practice-vi-dark.png)
- **Remaining remediation** Complete the rest of the catalog and modes. Calibrate difficulty and verify real screen-reader navigation and hardware timing. AUD-002 remains a P0.

<a id="quick-subtraction-verification"></a>
## AUD-002 follow-up · MAT02 Quick Subtraction

- **Evidence and reproduction** Open **Play Quick Subtraction**, select Advanced and subtract the rendered operands. Choose a wrong answer, reload offline and resume. Check the original arithmetic and grade before finishing all twelve questions. Transfer the result to a fresh profile. [Runtime harness](../tools/qa/quick_subtraction_smoke.py)
- **Affected files** [Generator](../lib/games/math/quick_subtraction_rules.dart), [question and feedback](../lib/games/math/quick_subtraction_screen.dart) and [checkpoint](../lib/games/math/quick_subtraction_session.dart).
- **Expected** Signed differences and the declared borrowing tiers follow exact arithmetic. The completed score represents correct responses, with exact recovery of previously graded questions.
- **Actual and retest** The independent oracle checked 3,000 decks with known borrowing and negative-result counts. Chrome verified four negative answers, one intentional miss, 92/100, exact offline review, a real v18 transfer and Vietnamese borrowing practice. The Android API 35 emulator verified 100/100 over eight Starter questions and exact grade and result recovery after force-stop. [Browser result](audit-evidence/web-quick-subtraction-result-en.png) · [Android result](audit-evidence/android-quick-subtraction-result.png) · [Vietnamese practice](audit-evidence/web-quick-subtraction-practice-vi-dark.png)
- **Remaining remediation** Complete the rest of the catalog, implement compatible modes and verify human calibration and physical accessibility. AUD-002 remains a P0.

<a id="multiplication-rush-verification"></a>
## AUD-002 follow-up · MAT03 Multiplication Rush

- **Evidence and reproduction** Open **Play Multiplication Rush**, start Advanced and type the computed product with the keyboard. Reload offline after a correct answer, then resume and inspect the grade and streak. Record a miss and a skip, finish the deck and transfer the result. [Runtime harness](../tools/qa/multiplication_rush_smoke.py)
- **Affected files** [Generator and exact input](../lib/games/math/multiplication_rush_rules.dart), [screen](../lib/games/math/multiplication_rush_screen.dart) and [checkpoint](../lib/games/math/multiplication_rush_session.dart).
- **Expected** The game presents progressively harder independent products, accurately validates numeric input, and retains accuracy, skips and streaks through checkpoint recovery.
- **Actual and retest** An independent repeated-addition oracle verified 3,000 seeded decks. Chrome completed sixteen Advanced rounds with one deliberate miss and one skip. It verified 88/100 and best streak 13, rejected a pasted negative, recovered the first review offline, transferred the v18 result, and completed a narrow Vietnamese practice. The Android API 35 emulator independently entered eight Starter answers, scored 100/100 and recovered both grade and result after force-stop. The Android XML dump identified the editable control by class. Chrome exposed its localized name. Physical TalkBack verification remains open. [Web score](audit-evidence/web-multiplication-rush-result-en.png) · [Android recovery](audit-evidence/android-multiplication-rush-recovered.png) · [Vietnamese practice](audit-evidence/web-multiplication-rush-practice-vi-dark.png)
- **Remaining remediation** Verify the physical screen-reader and input experience. Apply calibration and any compatible broader modes when reference acceptance advances. AUD-002 remains a P0.

<a id="cube-counting-verification"></a>
## AUD-002 follow-up · SPA02 Cube Counting

- **Evidence and reproduction** Open **Play Cube Counting** and start Advanced. Rotate the isometric board, inspect individual layers and sum the occupied positions. Choose a distractor, reload offline and verify the same generated structure and grade. Finish the remaining rounds and transfer the result with Progress backup. [Runtime harness](../tools/qa/cube_counting_smoke.py)
- **Affected files** [Structure generator](../lib/games/spatial/cube_counting_rules.dart), [isometric and layer views](../lib/games/spatial/cube_counting_screen.dart) and [checkpoint](../lib/games/spatial/cube_counting_session.dart).
- **Expected** Every cube can be counted from the available views. Layers remain consistent across rotation, and the unique correct answer equals the total number of cube positions.
- **Actual and retest** Tests independently verified connectivity and exact counts across 3,000 decks. Chrome validated rotations and counted ten Advanced boards from exposed layers. One intentional miss resulted in 90/100. Offline review, v18 file transfer and narrow Vietnamese practice passed. The Android API 35 emulator independently counted all six Starter structures and recovered the first grade and 100/100 after force-stop. [Isometric board](audit-evidence/web-cube-counting-isometric-en.png) · [Last layer](audit-evidence/web-cube-counting-layer-en.png) · [Android grade](audit-evidence/android-cube-counting-recovered.png)
- **Remaining remediation** Human spatial-difficulty calibration, real-device screen-reader checks and broader modes remain open. AUD-002 remains a P0.

<a id="quick-match-verification"></a>
## AUD-002 follow-up · SPD02 Quick Match

- **Evidence and reproduction** Open **Play Quick Match** and select the pair with the same two symbols in either order. In the second round, pause and reload offline before choosing. Make one deliberate miss, complete the session and compare the displayed median with the real archive's eligible samples. [Runtime harness](../tools/qa/quick_match_smoke.py)
- **Affected files** [Equivalence and grading](../lib/games/speed/quick_match_rules.dart), [cue and results](../lib/games/speed/quick_match_screen.dart), [checkpoint](../lib/games/speed/quick_match_session.dart) and [cue latency](../lib/games/framework/choice_training_screen.dart).
- **Expected** Every board has one equivalent choice. Accuracy covers all graded rounds. Response-time summaries use uninterrupted correct answers only, with the number of eligible samples shown.
- **Actual and retest** A separate set oracle checked 3,000 decks. Chrome matched the recovered board after an offline reload, recorded 88/100 after one intentional miss and reproduced the 217 ms median from six eligible v18 samples. The correct recovered cue affected accuracy while remaining outside the time distribution. Vietnamese narrow practice and fresh-profile transfer passed. The Android API 35 emulator reopened 100/100 and seven eligible samples after one force-stop. [Recovered cue](audit-evidence/web-quick-match-recovered-en.png) · [Android result](audit-evidence/android-quick-match-result.png) · [Vietnamese practice](audit-evidence/web-quick-match-practice-vi-dark.png)
- **Remaining remediation** Collect physical latency and assistive-technology evidence and finish the broader mode matrix. AUD-002 remains a P0.

<a id="tower-hanoi-verification"></a>
## AUD-002 follow-up · PRB01 Tower of Hanoi

- **Evidence and reproduction** Open **Play Tower of Hanoi**, select Advanced and move the smallest disk. Try to place a bigger disk on it and check that the board remains unchanged. Reload offline, undo the first move, and solve the five-disk stack. Move the result to a fresh profile through Progress backup. [Runtime harness](../tools/qa/tower_hanoi_smoke.py)
- **Affected files** [Movement and scoring](../lib/games/problem_solving/tower_hanoi_rules.dart), [peg controls](../lib/games/problem_solving/tower_hanoi_screen.dart) and [checkpoint](../lib/games/problem_solving/tower_hanoi_session.dart).
- **Expected** Valid moves preserve stack ordering and the solution matches the theoretical minimum given the disk count. Illegal moves are inert. Undo restores the stack and the efficiency score accounts for the work already performed.
- **Actual and retest** Independent recursive solutions covered all six start and target orientations in every tier. Chrome recovered the first move and undo offline, then verified 94/100 across 33 moves against the 31-move optimum. A real v18 file reopened the scored result. Vietnamese narrow practice reached its three-move optimum. The Android API 35 emulator recovered the exact first move and a seven-move 100/100 after force-stop. [Web move](audit-evidence/web-tower-hanoi-recovered-en.png) · [Android result](audit-evidence/android-tower-hanoi-result.png) · [Practice](audit-evidence/web-tower-hanoi-practice-vi-dark.png)
- **Remaining remediation** Complete physical accessibility and input review, deeper calibration and compatible modes. AUD-002 remains a P0.

<a id="shape-sequence-verification"></a>
## AUD-002 follow-up · PAT02 Shape Sequence

- **Evidence and reproduction** Open **Play Shape Sequence** in the release build, select Advanced, and derive the next tile from the displayed rhythm. Submit an incorrect tile, switch offline, reload and resume. Complete the deck and import the resulting Progress backup into a fresh profile. [Runtime harness](../tools/qa/shape_sequence_smoke.py)
- **Affected files** [Generator and scoring](../lib/games/patterns/shape_sequence_rules.dart), [board and guidance](../lib/games/patterns/shape_sequence_screen.dart), and [ordered checkpoint](../lib/games/patterns/shape_sequence_session.dart).
- **Expected** The stated rhythm and visible tiles determine a single option. Difficulty changes rhythm depth and attributes. A recovered review retains all tiles, the selected option and its grade. The score equals the rounded correct fraction.
- **Actual and retest** Independent decoding checked 3,000 decks. Chrome independently solved the rendered Advanced deck, verified 90/100 with one deliberate miss, resumed the exact review offline, imported the v18 result and completed narrow dark Vietnamese practice. The Android API 35 emulator recovered the exact explanation and the 100/100 result after separate force-stops. [Advanced board](audit-evidence/web-shape-sequence-board-en.png) · [Offline review](audit-evidence/web-shape-sequence-recovered-en.png) · [Vietnamese practice](audit-evidence/web-shape-sequence-practice-vi-dark.png) · [Android review](audit-evidence/android-shape-sequence-recovered.png)
- **Remaining remediation** Add compatible modes, calibrate tier difficulty in human play, and verify glyph readability and assistive technology on physical devices. AUD-002 remains a P0.

<a id="task-switching-verification"></a>
## AUD-002 follow-up · MUL09 Task Switching

- **Evidence and reproduction** Open **Play Task Switching**, select Advanced and grade each number using the displayed rule. Count rule changes and deliberately miss the first changed rule. Reload offline, resume, verify both accuracy groups and transfer the result to a fresh profile. [Runtime harness](../tools/qa/task_switching_smoke.py)
- **Affected files** [Rules and grading](../lib/games/multitasking/task_switching_rules.dart), [explicit cue and controls](../lib/games/multitasking/task_switching_screen.dart) and [ordered checkpoint](../lib/games/multitasking/task_switching_session.dart).
- **Expected** The current rule stays independently readable, the configured switch count matches observed rule changes, and results score both trial groups from the preserved answers.
- **Actual and retest** The independent oracle checked 3,000 decks. Chrome observed 18 unique numbers and 13 changes, graded 12/13 switched and 5/5 repeated, and reopened 94/100 from a v18 file. Offline recovery retained the exact cue and error. Vietnamese practice completed both rules. The Android API 35 emulator independently counted four rule changes and reopened the exact review and 100/100 Starter result after force-stop. [Offline Chrome review](audit-evidence/web-task-switching-recovered-en.png) · [Split result](audit-evidence/web-task-switching-result-en.png) · [Android recovery](audit-evidence/android-task-switching-recovered.png)
- **Remaining remediation** Test physical accessibility, calibrate switch frequency with human participants and add compatible modes. The current accuracy score comes from self-paced play. AUD-002 remains a P0.

<a id="anagram-verification"></a>
## AUD-002 follow-up · LAN02 Anagram

- **Evidence and reproduction** Open **Play Anagram**, choose Standard and place two letters. Remove and reselect the second letter, then reload offline and resume. Finish the seven trays, export the score and reopen it in a separate profile. In Vietnamese practice, solve the same rack as both *hàn* and *nhà*. [Runtime harness](../tools/qa/anagram_smoke.py)
- **Affected files** [Lexicon grouping and grading](../lib/games/language/anagram_rules.dart), [tile controls](../lib/games/language/anagram_screen.dart) and [ordered bilingual checkpoint](../lib/games/language/anagram_session.dart).
- **Expected** Initial trays are scrambled. Every intended grapheme permutation provided by the lexicon is accepted. Repeated letters stay independently addressable. Restart preserves the assembled order and word language. The score equals the rounded correct fraction.
- **Actual and retest** An independent oracle checked 6,000 generated decks. Chrome recovered the exact partial tray offline, accepted both Vietnamese answers and recovered 86/100 after v18 transfer. The Android API 35 emulator reopened the partial word and 100/100 result after force-stop. The audit verified consistency against the bundled lexicon. Independent linguistic acceptance remains open. [Offline tray](audit-evidence/web-anagram-recovered-en.png) · [Android result](audit-evidence/android-anagram-result.png) · [Vietnamese practice](audit-evidence/web-anagram-practice-vi-dark.png)
- **Remaining remediation** Review both lexicons with independent language reviewers, calibrate replay depth and tier difficulty, and verify physical device accessibility. Complete compatible modes and the remaining premium catalog. AUD-002 remains a P0.

<a id="object-recall-verification"></a>
## AUD-002 and AUD-005 follow-up · MEM04 Object Recall

- **Evidence and reproduction** Build and open the debug-only preview. Study the marked objects, hide them, reload during the delay and resume. Check that study stays concealed. Select one object, reload, finish the five rounds and verify the final score. In the Android release, search Games for MEM04 and open its locked entry. [Runtime harness](../tools/qa/object_recall_smoke.py)
- **Affected files** [Membership and scoring](../lib/games/memory/object_recall_rules.dart), [original illustrations](../lib/games/memory/object_recall_art.dart), [game screen](../lib/games/memory/object_recall_screen.dart), [ordered checkpoint](../lib/games/memory/object_recall_session.dart) and [mobile lock](../lib/features/library/game_library_screen.dart).
- **Expected** Difficulty varies set size, delay and visual similarity. Each identity combines a silhouette and a redundant marking. The number of selections matches the study count. A pause or restart keeps concealed cards hidden. Premium gameplay opens only after verified access.
- **Actual and retest** The oracle checked 3,000 decks. Chrome debug preview recovered the concealed study and selected objects, recognized all 15 objects for 100/100, and exercised narrow Vietnamese practice. SQLite transfer verified the same partial selection, completion and history. The release Android emulator opened the locked entry and could return to the free catalog. [Study artwork](audit-evidence/preview-object-recall-study-en.png) · [Recovered selection](audit-evidence/preview-object-recall-recovered-en.png) · [Android lock](audit-evidence/android-object-recall-locked.png)
- **Remaining remediation** Connect the mobile route to independently verified entitlements, exercise a signed entitled build, and verify physical screen-reader use, human difficulty and compatible modes. AUD-002 and AUD-005 remain P0.

<a id="number-recall-verification"></a>
## AUD-002 and AUD-005 follow-up · MEM05 Number Recall

- **Evidence and reproduction** Open the debug-only preview with `?game=MEM05`. Memorize the grouped cue and wait for the entry field. Reload after concealment, resume, submit a string with one changed digit and reload again. Verify the original cue, exact graded response and result. In the Android release, search Games for MEM05 and open its locked entry. [Runtime harness](../tools/qa/number_recall_smoke.py)
- **Affected files** [Digit generator and scoring](../lib/games/memory/number_recall_rules.dart), [exposure and keyboard entry](../lib/games/memory/number_recall_screen.dart), and [ordered checkpoint](../lib/games/memory/number_recall_session.dart).
- **Expected** The cue is a grouped digit string with tiered exposure. Leading zeros count as positions. A concealed cue stays hidden through restart. Submitted text and position-by-position scoring survive backup and restore. Premium gameplay requires verified access.
- **Actual and retest** The oracle checked 3,000 decks. Chrome debug preview scored 24/25 digits and four exact rounds for 96/100, restored the concealed and graded states, and entered 0472 on a narrow dark Vietnamese screen. SQLite transfer preserved the leading zero and history. Android opened the locked release entry. A 320 px enlarged-text widget test paused exposure and preserved an unsubmitted draft across in-app pause. [Preview result](audit-evidence/preview-number-recall-result-en.png) · [Vietnamese practice](audit-evidence/preview-number-recall-practice-vi-dark.png) · [Android lock](audit-evidence/android-number-recall-locked.png)
- **Remaining remediation** Validate physical screen-reader announcement, confirm exposure and tier calibration, and exercise paid access from a signed verified build. Unsubmitted text uses process-local state. AUD-002 and AUD-005 remain P0.

<a id="color-recall-verification"></a>
## AUD-002 and AUD-005 follow-up · MEM06 Color Recall

- **Evidence and reproduction** Open the debug preview with `?game=MEM06`. Observe the ordered cues and reload during the second display. Resume and check the same cue. Enter one symbol, reload and complete the sequence with one deliberately wrong position. In Android release Games, open MEM06 and verify the locked state. [Runtime harness](../tools/qa/color_recall_smoke.py)
- **Affected files** [Sequence and scoring](../lib/games/memory/color_recall_rules.dart), [paced display and response pad](../lib/games/memory/color_recall_screen.dart), and [ordered checkpoint](../lib/games/memory/color_recall_session.dart).
- **Expected** Each cue has one shape, a paired hue and readable text. Cues play automatically with a visible gap. The response pad accepts repeated symbols. Reopening keeps the cue index and entered order. Incorrect positions reduce credit individually.
- **Actual and retest** The oracle checked 3,000 decks. Chrome debug preview observed the cue sequence, recovered playback and partial entry, and independently verified 13/14 at 93/100. Dark Vietnamese practice accepted the repeated symbol. SQLite transfer preserved order and playback position. Android release verified the locked entry. [Recovered choice](audit-evidence/preview-color-recall-recovered-en.png) · [Vietnamese practice](audit-evidence/preview-color-recall-practice-vi-dark.png) · [Android lock](audit-evidence/android-color-recall-locked.png)
- **Remaining remediation** Validate real screen-reader timing, high-contrast and response latency on physical devices. Calibrate tier speed and verify access on an entitled signed build. AUD-002 and AUD-005 remain P0.

<a id="face-name-verification"></a>
## AUD-002 and AUD-005 follow-up · MEM07 Face & Name

- **Evidence and reproduction** Open the debug preview with `?game=MEM07`. Read the illustrated portraits and names, hide them, then assign one name. Reload and resume. Verify that the next portrait is unchanged and that the used name stays disabled. Finish with one deliberate wrong assignment. In Android release Games, open MEM07 and verify the locked state. [Runtime harness](../tools/qa/face_name_smoke.py)
- **Affected files** [Pair generation](../lib/games/memory/face_name_rules.dart), [original portraits](../lib/games/memory/face_name_art.dart), [accessible matching controls](../lib/games/memory/face_name_screen.dart), and [ordered bilingual checkpoint](../lib/games/memory/face_name_session.dart).
- **Expected** Every portrait and study name appears once, exact portrait identity survives shuffled recall order, and one name can be assigned only once. Shape and accessory cues distinguish similar portraits without relying on hue. The locale and current assignment survive interruption.
- **Actual and retest** The oracle checked 6,000 bilingual decks. Chrome debug preview resumed the exact assignment and independently verified 11/12 at 92/100. Narrow Vietnamese practice and the 200% widget layout matched both curly-haired portraits using observable accessories. SQLite v18 preserved the locale and assignment. Android release verified the locked entry. [Rendered study](audit-evidence/preview-face-name-study-en.png) · [Vietnamese portraits](audit-evidence/preview-face-name-practice-vi-dark.png) · [Mobile lock](audit-evidence/android-face-name-locked.png)
- **Remaining remediation** Check perceptual separation across the full illustration set and review name choice with native speakers. Verify physical accessibility, human difficulty and signed entitled play. AUD-002 and AUD-005 remain P0.

<a id="sound-memory-verification"></a>
## AUD-002 and AUD-005 follow-up · MEM08 Sound Memory

- **Evidence and reproduction** Open the debug preview with `?game=MEM08`. Select **Listen to tones**, play the sample, and start a session. After the second cue plays, reload, resume and observe the same decoded sample. Rebuild the sequence and verify the score. In a narrow Vietnamese profile use the visual mode and confirm it issues zero audio requests. [Runtime harness](../tools/qa/sound_memory_smoke.py)
- **Affected files** [Tone and sequence rules](../lib/games/memory/sound_memory_rules.dart), [playback and accessible controls](../lib/games/memory/sound_memory_screen.dart), [ordered mode checkpoint](../lib/games/memory/sound_memory_session.dart), and [original audio synthesis](../tools/asset_pipeline/render_sound_memory_audio.py).
- **Expected** Audible cues play from local assets and use distinct pitch ranks across timbres. A failed playback leaves the cue available to retry. The visual mode conveys the exact order without sound. Interruption preserves the cue and mode. History keeps audible and visual scores comparable within their own conditions.
- **Actual and retest** Independent sample analysis verified fifteen PCM assets, five fundamentals and 240 ms durations. Chrome debug preview completed 13 decoded study tones, repeated the same interrupted tone and verified 92/100. The narrow Vietnamese visual preset verified 3/3 and zero audio requests. SQLite and Insights separated the mode records after backup transfer. Android debug preview captured a SoundPool start and completed the audible practice at 3/3. Android release verified the lock. Windows release compiled the native bridge. [Recorded playback](audit-evidence/sound-memory-decoded-tones.json) · [Visual mode](audit-evidence/preview-sound-memory-visual-vi-dark.png) · [Mobile audio](audit-evidence/android-sound-memory-audio-preview.png) · [Mobile lock](audit-evidence/android-sound-memory-locked.png)
- **Remaining remediation** Calibrate perceived pitch separation, loudness and latency on physical devices. Verify the iOS runner, playback under audio interruptions and an entitled signed build. AUD-002 and AUD-005 remain P0.

<a id="memory-path-verification"></a>
## AUD-002 and AUD-005 follow-up · MEM09 Memory Path

- **Evidence and reproduction** Open the debug preview with `?game=MEM09`. Read the numbered route and wait for concealment. Check that a nonadjacent cell is disabled, then make a legal step. Reload, undo and redo that exact step, then finish with one legal deviation. In Android release Games, open MEM09 and verify the locked state. [Runtime harness](../tools/qa/memory_path_smoke.py)
- **Affected files** [Route generation and grading](../lib/games/memory/memory_path_rules.dart), [numbered grid](../lib/games/memory/memory_path_board.dart), [exposure and review](../lib/games/memory/memory_path_screen.dart), and [ordered checkpoint](../lib/games/memory/memory_path_session.dart).
- **Expected** Every route stays in-bounds, visits no cell twice and has branches through legal adjacent cells. The known start earns no points. Concealment removes the original route until review. Reload and backup retain chosen cells and order.
- **Actual and retest** The oracle checked 3,000 decks, minimum turns and alternate legal branches after obstacles. Chrome debug preview verified 15/16 at 94/100 after one legal deviation, exact interruption recovery and undo. The 320 px Vietnamese text test completed independently. SQLite v18 preserved the scored route. Android release verified its lock. [Rendered study](audit-evidence/preview-memory-path-study-en.png) · [Recovered route](audit-evidence/preview-memory-path-recovered-en.png) · [Mobile lock](audit-evidence/android-memory-path-locked.png)
- **Remaining remediation** Calibrate exposure and branch difficulty in human play. Verify navigation and assistive technology on physical devices, and verify an entitled signed build. AUD-002 and AUD-005 remain P0.

<a id="memory-path-font-retest"></a>
### AUD-012 follow-up · P1 · Memory Path review requested a fallback font

- **Evidence and reproduction** Run the Memory Path debug preview with external requests blocked and reach a graded route. The first implementation repeatedly requested a Noto Sans Symbols stylesheet asset from the external font host. [Browser instrumentation](../tools/qa/memory_path_smoke.py)
- **Affected file** The review coordinate separator in [Memory Path screen](../lib/games/memory/memory_path_screen.dart).
- **Expected** The review uses local resources in both locales and remains readable offline.
- **Actual and remediation** The original arrow glyph triggered an external font lookup. The coordinate list now uses a slash. The corrected Chrome debug build completed the English and Vietnamese runs with zero external requests.

<a id="hidden-objects-verification"></a>
## AUD-002 and AUD-005 follow-up · MEM10 Hidden Objects

- **Evidence and reproduction** Open the debug preview with `?game=MEM10`. Memorize each illustrated object's location. Hide the board, place an object in a wrong square, reload, and resume. Verify the occupied square and next prompt. Undo the placement before finishing the round. Search for MEM10 in Android release Games. [Runtime harness](../tools/qa/hidden_objects_smoke.py)
- **Affected files** [Placement rules](../lib/games/memory/hidden_objects_rules.dart), [original objects](../lib/games/memory/object_recall_art.dart), [grid and controls](../lib/games/memory/hidden_objects_screen.dart), and [ordered checkpoint](../lib/games/memory/hidden_objects_session.dart).
- **Expected** Each object has one unique legal position. After concealment the empty grid shows only the player's own recorded placements. An occupied square cannot be reused. Resume and portable backup preserve the assignment and query order.
- **Actual and retest** The oracle checked 3,000 decks. Chrome debug preview verified 11/12 at 92/100, disabled an occupied square, restored the exact placement and identified the next query, and completed the Vietnamese practice. A 320 px large-text widget test verified concealment and correction. SQLite v18 maintained the placement and history. Android release verified its lock. [Study](audit-evidence/preview-hidden-objects-study-en.png) · [Recovered placement](audit-evidence/preview-hidden-objects-recovered-en.png) · [Mobile lock](audit-evidence/android-hidden-objects-locked.png)
- **Remaining remediation** Calibrate visual distinction and placement difficulty with human play. Verify physical accessibility and an entitled signed build. AUD-002 and AUD-005 remain P0.

<a id="flash-memory-verification"></a>
## AUD-002 and AUD-005 follow-up · MEM11 Flash Memory

- **Evidence and reproduction** Open the debug preview with `?game=MEM11` and start Standard. Read each illustrated group, wait for concealment and answer from the original scene. Reload once before answering and again after choosing a deliberate wrong answer. Verify the original question, reviewed attribute and final score. Search for MEM11 in the Android release Games catalog. [Runtime harness](../tools/qa/flash_memory_smoke.py)
- **Affected files** [Scene and answer generation](../lib/games/memory/flash_memory_rules.dart), [timed scene and review](../lib/games/memory/flash_memory_screen.dart), and [ordered checkpoint](../lib/games/memory/flash_memory_session.dart).
- **Expected** The scene specifies one valid answer per question. Question and options appear after concealment. The prompt, chosen answer and result survive interruption, and the versioned archive replays the same grade.
- **Actual and retest** The oracle checked 3,000 decks. Chrome debug preview independently graded all three attribute types, recovered concealed and graded states and verified 5/6 at 83/100. Narrow Vietnamese practice and 320 px 200% UI checks passed. The v18 transfer kept the concealed question and score. Android release verified its lock. [Study scene](audit-evidence/preview-flash-memory-study-en.png) · [Recovered review](audit-evidence/preview-flash-memory-recovered-en.png) · [Mobile lock](audit-evidence/android-flash-memory-locked.png)
- **Remaining remediation** Validate symbol legibility, exposure length and human difficulty, including physical screen-reader timing. Finish signed entitled play. AUD-002 and AUD-005 remain P0.

<a id="reverse-sequence-verification"></a>
## AUD-002 and AUD-005 follow-up · MEM12 Reverse Sequence

- **Evidence and reproduction** Open the debug preview with `?game=MEM12`. Follow the first sequence of digits and reload during the second cue. Resume the same cue. Enter the first response in the shown order, reload after one pick, and finish that round. Enter the true reversal for all later rounds. Inspect the shown, expected and entered sequences. [Runtime harness](../tools/qa/reverse_sequence_smoke.py)
- **Affected files** [Sequence generation](../lib/games/memory/reverse_sequence_rules.dart), [paced screen](../lib/games/memory/reverse_sequence_screen.dart), [shared recall engine](../lib/games/framework/cue_recall_run.dart), and [ordered checkpoint](../lib/games/memory/reverse_sequence_session.dart).
- **Expected** Each generated sequence differs from its reversal. Repeated digits retain their positions. Cues appear one at a time. The grade compares entered positions with the exact reverse order. Playback, input and final grade survive recovery.
- **Actual and retest** The oracle checked 3,000 decks and exact reversal. Chrome debug preview resumed the cue and first input, penalized the forward response and verified 11/13 at 85/100. The narrow Vietnamese practice recovered 4/4 for a repeated digit. SQLite v18 retained the cue and reverse grade. Android verified the locked route. [Resumed digits](audit-evidence/preview-reverse-sequence-recovered-en.png) · [Vietnamese comparison](audit-evidence/preview-reverse-sequence-practice-vi-dark.png) · [Mobile lock](audit-evidence/android-reverse-sequence-locked.png)
- **Remaining remediation** Validate pace and keyboard and screen-reader experience on hardware. Complete signed entitled play and compatible modes. AUD-002 and AUD-005 remain P0.

<a id="symbol-recall-verification"></a>
## AUD-002 and AUD-005 follow-up · MEM13 Symbol Recall

- **Evidence and reproduction** Open the debug preview with `?game=MEM13`. Observe the glyphs, wait for concealment, then classify individually. Reload after one probe, verify the next cue, undo and re-enter the answer. Use the Vietnamese practice to distinguish two rings with different marks. Search for MEM13 in Android release Games. [Runtime harness](../tools/qa/symbol_recall_smoke.py)
- **Affected files** [Symbol identity and classification](../lib/games/memory/symbol_recall_rules.dart), [original outline artwork](../lib/games/memory/symbol_recall_art.dart), [timed UI](../lib/games/memory/symbol_recall_screen.dart), and [ordered checkpoint](../lib/games/memory/symbol_recall_session.dart).
- **Expected** A probe has one exact membership result. Outline and mark jointly define identity. All probes contribute equally. Recovery preserves prior classifications and the next symbol after concealment.
- **Actual and retest** The oracle checked 3,000 decks. Chrome debug preview verified 15/16 at 94/100, exact recovery and undo, and two differently marked rings in dark Vietnamese practice. The 200% narrow widget test and SQLite v18 transfer passed. Android verified the locked mobile entry. [Study glyphs](audit-evidence/preview-symbol-recall-study-en.png) · [Vietnamese reviewed look-alikes](audit-evidence/preview-symbol-recall-practice-vi-dark.png) · [Mobile lock](audit-evidence/android-symbol-recall-locked.png)
- **Remaining remediation** Calibrate timed exposure and physical screen-reader use, and verify signed entitled gameplay. AUD-002 and AUD-005 remain P0.

<a id="windows-file-dialogs"></a>
## AUD-006 follow-up · Windows file dialogs

The production Windows file adapter passed a release-mode probe on a private desktop. The companion Dart entry uses the normal `BackupFiles` interface, method channel and Win32 runner. The automation selected actual **Save As** destinations for CSV and JSON, checked both files byte for byte, reopened the JSON through the native **Open** dialog, and observed a null result after canceling a second **Open**. The verifier used an isolated temporary directory with synthetic fixture data. [Native runner bridge](../windows/runner/backup_file_dialog.cpp) · [Dart verification entry](../tools/qa/windows_picker_probe.dart) · [Windows dialog automation](../tools/qa/windows_picker_probe.py)

A follow-up exercised the complete Windows release UI at 100% scaling in an isolated profile. From the Home route, it opened a real Chrome-generated v8 file through **Progress backup**, merged it, and verified the stored session and 2,704 ms. The rendered Insights screens displayed the original 500/500 and two measured seconds. The history export route opened native **Save As** for both formats, preserved the exact score, session identity and 2,704 ms, and wrote no CSV when canceled. Scaling variants, screen readers, the installer, iOS runtime, production signing and store gates remain open. [Windows end-to-end harness](../tools/qa/windows_history_smoke.py) · [Windows training activity](audit-evidence/windows-live-training-time.png) · [Windows history export](audit-evidence/windows-live-history-export-complete.png)

The Word Builder build repeated the Windows transfer. After Financial Math, Windows release build `2008cd4` again opened the real Chrome-generated v8 archive, recovered 500/500 and 2,704 ms, verified that canceling Save As produced no file and exported matching CSV and JSON. The test uses a 100% scaling window that shows the Home progress actions beneath the larger rendered free catalog. [Windows harness](../tools/qa/windows_history_smoke.py) · [Training activity](audit-evidence/windows-live-training-time.png) · [Native export result](audit-evidence/windows-live-history-export-complete.png)

<a id="story-recall-verification"></a>
## AUD-002 and AUD-005 follow-up · MEM14 Story Recall

- **Evidence and reproduction** Open the debug preview with `?game=MEM14` and start Standard. Read the story and hide it, then answer one question and reload. Resume the next question and compare the reviewed answer with its supporting passage. Open Story Recall from Android release Games to verify the lock. [Runtime harness](../tools/qa/story_recall_smoke.py)
- **Affected files** [Bilingual passages](../lib/games/memory/story_recall_content.dart), [grading](../lib/games/memory/story_recall_rules.dart), [screen](../lib/games/memory/story_recall_screen.dart), [checkpoint](../lib/games/memory/story_recall_session.dart), and [locale-specific history](../lib/core/storage/completed_game_history_sql.dart).
- **Expected** The list of questions tests facts in the selected passage. The reading panel is hidden during recall and review shows the relevant supporting paragraph. A restart or import keeps the language, passage, question and previous answer.
- **Actual and retest** Tests checked 6,000 bilingual decks, Vietnamese text at 200% on a 320 px viewport, and v18 transfer. Chrome independently answered 9/10 for 90/100 after a deliberate miss, reopened the exact next question, checked the supporting paragraphs and completed narrow Vietnamese practice. Android API 35 verified the production lock. [Reading panel](audit-evidence/preview-story-recall-read-en.png) · [Recovered question](audit-evidence/preview-story-recall-recovered-en.png) · [Vietnamese review](audit-evidence/preview-story-recall-practice-vi-dark.png) · [Mobile lock](audit-evidence/android-story-recall-locked.png)
- **Remaining remediation** Have independent reviewers confirm the English and Vietnamese wording and calibrate reading, delay and detail across tiers. Verify physical-device accessibility, the production mode matrix and the signed entitlement flow. Both P0 findings remain open.

<a id="word-recall-verification"></a>
## AUD-002 and AUD-005 follow-up · MEM15 Word Recall

- **Evidence and reproduction** Open the debug preview with `?game=MEM15`. Study the list, hide it and enter a word. Reload, resume and complete the list in reverse order with one deliberate wrong word. In Vietnamese practice, submit a decomposed `mèo`, try the precomposed duplicate and enter `lua` when the expected word is `lúa`. Open Word Recall in Android release Games. [Runtime harness](../tools/qa/word_recall_smoke.py)
- **Affected files** [Deterministic word lists and spelling](../lib/games/memory/word_recall_rules.dart), [keyboard and review](../lib/games/memory/word_recall_screen.dart), [durable entries](../lib/games/memory/word_recall_session.dart), and [locale-specific history](../lib/core/storage/completed_game_history_sql.dart).
- **Expected** Word order and uppercase do not affect scoring. Canonically equivalent Vietnamese spelling counts once. Missing accents can change the answer. Concealment keeps the list out of the recall UI. Archives and reloads preserve accepted entries and the gameplay language.
- **Actual and retest** An independent oracle checked 6,000 bilingual decks, unique word identities and disjoint sets of similar initial letters at higher tiers. Chrome scored 15/16 at 94/100, recovered the first entry and verified narrow Vietnamese practice at 2/3. The 320 px layout at 200% text and v18 transfer passed. Android API 35 verified the release lock. [Study](audit-evidence/preview-word-recall-study-en.png) · [Recovered input](audit-evidence/preview-word-recall-recovered-en.png) · [Vietnamese review](audit-evidence/preview-word-recall-practice-vi-dark.png) · [Android lock](audit-evidence/android-word-recall-locked.png)
- **Remaining remediation** Independently review both vocabularies, calibrate tier difficulty, validate mobile Vietnamese keyboards and verify signed entitlement and compatible modes. The draft field clears on reopening. Submitted words persist. Both P0 findings remain open.

<a id="aud-045"></a>
### AUD-045 · P2 · Word Recall exposed read-only words as checkboxes and raised a browser focus exception

- **Evidence and reproduction** Enable browser accessibility while studying Word Recall. Inspect a word in the semantics tree, then submit the last answer from the keyboard. The original preview exposed a checkbox for every word and logged a Flutter Web assertion about an inactive DOM editing element on the last answer. [Regression harness](../tools/qa/word_recall_smoke.py)
- **Affected file** [Study word and answer field](../lib/games/memory/word_recall_screen.dart).
- **Expected** Studied words are presented as plain text. Completing a list ends entry cleanly and leaves the grade action available.
- **Actual and remediation** The preview used chips for read-only words and changed the focused field to read-only after the final accepted entry. Styled text now provides the visual grouping and the filled state removes the completed entry field. The Chrome retest verified both locales without console exceptions or remote requests.

<a id="dual-memory-verification"></a>
## AUD-002 and AUD-005 follow-up · MEM16 Dual Memory

- **Evidence and reproduction** Open the debug preview with `?game=MEM16`. Choose Standard, study each lettered card, conceal the cards and deliberately choose a matching shape with the wrong number. Reload during recall and compare the next tag and available pairs. Check the Android release route from Games. [Runtime harness](../tools/qa/dual_memory_smoke.py)
- **Affected files** [Pair generator and scoring](../lib/games/memory/dual_memory_rules.dart), [bilingual layout and semantics](../lib/games/memory/dual_memory_screen.dart), and [ordered checkpoint](../lib/games/memory/dual_memory_session.dart).
- **Expected** Every tag has one exact answer. Each question offers a distractor sharing only the shape and one sharing only the number. Both attributes must correspond to the same tag to earn a point. Initial study is concealed during recall and the exact next tag survives reload and backup.
- **Actual and retest** An independent oracle checked 3,000 decks. Chrome derived the correct pairs from the rendered scene, rejected a partial match, scored 19/20 at 95/100 and resumed the exact tag. Dark Vietnamese practice, 200% text and v18 transfer passed. Android API 35 verified the release lock. [Rendered pairs](audit-evidence/preview-dual-memory-study-en.png) · [Recovered tag](audit-evidence/preview-dual-memory-recovered-en.png) · [Vietnamese review](audit-evidence/preview-dual-memory-practice-vi-dark.png) · [Android lock](audit-evidence/android-dual-memory-locked.png)
- **Remaining remediation** Verify shape discrimination on physical displays and with assistive technology. Calibrate repeated attributes across tiers and verify signed access and the mode matrix. Both P0 findings remain open.

<a id="visual-snapshot-verification"></a>
## AUD-002 and AUD-005 follow-up · MEM17 Visual Snapshot

- **Evidence and reproduction** Open `?game=MEM17` in the debug preview and start Standard. Study the scene and hide it. Select any object in the tray, place and rotate it, then reload. Resume and move the object to another square. Finish with the correct square and a deliberately wrong rotation for one object. Verify the Android release entry in Games. [Runtime harness](../tools/qa/visual_snapshot_smoke.py)
- **Affected files** [Seeded scenes and exact grading](../lib/games/memory/visual_snapshot_rules.dart), [rotatable objects and grid controls](../lib/games/memory/visual_snapshot_screen.dart), and [ordered placements](../lib/games/memory/visual_snapshot_session.dart).
- **Expected** Every scene uses distinct objects and unoccupied coordinates. Rebuilding permits any order, relocation and rotation. A pose is correct only when both the cell and rotation match. Starter uses half-turns and higher tiers use quarter-turns. A second object cannot occupy the same cell. Reload restores positions and rotations.
- **Actual and retest** The independent oracle checked 3,000 decks for bounded cells and rotations. Chrome rebuilt five Standard scenes at 24/25 and 96/100, recovered a moved object's cell and rotation, blocked a collision and verified Vietnamese direction feedback. The 320 px 200% text test and SQLite v18 transfer passed. Android API 35 verified the release lock. [Rendered scene](audit-evidence/preview-visual-snapshot-study-en.png) · [Recovered grid](audit-evidence/preview-visual-snapshot-recovered-en.png) · [Vietnamese review](audit-evidence/preview-visual-snapshot-practice-vi-dark.png) · [Android lock](audit-evidence/android-visual-snapshot-locked.png)
- **Remaining remediation** Verify tactile navigation and direction symbol recognition on physical displays and validate signed access and production modes. Both P0 findings remain open.

<a id="location-recall-verification"></a>
## AUD-002 and AUD-005 follow-up · MEM18 Location Recall

- **Evidence and reproduction** Open `?game=MEM18` in the debug preview. Study how the landmarks sit beside the river, trails and terrain. Hide the map and place one landmark, then reload. Verify the occupied location and next prompt. Undo the placement and compare the final review against the original map. Open the Android release entry in Games. [Runtime harness](../tools/qa/location_recall_smoke.py)
- **Affected files** [Anchor generation and grading](../lib/games/memory/location_recall_rules.dart), [original map rendering](../lib/games/memory/location_recall_map.dart), [bilingual gameplay](../lib/games/memory/location_recall_screen.dart), and [placement replay](../lib/games/memory/location_recall_session.dart).
- **Expected** Landmarks use valid, distinct, nonoverlapping anchors. Higher tiers offer more named locations and a longer interval before recall. Reflection changes visual coordinates consistently while preserving a site's identity. Reload and transfer recover the same orientation and occupied locations. Only the exact original site counts.
- **Actual and retest** The oracle checked 3,000 decks, including reachable 48 px targets at the minimum supported map size and seeded landmarks across all zones. Chrome scored 19/20 and 95/100 after a deliberate wrong site, reopened the same map and next landmark and verified undo. Vietnamese practice and 200% text passed. SQLite preserved the active map through v18 transfer. Android API 35 verified the release lock. [Stylized map](audit-evidence/preview-location-recall-study-en.png) · [Recovered pin](audit-evidence/preview-location-recall-recovered-en.png) · [Vietnamese practice](audit-evidence/preview-location-recall-practice-vi-dark.png) · [Android lock](audit-evidence/android-location-recall-locked.png)
- **Remaining remediation** Validate contrasting map terrain and touch targets on physical devices, verify signed access, and calibrate recall across map orientations. Both P0 findings remain open.

<a id="memory-matrix-verification"></a>
## AUD-002 and AUD-005 follow-up · MEM19 Memory Matrix

- **Evidence and reproduction** Open `?game=MEM19` and choose Standard. Observe the timed matrix. After concealment, mark which squares contained tiles and complete the shape layer. Apply a deliberately wrong texture to an otherwise correct tile, then reload. Verify the partial texture and completed layers. Check the Android release entry in Games. [Runtime harness](../tools/qa/memory_matrix_smoke.py)
- **Affected files** [Generation and score](../lib/games/memory/memory_matrix_rules.dart), [pattern artwork](../lib/games/memory/memory_matrix_grid.dart), [timed exposure and layer controls](../lib/games/memory/memory_matrix_screen.dart), and [action checkpoint](../lib/games/memory/memory_matrix_session.dart).
- **Expected** Every marked square receives a shape and texture before the review. Tiles with only the correct location or one correct attribute receive zero. The data keeps confirmed cells and their current layer on reload and transfer. Texture cues remain distinguishable without color.
- **Actual and retest** The oracle checked 3,000 deterministic decks and shared-attribute distractors. Chrome verified concealment, recovered both completed layers and a partial texture, and graded 24/25 at 96/100. Narrow Vietnamese practice and the 200% text widget test passed. SQLite v18 kept the partial texture. Android API 35 verified the release lock. [Timed study](audit-evidence/preview-memory-matrix-study-en.png) · [Recovered texture](audit-evidence/preview-memory-matrix-recovered-en.png) · [Vietnamese review](audit-evidence/preview-memory-matrix-practice-vi-dark.png) · [Android lock](audit-evidence/android-memory-matrix-locked.png)
- **Remaining remediation** Tune timing and visual texture discrimination on physical devices, test a screen-reader playthrough and verify signed access and the mode matrix. Both P0 findings remain open.

<a id="n-back-verification"></a>
## AUD-002 and AUD-005 follow-up · MEM20 N-Back

- **Evidence and reproduction** Open `?game=MEM20` in the debug preview, start Starter and note the warm-up. Compare the displayed shapes one step apart. Answer the first scored cue and reload to check the same shape and recorded choice. Leave one nonmatch unanswered. Complete Vietnamese practice using both channels. Open N-Back in Android release Games. [Runtime harness](../tools/qa/n_back_smoke.py)
- **Affected files** [Target distribution and balanced scoring](../lib/games/memory/n_back_rules.dart), [paced and bilingual cues](../lib/games/memory/n_back_screen.dart), [ordered responses](../lib/games/memory/n_back_session.dart), and [timed history](../lib/core/storage/completed_game_history_sql.dart).
- **Expected** The first N cues are unscored. Each scored cue references the one exactly N positions earlier. Match recognition and rejection receive equal weight for each active channel. Missing answers earn zero. Recovery restores the current cue and any saved answers.
- **Actual and retest** The oracle checked 3,000 streams and exact target counts in each third. An always-different strategy scored 50/100. Chrome played the natural cadence, recognized 6/6 matches, rejected 11/12 nonmatches and verified 17/18 raw decisions at a balanced 96/100. It resumed the answered cue with a new response window and verified single-channel timeout and two-channel Vietnamese practice. The 200% text and v18 partial-channel transfer tests passed. Android API 35 verified the release lock. [Warm-up](audit-evidence/preview-n-back-warmup-en.png) · [Recovered decision](audit-evidence/preview-n-back-recovered-en.png) · [Vietnamese review](audit-evidence/preview-n-back-practice-vi-dark.png) · [Android lock](audit-evidence/android-n-back-locked.png)
- **Remaining remediation** Calibrate cue timing and assistive-technology pacing. Validate interrupted-window comparability before including timed results in ranked or normed modes. Complete entitled signed play. Both P0 findings remain open.

<a id="symbol-sequence-verification"></a>
## AUD-002 and AUD-005 follow-up · LOG03 Symbol Sequence

- **Evidence and reproduction** Open `?game=LOG03` in the Logic debug preview. Choose Advanced. Infer the cycle by comparing neighboring symbols' shapes, directions and fills. Choose one wrong symbol and reload from the explanation. Observe the saved choice, answer and sequence. Open Symbol Sequence from Android release Games. [Runtime harness](../tools/qa/symbol_sequence_smoke.py)
- **Affected files** [Transformations and generator](../lib/games/logic/symbol_sequence_rules.dart), [rendered sequence and worked review](../lib/games/logic/symbol_sequence_screen.dart), [ordered grades](../lib/games/logic/symbol_sequence_session.dart), and [debug preview entry](../tools/qa/logic_game_preview.dart).
- **Expected** The stated cycle fits every observed transition. Each phase determines an exact transformation, so one option gives the next symbol. Shape cycle, fill and orientation stay readable without color. Feedback shows the operations and the one to apply next. Reload retains the graded round.
- **Actual and retest** The oracle derived all phases independently on 3,000 decks and rejected duplicate and ambiguous options. Chrome derived the next symbol from the rendered attributes, scored 9/10 at 90/100, recovered the deliberate miss and verified Vietnamese explanation. The 200% text and SQLite v18 tests passed. Android API 35 verified the release lock. [Rendered sequence](audit-evidence/preview-symbol-sequence-board-en.png) · [Recovered review](audit-evidence/preview-symbol-sequence-recovered-en.png) · [Vietnamese practice](audit-evidence/preview-symbol-sequence-practice-vi-dark.png) · [Android lock](audit-evidence/android-symbol-sequence-locked.png)
- **Remaining remediation** Calibrate difficulty and symbol recognition with physical and assistive-technology play. Verify signed access and the mode matrix. Both P0 findings remain open.

<a id="truth-lies-verification"></a>
## AUD-002 and AUD-005 follow-up · LOG05 Truth & Lies

- **Evidence and reproduction** Open `?game=LOG05`, select Advanced and evaluate all speaker statements. Choose a role and reload. Verify the role is still selected, then change another role before grading. After a deliberate miss, compare the correct roles and each statement's truth value. Open the Android release entry. [Runtime harness](../tools/qa/truth_lies_smoke.py)
- **Affected files** [Truth tables and seeded generator](../lib/games/logic/truth_lies_rules.dart), [bilingual statements and role controls](../lib/games/logic/truth_lies_screen.dart), and [durable role history](../lib/games/logic/truth_lies_session.dart).
- **Expected** Each puzzle has a unique consistent assignment. Roles remain editable up to grading and survive reopening. The review identifies the correct roles and evaluates the spoken statements under the solution. Speaker headings support navigation in the accessibility tree.
- **Actual and retest** Independent truth tables checked 3,000 decks. A separate Chrome oracle extracted the rendered statements and tried all 64 Advanced assignments. Chrome scored 35/36 and 97/100 after one deliberate wrong role, verified an edit and exact recovery, and confirmed individual Vietnamese speaker headings and score explanations. SQLite v18 and 200% narrow text passed. Android API 35 verified the release lock. [Rendered statements](audit-evidence/preview-truth-lies-board-en.png) · [Recovered choice](audit-evidence/preview-truth-lies-recovered-en.png) · [Vietnamese review](audit-evidence/preview-truth-lies-practice-vi-dark.png) · [Android lock](audit-evidence/android-truth-lies-locked.png)
- **Remaining remediation** Independently review the phrasing and difficulty of both languages. Verify assistive-technology navigation and signed access on physical devices, and complete the required mode matrix. Both P0 findings remain open.

<a id="aud-046"></a>
### AUD-046 · P2 · Truth & Lies merged each entire review card into its speaker heading

- **Evidence and reproduction** Enable Chrome accessibility, complete Vietnamese practice and inspect the review headings. Adding a heading flag alone caused Flutter Web to announce the statement, correct role, chosen role and explanation as part of the heading.
- **Affected file** [Speaker card semantics](../lib/games/logic/truth_lies_screen.dart).
- **Expected** Each heading consists of the speaker name. The statement, roles and review remain separately readable below it.
- **Actual and remediation** The preview merged its review text into the heading's accessible name. An explicit semantic boundary isolates the heading. Chrome found the exact Vietnamese heading and separately read the role correction. [Regression](../tools/qa/truth_lies_smoke.py)

<a id="constraint-puzzle-verification"></a>
## AUD-002 and AUD-005 follow-up · LOG07 Constraint Puzzle

- **Evidence and reproduction** Open `?game=LOG07` in the Logic preview and start Advanced. Solve the rendered ordering constraints. Swap the first two tiles, reload and verify both positions. Submit the altered arrangement and compare the violated clue to the correct ordering. Check the Android release entry. [Runtime harness](../tools/qa/constraint_puzzle_smoke.py)
- **Affected files** [Constraint generator and grading](../lib/games/logic/constraint_puzzle_rules.dart), [placement and review controls](../lib/games/logic/constraint_puzzle_screen.dart), and [ordered storage](../lib/games/logic/constraint_puzzle_session.dart).
- **Expected** Each board admits one valid arrangement. Advanced contains separation and between constraints. Moving a placed tile onto an occupied slot swaps them. The review marks violated clues and reload preserves every placement.
- **Actual and retest** Independent enumeration checked 3,000 decks. Chrome parsed the rendered clues and tried all 720 Advanced permutations, recovered the exact tile swap and graded 34/36 at 94/100. The dark Vietnamese exercise showed the violated clue. The 200% text test and v18 transfer passed. Android API 35 verified the release lock. [Rendered clues](audit-evidence/preview-constraint-puzzle-board-en.png) · [Recovered swap](audit-evidence/preview-constraint-puzzle-recovered-en.png) · [Vietnamese review](audit-evidence/preview-constraint-puzzle-practice-vi-dark.png) · [Android lock](audit-evidence/android-constraint-puzzle-locked.png)
- **Remaining remediation** Calibrate ordering difficulty and verify physical keyboard, touch and assistive-technology play. Verify signed access and all applicable modes. Both P0 findings remain open.

<a id="code-breaker-verification"></a>
## AUD-002 and AUD-005 follow-up · LOG08 Code Breaker

- **Evidence and reproduction** Open `?game=LOG08` in the Logic preview and choose Advanced. Enumerate candidates from the visible clues. Enter two copies of a symbol, reload and verify both remain in the draft. Finish the guess and compare its exact and misplaced counts to the final code. Verify the Android release access state. [Runtime harness](../tools/qa/code_breaker_smoke.py)
- **Affected files** [Candidate generator, feedback and scoring](../lib/games/logic/code_breaker_rules.dart), [bilingual draft and clues](../lib/games/logic/code_breaker_screen.dart), and [ordered guesses](../lib/games/logic/code_breaker_session.dart).
- **Expected** Opening clues preserve the secret and admit between two and the allowed number of compatible candidates. Each symbol occurrence contributes once. Starter and Standard enforce unique symbols. Advanced permits repeats. A duplicate guess with existing feedback does not consume an attempt. Expiry gives zero.
- **Actual and retest** An independent oracle checked 3,000 puzzles, legal candidates and feedback. Chrome solved the code from visible clues in three guesses at 87/100, recomputed every displayed exact and misplaced count, and recovered the partial repeated draft. Narrow Vietnamese practice rejected a prior clue as a repeated guess. The 200% text and v18 draft transfer tests passed. Android API 35 verified the release lock. [Opening clues](audit-evidence/preview-code-breaker-board-en.png) · [Recovered draft](audit-evidence/preview-code-breaker-recovered-en.png) · [Vietnamese review](audit-evidence/preview-code-breaker-practice-vi-dark.png) · [Android lock](audit-evidence/android-code-breaker-locked.png)
- **Remaining remediation** Calibrate the difficulty of the opening clue sets and physical keyboard input, and verify signed access and the full mode matrix. Both P0 findings remain open.

<a id="balance-logic-verification"></a>
## AUD-002 and AUD-005 follow-up · LOG09 Balance Logic

- **Evidence and reproduction** Open `?game=LOG09` in the Logic preview. Choose Advanced. Translate the visible pans to equalities, solve for the requested piece and use a deliberately wrong answer on the first board. Reload from its review and compare every pan and substituted total. Check the Android release entry. [Runtime harness](../tools/qa/balance_logic_smoke.py)
- **Affected files** [Integer generation and scoring](../lib/games/logic/balance_logic_rules.dart), [pan artwork and feedback](../lib/games/logic/balance_logic_screen.dart), and [ordered review recovery](../lib/games/logic/balance_logic_session.dart).
- **Expected** Both pans represent exact equal weights. The set of balances determines one feasible positive solution. One answer has the requested weight. The review shows the correct weight and exact totals, then survives reopening.
- **Actual and retest** An independent enumeration checked 3,000 decks. Chrome reconstructed the equations solely from rendered pans, scored 7/8 at 88/100, reopened the exact wrong review and confirmed Vietnamese arithmetic feedback. The 200% text and v18 tests passed. Android API 35 verified the release lock. [Rendered pans](audit-evidence/preview-balance-logic-board-en.png) · [Recovered review](audit-evidence/preview-balance-logic-recovered-en.png) · [Vietnamese review](audit-evidence/preview-balance-logic-practice-vi-dark.png) · [Android lock](audit-evidence/android-balance-logic-locked.png)
- **Remaining remediation** Validate weight notation and screen-reader pacing on hardware. Calibrate the difficulty of multi-equation systems, complete the mode matrix and verify signed access. Both P0 findings remain open.

<a id="order-puzzle-verification"></a>
## AUD-002 and AUD-005 follow-up · LOG10 Order Puzzle

- **Evidence and reproduction** Open `?game=LOG10` in the Logic preview and start Advanced. Find two different sequences that satisfy every precedence clue. Use the move buttons to construct each order in a fresh profile. Reload after one move and retain the chosen sequence. Submit a deliberately invalid order in another round to check per-clue grading. Verify Android release access. [Runtime harness](../tools/qa/order_puzzle_smoke.py)
- **Affected files** [Partial-order generation and scoring](../lib/games/logic/order_puzzle_rules.dart), [accessible movements and review](../lib/games/logic/order_puzzle_screen.dart), and [ordered swap replay](../lib/games/logic/order_puzzle_session.dart).
- **Expected** Each board starts out unsolved and admits multiple valid orders. Every order satisfying all displayed clues receives full credit. Invalid orders earn credit only for satisfied clues. Reopening preserves all moves.
- **Actual and retest** An independent oracle enumerated all orders on 3,000 decks. Chrome verified two independently derived orders for the same first puzzle, reopened the exact moved order and matched the 26/32 clue count and 81/100 after an invalid submission. Narrow Vietnamese practice confirmed full credit for an alternate order. The 200% layout and SQLite v18 transfer passed. Android verified the release lock and Windows compiled. [Rendered clues](audit-evidence/preview-order-puzzle-board-en.png) · [Recovered move](audit-evidence/preview-order-puzzle-recovered-en.png) · [Vietnamese alternate order](audit-evidence/preview-order-puzzle-practice-vi-dark.png) · [Android lock](audit-evidence/android-order-puzzle-locked.png)
- **Remaining remediation** Validate practical clue difficulty, move focus with physical assistive technology and signed access and modes. Both P0 findings remain open.

<a id="aud-047"></a>
### AUD-047 · P2 · Order Puzzle repeated move button names on hover

- **Evidence and reproduction** Turn on Chrome accessibility and move a displayed exhibit. Inspect the button that shows a tooltip after hovering or clicking. The initial preview could expose a duplicate name such as “Move Compass up Move Compass up.”
- **Affected file** [Reorder controls](../lib/games/logic/order_puzzle_screen.dart).
- **Expected** The visible tooltip and semantic control identify the move once. The moved item has an independently navigable row label.
- **Actual and remediation** Tooltips were included in the move buttons' semantic names. The visual tooltip now omits its own semantic entry and the button has one explicit name. Each row has a separate heading. Chrome repeatedly used exact-label moves and located individual rows in both locales. [Regression harness](../tools/qa/order_puzzle_smoke.py)

<a id="deduction-cards-verification"></a>
## AUD-002 and AUD-005 follow-up · LOG11 Deduction Cards

- **Evidence and reproduction** Open `?game=LOG11` in the Logic preview and start Advanced. Evaluate the rendered clues, intentionally keep one card that fails the first clue, and compare the review to all visible decisions. Mark a card in the second clue, reload before checking and compare the selection. Complete all boards and verify the Android release entry. [Runtime harness](../tools/qa/deduction_cards_smoke.py)
- **Affected files** [Clue generation and scoring](../lib/games/logic/deduction_cards_rules.dart), [card controls and review](../lib/games/logic/deduction_cards_screen.dart), and [action replay](../lib/games/logic/deduction_cards_session.dart).
- **Expected** Every clue removes at least one candidate. One candidate survives all clues. The grade counts each visible exit or keep decision. The next clue uses the correct survivors after review. An unchecked selection survives reload.
- **Actual and retest** Independent checks verified 3,000 generated decks. Chrome Advanced matched 167/168 decisions at 99/100 after an intentional error, presented the correct survivors and recovered the unchecked selection exactly. Vietnamese practice checked both clues. The 200% Vietnamese layout and v18 transfer tests passed. Android verified the release lock. [Board](audit-evidence/preview-deduction-cards-board-en.png) · [Recovered selection](audit-evidence/preview-deduction-cards-recovered-en.png) · [Result](audit-evidence/preview-deduction-cards-result-en.png) · [Vietnamese review](audit-evidence/preview-deduction-cards-practice-vi-dark.png) · [Android lock](audit-evidence/android-deduction-cards-locked.png)
- **Remaining remediation** Calibrate clue difficulty and card scanning with players, test with physical assistive technology, complete the required modes and verify signed access. Both P0 findings remain open.

<a id="boolean-challenge-verification"></a>
## AUD-002 and AUD-005 follow-up · LOG12 Boolean Challenge

- **Evidence and reproduction** Open `?game=LOG12` in the Logic preview and choose Advanced. Parse each expression from the visible variables and parentheses. Enter one incorrect result, reload while reviewing and compare the expression, values and selected response. Complete all ten rounds and verify the Android release route. [Runtime harness](../tools/qa/boolean_challenge_smoke.py)
- **Affected files** [Expression generation and scoring](../lib/games/logic/boolean_challenge_rules.dart), [bilingual expression and review](../lib/games/logic/boolean_challenge_screen.dart), and [checkpoint replay](../lib/games/logic/boolean_challenge_session.dart).
- **Expected** Each expression has one truth value for the displayed assignment. Every variable influences the expression for some assignment. The deck has a balanced answer distribution. Grading and reopening preserve the selected answer and complete operator review.
- **Actual and retest** The independent truth-table validator checked 3,000 decks. Chrome independently evaluated the ten visible Advanced expressions and matched 9/10 at 90/100 after one planned miss. The review and original values survived reload. Vietnamese practice, the 200% text test and v18 transfer passed. Android verified the release lock. [Board](audit-evidence/preview-boolean-challenge-board-en.png) · [Recovered review](audit-evidence/preview-boolean-challenge-recovered-en.png) · [Vietnamese review](audit-evidence/preview-boolean-challenge-practice-vi-dark.png) · [Result](audit-evidence/preview-boolean-challenge-result-en.png) · [Android lock](audit-evidence/android-boolean-challenge-locked.png)
- **Remaining remediation** Validate readability and operator notation with players and assistive technology. Calibrate transitions between the tiers, complete the required modes and verify signed access. Both P0 findings remain open.

<a id="logic-gates-verification"></a>
## AUD-002 and AUD-005 follow-up · LOG13 Logic Gates

- **Evidence and reproduction** Open `?game=LOG13` in the Logic preview and choose Advanced. Read the target for each of the eight row assignments. Add AND, select A, wait for the second-signal prompt and reload. Resume, wire B, connect the output and grade. Check whether every mismatch agrees with the visible target. Solve the remaining seven boards within the budget. [Runtime harness](../tools/qa/logic_gates_smoke.py)
- **Affected files** [Gate editor and scoring](../lib/games/logic/logic_gates_rules.dart), [bilingual circuit and truth table](../lib/games/logic/logic_gates_screen.dart), and [checkpoint replay](../lib/games/logic/logic_gates_session.dart).
- **Expected** The target is feasible and demands exactly the stated budget. Wiring references existing signals in acyclic order. The score reflects matching rows and accepts equivalent circuits. Reopening preserves an unfinished connection.
- **Actual and retest** The independent shortest-path oracle checked 3,000 decks. Chrome reconstructed each target from the rendered rows, found four-gate solutions and graded the eight boards at 61/64 rows and 95/100 after one intentional partial circuit. The pending wire survived reload. Narrow Vietnamese practice accepted the reversed operand order. The 200% layout, v18 transfer and Android release lock passed. [Table](audit-evidence/preview-logic-gates-board-en.png) · [Recovered wire](audit-evidence/preview-logic-gates-recovered-en.png) · [Graded rows](audit-evidence/preview-logic-gates-graded-en.png) · [Vietnamese practice](audit-evidence/preview-logic-gates-practice-vi-dark.png) · [Android lock](audit-evidence/android-logic-gates-locked.png)
- **Remaining remediation** Observe circuit-building and ranking transitions with players and verify physical assistive technology, signed access and the production mode matrix. Both P0 findings remain open.

<a id="set-theory-verification"></a>
## AUD-002 and AUD-005 follow-up · LOG14 Set Theory

- **Evidence and reproduction** Open `?game=LOG14` in the Logic preview and choose Advanced. Compute the result using the visible sets and expression. Select an extra element and reload once its checked state is visible. Grade all ten rounds and verify both the visible score and the Android release route. [Runtime harness](../tools/qa/set_theory_smoke.py)
- **Affected files** [Set generator and scoring](../lib/games/logic/set_theory_rules.dart), [bilingual selection and feedback](../lib/games/logic/set_theory_screen.dart), and [checkpoint replay](../lib/games/logic/set_theory_session.dart).
- **Expected** Every generated result has one exact membership list. Any selection order is valid. Extra or missing elements lose the round. Reopening preserves checked membership.
- **Actual and retest** An independent set implementation checked 3,000 decks. Chrome solved all rendered expressions and scored 9/10 at 90/100 after deliberately including an extra element. Reload restored that element before submission. Vietnamese practice identified one missing and one extra element. The 200% layout, v18 transfer and Android release lock passed. [Board](audit-evidence/preview-set-theory-board-en.png) · [Recovered selection](audit-evidence/preview-set-theory-recovered-en.png) · [Vietnamese review](audit-evidence/preview-set-theory-practice-vi-dark.png) · [Android lock](audit-evidence/android-set-theory-locked.png)
- **Remaining remediation** Observe notation comprehension and selection pacing with players, verify physical assistive technology and complete the required modes and signed access. Both P0 findings remain open.

<a id="aud-048"></a>
### AUD-048 · P2 · Set Theory depended on a remote symbol font

- **Evidence and reproduction** Open the Advanced Set Theory debug preview with the browser blocking non-local traffic and inspect requests while displaying the expression or opening its legend. The initial preview requested a fallback from `fonts.gstatic.com`.
- **Affected files** [Set Theory notation](../lib/games/logic/set_theory_screen.dart), [bundled font configuration](../pubspec.yaml), and [font provenance](../assets/manifest.json).
- **Expected** The installed application renders each symbol and the empty set without requesting any remote asset.
- **Actual and remediation** The bundled Roboto font omitted several set symbols. A locally bundled, renamed five-character subset covers the expression, legend and empty selection. The original notice ships with the subset. The Chrome retest completed both languages with zero non-local requests and no browser errors. [Source release](https://github.com/notofonts/math/releases/tag/NotoSansMath-v3.000) · [Source license](https://github.com/notofonts/math/blob/NotoSansMath-v3.000/OFL.txt) · [Reproducible subset](../tools/asset_pipeline/subset_set_theory_font.py)

<a id="aud-049"></a>
### AUD-049 · P2 · Set Theory did not expose checked membership on the actionable element

- **Evidence and reproduction** In the initial preview, enable browser accessibility and toggle a member. Inspect the actionable element before and after the toggle. The browser exposed a button without checked membership.
- **Affected file** [Element selector](../lib/games/logic/set_theory_screen.dart).
- **Expected** Each numbered control exposes one accessible label, an actionable role and the current checked state. The checked state survives reload.
- **Actual and remediation** The control now merges its activation, label and checked state into one checkbox. Its visual check mark also identifies membership. Chrome verified the checked state after each selection and after reopening the first round. [Runtime regression](../tools/qa/set_theory_smoke.py)

<a id="shape-deduction-verification"></a>
## AUD-002 and AUD-005 follow-up · LOG15 Shape Deduction

- **Evidence and reproduction** Open `?game=LOG15` in the Logic preview and choose Advanced. Enumerate the possible designs from visible attribute choices. Select one wrong attribute on the first board and reload after the control reports it checked. Finish the board and verify the grade and the remaining six unique designs. [Runtime harness](../tools/qa/shape_deduction_smoke.py)
- **Affected files** [Clue generation and scoring](../lib/games/logic/shape_deduction_rules.dart), [bilingual builder](../lib/games/logic/shape_deduction_screen.dart), and [checkpoint replay](../lib/games/logic/shape_deduction_session.dart).
- **Expected** Each board has one design satisfying all clues and each generated clue eliminates a possible alternative. The grade grants partial credit by attribute. Reopening preserves the checked attribute and unselected controls.
- **Actual and retest** Independent enumeration checked 3,000 decks for uniqueness and clue necessity. Chrome solved every rendered design, recovered the partial first board and matched 27/28 at 96/100. Vietnamese practice graded 2/3. The 200% layout, v18 transfer and Android release lock passed. [Board](audit-evidence/preview-shape-deduction-board-en.png) · [Recovered design](audit-evidence/preview-shape-deduction-recovered-en.png) · [Vietnamese review](audit-evidence/preview-shape-deduction-practice-vi-dark.png) · [Android lock](audit-evidence/android-shape-deduction-locked.png)
- **Remaining remediation** Test clue comprehension and control pacing with players and physical assistive technology, and complete the required modes and signed access. Both P0 findings remain open.

<a id="aud-050"></a>
### AUD-050 · P2 · Shape Deduction clipped long attribute labels at 200% text

- **Evidence and reproduction** Launch Vietnamese practice on a 320 logical pixel viewport with text scale set to 200%. Inspect the longer shape labels while choosing an attribute. The initial widget test reported horizontal overflow of 13 and 97 logical pixels.
- **Affected file** [Attribute controls](../lib/games/logic/shape_deduction_screen.dart).
- **Expected** Full labels and the checked indicator remain visible at 200%. Keyboard and assistive technology can still locate the control.
- **Actual and remediation** The original row measured labels without a horizontal limit. The label can now wrap in the button. The 200% widget regression and bilingual Chrome run passed. [Layout regression](../test/shape_deduction_screen_test.dart)

<a id="river-crossing-verification"></a>
## AUD-002 and AUD-005 follow-up · LOG16 River Crossing

- **Evidence and reproduction** Open `?game=LOG16` in the Logic preview and choose Advanced. Solve the rendered safety pairs by enumerating legal shores and loads. Reserve one seat, reload the draft, then complete and undo the first crossing. Solve all four boards and check whether the undone trip remains in the score. Verify the Android release route. [Runtime harness](../tools/qa/river_crossing_smoke.py)
- **Affected files** [Crossing, search and scoring rules](../lib/games/logic/river_crossing_rules.dart), [ferry controls](../lib/games/logic/river_crossing_screen.dart), and [checkpoint replay](../lib/games/logic/river_crossing_session.dart).
- **Expected** Every board has a feasible shortest route. The ferry rejects oversized, absent or unsafe loads. A legal move is reversible before completion. Undo restores the banks and retains effort. Reopening restores the ferry position and checked passenger.
- **Actual and retest** Independent state-space exploration verified 3,000 decks. Chrome derived all four nine-trip routes from the rendered safety pairs. It recovered the first reserved seat and scored 98/100 after one undone trip. Vietnamese practice blocked an unsafe pairing. The 200% layout, v18 transfer and Android release lock passed. [Restored seat](audit-evidence/preview-river-crossing-recovered-en.png) · [Graded undo](audit-evidence/preview-river-crossing-graded-en.png) · [Vietnamese safety](audit-evidence/preview-river-crossing-practice-vi-dark.png) · [Android lock](audit-evidence/android-river-crossing-locked.png)
- **Remaining remediation** Calibrate the step from solo seats to paired transport with players. Verify physical assistive technology, required modes and signed access. Both P0 findings remain open.

<a id="knights-tour-verification"></a>
## AUD-002 and AUD-005 follow-up · LOG17 Knight’s Tour

- **Evidence and reproduction** Open `?game=LOG17` in the Logic preview and choose Advanced. Find a tour from the visible start and obstacles. Tab to its first legal cell and activate it with Enter. Reload after the move, verify the numbered trail and undo once. Complete all five boards and verify the Android release entry. [Runtime harness](../tools/qa/knights_tour_smoke.py)
- **Affected files** [Tour generation, movement and scoring](../lib/games/logic/knights_tour_rules.dart), [accessible board and piece](../lib/games/logic/knights_tour_screen.dart), and [checkpoint replay](../lib/games/logic/knights_tour_session.dart).
- **Expected** Every obstacle layout and start admits a complete trail. Legal moves reach an unvisited open square by an L-shaped leap. Any completed tour is accepted. Undo restores position and retains effort. Reopening restores the trail, effort and same obstacles.
- **Actual and retest** Independent checks verified 3,000 decks. Chrome found tours on all five Advanced boards from the rendered cells, verified keyboard activation and restored the numbered trail after reload. One deliberate undo produced 99/100. Vietnamese practice, 200% layout, v18 transfer and the Android release lock passed. Windows compiled. [Rendered board](audit-evidence/preview-knights-tour-board-en.png) · [Restored trail](audit-evidence/preview-knights-tour-recovered-en.png) · [Vietnamese practice](audit-evidence/preview-knights-tour-practice-vi-dark.png) · [Android lock](audit-evidence/android-knights-tour-locked.png)
- **Remaining remediation** Validate route difficulty with players and keyboard and screen-reader pacing on physical devices. Complete the required modes and signed access. Both P0 findings remain open.

<a id="aud-051"></a>
### AUD-051 · P2 · Knight’s Tour legal cells rendered shorter than other cells

- **Evidence and reproduction** Open Advanced in the initial Chrome preview at 1260 × 1100 and compare the highlighted legal cells with the static squares on the same row. The buttons had a lower intrinsic height and broke the grid alignment.
- **Affected file** [Tour board](../lib/games/logic/knights_tour_screen.dart).
- **Expected** All squares share the same dimensions. Legal marks and keyboard targets fit their square.
- **Actual and remediation** The row now stretches every child to the same height. The 200% Vietnamese widget test compares a legal and blocked cell directly. Chrome's recovered board shows aligned squares. [Retest screenshot](audit-evidence/preview-knights-tour-recovered-en.png) · [Geometry test](../test/knights_tour_screen_test.dart)

<a id="domino-logic-verification"></a>
## AUD-002 and AUD-005 follow-up · LOG18 Domino Logic

- **Evidence and reproduction** Open `?game=LOG18` in the Logic preview and choose Advanced. Derive a covering from the visible dominoes, adjacency signs and corner values. Reverse one non-double tile, select its first cell and reload. Verify the pending cell and orientation before finishing all six boards. Recompute score from the displayed pips. [Runtime harness](../tools/qa/domino_logic_smoke.py)
- **Affected files** [Board generator and score](../lib/games/logic/domino_logic_rules.dart), [bilingual board and controls](../lib/games/logic/domino_logic_screen.dart), and [checkpoint replay](../lib/games/logic/domino_logic_session.dart).
- **Expected** Every board admits an exact cover. Placements use a tray tile once over two touching free cells. Every full arrangement is graded against each edge and corner clue. Reopening retains the draft orientation and first cell.
- **Actual and retest** An independent exact-cover search checked 3,000 decks. Chrome derived coverings from the rendered boards and verified 167/168 clues at 99/100 after deliberately reversing one tile. Reload restored the orientation and first half. Practice in Vietnamese accepted both horizontal and vertical placements. The 200% layout, v18 transfer and Android release lock passed. [Board](audit-evidence/preview-domino-logic-board-en.png) · [Recovered placement](audit-evidence/preview-domino-logic-recovered-en.png) · [Graded board](audit-evidence/preview-domino-logic-graded-en.png) · [Vietnamese practice](audit-evidence/preview-domino-logic-practice-vi-dark.png) · [Android lock](audit-evidence/android-domino-logic-locked.png)
- **Remaining remediation** Observe pip readability and 4 × 4 completion time with players. Verify physical assistive technology, the required modes and signed access. Both P0 findings remain open.

<a id="rule-discovery-verification"></a>
## AUD-002 and AUD-005 follow-up · LOG19 Rule Discovery

- **Evidence and reproduction** Open `?game=LOG19` in the Logic preview and choose Advanced. Compare the rendered examples against the listed hypothesis types. Enter one deliberate misclassification and reload after its selected state appears. Complete all eight boards and verify the score and Android release entry. [Runtime harness](../tools/qa/rule_discovery_smoke.py)
- **Affected files** [Hypothesis generation and grading](../lib/games/logic/rule_discovery_rules.dart), [bilingual classifier and card semantics](../lib/games/logic/rule_discovery_screen.dart), and [checkpoint replay](../lib/games/logic/rule_discovery_session.dart).
- **Expected** The examples determine one rule among the allowed hypotheses. Unseen cards are distinct from examples and equally split between labels. Each explicit classification is graded and survives reload.
- **Actual and retest** An independent implementation checked 3,000 decks. Chrome enumerated the 310 allowed Advanced rules and independently solved each rendered board. It recovered the deliberately wrong selection and matched 47/48 at 98/100. Vietnamese practice identified the hidden condition and wrong label. The 200% layout, v18 transfer and Android release lock passed. [Board](audit-evidence/preview-rule-discovery-board-en.png) · [Recovered choice](audit-evidence/preview-rule-discovery-recovered-en.png) · [Vietnamese review](audit-evidence/preview-rule-discovery-practice-vi-dark.png) · [Android lock](audit-evidence/android-rule-discovery-locked.png)
- **Remaining remediation** Validate how quickly players compare six attributes, test physical assistive technology and complete the mode matrix and signed access. Both P0 findings remain open.

<a id="aud-052"></a>
### AUD-052 · P2 · Rule Discovery interleaved neighboring card labels and attributes

- **Evidence and reproduction** Open Advanced in the initial Chrome preview at a desktop width that places two example cards on one row. Inspect the accessibility tree. It announced both card statuses before their separate attributes, making ownership ambiguous.
- **Affected file** [Rule Discovery cards](../lib/games/logic/rule_discovery_screen.dart).
- **Expected** Each example announces its classification with its own attributes. Unseen cards keep their response controls independently actionable.
- **Actual and remediation** The card now exposes one semantic label for its status and all attributes and keeps each response as a child control. Chrome parsed intact cards and completed all eight exercises. Vietnamese 200% checks an exact card label. [Runtime regression](../tools/qa/rule_discovery_smoke.py)

<a id="detective-logic-verification"></a>
## AUD-002 and AUD-005 follow-up · LOG20 Detective Logic

- **Evidence and reproduction** Open `?game=LOG20` in the Logic preview and choose Advanced. Derive the matching person from the rendered dossiers and condition summaries. Cite only one clue in the first case, select its correct person and reload. Verify both checked controls, then submit. Cite an independently derived shortest proof for each remaining case. Verify the Android release entry. [Runtime harness](../tools/qa/detective_logic_smoke.py)
- **Affected files** [Original case and evidence ledger](../lib/games/logic/detective_logic_content.dart), [minimum proof and scoring](../lib/games/logic/detective_logic_rules.dart), [bilingual verdict controls](../lib/games/logic/detective_logic_screen.dart), and [checkpoint replay](../lib/games/logic/detective_logic_session.dart).
- **Expected** Each case logically identifies one person. Every shortest sufficient proof earns full credit. A correct verdict with insufficient proof earns half credit. Reopening retains the same case, evidence order, checked citations and person.
- **Actual and retest** Independent checks validated all twelve case conclusions and minimum proof sizes over 3,000 seeded orderings. Chrome derived three correct verdicts and matched 83/100 after deliberately submitting one incomplete proof. Reload restored both controls, and Vietnamese practice accepted another shortest proof. The 200% layout, v18 transfer and Android release lock passed. [Case](audit-evidence/preview-detective-logic-case-en.png) · [Recovered verdict](audit-evidence/preview-detective-logic-recovered-en.png) · [English review](audit-evidence/preview-detective-logic-review-en.png) · [Vietnamese review](audit-evidence/preview-detective-logic-practice-vi-dark.png) · [Android lock](audit-evidence/android-detective-logic-locked.png)
- **Remaining remediation** Have independent bilingual readers confirm that each fictional report and its normalized condition agree naturally. Calibrate case-solving time with players, verify physical assistive technology and complete the required modes and signed access. Both P0 findings remain open.

<a id="moving-target-verification"></a>
## AUD-002 and AUD-005 follow-up · ATT04 Moving Target

- **Evidence and reproduction** Open `?game=ATT04` in the Attention preview. Mark and start Continuous Motion practice. Track the six rendered token centers after the markers disappear and select the final location. Start an Advanced Step by Step session in a separate profile, follow the visible swap statements and reload at step three. Finish all seven rounds and verify the Android release entry. [Runtime harness](../tools/qa/moving_target_smoke.py)
- **Affected files** [Layout, trajectories and scoring](../lib/games/attention/moving_target_rules.dart), [continuous and stepped presentations](../lib/games/attention/moving_target_screen.dart), [checkpoint replay](../lib/games/attention/moving_target_session.dart), and [history variants](../lib/core/storage/completed_game_history_sql.dart).
- **Expected** Tokens have deterministic, separated paths after their labels disappear. The selection opens after movement or all steps. Every correctly recognized final position counts. The stepped mode reloads the exact swap. History separates the two presentations.
- **Actual and retest** Independent checks verified 3,000 decks and measured representative sampled arcs inside analytical separation bounds. In Chrome, the oracle followed the marked token through 92 captured animation frames and selected its correct destination. A stepped run reopened swap three and matched 20/21 at 95/100 after one deliberate error. Vietnamese reduced-motion layout at 200%, v18 transfer, distinct history variants and the Android release lock passed. [Marks](audit-evidence/preview-moving-target-mark-en.png) · [Animation frame](audit-evidence/preview-moving-target-motion-en.png) · [Recovered swap](audit-evidence/preview-moving-target-recovered-en.png) · [Vietnamese review](audit-evidence/preview-moving-target-practice-vi-dark.png) · [Android lock](audit-evidence/android-moving-target-locked.png)
- **Remaining remediation** Calibrate pace and target count with players and measure frame time on physical low-end hardware. Verify physical screen-reader behavior, the required modes and signed access. Both P0 findings remain open.

<a id="difference-hunt-verification"></a>
## AUD-002 and AUD-005 follow-up · ATT05 Difference Hunt

- **Evidence and reproduction** Open `?game=ATT05` in the Attention preview and choose Advanced. Compare the rasterized content of every corresponding location and the two exposed scene descriptions. Mark one intentionally wrong location from Scene B and reload. Verify the same checked state in both scenes. Finish all seven rounds and verify the Android release entry. [Runtime harness](../tools/qa/difference_hunt_smoke.py)
- **Affected files** [Scene and change-mask generator](../lib/games/attention/difference_hunt_rules.dart), [original garden artwork](../lib/games/attention/difference_hunt_art.dart), [responsive comparison](../lib/games/attention/difference_hunt_screen.dart), and [checkpoint replay](../lib/games/attention/difference_hunt_session.dart).
- **Expected** The visible and described locations differ exactly where declared. Both scenes share the same selections. The grade counts correct locations and reopening preserves the marks.
- **Actual and retest** The independent mask oracle verified 3,000 decks. Chrome compared paired cell pixels on seven Advanced boards and matched the accessible scene descriptions exactly. It recovered the same location in both panels and graded 27/28 at 96/100. Vietnamese practice passed at 200% text. SQLite v18 transfer and the Android release lock passed. [Paired scenes](audit-evidence/preview-difference-hunt-pair-en.png) · [Recovered mark](audit-evidence/preview-difference-hunt-recovered-en.png) · [Vietnamese review](audit-evidence/preview-difference-hunt-practice-vi-dark.png) · [Android lock](audit-evidence/android-difference-hunt-locked.png)
- **Remaining remediation** Calibrate scene detail and location-switching effort with players, verify physical assistive technology and complete the required modes and signed access. Both P0 findings remain open.

<a id="aud-053"></a>
### AUD-053 · P3 · Difference Hunt reset the open scene when grading

- **Evidence and reproduction** Open Vietnamese practice at 320 logical pixels and 200% text. Mark one location in Scene A and the other in Scene B. Submit while Scene B is open. The initial widget test found Scene A in the review.
- **Affected file** [Comparison controls](../lib/games/attention/difference_hunt_screen.dart).
- **Expected** Review preserves the currently open scene and annotates the selected locations.
- **Actual and remediation** Removing the progress text on review remounted the unkeyed comparison control. Its stable key now preserves the open scene. Vietnamese Chrome and the 200% widget test retained Scene B after submission. [Layout regression](../test/difference_hunt_screen_test.dart)

<a id="symbol-scanner-verification"></a>
## AUD-002 and AUD-005 follow-up · ATT06 Symbol Scanner

- **Evidence and reproduction** Open `?game=ATT06` in the Attention preview. Run Standard in Self-paced rows and compare each symbol's shape and mark with the target. Submit one missed and one false mark and leave all truly blank rows unmarked. Reload after marking an intermediate row. Separately begin timed Starter, mark a glyph, pause and reload after part of the 7.5-second window. Verify the restored row advances automatically and check the Android release entry. [Runtime harness](../tools/qa/symbol_scanner_smoke.py)
- **Affected files** [Generator and score](../lib/games/attention/symbol_scanner_rules.dart), [row rendering and timer](../lib/games/attention/symbol_scanner_screen.dart), [timed actions and backup](../lib/games/attention/symbol_scanner_session.dart), and [history timing](../lib/core/storage/completed_game_history_sql.dart).
- **Expected** Every visible glyph classifies against the target's exact shape and mark. Blank rows are allowed. Score counts true positives and penalizes false positives and false negatives. Timed rows preserve a measured window and exclude a mark received at or after expiry. History separates timed and self-paced sessions.
- **Actual and retest** Independent checks verified 3,000 decks. Chrome graded 25 rendered self-paced rows and matched 39 true marks, one false mark, one miss and five blank rows at 98/100. The resumed timed row retained its mark and advanced after 4.89 seconds. Vietnamese 200%, v18 transfer, the exact deadline regression and Android release lock passed. [Rendered row](audit-evidence/preview-symbol-scanner-line-en.png) · [Recovered mark](audit-evidence/preview-symbol-scanner-recovered-en.png) · [Timed row](audit-evidence/preview-symbol-scanner-timed-en.png) · [Vietnamese review](audit-evidence/preview-symbol-scanner-practice-vi-dark.png) · [Android lock](audit-evidence/android-symbol-scanner-locked.png)
- **Remaining remediation** Calibrate density, visual similarity and timed pacing with players on physical devices. Verify assistive technology, required modes and signed access. Both P0 findings remain open.

<a id="focus-shift-verification"></a>
## AUD-002 and AUD-005 follow-up · ATT07 Focus Shift

- **Evidence and reproduction** Open `?game=ATT07` in the Attention preview and choose Advanced. Read the current cue, derive its unique match and identify when the criterion changes. On the first changed trial, choose the sole card that matches the previous cue. Reload the wrong review, verify the explanation, then finish all 14 trials and check the Android release entry. [Runtime harness](../tools/qa/focus_shift_smoke.py)
- **Affected files** [Criterion schedule and grading](../lib/games/attention/focus_shift_rules.dart), [bilingual cue and cards](../lib/games/attention/focus_shift_screen.dart), and [checkpoint replay](../lib/games/attention/focus_shift_session.dart).
- **Expected** Each trial shows the current criterion and exactly one match. A deliberate switch adds one lure from the previous criterion and an explicit cue. The result separates switched and other accuracy. Reopening keeps the original choice and response.
- **Actual and retest** An independent check verified 3,000 decks. Chrome derived all 14 correct answers, counted ten exposed switches, preserved the wrong first change and showed 9/10 switched and 4/4 other trials at 93/100. Narrow Vietnamese practice explained the wrong previous-rule selection. The 200% text and v18 tests passed. Android verified the release lock. [Changed cue](audit-evidence/preview-focus-shift-cue-en.png) · [Recovered answer](audit-evidence/preview-focus-shift-recovered-en.png) · [Vietnamese review](audit-evidence/preview-focus-shift-practice-vi-dark.png) · [Android lock](audit-evidence/android-focus-shift-locked.png)
- **Remaining remediation** Observe switch comprehension and interference difficulty with players and physical assistive technology. Complete the required modes and signed access. Both P0 findings remain open.

<a id="target-counting-verification"></a>
## AUD-002 and AUD-005 follow-up · ATT08 Target Counting

- **Evidence and reproduction** Open `?game=ATT08` in the Attention preview. Choose Advanced, identify the target detail and count its units in each matching patch. Hide the garden, enter one wrong total and nine exact totals, and use the keyboard or on-screen digits. Reload after typing the first digit. In separate timed Starter sessions, pause after two seconds and resume with and without reloading. Check the Android release catalog entry. [Runtime harness](../tools/qa/target_counting_smoke.py)
- **Affected files** [Scene generation and exact scoring](../lib/games/attention/target_counting_rules.dart), [garden, timer and numeric controls](../lib/games/attention/target_counting_screen.dart), [checkpoint replay](../lib/games/attention/target_counting_session.dart), [shared pause lifecycle](../lib/games/framework/choice_training_screen.dart) and [art provenance](../assets/manifest.json).
- **Expected** Every scene varies matching patch contents, keeps all distractor categories distinguishable and scores the sum of individual target units. The garden disappears during entry. Both modes preserve the draft, and timed play preserves the remaining window across a pause.
- **Actual and retest** Independent sums and coverage checks passed for 3,000 decks. Chrome solved from ten rendered gardens and verified 90/100 with one deliberate error. Numeric keyboard entry, touch controls, exact draft recovery, Vietnamese feedback and v18 portability passed. Android verified the release lock. [Garden](audit-evidence/preview-target-counting-study-en.png) · [Recovered digit](audit-evidence/preview-target-counting-recovered-en.png) · [Timed entry](audit-evidence/preview-target-counting-timed-en.png) · [Vietnamese review](audit-evidence/preview-target-counting-practice-vi-dark.png) · [Android lock](audit-evidence/android-target-counting-locked.png)
- **Remaining remediation** Calibrate scene legibility and timing with players and verify assistive technology on physical devices, required modes and signed access. Both P0 findings remain open.

<a id="aud-054"></a>
### AUD-054 · P2 · Resuming a timed choice session reused the pre-pause clock

- **Evidence and reproduction** In timed Starter Target Counting, display the garden, wait two seconds, pause, then resume in the same tab. The shared pause handler persisted elapsed time only to the session object. Its in-memory round retained the previous elapsed time, which the timer used when its widget remounted. Reloading reconstructed the round correctly.
- **Affected files** [Pause and replay](../lib/games/framework/choice_training_screen.dart), [timed garden](../lib/games/attention/target_counting_screen.dart) and [timed symbol row](../lib/games/attention/symbol_scanner_screen.dart).
- **Expected** A pause preserves the same remaining window with an in-process resume and a page reload.
- **Actual before fix** The in-process resume rebuilt the timer from the round state saved at the last gameplay action. With no input during garden exposure, this restarted the full viewing window.
- **Remediation and verification** Rebuild the round from the saved checkpoint when the pause write succeeds. Chrome measured 3.34 seconds after same-tab resume and 3.36 seconds after reload, following two seconds of exposure and a three-second pause. [Regression harness](../tools/qa/target_counting_smoke.py) · [Automatically concealed garden](audit-evidence/preview-target-counting-timed-en.png)

<a id="ignore-noise-verification"></a>
## AUD-002 and AUD-005 follow-up · ATT09 Ignore the Noise

- **Evidence and reproduction** Open `?game=ATT09` in the Attention preview and choose Advanced. Follow the framed center arrow on each row. Deliberately choose the surrounding direction on the first opposing row, reload that review, and finish all 16 rows. In timed Starter, pause after part of the 4.4-second window, reload and verify automatic expiry. Check the Android release catalog entry. [Runtime harness](../tools/qa/ignore_noise_smoke.py)
- **Affected files** [Balanced schedule and exact deadline](../lib/games/attention/ignore_noise_rules.dart), [bilingual arrows, keyboard input and results](../lib/games/attention/ignore_noise_screen.dart), and [checkpoint replay and timing](../lib/games/attention/ignore_noise_session.dart).
- **Expected** The frame and localized label identify the center in every cue. All directions and interference conditions appear equally often. The cutoff excludes inputs at the deadline. Distinct counts show same-direction and opposite-direction performance.
- **Actual and retest** Tests independently balanced 3,000 schedules and verified the exact cutoff. Chrome graded all 16 rows from rendered cues and matched 8/8 same direction and 7/8 opposite direction at 94/100. The recovered timed cue expired after 3.34 seconds. Vietnamese practice, 200% text, v18 transfer and the Android release lock passed. [Conflicting arrows](audit-evidence/preview-ignore-noise-conflicting-en.png) · [Recovered review](audit-evidence/preview-ignore-noise-recovered-en.png) · [Timeout](audit-evidence/preview-ignore-noise-timeout-en.png) · [Vietnamese practice](audit-evidence/preview-ignore-noise-practice-vi-dark.png) · [Android lock](audit-evidence/android-ignore-noise-locked.png)
- **Remaining remediation** Calibrate distractor salience and pace with players on physical devices and verify assistive technology, required modes and signed access. Both P0 findings remain open.

<a id="aud-055"></a>
### AUD-055 · P2 · Ignore the Noise transposed result counts during formatting

- **Evidence and reproduction** Finish Advanced with all eight same-direction answers correct and seven of eight opposite-direction answers correct. The first Chrome run displayed 8/7 in both rows at 94/100. The generated localization interface orders its arguments by first placeholder occurrence.
- **Affected files** [Result formatter caller](../lib/games/attention/ignore_noise_screen.dart), [English result template](../lib/l10n/app_en.arb) and [Vietnamese result template](../lib/l10n/app_vi.arb).
- **Expected** The two rows report 8/8 and 7/8.
- **Actual before fix** The view supplied the opposite-direction numerator where the localized formatter expected the shared denominator. The in-app score kept the correct value.
- **Remediation and verification** Pass the shared denominator in the generated method's second argument. The real Chrome regression asserts both full fractions after independently grading the rendered rows. [Correct result](audit-evidence/preview-ignore-noise-result-en.png)

<a id="selective-attention-verification"></a>
## AUD-002 and AUD-005 follow-up · ATT10 Selective Attention

- **Evidence and reproduction** Open `?game=ATT10` in the Attention preview and select Advanced. Compare both attributes in each cue to the persistent target card. Skip the first exact match and respond to the first distractor. Reload the false-alarm review and complete the twenty cues. In timed Starter, pause during a cue, reload, resume and allow one target and one distractor to expire. Check the Android release catalog entry. [Runtime harness](../tools/qa/selective_attention_smoke.py)
- **Affected files** [Schedule and scoring](../lib/games/attention/selective_attention_rules.dart), [cue rendering and bilingual controls](../lib/games/attention/selective_attention_screen.dart) and [checkpoint and exact deadline](../lib/games/attention/selective_attention_session.dart).
- **Expected** Target quotas are exact and the schedule has at most three consecutive cues of either class. Distractors may share one or neither attribute. Timed play requires withholding until expiry. The balanced score averages the target hit rate and the distractor rejection rate to account for unequal quotas.
- **Actual and retest** In 3,000 schedules, tests verified exact quotas, jitter bounds and deterministic replay. Chrome compared all twenty rendered cues and verified 90/100, seven of eight targets found and eleven of twelve distractors correctly skipped. Keyboard, same-review reload, timed withholding, Vietnamese at 200% and v18 storage passed. The recovered cue closed after 3.84 seconds. Android verified the release lock. [Visible cue](audit-evidence/preview-selective-attention-cue-en.png) · [Recovered response](audit-evidence/preview-selective-attention-recovered-en.png) · [Result](audit-evidence/preview-selective-attention-result-en.png) · [Vietnamese practice](audit-evidence/preview-selective-attention-practice-vi-dark.png) · [Android lock](audit-evidence/android-selective-attention-locked.png)
- **Remaining remediation** Calibrate timed withholding, compare it with stepped practice on physical devices and complete accessibility validation, required modes and signed access. Both P0 findings remain open.

<a id="aud-056"></a>
### AUD-056 · P2 · Shared exposure timer could lose the expiry callback while saving

- **Evidence and reproduction** Render a timed cue while its caller has temporarily disabled callbacks to save a checkpoint. Advance the clock to expiry, then restore the callback. The original timer concealed the cue and called the optional callback once, while it was still null.
- **Affected files** [Shared timed exposure](../lib/games/framework/timed_exposure.dart) and [busy-checkpoint regression](../test/timed_exposure_test.dart).
- **Expected** The cue disappears at expiry. When the storage lock clears, the pending transition finishes exactly once.
- **Actual before fix** Without a callable transition at expiry, the cue stayed concealed and the game waited on an action the player could no longer perform.
- **Remediation and verification** Keep the pending transition and dispatch it once when callbacks return. A Flutter widget regression checks both the concealed state and single dispatch across successive rebuilds. [Regression test](../test/timed_exposure_test.dart)

<a id="signal-watch-verification"></a>
## AUD-002 and AUD-005 follow-up · ATT11 Signal Watch

- **Evidence and reproduction** Open `?game=ATT11` in the Attention preview and start the two-stream stepped session. Mark the first distractor, reload and verify the exact mark. Find four rare signals, deliberately miss one and complete the result. In Continuous stream, pause during the opening cue, reload and resume. Follow all fourteen cues in the first stream with one detected target and one miss. Check the Android release entry. [Runtime harness](../tools/qa/signal_watch_smoke.py)
- **Affected files** [Generator and F1 scoring](../lib/games/attention/signal_watch_rules.dart), [continuous and stepped rendering](../lib/games/attention/signal_watch_screen.dart), [stamped cue checkpoints](../lib/games/attention/signal_watch_session.dart) and [shared expiry](../lib/games/framework/timed_exposure.dart).
- **Expected** The seeded schedule reserves stream endpoints and spaces two or three rare signals by at least three cue positions. Different durations and visually similar decoys appear locally. Timed cues advance without input. Each cue accepts one mark, and late marks expire before affecting the score.
- **Actual and retest** Independent tests verified 3,000 decks, exact boundaries and v18 transfer. Chrome graded 28 stepped cues at 75/100 with three detections, one miss and one false alarm. It followed all fourteen autonomous timed cues, captured a detection and a miss and observed the resumed cue advance after 1.86 seconds. Narrow Vietnamese review and Android release lock passed. [Live signal](audit-evidence/preview-signal-watch-live-en.png) · [Recovered mark](audit-evidence/preview-signal-watch-recovered-en.png) · [Continuous review](audit-evidence/preview-signal-watch-continuous-review-en.png) · [Vietnamese practice](audit-evidence/preview-signal-watch-practice-vi-dark.png) · [Android lock](audit-evidence/android-signal-watch-locked.png)
- **Remaining remediation** Verify pace and dot visibility on physical touch devices and with assistive technology. Complete required modes and signed access. Both P0 findings remain open.

<a id="trail-connect-verification"></a>
## AUD-002 and AUD-005 follow-up · ATT12 Trail Connect

- **Evidence and reproduction** Open `?game=ATT12` in the Attention preview. Choose Advanced and derive the route from the displayed alternating order. Use Tab and Enter for the first node. Link two nodes, choose a decoy, reload and confirm the trail and rejected node. Finish all five trails and check the Android release catalog entry. [Runtime harness](../tools/qa/trail_connect_smoke.py)
- **Affected files** [Trail generation and score](../lib/games/attention/trail_connect_rules.dart), [visible links and semantic controls](../lib/games/attention/trail_connect_screen.dart) and [ordered checkpoint replay](../lib/games/attention/trail_connect_session.dart).
- **Expected** Each board has exactly one route through the instructed nodes and stated endpoint. A valid node extends the line. An out-of-order node reports the mistake without advancing, and repeats of that same choice are inert until progress changes.
- **Actual and retest** Tests independently recovered the unique route and spacing for 3,000 decks. Chrome solved five Advanced trails with 50 links and one deliberate error at 98/100. Keyboard, exact reload, v18 transfer and Vietnamese at 200% passed. Android verified the release lock. [Completed trail](audit-evidence/preview-trail-connect-path-en.png) · [Recovered trail](audit-evidence/preview-trail-connect-recovered-en.png) · [Vietnamese review](audit-evidence/preview-trail-connect-practice-vi-dark.png) · [Android lock](audit-evidence/android-trail-connect-locked.png)
- **Remaining remediation** Verify node spacing, line crossings and keyboard and assistive-technology interaction on physical devices. Complete required modes and signed access. Both P0 findings remain open.

<a id="aud-057"></a>
### AUD-057 · P2 · Trail Connect exposed unnamed buttons within named groups

- **Evidence and reproduction** Open a Trail Connect board in Chrome with the accessibility tree enabled. The first run showed named groups such as `Node 1` whose child controls had empty button names.
- **Affected files** [Semantic label placement](../lib/games/attention/trail_connect_screen.dart) and [browser regression](../tools/qa/trail_connect_smoke.py).
- **Expected** Each actionable button exposes one accessible name containing its node and, when applicable, link or error status.
- **Actual before fix** The outer Semantics widget owned the accessible name. The interactive child exposed its button role as a separate unnamed element.
- **Remediation and verification** Attach the accessible label inside the actual button subtree. Chrome independently resolved fifteen named buttons, activated a node with Tab and Enter and successfully recovered both linked and rejected states by accessible button name. [Recovered board](audit-evidence/preview-trail-connect-recovered-en.png)

<a id="peripheral-focus-verification"></a>
## AUD-002 and AUD-005 follow-up · ATT13 Peripheral Focus

- **Evidence and reproduction** Open `?game=ATT13` in the Attention preview, choose Advanced and compare each visible outer zone with the center reference. Hide the panel, mark a decoy with the keyboard and reload that draft. Include one exact zone on the first panel, then submit all remaining correct sets. In timed Starter, pause a visible panel, reload, resume and verify concealment before grading. Check the Android release entry. [Runtime harness](../tools/qa/peripheral_focus_smoke.py)
- **Affected files** [Zone balance and exact-set grading](../lib/games/attention/peripheral_focus_rules.dart), [accessible display and hidden response](../lib/games/attention/peripheral_focus_screen.dart) and [checkpoint and time](../lib/games/attention/peripheral_focus_session.dart).
- **Expected** Each tier has exactly one or two true matches in four, six or eight outer zones. The location schedule distributes targets evenly. After concealment, only actionable position labels and the center reference remain. Review identifies each right, missed and extra mark. The framing avoids clinical interpretation.
- **Actual and retest** Independent checks verified 3,000 seeded decks. Chrome solved ten displayed panels with 19 hits, one miss and one extra mark at 90/100. The chosen zone recovered after reload. The resumed timed panel hid after 4.16 seconds, and its hidden labels were absent during input. Vietnamese at 200%, v18 transfer and the Android release lock passed. [Study view](audit-evidence/preview-peripheral-focus-study-en.png) · [Recovered location](audit-evidence/preview-peripheral-focus-recovered-en.png) · [Review](audit-evidence/preview-peripheral-focus-review-en.png) · [Vietnamese review](audit-evidence/preview-peripheral-focus-practice-vi-dark.png) · [Android lock](audit-evidence/android-peripheral-focus-locked.png)
- **Remaining remediation** Calibrate viewing time and visual spacing on physical devices and verify screen-reader behavior, required modes and signed access. Both P0 findings remain open.

<a id="visual-filter-verification"></a>
## AUD-002 and AUD-005 follow-up · ATT14 Visual Filter

- **Evidence and reproduction** Open `?game=ATT14` in the Attention preview. In Advanced, independently apply the displayed exact-one or at-least-one rule and quantity exclusion to all 15 cards. Mark one excluded card using the keyboard, reload the draft and miss one otherwise valid card. Complete six Advanced boards and one Starter conjunction board. Check the Android release entry. [Runtime harness](../tools/qa/visual_filter_smoke.py)
- **Affected files** [Predicate and seeded board construction](../lib/games/attention/visual_filter_rules.dart), [labelled card controls and review](../lib/games/attention/visual_filter_screen.dart) and [checkpoint replay](../lib/games/attention/visual_filter_session.dart).
- **Expected** The displayed predicate and actual scoring agree for each unique card. All valid truth patterns and relevant near matches appear. The quantity exclusion takes precedence. Saved marks survive reload, and both missed matches and extra marks reduce F1.
- **Actual and retest** Independent enumeration checked 3,000 decks and confirmed the match quotas. Chrome independently evaluated seven rendered boards. It matched 35 finds, one miss and one extra at 97/100 across the Advanced session. Keyboard, exact draft restoration, Vietnamese at 200%, v18 transfer and the Android release lock passed. [Rendered predicate](audit-evidence/preview-visual-filter-conjunction-en.png) · [Reviewed misses](audit-evidence/preview-visual-filter-review-en.png) · [Vietnamese practice](audit-evidence/preview-visual-filter-practice-vi-dark.png) · [Android lock](audit-evidence/android-visual-filter-locked.png)
- **Remaining remediation** Compare trait symbols and rule comprehension on physical devices and with assistive technology. Complete required modes and signed access. Both P0 findings remain open.

<a id="attention-switch-verification"></a>
## AUD-002 and AUD-005 follow-up · ATT15 Attention Switch

- **Evidence and reproduction** Open `?game=ATT15` in the Attention preview and choose Advanced. Read the rule before revealing each card. Compare the arrow direction with the larger dot cluster and follow the announced rule. On the first conflicting dot round, choose the arrow's side, reload that review and finish all 16 trials. In timed Starter, pause, reload, and let the remaining time expire. Check the Android release entry. [Runtime harness](../tools/qa/attention_switch_smoke.py)
- **Affected files** [Balanced alternating schedule and grading](../lib/games/attention/attention_switch_rules.dart), [bilingual rule, arrow and dot rendering](../lib/games/attention/attention_switch_screen.dart), [timed checkpoint](../lib/games/attention/attention_switch_session.dart) and [dot art provenance](../assets/manifest.json).
- **Expected** The rule alternates every round and appears before the stimuli. Response sides and cue conflicts are balanced. The selected mode keeps separate history, and the exact timed cutoff excludes late actions. Results show rule and conflict outcomes separately.
- **Actual and retest** Tests independently checked 3,000 schedules and the exact cutoff. Chrome graded all 16 cues at 94/100 with 8/8 arrow, 7/8 dots and 7/8 conflicts. The original competing cue and response recovered. The resumed timed cue expired after 3.86 seconds. Vietnamese at 200%, v18 transfer and the Android release lock passed. [Conflicting cue](audit-evidence/preview-attention-switch-conflict-en.png) · [Recovered review](audit-evidence/preview-attention-switch-recovered-en.png) · [Result](audit-evidence/preview-attention-switch-result-en.png) · [Vietnamese practice](audit-evidence/preview-attention-switch-practice-vi-dark.png) · [Android lock](audit-evidence/android-attention-switch-locked.png)
- **Remaining remediation** Calibrate cue pace, dot spacing and accuracy with players on physical devices. Verify assistive technology, required modes and signed access. Both P0 findings remain open.

<a id="division-master-verification"></a>
## AUD-002 and AUD-005 follow-up · MAT04 Division Master

- **Evidence and reproduction** Open `?game=MAT04` in the Math preview. Choose Advanced, calculate both results from the displayed operands and enter them in their separate fields. Enter a wrong remainder while retaining the right quotient, reload both drafts, then complete all twelve problems. Verify the zero-quotient case and a Starter question with no remainder field. Check the Android release catalog entry. [Runtime harness](../tools/qa/division_master_smoke.py)
- **Affected files** [Arithmetic and scoring](../lib/games/math/division_master_rules.dart), [numeric entry and review](../lib/games/math/division_master_screen.dart) and [durable drafts](../lib/games/math/division_master_session.dart).
- **Expected** Every divisor is positive. Starter divides exactly. Other tiers require a separate remainder in the interval from zero to one less than the divisor. The review reconstructs the dividend. Both entered values and the active field survive reload.
- **Actual and retest** An independent arithmetic check verified all problems in 3,000 decks. Chrome solved twelve Advanced pairs and checked the zero quotient, eight nonzero remainders, correct reconstruction and a wrong remainder at 92/100. Independent quotient and remainder scores, exact draft recovery, bilingual input, v18 transfer and Android release locking passed. [Both drafts](audit-evidence/preview-division-master-draft-en.png) · [Zero quotient](audit-evidence/preview-division-master-zero-en.png) · [Vietnamese feedback](audit-evidence/preview-division-master-practice-vi-dark.png) · [Android lock](audit-evidence/android-division-master-locked.png)
- **Remaining remediation** Calibrate arithmetic ranges and touch input with players, verify physical accessibility and complete required modes and signed access. Both P0 findings remain open.

<a id="aud-058"></a>
### AUD-058 · P2 · Rapid keyboard digits could be dropped during checkpoint I/O

- **Evidence and reproduction** In the first Advanced Chrome problem, the displayed operands were 228 and 12. Press 1 and 9 in immediate succession in the quotient field. The initial build retained only 1 while the first checkpoint held the storage lock.
- **Affected files** [Keyboard dispatch and ordered input](../lib/games/math/division_master_screen.dart) and [browser regression](../tools/qa/division_master_smoke.py).
- **Expected** Both digits reach the same active field, in order, and the saved quotient draft reads 19.
- **Actual before fix** The second key reached a locked action callback and was discarded.
- **Remediation and verification** Buffer numeric input in order and apply each action once the preceding checkpoint finishes. The Chrome test sent the same consecutive key events without an artificial delay and reopened the full quotient and remainder draft. [Recovered drafts](audit-evidence/preview-division-master-draft-en.png)

<a id="aud-059"></a>
### AUD-059 · P2 · Vietnamese division input labels overflowed at 200% text

- **Evidence and reproduction** Open Division Master practice at 320 display pixels and 200% text in Vietnamese. The first widget run reported a label row overflowing by up to 266 pixels.
- **Affected files** [Field layout](../lib/games/math/division_master_screen.dart) and [narrow Vietnamese widget regression](../test/division_master_screen_test.dart).
- **Expected** Both input names and draft values wrap within their controls while the edit indicator stays visible.
- **Actual before fix** Unconstrained label text and its edit icon shared one horizontal row. The large label extended beyond the button.
- **Remediation and verification** Give the label the remaining width and allow it to wrap. The 320-pixel widget regression completed all three Vietnamese practice cases at 200% without a layout exception. [Rendered Vietnamese phone layout](audit-evidence/preview-division-master-practice-vi-dark.png)

<a id="number-balance-verification"></a>
## AUD-002 and AUD-005 follow-up · MAT05 Number Balance

- **Evidence and reproduction** Open `?game=MAT05` in the Math preview. Choose Advanced. For each rendered pair of pan expressions, compute the result of every ordered pair of distinct tiles. Place the first correct tile using the keyboard and reload before filling the right pan. Place a wrong right tile on the first puzzle and balance the other five. Check the Android release entry. [Runtime harness](../tools/qa/number_balance_smoke.py)
- **Affected files** [Generator and exact scoring](../lib/games/math/number_balance_rules.dart), [pan controls and beam](../lib/games/math/number_balance_screen.dart), [checkpoint replay](../lib/games/math/number_balance_session.dart) and [beam provenance](../assets/manifest.json).
- **Expected** Each board has one ordered solution using two different tiles. Up to three times the tile value is added or subtracted by tier. The draft preserves the current pan and tile. Review displays both attempted totals and explains the equalizing pair after a mistake.
- **Actual and retest** Independent enumeration of each ordered pair verified 3,000 decks. Chrome independently solved all six Advanced scales and exercised both signs, earning 83/100 with one deliberate mismatch. It recovered the first tile and active right pan and showed the exact totals. Vietnamese at 200%, v18 transfer and Android release locking passed. [Recovered pan](audit-evidence/preview-number-balance-recovered-en.png) · [Mismatch review](audit-evidence/preview-number-balance-mismatch-en.png) · [Vietnamese practice](audit-evidence/preview-number-balance-practice-vi-dark.png) · [Android lock](audit-evidence/android-number-balance-locked.png)
- **Remaining remediation** Verify beam legibility, controls and difficulty on physical devices and with assistive technology. Complete required modes and signed access. Both P0 findings remain open.

<a id="equation-builder-verification"></a>
## AUD-002 and AUD-005 follow-up · MAT06 Equation Builder

- **Evidence and reproduction** Open `?game=MAT06` in the Math preview and choose Advanced. Enumerate number and operator orders in the displayed token pool. Place each token instance once across both sides. Use the keyboard to start an intentionally unequal equation and reload before its second slot. Grade the mismatch and independently solve the remaining five boards. Check the Android release entry. [Runtime harness](../tools/qa/equation_builder_smoke.py)
- **Affected files** [Construction, slot constraints and scoring](../lib/games/math/equation_builder_rules.dart), [exact rational arithmetic](../lib/games/math/exact_fraction.dart), [input and tutoring](../lib/games/math/equation_builder_screen.dart) and [checkpoint replay](../lib/games/math/equation_builder_session.dart).
- **Expected** Each token instance appears once, the slot type constrains placement, and any equal arrangement counts. Multiplication and division precede addition and subtraction. Fractional results are compared exactly. An incorrect submission shows evaluated values and an example equation.
- **Actual and retest** An independent staged evaluator checked a valid arrangement for each puzzle in 3,000 decks. Chrome enumerated all six rendered token pools and verified exact fraction outcomes, 83/100 after one deliberate mismatch, keyboard, a recovered slot and a valid alternate Vietnamese solution. v18 and the Android release lock passed. [Restored slot](audit-evidence/preview-equation-builder-recovered-en.png) · [Independent comparison](audit-evidence/preview-equation-builder-review-en.png) · [Vietnamese practice](audit-evidence/preview-equation-builder-practice-vi-dark.png) · [Android lock](audit-evidence/android-equation-builder-locked.png)
- **Remaining remediation** Verify operator symbols and slot comprehension with players and physical assistive technology. Complete required modes and signed access. Both P0 findings remain open.

<a id="missing-number-verification"></a>
## AUD-002 and AUD-005 follow-up · MAT07 Missing Number

- **Evidence and reproduction** Open `?game=MAT07` in the Math preview and choose Advanced. Parse each displayed expression and solve for the unknown over −90 through 90 using exact arithmetic. Enter the sign and two digits of a wrong first answer quickly, reload the draft and grade it. Enter the eleven exact remaining operands, then complete the Vietnamese practice and check the Android release entry. [Runtime harness](../tools/qa/missing_number_smoke.py)
- **Affected files** [Inverse forms and exact scoring](../lib/games/math/missing_number_rules.dart), [signed input and substitution](../lib/games/math/missing_number_screen.dart), [shared input ordering](../lib/games/framework/buffered_round_input.dart) and [checkpoint replay](../lib/games/math/missing_number_session.dart).
- **Expected** Each equation has one valid integral operand. Later tiers add multiplication, exact division, parentheses and signed numbers. The submitted sign is significant, and replay preserves it before grading. Review restores the original expression and substitutes the exact value.
- **Actual and retest** Exhaustive range checks verified 3,000 decks across ten equation forms. Chrome independently solved twelve rendered equations, six with negative missing values, and verified 92/100 after one deliberate error. The rapid signed draft survived reload. Vietnamese at 200%, v18 transfer and the Android release lock passed. [Recovered negative draft](audit-evidence/preview-missing-number-recovered-en.png) · [Substitution](audit-evidence/preview-missing-number-review-en.png) · [Vietnamese review](audit-evidence/preview-missing-number-practice-vi-dark.png) · [Android lock](audit-evidence/android-missing-number-locked.png)
- **Remaining remediation** Calibrate signed and grouped forms with players and verify symbol pronunciation on physical screen readers. Complete required modes and signed access. Both P0 findings remain open.

<a id="math-sprint-verification"></a>
## AUD-002 and AUD-005 follow-up · MAT08 Math Sprint

- **Evidence and reproduction** Open `?game=MAT08` in the Math preview. Run Standard self-paced and calculate the exact answer for every displayed problem. Enter one wrong answer and complete all three sprints. In timed Starter, type a partial answer into the first problem, pause, reload and resume. Observe its automatic expiry and finish the remaining five problems in the sprint. Check the Android release entry. [Runtime harness](../tools/qa/math_sprint_smoke.py)
- **Affected files** [Balanced schedules and exact cutoff](../lib/games/math/math_sprint_rules.dart), [continuous input and bilingual review](../lib/games/math/math_sprint_screen.dart), [stamped session](../lib/games/math/math_sprint_session.dart) and [ordered numeric input](../lib/games/framework/buffered_round_input.dart).
- **Expected** Each sprint mixes its declared operations without repeating a problem. A submitted answer immediately advances. In timed mode the exact deadline rejects late submissions and advances automatically. The session keeps the draft and remaining window on resume. Review separates wrong answers from timeouts.
- **Actual and retest** Independent checks covered 3,000 decks. Chrome graded twenty-four Standard problems at 96/100 after one stated error and observed all four operations. In timed Starter, the recovered draft remained in the first problem until its window ended after 4.91 seconds. The sprint counted five correct and one timeout. Vietnamese at 200%, v18 transfer and Android release locking passed. [Live problem](audit-evidence/preview-math-sprint-cue-en.png) · [Recovered draft](audit-evidence/preview-math-sprint-recovered-en.png) · [Timeout review](audit-evidence/preview-math-sprint-timeout-en.png) · [Vietnamese review](audit-evidence/preview-math-sprint-practice-vi-dark.png) · [Android lock](audit-evidence/android-math-sprint-locked.png)
- **Remaining remediation** Calibrate natural entry pace and timing on physical devices. Verify assistive technology, required modes and signed access. Both P0 findings remain open.

<a id="fraction-match-verification"></a>
## AUD-002 and AUD-005 follow-up · MAT09 Fraction Match

- **Evidence and reproduction** Open `?game=MAT09` in the Math preview and choose Advanced. Convert the visible fractions, mixed numbers and decimals to exact rational values. Choose the nearby decimal on the first board by keyboard and reload. Submit the remaining matches and complete all eight boards. Open Vietnamese practice, verify the decimal comma, and check Android release access. [Runtime harness](../tools/qa/fraction_match_smoke.py)
- **Affected files** [Generator and scoring](../lib/games/math/fraction_match_rules.dart), [fraction diagrams and accessible cards](../lib/games/math/fraction_match_screen.dart), [checkpoint replay](../lib/games/math/fraction_match_session.dart) and [exact rational arithmetic](../lib/games/math/exact_fraction.dart).
- **Expected** Each board has the declared number of distinct equivalent cards. Adjacent decimals require exact equality. Diagrams partition equal-size wholes. Localization changes decimal punctuation. Draft and score survive backup and restore.
- **Actual and retest** Independent parsing and cross multiplication checked 3,000 decks. Chrome 158.0.8127.89 graded eight rendered boards and verified 88/100, 23 equivalents, one miss and one extra selection. Keyboard placement, exact reload, v18 transfer and Vietnamese at 200% passed. Android verified the release lock. [Recovered decimal](audit-evidence/preview-fraction-match-recovered-en.png) · [Graded board](audit-evidence/preview-fraction-match-review-en.png) · [Vietnamese practice](audit-evidence/preview-fraction-match-practice-vi-dark.png) · [Android lock](audit-evidence/android-fraction-match-locked.png)
- **Remaining remediation** Validate the readability of dense subdivisions and spoken mixed-number cues on physical devices. Complete compatible modes and signed access. Both P0 findings remain open.

<a id="percentage-challenge-verification"></a>
## AUD-002 and AUD-005 follow-up · MAT10 Percentage Challenge

- **Evidence and reproduction** Open `?game=MAT10` in the Math preview and choose Advanced. Solve all twelve displayed problems, including both reverse calculations, using exact fractions or decimals. Enter a deliberately wrong two-digit decimal on the first exercise and reload before grading. Check the exact midpoint and complete the Vietnamese practice. Open the Android release catalog entry. [Runtime harness](../tools/qa/percentage_challenge_smoke.py)
- **Affected files** [Generators and rounding policy](../lib/games/math/percentage_challenge_rules.dart), [localized decimal controls and explanation](../lib/games/math/percentage_challenge_screen.dart), [portable checkpoints](../lib/games/math/percentage_challenge_session.dart) and [shared exact rational values](../lib/games/math/exact_fraction.dart).
- **Expected** Direct and inverse questions use exact arithmetic. Values round to the nearest hundredth and ties round up. The app displays period or comma as appropriate, keeps the entered draft on reload, and explains the calculation through the exact rational value.
- **Actual and retest** Independent arithmetic and rounding bounds passed for 3,000 decks. Chrome covered all six question forms, matched 92/100 after one intentional error, and recovered the decimal draft. Vietnamese practice rendered 3,13% from the exact value 25/8. The 200% text check, v18 transfer and Android release lock passed. [Midpoint](audit-evidence/preview-percentage-challenge-midpoint-en.png) · [Recovered draft](audit-evidence/preview-percentage-challenge-recovered-en.png) · [Vietnamese review](audit-evidence/preview-percentage-challenge-practice-vi-dark.png) · [Android lock](audit-evidence/android-percentage-challenge-locked.png)
- **Remaining remediation** Validate explanations and decimal entry on physical devices and with assistive technology. Complete compatible modes and signed access. Both P0 findings remain open.

<a id="estimation-verification"></a>
## AUD-002 and AUD-005 follow-up · MAT11 Estimation

- **Evidence and reproduction** Open `?game=MAT11` in the Math preview and choose Advanced. Evaluate each displayed expression as a rational number and compare its distance from each option. Use the keyboard to select the second-closest option on the first problem and reload the review. Complete all ten questions and verify the native release lock. [Runtime harness](../tools/qa/estimation_smoke.py)
- **Affected files** [Scale and nearest-choice generation](../lib/games/math/estimation_rules.dart), [review, number line and localized grouping](../lib/games/math/estimation_screen.dart) and [portable session](../lib/games/math/estimation_session.dart).
- **Expected** Each board has one closest estimate, including at a rounding midpoint. Division retains its rational value for comparison. Review preserves the selected option and distinguishes the exact value from the closest choice.
- **Actual and retest** Independently checked 3,000 decks and found one nearest option per board across all four operations. Chrome graded ten actual expressions at 90/100 after one intentional mistake. It recovered the selected option, verified exact and approximate decimal labels where appropriate, and confirmed both locales use their own grouping. The 200% text check, v18 transfer and Android release lock passed. [Recovered estimate](audit-evidence/preview-estimation-recovered-en.png) · [Division and number line](audit-evidence/preview-estimation-division-en.png) · [Vietnamese review](audit-evidence/preview-estimation-practice-vi-dark.png) · [Android lock](audit-evidence/android-estimation-locked.png)
- **Remaining remediation** Validate difficulty spacing and number-line comprehension with players and assistive technology. Complete compatible modes and signed access. Both P0 findings remain open.

<a id="number-tower-verification"></a>
## AUD-002 and AUD-005 follow-up · MAT12 Number Tower

- **Evidence and reproduction** Open `?game=MAT12` in the Math preview and choose Advanced. Construct the linear equations for the displayed clues using the sum of the two cells beneath each cell. Solve for the base, reconstruct the tower and place the matching numbered tiles. Choose a decoy for the first hole on the first board. Reload the draft, submit it, and verify the displayed correction. Finish all six towers and open the Android release entry. [Runtime harness](../tools/qa/number_tower_smoke.py)
- **Affected files** [Unique clue generation and scoring](../lib/games/math/number_tower_rules.dart), [tile placement and review](../lib/games/math/number_tower_screen.dart) and [checkpoint replay](../lib/games/math/number_tower_session.dart).
- **Expected** Each tower has a uniquely determined answer. Rules support negative values and distinguish tiles with the same number as separate inventory items. A full tower counts only when every hole is filled correctly. Reload and backup preserve each tile and its slot.
- **Actual and retest** Independent exact elimination checked 3,000 decks. Chrome solved six rendered Advanced towers from the clues, matched 47/48 cells and 83/100 after one deliberate error, and recovered the exact partial placement. Keyboard activation and the Vietnamese review passed. Widget checks verified Vietnamese at 200%. v18 transfer and Android release locking passed. [Recovered draft](audit-evidence/preview-number-tower-recovered-en.png) · [Signed correction](audit-evidence/preview-number-tower-correction-en.png) · [Vietnamese review](audit-evidence/preview-number-tower-practice-vi-dark.png) · [Android lock](audit-evidence/android-number-tower-locked.png)
- **Remaining remediation** Validate difficulty and number announcements on physical devices. Complete compatible modes and signed access. Both P0 findings remain open.

<a id="mental-arithmetic-verification"></a>
## AUD-002 and AUD-005 follow-up · MAT13 Mental Arithmetic

- **Evidence and reproduction** Open `?game=MAT13` in the Math preview and choose Advanced. Record the opening value and mentally apply each displayed operation in order. Reload during step two, resume and verify that the same step returns. Enter zero on the first chain, solve the remaining nine, and compare every worked total. Open the Android release catalog entry. [Runtime harness](../tools/qa/mental_arithmetic_smoke.py)
- **Affected files** [Seeded chains and exact scoring](../lib/games/math/mental_arithmetic_rules.dart), [cue visibility and input](../lib/games/math/mental_arithmetic_screen.dart) and [checkpoint replay](../lib/games/math/mental_arithmetic_session.dart).
- **Expected** Each cue replaces the previous cue. Division always has an integer quotient. Negative results retain their sign. Grading compares the final value exactly and review reveals the complete worked chain. The session recovers the current cue and any started answer.
- **Actual and retest** Independent arithmetic checked 3,000 decks. Chrome evaluated 50 visible operations across ten chains, including five negative final values, and matched 90/100 after one deliberate error. The exact cue and its concealed predecessors survived reload. Vietnamese at 200%, v18 transfer and Android release locking passed. [Recovered cue](audit-evidence/preview-mental-arithmetic-recovered-en.png) · [Exact review](audit-evidence/preview-mental-arithmetic-review-en.png) · [Vietnamese review](audit-evidence/preview-mental-arithmetic-practice-vi-dark.png) · [Android lock](audit-evidence/android-mental-arithmetic-locked.png)
- **Remaining remediation** Validate chain length and perceived cognitive load with players, and verify cue announcements with physical assistive technology. Complete compatible modes and signed access. Both P0 findings remain open.

<a id="number-sorting-verification"></a>
## AUD-002 and AUD-005 follow-up · MAT14 Number Sorting

- **Evidence and reproduction** Open `?game=MAT14` in the Math preview and choose Advanced. Compare the rendered values as rational numbers. Drag one card, move another using the keyboard, reload and verify their positions. Submit the deliberately disordered first list, compare its counted inversions, then solve the seven remaining lists using both tie orders. Open the narrow Vietnamese practice and the Android release catalog entry. [Runtime harness](../tools/qa/number_sorting_smoke.py)
- **Affected files** [Seeded rational lists and grading](../lib/games/math/number_sorting_rules.dart), [drag, keyboard and review](../lib/games/math/number_sorting_screen.dart) and [checkpoint replay](../lib/games/math/number_sorting_session.dart).
- **Expected** Decimals and fractions compare exactly, including close signed values and equivalent values in either order. Drag, keyboard and visible arrow controls move individual cards. The draft restores the same order. Review counts inversions and shows an example of an acceptable order.
- **Actual and retest** Independent rational parsing verified 3,000 decks. Chrome graded eight displayed nine-value lists at 88/100 with one intentional wrong order and recovered the exact draft. The decimal comma rendered in Vietnamese. An Android-themed 320 px widget test exercised touch hold-and-drag, keyboard movement and 200% Vietnamese text. v18 transfer and Android release locking passed. [Recovered order](audit-evidence/preview-number-sorting-recovered-en.png) · [Inversion review](audit-evidence/preview-number-sorting-review-en.png) · [Vietnamese review](audit-evidence/preview-number-sorting-practice-vi-dark.png) · [Android lock](audit-evidence/android-number-sorting-locked.png)
- **Remaining remediation** Validate drag behavior with long lists on physical touch devices and compare screen-reader focus behavior across platforms. Complete compatible modes and signed access. Both P0 findings remain open.

<a id="aud-060"></a>
### AUD-060 · P2 · Target Number exposed operand labels outside the focusable controls

- **Evidence and reproduction** On the initial MAT15 preview, start Advanced in Chrome, enable the accessibility tree and tab to the first operand. The keyboard traversal harness waited 30 seconds for the named button after tabbing and could not activate it. Pointer and widget checks alone had passed. [Keyboard regression](../tools/qa/target_number_smoke.py)
- **Affected files** [Operand and operation controls](../lib/games/math/target_number_screen.dart).
- **Expected** The named operand and operation controls receive keyboard focus and can be activated with Enter. Focusable controls keep meaningful names across selection changes.
- **Actual and remediation** The outer semantics wrapper replaced descendant semantics and detached the named control from the focusable button. The buttons now own the interactive semantics and their content supplies the accessible name. Chrome tabbed to the first numbered tile, activated it with Enter, and recovered the selected operands after a completed checkpoint. Resolved. [Recovered selection](audit-evidence/preview-target-number-recovered-en.png)

<a id="target-number-verification"></a>
## AUD-002 and AUD-005 follow-up · MAT15 Target Number

- **Evidence and reproduction** Open `?game=MAT15` in the Math preview and choose Advanced. Build a rational expression from the six displayed numbers using each exactly once. Combine two numbers, select two operands and reload after the selection appears. Verify both selections and undo the earlier combination. Submit a deliberate wrong answer, then solve the remaining five. Check Vietnamese practice and the Android release entry. [Independent runtime solver](../tools/qa/target_number_smoke.py)
- **Affected files** [Constructed feasibility proof and exact evaluation](../lib/games/math/target_number_rules.dart), [operand selection and review](../lib/games/math/target_number_screen.dart) and [checkpoint replay](../lib/games/math/target_number_session.dart).
- **Expected** Every board has a valid full expression. Any valid expression reaches the target when every tile is used exactly once. Division by zero leaves both selections intact. Review recovers the exact rational answer and shows a feasible alternative after an error.
- **Actual and retest** Independent arithmetic checked feasibility proofs for 3,000 decks. A separate rational subset solver found solutions on all six rendered Advanced boards. Chrome matched 83/100 after one deliberate wrong result and confirmed keyboard selection, two recovered operands and durable undo. Vietnamese practice accepted an alternate expression. The 200% widget check, v18 transfer and Android release locking passed. [Recovered selection](audit-evidence/preview-target-number-recovered-en.png) · [Worked alternative](audit-evidence/preview-target-number-review-en.png) · [Vietnamese practice](audit-evidence/preview-target-number-practice-vi-dark.png) · [Android lock](audit-evidence/android-target-number-locked.png)
- **Remaining remediation** Validate difficulty and operation announcements on physical devices and assistive technology. Complete compatible modes and signed access. Both P0 findings remain open.

<a id="aud-061"></a>
### AUD-061 · P2 · Prime Hunter could drop a rapid mark and omit marked state from its accessible label

- **Evidence and reproduction** On the initial MAT16 preview, focus a number by keyboard, activate it with Enter and immediately click the following number before the first checkpoint completes. Set a factor and reload. Chrome recovered only one of the expected two marks in one run. Another run visually recovered both but the accessibility tree presented the marked and unmarked numbers with indistinguishable state. [Browser regression](../tools/qa/prime_hunter_smoke.py)
- **Affected files** [Number controls and ordered round input](../lib/games/math/prime_hunter_screen.dart), [existing command buffer](../lib/games/framework/buffered_round_input.dart) and [localized marked state](../lib/l10n/app_en.arb).
- **Expected** Both activations are accepted in order and survive reload. A keyboard or screen-reader user can tell which numbers were marked.
- **Actual and remediation** Rapid pointer input previously reached the action handler while the preceding write was locked. The Prime Hunter board now queues actions until each checkpoint returns and includes the marked state in the localized button name. Chrome verified both marks and the chosen factor after reload. Resolved. [Recovered marks](audit-evidence/preview-prime-hunter-recovered-en.png)

<a id="prime-hunter-verification"></a>
## AUD-002 and AUD-005 follow-up · MAT16 Prime Hunter

- **Evidence and reproduction** Open `?game=MAT16` in the Math preview and choose Advanced. Run an independent sieve across the displayed range. On the first board, mark one composite, omit one prime and select a wrong factor before reloading. Grade the exact error cases and solve the remaining boards. Open Vietnamese practice and the Android release entry. [Independent sieve and browser harness](../tools/qa/prime_hunter_smoke.py)
- **Affected files** [Primality, density and scoring](../lib/games/math/prime_hunter_rules.dart), [number controls and factor feedback](../lib/games/math/prime_hunter_screen.dart) and [checkpoint replay](../lib/games/math/prime_hunter_session.dart).
- **Expected** The board follows its declared size, range and prime density. Any listed proper divisor can prove the designated composite. The grade distinguishes misses, extra marks and an incorrect factor. The draft recovers both independent responses.
- **Actual and retest** A sieve verified 3,000 decks. Chrome graded 128 rendered numbers across eight Advanced boards and matched 39/40 primes, one extra mark, 7/8 correct factors and 94/100. It verified rapid keyboard and pointer recovery, accepted an alternate divisor and confirmed the Vietnamese explanation for 1. The 200% widget check, v18 transfer and Android release locking passed. [Recovered marks](audit-evidence/preview-prime-hunter-recovered-en.png) · [Factor remainder](audit-evidence/preview-prime-hunter-review-en.png) · [Vietnamese review](audit-evidence/preview-prime-hunter-practice-vi-dark.png) · [Android lock](audit-evidence/android-prime-hunter-locked.png)
- **Remaining remediation** Validate density calibration and factor review with players and physical assistive technology. Complete compatible modes and signed access. Both P0 findings remain open.

<a id="aud-062"></a>
### AUD-062 · P1 · Math Matrix requested remote glyph fonts during offline gameplay

- **Evidence and reproduction** On the initial MAT17 debug build, start Advanced in Chrome with all requests outside the local origin blocked. Enter answers using the on-screen keyboard or physical keys. The network observer recorded repeated Noto Sans Symbols and Noto Sans Symbols 2 requests to `fonts.gstatic.com` for the directional and erase characters. The offline assertion failed. [Network regression](../tools/qa/math_matrix_smoke.py)
- **Affected files** [Keypad erase control](../lib/games/math/math_matrix_screen.dart), [English diagonal labels](../lib/l10n/app_en.arb) and [Vietnamese diagonal labels](../lib/l10n/app_vi.arb).
- **Expected** Diagonal clues and keypad controls render with the packaged app. Both directions and the erase control are described in each supported language.
- **Actual and remediation** The initial labels contained symbols outside the packaged fonts. The keypad now uses a bundled Material icon with a localized name, and the diagonal labels state their directions in words. The full English and Vietnamese Chrome replay recorded zero external requests or errors. Resolved. [Offline-ready clues](audit-evidence/preview-math-matrix-recovered-en.png)

<a id="math-matrix-verification"></a>
## AUD-002 and AUD-005 follow-up · MAT17 Math Matrix

- **Evidence and reproduction** Open `?game=MAT17` in the Math preview and choose Advanced. Subtract the visible givens from each row, column and diagonal sum. Solve the remaining system and confirm that the row and column sums alone leave an undetermined cycle. Enter a deliberate signed error in the first blank, reload after the value appears, then complete all six matrices. Check the Android release entry. [Independent rendered solver](../tools/qa/math_matrix_smoke.py)
- **Affected files** [Full-rank generation and whole-matrix scoring](../lib/games/math/math_matrix_rules.dart), [localized grid and ordered numeric entry](../lib/games/math/math_matrix_screen.dart) and [checkpoint replay](../lib/games/math/math_matrix_session.dart).
- **Expected** Every grid has one exact solution. Advanced grids require diagonal information and permit signed entries. The app keeps independent drafts and the active coordinate. Review identifies every incorrect cell and scores a matrix only when all cells agree.
- **Actual and retest** Independent exact elimination checked 3,000 decks and six rendered Advanced matrices. Chrome confirmed 59/60 correct cells and 83/100 after a deliberate error, and recovered the signed draft and active coordinate. Vietnamese at 200%, v18 transfer and Android release locking passed. Chrome recorded no external requests on the retest. [Recovered cell](audit-evidence/preview-math-matrix-recovered-en.png) · [Corrected cell](audit-evidence/preview-math-matrix-review-en.png) · [Vietnamese review](audit-evidence/preview-math-matrix-practice-vi-dark.png) · [Android lock](audit-evidence/android-math-matrix-locked.png)
- **Remaining remediation** Validate clue comprehension and grid navigation with physical assistive technology. Complete compatible modes and signed access. Both P0 findings remain open.

<a id="ratio-puzzle-verification"></a>
## AUD-002 and AUD-005 follow-up · MAT18 Ratio Puzzle

- **Evidence and reproduction** Open `?game=MAT18` in the Math preview and choose Advanced. Solve the four displayed forms with exact fractions. Start a split-answer draft with `15/`, wait for it to appear, reload and verify that it is unchanged. Replace it with an intentionally incorrect first share, complete the second share and solve the remaining problems. Check Vietnamese practice with `30/4` and open the Android release entry. [Independent browser oracle](../tools/qa/ratio_puzzle_smoke.py)
- **Affected files** [Proportions, conversion and exact grading](../lib/games/math/ratio_puzzle_rules.dart), [proportion bar, input and review](../lib/games/math/ratio_puzzle_screen.dart) and [checkpoint replay](../lib/games/math/ratio_puzzle_session.dart).
- **Expected** Equivalent ratios cross-multiply exactly. Both shares add up to the given total. Map conversions respect the centimeter-to-meter scale in both directions. Fractions with different representations can count as equal, and an incomplete fraction or zero denominator cannot be submitted.
- **Actual and retest** Independent cross-multiplication checked 3,000 decks. Chrome solved eight rendered problems across all four forms at 88/100 after one deliberate wrong entry. It recovered the incomplete slash, distinguished the two split fields and accepted an unreduced Vietnamese practice answer. The 200% widget check, v18 transfer and Android release locking passed. [Recovered fraction](audit-evidence/preview-ratio-puzzle-recovered-en.png) · [Exact correction](audit-evidence/preview-ratio-puzzle-review-en.png) · [Vietnamese equivalents](audit-evidence/preview-ratio-puzzle-practice-vi-dark.png) · [Android lock](audit-evidence/android-ratio-puzzle-locked.png)
- **Remaining remediation** Validate map-scale comprehension and fraction pronunciation with players and physical assistive technology. Complete compatible modes and signed access. Both P0 findings remain open.

<a id="arithmetic-path-verification"></a>
## AUD-002 and AUD-005 follow-up · MAT19 Arithmetic Path

- **Evidence and reproduction** Open `?game=MAT19` in the Math preview and choose Advanced. Search the displayed five-by-five graph for an orthogonal path of ten moves that ends at the marked corner with the exact target. Activate the first move by keyboard, reload, verify its accumulator and undo it. Use an intentionally wrong route in the first round, then follow exact routes in rounds two through six. Open the Android release entry. [Independent path search](../tools/qa/arithmetic_path_smoke.py)
- **Affected files** [Path construction, legality and exact arithmetic](../lib/games/math/arithmetic_path_rules.dart), [grid, route markers and worked review](../lib/games/math/arithmetic_path_screen.dart) and [checkpoint replay](../lib/games/math/arithmetic_path_session.dart).
- **Expected** Every board has a feasible route of the declared length. Diagonal or repeated moves are rejected. Each operation updates the exact value. Undo restores the previous route and accumulator, including after reload. Review explains the player's route and shows one valid path after an error.
- **Actual and retest** Independent arithmetic verified 3,000 procedural decks. Chrome searched six rendered Advanced graphs, confirmed every recorded intermediate value and matched 83/100 after one deliberately wrong path. Keyboard selection, exact recovery, durable undo and Vietnamese at 200% passed. v18 transfer and Android release locking passed. [Recovered move](audit-evidence/preview-arithmetic-path-recovered-en.png) · [Alternate route review](audit-evidence/preview-arithmetic-path-review-en.png) · [Vietnamese practice](audit-evidence/preview-arithmetic-path-practice-vi-dark.png) · [Android lock](audit-evidence/android-arithmetic-path-locked.png)
- **Remaining remediation** Validate route difficulty and grid navigation on physical devices and assistive technology. Complete compatible modes and signed access. Both P0 findings remain open.

<a id="financial-math-verification"></a>
## AUD-002 and AUD-005 follow-up · MAT20 Financial Math

- **Evidence and reproduction** Open `?game=MAT20` in the Math preview and choose Advanced. Independently calculate the amounts in the four fictional USD scenarios. Enter a deliberately incorrect amount in the first round and reload before grading. Inspect the half-cent case and complete the Vietnamese practice with the decimal comma. Open the Android release entry. [Independent currency oracle](../tools/qa/financial_math_smoke.py)
- **Affected files** [Exact cents, fictional scenarios and scoring](../lib/games/math/financial_math_rules.dart), [localized figures, decimal entry and review](../lib/games/math/financial_math_screen.dart) and [checkpoint replay](../lib/games/math/financial_math_session.dart).
- **Expected** Discounts, budgets, simple interest and fixed checkout fees are calculated exactly. Rounding occurs once on the final amount and half cents round up. Decimal entry follows the locale and the entered draft survives reload. Review shows the exact calculation.
- **Actual and retest** Independent formulas checked 3,000 decks. Chrome solved ten rendered problems across all four forms at 90/100 with one deliberate wrong amount. It recovered the exact draft and verified half-cent rounding, including 19,99 USD at 50% to 10,00 USD in Vietnamese practice. The 200% text check, v18 transfer and Android release locking passed. [Half-cent review](audit-evidence/preview-financial-math-midpoint-en.png) · [Recovered decimal](audit-evidence/preview-financial-math-recovered-en.png) · [Vietnamese review](audit-evidence/preview-financial-math-practice-vi-dark.png) · [Android lock](audit-evidence/android-financial-math-locked.png)
- **Remaining remediation** Review money-language clarity with Vietnamese speakers and verify decimal entry on physical devices and assistive technology. Complete compatible modes and signed access. Both P0 findings remain open.

<a id="mirror-image-verification"></a>
## AUD-002 and AUD-005 follow-up · SPA03 Mirror Image

- **Evidence and reproduction** Open `?game=SPA03` in the Spatial preview and choose Advanced. Reflect the coordinates of each distinct symbol across the declared line on the six-by-six grid. Compare the correct layout against the closest decoy with two exchanged shapes. Choose that decoy with the keyboard in round one, reload the review, then solve the remaining nine boards and open the Android release entry. [Rendered reflection oracle](../tools/qa/mirror_image_smoke.py)
- **Affected files** [Fixed-grid reflection and distinct choices](../lib/games/spatial/mirror_image_rules.dart), [painted grids and bilingual coordinates](../lib/games/spatial/mirror_image_screen.dart) and [checkpoint replay](../lib/games/spatial/mirror_image_session.dart).
- **Expected** Reflections preserve symbol identity and use the specified axis, including both diagonals. Every board has one exact answer. The dashed line, geometric symbols and coordinate labels provide independent visual and accessible cues. The session preserves the exact selected decoy and review.
- **Actual and retest** Independent centered-coordinate arithmetic checked 3,000 decks. Chrome solved ten rendered patterns across four axes, sampled all 60 painted reference marks and matched 90/100 after one deliberate shape swap. Keyboard and exact reload, Vietnamese at 200%, v18 transfer and Android release locking passed. [Recovered diagonal review](audit-evidence/preview-mirror-image-recovered-en.png) · [Vietnamese vertical review](audit-evidence/preview-mirror-image-practice-vi-dark.png) · [Android lock](audit-evidence/android-mirror-image-locked.png)
- **Remaining remediation** Validate diagonal cue comprehension and coordinate navigation on physical assistive technology. Complete compatible modes and signed access. Both P0 findings remain open.

<a id="aud-063"></a>
### AUD-063 · P2 · The Windows transfer smoke test used outdated Home coordinates

- **Evidence and reproduction** Run the native history harness on release build `2008cd4` using the Chrome-generated v8 fixture and the former 780 px window. The coordinate intended for **Progress backup** opens Mental Rotation. The subsequent wait reports the Open dialog missing. An enlarged screenshot shows the progress action beneath the free-game shortcuts. [Updated native harness](../tools/qa/windows_history_smoke.py)
- **Affected files** [Windows transfer and export test](../tools/qa/windows_history_smoke.py).
- **Expected** The test follows the visible Home entry to Progress backup, restores the session, opens Insights and verifies native export and cancellation.
- **Actual and remediation** The previous coordinates selected an unrelated game because the Home catalog had grown. The harness now opens a taller 100% scaling window and uses the current positions of the backup and Insights controls. The rerun restored 500/500 and 2,704 ms and exported both formats through the native picker. Resolved. [Windows export result](audit-evidence/windows-live-history-export-complete.png)

<a id="aud-064"></a>
### AUD-064 · P2 · Chrome could pause Paper Folding during an internal focus change

- **Evidence and reproduction** Start Advanced in the initial SPA04 preview and reach the unfolded marking grid. Press Tab after the fold button disappears. Chrome's active element briefly becomes the page body, and the session shows **Session paused** before Tab can reach the grid. The reproduction printed focus targets followed by the paused accessibility tree. [Keyboard regression](../tools/qa/paper_folding_smoke.py)
- **Affected files** [Shared lifecycle and active clock](../lib/games/framework/choice_training_screen.dart) and [marking-grid focus](../lib/games/spatial/paper_folding_screen.dart).
- **Expected** Moving keyboard focus into the new grid keeps the session available. A hidden page pauses immediately. A browser view that remains unfocused pauses and stops counting play time from the focus-loss event.
- **Actual and remediation** Flutter Web treated the brief DOM focus handoff as app inactivity. The shared shell now stops its clock immediately and gives transient browser focus changes 180 ms to settle before showing the pause screen. Hiding the page still pauses immediately. Chrome tabbed into the grid, marked it by keyboard, then deliberately blurred the browser and verified pause and exact resume. Resolved. [Recovered marking grid](audit-evidence/preview-paper-folding-recovered-en.png)

<a id="paper-folding-verification"></a>
## AUD-002 and AUD-005 follow-up · SPA04 Paper Folding

- **Evidence and reproduction** Open `?game=SPA04` in the Spatial preview and choose Advanced. Track where every original cell lands over the three displayed folds. Map the two displayed punch locations back to all corresponding layers. Use Tab and Enter for the first mark, immediately mark one wrong cell, then reload and verify both marks. Omit one correct hole in round one and complete the remaining boards. Open Vietnamese practice and the Android release entry. [Independent layer simulation](../tools/qa/paper_folding_smoke.py)
- **Affected files** [Fold bounds, reverse geometry and scoring](../lib/games/spatial/paper_folding_rules.dart), [fold animation and marking grid](../lib/games/spatial/paper_folding_screen.dart), [shared input buffer](../lib/games/framework/buffered_round_input.dart) and [checkpoint replay](../lib/games/spatial/paper_folding_session.dart).
- **Expected** Each punch affects every layer at its location. Previous views retain the markings. The review distinguishes found holes, missed holes and extra marks. Reduced motion shows the next state immediately and assistive technology receives the current fold without outgoing-animation labels.
- **Actual and retest** An independent forward layer simulation checked 3,000 decks. Chrome independently unfolded eight actual Advanced sheets and matched 127/128 holes, one extra and 98/100. It recovered two rapid successive marks and verified keyboard, browser blur pause and resume, and Vietnamese review. Tests checked 200% Vietnamese with reduced motion and v18 transfer. Android verified the release lock. [Punched sheet](audit-evidence/preview-paper-folding-punched-en.png) · [Recovered marks](audit-evidence/preview-paper-folding-recovered-en.png) · [Vietnamese review](audit-evidence/preview-paper-folding-practice-vi-dark.png) · [Android lock](audit-evidence/android-paper-folding-locked.png)
- **Remaining remediation** Verify large-grid navigation and fold comprehension on physical touch devices and assistive technology. Complete compatible modes and signed access. Both P0 findings remain open.

<a id="tangram-verification"></a>
## AUD-002 and AUD-005 follow-up · SPA05 Tangram

- **Evidence and reproduction** Open `?game=SPA05` in the Spatial preview and choose Advanced. Derive the silhouette from the displayed quarter-square regions. Compute a polygon cover from the seven pieces, using each once. Preview an out-of-bounds placement, then select a valid anchor and reload before placing the first piece. Submit only that piece in the first round and solve the remaining four. Open Vietnamese practice and the Android release entry. [Independent exact-cover solver](../tools/qa/tangram_smoke.py)
- **Affected files** [Polygon occupancy, non-overlap and scoring](../lib/games/spatial/tangram_rules.dart), [piece controls and silhouette painting](../lib/games/spatial/tangram_screen.dart) and [checkpoint replay](../lib/games/spatial/tangram_session.dart).
- **Expected** Every seeded silhouette has an exact cover. Quarter turns and the parallelogram flip preserve area. Pieces can be placed only inside the target without overlap. Partial grading reports exact covered area. Reload restores the active piece, orientation and preview anchor.
- **Actual and retest** Independent point-in-polygon checks covered 3,000 decks and confirmed connected, non-overlapping witnesses. Chrome computed covers for five rendered Advanced silhouettes and matched 85/100 with one deliberate partial result. An invalid anchor was rejected, and the exact placement preview reopened. Vietnamese at 200%, v18 transfer and Android release locking passed. [Recovered preview](audit-evidence/preview-tangram-recovered-en.png) · [Example coverage](audit-evidence/preview-tangram-review-en.png) · [Vietnamese assembly](audit-evidence/preview-tangram-practice-vi-dark.png) · [Android lock](audit-evidence/android-tangram-locked.png)
- **Remaining remediation** Validate large-grid manipulation and quarter-region labels on physical touch devices and assistive technology. Complete compatible modes and signed access. Both P0 findings remain open.

<a id="shape-assembly-verification"></a>
## AUD-002 and AUD-005 follow-up · SPA06 Shape Assembly

- **Evidence and reproduction** Open `?game=SPA06` in the Spatial preview and choose Advanced. Decode the displayed target symbols and each piece's relative positions. Rotate pieces until glyphs, dot counts and triangle directions match. Try an invalid anchor, place one correctly, rotate the next piece and reload. Remove the placed piece and submit the deliberate empty first round, then assemble the following five. Open Vietnamese practice and the Android release entry. [Independent mosaic solver](../tools/qa/shape_assembly_smoke.py)
- **Affected files** [Connected-piece generation, rotations and fit validation](../lib/games/spatial/shape_assembly_rules.dart), [reference mosaic, piece selection and redundant dot encoding](../lib/games/spatial/shape_assembly_screen.dart) and [checkpoint replay](../lib/games/spatial/shape_assembly_session.dart).
- **Expected** Every mosaic has an exact assembly of connected pieces. Rotation transforms both coordinates and directional marks. Any valid fit is allowed without overlap. Color-coded classes also have distinct dot counts. Recovery preserves confirmed positions and the current orientation.
- **Actual and retest** Independent connectivity and coordinate rotation verified 3,000 decks. Chrome independently solved six rendered mosaics and matched 83/100 after the deliberately empty first round. It rejected an invalid anchor, confirmed keyboard selection and recovered the exact piece count and next rotation. Vietnamese at 200%, v18 transfer and Android release locking passed. [Correct assembly](audit-evidence/preview-shape-assembly-complete-en.png) · [Recovered orientation](audit-evidence/preview-shape-assembly-recovered-en.png) · [Vietnamese practice](audit-evidence/preview-shape-assembly-practice-vi-dark.png) · [Android lock](audit-evidence/android-shape-assembly-locked.png)
- **Remaining remediation** Validate dense symbol legibility and coordinate announcements with physical touch devices and assistive technology. Complete compatible modes and signed access. Both P0 findings remain open.

<a id="perspective-match-verification"></a>
## AUD-002 and AUD-005 follow-up · SPA07 Perspective Match

- **Evidence and reproduction** Open the Spatial preview with the query game set to SPA07 and choose Advanced. Activate Rotate model twice in succession. Open the height diagram, reload and resume, then reopen the 3D model. For each named viewpoint, cast orthographic rays through the displayed cube coordinates and identify the matching grid. Choose one wrong grid by keyboard and solve the other nine. Complete Vietnamese practice and open the Android release entry. [Rendered projection oracle](../tools/qa/perspective_match_smoke.py)
- **Affected files** [Projection and choice generation](../lib/games/spatial/perspective_match_rules.dart), [camera guides](../lib/games/spatial/cube_structure_painter.dart), [selection and inspection controls](../lib/games/spatial/perspective_match_screen.dart) and [checkpoint replay](../lib/games/spatial/perspective_match_session.dart).
- **Expected** Every view has one exact answer among geometrically plausible options. Rotating the camera maintains the original reference axes. Returning to a saved round preserves the inspection mode and the rotation. Consecutive control inputs preserve their order.
- **Actual and retest** An independent ray oracle checked 3,000 decks. Chrome derived ten rendered projections in all five directions and matched 90/100 after one wrong keyboard answer. It recovered the original-view height diagram and a 180° rotation on the same round. Vietnamese practice, Vietnamese at 200%, v18 transfer and the Android release lock passed. [Recovered model](audit-evidence/preview-perspective-match-recovered-en.png) · [Wrong-answer review](audit-evidence/preview-perspective-match-review-en.png) · [Vietnamese practice](audit-evidence/preview-perspective-match-practice-vi-dark.png) · [Android lock](audit-evidence/android-perspective-match-locked.png)
- **Remaining remediation** Verify camera comprehension and table traversal on physical touch devices and with screen readers. Complete compatible modes and signed access. Both P0 findings remain open.

<a id="aud-065"></a>
### AUD-065 · P2 · Perspective Match dropped a second camera input during a save

- **Evidence and reproduction** Start an Advanced preview round, then activate **Rotate model** twice in quick succession. The first Chrome retest intermittently remained at 90°.
- **Affected files** [Perspective Match controls](../lib/games/spatial/perspective_match_screen.dart), [shared input buffer](../lib/games/framework/buffered_round_input.dart) and [Chrome regression](../tools/qa/perspective_match_smoke.py).
- **Expected** Two deliberate quarter turns yield 180° and both actions survive reload.
- **Actual and remediation** The shell temporarily disabled the camera control while writing a checkpoint. Perspective Match now queues eligible interactions and saves each in order. Chrome double-clicked the rendered control, waited for 180°, entered the height diagram, reloaded and recovered both the view mode and the 180° orientation. Resolved. [Recovered model](audit-evidence/preview-perspective-match-recovered-en.png)

<a id="three-d-rotation-verification"></a>
## AUD-002 and AUD-005 follow-up · SPA08 3D Rotation

- **Evidence and reproduction** Open the Spatial preview with the query game set to SPA08 and choose Advanced. Compare the two rendered models and the positions announced for their cubes. Drag the player model in the first round and reload it. Align to a quarter turn, undo and verify the recovered drag. Reset and submit the deliberate mismatch. Solve the other nine by quarter turns, including one keyboard-controlled turn. Complete Vietnamese practice and open the Android release entry. [Rendered orientation oracle](../tools/qa/three_d_rotation_smoke.py)
- **Affected files** [Connected models, quaternion tolerance and symmetry](../lib/games/spatial/three_d_rotation_rules.dart), [3D face painter](../lib/games/spatial/rotation_model_painter.dart), [drag and turn controls](../lib/games/spatial/three_d_rotation_screen.dart) and [checkpoint replay](../lib/games/spatial/three_d_rotation_session.dart).
- **Expected** Each target is reachable with the tier's axes. Model symmetry and the sign of an equivalent quaternion preserve the grade. Advanced targets take at least three quarter turns. Reload restores the exact drag and undo state. Keyboard can accomplish the same orientation changes as button taps.
- **Actual and retest** A separate signed-coordinate search checked 3,000 decks. Chrome computed ten target solutions from the rendered models, used all three axes and matched 90/100 after the deliberate mismatch. It verified fractional rotation recovery, aligning, undo and keyboard turns. Vietnamese at 200%, SQLite v18 and Android release locking passed. [Recovered drag](audit-evidence/preview-three-d-rotation-recovered-en.png) · [Matched model](audit-evidence/preview-three-d-rotation-matched-en.png) · [Vietnamese practice](audit-evidence/preview-three-d-rotation-practice-vi-dark.png) · [Android lock](audit-evidence/android-three-d-rotation-locked.png)
- **Remaining remediation** Validate drag precision, comprehension and accessibility on physical devices. Complete compatible modes and signed access. Both P0 findings remain open.

<a id="shadow-match-verification"></a>
## AUD-002 and AUD-005 follow-up · SPA09 Shadow Match

- **Evidence and reproduction** Build the Spatial preview, open it with the query game set to SPA09 and choose Advanced. Read the light direction and the height diagram, then compute each shadow independently by intersecting rays with the displayed towers. Select one wrong shadow on purpose by keyboard and solve the other nine. Open the inspection list, reload and verify the recovered diagram. Complete Vietnamese practice at 200% in the dark theme, rerun the Perspective Match harness and open the Android release entry. [Rendered ray oracle](../tools/qa/shadow_match_smoke.py)
- **Affected files** [Light directions, half-tile projection and distractors](../lib/games/spatial/shadow_match_rules.dart), [shared height diagram](../lib/games/spatial/cube_height_diagram.dart), [choice screen](../lib/games/spatial/shadow_match_screen.dart), [checkpoint replay](../lib/games/spatial/shadow_match_session.dart) and the Perspective Match screen that now uses the shared diagram.
- **Expected** Exactly one choice matches the physical shadow. Every distractor is a different, physically possible shadow. Inspection does not change the grade. Reload restores the open puzzle, inspection state and grade. Keyboard selection works like a tap.
- **Actual and retest** A separate ray oracle checked 3,000 decks, and an exact half-tile raster test covered both light signs. Chrome computed ten answers from the rendered boards in seven directions and scored 90/100 after the deliberate miss. Recovery, Vietnamese practice, the Perspective Match regression, SQLite v18 and Android release locking passed. [Model](audit-evidence/preview-shadow-match-model-en.png) · [Recovered diagram](audit-evidence/preview-shadow-match-recovered-en.png) · [Result](audit-evidence/preview-shadow-match-result-en.png) · [Vietnamese practice](audit-evidence/preview-shadow-match-practice-vi-dark.png) · [Android lock](audit-evidence/android-shadow-match-locked.png)
- **Remaining remediation** Validate shadow legibility, comprehension and accessibility on physical devices. Complete compatible modes and signed access. Both P0 findings remain open.

<a id="block-construction-verification"></a>
## AUD-002 and AUD-005 follow-up · SPA10 Block Construction

- **Evidence and reproduction** Build the Spatial preview, open it with the query game set to SPA10 and choose Advanced. Read the stack heights announced for the target. Place two blocks, turn the target view and reload. Resume and verify the build and the turned view. Clear the base and rebuild the first model with one top block missing on purpose. Rebuild the other nine in four turns and two placements, placing one block by keyboard. Complete Vietnamese practice at 200% in the dark theme and open the Android release entry. [Layer grid harness](../tools/qa/block_construction_smoke.py)
- **Affected files** [Readable generator, congruence and difference](../lib/games/spatial/block_construction_rules.dart), [layer grid and model panels](../lib/games/spatial/block_construction_screen.dart), [checkpoint replay](../lib/games/spatial/block_construction_session.dart) and the [shared cube painter](../lib/games/spatial/cube_structure_painter.dart), which now draws any height map.
- **Expected** Every stack top and bare base cell is visible in at least one view. Placement needs support. Any quarter turn or placement of the model is accepted, and a mirror image is rejected unless the model is symmetric. Review counts the fewest missing and extra blocks. Reload restores the build, layer, view and undo history.
- **Actual and retest** 3,000 decks passed the independent voxel and ray oracles without fallback, and the integer visibility test agreed with a floating-point ray march on 4,000 models. Chrome rebuilt nine announced models and scored 90/100 after the deliberate miss, with exact recovery. Vietnamese practice, SQLite v18 and Android release locking passed. [Recovered build](audit-evidence/preview-block-construction-recovered-en.png) · [Exact match](audit-evidence/preview-block-construction-matched-en.png) · [Result](audit-evidence/preview-block-construction-result-en.png) · [Vietnamese practice](audit-evidence/preview-block-construction-practice-vi-dark.png) · [Android lock](audit-evidence/android-block-construction-locked.png)
- **Remaining remediation** Validate model legibility, grid ergonomics and screen reader use on physical devices. Complete compatible modes and signed access. Both P0 findings remain open.

<a id="maze-navigation-verification"></a>
## AUD-002 and AUD-005 follow-up · SPA11 Maze Navigation

- **Evidence and reproduction** Build the Spatial preview, open it with the query game set to SPA11 and choose Advanced. Explore the first maze using only the announced position and open ways, reload after five steps and resume. Make one keyboard move in the second maze, then give up. Explore the remaining mazes to the exit and compare each announced route with the explored graph. Recompute the score from the reviews. Complete Vietnamese practice at 200% in the dark theme and open the Android release entry. [Description-only explorer](../tools/qa/maze_navigation_smoke.py)
- **Affected files** [Carved mazes, loops, exit and route](../lib/games/spatial/maze_navigation_rules.dart), [maze painter, direction pad and arrow keys](../lib/games/spatial/maze_navigation_screen.dart) and [checkpoint replay](../lib/games/spatial/maze_navigation_session.dart).
- **Expected** Every wall is two-sided and every cell is reachable. The exit is the farthest cell from a corner start, at or beyond the tier minimum. The announced shortest route is exact. Each solved maze earns its shortest route as a share of the steps taken. Reload restores the position and trail.
- **Actual and retest** An independent graph oracle checked 3,000 decks without fallback. Chrome reached the exit in five mazes from the accessible description alone, verified that each announced shortest route fits the explored graph, and matched the displayed 27/100. Keyboard movement, mid-route recovery, Vietnamese practice, SQLite v18 and Android release locking passed. [Recovered route](audit-evidence/preview-maze-navigation-recovered-en.png) · [Review](audit-evidence/preview-maze-navigation-review-en.png) · [Result](audit-evidence/preview-maze-navigation-result-en.png) · [Vietnamese practice](audit-evidence/preview-maze-navigation-practice-vi-dark.png) · [Android lock](audit-evidence/android-maze-navigation-locked.png)
- **Remaining remediation** Validate touch movement, maze legibility at small sizes and screen reader exploration on physical devices. Complete compatible modes and signed access. Both P0 findings remain open.

<a id="object-orientation-verification"></a>
## AUD-002 and AUD-005 follow-up · SPA12 Object Orientation

- **Evidence and reproduction** Build the Spatial preview, open it with the query game set to SPA12 and choose Advanced. Read the map description, the heading and the announced turns, and compute each answer by rotating the frame independently. Choose the opposite direction on purpose in round 1, reload and resume. Answer round 2 by keyboard and the rest by pointer. Complete Vietnamese practice at 200% in the dark theme and open the Android release entry. [Frame-rotation harness](../tools/qa/object_orientation_smoke.py)
- **Affected files** [Maps, turns and exact bearings](../lib/games/spatial/object_orientation_rules.dart), [map painter and compass rose](../lib/games/spatial/object_orientation_screen.dart) and [checkpoint replay](../lib/games/spatial/object_orientation_session.dart).
- **Expected** Every landmark lies exactly on an offered direction, landmarks have distinct directions, and only the named landmark's direction is correct. Turns change the frame by exact quarter or half turns. Reload restores the reviewed map.
- **Actual and retest** An independent oracle checked 3,000 decks, with every offered answer appearing in every tier and no answer repeated in consecutive rounds. Chrome solved eleven maps from the accessible description and scored 92/100 after the deliberate reversal. Keyboard choice, recovery, Vietnamese practice, SQLite v18 and Android release locking passed. [Recovered review](audit-evidence/preview-object-orientation-recovered-en.png) · [Correct direction](audit-evidence/preview-object-orientation-correct-en.png) · [Result](audit-evidence/preview-object-orientation-result-en.png) · [Vietnamese practice](audit-evidence/preview-object-orientation-practice-vi-dark.png) · [Android lock](audit-evidence/android-object-orientation-locked.png)
- **Remaining remediation** Validate comprehension of relative directions and turns with players and on physical devices. Complete compatible modes and signed access. Both P0 findings remain open.

<a id="spatial-grid-verification"></a>
## AUD-002 and AUD-005 follow-up · SPA13 Spatial Grid

- **Evidence and reproduction** Build the Spatial preview, open it with the query game set to SPA13 and choose Advanced. Read each clue list and solve it independently by brute force. In round 1, swap two shapes on purpose and reload after placing two. Resume and verify both cells. Place the first shape of round 2 by keyboard and solve the rest. Complete Vietnamese practice at 200% in the dark theme and open the Android release entry. [Brute-force harness](../tools/qa/spatial_grid_smoke.py)
- **Affected files** [Clues, unique-solution generator and placement run](../lib/games/spatial/spatial_grid_rules.dart), [clue list, tray and grid](../lib/games/spatial/spatial_grid_screen.dart), [shared landmark shapes](../lib/games/spatial/landmark_shapes.dart) and [checkpoint replay](../lib/games/spatial/spatial_grid_session.dart).
- **Expected** Each puzzle has exactly one arrangement and every clue is needed. Only that arrangement is graded correct. Reload restores the partial placement and selection.
- **Actual and retest** An independent enumeration of every placement confirmed one arrangement for all 3,000 decks, and the minimality check rejected no clue. Chrome solved six rendered clue lists by brute force and scored 83/100 after the deliberate swap. Keyboard placement, recovery, Vietnamese practice, SQLite v18 and Android release locking passed. [Recovered placement](audit-evidence/preview-spatial-grid-recovered-en.png) · [Review](audit-evidence/preview-spatial-grid-review-en.png) · [Result](audit-evidence/preview-spatial-grid-result-en.png) · [Vietnamese practice](audit-evidence/preview-spatial-grid-practice-vi-dark.png) · [Android lock](audit-evidence/android-spatial-grid-locked.png)
- **Remaining remediation** Review clue wording in both languages with native speakers and validate placement ergonomics on physical devices. Complete compatible modes and signed access. Both P0 findings remain open.

<a id="shape-transformation-verification"></a>
## AUD-002 and AUD-005 follow-up · SPA14 Shape Transformation

- **Evidence and reproduction** Build the Spatial preview, open it with the query game set to SPA14 and choose Advanced. Read the start shape rows and the steps, apply them independently and find the single matching option. Choose a wrong option on purpose in round 1, reload and resume. Answer round 2 by keyboard. Complete Vietnamese practice at 200% in the dark theme and open the Android release entry. [Matrix harness](../tools/qa/shape_transformation_smoke.py)
- **Affected files** [Asymmetric shapes, operators and distractors](../lib/games/spatial/shape_transformation_rules.dart), [steps and option grid](../lib/games/spatial/shape_transformation_screen.dart) and [checkpoint replay](../lib/games/spatial/shape_transformation_session.dart).
- **Expected** Every start shape has eight distinct images. Exactly one option equals the result of the steps, and every option is an image of the start shape. Reload restores the reviewed puzzle.
- **Actual and retest** A separate matrix implementation checked 3,000 decks, with the answer in every position. Chrome solved twelve announced puzzles and scored 92/100 after the deliberate miss. Keyboard choice, recovery, Vietnamese practice, SQLite v18 and Android release locking passed. [Recovered review](audit-evidence/preview-shape-transformation-recovered-en.png) · [Correct result](audit-evidence/preview-shape-transformation-correct-en.png) · [Result](audit-evidence/preview-shape-transformation-result-en.png) · [Vietnamese practice](audit-evidence/preview-shape-transformation-practice-vi-dark.png) · [Android lock](audit-evidence/android-shape-transformation-locked.png)
- **Remaining remediation** Validate legibility of small shapes and the step wording with players and on physical devices. Complete compatible modes and signed access. Both P0 findings remain open.

<a id="isometric-builder-verification"></a>
## AUD-002 and AUD-005 follow-up · SPA15 Isometric Builder

- **Evidence and reproduction** Build the Spatial preview, open it with the query game set to SPA15 and choose Advanced. Read the three view descriptions and find the single model by brute force. Build the first model with its top block missing on purpose, reloading after three blocks to verify recovery. Build the remaining models, placing one block by keyboard. Complete Vietnamese practice at 200% in the dark theme and open the Android release entry. [Brute-force harness](../tools/qa/isometric_builder_smoke.py)
- **Affected files** [Views, uniqueness solver and run](../lib/games/spatial/isometric_builder_rules.dart), [view panels and build preview](../lib/games/spatial/isometric_builder_screen.dart), the shared [block editor](../lib/games/spatial/block_editor.dart) and [layer grid](../lib/games/spatial/block_layer_grid.dart), and [checkpoint replay](../lib/games/spatial/isometric_builder_session.dart).
- **Expected** Every published set of views fits exactly one height map. Only that map is graded correct, and review names the differing views. Reload restores the build, layer and undo history. Block Construction behaves as before on the shared editor.
- **Actual and retest** A separate enumeration confirmed exactly one model for all 3,000 decks without fallback, and the Block Construction suites passed unchanged on the shared editor. Chrome solved six announced view sets and scored 83/100 after the deliberate miss. Keyboard placement, recovery, Vietnamese practice, SQLite v18 and Android release locking passed. [Recovered build](audit-evidence/preview-isometric-builder-recovered-en.png) · [Review](audit-evidence/preview-isometric-builder-review-en.png) · [Result](audit-evidence/preview-isometric-builder-result-en.png) · [Vietnamese practice](audit-evidence/preview-isometric-builder-practice-vi-dark.png) · [Android lock](audit-evidence/android-isometric-builder-locked.png)
- **Remaining remediation** Validate how well players read the views and the right-view orientation, and the grid ergonomics on physical devices. Complete compatible modes and signed access. Both P0 findings remain open.

<a id="color-rush-verification"></a>
## AUD-002 and AUD-005 follow-up · SPD03 Color Rush

- **Evidence and reproduction** Build the Speed preview with `tools/qa/speed_game_preview.dart`, open it with the query game set to SPD03, choose Advanced and Timed. Classify each announced token, let token 3 expire, choose a wrong bin for token 5, and reload at token 7 to resume inside its window. Answer the first five tokens of block 2 with number keys. Complete Vietnamese practice at 200% in the dark theme and open the Android release entry. [Timed harness](../tools/qa/color_rush_smoke.py)
- **Affected files** [Balanced blocks and categories](../lib/games/speed/color_rush_rules.dart), [tokens and colours](../lib/games/speed/color_rush_screen.dart), [checkpoint replay with action times](../lib/games/speed/color_rush_session.dart), and the shared [timed choice run](../lib/games/framework/timed_choice.dart) and [board](../lib/games/framework/timed_choice_board.dart).
- **Expected** Category counts are balanced with no run longer than two. A timed answer is accepted only inside its window, and only an expiry is accepted after it. Response time runs from the moment the item appears. Self-paced and timed scores stay separate. Reload resumes the same item with its remaining time.
- **Actual and retest** 3,000 decks passed balance and run checks. Unit tests confirmed early and late rejections, exact response times and medians. Chrome scored 97/100 with one timeout and one deliberate miss, resumed mid-block and accepted keyboard answers. Vietnamese practice, SQLite v18 with timed history and Android release locking passed. [Recovered token](audit-evidence/preview-color-rush-recovered-en.png) · [Token](audit-evidence/preview-color-rush-token-en.png) · [Result](audit-evidence/preview-color-rush-result-en.png) · [Vietnamese practice](audit-evidence/preview-color-rush-practice-vi-dark.png) · [Android lock](audit-evidence/android-color-rush-locked.png)
- **Remaining remediation** Measure input latency and frame timing on physical devices before relying on timed results, and review the colour palette with colour-vision simulation. Complete compatible modes and signed access. Both P0 findings remain open.

<a id="rapid-sorting-verification"></a>
## AUD-002 and AUD-005 follow-up · SPD04 Rapid Sorting

- **Evidence and reproduction** Build the Speed preview, open it with the query game set to SPD04, and choose Advanced and Timed. Read each announced number and rule, sort it independently, let item 3 expire, sort item 5 wrongly on purpose and reload at item 7. Answer the first five items of block 2 with number keys. Complete Vietnamese practice at 200% in the dark theme and open the Android release entry. [Rule harness](../tools/qa/rapid_sorting_smoke.py)
- **Affected files** [Rules, balanced blocks and bins](../lib/games/speed/rapid_sorting_rules.dart), [rule subtitle and bins](../lib/games/speed/rapid_sorting_screen.dart), [checkpoint replay with action times](../lib/games/speed/rapid_sorting_session.dart), and the shared [balanced ordering](../lib/games/framework/timed_choice.dart) now used by Color Rush as well.
- **Expected** Every number lands in exactly one bin under each rule. Bins are balanced, with no run longer than two and no number twice in a row. Windows, response times, recovery and timing labels behave as in Color Rush.
- **Actual and retest** The predicate oracle agreed on all 3,000 decks and on every number from 1 to 99 under each rule. Chrome scored 96/100 with one timeout and one deliberate miss, resumed mid-block and accepted keyboard answers. One of the first four Chrome runs failed in Vietnamese practice because the harness read the previous item. The harness now waits for each item position, and the next four runs passed. Vietnamese practice, SQLite v18 with self-paced history and Android release locking passed. [Recovered item](audit-evidence/preview-rapid-sorting-recovered-en.png) · [Item](audit-evidence/preview-rapid-sorting-item-en.png) · [Result](audit-evidence/preview-rapid-sorting-result-en.png) · [Vietnamese practice](audit-evidence/preview-rapid-sorting-practice-vi-dark.png) · [Android lock](audit-evidence/android-rapid-sorting-locked.png)
- **Remaining remediation** Measure input latency on physical devices and review rule wording with players. Complete compatible modes and signed access. Both P0 findings remain open.

<a id="symbol-sprint-verification"></a>
## AUD-002 and AUD-005 follow-up · SPD05 Symbol Sprint

- **Evidence and reproduction** Build the Speed preview, open it with the query game set to SPD05, and choose Advanced and Timed. Compare each announced symbol with the announced targets cell by cell, let item 3 expire, answer item 5 wrongly on purpose and reload at item 7. Answer the first five items of block 2 with number keys. Complete Vietnamese practice at 200% in the dark theme and open the Android release entry. [Cell comparison harness](../tools/qa/symbol_sprint_smoke.py)
- **Affected files** [Targets, near misses and balanced blocks](../lib/games/speed/symbol_sprint_rules.dart), [target header and glyph view](../lib/games/speed/symbol_sprint_screen.dart), [checkpoint replay with action times](../lib/games/speed/symbol_sprint_session.dart), the shared [asymmetric glyph generator](../lib/games/spatial/shape_transformation_rules.dart) and the board's new header slot.
- **Expected** A symbol matches only if its cells equal a target exactly. Two targets in a block are never turns of one another. Standard and Advanced include turned and mirrored near misses. Matches and non-matches are balanced.
- **Actual and retest** An independent matrix oracle checked 3,000 decks, with over a thousand near misses in each tier that uses them. Chrome scored 96/100 with one timeout and one deliberate miss, resumed mid-block and accepted keyboard answers. Vietnamese practice, SQLite v18 with timed history and Android release locking passed. The first screen test found the target header overflowing at 200% text, and it now wraps. [Recovered item](audit-evidence/preview-symbol-sprint-recovered-en.png) · [Item](audit-evidence/preview-symbol-sprint-item-en.png) · [Result](audit-evidence/preview-symbol-sprint-result-en.png) · [Vietnamese practice](audit-evidence/preview-symbol-sprint-practice-vi-dark.png) · [Android lock](audit-evidence/android-symbol-sprint-locked.png)
- **Remaining remediation** Validate glyph legibility at small sizes and input latency on physical devices. Complete compatible modes and signed access. Both P0 findings remain open.

<a id="flash-compare-verification"></a>
## AUD-002 and AUD-005 follow-up · SPD06 Flash Compare

- **Evidence and reproduction** Build the Speed preview, open it with the query game set to SPD06, and choose Advanced and Timed. Compare each announced pair attribute by attribute, let item 3 expire, answer item 5 wrongly on purpose and reload at item 7. Answer the first five items of block 2 with number keys. Complete Vietnamese practice at 200% in the dark theme and open the Android release entry. [Attribute harness](../tools/qa/flash_compare_smoke.py)
- **Affected files** [Cards, controlled differences and balanced blocks](../lib/games/speed/flash_compare_rules.dart), [cards and timed exposure](../lib/games/speed/flash_compare_screen.dart), [checkpoint replay with action times](../lib/games/speed/flash_compare_session.dart), and the [token painter](../lib/games/speed/color_rush_screen.dart), which now accepts an independent colour.
- **Expected** Same pairs are identical. Different pairs differ in exactly the tier's number of attributes. Same and different pairs are balanced with no run longer than two. Timed exposure hides the cards early without ending the answer window.
- **Actual and retest** An independent attribute oracle checked 3,000 decks, with shape, colour and count all varied. Chrome scored 96/100 with one timeout and one deliberate miss under the 0.7 second exposure, resumed mid-block and accepted keyboard answers. Vietnamese practice, SQLite v18 with timed history and Android release locking passed. [Recovered pair](audit-evidence/preview-flash-compare-recovered-en.png) · [Pair](audit-evidence/preview-flash-compare-item-en.png) · [Result](audit-evidence/preview-flash-compare-result-en.png) · [Vietnamese practice](audit-evidence/preview-flash-compare-practice-vi-dark.png) · [Android lock](audit-evidence/android-flash-compare-locked.png)
- **Remaining remediation** Validate exposure timing and frame presentation on physical devices, and review the colour pairs with colour-vision simulation. Complete compatible modes and signed access. Both P0 findings remain open.

<a id="speed-decision-verification"></a>
## AUD-002 and AUD-005 follow-up · SPD07 Speed Decision

- **Evidence and reproduction** Build the Speed preview, open it with the query game set to SPD07, and choose Advanced and Timed. Parse each announced question, evaluate it independently for the announced number, let item 3 expire, answer item 5 wrongly on purpose and reload at item 7. Answer the first five items of block 2 with number keys. Complete Vietnamese practice at 200% in the dark theme and open the Android release entry. [Question parser harness](../tools/qa/speed_decision_smoke.py)
- **Affected files** [Tests, rule shapes and balanced blocks](../lib/games/speed/speed_decision_rules.dart), [question phrasing](../lib/games/speed/speed_decision_screen.dart) and [checkpoint replay with action times](../lib/games/speed/speed_decision_session.dart).
- **Expected** Each rule uses distinct kinds of test, never both parities or both thresholds. Its phrasing states the grouping, both answers occur, and decisions are balanced. Windows, response times, recovery and timing labels behave as in the other Speed games.
- **Actual and retest** A separate truth-table oracle agreed on all 3,000 decks, and fixed examples confirmed both three-test groupings. Chrome scored 96/100 with one timeout and one deliberate miss, resumed mid-block and accepted keyboard answers. Vietnamese practice, SQLite v18 with timed history and Android release locking passed. [Recovered item](audit-evidence/preview-speed-decision-recovered-en.png) · [Question](audit-evidence/preview-speed-decision-item-en.png) · [Result](audit-evidence/preview-speed-decision-result-en.png) · [Vietnamese practice](audit-evidence/preview-speed-decision-practice-vi-dark.png) · [Android lock](audit-evidence/android-speed-decision-locked.png)
- **Remaining remediation** Have native speakers review the combined questions in Vietnamese and English, and measure input latency on physical devices. Complete compatible modes and signed access. Both P0 findings remain open.

<a id="number-rush-verification"></a>
## AUD-002 and AUD-005 follow-up · SPD08 Number Rush

- **Evidence and reproduction** Build the Speed preview, open it with the query game set to SPD08, and choose Advanced and Timed. Read each announced property and field, check every number independently, let item 3 expire, pick wrongly on purpose at item 5 and reload at item 7. Answer the first five fields of block 2 with number keys. Complete Vietnamese practice at 200% in the dark theme and open the Android release entry. [Property harness](../tools/qa/number_rush_smoke.py)
- **Affected files** [Properties, fields and balanced positions](../lib/games/speed/number_rush_rules.dart), [property and number buttons](../lib/games/speed/number_rush_screen.dart) and [checkpoint replay with action times](../lib/games/speed/number_rush_session.dart).
- **Expected** Every field has four distinct numbers in the tier's range and exactly one with the block's property. The fitting slot is balanced across a block.
- **Actual and retest** Independent predicates agreed on all 3,000 decks. Chrome scored 96/100 with one timeout and one deliberate miss, resumed mid-block and accepted keyboard answers. Vietnamese practice, SQLite v18 with self-paced history and Android release locking passed. [Recovered field](audit-evidence/preview-number-rush-recovered-en.png) · [Field](audit-evidence/preview-number-rush-item-en.png) · [Result](audit-evidence/preview-number-rush-result-en.png) · [Vietnamese practice](audit-evidence/preview-number-rush-practice-vi-dark.png) · [Android lock](audit-evidence/android-number-rush-locked.png)
- **Remaining remediation** Measure input latency on physical devices and review difficulty with players. Complete compatible modes and signed access. Both P0 findings remain open.

<a id="direction-rush-verification"></a>
## AUD-002 and AUD-005 follow-up · SPD09 Direction Rush

- **Evidence and reproduction** Build the Speed preview, open it with the query game set to SPD09, and choose Advanced and Timed. Answer each announced middle arrow, let item 3 expire, answer item 5 wrongly on purpose and reload at item 7. Answer the first five arrows of block 2 with number keys. Complete Vietnamese practice at 200% in the dark theme and open the Android release entry. [Arrow harness](../tools/qa/direction_rush_smoke.py)
- **Affected files** [Directions, places, side arrows and balance](../lib/games/speed/direction_rush_rules.dart), [arrow board and answers](../lib/games/speed/direction_rush_screen.dart) and [checkpoint replay with action times](../lib/games/speed/direction_rush_session.dart).
- **Expected** The answer is always the middle arrow's direction. Answers are balanced across directions, conflicting and congruent items are balanced, and side arrows appear only in Advanced.
- **Actual and retest** An independent cue oracle checked 3,000 decks. Chrome scored 97/100 with one timeout and one deliberate miss, resumed mid-block and accepted keyboard answers. Vietnamese practice, SQLite v18 with timed history and Android release locking passed. Visual review enlarged the middle arrow and kept side arrows inside the board. [Recovered arrow](audit-evidence/preview-direction-rush-recovered-en.png) · [Arrows](audit-evidence/preview-direction-rush-item-en.png) · [Result](audit-evidence/preview-direction-rush-result-en.png) · [Vietnamese practice](audit-evidence/preview-direction-rush-practice-vi-dark.png) · [Android lock](audit-evidence/android-direction-rush-locked.png)
- **Remaining remediation** Measure input latency and frame timing on physical devices before interpreting interference effects. Complete compatible modes and signed access. Both P0 findings remain open.

<a id="reflex-switch-verification"></a>
## AUD-002 and AUD-005 follow-up · SPD10 Reflex Switch

- **Evidence and reproduction** Build the Speed preview, open it with the query game set to SPD10, and choose Advanced and Timed. Answer each announced number by its own cue, let item 3 expire, answer item 5 wrongly on purpose and reload at item 7. Answer the first five numbers of block 2 with number keys. Complete Vietnamese practice at 200% in the dark theme and open the Android release entry. [Cue harness](../tools/qa/reflex_switch_smoke.py)
- **Affected files** [Rules, exact switch placement and balance](../lib/games/speed/reflex_switch_rules.dart), [cue frame and keys](../lib/games/speed/reflex_switch_screen.dart) and [checkpoint replay with action times](../lib/games/speed/reflex_switch_session.dart).
- **Expected** Each answer follows the mapping of that item's own cue. Every block has exactly the tier's number of switches. Keys are balanced, and no number repeats twice in a row.
- **Actual and retest** An independent current-mapping oracle checked 3,000 decks. Chrome scored 97/100 with one timeout and one deliberate miss, resumed mid-block and accepted keyboard answers. Vietnamese practice, SQLite v18 with self-paced history and Android release locking passed. [Recovered number](audit-evidence/preview-reflex-switch-recovered-en.png) · [Cue](audit-evidence/preview-reflex-switch-item-en.png) · [Result](audit-evidence/preview-reflex-switch-result-en.png) · [Vietnamese practice](audit-evidence/preview-reflex-switch-practice-vi-dark.png) · [Android lock](audit-evidence/android-reflex-switch-locked.png)
- **Remaining remediation** Measure input latency on physical devices, and review cue clarity and switch difficulty with players. Complete compatible modes and signed access. Both P0 findings remain open.

<a id="color-pattern-verification"></a>
## AUD-002 and AUD-005 follow-up · PAT03 Color Pattern

- **Evidence and reproduction** Build the Pattern preview with `tools/qa/pattern_game_preview.dart`, open it with the query game set to PAT03 and choose Advanced. Check every choice in each announced row against the repeating-group grammar. Choose wrongly on purpose in round 1, reload and resume. Answer round 2 by keyboard. Complete Vietnamese practice at 200% in the dark theme and open the Android release entry. [Grammar harness](../tools/qa/color_pattern_smoke.py)
- **Affected files** [Rows, primitive groups and unique completion](../lib/games/patterns/color_pattern_rules.dart), [token row and choices](../lib/games/patterns/color_pattern_screen.dart) and [checkpoint replay](../lib/games/patterns/color_pattern_session.dart).
- **Expected** Exactly one choice completes the row under the stated grammar. Rows are built from primitive groups, and hidden positions cover every slot.
- **Actual and retest** A separate period oracle checked 3,000 decks. Chrome found one completion in twelve announced rows and scored 92/100 after the deliberate miss. Keyboard choice, recovery, Vietnamese practice, SQLite v18 and Android release locking passed. The first screen test found the choice buttons overflowing at 200% text, and they are now full-width with wrapping labels. [Recovered review](audit-evidence/preview-color-pattern-recovered-en.png) · [Completed row](audit-evidence/preview-color-pattern-correct-en.png) · [Result](audit-evidence/preview-color-pattern-result-en.png) · [Vietnamese practice](audit-evidence/preview-color-pattern-practice-vi-dark.png) · [Android lock](audit-evidence/android-color-pattern-locked.png)
- **Remaining remediation** Review difficulty and grammar wording with players, and validate colour contrast on physical screens. Complete compatible modes and signed access. Both P0 findings remain open.

<a id="rhythm-pattern-verification"></a>
## AUD-002 and AUD-005 follow-up · PAT04 Rhythm Pattern

- **Evidence and reproduction** Build the Pattern preview, open it with the query game set to PAT04 and choose Advanced. Check every choice in each announced row against the repeating-group grammar. Choose wrongly on purpose in round 1, reload and resume. Answer round 2 by keyboard. Complete Vietnamese practice at 200% in the dark theme and open the Android release entry. [Grammar harness](../tools/qa/rhythm_pattern_smoke.py)
- **Affected files** [Measures, groups and unique completion](../lib/games/patterns/rhythm_pattern_rules.dart), [measure notation and choices](../lib/games/patterns/rhythm_pattern_screen.dart) and [checkpoint replay](../lib/games/patterns/rhythm_pattern_session.dart).
- **Expected** Exactly one choice completes each row under the stated grammar. Measures start on the beat, and hidden positions cover every slot.
- **Actual and retest** A separate period oracle checked 3,000 decks. Chrome found one completion in twelve announced rows and scored 92/100 after the deliberate miss. Keyboard choice, recovery, Vietnamese practice, SQLite v18 and Android release locking passed. [Recovered review](audit-evidence/preview-rhythm-pattern-recovered-en.png) · [Completed row](audit-evidence/preview-rhythm-pattern-correct-en.png) · [Result](audit-evidence/preview-rhythm-pattern-result-en.png) · [Vietnamese practice](audit-evidence/preview-rhythm-pattern-practice-vi-dark.png) · [Android lock](audit-evidence/android-rhythm-pattern-locked.png)
- **Remaining remediation** Add tapped reproduction with a timing tolerance, and optional audio playback with a controlled tone, then validate both on physical devices. Complete compatible modes and signed access. Both P0 findings remain open.

<a id="symmetry-verification"></a>
## AUD-002 and AUD-005 follow-up · PAT05 Symmetry

- **Evidence and reproduction** Build the Pattern preview, open it with the query game set to PAT05 and choose Advanced. Reflect each announced figure independently, and find the single option that makes it symmetric. Choose wrongly on purpose in round 1, reload and resume. Answer round 2 by keyboard. Complete Vietnamese practice at 200% in the dark theme and open the Android release entry. [Reflection harness](../tools/qa/symmetry_smoke.py)
- **Affected files** [Axes, given halves and distractors](../lib/games/patterns/symmetry_rules.dart), [grid painter and options](../lib/games/patterns/symmetry_screen.dart) and [checkpoint replay](../lib/games/patterns/symmetry_session.dart).
- **Expected** Given cells lie on the given side of the line. Exactly one option, placed only on the missing side, makes the figure symmetric. Options are distinct, and every tier's axes occur.
- **Actual and retest** A separate reflection oracle checked 3,000 decks. Chrome found one completing option in twelve announced figures on all three kinds of line and scored 92/100 after the deliberate miss. Keyboard choice, recovery, Vietnamese practice, SQLite v18 and Android release locking passed. Visual review replaced oval option buttons with rounded rectangles. [Recovered review](audit-evidence/preview-symmetry-recovered-en.png) · [Completed figure](audit-evidence/preview-symmetry-correct-en.png) · [Result](audit-evidence/preview-symmetry-result-en.png) · [Vietnamese practice](audit-evidence/preview-symmetry-practice-vi-dark.png) · [Android lock](audit-evidence/android-symmetry-locked.png)
- **Remaining remediation** Validate small-grid legibility and the diagonal wording with players on physical devices. Complete compatible modes and signed access. Both P0 findings remain open.

<a id="pattern-completion-verification"></a>
## AUD-002 and AUD-005 follow-up · PAT06 Pattern Completion

- **Evidence and reproduction** Build the Pattern preview, open it with the query game set to PAT06 and choose Advanced. Check every patch in each announced wallpaper against the two-way repeating grammar. Choose wrongly on purpose in round 1, reload and resume. Answer round 2 by keyboard. Complete Vietnamese practice at 200% in the dark theme and open the Android release entry. [Grammar harness](../tools/qa/pattern_completion_smoke.py)
- **Affected files** [Motifs, gap and unique fill](../lib/games/patterns/pattern_completion_rules.dart), [wallpaper and patch choices](../lib/games/patterns/pattern_completion_screen.dart) and [checkpoint replay](../lib/games/patterns/pattern_completion_session.dart).
- **Expected** Exactly one patch makes the wallpaper repeat one motif within the stated size both ways. Choices are distinct, and gaps cover every position.
- **Actual and retest** A separate two-way period oracle checked 3,000 decks. Chrome found one fitting patch in twelve announced wallpapers and scored 92/100 after the deliberate miss. Keyboard choice, recovery, Vietnamese practice, SQLite v18 and Android release locking passed. The catalog wiring script misnamed the new import paths when the template game's name had no underscore, and the paths were corrected before testing. [Recovered review](audit-evidence/preview-pattern-completion-recovered-en.png) · [Completed wallpaper](audit-evidence/preview-pattern-completion-correct-en.png) · [Result](audit-evidence/preview-pattern-completion-result-en.png) · [Vietnamese practice](audit-evidence/preview-pattern-completion-practice-vi-dark.png) · [Android lock](audit-evidence/android-pattern-completion-locked.png)
- **Remaining remediation** Validate token legibility on 6×6 wallpapers on physical phones. Complete compatible modes and signed access. Both P0 findings remain open.

<a id="mosaic-match-verification"></a>
## AUD-002 and AUD-005 follow-up · PAT07 Mosaic Match

- **Evidence and reproduction** Build the Pattern preview, open it with the query game set to PAT07 and choose Advanced. Read each announced target, compute its mirror image independently, and turn every tile into place. Leave one tile wrong on purpose in round 1, reloading after four turns. Turn the first tile of round 2 by keyboard. Complete Vietnamese practice at 200% in the dark theme and open the Android release entry. [Mirror rebuild harness](../tools/qa/mosaic_match_smoke.py)
- **Affected files** [Tiles, targets and mirror goals](../lib/games/patterns/mosaic_match_rules.dart), [target, tile grid and review](../lib/games/patterns/mosaic_match_screen.dart) and [checkpoint replay](../lib/games/patterns/mosaic_match_session.dart).
- **Expected** The goal equals the target, or its mirror with the columns reversed and each tile flipped. Only an exact tile map is graded correct, and review counts the differing tiles. Reload restores turned tiles and the edit count.
- **Actual and retest** A separate corner-geometry oracle checked 3,000 decks. Chrome rebuilt six announced mirror images and scored 83/100 after the deliberate miss. Keyboard turns, recovery, Vietnamese practice, SQLite v18 and Android release locking passed. A fault in the wiring script dropped part of the new import paths, which were repaired before testing, and the script is fixed. [Recovered build](audit-evidence/preview-mosaic-match-recovered-en.png) · [Matched mosaic](audit-evidence/preview-mosaic-match-correct-en.png) · [Result](audit-evidence/preview-mosaic-match-result-en.png) · [Vietnamese practice](audit-evidence/preview-mosaic-match-practice-vi-dark.png) · [Android lock](audit-evidence/android-mosaic-match-locked.png)
- **Remaining remediation** Validate tile legibility and tap ergonomics on physical phones. Complete compatible modes and signed access. Both P0 findings remain open.

<a id="fractal-pattern-verification"></a>
## AUD-002 and AUD-005 follow-up · PAT08 Fractal Pattern

- **Evidence and reproduction** Build the Pattern preview, open it with the query game set to PAT08 and choose Advanced. Read each announced rule and the last step, grow it one step independently, and choose the matching grid. Choose wrongly on purpose in round 1, reload and resume. Answer round 2 by keyboard. Complete Vietnamese practice at 200% in the dark theme and open the Android release entry. [Substitution harness](../tools/qa/fractal_pattern_smoke.py)
- **Affected files** [Motifs, steps and distractors](../lib/games/patterns/fractal_pattern_rules.dart), [rule, steps and option grids](../lib/games/patterns/fractal_pattern_screen.dart) and [checkpoint replay](../lib/games/patterns/fractal_pattern_session.dart).
- **Expected** Every shown step and the answer follow the stated substitution from one filled cell. Options are distinct, and exactly one equals the next step.
- **Actual and retest** A separate oracle checked 3,000 decks by reading each cell from the base-k digits of its coordinates. Chrome found one matching option in twelve announced patterns and scored 92/100 after the deliberate miss. Keyboard choice, recovery, Vietnamese practice, SQLite v18 and Android release locking passed. Visual review added cell lines to make dense grids countable. [Recovered review](audit-evidence/preview-fractal-pattern-recovered-en.png) · [Completed pattern](audit-evidence/preview-fractal-pattern-correct-en.png) · [Result](audit-evidence/preview-fractal-pattern-result-en.png) · [Vietnamese practice](audit-evidence/preview-fractal-pattern-practice-vi-dark.png) · [Android lock](audit-evidence/android-fractal-pattern-locked.png)
- **Remaining remediation** Validate dense 9×9 option legibility on small phones. Complete compatible modes and signed access. Both P0 findings remain open.

<a id="tile-pattern-verification"></a>
## AUD-002 and AUD-005 follow-up · PAT09 Tile Pattern

- **Evidence and reproduction** Build the Pattern preview, open it with the query game set to PAT09 and choose Advanced. Compare every option with the announced needed edges of the gap. Choose wrongly on purpose in round 1, reload and resume. Answer round 2 by keyboard. Complete Vietnamese practice at 200% in the dark theme and open the Android release entry. [Edge harness](../tools/qa/tile_pattern_smoke.py)
- **Affected files** [Shared edges, gap and distractors](../lib/games/patterns/tile_pattern_rules.dart), [edge tiles with colour and symbol](../lib/games/patterns/tile_pattern_screen.dart) and [checkpoint replay](../lib/games/patterns/tile_pattern_session.dart).
- **Expected** Neighbouring tiles share every common edge. Exactly one option matches every neighbour of the gap. Edge colours stay within the tier's palette, and gaps cover every position.
- **Actual and retest** A separate neighbour-edge oracle checked 3,000 decks. Chrome found one fitting tile in twelve announced floors and scored 92/100 after the deliberate miss. Keyboard choice, recovery, Vietnamese practice, SQLite v18 and Android release locking passed. Visual review moved the edge symbols out toward their edges. [Recovered review](audit-evidence/preview-tile-pattern-recovered-en.png) · [Completed floor](audit-evidence/preview-tile-pattern-correct-en.png) · [Result](audit-evidence/preview-tile-pattern-result-en.png) · [Vietnamese practice](audit-evidence/preview-tile-pattern-practice-vi-dark.png) · [Android lock](audit-evidence/android-tile-pattern-locked.png)
- **Remaining remediation** Review the edge palette with colour-vision simulation and check symbol size on small phones. Complete compatible modes and signed access. Both P0 findings remain open.

<a id="visual-analogy-verification"></a>
## AUD-002 and AUD-005 follow-up · PAT10 Visual Analogy

- **Evidence and reproduction** Build the Pattern preview, open it with the query game set to PAT10 and choose Advanced. Infer from each announced A and B the single matrix and colour change, apply them to C, and choose the match. Choose wrongly on purpose in round 1, reload and resume. Answer round 2 by keyboard. Complete Vietnamese practice at 200% in the dark theme and open the Android release entry. [Relation harness](../tools/qa/visual_analogy_smoke.py)
- **Affected files** [Relations, figures and distractors](../lib/games/patterns/visual_analogy_rules.dart), [analogy row and options](../lib/games/patterns/visual_analogy_screen.dart) and [checkpoint replay](../lib/games/patterns/visual_analogy_session.dart).
- **Expected** Exactly one non-identity rotation or reflection takes A to B, within the tier's allowed relations. The answer applies it, and any colour change, to C. Exactly one option matches.
- **Actual and retest** A separate matrix oracle checked 3,000 decks. Chrome solved twelve announced analogies and scored 92/100 after the deliberate miss. Keyboard choice, recovery, Vietnamese practice, SQLite v18 and Android release locking passed. The first rules test found that four-cell shapes have only one fully asymmetric family, which made two different families impossible, so every tier now uses five-cell shapes. [Recovered review](audit-evidence/preview-visual-analogy-recovered-en.png) · [Completed analogy](audit-evidence/preview-visual-analogy-correct-en.png) · [Result](audit-evidence/preview-visual-analogy-result-en.png) · [Vietnamese practice](audit-evidence/preview-visual-analogy-practice-vi-dark.png) · [Android lock](audit-evidence/android-visual-analogy-locked.png)
- **Remaining remediation** Review the difficulty of mirror relations and colour pairs with players. Complete compatible modes and signed access. Both P0 findings remain open.

<a id="grid-transformation-verification"></a>
## AUD-002 and AUD-005 follow-up · PAT11 Grid Transformation

- **Evidence and reproduction** Build the Pattern preview, open it with the query game set to PAT11 and choose Advanced. Enumerate every one- and two-step rule that explains the announced examples, apply them to the last grid, and choose the single result. Choose wrongly on purpose in round 1, reload and resume. Answer round 2 by keyboard. Complete Vietnamese practice at 200% in the dark theme and open the Android release entry. [Rule enumeration harness](../tools/qa/grid_transformation_smoke.py)
- **Affected files** [Operators, consistency check and distractors](../lib/games/patterns/grid_transformation_rules.dart), [example pairs and option grids](../lib/games/patterns/grid_transformation_screen.dart) and [checkpoint replay](../lib/games/patterns/grid_transformation_session.dart).
- **Expected** Every allowed rule consistent with the examples gives the same answer. The rule changes every grid, and exactly one option equals the answer.
- **Actual and retest** A separate row-list oracle checked 3,000 decks, and every tier used all its operators. Chrome solved ten announced puzzles and scored 90/100 after the deliberate miss. Keyboard choice, recovery, Vietnamese practice, SQLite v18 and Android release locking passed. [Recovered review](audit-evidence/preview-grid-transformation-recovered-en.png) · [Solved puzzle](audit-evidence/preview-grid-transformation-correct-en.png) · [Result](audit-evidence/preview-grid-transformation-result-en.png) · [Vietnamese practice](audit-evidence/preview-grid-transformation-practice-vi-dark.png) · [Android lock](audit-evidence/android-grid-transformation-locked.png)
- **Remaining remediation** Review difficulty of two-step rules and small-token legibility with players. Complete compatible modes and signed access. Both P0 findings remain open.

<a id="hidden-rule-verification"></a>
## AUD-002 and AUD-005 follow-up · PAT12 Hidden Rule

- **Evidence and reproduction** Build the Pattern preview, open it with the query game set to PAT12 and choose Advanced. Enumerate every rule in the grammar consistent with the announced cards, and choose the single card all of them accept. Choose wrongly on purpose in round 1, reload and resume. Answer round 2 by keyboard. Complete Vietnamese practice at 200% in the dark theme and open the Android release entry. [Rule enumeration harness](../tools/qa/hidden_rule_smoke.py)
- **Affected files** [Feature rules, grammar and ambiguity check](../lib/games/patterns/hidden_rule_rules.dart), [evidence rows and card choices](../lib/games/patterns/hidden_rule_screen.dart), [checkpoint replay](../lib/games/patterns/hidden_rule_session.dart) and the now public [card view](../lib/games/speed/flash_compare_screen.dart).
- **Expected** Every consistent rule in the grammar accepts the answer and rejects every other choice. Shown cards are distinct, and each tier uses its own kind of rule.
- **Actual and retest** A separate grammar oracle checked 3,000 decks. Chrome solved twelve announced rule sets and scored 92/100 after the deliberate miss. Keyboard choice, recovery, Vietnamese practice, SQLite v18 and Android release locking passed. [Recovered review](audit-evidence/preview-hidden-rule-recovered-en.png) · [Solved rule](audit-evidence/preview-hidden-rule-correct-en.png) · [Result](audit-evidence/preview-hidden-rule-result-en.png) · [Vietnamese practice](audit-evidence/preview-hidden-rule-practice-vi-dark.png) · [Android lock](audit-evidence/android-hidden-rule-locked.png)
- **Remaining remediation** Review the difficulty of either-or rules with players. Complete compatible modes and signed access. Both P0 findings remain open.

<a id="pattern-sorting-verification"></a>
## AUD-002 and AUD-005 follow-up · PAT13 Pattern Sorting

- **Evidence and reproduction** Build the Pattern preview, open it with the query game set to PAT13 and choose Advanced. Find the feature that splits the announced cards evenly, and tap each card into its group. Misplace one card on purpose in round 1, reloading after five taps. Tap the first card of round 2 by keyboard. Complete Vietnamese practice at 200% in the dark theme and open the Android release entry. [Sorting harness](../tools/qa/pattern_sorting_smoke.py)
- **Affected files** [Sets, even-split check and partition grading](../lib/games/patterns/pattern_sorting_rules.dart), [card buttons and group numbers](../lib/games/patterns/pattern_sorting_screen.dart) and [checkpoint replay](../lib/games/patterns/pattern_sorting_session.dart).
- **Expected** Exactly one feature splits the cards evenly. Any labelling of the right partition is correct, and checking needs every card sorted.
- **Actual and retest** A separate partition oracle checked 3,000 decks, and a reverse labelling was graded correct. Chrome sorted six announced sets and scored 83/100 after the deliberate miss. Keyboard taps, recovery, Vietnamese practice, SQLite v18 and Android release locking passed. The first harness run reloaded within milliseconds of a tap, and that tap had not yet been saved. The harness now waits 0.4 seconds before reloading. Losing a tap made in the last instant before an abrupt reload is a general limit of saving after each action, and is recorded for device testing. [Recovered grouping](audit-evidence/preview-pattern-sorting-recovered-en.png) · [Sorted set](audit-evidence/preview-pattern-sorting-correct-en.png) · [Result](audit-evidence/preview-pattern-sorting-result-en.png) · [Vietnamese practice](audit-evidence/preview-pattern-sorting-practice-vi-dark.png) · [Android lock](audit-evidence/android-pattern-sorting-locked.png)
- **Remaining remediation** Measure how often a tap made just before the app is killed is lost on physical devices, and validate tap ergonomics for twelve cards. Complete compatible modes and signed access. Both P0 findings remain open.

<a id="sequence-evolution-verification"></a>
## AUD-002 and AUD-005 follow-up · PAT14 Sequence Evolution

- **Evidence and reproduction** Build the Pattern preview, open it with the query game set to PAT14 and choose Advanced. Track each announced marker across the three steps, extend its move and colour cycle, and choose step 4. Choose wrongly on purpose in round 1, reload and resume. Answer round 2 by keyboard. Complete Vietnamese practice at 200% in the dark theme and open the Android release entry. [Tracking harness](../tools/qa/sequence_evolution_smoke.py)
- **Affected files** [Marker rules, clash check and distractors](../lib/games/patterns/sequence_evolution_rules.dart), [step strips and options](../lib/games/patterns/sequence_evolution_screen.dart) and [checkpoint replay](../lib/games/patterns/sequence_evolution_session.dart).
- **Expected** The three shown steps fix each marker's move and colour cycle. Markers never share a slot, and exactly one option equals step 4.
- **Actual and retest** A separate oracle predicted step 4 from the shown steps alone on 3,000 decks, with alternating colours from Standard on. Chrome predicted twelve announced sequences and scored 92/100 after the deliberate miss. Keyboard choice, recovery, Vietnamese practice, SQLite v18 and Android release locking passed. [Recovered review](audit-evidence/preview-sequence-evolution-recovered-en.png) · [Predicted step](audit-evidence/preview-sequence-evolution-correct-en.png) · [Result](audit-evidence/preview-sequence-evolution-result-en.png) · [Vietnamese practice](audit-evidence/preview-sequence-evolution-practice-vi-dark.png) · [Android lock](audit-evidence/android-sequence-evolution-locked.png)
- **Remaining remediation** Review three-marker difficulty with players and validate token legibility on small phones. Complete compatible modes and signed access. Both P0 findings remain open.

<a id="multi-attribute-verification"></a>
## AUD-002 and AUD-005 follow-up · PAT15 Multi-Attribute Pattern

- **Evidence and reproduction** Build the Pattern preview, open it with the query game set to PAT15 and choose Advanced. Infer each feature's cycle from the announced row, and choose the card that fits the gap. Choose wrongly on purpose in round 1, reload and resume. Answer round 2 by keyboard. Complete Vietnamese practice at 200% in the dark theme and open the Android release entry. [Cycle harness](../tools/qa/multi_attribute_smoke.py)
- **Affected files** [Cycles, determination check and distractors](../lib/games/patterns/multi_attribute_rules.dart), [card row and options](../lib/games/patterns/multi_attribute_screen.dart) and [checkpoint replay](../lib/games/patterns/multi_attribute_session.dart).
- **Expected** Every cycle length that fits the visible cards gives the same hidden value for each feature. Exactly the tier's number of features change, and exactly one option fits.
- **Actual and retest** A separate period oracle checked 3,000 decks, and Advanced hid every position. Chrome completed twelve announced rows and scored 92/100 after the deliberate miss. Keyboard choice, recovery, Vietnamese practice, SQLite v18 and Android release locking passed. [Recovered review](audit-evidence/preview-multi-attribute-recovered-en.png) · [Completed row](audit-evidence/preview-multi-attribute-correct-en.png) · [Result](audit-evidence/preview-multi-attribute-result-en.png) · [Vietnamese practice](audit-evidence/preview-multi-attribute-practice-vi-dark.png) · [Android lock](audit-evidence/android-multi-attribute-locked.png)
- **Remaining remediation** Review three-feature difficulty with players. Complete compatible modes and signed access. Both P0 findings remain open.

<a id="pipe-connect-verification"></a>
## AUD-002 and AUD-005 follow-up · PRB03 Pipe Connect

- **Evidence and reproduction** Build the Problem Solving preview with `tools/qa/problem_game_preview.dart`, open it with the query game set to PRB03 and choose Advanced. Read every announced tile, solve the board with an independent backtracking solver, and turn every tile into place. Misturn one tile on purpose in round 1, reloading after six turns. Turn the first tile of round 2 by keyboard. Complete Vietnamese practice at 200% in the dark theme and open the Android release entry. [Solver harness](../tools/qa/pipe_connect_smoke.py)
- **Affected files** [Spanning-tree boards, scramble and connectivity oracle](../lib/games/problem_solving/pipe_connect_rules.dart), [pipe grid, flow and controls](../lib/games/problem_solving/pipe_connect_screen.dart) and [checkpoint replay](../lib/games/problem_solving/pipe_connect_session.dart).
- **Expected** Every board can be solved by turning tiles alone. Grading accepts exactly the configurations where every opening matches a neighbour and all tiles join one network.
- **Actual and retest** A separate rotation solver checked 3,000 decks. Chrome solved five announced boards and scored 80/100 after the deliberate miss. Keyboard turns, recovery, Vietnamese practice, SQLite v18 and Android release locking passed. The first rules test found that local matching alone admits separate loops, so the test solver now also requires one connected network. [Recovered board](audit-evidence/preview-pipe-connect-recovered-en.png) · [Joined network](audit-evidence/preview-pipe-connect-correct-en.png) · [Result](audit-evidence/preview-pipe-connect-result-en.png) · [Vietnamese practice](audit-evidence/preview-pipe-connect-practice-vi-dark.png) · [Android lock](audit-evidence/android-pipe-connect-locked.png)
- **Remaining remediation** Validate tap ergonomics on a 6×6 board on small phones. Complete compatible modes and signed access. Both P0 findings remain open.

<a id="flow-network-verification"></a>
## AUD-002 and AUD-005 follow-up · PRB04 Flow Network

- **Evidence and reproduction** Build the Problem Solving preview, open it with the query game set to PRB04 and choose Advanced. Read the announced ends, find non-overlapping paths with an independent search, and draw them by taps. Leave the first path one square short on purpose in round 1, reloading after four taps. Make the first tap of round 2 by keyboard. Complete Vietnamese practice at 200% in the dark theme and open the Android release entry. [Path search harness](../tools/qa/flow_network_smoke.py)
- **Affected files** [Walk-built boards, tap rules and path oracle](../lib/games/problem_solving/flow_network_rules.dart), [board, ends and controls](../lib/games/problem_solving/flow_network_screen.dart) and [checkpoint replay](../lib/games/problem_solving/flow_network_session.dart).
- **Expected** Every board has a valid known solution. Taps never let a path enter another path, and grading accepts exactly the sets of paths that join every pair without sharing a square.
- **Actual and retest** A separate checker validated 3,000 decks, and tap tests confirmed blocking, cutting back and restarting. Chrome solved five announced boards and scored 80/100 after the deliberate miss. Keyboard taps, recovery, Vietnamese practice, SQLite v18 and Android release locking passed. [Recovered paths](audit-evidence/preview-flow-network-recovered-en.png) · [Joined board](audit-evidence/preview-flow-network-correct-en.png) · [Result](audit-evidence/preview-flow-network-result-en.png) · [Vietnamese practice](audit-evidence/preview-flow-network-practice-vi-dark.png) · [Android lock](audit-evidence/android-flow-network-locked.png)
- **Remaining remediation** Add drag drawing alongside taps and validate it on touch devices, and consider boards that must fill every square. Complete compatible modes and signed access. Both P0 findings remain open.

<a id="sokoban-verification"></a>
## AUD-002 and AUD-005 follow-up · PRB05 Sokoban

- **Evidence and reproduction** Build the Problem Solving preview, open it with the query game set to PRB05 and choose Advanced. Read each announced level, solve it with an independent breadth-first search, and play the moves with a mix of arrow keys and buttons. In round 1, make three moves, reload, confirm the position, then give up. Complete Vietnamese practice at 200% in the dark theme and open the Android release entry. [Search harness](../tools/qa/sokoban_smoke.py)
- **Affected files** [Reverse-pull levels, dead squares and push solver](../lib/games/problem_solving/sokoban_rules.dart), [board, arrow keys and controls](../lib/games/problem_solving/sokoban_screen.dart) and [checkpoint replay](../lib/games/problem_solving/sokoban_session.dart).
- **Expected** Every level is solvable and needs at least the tier's pushes. Walls and boxes block moves, undo restores the previous position, and the level ends solved only when every box is on a goal.
- **Actual and retest** The push solver confirmed 1,600 decks: 1,000 Starter, 500 Standard and 100 Advanced. The sweep is smaller than other games' 3,000 to keep the suite fast. An independent step solver found solutions on a sample, and replaying them solved the levels. Chrome solved three announced levels and scored 75/100 after giving up one. The first harness run found that an arrow key was lost when the focused move button became disabled. Arrow keys are now handled for the whole board regardless of focus. Recovery, Vietnamese practice, SQLite v18 and Android release locking passed. [Recovered level](audit-evidence/preview-sokoban-recovered-en.png) · [Solved level](audit-evidence/preview-sokoban-correct-en.png) · [Result](audit-evidence/preview-sokoban-result-en.png) · [Vietnamese practice](audit-evidence/preview-sokoban-practice-vi-dark.png) · [Android lock](audit-evidence/android-sokoban-locked.png)
- **Remaining remediation** Add swipe moves on touch devices, widen the Advanced sweep with a faster solver, and review level difficulty with players. Complete compatible modes and signed access. Both P0 findings remain open.

<a id="unblock-verification"></a>
## AUD-002 and AUD-005 follow-up · PRB06 Unblock

- **Evidence and reproduction** Build the Problem Solving preview, open it with the query game set to PRB06 and choose Advanced. Read every announced block, solve the board with an independent breadth-first search, and play the slides with chips, arrow keys and buttons. In round 1, make three slides, reload, confirm the board, then give up. Complete Vietnamese practice at 200% in the dark theme and open the Android release entry. [Search harness](../tools/qa/unblock_smoke.py)
- **Affected files** [Blocks, generation and bitmask solver](../lib/games/problem_solving/unblock_rules.dart), [board painter, chips and controls](../lib/games/problem_solving/unblock_screen.dart), [checkpoint replay](../lib/games/problem_solving/unblock_session.dart) and the shared [arrow-key handler](../lib/games/problem_solving/sokoban_screen.dart).
- **Expected** Every board is solvable in at least the tier's fewest slides. Blocks never pass through each other, undo restores the previous board, and the board ends solved only when the target reaches the exit.
- **Actual and retest** The solver confirmed 1,600 decks: 1,000 Starter, 500 Standard and 100 Advanced. An independent board-string search agreed on the fewest slides for a sample. Chrome solved three announced boards in the fewest slides and scored 75/100 after giving up one. The first harness runs found three problems, all now fixed. A key could arrive before a chip selection was applied, so the harness now waits for the selection. Focus could leave the app when a button became disabled, so the harness keeps focus on the selected chip. The star glyph made the browser fetch a remote fallback font, so it is now a drawn path. Recovery, Vietnamese practice, SQLite v18 and Android release locking passed. [Recovered board](audit-evidence/preview-unblock-recovered-en.png) · [Freed board](audit-evidence/preview-unblock-correct-en.png) · [Result](audit-evidence/preview-unblock-result-en.png) · [Vietnamese practice](audit-evidence/preview-unblock-practice-vi-dark.png) · [Android lock](audit-evidence/android-unblock-locked.png)
- **Remaining remediation** Add drag sliding on touch devices and review board difficulty with players. Complete compatible modes and signed access. Both P0 findings remain open.

<a id="resource-planner-verification"></a>
## AUD-002 and AUD-005 follow-up · PRB07 Resource Planner

- **Evidence and reproduction** Build the Problem Solving preview, open it with the query game set to PRB07 and choose Advanced. Read every announced helper and door, find a plan by backtracking, and tap every door to its helper. Reload in round 1 after three doors, and overload a full helper on purpose in the first round that allows it. Make the first tap of round 2 by keyboard. Complete Vietnamese practice at 200% in the dark theme and open the Android release entry. [Planning harness](../tools/qa/resource_planner_smoke.py)
- **Affected files** [Planted plans, greedy rejection and oracle](../lib/games/problem_solving/resource_planner_rules.dart), [helpers, doors and controls](../lib/games/problem_solving/resource_planner_screen.dart) and [checkpoint replay](../lib/games/problem_solving/resource_planner_session.dart).
- **Expected** Every board has a feasible plan, the hasty first-helper plan fails above Starter, and grading accepts exactly the plans that respect every key and load.
- **Actual and retest** A separate brute-force search checked 3,000 decks. Chrome found five plans and scored 80/100 after the deliberate overload. Keyboard tap, recovery, Vietnamese practice, SQLite v18 and Android release locking passed. The first harness runs read labels only from attributes, which missed them after a reload, and capture assumed a next round existed. The harness now reads text content too, and picks the right button. [Recovered plan](audit-evidence/preview-resource-planner-recovered-en.png) · [Working plan](audit-evidence/preview-resource-planner-correct-en.png) · [Result](audit-evidence/preview-resource-planner-result-en.png) · [Vietnamese practice](audit-evidence/preview-resource-planner-practice-vi-dark.png) · [Android lock](audit-evidence/android-resource-planner-locked.png)
- **Remaining remediation** Review wording of the fictional keys and helpers with players. Complete compatible modes and signed access. Both P0 findings remain open.

<a id="route-optimizer-verification"></a>
## AUD-002 and AUD-005 follow-up · PRB08 Route Optimizer

- **Evidence and reproduction** Build the Problem Solving preview, open it with the query game set to PRB08 and choose Advanced. Read every announced place and road, enumerate every simple route through the checkpoint, and tap in the cheapest. In round 1, tap in a dearer route on purpose and reload after two places. Make the first tap of round 2 by keyboard. Complete Vietnamese practice at 200% in the dark theme and open the Android release entry. [Enumeration harness](../tools/qa/route_optimizer_smoke.py)
- **Affected files** [Maps, exact optimum and greedy check](../lib/games/problem_solving/route_optimizer_rules.dart), [map painter, place buttons and controls](../lib/games/problem_solving/route_optimizer_screen.dart) and [checkpoint replay](../lib/games/problem_solving/route_optimizer_session.dart).
- **Expected** The optimum equals the cheapest simple route, through the checkpoint where one exists. Routes move only along roads and never repeat a place, and grading accepts exactly the routes at the optimum.
- **Actual and retest** A separate enumeration checked 3,000 decks. Chrome found five cheapest routes and scored 80/100 after the deliberately dearer route. Keyboard tap, recovery, Vietnamese practice, SQLite v18 and Android release locking passed. Review found that the arrow joining places in the route text could need a remote fallback font, so it is now an ASCII hyphen. [Recovered route](audit-evidence/preview-route-optimizer-recovered-en.png) · [Cheapest route](audit-evidence/preview-route-optimizer-correct-en.png) · [Result](audit-evidence/preview-route-optimizer-result-en.png) · [Vietnamese practice](audit-evidence/preview-route-optimizer-practice-vi-dark.png) · [Android lock](audit-evidence/android-route-optimizer-locked.png)
- **Remaining remediation** Let players tap places on the map itself as well as the buttons, and review how legible the road costs are on small phones. Complete compatible modes and signed access. Both P0 findings remain open.

<a id="bridge-builder-verification"></a>
## AUD-002 and AUD-005 follow-up · PRB09 Bridge Builder

- **Evidence and reproduction** Build the Problem Solving preview, open it with the query game set to PRB09 and choose Advanced. Read every announced island and pair, solve the map by backtracking under the rules, and tap every bridge in. In round 1, leave one bridge out on purpose and reload after three taps. Make the first tap of round 2 by keyboard. Complete Vietnamese practice at 200% in the dark theme and open the Android release entry. [Backtracking harness](../tools/qa/bridge_builder_smoke.py)
- **Affected files** [Grown islands, lines of sight and rule oracle](../lib/games/problem_solving/bridge_builder_rules.dart), [island painter, pair buttons and controls](../lib/games/problem_solving/bridge_builder_screen.dart) and [checkpoint replay](../lib/games/problem_solving/bridge_builder_session.dart).
- **Expected** Every map has a solution. Pairs are exactly the islands in line with nothing between. Crossing bridges cannot be built, and grading accepts exactly the bridge sets that meet every need, cross nothing and join all islands.
- **Actual and retest** A separate solver checked 3,000 decks and agreed on every line of sight. Chrome solved five announced maps and scored 80/100 after the deliberate miss. Keyboard tap, recovery, Vietnamese practice, SQLite v18 and Android release locking passed. [Recovered map](audit-evidence/preview-bridge-builder-recovered-en.png) · [Linked islands](audit-evidence/preview-bridge-builder-correct-en.png) · [Result](audit-evidence/preview-bridge-builder-result-en.png) · [Vietnamese practice](audit-evidence/preview-bridge-builder-practice-vi-dark.png) · [Android lock](audit-evidence/android-bridge-builder-locked.png)
- **Remaining remediation** Let players drag between islands on the map as well as using the pair buttons, and review difficulty with players. Complete compatible modes and signed access. Both P0 findings remain open.

<a id="circuit-puzzle-verification"></a>
## AUD-002 and AUD-005 follow-up · PRB10 Circuit Puzzle

- **Evidence and reproduction** Build the Problem Solving preview, open it with the query game set to PRB10 and choose Advanced. Read every announced gate, lamp and switch, simulate every setting, and flip the switches to a working one. In round 1, set a wrong setting on purpose and reload after the first flip. Flip the first switch of round 2 by keyboard. Complete Vietnamese practice at 200% in the dark theme and open the Android release entry. [Simulation harness](../tools/qa/circuit_puzzle_smoke.py)
- **Affected files** [Gates, generation checks and simulation](../lib/games/problem_solving/circuit_puzzle_rules.dart), [gate list, lamps and switches](../lib/games/problem_solving/circuit_puzzle_screen.dart) and [checkpoint replay](../lib/games/problem_solving/circuit_puzzle_session.dart).
- **Expected** Every circuit has a working setting, neither trivial setting works above Starter, and grading accepts exactly the settings whose simulated lamps match every target.
- **Actual and retest** A separate integer simulation checked every setting of 3,000 decks. Chrome set six announced circuits and scored 83/100 after the deliberate miss. Keyboard flip, recovery, Vietnamese practice, SQLite v18 and Android release locking passed. [Recovered settings](audit-evidence/preview-circuit-puzzle-recovered-en.png) · [Working circuit](audit-evidence/preview-circuit-puzzle-correct-en.png) · [Result](audit-evidence/preview-circuit-puzzle-result-en.png) · [Vietnamese practice](audit-evidence/preview-circuit-puzzle-practice-vi-dark.png) · [Android lock](audit-evidence/android-circuit-puzzle-locked.png)
- **Remaining remediation** Add a drawn circuit diagram alongside the expressions, and review gate wording with players. Complete compatible modes and signed access. Both P0 findings remain open.

<a id="sliding-puzzle-verification"></a>
## AUD-002 and AUD-005 follow-up · PRB11 Sliding Puzzle

- **Evidence and reproduction** Build the Problem Solving preview, open it with the query game set to PRB11 and choose Advanced. Read the announced board, solve it optimally with IDA*, and tap the tiles in. In round 1, make three slides, reload, confirm the board, then give up. Make the first tap of round 2 by keyboard. Complete Vietnamese practice at 200% in the dark theme and open the Android release entry. [IDA* harness](../tools/qa/sliding_puzzle_smoke.py)
- **Affected files** [Scramble, parity and slide rules](../lib/games/problem_solving/sliding_puzzle_rules.dart), [tile grid and controls](../lib/games/problem_solving/sliding_puzzle_screen.dart) and [checkpoint replay](../lib/games/problem_solving/sliding_puzzle_session.dart).
- **Expected** Every board is solvable, never starts solved, and needs at most its scramble length. Only tiles beside the gap slide, and the puzzle ends solved exactly when the tiles are in order.
- **Actual and retest** Inversion parity and a separate cycle-parity check agreed on 3,000 decks. Breadth-first search found optimal solutions within the bound on a 3×3 sample, and replaying them solved the boards. Chrome solved two announced 4×4 puzzles optimally and scored 67/100 after giving up one. Keyboard tap, recovery, Vietnamese practice, SQLite v18 and Android release locking passed. [Recovered board](audit-evidence/preview-sliding-puzzle-recovered-en.png) · [Solved puzzle](audit-evidence/preview-sliding-puzzle-correct-en.png) · [Result](audit-evidence/preview-sliding-puzzle-result-en.png) · [Vietnamese practice](audit-evidence/preview-sliding-puzzle-practice-vi-dark.png) · [Android lock](audit-evidence/android-sliding-puzzle-locked.png)
- **Remaining remediation** Add swipe and arrow-key sliding, and compute exact optima for 4×4 boards. Complete compatible modes and signed access. Both P0 findings remain open.

<a id="traffic-control-verification"></a>
## AUD-002 and AUD-005 follow-up · PRB12 Traffic Control

- **Evidence and reproduction** Build the Problem Solving preview, open it with the query game set to PRB12 and choose Advanced. Read the announced schedule and limit, find a clearing plan by simulating every plan, and run it step by step. In round 1, run three steps, reload, confirm the step, then give up. Run the first step of round 2 by keyboard. Complete Vietnamese practice at 200% in the dark theme and open the Android release entry. [Simulation harness](../tools/qa/traffic_control_smoke.py)
- **Affected files** [Phases, simulation and plan search](../lib/games/problem_solving/traffic_control_rules.dart), [schedule table, status and signals](../lib/games/problem_solving/traffic_control_screen.dart) and [checkpoint replay](../lib/games/problem_solving/traffic_control_session.dart).
- **Expected** Only the two safe phases exist. Every crossing is clearable by a small share of plans, a jam blocks further steps until undone, and grading accepts exactly the plans that never jam and leave every lane empty.
- **Actual and retest** A separate simulation checked every plan for 3,000 decks. Chrome cleared three announced crossings and scored 75/100 after giving up one. Keyboard step, recovery, Vietnamese practice, SQLite v18 and Android release locking passed. [Recovered crossing](audit-evidence/preview-traffic-control-recovered-en.png) · [Cleared crossing](audit-evidence/preview-traffic-control-correct-en.png) · [Result](audit-evidence/preview-traffic-control-result-en.png) · [Vietnamese practice](audit-evidence/preview-traffic-control-practice-vi-dark.png) · [Android lock](audit-evidence/android-traffic-control-locked.png)
- **Remaining remediation** Add a drawn crossing with moving cars beside the schedule table, and review pacing with players. Complete compatible modes and signed access. Both P0 findings remain open.

<a id="gear-puzzle-verification"></a>
## AUD-002 and AUD-005 follow-up · PRB13 Gear Puzzle

- **Evidence and reproduction** Build the Problem Solving preview, open it with the query game set to PRB13 and choose Advanced. Read the announced target, driver and gears, search every setting with exact fractions, and set a working one. In round 1, set a wrong train on purpose and reload after two taps. Make the first tap of round 2 by keyboard. Complete Vietnamese practice at 200% in the dark theme and open the Android release entry. [Fraction harness](../tools/qa/gear_puzzle_smoke.py)
- **Affected files** [Gear train, exact turn and generation](../lib/games/problem_solving/gear_puzzle_rules.dart), [axles, gear buttons and idler](../lib/games/problem_solving/gear_puzzle_screen.dart) and [checkpoint replay](../lib/games/problem_solving/gear_puzzle_session.dart).
- **Expected** Every target is reachable, not a same-speed turn, and met by few settings. Grading accepts exactly the settings whose exact turn and direction equal the target.
- **Actual and retest** A separate floating-point walk agreed with the exact ratio and direction for every setting of 3,000 decks. Chrome set five announced trains and scored 80/100 after the deliberate miss. Keyboard tap, recovery, Vietnamese practice, SQLite v18 and Android release locking passed. The first harness runs found that the target is a heading outside the scanned nodes, and that gears with equal teeth share a label. The harness now reads headings and picks gears by position. [Recovered train](audit-evidence/preview-gear-puzzle-recovered-en.png) · [Working train](audit-evidence/preview-gear-puzzle-correct-en.png) · [Result](audit-evidence/preview-gear-puzzle-result-en.png) · [Vietnamese practice](audit-evidence/preview-gear-puzzle-practice-vi-dark.png) · [Android lock](audit-evidence/android-gear-puzzle-locked.png)
- **Remaining remediation** Name the axle in each gear button's spoken label so gears with equal teeth are distinguishable, add a drawn gear train, and review difficulty with players. Complete compatible modes and signed access. Both P0 findings remain open.

<a id="chain-reaction-verification"></a>
## AUD-002 and AUD-005 follow-up · PRB14 Chain Reaction

- **Evidence and reproduction** Build the Problem Solving preview, open it with the query game set to PRB14 and choose Advanced. Read every announced element, simulate every arrangement of the turnable arrows, and turn them to one that sets off all. In round 1, leave the chain short on purpose and reload after the first turn. Make the first turn of round 2 by keyboard. Complete Vietnamese practice at 200% in the dark theme and open the Android release entry. [Simulation harness](../tools/qa/chain_reaction_smoke.py)
- **Affected files** [Planted chains, turnable arrows and simulation](../lib/games/problem_solving/chain_reaction_rules.dart), [element grid, live chain and controls](../lib/games/problem_solving/chain_reaction_screen.dart) and [checkpoint replay](../lib/games/problem_solving/chain_reaction_session.dart).
- **Expected** Every board starts broken and can be completed. Only outlined arrows turn, and grading accepts exactly the arrangements whose simulated chain sets off every element.
- **Actual and retest** A separate simulation checked every arrangement of 3,000 decks. Chrome completed four announced boards and scored 80/100 after the deliberately short chain. Keyboard turn, recovery, Vietnamese practice, SQLite v18 and Android release locking passed. The screen test found a 6-pixel overflow in the element tiles at 200% text; the tile contents now scale to fit. One Android check stopped when the emulator killed its UI dump, and the rerun passed. [Recovered board](audit-evidence/preview-chain-reaction-recovered-en.png) · [Complete chain](audit-evidence/preview-chain-reaction-correct-en.png) · [Result](audit-evidence/preview-chain-reaction-result-en.png) · [Vietnamese practice](audit-evidence/preview-chain-reaction-practice-vi-dark.png) · [Android lock](audit-evidence/android-chain-reaction-locked.png)
- **Remaining remediation** Animate the chain when the spark fires, and review difficulty with players. Complete compatible modes and signed access. Both P0 findings remain open.

<a id="limited-moves-verification"></a>
## AUD-002 and AUD-005 follow-up · PRB15 Limited Moves

- **Evidence and reproduction** Build the Problem Solving preview, open it with the query game set to PRB15 and choose Advanced. Read every announced light, solve the board with an independent GF(2) solver, confirm the budget equals its fewest presses, and press them. In round 1, waste the budget on one light, reload after two presses, then give up. Make the first press of round 2 by keyboard. Complete Vietnamese practice at 200% in the dark theme and open the Android release entry. [Solver harness](../tools/qa/limited_moves_smoke.py)
- **Affected files** [Boards, GF(2) solver and budget](../lib/games/problem_solving/limited_moves_rules.dart), [light grid and controls](../lib/games/problem_solving/limited_moves_screen.dart) and [checkpoint replay](../lib/games/problem_solving/limited_moves_session.dart).
- **Expected** Every board is solvable within its budget, the budget equals the fewest presses plus the tier's spare moves, presses stop when the budget is spent, and the board ends solved exactly when every light is off.
- **Actual and retest** The solver's presses cleared all 3,000 decks, and brute force agreed on the fewest presses for 3×3 and 4×4 samples. Chrome solved three announced boards within budget and scored 75/100 after giving up one. Keyboard press, recovery, Vietnamese practice, SQLite v18 and Android release locking passed. [Recovered board](audit-evidence/preview-limited-moves-recovered-en.png) · [Solved board](audit-evidence/preview-limited-moves-correct-en.png) · [Result](audit-evidence/preview-limited-moves-result-en.png) · [Vietnamese practice](audit-evidence/preview-limited-moves-practice-vi-dark.png) · [Android lock](audit-evidence/android-limited-moves-locked.png)
- **Remaining remediation** Review whether zero spare moves on Advanced is too strict for players. Complete compatible modes and signed access. Both P0 findings remain open.

<a id="split-attention-verification"></a>
## AUD-002 and AUD-005 follow-up · MUL02 Split Attention

- **Evidence and reproduction** Build the Multitasking preview with `tools/qa/multitask_game_preview.dart`, open it with the query game set to MUL02, and choose Advanced and Timed. Read each block's targets and each item's zones, and answer independently. Let item 3 time out, miss item 5 on purpose, reload at item 7 and resume, and answer the first five items of block 2 by keyboard. Complete Vietnamese practice at 200% in the dark theme and open the Android release entry. [Zone harness](../tools/qa/split_attention_smoke.py)
- **Affected files** [Zones, targets, lures and balanced schedule](../lib/games/multitasking/split_attention_rules.dart), [zone view and answers](../lib/games/multitasking/split_attention_screen.dart) and [checkpoint replay](../lib/games/multitasking/split_attention_session.dart).
- **Expected** Each item's answer depends only on each zone matching its own target. Answers are balanced in every block, and timeouts, wrong answers and pace are recorded separately.
- **Actual and retest** A separate oracle checked every item of 3,000 decks. Chrome answered forty-eight timed items and scored 96/100 with one timeout and one deliberate miss. Keyboard answers, recovery, Vietnamese practice, SQLite v18 and Android release locking passed. The screen test found a 132-pixel overflow in the zone headers at 200% text; they now wrap. MUL02 is the first timed game wired after non-timed ones, so the pace mode and timed history label were patched in by hand and are covered by the storage test. [Recovered item](audit-evidence/preview-split-attention-recovered-en.png) · [Item mid-block](audit-evidence/preview-split-attention-item-en.png) · [Result](audit-evidence/preview-split-attention-result-en.png) · [Vietnamese practice](audit-evidence/preview-split-attention-practice-vi-dark.png) · [Android lock](audit-evidence/android-split-attention-locked.png)
- **Remaining remediation** Present the two zones' items at staggered times, as the spec's event schedule suggests, and review pacing with players. Complete compatible modes and signed access. Both P0 findings remain open.

<a id="air-traffic-verification"></a>
## AUD-002 and AUD-005 follow-up · MUL03 Air Traffic

- **Evidence and reproduction** Build the Multitasking preview, open it with the query game set to MUL03 and choose Advanced. Read every announced aircraft, simulate every hold plan tick by tick, and set a safe one. In round 1, set a conflicting plan on purpose and reload after the first tap. Make the first tap of round 2 by keyboard. Complete Vietnamese practice at 200% in the dark theme and open the Android release entry. [Simulation harness](../tools/qa/air_traffic_smoke.py)
- **Affected files** [Aircraft paths, conflict rules and generation](../lib/games/multitasking/air_traffic_rules.dart), [sky painter, aircraft buttons and status](../lib/games/multitasking/air_traffic_screen.dart) and [checkpoint replay](../lib/games/multitasking/air_traffic_session.dart).
- **Expected** The no-hold plan conflicts, every sky has a safe plan, and grading accepts exactly the plans with no shared square and no swap at any tick.
- **Actual and retest** A separate timeline check agreed on every plan of 3,000 decks. Chrome cleared three announced skies and scored 75/100 after the deliberate conflict. Keyboard tap, recovery, Vietnamese practice, SQLite v18 and Android release locking passed. The first generator demanded that at most a quarter of plans be safe, which random skies almost never meet, so generation looped. The cap is now half, measured from 200 sample skies per tier, and paths are cached to keep the suite fast. [Recovered sky](audit-evidence/preview-air-traffic-recovered-en.png) · [Clear sky](audit-evidence/preview-air-traffic-correct-en.png) · [Result](audit-evidence/preview-air-traffic-result-en.png) · [Vietnamese practice](audit-evidence/preview-air-traffic-practice-vi-dark.png) · [Android lock](audit-evidence/android-air-traffic-locked.png)
- **Remaining remediation** Animate the release so players see the aircraft cross, consider turns as well as holds, and review the contrast of aircraft labels in the dark theme. Complete compatible modes and signed access. Both P0 findings remain open.
