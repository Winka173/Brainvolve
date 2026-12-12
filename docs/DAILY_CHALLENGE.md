# Daily Challenge

Open **Daily Challenge** from home to play the day's shared game and puzzle. Everyone who opens it on the same local date gets the same game and the same seeded deck. The game can be replayed as often as the player likes, and the screen shows the best score for that puzzle. [Model](../lib/features/challenge/daily_challenge.dart) · [Screen](../lib/features/challenge/daily_challenge_screen.dart) · [Tests](../test/daily_challenge_test.dart) · [Chrome harness](../tools/qa/daily_challenge_smoke.py)

## Version 2 rules

- **Calendar policy.** The day is the device's local calendar date when the screen opens, counted as days since 1 January 1970. Opening just after midnight and just before the next midnight gives the same challenge. A timezone or clock change can show a different day's challenge; that is allowed because challenges give no extra rewards.
- **Pool and order.** The pool is all 25 free games. Version 1 left out Memory Grid, which could not yet open a set puzzle; version 2 adds it, so dates map to new games and seeds. The order is fixed per version. Each cycle of 25 days shows every pool game once, in a shuffled order per cycle, so a game never repeats inside a cycle.
- **Seed.** `seed = (day × 2654435761 + version × 40503) mod 1,000,000,000 + 1`, valid for every game. The Chrome harness recomputes it independently from this formula.
- **Results.** The best result is the highest score among completed sessions of the day's game that used the day's seed, found directly in local SQLite. No schema change or migration was needed, and backups carry the sessions as before.
- **Rewards.** Challenge sessions earn their usual rewards once, like any session. There is no separate challenge reward, so replays and clock changes cannot duplicate rewards.
- **Unfinished sessions.** If the player has an unfinished session of the day's game with a different puzzle, a dialog offers to discard it and play today's puzzle, or to resume it, which then does not count for the challenge.

## Weekly Challenge v1

The same screen shows the week's challenge below the daily one. Weeks run Monday to Sunday on the local calendar, counted from Monday 29 December 1969. Each cycle of 25 weeks uses every pool game in a shuffled order. If the weekly game would match the daily game of the week's Monday, the next game in that cycle's order is used. `seed = (week × 2246822519 + version × 3266489917) mod 1,000,000,000 + 1`. Results, rewards and unfinished sessions follow the daily rules.

Changing the pool, its order or a seed formula requires a new version.

## Verification

Unit tests check that the pool is free, seedable and compatible; that every cycle shows each game once over 600 cycles; that seeds stay in range; and that the local date decides the challenge. A storage test completes real sessions and confirms the best score is found only for the matching game and seed. Weekly tests check the Monday-to-Sunday boundary, 2,000 weeks of games that differ from the week's first daily, and seed range. A widget test in Vietnamese at 200% text confirms both cards open their game with their own seed and the statuses update on return.

Chrome fixed the browser clock at 11 December 2026. With version 2 it found Shape Sequence and puzzle 955038285, matching the formula at 09:00 and at 23:50, and a different puzzle on 12 December. The weekly puzzle matched its formula and changed on Monday 14 December. Play opened the game and back returned an unplayed status. Vietnamese dark showed the same puzzle, and there were no external requests. [English](audit-evidence/web-daily-challenge-en.png) · [Vietnamese dark](audit-evidence/web-daily-challenge-vi-dark.png)

## Open

A per-day result history, and showing the challenge for premium games once purchases exist.
