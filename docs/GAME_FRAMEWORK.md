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

The game library searches by localized title, primary skill or stable ID. Its filters reflect the matrix above. Vietnamese search accepts forms without diacritics, while Word Builder uses its separate language-specific answer validation. [Library](../lib/features/library/game_library_screen.dart)

Each reference has its own immutable puzzle or cue data, typed results and independently versioned rules. The game screens inject typed storage interfaces. The SQLite layer applies transactional updates, validates saved snapshots and rejects stale writes. Generated boards and replay tools run without Flutter widgets. Timed games manage monotonic windows and pause behavior within their own mechanics. [Game registry](GAME_REGISTRY.md) · [Storage](STORAGE_AND_MIGRATIONS.md)

Daily Training v1 consumes eligible self-paced references through their saved checkpoints. All ten game screens share serialized checkpoint actions and typed recovery states. Pattern Matrix and Dual Task also share exact action retry and the localized recovery notice. The full lifecycle contract, reusable tutorial and feedback components, duration and difficulty metadata, content and asset references, shared result aggregation, and 13 other modes still require implementation and coverage under the production directive. Access, text support and app-runtime evidence are tracked separately from production acceptance. [Daily Training](DAILY_TRAINING.md) · [Production directive](../COGNIVIA_MASTER_PROMPT.md#08-shared-game-framework) · [Reference acceptance](REFERENCE_ACCEPTANCE.md)
