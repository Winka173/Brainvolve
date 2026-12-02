# Completed-history export

Open **Session history** and select **Export history**. The export screen displays the active scope and the number of completed records. The current History filter selects one title or all games. The empty state offers no save action. The feature is free and works with local storage and the platform file picker or browser download.

Both formats contain the same fields in completion order, newest first. The stable SQLite cursor also compares source and insertion sequence when completion times tie. Reads use a single transaction across pages, so no concurrent completion or restore can alter a prepared export. The CSV uses UTF-8, CRLF and quoted text. JSON wraps the rows under `sessions` with `format` set to `cognivia-history`, `version` set to `1`, and `game_filter` set to the selected game ID or `null`.

| Field | Meaning |
| --- | --- |
| `game_id`, `session_id` | Stable game and completed session identifiers |
| `completed_at_utc` | ISO 8601 completion instant in UTC |
| `tier`, `timing`, `variant` | Recorded comparability conditions, independent of display language |
| `score_version` | Version of the scoring rules |
| `score`, `maximum` | Original points and possible points |

One file supports up to 10,000 records and 4 MiB. A limit error returns no partial file. Switching to one title can reduce the scope. Large-history partitioning and per-round CSV metrics remain open. Use **Progress backup** for transfer or recovery of validated raw game states and Mind Garden. [Storage and restore](STORAGE_AND_MIGRATIONS.md)

Chrome actually downloaded both formats and parsed the same 500/500 Memory Grid row. Android DocumentsUI created both files with four matching rows. An automated regression reads a second page of the export. An isolated Windows release probe invoked the production file adapter and verified real CSV and JSON saves, byte-for-byte JSON reopening and cancellation. Full Windows export navigation and iOS runtime verification remain open. [Browser and Android harness](../tools/qa/history_smoke.py) · [Windows adapter harness](../tools/qa/windows_picker_probe.py) · [Chrome export screen](audit-evidence/web-history-export-en.png) · [Android export result](audit-evidence/android-history-export.png)
