# Game registry

The production target is 155 distinct games in 10 families, including 25 permanently free games at initial launch. The supplied workspace had zero playable games. Two free reference games now play end to end. Zero games have passed the production acceptance gates. The remaining 153 mechanics are specified in the production directive. [Required catalog](../COGNIVIA_MASTER_PROMPT.md#10-complete-game-catalog--155-required-games)

| ID | Family | Game | Actual access | Verified scope |
| --- | --- | --- | --- | --- |
| MEM01 | Memory | Memory Grid | Free | One practice round and five-round Free Play in a timed or self-paced variant. |
| LOG01 | Logic | Logic Grid | Free | Self-paced Free Play with three tiers, generated clues, persistently saved assignments and grades, and manual backup support. |

## MEM01 Memory Grid

- Marks occupy unique grid positions. The preview hides all marks before the player selects recalled positions. A second selection of a tile clears it. Feedback distinguishes hits, misses, and extra picks with shapes and semantics.
- The fixed difficulty presets are 3 × 3 with three marks and 2.8 seconds, 4 × 4 with five marks and 3.2 seconds, and 5 × 5 with seven marks and 3.6 seconds. The self-paced variant waits for the player to hide the marks. Practice uses a fixed starter board and is excluded from the scored session.
- Generator v1 uses bounded partial Fisher–Yates with a fixed Park–Miller recurrence. Cells use zero-based row-major indexes. Score v1 gives `round(100 × clamp((hits − extra picks) / target count, 0, 1))` points per round, with 500 points possible per session. The raw result also reports found and extra picks. [Rules](../lib/games/memory/memory_grid_rules.dart)
- Tap, click, keyboard focus, and localized cell semantics are implemented. Real screen-reader behavior, visual QA across the full platform matrix, and timing fairness on physical devices still require review. [Board view](../lib/games/memory/memory_board_view.dart)
- Replay a five-round seed with `dart run tools/validation/replay_memory_grid.dart 1 starter`. The automated suite checks 1,000 seeds at each difficulty, validates result bounds, and exercises the gameplay flow. [Unit and widget tests](../test/)
- Checked answers persist locally. The game restores the next preview after process termination and can display the latest completed result. Android and Chrome recovery passed. [Persistence design and evidence](STORAGE_AND_MIGRATIONS.md)
- Manual backup export and import support Memory Grid progress on the current Android and Chrome QA paths. The packaged Web build can open after its origin stops, once the browser has cached a complete release. [Backup and offline verification](STORAGE_AND_MIGRATIONS.md)
- Production gaps include full history and insights, adaptive skill estimates, audio and haptics, broad mode integration, platform/device QA and native-speaker review. These gaps keep the reference game outside the accepted catalog.

## LOG01 Logic Grid

- Deduce the unique house and pet for every neighbor using displayed clues. The board allows substitutions and swaps, highlights conflicting clues after checking, and generates another puzzle after a solve. This mechanic uses deduction from persistent clues alongside the player's assignment grid.
- Starter uses three houses and two direct anchor clues. Standard uses four houses and a mixture of absolute and relational clues. Advanced uses four houses and relational clues without named house anchors. Final gameplay difficulty still needs human playtesting.
- Generator v1 selects a seeded permutation, filters a bounded clue pool, and checks the remaining assignments exhaustively. An independent test enumerates all possible assignments against each of 1,000 seeds per tier. Score v1 awards the rounded percentage of correct house and pet entries. Full scoring requires a complete legal assignment. [Rules and solver](../lib/games/logic/logic_grid_rules.dart) · [Independent solver tests](../test/logic_grid_rules_test.dart)
- Reproduce with `dart run tools/validation/replay_logic_grid.dart 23 advanced`. Chrome and the Android emulator scored 100/100 by solving the displayed clues and using the actual controls. Chrome also rendered a narrow dark Vietnamese board. [Chrome board](audit-evidence/web-logic-grid-en.png) · [Android solved board](audit-evidence/android-logic-grid-solved.png) · [Vietnamese board](audit-evidence/web-logic-grid-vi-dark.png)
- Chrome page reload and Android force-stop recovered the exact pair of saved assignments and reopened the 100/100 result after a subsequent restart. Both games share the version 2 backup format. Full history, interactive tutorial, audio and haptics, and physical-device accessibility and playtesting remain open for production acceptance. [Recovery and backup](STORAGE_AND_MIGRATIONS.md)
