# Mode compatibility matrix

The product spec lists 16 modes and says that not every game supports every mode. The matrix is computed from each game's catalog capabilities. A test rebuilds the table below and fails when it drifts from the catalog. Rewrite it with `UPDATE_MODE_MATRIX=1 flutter test --no-pub test/mode_matrix_test.dart`. [Rules](../lib/games/framework/game_definition.dart) · [Drift test](../test/mode_matrix_test.dart)

## Rules

- **Zen** removes time pressure, so it needs a self-paced scored pace. Reaction Tap is inherently timed and has no equivalent untimed alternative.
- **Time Attack** needs a timed scored pace with response deadlines. Zen and Time Attack scores are recorded separately and never compared.
- **Endless** needs unbounded generation. Games that draw from finite authored content (Word Builder, Anagram, Detective Logic, Story Recall and LAN03–LAN15) would repeat items, so they are excluded.
- **Assessment** needs a validated measure. Only MAT01 Quick Addition has fixed conditions and delayed scoring.
- **Daily Training v1** keeps its existing rule: free, self-paced and eligible for the plan.
- **Quick Training, Deep Training, Skill Focus, Free Play, Daily Challenge, Weekly Challenge, Brain Marathon, Personal Best, Campaign, Practice and Local Duel** replay a seeded deck, so every game is compatible. Daily and Weekly Challenge v1 pick one free game per local date or Monday-start week, each with a versioned seed. Local Duel will give both players the same seeded deck on one device, taking turns.

"Runs today" marks modes the app can launch now. The others are part of the design matrix but not implemented yet; All 16 modes run today. Every mode except Daily Challenge and Daily Training starts from the home Modes hub. [Daily Challenge](DAILY_CHALLENGE.md)

## Zen and Time Attack v1

Both open from home and list the free games compatible with the mode: 24 for Zen and Color Conflict, Reaction Tap and Dual Task for Time Attack. Zen opens every game self-paced. Time Attack opens Color Conflict and Dual Task with their timed pace already selected; Reaction Tap is always timed. History keeps self-paced and timed sessions apart, so the two modes' scores are never compared. If an unfinished session exists, the game resumes it with the pace it started with. Chrome verified both lists and the pace Color Conflict starts on in each mode. [Screen](../lib/features/modes/pace_mode_screen.dart) · [Tests](../test/pace_mode_test.dart) · [Chrome harness](../tools/qa/pace_mode_smoke.py) · [Time Attack](audit-evidence/web-time-attack-en.png) · [Zen, Vietnamese dark](audit-evidence/web-zen-vi-dark.png)

## Local Duel v1

Two players take turns on one device with the same game and seed. Pick one of the 25 free games and the duel draws a random seed. The first two completed sessions of that game with that seed after the duel starts count as Player 1's and Player 2's, read straight from saved sessions. Scores compare as percentages, with ties allowed. The open duel is saved, so after a restart the duel list offers to resume it. Chrome played a real Quick Addition duel: both players got the same twelve sums, Player 1 scored 100 and Player 2 75 after three deliberate misses, and the duel named Player 1 the winner. [Screens](../lib/features/modes/local_duel_screen.dart) · [Tests](../test/local_duel_test.dart) · [Chrome harness](../tools/qa/local_duel_smoke.py) · [Result](audit-evidence/web-local-duel-en.png)

## Personal Best and Skill Focus v1

Personal Best lists the free games with each game's best result. After a game, it says whether that session set a new personal best. A record only counts against the same tier, pace, variant and score version, so different conditions are never compared. Skill Focus is the same list with a skill picker that keeps it to one skill. Chrome played real Quick Addition sessions: 83/100 set a new best, a 67/100 rerun kept it, and Skill Focus on Language listed only Word Builder and Anagram. [Screen](../lib/features/modes/personal_best_screen.dart) · [Tests](../test/personal_best_test.dart) · [Chrome harness](../tools/qa/personal_best_smoke.py) · [New best](audit-evidence/web-personal-best-en.png)

## Quick Training, Deep Training and Brain Marathon v1

Each builds a seeded plan from the 25 free games when it opens. Quick Training is two games from different skills, aimed at 3 to 5 minutes. Deep Training is six different games with no skill twice in a row, aimed at 20 to 30 minutes. Brain Marathon is one game from each of the ten skills, in skill order. A step is done once its game is finished with the plan's seed after the plan started, read from saved sessions. The finished screen shows the active time measured across the games instead of promising a duration. The open plan is saved and resumes after a restart, with a button to start a new one. Chrome checked all three plans on the release web build and opened Quick Training's first game. [Plans](../lib/features/modes/playlist_mode.dart) · [Screen](../lib/features/modes/playlist_screen.dart) · [Tests](../test/playlist_mode_test.dart) · [Chrome harness](../tools/qa/modes_smoke.py) · [Quick Training](audit-evidence/web-quick-training-en.png)

## Endless and Campaign v1

Endless lists the 23 free games with unbounded generation (Word Builder and Anagram use a fixed word list and are left out). It plays a fresh seeded deck after every finished one and shows the decks finished and the average score; the run is not saved if the app closes. Campaign has ten chapters, one per skill, made of that skill's free games. A game is cleared by any saved result of at least 70%, and each chapter unlocks once the previous one is cleared. Progress is read from history, so it survives restarts and backups. Chrome finished a real Quick Addition deck in Endless and saw deck 2 offered. In the same profile, Campaign showed chapter 1 open and chapters 2 to 10 locked, so the math result did not skip ahead. [Endless](../lib/features/modes/endless_screen.dart) · [Campaign](../lib/features/modes/campaign.dart) · [Tests](../test/endless_campaign_test.dart) · [Chrome harness](../tools/qa/endless_campaign_smoke.py) · [Endless run](audit-evidence/web-endless-en.png) · [Campaign](audit-evidence/web-campaign-en.png)

## Unfinished sessions in seeded modes

Daily and Weekly Challenge, Local Duel, the training lists and Endless open games with a set puzzle. If the game has an unfinished session with a different puzzle, a dialog now asks first: discard it and play the mode's puzzle, or resume it as it is (a resumed session does not count for the mode). Only the unfinished session is deleted; finished results stay. Chrome left a Free Play Quick Addition session unfinished, saw the prompt in Local Duel, discarded it, and both players then got the same twelve sums. Memory Grid now opens a set puzzle too, so all 25 free games take part in the seeded modes. [Helper](../lib/features/modes/seeded_launch.dart) · [Tests](../test/seeded_launch_test.dart) · [Prompt](audit-evidence/web-seeded-unfinished-en.png)

## Saved mode runs

Schema v15 adds a `mode_runs` table that keeps one open run per seeded mode: the duel's game, seed and start time, a training plan's seed and start time, and an Endless run's game and base seed. Results still come from saved sessions, so a resumed run picks up exactly where it was. A run is cleared once it is finished. Runs are not part of backups. A version 14 database gains the table on upgrade. Chrome reloaded the page during Quick Training and got the same plan back. [Tests](../test/mode_runs_test.dart)

<!-- mode-matrix:start -->
| Mode | Runs today | Compatible games | Not compatible |
| --- | --- | --- | --- |
| dailyTraining | Yes | 9 | 153 games; see the rule |
| quickTraining | Yes | 162 | None |
| deepTraining | Yes | 162 | None |
| skillFocus | Yes | 162 | None |
| freePlay | Yes | 162 | None |
| endless | Yes | 142 | LAN01, LAN02, MEM14, LOG20, LAN03, LAN04, LAN05, LAN06, LAN07, LAN08, LAN09, LAN10, LAN11, LAN12, LAN13, LAN14, LAN15, LAN18, LAN19, LAN22 |
| zen | Yes | 161 | SPD01 |
| timeAttack | Yes | 24 | 138 games; see the rule |
| dailyChallenge | Yes | 162 | None |
| weeklyChallenge | Yes | 162 | None |
| brainMarathon | Yes | 162 | None |
| personalBest | Yes | 162 | None |
| assessment | Yes | 1 | 161 games; see the rule |
| campaign | Yes | 162 | None |
| practice | Yes | 162 | None |
| localDuel | Yes | 162 | None |
<!-- mode-matrix:end -->
