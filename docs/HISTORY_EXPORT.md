# Completed-history export

Open **Session history** and select **Export history**. The export screen displays the active scope and the number of completed records. The current History filter selects one title or all games. The empty state offers no save action. The feature is free and works with local storage and the platform file picker or browser download.

Both formats contain the same fields in completion order, newest first. The stable SQLite cursor also compares source and insertion sequence when completion times tie. Reads use a single transaction across pages, so concurrent completion or restore cannot alter a prepared export. The CSV uses UTF-8, CRLF and quoted text. JSON wraps the rows under `sessions` with `format` set to `cognivia-history`, a version, and `game_filter` set to the selected game ID or `null`. A snapshot with a measured duration uses JSON version 2 and adds the final CSV column `active_ms`. Snapshots entirely without measured time use the original version 1 shape.

| Field | Meaning |
| --- | --- |
| `game_id`, `session_id` | Stable game and completed session identifiers |
| `completed_at_utc` | ISO 8601 completion instant in UTC |
| `tier`, `timing`, `variant` | Recorded comparability conditions, independent of display language |
| `score_version` | Version of the scoring rules |
| `score`, `maximum` | Original points and possible points |
| `active_ms` | Whole measured milliseconds in version 2. All ten reference games can contribute in scored training. A JSON null or a blank CSV field denotes unknown time. A numeric zero denotes a measured zero. |

Each file supports up to 10,000 records and 4 MiB. For longer histories the screen offers **Next part** after the current file is saved. The numbered filenames are `brainvolve-history-part-1.csv` or `.json` and continue in order. Each part includes the v2 duration column so older records read as unknown across a complete set. The selected game filter applies to every part. If a completion, import or reset changes the history during export, start again and keep files from the new sequence together. Per-round CSV metrics remain open. Use **Progress backup** to transfer or recover validated game states and Mind Garden. [Storage and restore](STORAGE_AND_MIGRATIONS.md)

Chrome imported 10,001 results with matching timestamps from a verified Memory Grid record. With networking disabled it downloaded and checked both numbered CSV and JSON parts against the expected order, original points and measured or unknown duration. [First part](audit-evidence/web-history-numbered-first.png) · [Last part](audit-evidence/web-history-numbered-last.png)

Chrome played a 500/500 Memory Grid session and compared the exact duration across the downloaded CSV, JSON, v8 backup and offline Insights. Android DocumentsUI saved 14 matching rows, including 25,241 ms for the measured session and unknown time for the others. The actual Windows release opened a Chrome-generated v8 backup in an isolated profile, showed the restored time in Insights and saved both history formats through native dialogs. Both files retained the same session, 500/500 score and 2,704 ms. Canceling Save As created no CSV. The Windows screen-reader and iOS runtime checks remain open. [Browser and Android harness](../tools/qa/history_smoke.py) · [End-to-end Windows harness](../tools/qa/windows_history_smoke.py) · [Windows export confirmation](audit-evidence/windows-live-history-export-complete.png) · [Android export result](audit-evidence/android-history-active-time-export.png)
