# Local storage and migrations

## Memory Grid progress

Memory Grid opens its saved session when the player enters the game from Home. A restored session waits on the pause screen before showing the next board. Pressing **Check answer** commits the selected cells before showing the grade. If the process ends during a round, the app replays that round from its preview and preserves the earlier committed rounds. Choosing **Leave** keeps the checkpoint. **Discard saved session** explicitly confirms and removes the unfinished session. The game setup can reopen the last completed result. Practice rounds stay outside the store.

The SQLite database uses schema version 14. The `memory_sessions` table belongs to the stable `MEM01` game. Each row contains a unique session ID, generator version, scoring version, seed, difficulty tier, preview mode, canonical selected cells per completed round, completion time in UTC epoch milliseconds, and nullable active milliseconds. Selected cells are the raw input for reproducing the boards, hit counts, extra picks, and scores. The schema prevents more than one incomplete session and keeps completed rows for future history. The in-game result view shows the latest completion time, so merging an older backup preserves recency.

Each write transaction checks the previous round count and canonical selections before advancing the same session ID. The fifth answer makes that row complete in the same commit. Retrying an identical write returns the committed row. A conflicting answer or discard asks the player to reload the current checkpoint. Invalid stored metadata or selections fail validation and remain available for diagnosis. [Storage implementation](../lib/core/storage/memory_sql_store.dart) · [Transaction tests](../test/memory_sql_store_test.dart)

## Logic Grid progress

Logic Grid commits each assignment and each answer check before updating the board. A restored puzzle opens paused and retains its selected houses and pets. If the player checked an incorrect answer, the restored board can show the same score and clue feedback. Solving the puzzle records its completion and releases the unfinished slot in the same transaction. The most recent completed puzzle can be reopened from setup. [Android restored board](audit-evidence/android-logic-grid-restored.png) · [Chrome restored board](audit-evidence/web-logic-grid-restored-en.png)

The `reference_sessions` table keys snapshots by `(game, id)` and permits one unfinished session per game. For LOG01, the payload includes generator and score versions, seed, tier, assignment lists and whether the answer was checked. Completion and score follow from the validated assignments. Updates and discards match both the row revision and the full previous snapshot. An identical retry is safe. A stale writer must reload. [SQL operations](../lib/core/storage/reference_progress_sql.dart) · [Model and versions](../lib/games/logic/logic_session.dart) · [Storage tests](../test/logic_session_storage_test.dart)

## Color Conflict progress

ATT02 uses the same reference table and write policy. The typed payload adds selected pace, shape-cue preference, versioned deck parameters and input per committed card. A record holds the answer identifier, active exposure time in microseconds for timed play, and eligibility for latency summaries. Timeouts are stored in a canonical form at the configured deadline. Occurrences outside the palette and inconsistent timing or completion fields fail validation. The score and median are recomputed from those records. [ATT02 snapshot model](../lib/games/attention/color_conflict_session.dart)

After a restart, a session opens paused. Resuming replays the next uncommitted card with its full time budget and restores the selected cues and pace. A completed run can be reopened from setup. Closing during an uncommitted response leaves the last stored answer available. [Recovery screenshot](audit-evidence/web-color-conflict-recovery-en.png) · [Transaction and restore tests](../test/color_conflict_storage_test.dart)

## Platform storage

| Platform | Storage and evidence |
| --- | --- |
| Android | A private SQLite database under `noBackupFilesDir`, opened on a background isolate. The Android 15 emulator recovered the exact same round and a completed result after force-stop and cold launch with no active network. The Android document picker exported and reopened a checksummed backup in Downloads. |
| iOS | A dedicated Application Support directory excluded from platform backups. Build and persistence testing require Xcode and an iOS device or simulator. |
| Windows | `%LOCALAPPDATA%/Cognivia/progress.sqlite`. The Windows suite exercised SQLite on disk and the release build packaged `sqlite3.dll` and the system open/save dialog adapter. Interactive app recovery and file selection remain pending. |
| Web | Origin-local Drift SQLite with a bundled worker and WASM, tested in Chrome with two tabs. Serve the `.wasm` file as `application/wasm`. A browser without safe durable storage can still play practice and retry opening storage. |

Web supports Drift's synchronized IndexedDB and OPFS modes. A page with only a temporary store or unsafe multi-tab storage receives a storage-unavailable state and can still play practice. A Chrome test with shared workers disabled verified that behavior. Browser storage is scoped to the origin and profile, and browser eviction can remove it. Export a backup to move progress across profiles or devices. [Drift Web setup](https://drift.simonbinder.eu/platforms/web/) · [Artifact versions and hashes](../assets/manifest.json)

## Quick Addition progress

MAT01 uses the reference table for its versioned seed, tier and ordered numeric responses. A null response records an explicit skip. The decoder validates the question count, bounds, revision and completion state before raw inputs are replayed. Closing the game keeps its committed rounds. Reopening a saved session restores the next expression, and the desktop Web test confirms that the numeric field receives focus on resume. [Quick Addition snapshot](../lib/games/math/quick_addition_session.dart) · [Storage tests](../test/quick_addition_storage_test.dart)

## Word Builder progress

LAN01 stores accepted words for each finished tray and for the current tray. It records the chosen content language, exact seed, tier and generator, lexicon and scoring versions. Each accepted spelling and each tray advance commits in its own transaction. The stored word lists are checked against the original tile multiplicities and versioned lexicon before recovery or restore. An unfinished word in the tile editor starts empty on process restart. [Checkpoint model](../lib/games/language/word_builder_session.dart) · [Recovered tray](audit-evidence/web-word-builder-recovery-en.png)

## Water Sort progress

The database saves the puzzle seed, tier, and a bounded log of accepted pours and undos. Replay restores both the arrangement and undo stack. A successful write advances the session revision, including explicit resets that begin a new action log on the original puzzle. Each candidate write is checked against the expected snapshot. The 3,000-action checkpoint limit keeps history well within the existing 4,096-character SQLite snapshot bound. The screen offers a confirmed restart if a run reaches that limit. Import replays the history and recomputes the score from the generated solution allowance and valid pours. [Session format](../lib/games/problem_solving/water_sort_session.dart) ? [Restart and backup tests](../test/water_sort_storage_test.dart)

## Pattern Matrix progress

Each graded choice saves the ordered option index and preserves the generation and score versions. Reload regenerates the next board and its exact options from the original seed and saved round index. Backup import rejects unknown versions, out-of-range choices and completion states that disagree with the number of answers. Imports of older v4 scopes retain Pattern Matrix history. [Session format](../lib/games/patterns/pattern_matrix_session.dart) · [Restart and backup tests](../test/pattern_matrix_storage_test.dart)

## Dual Task progress

Save both response outcomes together at each completed-pair boundary. The snapshot contains the seed, selected tier, timed setting and both channel responses and eligible latencies. Reopening within the same process retains an interrupted pair in memory. Process termination replays an uncommitted pair from its start. A completed result reconstructs both channels' counts and median from validated raw metrics, without storing a separate editable total. [Session format](../lib/games/multitasking/dual_task_session.dart) · [Checkpoint and backup tests](../test/dual_task_storage_test.dart)

## App settings

SQLite schema v4 added one settings row with device defaults for language, appearance, text size and motion. Schema v5 adds an opt-in game sound preference. Field-level transactional writes preserve unrelated changes. The app applies the choice immediately and exposes retry when the database is unavailable. A text size preference increases the device scale floor and honors larger system settings. Reduced motion honors the system preference and suppresses the app's theme transition. The v4 gameplay backup covers game progress. Preferences stay local and survive replacement with an older backup scope. [Settings contract](../lib/core/storage/app_settings.dart) · [Upgrade and retry tests](../test/app_settings_test.dart)

## Mind Garden

Schema v7 stores one bounded garden document, its revision, the greatest number of observed completed skill families, and the previous layout for one undo. Place, move, rotate, store and undo update the row transactionally. Version 5 backups can carry the layout, previous layout for undo, and earned skill count. Merging keeps an edited local layout and the greater earned inventory. Confirmed replacement applies the file layout and previous layout, with the greater earned inventory. Versions 1–4 leave local gardens intact. [Garden economy](GARDEN_ECONOMY.md) · [Garden transactions](../lib/core/storage/garden_sql.dart)

## Journey progress

SQLite derives an idempotent experience row from each completed scored training session. The primary key combines game ID and session ID. Completion and award share a transaction. Credit is 10 XP per completion, capped at 50 XP per UTC day. The stable UTC boundary prevents timezone switches from moving an existing award. Existing results receive credit in deterministic order during migration and on import. Re-importing the same game sessions repeats neither awards nor progress. The local ledger survives replacement of game data. Versions 6 and 7 can transfer standalone awards even when their original game history was removed. [Progression implementation](../lib/core/storage/training_progress_sql.dart) · [Policy](PROGRESSION.md)

## Assessment checkpoints

Database version 12 adds a dedicated arithmetic assessment table. It uses the same checked writes and replay format as Quick Addition while keeping the active attempt and results independent from ordinary play. Its seed, generator version, score version and committed answers reproduce the result. The table is scoped to assessment protocol v1. Finishing an attempt produces no training history, XP, or adaptive observation. [Store](../lib/core/storage/addition_assessment_sql.dart) · [Protocol](SCORING_MODEL.md#arithmetic-assessment)

## Active training time

Schema v13 adds nullable `active_ms` to Memory Grid. New ordinary and Daily Training sessions start with a recorded total of zero. Older or unmeasured sessions retain SQL null. Board preview and recall contribute measurable time while the route is active and focused. Pause and answers commit a single accumulated count capped at 24 hours per session. Feedback, setup, practice and hidden time contribute nothing. The clock state is independent of gameplay scoring. A sudden process kill can lose the current unsaved interval. [Clock](../lib/games/framework/active_training_clock.dart) · [Session store](../lib/core/storage/memory_sql_store.dart)

Insights sums known totals for completed sessions by local completion date and shows how many of the displayed sessions contributed. A session that crosses midnight is assigned to its completion date. Unfinished sessions remain resumable and are omitted from Insights. [Activity query](../lib/core/storage/completed_game_history_sql.dart)

New ordinary Quick Addition sessions store an optional `activeMs` integer in their versioned reference snapshot. Pause and answer writes compare the previous complete snapshot. The active-time value is part of the backup and the history query. The assessment format continues to reject active time. [Reference checkpoint storage](../lib/core/storage/reference_progress_sql.dart) · [Quick Addition session](../lib/games/math/quick_addition_session.dart)

## Portable backups

Open **Progress backup** from the landing page. **Prepare backup file** captures a consistent snapshot and **Save backup file** opens the platform destination picker or browser download. To restore, open a file and review the completed sessions and unfinished session before selecting **Merge with local progress** or **Replace local progress**. Replacement requires a separate confirmation.

Backup version 4 includes an explicit list of covered games in its checksummed body. Current exports cover ten playable titles, including Dual Task. Version 5 adds an explicit garden document. Version 6 adds Daily Training and Journey progression and can include the garden. Earlier versions have fixed scopes. Version 1 covers Memory Grid, version 2 adds Logic Grid and version 3 adds Color Conflict. Replacement applies only to covered games and domains. A partial file displays the affected game names before replacement. Import validates coverage, known fields, maximum nesting, game and format versions, session IDs, answer bounds and completion state before any write. The limits are 4 MiB and 10,000 sessions across games. The file contains local progress in plain text. Its checksum detects damage. A file can be edited and checksummed again, so imported scores are always recomputed. [Format and validation](../lib/core/storage/progress_backup.dart)

Version 7 adds a separately versioned arithmetic assessment scope when assessment attempts exist. The preview counts attempts separately. Merge can advance matching checkpoints and keeps a different local unfinished assessment. Confirmed replacement changes assessment records only when the file includes that scope. Versions 1–6 preserve local assessments. Assessment rows share the 10,000-session and 4 MiB archive limits. [Version 7 tests](../test/addition_assessment_test.dart)

Version 8 includes an `activeMs` value for each Memory Grid row when a file contains measured time. The field is a whole number of milliseconds from zero through 86,400,000, or null for unmeasured rows. A v8 file may also include existing Garden, Daily Training, Journey and assessment scopes. For identical score checkpoints a merge keeps the larger measured total; an advanced checkpoint carries its own time. A retry cannot add a second copy of the duration. Earlier formats remain importable with unknown time for their game rows. [Round-trip and retry tests](../test/memory_sql_store_test.dart)

Version 9 adds optional `activeMs` to ordinary Quick Addition rows. It uses the same measurement bounds, permits other existing scopes and can transfer measured Memory Grid time in the same file. The v7 assessment-only and v8 Memory Grid-only paths remain available. [Quick Addition backup tests](../test/quick_addition_storage_test.dart)

Version 10 adds optional `activeMs` to scored Logic Grid snapshots. It can carry all three measured games alongside the prior scopes. The exact checkpoint revision, assignments and grade must match before merging a time-only update for Logic Grid. [Logic Grid backup tests](../test/logic_session_storage_test.dart)

Version 11 adds optional `activeMs` to scored Color Conflict snapshots in either speed mode. Response eligibility and prompt deadline data use their existing fields. The generic ordered checkpoint merge can accept a higher time for an otherwise identical measured session. [Timed and self-paced backup tests](../test/color_conflict_storage_test.dart)

Version 12 adds optional `activeMs` to Mental Rotation snapshots in either unfinished or completed state. A pause or back navigation saves the same puzzle with the elapsed total. Accepted decisions record the choice and elapsed total in one write. Older files retain unknown time and continue to replay their original choices. [Mental Rotation backup and retry](../test/mental_rotation_storage_test.dart)

Backup version 13 adds optional `activeMs` to Reaction Tap. An interrupted trial can add measured time at the same decision revision. This uses the existing SQLite schema v13 and leaves the response delay, point scale and outcome representation intact. [Reaction Tap backup and replay](../test/reaction_tap_storage_test.dart)

Backup version 14 adds optional `activeMs` to Word Builder. Pause can update the measured time while retaining the same draft and revision. Acceptance continues to be validated against the stored language, tiles and lexicon version. [Vietnamese time transfer](../test/word_builder_storage_test.dart)

Backup version 15 adds optional `activeMs` to Water Sort. The bounded move history, restart boundary and solved-state validation still determine replay and points. The same transaction saves the elapsed total with each move or restart. [Water Sort transfer](../test/water_sort_storage_test.dart)

Backup version 16 adds optional `activeMs` to Pattern Matrix. The current matrix and decisions replay from the original generator and scoring versions, while background and pause can save elapsed time at the existing revision. [Pattern Matrix transfer](../test/pattern_matrix_storage_test.dart)

Backup version 17 adds optional `activeMs` to scored Dual Task in both modes. Both channel choices and latency samples retain their prior format. All ten reference titles can now export measured time. SQLite schema remains v13 and older archives continue to decode. [Dual Task transfer](../test/dual_task_storage_test.dart)

Backup version 18 declares all expansion scopes in a full export, including titles with zero sessions. Expansion rows store the seed, tier, ordered actions and active milliseconds. MEM02 also stores display pace. LOG06 replays placed numbers, erasures, pencil marks and hints. The archive validates each command and recomputes the score. Older archives, including earlier v18 files, can still replace the exact game scopes they declare. SQLite schema v14 stores the new checkpoints. [Sequence Recall transfer](../test/sequence_recall_storage_test.dart) · [Card Match transfer](../test/card_match_storage_test.dart) · [Number Sequence transfer](../test/number_sequence_storage_test.dart) · [Odd One Out transfer](../test/odd_one_out_storage_test.dart) · [Sudoku transfer](../test/mini_sudoku_storage_test.dart)

For any measured reference checkpoint, an exact write retry matches both the game decision and committed time. The store rejects a stale elapsed total through the same typed conflict as a stale answer. [Measured retry finding](PRODUCTION_AUDIT.md#aud-043)

An identical merge can be retried without inserting duplicate sessions. Memory Grid, Color Conflict, Quick Addition, Mental Rotation and Reaction Tap keep the more advanced checkpoint when the ordered input history matches. A Logic Grid edit can advance a matching untouched puzzle. Two Logic Grid copies with different edits cannot establish which choices were overwritten and abort the merge. A different unfinished local session takes precedence within its game. Replace deletes the covered local rows and imports all validated rows in one SQLite transaction. Tests recovered the previous snapshot after a write failure, an inter-game restore conflict and a controlled SQLite page quota failure. [Restore tests](../test/progress_backup_test.dart)

Version 6 carries each plan as three distinct, dated slots and up to 10,000 Journey records keyed by stable game and session IDs. A completed slot requires a corresponding reward identity. Merge keeps an edited local plan for the same date and adds missing days. Confirmed replace installs the file’s complete set of daily plans. Both operations preserve local Journey awards and admit new awards only within the 50 XP UTC day cap. An unfinished slot resumes when the effective game data preserves the same game, seed and checkpoint ID. If that checkpoint was excluded or a different active session won the merge, the imported slot is ready to start again. Version 1–5 files preserve local plan and reward state. [Progression validation](../lib/core/storage/progression_backup.dart) · [Merge and replacement tests](../test/progression_backup_test.dart)

## User-controlled local reset

Under **Progress backup**, select **Reset local progress**, review the scope, then select **Delete progress**. The app clears completed and unfinished games and assessments, Daily Training, Journey records, and Mind Garden layout and inventory in one SQLite transaction. Preferences and files already saved outside the app stay available. Cancel leaves every row intact. A failed delete rolls back every table. Retrying a successful reset is safe, and old game checkpoints cannot write their progress back. [Reset verification](../test/local_progress_reset_test.dart)

## Web offline package

Build the offline release with `python tools/build_web.py`. The packager creates a same-origin service worker manifest with a content hash for each app resource. It installs a complete release before serving it and keeps the active release available until its clients close. It caches app assets. Progress remains in the application database. The first visit must finish preparing the cache while the origin is reachable. Temporary or evicted browser storage can limit later offline use. Use HTTPS for deployment and serve `.wasm` with the correct MIME type. [Flutter Web startup](https://docs.flutter.dev/platform-integration/web/initialization) · [Service worker lifecycle](https://w3c.github.io/ServiceWorker/)

Chrome verified a new tab opening from the release cache after the origin server stopped, restoring the exact next board and committing another scored round offline. Chromium emitted a worker-script update diagnostic after the origin closed. Gameplay and local writes continued. [Offline smoke harness](../tools/qa/web_offline_smoke.py)

## Migration boundary

Fresh databases start at version 14. A v1 database receives the revised Memory Grid completion index. Versions 1 and 2 receive the reference table and indexes. Versions 1 through 3 receive the current settings table. Version 4 receives the sound preference and preserves its older settings. Version 6 adds a cross-game completion index without rewriting session data. Version 7 adds the local garden without changing session or settings rows. Version 8 adds the experience ledger and credits older validated completions using the daily cap. Version 9 adds local Daily Training slots, revisions and links to exact checkpoints. Version 10 adds the independent high-contrast preference. Version 11 adds the optional training goal, preferred time and first-run dismissal to the local settings. Version 12 adds assessment checkpoints. Version 13 adds nullable Memory Grid time. Version 14 adds a history revision updated transactionally when completed rows change. The v11 and v12 fixtures retain the active checkpoints and stored results without filling in missing time. These migrations are transactional and preserve existing session rows and rewards. The v1 fixture covers an unfinished session, a completed result and recency after importing older history. The v10 fixture preserves Vietnamese, high contrast and the exact active checkpoint. Changes to board generation or scoring need version-aware replay or tested conversion of stored input. Storage for the rest of the catalog and rewards, broad corruption recovery, and physical-device testing remain release work. [Version 1 fixture](../test/fixtures/memory_storage_v1.sql) · [Settings migration tests](../test/app_settings_test.dart) · [Daily Training](DAILY_TRAINING.md)

## Multi-file backup sets

A backup that no longer fits one file (more than 10,000 sessions, more than 10,000 training rewards or daily activities, or more than 4 MB) is saved as a set of part files named `brainvolve-progress-part-N.json`. Sessions and training rewards are spread across the parts, each kept within 10,000 rows and half the 4 MB file limit, because the payload is stored as an escaped string. The first part also carries the game scope, garden, progression and assessment data. Every part records the set's SHA-256 over the whole original payload, its index, the part count and its own checksum. Restore accepts the parts in any order. It rejects missing, duplicated, edited or mixed parts, rebuilds the exact original payload, checks the set checksum, and only then restores, in one transaction. A set holds at most 100,000 sessions in 20 parts. Single files keep their format and limits.

The backup screen prepares one file or a set automatically. A set takes one save per part. Opening a part shows how many parts have been added and asks for the next until the set is complete, then shows the usual preview. [Set format](../lib/core/storage/progress_backup.dart) · [10,001-session round trip](../test/progress_backup_test.dart) · [Screen flow](../test/progress_backup_screen_test.dart)

The storage test exports 10,001 sessions as a set and restores them into a fresh database in one replace, in reverse part order. It confirms that a missing part, an edited byte and parts from two different sets are rejected. The widget test opens three parts out of order in the app, restores 10,001 sessions and saves every part again. Chrome and Android have not yet exercised a set this large, and physical interruption during a multi-part restore remains untested.

Exported files are named `brainvolve-…` since 22 December 2026. The app reads a file by its contents, so older `cognivia-…` files still open. Names inside the data keep the old product name on purpose: the format ids (`cognivia-progress`, `cognivia-history`), the database names and folders, and the platform channels. Renaming them would strand existing progress or backups.
