# Scoring and personal records

Each game persists validated typed inputs and replays the versioned formula from its rules file. Per-title formulas and numeric limits are documented with the game registry. Memory Grid totals five rounds with up to 100 points each. Reports preserve the original scale, including Memory Grid's 500 possible points and the current 100-point reference scores. [Scoring formula references](GAME_REGISTRY.md) · [History query](../lib/core/storage/completed_game_history_sql.dart)

Practice, in-progress, discarded and unsaved temporary play are excluded from scored history, Journey and personal bests. Personal bests compare a single title using the same difficulty, timed status, game variant and scoring version. Color Conflict keeps shape-cue and ink-only records distinct. Word Builder keeps English and Vietnamese records distinct. The newest completion wins a score tie. [Personal record comparison](../lib/features/insights/personal_records.dart) · [Data export](HISTORY_EXPORT.md)

Timed scores use the game's monotonic clock and invalid-sample rules. A valid measured response time describes the device and conditions in which it was recorded. Use the per-title timed results for current metrics. Platform input-to-display latency, training duration, trends and richer export remain open. [Speed and multitasking rules](GAME_REGISTRY.md#spd01-reaction-tap) · [Audit](PRODUCTION_AUDIT.md)

## Arithmetic assessment

The optional arithmetic assessment is available from Training setup and Train. Protocol v1 uses 12 self-paced Starter questions from the versioned Quick Addition generator. During the attempt, the app confirms that it saved each response and delays scoring until the result. A skipped question contributes zero correct answers. The displayed score rounds `100 × correct / 12` and includes the exact correct and skipped counts. Retakes use a new seed. Practice effects and device differences can affect results. The result measures performance in this one arithmetic exercise.

Raw assessment responses have their own storage and portable backup scope. They are excluded from XP, free-play history, personal bests and adaptive recommendations. The assessment can resume the exact next unanswered question after restart. Broader skill coverage, longitudinal assessment comparisons and independent calibration remain open. [Assessment checkpoint validation](../lib/games/math/quick_addition_session.dart) · [Storage and replay tests](../test/addition_assessment_test.dart)
