# Cognivia design system

The app uses the "Geometric Playground" direction approved by the owner in December 2026: warm neutral surfaces, an indigo brand colour, Be Vietnam Pro (bundled, OFL) and one strong colour per skill. Each game has a flat "Flat Candy" illustration. Home leads with the day's training, the library is an illustrated grid, and play screens take their game's skill colour. [Theme](../lib/core/design/cognivia_theme.dart) · [Skill colours](../lib/core/design/skill_palette.dart) · [Illustrations](redesign/ART_PROMPTS.md) · [Screens](redesign/app/)

| Element | Implemented convention |
| --- | --- |
| Regular light | Warm `#F7F5F0` surface, ink `#17181C` text, indigo `#4338CA` primary action, white cards, lilac and peach containers |
| Regular dark | `#0E1116` surface, `#F1F1EE` primary text, periwinkle `#A5B4FC` primary, `#151922` cards |
| Enhanced contrast | Shared generated palettes with stronger outlines, selectable in Settings and activated by supported device contrast settings |
| Typography | Be Vietnam Pro 400-800 with Roboto fallback; heavy headings, tabular figures for scores, system text scale |
| Controls | Primary buttons use 48 × 52 logical-pixel minimums. Responsive wrapping keeps labels and touch targets available |
| Motion | Nonessential theme and navigation transitions respect reduced motion. Timed challenge cues and scoring timers retain their own lifecycle checks |
| Imagery | 10 skill and 155 game illustrations in the Flat Candy style (flat rounded shapes, 4-5 candy colours, no text), generated with Codex CLI and pending owner art and legal review; in-game boards stay procedural |
| Skill colours | Memory violet, logic blue, attention orange, math yellow, spatial teal, speed red, language pink, problem solving green, patterns indigo, multitasking cyan; used on cards, play bars, results and filters |

Individual games retain mechanic-specific visual cues and report accessible names that describe the board. The shared contrast tests cover seven role pairs in each brightness mode. Further release work includes reviewed goldens, per-game contrast and art reviews, a fuller motion token system, and physical contrast, focus and input validation. [Accessibility matrix](ACCESSIBILITY_MATRIX.md) · [Asset manifest](../assets/manifest.json) · [Release checklist](RELEASE_CHECKLIST.md)

## Interaction and motion (December 2026)

- **Answer feedback** (shared choice games): right answers bounce slightly and spark in the skill colour, wrong answers shake briefly, a new round slides in, and three or more right in a row show a ×N badge that is never scored. All of it is off with reduced motion. [Source](../lib/games/framework/answer_feedback.dart)
- **Haptics**: system patterns only (selection, light for right, medium for miss), with a separate Vibration setting stored on the device. [Source](../lib/core/audio/haptics.dart)
- **Transitions**: fade-through between the bottom tabs, Material fade-forwards pages on Android, Windows and Linux, Cupertino pages on Apple platforms, and the game illustration flies from its card to the setup banner (Hero `art-<id>`).
- **Timed games**: a deadline bar drains and turns red in the last three seconds; scoring still uses the run's own clock.
- **Home**: greeting, live Today progress (ring, ticks, Start/Continue/Done), a 2-minute session chip and a nudge toward the least-recent skill.
- **Streak**: one finished session counts for the day, up to two rest days a week keep the streak, and a sheet shows a 12-week calendar and milestones. [Source](../lib/features/insights/streak.dart)
- **Achievements and skill radar**: personal goals and average in-app score per skill, compared only with the player's own history.
- **Library**: favourites (long press), recently played, sort by skill, name or recency, and New badges.
- **Round 2 additions**: per-skill answer sounds and an optional Zen loop (sources in `redesign/AUDIO_SOURCES.md`), result sharing, a manage-subscription link, an Android home-screen widget, app-icon shortcuts, a Lexend easier-reading font option, skill pages, a weekly free premium game, a first-run "try a game" card, drag in Water Sort, Sentence Order and Order Puzzle, a side navigation rail from 840 px, comparisons with earlier sessions on results, and a Timed ×1.5 pace stored apart from regular timed play.
- **Round 3 (feel)**: motion tokens converted from Material 3 Expressive springs (`lib/core/design/motion.dart`), an Effects setting (full, light, off), score count-up that any tap completes and that stays under about a second, confetti only for a perfect score or a personal best (with varied patterns), answer sounds that rise a semitone per right answer in a row with ±3% variation, Android CONFIRM/REJECT haptics, a personal-best haptic flutter, press-scale cards, lifted drags with drop ticks, a board outline on right answers, a five-in-a-row cheer, a first-tap hint, one-tap Play again, the last tier remembered, pull-to-refresh on home, an abstract mascot that reacts once, lazy library rows and repaint boundaries (frame timings in `PERFORMANCE.md`). Store kit in `store/` and a static catalog site in `site/`.
- **Follow-up**: graded options show a green tick on the right answer and a red cross on a wrong pick (`ChoiceMark`); swipe boards lean toward the finger and spring back with the release velocity, and a quick flick counts as a move; optional in-game music uses one CC0 loop per skill group.
