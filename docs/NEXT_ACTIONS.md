# Production audit handoff

## Current state

December 17 2026 (round 7, languages): the interface ships in 24 languages and the 26 word games plus Detective Logic have content in 23 languages (`content/<code>/`, generated into `lib/content/generated/`; pipeline in `tools/content/` and `tools/l10n/`). CJK, Thai, Arabic, Devanagari and Bengali fonts are bundled (CJK as subsets, rebuild with `tools/asset_pipeline/subset_cjk.py`); the web build makes no external requests. Full suite: 1076 passing. All new text had one machine review pass (tools/content/review_jobs.py) and still awaits native review.

December 16 2026: the catalog has 185 games (155 from the spec plus 30 approved expansion games in `docs/CATALOG_EXPANSION.md`), 25 free and 160 premium. Full suite: 1046 passing; analyzer clean. Round 6 added content (larger word lists, 100+ Four Groups puzzles per language, more items for the language games, mate in two, a weekly puzzle on free games). Release decision is still no-go; the owner-only gates below are unchanged.

The supplied workspace contained two identical copies of the Cognivia directive and no application. All 25 required free games are playable. Fifteen free expansion games have verified offline recovery and v18 backup transfer. One hundred thirty premium games have verified debug previews and locked public mobile entries. The remaining catalog work is 0 games. Word Builder, Anagram, Story Recall and Word Recall await independent language review. Zero games are production-accepted. The release decision is no-go. [Audit](PRODUCTION_AUDIT.md) · [Task manifest](task_manifest.json) · [Reference acceptance](REFERENCE_ACCEPTANCE.md)

Application entry is `lib/main.dart`. The app shell is in `lib/app/`. Memory Grid rules and rendering live in `lib/games/memory/`. EN and VI catalogs live in `lib/l10n/`. Flutter generates the ignored `lib/l10n/generated/` files from the checked-in ARB files. Original launcher artwork is reproducible with `python tools/asset_pipeline/render_app_icons.py`. [Asset provenance](../assets/manifest.json)

## Advance the shared framework and reference acceptance

1. Run `flutter pub get --offline`, `flutter gen-l10n`, and `flutter test --no-pub --coverage --reporter expanded` at the workspace root. Use ordinary `flutter pub get` if the pub cache is empty. The verified versions are Flutter 3.44.9 and Dart 3.12.2. Keep the Windows release build and the Flutter native test run sequential because both use the SQLite native asset staging directory.
2. All ten reference screens share checkpoint serialization and typed failure recovery. Pattern Matrix, Dual Task and Memory Grid retain the exact pending operation for retry. Shared setup, pause and result orchestration still needs work. Keep the per-game scoring clocks independent. [Lifecycle finding](PRODUCTION_AUDIT.md#aud-037)
3. Extend restorable Progress backup beyond the single-file limit. The current History export already retrieves all completed scores in numbered CSV and JSON parts. Use the 10,001-session stress fixture to verify a bounded archive set and a transactional restore across the set. Preserve assessment isolation, Garden, progression and unfinished sessions. [Data integrity finding](PRODUCTION_AUDIT.md#aud-004) · [History format](HISTORY_EXPORT.md)
4. Verify notification permission, delivery and cancellation on Apple hardware after compiling the runner on macOS. Android reminder evidence and the Chrome unsupported-state check are under AUD-041. Keep future assessment measures separate from ordinary play and validate comparable conditions before adding skills. [Onboarding finding](PRODUCTION_AUDIT.md#aud-041) · [Assessment scoring](SCORING_MODEL.md#arithmetic-assessment)
5. Extend the verified Memory Grid and Quick Addition advisory policies after human calibration. Chrome verifies promotion, manual override and recovery from real Quick Addition play. [Adaptive difficulty](ADAPTIVE_DIFFICULTY.md)
6. Finish the §23 reference review before production acceptance. All 20 Memory, 20 Logic, 15 Attention and 20 Mathematics mechanics are implemented and verified. Attention Switch passed an independent check of 3,000 schedules, 16 rendered Chrome cues and the exact timed deadline. v18 and Android release locking passed. Division Master is verified through exact quotient and remainder calculations, rapid input, precise v18 recovery of both drafts, Vietnamese at 200%, and Android locking. Number Balance is verified through uniquely equalizing pairs, exact review, keyboard placement, v18 recovery and the Android release lock. Equation Builder is verified through two-sided exact rational evaluation, any valid arrangement, keyboard assembly, v18 slot recovery, bilingual review and Android locking. Missing Number is verified through ten inverse forms, exact signed input, v18 recovery and Android release locking. Math Sprint is verified through balanced mixed operations, continuous cue advance, exact deadlines and numeric draft recovery, bilingual Chrome, v18 and Android locking. Fraction Match passed exact equivalence, eight Chrome boards, Vietnamese decimal formatting, v18 transfer and the Android release lock. Percentage Challenge passed exact direct and inverse formulas, half-up rounding, rapid decimal drafts, bilingual Chrome, v18 and Android locking. Estimation passed unique nearest-choice checks, rational division, bilingual runtime, keyboard recovery, v18 and Android locking. Number Tower passed independent elimination for 3,000 decks and six rendered signed towers, duplicate tile handling, exact recovery, bilingual correction, v18 and Android locking. Mental Arithmetic passed independent evaluation of 3,000 decks and 50 rendered cues, exact signed scoring, cue recovery, Vietnamese at 200%, v18 and Android locking. Number Sorting passed independent rational comparisons for 3,000 decks and eight rendered lists, both accepted tie orders, exact recovery, drag and keyboard input, Vietnamese at 200%, v18 and Android locking. Target Number passed independent proof evaluation for 3,000 decks and rational subset solving on six rendered boards, keyboard selection, durable undo, bilingual review, v18 and Android locking. Prime Hunter passed the independent sieve on 3,000 decks and 128 rendered numbers, exact factor checks, rapid mark recovery, Vietnamese at 200%, v18 and Android locking. Math Matrix passed exact elimination on 3,000 decks and six rendered matrices, rapid signed input, independent draft recovery, bilingual review, v18 and Android locking. The retest made zero external glyph requests. Ratio Puzzle passed four forms, exact fractions, 3,000 generated decks, eight rendered problems, recovered split fields, Vietnamese at 200%, v18 and Android locking. Arithmetic Path passed independently checked feasibility for 3,000 decks and six rendered routes, exact accumulators, no revisits, keyboard, durable undo, bilingual review, v18 and Android locking. Financial Math passed exact cents and half-up rounding on 3,000 decks and ten rendered problems, decimal recovery, Vietnamese at 200%, v18 and Android locking. Mirror Image passed 3,000 exact decks and ten rendered reflections, four axes, 60 sampled painted marks, keyboard grade recovery, Vietnamese at 200%, v18 and Android locking. Paper Folding passed independent forward simulation on 3,000 decks and eight rendered sheets, keyboard, rapid mark recovery, reduced-motion Vietnamese at 200%, v18 and Android locking. Tangram passed independent geometric checks on 3,000 decks and five actual silhouettes, exact coverage and rejection, recovered placement preview, Vietnamese at 200%, v18 and Android locking. Shape Assembly passed 3,000 independent geometry checks and six rendered mosaics, including valid colors, dot counts, rotations, overlap rejection, exact recovery, Vietnamese at 200%, v18 and Android locking. Perspective Match passed exact ray checks on 3,000 decks and ten rendered models, all five directions, keyboard, recovered rotation and inspection mode, Vietnamese at 200%, v18 and Android locking. 3D Rotation passed an independent signed-coordinate search on 3,000 decks and ten rendered models, true quaternion symmetry and tolerance, exact drag and undo recovery, Vietnamese at 200%, v18 and Android locking. Shadow Match passed an independent ray oracle on 3,000 decks and ten rendered boards in seven light directions, keyboard choice, recovered height diagram, Vietnamese at 200%, v18 and Android locking. Block Construction passed independent voxel-congruence and ray-visibility oracles on 3,000 decks, supported layer editing, every quarter-turn and placement of the target, nine rendered rebuilds, keyboard placement, recovered build and view, Vietnamese at 200%, v18 and Android locking. Maze Navigation passed an independent graph oracle on 3,000 decks covering two-sided walls, connectivity, loop counts, the farthest exit and exact shortest routes, plus description-only exploration in Chrome, keyboard movement, recovered position, Vietnamese at 200%, v18 and Android locking. Object Orientation passed an independent frame-rotation oracle on 3,000 decks covering exact directions, distinct landmarks, balanced answers and no repeated answer, plus eleven description-solved Chrome maps after two turns, keyboard choice, recovered review, Vietnamese at 200%, v18 and Android locking. Spatial Grid passed an independent brute-force oracle on 3,000 decks covering one arrangement per puzzle and no redundant clue, plus six Chrome clue lists solved from their rendered text, keyboard placement, recovered partial arrangement, Vietnamese at 200%, v18 and Android locking. Shape Transformation passed an independent matrix oracle on 3,000 decks covering asymmetric start shapes, one exact match among distinct options and balanced answer positions, plus twelve announced Chrome puzzles, keyboard choice, recovered review, Vietnamese at 200%, v18 and Android locking. Isometric Builder passed an independent enumeration oracle on 3,000 decks proving that every set of views fits exactly one model, plus six brute-forced Chrome builds, keyboard placement, recovered build, Vietnamese at 200%, v18 and Android locking. All 15 Spatial mechanics are implemented. Color Rush passed balance and run-length checks on 3,000 decks, exact window enforcement and response timing on the shared timed choice run, sixty timed Chrome tokens with a timeout, a deliberate miss, a mid-block reload and keyboard answers, Vietnamese at 200%, v18 and Android locking. Rapid Sorting passed an independent predicate oracle on 3,000 decks covering balanced bins, run limits and no repeated number, plus fifty-four timed Chrome items with a timeout, a deliberate miss, a mid-block reload and keyboard answers, Vietnamese at 200%, v18 and Android locking. Symbol Sprint passed an independent matrix oracle on 3,000 decks covering exact matches, distinct target families, near-miss distractors and balanced trials, plus fifty-four timed Chrome items with a timeout, a deliberate miss, a mid-block reload and keyboard answers, Vietnamese at 200%, v18 and Android locking. Flash Compare passed an independent attribute oracle on 3,000 decks covering balanced pairs, exactly the tier's number of differences and every attribute varied, plus fifty-four timed Chrome pairs with early exposure, a timeout, a deliberate miss, a mid-block reload and keyboard answers, Vietnamese at 200%, v18 and Android locking. Speed Decision passed an independent truth-table oracle on 3,000 decks covering every rule shape at each depth, both answers available and balanced decisions, plus fifty-four timed Chrome items answered by parsing the announced questions, a timeout, a deliberate miss, a mid-block reload and keyboard answers, Vietnamese at 200%, v18 and Android locking. Number Rush passed independent prime, square and multiple predicates on 3,000 decks proving exactly one fitting number per field with balanced positions, plus forty-eight timed Chrome fields with a timeout, a deliberate miss, a mid-block reload and keyboard answers, Vietnamese at 200%, v18 and Android locking. Direction Rush passed an independent cue oracle on 3,000 decks covering balanced directions and exactly half conflicting items, plus sixty timed Chrome arrows with a timeout, a deliberate miss, a mid-block reload and keyboard answers, Vietnamese at 200%, v18 and Android locking. Reflex Switch passed an independent current-mapping oracle on 3,000 decks covering the exact number of switches per block, balanced keys and many items where the rules disagree, plus sixty timed Chrome numbers with a timeout, a deliberate miss, a mid-block reload and keyboard answers, Vietnamese at 200%, v18 and Android locking. All 10 Processing Speed mechanics are implemented. Color Pattern passed an independent period oracle on 3,000 decks proving one completion per row within the stated grammar and every hidden position, plus twelve announced Chrome rows, keyboard choice, recovered review, Vietnamese at 200%, v18 and Android locking. Rhythm Pattern passed an independent period oracle on 3,000 decks proving one completing measure per row and every hidden position, plus twelve announced Chrome rows, keyboard choice, recovered review, Vietnamese at 200%, v18 and Android locking. Tapped reproduction with a timing tolerance and audio playback remain open for PAT04. Symmetry passed an independent reflection oracle on 3,000 decks covering every axis, distinct options and exactly one completing choice, plus twelve announced Chrome figures, keyboard choice, recovered review, Vietnamese at 200%, v18 and Android locking. Pattern Completion passed an independent two-way period oracle on 3,000 decks proving one fitting patch per wallpaper and every gap position, plus twelve announced Chrome wallpapers, keyboard choice, recovered review, Vietnamese at 200%, v18 and Android locking. Mosaic Match passed an independent corner-geometry oracle on 3,000 decks covering every orientation, distinct targets and exact mirror goals, plus six Chrome mirror rebuilds, keyboard turns, recovered build, Vietnamese at 200%, v18 and Android locking. Fractal Pattern passed an independent base-k digit oracle on 3,000 decks covering every shown step, the empty-cell rule and exactly one matching option, plus twelve announced Chrome patterns, keyboard choice, recovered review, Vietnamese at 200%, v18 and Android locking. Tile Pattern passed an independent neighbour-edge oracle on 3,000 decks covering consistent edges throughout each floor, exactly one fitting tile and every gap position, plus twelve announced Chrome floors, keyboard choice, recovered review, Vietnamese at 200%, v18 and Android locking. Visual Analogy passed an independent matrix oracle on 3,000 decks proving a single relation from A to B, the tier's allowed relations, the colour rule and exactly one matching option, plus twelve announced Chrome analogies, keyboard choice, recovered review, Vietnamese at 200%, v18 and Android locking. Grid Transformation passed an independent row-list oracle on 3,000 decks proving that the examples determine the answer, every operator is used, and exactly one option matches, plus ten Chrome puzzles solved by enumerating consistent rules, keyboard choice, recovered review, Vietnamese at 200%, v18 and Android locking. Hidden Rule passed an independent grammar oracle on 3,000 decks proving every consistent rule accepts exactly the answer and rejects every other choice, plus twelve Chrome rounds solved by enumerating rules, keyboard choice, recovered review, Vietnamese at 200%, v18 and Android locking. Pattern Sorting passed an independent partition oracle on 3,000 decks proving one evenly splitting feature per set, plus label-free grading, six Chrome sets sorted by tapping, keyboard taps, recovered partial grouping, Vietnamese at 200%, v18 and Android locking. Sequence Evolution passed an independent shown-step oracle on 3,000 decks proving the three steps fix every move and colour cycle, no shared slots and exactly one matching option, plus twelve announced Chrome sequences, keyboard choice, recovered review, Vietnamese at 200%, v18 and Android locking. Multi-Attribute Pattern passed an independent period oracle on 3,000 decks proving each feature is fixed by the visible cards, every hidden position in Advanced and exactly one fitting option, plus twelve announced Chrome rows, keyboard choice, recovered review, Vietnamese at 200%, v18 and Android locking. All 15 Pattern mechanics are implemented. Pipe Connect passed an independent rotation solver on 3,000 decks proving every scrambled board can be joined into one network by turns alone, plus oracle grading of any valid network, five Chrome boards solved by backtracking, keyboard turns, recovered board, Vietnamese at 200%, v18 and Android locking. Flow Network passed an independent path checker on 3,000 decks proving each board's known solution valid and its ends distinct and apart, plus tap rules that keep paths from crossing, five Chrome boards solved by an independent search, keyboard taps, recovered paths, Vietnamese at 200%, v18 and Android locking. Sokoban passed a deadlock-aware push solver on 1,600 seeded decks and an independent step solver on a sample, plus replayed solutions, three Chrome levels solved by search with keys and buttons, recovered position, Vietnamese at 200%, v18 and Android locking. Unblock passed a bitmask shortest-path solver on 1,600 seeded decks with an independent board-string solver agreeing on a sample, plus replayed solutions, three Chrome boards solved in the fewest slides with chips, keys and buttons, recovered board, Vietnamese at 200%, v18 and Android locking. Resource Planner passed an independent brute-force feasibility check on 3,000 decks, confirming every board solvable and the hasty plan failing above Starter, plus oracle grading of any valid plan, five Chrome plans found by backtracking, a keyboard tap, recovered plan, Vietnamese at 200%, v18 and Android locking. Route Optimizer passed an independent enumeration of every simple route on 3,000 decks, confirming the exact optimum, the checkpoint rule and the greedy trap in Standard, plus five Chrome maps solved by enumeration, a keyboard tap, recovered route, Vietnamese at 200%, v18 and Android locking. Bridge Builder passed an independent backtracking solver on 3,000 decks, confirming every map solvable with matching lines of sight and no crossings, plus oracle grading, five Chrome maps solved by backtracking, a keyboard tap, recovered map, Vietnamese at 200%, v18 and Android locking. Circuit Puzzle passed an independent integer truth-table oracle on 3,000 decks, confirming a working setting, no trivial all-off or all-on answer, gate ordering and simulation agreement, plus six Chrome circuits solved by full simulation, a keyboard flip, recovered settings, Vietnamese at 200%, v18 and Android locking. Sliding Puzzle passed inversion-parity and independent cycle-parity checks on 3,000 decks, with breadth-first optimal solutions within the scramble bound on a 3×3 sample, plus two Chrome 4×4 puzzles solved optimally by IDA*, a keyboard tap, recovered board, Vietnamese at 200%, v18 and Android locking. Traffic Control passed an independent simulation of every phase plan on 3,000 decks, confirming each crossing clearable by a small share of plans with only safe phases, plus three Chrome crossings cleared by exhaustive simulation, a keyboard step, recovered steps, Vietnamese at 200%, v18 and Android locking. Gear Puzzle passed an independent mesh-by-mesh ratio and direction check over every setting of 3,000 decks, confirming reachable, non-trivial targets met by at most one setting in ten, plus five Chrome trains solved by exact-fraction search, a keyboard tap, recovered train, Vietnamese at 200%, v18 and Android locking. Chain Reaction passed an independent grid-walking chain simulation over every arrangement of 3,000 decks, confirming boards start broken and can be completed, plus five Chrome boards solved by full simulation, a keyboard turn, recovered arrows, Vietnamese at 200%, v18 and Android locking. Limited Moves passed GF(2) fewest-press solutions on 3,000 decks, confirmed by pressing them and by brute force on 3×3 and 4×4 samples, plus three Chrome 5×5 boards solved within zero-slack budgets by an independent solver, a keyboard press, recovered board, Vietnamese at 200%, v18 and Android locking. All 15 Problem Solving mechanics are implemented. Split Attention passed an independent answer oracle on 3,000 decks, confirming balanced answers, distinct targets and cross-zone lures, plus forty-eight timed Chrome items with a timeout, a deliberate miss, keyboard answers, mid-block recovery, Vietnamese at 200%, v18 and Android locking. Air Traffic passed an independent timeline-based conflict check over every hold plan of 3,000 decks, confirming conflicting starts, safe plans and the half-plan cap, plus three Chrome skies cleared by tick-by-tick simulation, a keyboard tap, recovered holds, Vietnamese at 200%, v18 and Android locking. Train Dispatcher passed an independent fewest-flip search and switch-path check on 3,000 decks, confirming exact budgets and colour capacity, plus two Chrome yards cleared within zero-slack budgets, a keyboard dispatch, a recovered wrong dispatch, Vietnamese at 200%, v18 and Android locking. Kitchen Manager passed an independent queue check over every plan of 3,000 decks, confirming feasible services, late single-station plans and the quarter-plan cap, plus three Chrome services found by exhaustive search, a keyboard tap, recovered plan, Vietnamese at 200%, v18 and Android locking. Dual Arithmetic passed independent running totals on 3,000 decks, confirming one right choice per step, balanced turns, bounded totals and the cross-stream lure, plus forty-two timed Chrome steps with a timeout, a deliberate miss, keyboard answers, mid-block recovery, Vietnamese at 200%, v18 and Android locking. Signal Manager passed an independent priority scan on 3,000 decks, confirming balanced winners, distinct lit signals and competing signals on harder tiers, plus forty-eight timed Chrome sets with a timeout, a deliberate miss, keyboard answers, mid-block recovery, Vietnamese at 200%, v18 and Android locking. Memory & Reaction passed an independent symbol memory on 3,000 decks, confirming recall targets, lags, distinct group symbols and balanced arrows, plus a run test proving separate reaction and recall tallies, sixty timed Chrome items with a timeout, a deliberate recall miss, keyboard answers, mid-block recovery, Vietnamese at 200%, v18 and Android locking. Control Center passed an independent breadth-first search over reachable loads and a tick-by-tick plan check on 3,000 decks, confirming every shift survivable and round-robin plans overloading, plus two Chrome shifts kept running by independent search, a keyboard service, a recovered overload, Vietnamese at 200%, v18 and Android locking. All 10 Multitasking mechanics are implemented. Synonym Match passed content checks (disjoint, precomposed groups) and 3,000 decks per language with exactly one same-meaning choice, plus twelve Chrome words answered from the content file, keyboard choice, recovery, Vietnamese practice at 200%, v18 and Android locking. Its authored content awaits native-speaker review. Antonym Match passed content checks and 3,000 decks per language with exactly one opposite choice, plus twelve Chrome words answered from the content file, keyboard choice, recovery, Vietnamese practice at 200%, v18 and Android locking. Its authored content awaits native-speaker review. Word Association passed content checks and 3,000 decks per language with exactly one stated answer among same-relation choices, plus twelve Chrome relations answered from the content file, keyboard choice, recovery, Vietnamese practice at 200%, v18 and Android locking. Its authored content awaits native-speaker review. Sentence Order passed content checks and 3,000 decks per language that always start out of order, plus acceptance of alternative orders, ten Chrome sentences rebuilt from the content file, a keyboard tap, recovery, Vietnamese practice at 200%, v18 and Android locking. Its authored content awaits native-speaker review. Missing Word passed content checks and 3,000 decks per language offering each answer once with only its own distractors, plus twelve Chrome gaps answered from the content file, keyboard choice, recovery, Vietnamese practice at 200%, v18 and Android locking. Its authored content awaits native-speaker review. Reading Sprint passed content checks with every answer stated in its passage and 3,000 decks per language offering each answer once, plus ten Chrome questions answered from the content file, keyboard choice, recovery, Vietnamese practice at 200%, v18 and Android locking. Its authored content awaits native-speaker review. Reading Comprehension passed content checks with every answer backed by quoted evidence and 3,000 decks per language, plus ten Chrome questions, keyboard choice, recovery, Vietnamese practice at 200%, v18 and Android locking. Its authored content awaits native-speaker review. Vocabulary Recall passed content checks and 3,000 decks per language offering each word once, plus twelve Chrome definitions, keyboard choice, recovery, Vietnamese practice at 200%, v18 and Android locking. Its authored content awaits native-speaker review. Spelling Challenge passed content checks and 3,000 decks per language offering each correct spelling once, plus twelve Chrome items, keyboard choice, recovery, Vietnamese practice at 200%, v18 and Android locking. Its authored content awaits native-speaker review. Grammar Fix passed content checks and 3,000 decks per language offering each answer once, plus twelve Chrome items, keyboard choice, recovery, Vietnamese practice at 200%, v18 and Android locking. Its authored content awaits native-speaker review. Word Categories passed content checks and 3,000 decks per language offering each answer once, plus twelve Chrome items, keyboard choice, recovery, Vietnamese practice at 200%, v18 and Android locking. Its authored content awaits native-speaker review. Verbal Analogy passed content checks and 3,000 decks per language offering each answer once, plus twelve Chrome items, keyboard choice, recovery, Vietnamese practice at 200%, v18 and Android locking. Its authored content awaits native-speaker review. Context Clues passed content checks and 3,000 decks per language offering each answer once, plus twelve Chrome items, keyboard choice, recovery, Vietnamese practice at 200%, v18 and Android locking. Its authored content awaits native-speaker review. All 155 catalog games are implemented; production acceptance still requires native-speaker review of the Language content, compatible modes and signed access. Windows/Web keep the free edition. [Required catalog](../COGNIVIA_MASTER_PROMPT.md#10-complete-game-catalog--155-required-games) · [Reference review matrix](REFERENCE_ACCEPTANCE.md)

The native v17 archive, both actual history files and recovered Android Insights agree on 432,277 ms from ten measured sessions among 23 completions. On the same QA profile, pass `--expected-active-ms 432277` to the history harness before creating new scored runs. Chrome independently verified both Dual Task modes. The Windows transfer passed at the Word Builder build. Later reruns reached the native picker and then lost foreground focus. [Latest verification](QA_REPORT.md) · [Shared write finding](PRODUCTION_AUDIT.md#aud-043)

## Reproduce verified checks

```powershell
flutter analyze --no-pub lib test tools
python tools/asset_pipeline/validate_assets.py
flutter test --no-pub --coverage --reporter expanded
dart build cli -t tools/qa/interrupted_progress_restore.dart -o build/interrupted-restore
& build/interrupted-restore/bundle/bin/interrupted_progress_restore.exe
dart run tools/validation/replay_memory_grid.dart 1 starter
dart run tools/validation/replay_logic_grid.dart 23 advanced
dart run tools/validation/replay_color_conflict.dart 81 starter
dart run tools/validation/replay_quick_addition.dart 85 advanced
dart run tools/validation/replay_mental_rotation.dart 23 starter
dart run tools/validation/replay_reaction_tap.dart 25 starter
dart run tools/validation/replay_word_builder.dart 7 vietnamese starter
dart run tools/validation/replay_water_sort.dart 12 starter
dart run tools/validation/replay_pattern_matrix.dart 37 advanced
dart run tools/validation/replay_dual_task.dart 79 standard
flutter build apk --release --no-pub --target-platform android-arm64,android-x64
adb -s emulator-5558 install -r build/app/outputs/flutter-apk/app-release.apk
python tools/qa/android_smoke.py --emulator emulator-5558
python tools/qa/android_smoke.py --emulator emulator-5558 --observe-active-time
python tools/qa/logic_grid_smoke.py --emulator emulator-5558 --guided
python tools/qa/logic_grid_smoke.py --emulator emulator-5558 --observe-active-time
python tools/qa/color_conflict_smoke.py --emulator emulator-5558
python tools/qa/quick_addition_smoke.py --emulator emulator-5558
python tools/qa/quick_addition_smoke.py --emulator emulator-5558 --observe-active-time
python tools/qa/quick_addition_smoke.py --emulator emulator-5558 --assessment
python tools/qa/mental_rotation_smoke.py --emulator emulator-5558
python tools/qa/reaction_tap_smoke.py --emulator emulator-5558
python tools/qa/word_builder_smoke.py --emulator emulator-5558
python tools/qa/water_sort_smoke.py --emulator emulator-5558
python tools/qa/pattern_matrix_smoke.py --emulator emulator-5558
python tools/qa/dual_task_smoke.py --emulator emulator-5558
python tools/qa/game_library_smoke.py --emulator emulator-5558
python tools/qa/settings_smoke.py --emulator emulator-5558
python tools/qa/feedback_audio_smoke.py --emulator emulator-5558
python tools/qa/history_smoke.py --emulator emulator-5558 --export
python tools/qa/history_smoke.py --emulator emulator-5558 --observe-trends
python tools/qa/primary_navigation_smoke.py --emulator emulator-5558
python tools/qa/primary_navigation_smoke.py --emulator emulator-5558 --require-active-time
python tools/qa/training_setup_smoke.py --emulator emulator-5558
python tools/qa/training_reminder_smoke.py --emulator emulator-5558
python tools/qa/garden_smoke.py --backup --emulator emulator-5558
python tools/qa/journey_smoke.py --emulator emulator-5558
python tools/qa/daily_training_smoke.py --emulator emulator-5558
python tools/qa/probe_native_billing.py --emulator emulator-5558
python tools/qa/android_backup_smoke.py --emulator emulator-5558 --require-completed MEM01 LOG01 ATT02 MAT01 SPA01 SPD01 LAN01 PRB02 PAT01 MUL01
python tools/qa/android_backup_smoke.py --emulator emulator-5558 --require-completed MEM01 LOG01 --require-progression
python tools/qa/android_backup_smoke.py --emulator emulator-5558 --require-assessment
python tools/qa/android_backup_smoke.py --emulator emulator-5558 --require-active-time
python tools/qa/android_backup_smoke.py --emulator emulator-5558 --require-completed MEM01 MAT01 --require-active-time --require-addition-time --require-assessment
python tools/qa/android_backup_smoke.py --emulator emulator-5558 --require-completed MEM01 MAT01 LOG01 --require-active-time --require-addition-time --require-logic-time --require-assessment
python tools/qa/android_backup_smoke.py --emulator emulator-5558 --require-completed MEM01 MAT01 LOG01 ATT02 --require-active-time --require-addition-time --require-logic-time --require-color-time --require-assessment
python tools/qa/android_backup_smoke.py --emulator emulator-5558 --require-completed MEM01 MAT01 LOG01 ATT02 SPA01 --require-active-time --require-addition-time --require-logic-time --require-color-time --require-rotation-time --require-assessment
python tools/qa/android_backup_smoke.py --emulator emulator-5558 --require-completed MEM01 MAT01 LOG01 ATT02 SPA01 SPD01 --require-active-time --require-addition-time --require-logic-time --require-color-time --require-rotation-time --require-reaction-time --require-assessment
python tools/qa/android_backup_smoke.py --emulator emulator-5558 --require-completed MEM01 MAT01 LOG01 ATT02 SPA01 SPD01 LAN01 --require-active-time --require-addition-time --require-logic-time --require-color-time --require-rotation-time --require-reaction-time --require-word-time --require-assessment
python tools/qa/android_backup_smoke.py --emulator emulator-5558 --require-completed MEM01 MAT01 LOG01 ATT02 SPA01 SPD01 LAN01 PRB02 --require-active-time --require-addition-time --require-logic-time --require-color-time --require-rotation-time --require-reaction-time --require-word-time --require-water-time --require-assessment
python tools/qa/android_backup_smoke.py --emulator emulator-5558 --require-completed PAT01 --require-pattern-time --require-assessment
python tools/qa/android_backup_smoke.py --emulator emulator-5558 --require-completed MEM01 MAT01 LOG01 ATT02 SPA01 SPD01 LAN01 PRB02 PAT01 MUL01 --require-active-time --require-addition-time --require-logic-time --require-color-time --require-rotation-time --require-reaction-time --require-word-time --require-water-time --require-pattern-time --require-dual-time --require-assessment
python tools/build_web.py
python tools/qa/sequence_recall_smoke.py
python tools/qa/card_match_smoke.py
python tools/qa/number_sequence_smoke.py
python tools/qa/odd_one_out_smoke.py
python tools/qa/mini_sudoku_smoke.py
python tools/qa/focus_target_smoke.py
python tools/qa/visual_search_smoke.py
python tools/qa/quick_subtraction_smoke.py
python tools/qa/multiplication_rush_smoke.py
python tools/qa/cube_counting_smoke.py
python tools/qa/quick_match_smoke.py
python tools/qa/tower_hanoi_smoke.py
python tools/qa/shape_sequence_smoke.py
python tools/qa/shape_sequence_smoke.py --emulator emulator-5558
python tools/qa/task_switching_smoke.py
python tools/qa/task_switching_smoke.py --emulator emulator-5558
python tools/qa/anagram_smoke.py
python tools/qa/anagram_smoke.py --emulator emulator-5558
flutter build web --debug --no-pub --no-web-resources-cdn --target tools/qa/memory_game_preview.dart --output build/qa-memory-preview-web
python tools/qa/object_recall_smoke.py --build build/qa-memory-preview-web
python tools/qa/object_recall_smoke.py --emulator emulator-5558
python tools/qa/number_recall_smoke.py
python tools/qa/number_recall_smoke.py --emulator emulator-5558
python tools/qa/color_recall_smoke.py
python tools/qa/color_recall_smoke.py --emulator emulator-5558
python tools/qa/face_name_smoke.py
python tools/qa/face_name_smoke.py --emulator emulator-5558
python tools/qa/sound_memory_smoke.py
python tools/qa/sound_memory_smoke.py --emulator emulator-5558
python tools/qa/memory_path_smoke.py
python tools/qa/memory_path_smoke.py --emulator emulator-5558
python tools/qa/hidden_objects_smoke.py
python tools/qa/hidden_objects_smoke.py --emulator emulator-5558
python tools/qa/flash_memory_smoke.py
python tools/qa/flash_memory_smoke.py --emulator emulator-5558
python tools/qa/reverse_sequence_smoke.py
python tools/qa/reverse_sequence_smoke.py --emulator emulator-5558
python tools/qa/symbol_recall_smoke.py
python tools/qa/symbol_recall_smoke.py --emulator emulator-5558
python tools/qa/story_recall_smoke.py
python tools/qa/story_recall_smoke.py --emulator emulator-5558
python tools/qa/word_recall_smoke.py
python tools/qa/word_recall_smoke.py --emulator emulator-5558
python tools/qa/dual_memory_smoke.py
python tools/qa/dual_memory_smoke.py --emulator emulator-5558
python tools/qa/visual_snapshot_smoke.py
python tools/qa/visual_snapshot_smoke.py --emulator emulator-5558
python tools/qa/location_recall_smoke.py
python tools/qa/location_recall_smoke.py --emulator emulator-5558
python tools/qa/memory_matrix_smoke.py
python tools/qa/memory_matrix_smoke.py --emulator emulator-5558
python tools/qa/n_back_smoke.py
python tools/qa/n_back_smoke.py --emulator emulator-5558
flutter build web --debug --no-pub --no-web-resources-cdn --target tools/qa/logic_game_preview.dart --output build/qa-logic-preview-web
python tools/qa/symbol_sequence_smoke.py
python tools/qa/symbol_sequence_smoke.py --emulator emulator-5558
python tools/qa/truth_lies_smoke.py
python tools/qa/truth_lies_smoke.py --emulator emulator-5558
python tools/qa/constraint_puzzle_smoke.py
python tools/qa/constraint_puzzle_smoke.py --emulator emulator-5558
python tools/qa/code_breaker_smoke.py
python tools/qa/code_breaker_smoke.py --emulator emulator-5558
python tools/qa/balance_logic_smoke.py
python tools/qa/balance_logic_smoke.py --emulator emulator-5558
python tools/qa/order_puzzle_smoke.py
python tools/qa/order_puzzle_smoke.py --emulator emulator-5558
python tools/qa/deduction_cards_smoke.py
python tools/qa/deduction_cards_smoke.py --emulator emulator-5558
python tools/qa/boolean_challenge_smoke.py
python tools/qa/boolean_challenge_smoke.py --emulator emulator-5558
python tools/qa/logic_gates_smoke.py
python tools/qa/logic_gates_smoke.py --emulator emulator-5558
python tools/qa/set_theory_smoke.py
python tools/qa/set_theory_smoke.py --emulator emulator-5558
python tools/qa/shape_deduction_smoke.py
python tools/qa/shape_deduction_smoke.py --emulator emulator-5558
python tools/qa/river_crossing_smoke.py
python tools/qa/river_crossing_smoke.py --emulator emulator-5558
python tools/qa/knights_tour_smoke.py
python tools/qa/knights_tour_smoke.py --emulator emulator-5558
python tools/qa/domino_logic_smoke.py
python tools/qa/domino_logic_smoke.py --emulator emulator-5558
python tools/qa/rule_discovery_smoke.py
python tools/qa/rule_discovery_smoke.py --emulator emulator-5558
python tools/qa/detective_logic_smoke.py
python tools/qa/detective_logic_smoke.py --emulator emulator-5558
flutter build web --debug --no-pub --no-web-resources-cdn --target tools/qa/attention_game_preview.dart --output build/qa-attention-preview-web
python tools/qa/moving_target_smoke.py
python tools/qa/moving_target_smoke.py --emulator emulator-5558
python tools/qa/difference_hunt_smoke.py
python tools/qa/difference_hunt_smoke.py --emulator emulator-5558
python tools/qa/symbol_scanner_smoke.py
python tools/qa/symbol_scanner_smoke.py --emulator emulator-5558
python tools/qa/focus_shift_smoke.py
python tools/qa/focus_shift_smoke.py --emulator emulator-5558
flutter build apk --debug --no-pub --target-platform android-x64 --target tools/qa/memory_game_preview.dart --dart-define=QA_MEMORY_GAME=MEM08
adb -s emulator-5558 install -r build/app/outputs/flutter-apk/app-debug.apk
python tools/qa/sound_memory_smoke.py --emulator emulator-5558 --android-audio
adb -s emulator-5558 install -r build/app/outputs/flutter-apk/app-release.apk
python tools/qa/web_smoke.py
python tools/qa/web_smoke.py --browser msedge
python -m playwright install firefox
python tools/qa/web_smoke.py --browser firefox
python tools/qa/web_offline_smoke.py
python tools/qa/web_offline_smoke.py --browser msedge
python tools/qa/web_offline_smoke.py --browser firefox
python tools/qa/logic_grid_smoke.py
python tools/qa/logic_grid_smoke.py --observe-active-time
python tools/qa/color_conflict_smoke.py
python tools/qa/quick_addition_smoke.py
python tools/qa/quick_addition_smoke.py --observe-active-time
python tools/qa/addition_assessment_smoke.py
python tools/qa/mental_rotation_smoke.py
python tools/qa/mental_rotation_smoke.py --observe-active-time
python tools/qa/reaction_tap_smoke.py
python tools/qa/reaction_tap_smoke.py --observe-active-time
python tools/qa/word_builder_smoke.py
python tools/qa/word_builder_smoke.py --observe-active-time
python tools/qa/water_sort_smoke.py
python tools/qa/water_sort_smoke.py --observe-active-time
python tools/qa/pattern_matrix_smoke.py
python tools/qa/pattern_matrix_smoke.py --observe-active-time
python tools/qa/dual_task_smoke.py
python tools/qa/recovered_latency_smoke.py
python tools/qa/game_library_smoke.py
python tools/qa/settings_smoke.py
python tools/qa/memory_adaptive_smoke.py
python tools/qa/quick_addition_adaptive_smoke.py
python tools/qa/feedback_audio_smoke.py
python tools/qa/history_smoke.py
python tools/qa/history_smoke.py --observe-trends
python tools/qa/local_reset_smoke.py
python tools/qa/primary_navigation_smoke.py
python tools/qa/training_time_smoke.py
python tools/qa/training_setup_smoke.py
python tools/qa/training_reminder_smoke.py
python tools/qa/garden_smoke.py --backup
python tools/qa/journey_smoke.py
python tools/qa/daily_training_smoke.py
python tools/qa/web_performance.py
flutter build windows --release --no-pub
```

Chromium smoke needs Chrome and Python Playwright 1.64.0. Art regeneration needs Pillow. The Android gameplay and reminder harnesses toggle networking on the selected emulator and restore it afterward. Run the reminder harness on an English API 35 QA emulator with reminders off and unused notification permission. It observes the real inexact alarm for up to four minutes. The Memory Grid harness expects no unfinished session. For the backup harness, complete a session first and choose Downloads as the system picker location. Captures go to `build/audit-evidence/` by default. Windows passed the following end-to-end transfer in an isolated data folder. Further DPI settings, screen readers and iOS verification remain open.

The Windows UI harness uses English dialog labels and coordinate input at 100% Windows scaling. It briefly needs a foreground QA window. Pillow captures only the Cognivia window. The Chrome fixture is a real completed game, with the generated backup retained under the ignored build directory.

```powershell
python tools/build_web.py
python tools/qa/training_time_smoke.py --backup-output build/active-time-windows-transfer.json
python tools/qa/history_smoke.py --partition-fixture build/active-time-windows-transfer.json
flutter build windows --release --no-pub
python tools/qa/windows_history_smoke.py --exe build/windows/x64/runner/Release/cognivia.exe --fixture build/active-time-windows-transfer.json
```

Run the Windows adapter verification in a disposable checkout so the probe build uses its own executable. Use a Windows host with the English file-dialog titles. The automation creates a private desktop and a separate temporary data directory.

```powershell
flutter pub get --offline
flutter build windows --release --no-pub --target tools/qa/windows_picker_probe.dart
python tools/qa/windows_picker_probe.py --exe build/windows/x64/runner/Release/cognivia.exe
```

## Release blockers still open

- Catalog and modes are incomplete. All 25 required free games play. Thirty-seven verified premium mechanics await release access. Gameplay implementation remains for 93 premium games.
- Twenty-five games passed backup and recovery on Web. Migration to schema v14, scoped backups through v18, confirmed user reset and Chrome offline relaunch passed. Broader browser and physical-device coverage remain open.
- Subscription products, sandbox accounts, owner-approved identifiers, production signing, trademark/legal materials, and store submissions remain external release steps. The Android store bundle path passed with a disposable certificate. Local QA APKs use the debug certificate and a `-qa` version. [Signing instructions](ANDROID_SIGNING.md)
- Native-speaker review of the round 7 content and interface translations in 21 new languages (AUD-020).
- Physical device audio, screen readers, input timing, frame profiles, native-speaker review, end-to-end progression and garden verification, and the production coverage matrix are pending.
