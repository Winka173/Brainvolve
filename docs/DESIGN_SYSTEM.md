# Cognivia design system

The shipped reference screens use one Material theme, Roboto with Vietnamese glyphs, geometric illustrations, and quiet, readable feedback. Home and all five primary destinations share the warm light surfaces, ink typography and green primary action. The dark and high-contrast variants use the same layout and typography. [Theme source](../lib/core/design/cognivia_theme.dart) · [Home](audit-evidence/web-home-en.png) · [Dark Vietnamese training](audit-evidence/web-primary-navigation-train-vi-dark.png)

| Element | Implemented convention |
| --- | --- |
| Regular light | Warm `#F8F7F2` surface, ink `#272E3C` text, green `#235844` primary action, lavender `#E7E0F4` supportive surface |
| Regular dark | `#1B211E` surface, `#F1F2EA` primary text, light mint primary, deeper lavender for supporting information |
| Enhanced contrast | Shared generated palettes with stronger outlines, selectable in Settings and activated by supported device contrast settings |
| Typography | Roboto variable. Bold product and scene headings, compact action labels, generous body line height and system text scale |
| Controls | Primary buttons use 48 × 52 logical-pixel minimums. Responsive wrapping keeps labels and touch targets available |
| Motion | Nonessential theme and navigation transitions respect reduced motion. Timed challenge cues and scoring timers retain their own lifecycle checks |
| Imagery | Original static geometry for the Memory Grid hero and in-game boards. Mind Garden uses original programmatic decor and a labeled editor |

Individual games retain mechanic-specific visual cues and report accessible names that describe the board. The shared contrast tests cover seven role pairs in each brightness mode. Further release work includes reviewed goldens, per-game contrast and art reviews, a fuller motion token system, and physical contrast, focus and input validation. [Accessibility matrix](ACCESSIBILITY_MATRIX.md) · [Asset manifest](../assets/manifest.json) · [Release checklist](RELEASE_CHECKLIST.md)
