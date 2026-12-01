# Local storage and migrations

## Memory Grid progress

Memory Grid opens its saved session when the player enters the game from Home. A restored session waits on the pause screen before showing the next board. Pressing **Check answer** commits the selected cells before showing the grade. If the process ends during a round, the app replays that round from its preview and preserves the earlier committed rounds. Choosing **Leave** keeps the checkpoint. **Discard saved session** explicitly confirms and removes the unfinished session. The game setup can reopen the last completed result. Practice rounds stay outside the store.

The SQLite database uses schema version 2. The `memory_sessions` table belongs to the stable `MEM01` game. Each row contains a unique session ID, generator version, scoring version, seed, difficulty tier, preview mode, canonical selected cells per completed round, and completion time in UTC epoch milliseconds. Selected cells are the raw input for reproducing the boards, hit counts, extra picks, and scores. The schema prevents more than one incomplete session and keeps completed rows for future history. The in-game result view shows the latest completion time, so merging an older backup preserves recency.

Each write transaction checks the previous round count and canonical selections before advancing the same session ID. The fifth answer makes that row complete in the same commit. Retrying an identical write returns the committed row. A conflicting answer or discard asks the player to reload the current checkpoint. Invalid stored metadata or selections fail validation and remain available for diagnosis. [Storage implementation](../lib/core/storage/memory_sql_store.dart) · [Transaction tests](../test/memory_sql_store_test.dart)

## Platform storage

| Platform | Storage and evidence |
| --- | --- |
| Android | A private SQLite database under `noBackupFilesDir`, opened on a background isolate. The Android 15 emulator recovered the exact same round and a completed result after force-stop and cold launch with no active network. The Android document picker exported and reopened a checksummed backup in Downloads. |
| iOS | A dedicated Application Support directory excluded from platform backups. Build and persistence testing require Xcode and an iOS device or simulator. |
| Windows | `%LOCALAPPDATA%/Cognivia/progress.sqlite`. The Windows suite exercised SQLite on disk and the release build packaged `sqlite3.dll` and the system open/save dialog adapter. Interactive app recovery and file selection remain pending. |
| Web | Origin-local Drift SQLite with a bundled worker and WASM, tested in Chrome with two tabs. Serve the `.wasm` file as `application/wasm`. A browser without safe durable storage can still play practice and retry opening storage. |

Web supports Drift's synchronized IndexedDB and OPFS modes. A page with only a temporary store or unsafe multi-tab storage receives a storage-unavailable state and can still play practice. A Chrome test with shared workers disabled verified that behavior. Browser storage is scoped to the origin and profile, and browser eviction can remove it. Export a backup to move progress across profiles or devices. [Drift Web setup](https://drift.simonbinder.eu/platforms/web/) · [Artifact versions and hashes](../assets/manifest.json)

## Portable backups

Open **Progress backup** from the landing page. **Prepare backup file** captures a consistent snapshot and **Save backup file** opens the platform destination picker or browser download. To restore, open a file and review the completed sessions and unfinished session before selecting **Merge with local progress** or **Replace local progress**. Replacement requires a separate confirmation.

Backup version 1 is a UTF-8 JSON envelope with a SHA-256 digest of the exact UTF-8 payload. Imports validate the known fields, maximum nesting, game and format versions, session IDs, answer bounds, and completion state before any write. The limits are 4 MiB and 10,000 sessions. The format contains selected cells and local progress in plain text. Its checksum detects damage. A file can be edited and checksummed again, so imported scores are always recomputed and the format carries no entitlements or executable fields. [Format and validation](../lib/core/storage/progress_backup.dart)

An identical merge can be retried without inserting duplicate sessions. Compatible copies of the same session keep the more advanced checkpoint. Divergent answers for the same session abort the merge. A different local unfinished session takes precedence over the unfinished session in the backup. A replace deletes old rows and imports all validated rows in one SQLite transaction. Tests recovered the previous snapshot after a write failure and after SQLite exhausted a controlled page quota. [Restore tests](../test/progress_backup_test.dart)

## Web offline package

Build the offline release with `python tools/build_web.py`. The packager creates a same-origin service worker manifest with a content hash for each app resource. It installs a complete release before serving it and keeps the active release available until its clients close. It caches app assets. Progress remains in the application database. The first visit must finish preparing the cache while the origin is reachable. Temporary or evicted browser storage can limit later offline use. Use HTTPS for deployment and serve `.wasm` with the correct MIME type. [Flutter Web startup](https://docs.flutter.dev/platform-integration/web/initialization) · [Service worker lifecycle](https://w3c.github.io/ServiceWorker/)

Chrome verified a new tab opening from the release cache after the origin server stopped, restoring the exact next board and committing another scored round offline. Chromium emitted a worker-script update diagnostic after the origin closed. Gameplay and local writes continued. [Offline smoke harness](../tools/qa/web_offline_smoke.py)

## Migration boundary

Fresh databases start at version 2. The transactional v1 → v2 migration replaces the completion index without rewriting the session rows. The v1 fixture tests an unfinished session, a completed result, and restoring older history without replacing the newest result. Changes to board generation or scoring need version-aware replay or tested conversion of stored input. Backup coverage currently includes Memory Grid. Storage for the rest of the catalog, settings and rewards, broad corruption recovery, and physical-device testing remain release work. [Version 1 fixture](../test/fixtures/memory_storage_v1.sql)
