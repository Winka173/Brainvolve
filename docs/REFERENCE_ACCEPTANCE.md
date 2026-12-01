# Reference game acceptance

The production directive requires ten reviewed reference games before catalog expansion. A playable reference can be exercised from the application and has an observable result. Production acceptance also requires the applicable tutorial, assets, scoring, accessibility, localization, persistence, manual QA and platform gates. [Production directive §23–24](../COGNIVIA_MASTER_PROMPT.md#23-production-roadmap-and-gates) · [Prioritized audit](PRODUCTION_AUDIT.md)

| Reference | Rules and scoring evidence | Tutorial evidence | Accessibility and locale evidence | Durable checkpoint and backup | Release gate still open |
| --- | --- | --- | --- | --- | --- |
| MEM01 Memory Grid | Seeded placement, five rounds and exact-cell scoring | Unscored practice | EN and VI renders, keyboard and shape feedback | Chrome and Android verified | Device timing, screen readers, audio, adaptation and modes |
| LOG01 Logic Grid | Independent exhaustive uniqueness oracle and assignment scoring | Instructions and graded clue feedback | EN and VI renders and large-text assignment form | Chrome and Android verified | Interactive tutorial, device usability, audio, adaptation and modes |
| ATT02 Color Conflict | Balanced congruence, score and deadline, separate timing | Both rule variants verified | EN and VI renders, shape cues, contrast and keyboard checks | Chrome and Android verified | Physical timing, screen readers, audio, adaptation and modes |
| MAT01 Quick Addition | Independent exact sum and carry oracle | Carry example outside the score | EN and VI renders, keyboard input, error focus and 200% text | Chrome and Android verified | Physical screen readers, audio, adaptation and modes |
| SPA01 Mental Rotation | Independent rotation and reflection oracle | Reflection rejection and rotated reveal | EN and VI renders, reduced motion and localized coordinate descriptions | Chrome and Android verified | Physical screen readers, tactile/audio alternatives, adaptation and modes |
| SPD01 Reaction Tap | Deterministic wait corpus, exact deadlines and monotonic-clock tests | Untimed practice cue | EN and VI renders, keyboard, touch and shape/text signal | Chrome and Android verified | Hardware input-to-display timing, screen readers, audio cue and modes |
| LAN01 Word Builder | Independent tile-count oracle on 6,000 English and Vietnamese trays | Unscored localized tray and solution examples | EN and VI rendered play, positional labels and 200% text | Chrome and Android verified | Lexicon breadth, independent native-speaker review, audio and device QA |
| PRB02 Water Sort | Reverse generation replayed on 3,000 boards, independent breadth-first solves and score checks | Fixed unscored puzzle with legal-pour guidance | EN and VI renders, symbolic layers, positional labels and 200% text | Chrome and Android verified | Physical screen readers, audio, device playtesting, adaptation and modes |
| PAT01 Pattern Matrix | Pending implementation and unique-answer evidence | Pending | Pending | Pending | All reference gates |
| MUL01 Dual Task | Pending implementation and independent channel scoring | Pending | Pending | Pending | All reference gates |

Cross-game release gates include original audio assets and licensing, physical performance and assistive-technology tests, persisted settings, adaptive progression, Mind Garden, the training modes, and the commercial platform checklist. The [game registry](GAME_REGISTRY.md) links the evidence per game. The [task manifest](task_manifest.json) is the machine-readable count and finding record.
