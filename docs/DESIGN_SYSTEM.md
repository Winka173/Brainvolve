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
