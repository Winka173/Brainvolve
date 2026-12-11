# Game framework

The ten playable references share a typed catalog. Each entry defines its stable game ID, primary and secondary skill tags, free access, generator and scoring versions, accepted input types, cue types, practice support and availability of untimed scoring. The home controls, Games screen and scoped backup titles read the same definitions. Backup decoding separately validates every game payload and the catalog test checks that its scope matches. [Definitions](../lib/games/framework/game_definition.dart) · [Localized labels](../lib/l10n/game_copy.dart) · [Consistency test](../test/game_catalog_test.dart)

| Game | Primary skill | Free Play | Separate practice | Untimed scoring | Daily Training v1 |
| --- | --- | --- | --- | --- | --- |
| MEM01 Memory Grid | Memory | Yes | Yes | Yes | Eligible |
| LOG01 Logic Grid | Logic | Yes | Yes, two staged clues and an independent solve | Yes | Eligible |
| ATT02 Color Conflict | Attention | Yes | Yes | Yes | Eligible |
| MAT01 Quick Addition | Math | Yes | Yes | Yes | Eligible |
| SPA01 Mental Rotation | Spatial reasoning | Yes | Yes | Yes | Eligible |
| SPD01 Reaction Tap | Processing speed | Yes | Yes, untimed | Timed outcomes only | Requires timed scoring |
| LAN01 Word Builder | Language | Yes | Yes | Yes | Eligible |
| PRB02 Water Sort | Problem solving | Yes | Yes | Yes | Eligible |
| PAT01 Pattern Matrix | Pattern recognition | Yes | Yes | Yes | Eligible |
| MUL01 Dual Task | Multitasking | Yes | Yes | Yes | Eligible |

All 155 games also declare a timed scored pace and authored content where they apply. Those capabilities drive the 16-mode compatibility matrix. [Mode matrix](MODE_MATRIX.md)

The game library searches by localized title, primary skill or stable ID. Its filters reflect the matrix above. Vietnamese search accepts forms without diacritics, while Word Builder uses its separate language-specific answer validation. [Library](../lib/features/library/game_library_screen.dart)

Each reference has its own immutable puzzle or cue data, typed results and independently versioned rules. The game screens inject typed storage interfaces. The SQLite layer applies transactional updates, validates saved snapshots and rejects stale writes. Generated boards and replay tools run without Flutter widgets. Timed games manage monotonic windows and pause behavior within their own mechanics. [Game registry](GAME_REGISTRY.md) · [Storage](STORAGE_AND_MIGRATIONS.md)

Daily Training v1 consumes eligible self-paced references through their saved checkpoints. Assessment v1 is available for MAT01 Quick Addition with a dedicated store, fixed Starter conditions and delayed scoring. All ten game screens share serialized checkpoint actions and typed recovery states. Pattern Matrix and Dual Task also share exact action retry and the localized recovery notice. The full lifecycle contract, reusable tutorial and feedback components, duration and difficulty metadata, content and asset references, shared result aggregation, wider assessment coverage and 12 other modes remain open. [Daily Training](DAILY_TRAINING.md) · [Assessment scoring](SCORING_MODEL.md#arithmetic-assessment) · [Reference acceptance](REFERENCE_ACCEPTANCE.md)

New Memory Grid sessions in Free Play and Daily Training use a reusable monotonic clock for board preview and recall. The clock is independent of the game exposure and scoring clocks. Pause and answer checkpoints save the accumulated total alongside the existing session. Older sessions retain unknown coverage. [Clock](../lib/games/framework/active_training_clock.dart) · [Storage contract](STORAGE_AND_MIGRATIONS.md#active-training-time)

Quick Addition uses the same clock for ordinary scored questions from Free Play and Daily Training. The generic reference snapshot keeps the measured time with the previous answers. The arithmetic assessment uses its separate storage contract. [Quick Addition lifecycle test](../test/quick_addition_screen_test.dart) · [Protocol](SCORING_MODEL.md#arithmetic-assessment)

Logic Grid uses the clock for scored clue work and assignment edits. An incorrect check stops the clock until a correction selector opens. The draft or grade carries the same active time when reopened. Guided practice stays outside scored time. [Logic Grid lifecycle test](../test/logic_grid_screen_test.dart)

Color Conflict measures visible prompt time with the same clock in both speed modes. The separate response clock retains its own freeze, deadline and eligibility rules. [Color Conflict lifecycle tests](../test/color_conflict_screen_test.dart)

Mental Rotation measures the time while the reference and answer shapes are available. The clock stops on selection or pause and restarts when another puzzle is available. Practice, rotation feedback and paused or background intervals are outside the measured total. [Mental Rotation lifecycle tests](../test/mental_rotation_screen_test.dart)

Reaction Tap measures an armed trial while the player suppresses early input and waits for the signal, then responds. Pause checkpoints preserve the time already spent in an interrupted trial. The trial re-arms with a new wait, and only valid responses enter the latency median. Time spent between trials and in feedback is excluded. [Reaction Tap lifecycle tests](../test/reaction_tap_screen_test.dart)

Word Builder measures time while the scored tray is available for composition. It saves the total with each accepted word and on pause. Review, background and SQLite save time are excluded. An inline hint leaves the tray playable and the clock running. English and Vietnamese use the same time rules. [Word Builder lifecycle tests](../test/word_builder_screen_test.dart)

Water Sort measures decisions while the scored board is interactive. It keeps the accumulated time through a board restart and excludes the confirmation dialog, pause, storage write and solved screen. The board state, move count and undo behavior use their original rules. [Water Sort lifecycle tests](../test/water_sort_screen_test.dart)

Pattern Matrix measures time spent on the open puzzle. Leaving the foreground pauses and checkpoints the current unsolved puzzle. The clock stops before grading and excludes the explanation, practice and time outside the foreground. [Pattern Matrix lifecycle tests](../test/pattern_matrix_screen_test.dart)

Dual Task measures active time from presentation of the first cue through completion of both channels or pause. A time-only checkpoint retains the foreground interval without committing the unfinished pair. Deadline and reaction-time eligibility use the existing channel clocks. Both speed modes now contribute to training duration. [Dual Task lifecycle tests](../test/dual_task_screen_test.dart)
