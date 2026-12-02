# Garden economy

The current free plot is five rows by six columns. Coordinate labels let players select from the board or a list. Placement is previewed before committing. Moving updates an existing item without consuming another from inventory. A pond occupies two adjacent cells, horizontally or vertically. Invalid placements preserve the saved layout. A durable single-level Undo restores the previous layout and inventory use. [Placement rules](../lib/features/garden/garden_layout.dart) · [Garden UI](../lib/features/garden/garden_screen.dart)

| Item | Available slots | Training to unlock |
| --- | --- | --- |
| Fern | 2 | Starter inventory |
| Stones | 3 | Starter inventory |
| Flowers | 2 | Finish any scored session in one skill family |
| Pond | 1 | Finish scored sessions in three distinct primary skill families |

On opening the garden, the app reads which primary skill families have a durable completed result. It stores the greatest number reached in the garden state. Repeated play in the same family does not duplicate rewards. Replacing local game backups cannot shrink already unlocked inventory. Visiting preserves the current arrangement until the player edits it. [Persistence](STORAGE_AND_MIGRATIONS.md)

The two runtime checks used real game completion, placement, restart and undo. The initial release still needs more original assets and biomes, zoom and pan, ambient sound, deeper mastery and progression milestones, backup transfer, physical assistive-technology QA and wider device profiling. [Directive](../COGNIVIA_MASTER_PROMPT.md#14-progression-and-mind-garden) · [Audit evidence](PRODUCTION_AUDIT.md#aud-008)
