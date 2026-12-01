# Game registry

The production target is 155 distinct games in 10 families, including 25 permanently free games at initial launch. The supplied workspace had zero playable games. Three free reference games now play end to end. Zero games have passed the production acceptance gates. The remaining 152 mechanics are specified in the production directive. [Required catalog](../COGNIVIA_MASTER_PROMPT.md#10-complete-game-catalog--155-required-games)

| ID | Family | Game | Actual access | Verified scope |
| --- | --- | --- | --- | --- |
| MEM01 | Memory | Memory Grid | Free | One practice round and five-round Free Play in a timed or self-paced variant. |
| LOG01 | Logic | Logic Grid | Free | Self-paced Free Play with three tiers, generated clues, persistently saved assignments and grades, and manual backup support. |
| ATT02 | Attention | Color Conflict | Free | Separate two-example tutorial, timed and self-paced Free Play, three difficulty tiers, optional shape cues, saved responses and results. |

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

## ATT02 Color Conflict

- Pick the ink color when the prompt says **Match the ink color**. Pick the written color name when it says **Match the written word**. The two-example tutorial teaches both instructions using disagreeing ink and word pairs. This is a stimulus-response task. The player makes an independent choice on each card.
- Starter, Standard and Advanced use 12, 20 and 24 cards. The per-card timed budgets are 5.5, 3.9 and 2.9 seconds. Per instruction, exactly 3, 7 or 9 cards have conflicting ink and word. Each rule appears once per pair and correct answers are balanced within one occurrence per color. Self-paced play removes the deadline.
- Generator v1 uses the same Park–Miller RNG as the first two games. Score v1 gives `round(100 × correct / card count)`. A deadline tie is a timeout. Median time uses uninterrupted correct responses only and appears separately. A manually paused or backgrounded card consumes only active exposure time. [Rules](../lib/games/attention/color_conflict_rules.dart) · [Property tests](../test/color_conflict_rules_test.dart)
- The optional shape cue identifies ink independently from hue. All answer controls have text labels, keyboard activation and distinct shapes. Localized stimulus semantics include the word and ink separately. Both brightness palettes passed a 4.5:1 ink contrast check against the two tested surfaces. Actual screen reader behavior and physical-device input timing require verification. [Localized narrow shape example](audit-evidence/web-color-conflict-shape-vi-dark.png)
- Reproduce a deck with `dart run tools/validation/replay_color_conflict.dart 81 starter`. The Chrome harness exercises both tutorial rules and a real timeout. Chrome and Android completed a self-paced run at 100/100 by reading the rendered instructions and stimulus. [Browser and emulator harness](../tools/qa/color_conflict_smoke.py)
- The app saves each committed response and the completed result. Android and Chrome reopen the next unanswered card after a restart. Chrome also restored a recorded timeout with the selected timed mode. Version 3 backup includes ATT02. Audio and haptics, adaptive integration, broader platform QA and hardware timing remain pending. [Recovery evidence](PRODUCTION_AUDIT.md#aud-014)
