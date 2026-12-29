# Welcome film: design contract

A film of about 34 seconds before the first Home, and again from Settings > Watch the intro. It plays by itself; Next and Skip make it as short as the player wants. The player does nothing in it: no try-it, no choice, no form. Second version of 29/12/2026: the owner found the first one showed too few features. Third version of 30/12/2026: shorter (44 to 34 seconds); climb and score became one chapter, the two players pass the block once, everything runs a little faster. Code: `lib/features/welcome/`. Parts of the logo: `tools/asset_pipeline/cut_welcome_film.py`.

**Job:** show a stranger what playing here feels like. **Primary action:** Next, and Let's play on the last chapter, which only opens Home. **Signature:** one hero, the orange block that sits loose in the head of the app icon. Everything unfolds from it, and it ends back in its place.

| Chapter | What the block does | What is real |
| --- | --- | --- |
| Meet | The other blocks fly into the empty head; the hero lands, pops out again and the app icon is complete | The logo's own art, taken apart |
| Play | Becomes a tile of Memory Grid, then the odd one out, then a sum; each right answer throws a block on the shelf and the row locks into ×3 | The in-game pieces, tones and shelf of `lib/games/framework/play/` |
| Choose | Bursts into a wall of game cards; the ten skills roll through its stand and the cards turn over to other games | Library, favourites, Skill Focus; the skills' own pictures |
| Daily Training | Hops over the day's games and lights the streak flame | A day's plan (`DailyTrainingPlan.activityCount`), one finished game keeps the streak |
| Climb | Up four steps, each with a larger board; the score counts up with every step and earns a star | Adaptive difficulty, Brain Score, activity, personal records |
| Ways to play | Flies between two players who score, while the board turns through the modes | Daily puzzles and challenge, Endless, Campaign, Skill Focus, Local Duel, with their icons from Modes |
| Garden | Hops from plot to plot and something comes up behind it | Mind Garden with its own painted things |
| Grow | Climbs level medals and badges, then drops into the head | Level tiers, achievements, offline play |

## Rules

- No number of games, skills or items, and nothing about Premium: the film must stay true when more is added.
- Marks of features are the app's own flat icons; painted art is for things large enough to look at.
- No claim that playing improves the brain. No feature that does not exist.
- The picture is a function of one clock (`FilmTimes`), so pause, Next, tests and reduced motion all show true frames. Nothing loops; the last frame rests.
- Painted art for pictures; the only drawn pieces are the ones the games themselves draw.
- **HUD** like a game: pause, a thin line, Skip. Next runs the clock ahead to the next chapter instead of cutting.
- **Reduced motion or effects off:** each chapter is its finished picture; only Next moves on. **Screen reader:** the film stops at the end of each chapter and the caption is announced.
- Back goes one chapter back, then leaves. Left and right arrows move, Esc skips. The film stops while the app is in the background.
- Phone: picture, caption, button. From 720 wide in a landscape window, or a phone on its side: picture beside caption. The caption keeps the height of the longest one; at large text it scrolls and the button stays.
- **Into Home:** Home is laid out behind the resting last picture; then the orange block opens like a lens and Home comes through (720 ms, a 120 ms fade with reduced motion).
- Seen once: flag `welcome_seen` in `app_state`, kept on the device. If it cannot be read, Home opens.

Rejected: separate illustrated pages, a persona or goal question, a sample game to play, confetti on every step, saturated grounds during play.

## Checks

`test/welcome_film_test.dart` (play-through, controls, reduced motion, screen reader, every language at four sizes, the gate) and `test/settings_screen_test.dart` (replay). Pictures and a film: `tool/welcome_film_test.dart`. Not measured yet: frame times on a real phone.
