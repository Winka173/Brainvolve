# Brainvolve (product name: Cognivia)

Offline-first Flutter brain-training app: 155 mini-games across 10 skill families, 25 free, the rest premium.
The spec is `COGNIVIA_MASTER_PROMPT.md`. The `.txt` copy is an identical duplicate. The spec is the target, not evidence that anything is done.

## Session start (read in this order, nothing more)
1. `git status --short --branch` and `git log -1 --oneline`. Uncommitted work is often in-progress game code. Keep it.
2. `docs/IMPLEMENTATION_HANDOFF.md` (Vietnamese, current snapshot), then `docs/NEXT_ACTIONS.md`.
3. `docs/task_manifest.json` → `nextCatalogTask` and `current` counts.
Use targeted search. Do not re-read the whole repo or the 55 KB spec; read only the spec section you need (e.g. §10 catalog, §23 acceptance).

## Stack
- Flutter 3.44.9 / Dart 3.12.2 (verified baseline). Dependencies are pinned in `pubspec.yaml` with `flutter_lints`.
- Persistence: drift 2.35.4, SQLite on native (`progress_database_native.dart`) and a separate Web implementation (`progress_database_web.dart`). Backup format is v18.
- l10n: EN and VI ARB files in `lib/l10n/`, plus `lib/l10n/game_copy.dart`. `lib/l10n/generated/` is git-ignored, so run `flutter gen-l10n` after any ARB edit.
- There is no Riverpod and no Flame in the code yet, although the spec suggests both. Check `pubspec.yaml` before you assume a package.
- QA tooling: Python 3.11 + Playwright (`tools/qa/*_smoke.py`), Dart replay validators (`tools/validation/`), asset scripts (`tools/asset_pipeline/`).

## Commands (PowerShell, repo root)
```powershell
flutter pub get --offline                     # plain `flutter pub get` if cache empty
flutter gen-l10n
flutter analyze --no-pub lib test tools
flutter test --no-pub test/<name>_test.dart   # targeted
flutter test --no-pub --coverage              # full suite; record count + coverage from coverage/lcov.info
python tools/asset_pipeline/validate_assets.py
python tools/build_web.py                     # offline Web release -> build/web
dart run tools/validation/replay_<game>.dart <seed> <tier>
python -X utf8 tools/qa/<game>_smoke.py       # needs a debug preview web build, see NEXT_ACTIONS.md
```
- Filter output to errors plus a summary, e.g. `... 2>&1 | Select-Object -Last 15`.
- Run Windows native builds and native `flutter test` **one after the other, never at the same time**. They share the SQLite native-asset staging directory.
- Android QA: choose a device from `adb devices -l` (emulator-5558 was used before). Full per-platform commands are in `docs/NEXT_ACTIONS.md`.

## Layout
- `lib/main.dart` starts the app. The shell is in `lib/app/` (`cognivia_app.dart`, `primary_navigation.dart`).
- `lib/core/{audio,design,storage}` holds feedback audio, theme/icons, and SQL stores plus backup/export.
- `lib/features/{backup,garden,insights,journey,library,settings,training}` holds the app features.
- `lib/games/framework/` has `GameDefinition` enum registry, seeded RNG, active training clock, shared run/session/storage helpers.
- `lib/games/<family>/` covers memory, logic, attention, math, spatial, speed, language, problem_solving, patterns, multitasking.
- `test/` uses flat `*_test.dart` files and `test/fixtures/`. There is no `integration_test/`.
- `docs/` holds the audit, registry, QA report, release checklist, design docs, `audit-evidence/` PNGs and `task_manifest.json`.

## Adding or finishing a game (pattern)
Each game is `<id>_rules.dart` (pure Dart, deterministic via `SeededRandom`, no Flutter imports), `<id>_session.dart` (checkpoint serialization) and `<id>_screen.dart`.
Wire it in every place below. `test/game_catalog_test.dart` fails if the catalog, manifest and backup scopes disagree.
- `lib/games/framework/game_definition.dart`, `lib/games/framework/expansion_game_store.dart`, `lib/app/cognivia_app.dart`
- `lib/core/storage/`: `reference_game_store`, `reference_progress_sql`, `memory_sql_store`, `completed_game_history_sql`, `daily_training_sql`, `progress_backup`
- `lib/l10n/app_en.arb`, `app_vi.arb`, `game_copy.dart`
- `tools/qa/<family>_game_preview.dart`, `tools/qa/<id>_smoke.py`, and the whitelist in `tools/qa/android_backup_smoke.py`
- Tests: `test/<id>_{rules,screen,storage}_test.dart`
- Docs: `task_manifest.json` (entry, counts, `nextCatalogTask`), `GAME_REGISTRY.md`, `PRODUCTION_AUDIT.md`, `QA_REPORT.md`, `RELEASE_CHECKLIST.md`, `NEXT_ACTIONS.md`, `IMPLEMENTATION_HANDOFF.md`, and evidence PNGs in `docs/audit-evidence/`

### Catalog helpers (`tools/catalog/`)
- `wire.py OldGame NewGame` copies the storage, backup, history, Daily Training, app and copy hooks of an existing game. Add the `GameDefinition` entry and the preview case by hand.
- `arb_add.py <id>_l10n.json` appends EN and VI strings. Run `flutter gen-l10n` afterwards.
- `closeout.py <id>_closeout.json` records a verified game in the manifest, registry, audit, QA report, checklist and Android backup whitelist. Run it after the full suite and Chrome/Android evidence, using the real test count and rules-file coverage from `coverage/lcov.info`.
- `handoff.py` refreshes the counts and next task in `docs/IMPLEMENTATION_HANDOFF.md`.
- The earlier `<id>_*.json` files are working examples. Run Python with `-X utf8` on Windows.

### Per-game loop (used for SPA09–SPA13)
1. Write `<id>_rules.dart` (deck, run, `generatorVersion`, `scoreVersion`, bounded actions), copy a matching `<id>_session.dart` with `sed`, then write `<id>_screen.dart` on top of `ChoiceTrainingScreen` + `BufferedRoundInput`.
2. Run `wire.py`, add the `GameDefinition` entry and preview case, run `arb_add.py`, `flutter gen-l10n`, `dart format lib`, analyze.
3. Write tests: rules with an independent oracle over 3,000 seeded decks, screen (Vietnamese, 200%, dark, 320 px), storage (v18 round trip, history score).
4. Write the Chrome harness by copying a recent `tools/qa/<id>_smoke.py`. Build the preview with `flutter build web --debug --no-pub --no-web-resources-cdn --target tools/qa/<family>_game_preview.dart --output build/qa-<family>-preview-web` and look at the PNGs.
5. Android lock: `emulator -avd HandyBookmark_Final_API35 -port 5558 -no-snapshot-save -no-audio -no-window`, build the release APK, `adb -s emulator-5558 install -r ...`, then run `python -X utf8 tools/qa/<id>_smoke.py --emulator emulator-5558`. Dismiss crash dialogs from other apps if they cover the screen.
6. Run the full suite with coverage, then `closeout.py`, `handoff.py`, the catalog test, commit and push.

### Timed games (Speed family, from SPD03)
- Rules: extend `TimedChoiceRun<T extends TimedTrial>` (`lib/games/framework/timed_choice.dart`). Screen: `ChoiceTrainingScreen` + `TimedChoicePace` + `timedChoiceBoard<T>(...)` (`timed_choice_board.dart`). Copy `color_rush_session.dart` with `sed`.
- Run `python -X utf8 tools/catalog/wire.py <LatestSpeedGame> <NewGame> speed` (always clone the most recently added game, or the final backup parameter is ambiguous). It copies the pace mode in `start…` and the timed history label.
- Previews live in `tools/qa/speed_game_preview.dart`. The harness reads announced text with `announced(page, prefix)` from `tools/qa/color_rush_smoke.py`.

### Language games (LAN03 onward)
- Authored EN/VI content lives in `lib/games/language/<game>_content.dart` and must be flagged as awaiting native-speaker review (AUD-020); the shared picker shows that notice.
- Rules extend `LanguageChoiceRun<Q>` (`lib/games/language/language_choice.dart`): the first replayed action is the content language (`e`/`v`), then normal choice actions. Copy `synonym_match_session.dart` (its action cap is `2 * rounds`, one more than other choice games).
- Screens show `ContentLanguagePicker` until a language is chosen, label the prompt word with `languageWord`, and use `languageChoiceCorrect`/`languageChoiceIncorrect` headings.
- Harnesses parse the content file independently and wait for the `Word: ` text before reading a question. Previews go in `tools/qa/language_game_preview.dart`.
- Tests check content too: no word in two groups, no combining marks (U+0300–U+036F), enough items for every tier.

### Wiring a timed game after a non-timed one
- Clone the most recently added (non-timed) game with `wire.py`, then patch. In `reference_game_store.dart`, add `required TimedChoiceMode mode,` and `mode: mode,` to `start<New>`, and change `actions: ''` to `actions: const []`. In `completed_game_history_sql.dart`, replace the `(score: ..., timed: false)` record with the timed closure used by `reflexSwitch`. Copy the session from the latest timed game. MUL02 Split Attention is the example.

### Wiring a non-timed game after a timed one
- `wire.py` must clone the most recently added game. If that game is timed and the new one is not, patch the clone afterwards. In `reference_game_store.dart`, remove `required TimedChoiceMode mode,` and `mode: mode,` from `start<New>`, and change `actions: const []` to `actions: ''`. In `completed_game_history_sql.dart`, replace the `() {...}()` closure with `(score: _<new>Sessions._decodeRow(row).replay().points, timed: false)`.
- Pattern games go in `lib/games/patterns/` with previews in `tools/qa/pattern_game_preview.dart`. Problem Solving games go in `lib/games/problem_solving/` with previews in `tools/qa/problem_game_preview.dart`. Edit-limited games (tap to cycle, then check) copy `mosaic_match_session.dart`. Harnesses wait about 0.4 s before a mid-round reload so the last tap is saved.

### Gotchas
- Never draw non-ASCII glyphs such as ★ with TextPainter. The web build then fetches a remote fallback font, which the harness reports as an external request. Draw a path or use a Material icon.
- Keyboard harnesses must keep DOM focus inside the app: focus a control before `keyboard.press`, and wait for each action's visible result, since `BufferedRoundInput` applies actions on the next frame.
- A custom-painted board needs `Semantics(container: true, ...)`, or its label merges into the `ChoiceHeading` node.
- Use `Focus(includeSemantics: false, onKeyEvent: ...)` for keyboard input, not `CallbackShortcuts`.
- Long shell heredocs get cut off. Write larger test files with the file tool.
- Session JSON snapshots must stay under 4,096 characters, so bound every run with an edit or step limit.

## Resume state (Dec 2026)
- Done since the catalog: 16-mode matrix (`docs/MODE_MATRIX.md`), Daily/Weekly Challenge v2, Zen, Time Attack, Local Duel, Personal Best, Skill Focus, Quick/Deep Training, Brain Marathon, Endless, Campaign, Modes hub, unfinished-session prompt (`lib/features/modes/seeded_launch.dart`), saved mode runs (schema v15 `mode_runs`), Memory Grid seeded, multi-file backup sets (`ProgressBackupSet`), PAT04 tap-back.
- Seeded-mode store API lives on `DailyChallengeStore` (`lib/features/challenge/daily_challenge.dart`); every test fake implementing it needs all its methods.
- Also done: typed answers (Vocabulary Recall, Spelling Challenge; `TypedAnswerField` in `language_choice.dart`), swipes (`SwipeMoves` in `sokoban_screen.dart`, used by Sokoban, Unblock, Sliding Puzzle), Reading Sprint pace (`resultDetail` on `ChoiceTrainingScreen`).
- Language content expanded to 20 items (LAN11-15) and 8 passages (LAN08-09).
- Air Traffic now replays releases tick by tick.
- Control Center has optional live ticks (idle action `i`). AUD-037: all ten reference screens share `SessionStorageNotice` and `SessionPausePanel` (`lib/games/framework/`).
- `SessionScoreCard` is shared by five reference screens (tone keeps each game's colours).
- AUD-037 shared widgets in `lib/games/framework/`: `SessionStorageNotice`, `SessionPausePanel`, `SessionStartActions`, `SessionScoreCard`, `TierPicker`. Stage machines stay per screen by decision (mechanic-specific); closing AUD-037 needs the owner.
- Everything else left is owner-only (AUD-005, AUD-006, AUD-020, calibration). Owner-only: native review (AUD-020), store billing (AUD-005), signed builds and device QA (AUD-006).

## Redesign + premium (Dec 13 2026)
- New theme (indigo, Be Vietnam Pro) in `lib/core/design/cognivia_theme.dart`; skill colours `skill_palette.dart` (+ `GameSkillScope` set in `_screenForGame`); `GameThumbnail` uses `assets/art/{skills,games}/*.webp`.
- Art: Flat Candy style made with Codex CLI (`C:/Users/Winka/.vscode/extensions/openai.chatgpt-26.1209.32027-win32-x64/bin/windows-x86_64/codex.exe exec`). Work dir `build/codex-art/flat` (`style.txt`, `premium_{1..4}.txt`, `run_premium.sh`). Import with `python -X utf8 tools/asset_pipeline/import_art.py build/codex-art/flat` (downscales, rebuilds manifest + illustrated set).
- Home = Today card + illustrated free-game grid (non-lazy, cards announce `playLabel`); library = illustrated cards; shared result card counts up in skill colours.
- Premium: `lib/features/purchases/` (`PremiumAccess`, `StorePurchaseGateway`, `PaywallScreen`), schema v16 `app_state`, `lib/app/premium_games.dart` factory for 130 screens. Product IDs `cognivia_premium_monthly|yearly` must be created by the owner.
- Done: all 155 game illustrations (`import_art.py` also writes `art_colors.dart` for seamless banners), premium in personal modes (`isPlayable`), 5 polish rounds (screens in `docs/redesign/app/`, layout test `test/redesign_layout_test.dart`).
- Owner-only before release: create the two subscriptions + sandbox tests, art/legal review of AI illustrations, native language review, signing and device QA.

## UX quality backlog (owner said "làm toàn bộ", Dec 13 2026)
89 numbered suggestions were given in chat; groups A-N: A home Today progress, B streak/rest days/heatmap, C game feel, D haptics/sound, E transitions, F gestures, G achievements/radar, H results, I library recents/favourites, J onboarding/tutorials, K accessibility, L premium honesty, M platform (widget, shortcuts), N quality. Work them in that order, commit per group, record progress here.
- Done: A (`lib/app/today_card.dart`, `homeRouteObserver`), B (`lib/features/insights/streak.dart`, `streak_pill.dart`). C (`lib/games/framework/answer_feedback.dart`, `DeadlineBar` in `timed_choice_board.dart`; keep one Transform so board state survives). D (`lib/core/audio/haptics.dart`, flag in `app_state` via `loadAppFlag`/`saveAppFlag`). Not done: 47-48 per-skill sounds/ambient music need new audio assets. E (fade-through in `primary_navigation.dart`, `FadeForwardsPageTransitionsBuilder` in theme, Hero tag `art-<id>`). Skipped: 40 breathing art (endless animations break pumpAndSettle), 42 Lottie (no dependency). F (Water Sort DragTarget/Draggable reusing `_pick`; rules sheet + P/Esc pause in `ChoiceTrainingScreen`). Remaining F: drag for Sentence/Order puzzles, multi-cell drag paths, stylus. G (`lib/features/insights/achievements.dart` + `achievements_screen.dart`, home button). Not done in G: 50 PB badge on choice results, 53 garden grow animation, 54 level ceremony, 55 golden art. H (Back to home on shared results), I (library favourites via `loadFavourites`/`saveFavourites` in app_state, recents, sort, New badge). Not done: 57/59 comparison sentence and 10-session chart on results, 61 share (needs share_plus), 64 skill pages, 67 hover preview. J already covered by TrainingSetupScreen (3,5,6). K: `test/skill_palette_contrast_test.dart`. L: paywall free-stays line + premium strip. Not done: 1 demo-first onboarding, 71 colourblind patterns, 74 extended time, 75 dyslexia font, 79 weekly free premium game, 80 manage link (needs url_launcher). M not done (widget, icon shortcuts, Live Activity, tablet two-pane need native code/plugins). Full suite 914 passing after groups A-L.

## UX backlog round 2 (owner approved new packages + downloaded CC0 audio, Dec 13 2026)
Order: (1) audio: download CC0 sounds (Kenney.nl), record source/licence in assets/manifest.json + docs/redesign/AUDIO_SOURCES.md, per-skill sound sets, optional ambient for Zen; (2) share_plus result share card; (3) url_launcher manage-subscription link; (4) home_widget Android widget (streak + today) and app-icon shortcuts; (5) finite animations: art breathing (stops after 3 cycles), streak milestone celebration painter; (6) drag for Sentence Order / Order Puzzle, path drag; (7) colourblind patterns, x1.5 time option, dyslexia-friendly font; (8) results: vs-last sentence, 10-session sparkline, PB badge; (9) skill pages; (10) weekly free premium trial game; (11) demo-first onboarding; (12) tablet two-pane library. Packages must be >=7 days old; pin exact versions.
- Round 2 progress: (1) per-skill sounds done (`FeedbackAudio.answer`, Android list in FeedbackSounds.kt, docs/redesign/AUDIO_SOURCES.md); ambient Zen music still open. (2) share on shared results and (3) manage-subscription link done. (4) Android widget done (`CogniviaWidgetProvider.kt`, `lib/core/platform/home_widget_sync.dart`, release APK builds); app-icon shortcuts still open. (5) done: `lib/core/design/finite_motion.dart` (Breathe repeat count 6, CelebrationBurst once). (11) demo-first card on home when `showTrainingSetup`. 71 colourblind already covered (Water Sort shapes, Color Conflict shape/text channels). Sentence Order drag + icon shortcuts (quick_actions, `_setUpQuickActions`) done. Order Puzzle drag done. Zen ambient loop done (`lib/core/audio/ambient_music.dart`). Tablet NavigationRail >=840 px done. quick_actions calls swallow MissingPluginException (tests). x1.5 timed done (`TimedChoiceMode.extended`, `run.windowMs`, `HistoryVariant.extendedTime`). Round 2 backlog complete; full suite 916 passing. x1.5 time, (12) tablet two-pane, ambient Zen audio. (10) weekly free premium game done (`weeklyFreeGame` in premium_access.dart). (9) skill pages done (`lib/features/library/skill_screen.dart`, opened from the home skill nudge). (8) result comparison done (`_Comparison` in choice_training_screen via `GameSkillScope.history`). (7) Lexend readable-font option done (`readableFont` in haptics.dart, flag 'readable_font'). Next: (6) drag for Sentence Order/Order Puzzle, colourblind patterns, x1.5 time, (9) skill pages, (10) weekly free premium, (11) demo-first onboarding, (12) tablet two-pane, ambient Zen audio, icon shortcuts.

## UX round 3 (feel/motion/ASO, owner: do all, report only at the end)
Groups, in order; commit each: M1 motion tokens (lib/core/design/motion.dart, M3 expressive curves, effects vs spatial, reduce-motion fades) | M2 results: tap-to-skip, <=1.2 s normal, tiered celebration, never block buttons | M3 sound: combo pitch rise + ±3% variation (rate arg on platform clips) | M4 Android CONFIRM/REJECT haptics via MainActivity channel | M5 perf: RepaintBoundary boards/art, precache today art, saveLayer audit, lazy library grid | M6 flow: remember last tier/pace, pull-to-refresh home, replay-same-tier primary | M7 drag tilt + velocity settle | M8 effects-level setting (full/light/off) | M9 mid-run cheer at 5 streak, first-play hint pulse, correct-cell glow | M10 in-app review at PB/7-day (rate-limited) | M11 store listing EN/VI docs + captioned screenshots + preview video + feature graphic (docs/store) | M12 static site docs/site from catalog | M13 abstract mascot painter states | M14 shape-morph primary button, distance-based durations | M15 extra CC0 loops per mood | M16 profile perf script.
- Done: M1+M8 (`motion.dart`, effects level in app_state text 'effects_level'), M2 (`_CountUp` global tap skip, perfect/PB confetti), M3 (`answerRate`, 'playRate' channel), M4 ('haptic' channel CONFIRM/REJECT), M5 (lazy library rows, RepaintBoundary, `GameThumbnail.precache`), M6 (last tier, Play again, pull-to-refresh via `homeRefreshTick`), M7 (`LiftedDrag`), M9 (board glow, 5-streak cheer, static `FirstTapHint`; looping hints broke object_recall timers). M11 partial: docs/store listings, feature graphic, tools/store/screenshots.py; M12 scripts tools/store/site_data_test.dart + build_site.py. Round 3 complete: M10 review prompt, M13 mascot, M14 morph/distance, M15 three Zen loops, M16 perf (`flutter drive --profile --no-dds`), store screenshots/video regenerated. Follow-up: items 4 (SwipeMoves spring + flick), 20 (`ChoiceMark` on 20 choice screens), 23 (`lib/core/audio/game_music.dart`, flag 'game_music'); full suite 921 passing.

## UX round 4 (break the frame, owner: all 38 in order, report at end)
1 pop-out card subjects (assets/art/subjects, transparent cut from build/codex-art/flat/games) | 2 Today art fanned cards over the edge | 3 hero arc into setup banner | 4 premium lock wobble | 5 confetti beyond the card | 6 skill carousel bleed | 7 touch tilt | 8 flame flies to streak pill | 9 art flies to Today ring | 10 rolling counters | 11 badge flies to Achievements | 12 seed to garden | 13 +N float | 14 heart to favourites | 15 animated nav icons | 16 re-tap bounce + scroll top | 17 flame flicker | 18 gear/globe spin | 19 button icon nudges | 20 lively switches | 21 Rive icons (if feasible) | 22 mascot sits on Today card | 23 mascot taps/easter egg | 24 mascot on results | 25 mascot in game bar | 26 mascot empty states | 27 mascot eyes follow | 28 chip colour spread + card exit | 29 cards slide on filter | 30 mascot pull-to-refresh | 31 nav bar pill/shrink | 32 board morphs into score | 33 parallax deco | 34 right cell pops up | 35 arrow wrong->right | 36 Water Sort pour arc | 37 sliding bump | 38 Hanoi disc arc.
Done 28-33 (library tint + `_Entrance`, refresh-keyed Dot, stage AnimatedSwitcher, `ParallaxDecor`). Done 34-38 (`ChoiceMark` hop + arrow, SwipeMoves knock, `_PourTilt`, `_DiskMotion`). Round 4 complete incl. follow-ups (ScrollSway, FLIP `_Entrance`, `_Stream`, Hanoi flyTo, idle breathe timer, 'richHaptic' channel); full suite 921 passing. Rive (#21, round 3 #40) intentionally not used: needs the Rive editor; motions are drawn in code. Done 22-27 (interactive `Mascot` with sign/bubble/gaze). Done 15-20 (`_NavIcon`, `scrollToTopTick`/`ScrollTopOnTick`, compact bar, `SpinOnTap`, `NudgeIcon`, `SwitchIcon`); 21 Rive skipped (needs Rive editor; code-drawn instead). Done 8-14 (`flyTo`, `RollingNumber`, `Bump`, `AchievementsButton`, `gardenButtonKey`). Done 1-7 (`PopOutArt`, `_FlipCard`, `artHeroArc`, `Swing`/`PopShake`, outward confetti, `lib/app/skill_carousel.dart`, tilt in `PressScale`). Rules: finite motion, Motion.still/celebrate, no overlap with text at 200%/320px, no game-clock effects.

## Rive (owner approved, Dec 15 2026)
Marketplace files, all CC BY 4.0, runtime URLs public.rive.app/community/runtime-files/<slug>.riv:
Gummo (charmotion, 29301-55491) -> Dot; Fire (margaritas, 16671-31362) -> streak flame; States of success (Thommik, 7370-14152) -> perfect/PB celebration.
Package rive 0.14.11 (stable). Keep code-drawn fallbacks (reduced motion, load failure). Credit in manifest, docs/redesign/RIVE_SOURCES.md and a Credits screen in Settings.
- Rive runs on Android/iOS only (web runtime would fetch WASM from jsDelivr). Before the first Android build on a machine: `dart run rive_native:setup --platform android`.
- IMPORTANT: build Android/iOS release WITHOUT `--no-pub` (or run `flutter pub get` first). The gitignored GeneratedPluginRegistrant was stale, so APKs built with --no-pub after adding plugins lacked home_widget, quick_actions, in_app_review, audioplayers and rive_native registrations. Verified fixed 16 Dec 2026 (librive_native loads, Gummo renders).

## Round 5: new games + puzzle UX (owner: "làm hết", Dec 16 2026)
Catalog grows past 155 (new games premium by default). Keep exactly 25 free: item 34 swaps a word game + Nonogram into free for two weaker free games.
Order: games 1 Word Grid, 2 Five-letter guess (daily, share grid), 3 Four Groups, 4 Brevity, 5 Word Ladder, 6 Letter Hive, 7 Mini Crossword, 8 Theme Word Search, 9 Nonogram, 10 Logic Mines, 11 Takuzu, 12 Futoshiki, 13 Skyscrapers, 14 Akari, 15 Kakuro/KenKen, 16 Lights Out, 17 Star Battle/Hitori/Slitherlink, 18 Mate in 1-2, 19 2048 lite, 20 Dot estimate, 21 More or less, 22 Make 24, 23 Pinball recall, 24 No-repeat treasure, 25 Spatial speed match, 26 River watch, 27 Drum beat, 28 Tower stack, 29 Flight path, 30 Numberlink; then 31 daily shared puzzles + share, 32 archive, 33 year recap, 34 free swap; UX 35-51 (3-step hints, invalid-move reasons, unified undo/restart, region-clear moment, no-scroll boards, board intro, notes, shake undo, countdown, share card, per-game stats, letter/wordle/nonogram/groups animations, semantic sounds, on-device metrics).
Catalog constraints: test/game_catalog_test.dart reads the spec table in COGNIVIA_MASTER_PROMPT.md (`| ID Name [F] |`, asserts 155 rows / 25 [F]) plus docs/task_manifest.json verifiedGames and ProgressBackup.supportedGames; premium_games_factory_test expects 130 premium. New games need new IDs (continue each family, e.g. LAN16, LOG21, MAT21, MEM21, ATT16, SPA16, SPD11, PRB16, PAT16, MUL11), a spec addendum table (owner-approved expansion) and updated counts in those tests. Use the per-game loop above (rules/session/screen, wire.py, gen-l10n, tests: rules oracle, screen VI/200%/dark/320, storage). Language content flagged for native review (AUD-020). Commit per game.
- Round 5 progress: DONE LAN16 Word Grid. Recipe per new game: rules+session (copy word_grid_session.dart via sed if String actions with language) + screen; `wire.py ContextClues <New>` (or latest similar game) then patch start signature; add GameDefinition entry + `lib/app/premium_games.dart` case; l10n json + arb_add + `<x>Play` key; tests rules/storage/screen; `tools/catalog/expansion_add.py ID "Title" Skill source decks "about"`; `UPDATE_MODE_MATRIX=1 flutter test test/mode_matrix_test.dart`; full suite; commit. DONE LAN17 Word Guess, LAN18 Four Groups (full suite 944). DONE LAN19 Brevity, LAN20 Word Ladder. DONE LAN21 Letter Hive (suite 956). DONE LAN22 Mini Crossword, LAN23 Theme Search (suite 964). DONE LOG21 Nonogram (grid framework lib/games/logic/grid_puzzle.dart + grid_puzzle_board.dart; clone ThemeSearch with wire.py ... logic then drop language from start). DONE LOG22 Logic Mines (grid_game.py Prev New ID primary secondary wires a grid game; test/support/grid_game_checks.dart). DONE LOG23 Takuzu (suite 976). DONE LOG24 Futoshiki (latin_square.dart shared). DONE LOG25 Skyscrapers. DONE LOG26 Akari. DONE LOG27 KenKen (files ken_ken_*, grid_game.py fixed). NOTE: another agent is renaming the app Cognivia->Brainvolve in the same tree (ARB brand strings, AndroidManifest, Info.plist, web manifest); stage only your own paths, never `git add -A` at root. DONE LOG28 Star Battle (suite 991). DONE LOG29 Mate in One (mate in two not built). DONE PRB16 Lights Out (suite 998; local_duel_test is time-flaky). DONE MAT21 Tile Merge, MAT22-24 (quick_choice.dart; suite 1010). DONE MEM21, MEM22, ATT16, SPD11 (suite 1018). DONE PAT16 Drum Beat. DONE SPA16 Tower Stack. DONE PRB18 Number Link, PRB17 Flight Path: ALL 30 GAMES DONE (catalog 185, suite 1034). Art for the 30 new games DONE (imported + subjects cut; do NOT rerun nonogram_pictures.py, it would change Nonogram decks). Items done: 31/32/43/44/45 (lib/features/modes/daily_puzzles_screen.dart), 35/36/40/39 (grid_puzzle_board hints, conflicts, deal-in, fit height). Done 33 year recap (lib/features/insights/year_recap.dart, Modes entry). Done 34 free swap (Word Grid + Nonogram free; Anagram + Odd One Out premium; CATALOG_EXPANSION 'Moved to premium' list read by game_catalog_test; DailyChallenge pool v3; _gameScreen routes the two free games through premiumGameScreen). Done 42 shake-to-undo (lib/games/framework/shake_to_undo.dart), 50 hint sound. Not done: 51 on-device metrics; 38/41/46 only partly (Nonogram clue fade, X/dot marks, Word Grid tile pop). Remaining from list: grid board: 3-step hint, conflict reasons, intro animation, fit-to-height, per-game stats sheet, shake-to-undo (sensors_plus), semantic sounds, on-device metrics. Plan: shared lib/games/logic/grid_puzzle.dart (cycle cell states, '.' check, uniqueness solvers per type).

## Round 6: content (owner: "làm hết", Dec 16 2026)
Order: (1) lexicon EN ~3000 / VI ~2000 AUTHORED in lib/games/language/lexicon_{en,vi}.dart (third-party lists were GPL or unclear; authored = licence-safe, flagged AUD-020; Word Guess: separate curated answers vs accepted guesses), bump generatorVersion of every game using WordBoard.lexicon (LAN01, LAN02, LAN16, LAN17, LAN20, LAN21); (2) Four Groups 10 -> 100+ per language (365 goal), Theme Search grows with it; (3) Drum Beat drum + click sounds (CC0, AUDIO_SOURCES.md); (4) Brevity 20 -> 100, Mini Crossword VI clues, LAN03-15 items 20 -> 60+, reading passages 8 -> 30; (5) site + store pages for 185 games, Brainvolve screenshots; (6) achievements and Journey/Campaign stops for new games; (7) Mate in Two; (8) "what this trains" notes per game (no medical claims), more Dot lines, holiday greetings, weekly themes.
Bumping generatorVersion changes decks: saved sessions with old version fail to decode (expected; check migration/backup tests). All new text awaits native review (AUD-020). Progress: EN lexicon 1,938 authored words in lexicon_en.dart wired via WordBoard.lexicon (catalogue + authored); generatorVersion bumped for LAN02, LAN16, LAN17, LAN20, LAN21; VI lexicon 541 authored syllables added (total ~800). Word-game rules tests now take ~6 min (oracles over 3000 decks); consider fewer seeds. Four Groups EN now 30 puzzles (four_groups_more_en.dart; LAN18+LAN23 generatorVersion bumped; theme search skips repeated theme names). VI Four Groups now 30 (four_groups_more_vi.dart). Done item 3 Drum Beat sounds (assets/audio/drum_hit.wav, drum_click.wav synthesised; FeedbackAudio.drum; Android preload list). Brevity now 50 sentences per language (brevity_more.dart, LAN19 v bumped). VI synonyms +16 groups, antonyms +6 pairs (LAN03, LAN04, LAN22 versions bumped). Next: LAN05-15 items and reading passages (item 4 rest), then 5 site (DONE: build_site.py rebranded, 373 pages for 185 games; store screenshots still to redo), 6 achievements (DONE gamesTried 10/50/100/185) + journey (already automatic: Campaign builds chapters from GameDefinition.values), 7 Mate in Two (DONE: Advanced tier = mate in two, LOG29 v2), 8 notes/weekly themes (Dot lines 6->14 and holiday greetings DONE, mascotHoliday in mascot.dart) (more Four Groups toward 100 later). Stage only own paths (another agent works in the tree).

## Rules
- Never claim tests or builds passed unless you ran them this session. Record real counts. A failing test is a task, so do not hide it.
- Release decision is **no-go** and 0 games are production-accepted. Playable, access state and production-accepted are separate numbers in the manifest. Do not merge them.
- Premium games are playable only in debug previews and stay locked in mobile release builds. Web and Windows ship the free catalog.
- Use a monotonic clock in game logic and an injectable fake clock in tests. Keep each game's scoring clock independent. Do not count animation latency or interruptions toward the score.
- Product limits: no backend, ads, accounts, energy gates or runtime LLM/paid APIs. Make no medical, IQ or "scientifically proven" claims. Label scores as in-app performance only. Never hardcode store prices.
- Do not commit `build/`, `coverage/`, `.dart_tool/`, generated l10n, caches or secrets. Pull QA evidence out of `build/` into `docs/audit-evidence/`.
- Ask the owner before publishing, signing, paid resources or destructive git operations.

## Known doc gaps
The spec (§04) asks for `docs/PRODUCT_SPEC.md`, `ARCHITECTURE.md`, `IMPLEMENTATION_STATUS.md`, `DECISIONS.md` and `KNOWN_LIMITATIONS.md`. None of them exist yet. Until they do, status lives in the handoff, the audit and the manifest.
