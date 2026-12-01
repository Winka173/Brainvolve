# Local storage and migrations

## Memory Grid progress

Memory Grid opens its saved session when the player enters the game from Home. A restored session waits on the pause screen before showing the next board. Pressing **Check answer** commits the selected cells before showing the grade. If the process ends during a round, the app replays that round from its preview and preserves the earlier committed rounds. Choosing **Leave** keeps the checkpoint. **Discard saved session** explicitly confirms and removes the unfinished session. The game setup can reopen the last completed result. Practice rounds stay outside the store.

The SQLite database uses schema version 1. The `memory_sessions` table belongs to the stable `MEM01` game. Each row contains a unique session ID, generator version, scoring version, seed, difficulty tier, preview mode, canonical selected cells per completed round, and completion time in UTC epoch milliseconds. Selected cells are the raw input for reproducing the boards, hit counts, extra picks, and scores. The schema prevents more than one incomplete session and keeps completed rows for future history. The in-game result view surfaces the latest completed session.

Each write transaction checks the previous round count and canonical selections before advancing the same session ID. The fifth answer makes that row complete in the same commit. Retrying an identical write returns the committed row. A conflicting answer or discard asks the player to reload the current checkpoint. Invalid stored metadata or selections fail validation and remain available for diagnosis. [Storage implementation](../lib/core/storage/memory_sql_store.dart) · [Transaction tests](../test/memory_sql_store_test.dart)

## Platform storage

| Platform | Storage and evidence |
| --- | --- |
| Android | A private SQLite database under `noBackupFilesDir`, opened on a background isolate. The Android 15 emulator recovered the exact same round and a completed result after force-stop and cold launch with no active network. |
| iOS | A dedicated Application Support directory excluded from platform backups. Build and persistence testing require Xcode and an iOS device or simulator. |
| Windows | `%LOCALAPPDATA%/Cognivia/progress.sqlite`. The Windows suite exercised SQLite on disk and the release build packaged `sqlite3.dll`. Interactive app recovery remains pending. |
| Web | Origin-local Drift SQLite with a bundled worker and WASM, tested in Chrome with two tabs. Serve the `.wasm` file as `application/wasm`. A browser without safe durable storage can still play practice and retry opening storage. |

Web supports Drift's synchronized IndexedDB and OPFS modes. A page with only a temporary store or unsafe multi-tab storage receives a storage-unavailable state and can still play practice. A Chrome test with shared workers disabled verified that behavior. Reload recovery was verified with the app origin reachable and external requests blocked. Offline relaunch needs app asset caching as well as a durable database. [Drift Web setup](https://drift.simonbinder.eu/platforms/web/) · [Artifact versions and hashes](../assets/manifest.json)

## Migration boundary

The baseline release candidate had no persisted schema. Creating the database installs schema 1 in a transaction. Future schema versions need explicit migrations and tests using persisted schema 1 fixtures. Changes to board generation or score calculations also need version-aware replay or tested conversion of stored input. Manual export/import, storage-full recovery on physical devices, and full progress, settings, and reward storage remain release work.
