# Mode compatibility matrix

The product spec lists 16 modes and says that not every game supports every mode. The matrix is computed from each game's catalog capabilities. A test rebuilds the table below and fails when it drifts from the catalog. Rewrite it with `UPDATE_MODE_MATRIX=1 flutter test --no-pub test/mode_matrix_test.dart`. [Rules](../lib/games/framework/game_definition.dart) · [Drift test](../test/mode_matrix_test.dart)

## Rules

- **Zen** removes time pressure, so it needs a self-paced scored pace. Reaction Tap is inherently timed and has no equivalent untimed alternative.
- **Time Attack** needs a timed scored pace with response deadlines. Zen and Time Attack scores are recorded separately and never compared.
- **Endless** needs unbounded generation. Games that draw from finite authored content (Word Builder, Anagram, Detective Logic, Story Recall and LAN03–LAN15) would repeat items, so they are excluded.
- **Assessment** needs a validated measure. Only MAT01 Quick Addition has fixed conditions and delayed scoring.
- **Daily Training v1** keeps its existing rule: free, self-paced and eligible for the plan.
- **Quick Training, Deep Training, Skill Focus, Free Play, Daily Challenge, Weekly Challenge, Brain Marathon, Personal Best, Campaign, Practice and Local Duel** replay a seeded deck, so every game is compatible. Daily and Weekly Challenge v1 pick one free game per local date or Monday-start week, each with a versioned seed. Local Duel will give both players the same seeded deck on one device, taking turns.

"Runs today" marks modes the app can launch now. The others are part of the design matrix but not implemented yet; Daily and Weekly Challenge, Zen and Time Attack are implemented. [Daily Challenge](DAILY_CHALLENGE.md)

## Zen and Time Attack v1

Both open from home and list the free games compatible with the mode: 24 for Zen and Color Conflict, Reaction Tap and Dual Task for Time Attack. Zen opens every game self-paced. Time Attack opens Color Conflict and Dual Task with their timed pace already selected; Reaction Tap is always timed. History keeps self-paced and timed sessions apart, so the two modes' scores are never compared. If an unfinished session exists, the game resumes it with the pace it started with. Chrome verified both lists and the pace Color Conflict starts on in each mode. [Screen](../lib/features/modes/pace_mode_screen.dart) · [Tests](../test/pace_mode_test.dart) · [Chrome harness](../tools/qa/pace_mode_smoke.py) · [Time Attack](audit-evidence/web-time-attack-en.png) · [Zen, Vietnamese dark](audit-evidence/web-zen-vi-dark.png)

<!-- mode-matrix:start -->
| Mode | Runs today | Compatible games | Not compatible |
| --- | --- | --- | --- |
| dailyTraining | Yes | 9 | 146 games; see the rule |
| quickTraining | Not yet | 155 | None |
| deepTraining | Not yet | 155 | None |
| skillFocus | Not yet | 155 | None |
| freePlay | Yes | 155 | None |
| endless | Not yet | 138 | LAN01, LAN02, MEM14, LOG20, LAN03, LAN04, LAN05, LAN06, LAN07, LAN08, LAN09, LAN10, LAN11, LAN12, LAN13, LAN14, LAN15 |
| zen | Yes | 154 | SPD01 |
| timeAttack | Yes | 24 | 131 games; see the rule |
| dailyChallenge | Yes | 155 | None |
| weeklyChallenge | Yes | 155 | None |
| brainMarathon | Not yet | 155 | None |
| personalBest | Not yet | 155 | None |
| assessment | Yes | 1 | 154 games; see the rule |
| campaign | Not yet | 155 | None |
| practice | Yes | 155 | None |
| localDuel | Not yet | 155 | None |
<!-- mode-matrix:end -->
