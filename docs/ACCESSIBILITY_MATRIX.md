# Accessibility matrix

All rows describe the current free reference implementations. A semantic label verified in a browser or emulator is recorded as a runtime capability. Physical TalkBack, VoiceOver, desktop assistive technology, external keyboards and switch access require device testing. [Acceptance evidence by game](REFERENCE_ACCEPTANCE.md)

| Game | Available cues and controls | Timing option | Additional QA needed |
| --- | --- | --- | --- |
| MEM01 | Coordinate descriptions, shape feedback, touch, pointer and keyboard | Self-paced preview and practice | Physical screen reader navigation, text expansion beyond the tested flows |
| LOG01 | Localized text clues, named assignment controls and readable conflict feedback | Self-paced | Full keyboard completion, focus order with larger text, physical screen readers |
| ATT02 | Written prompts, named color choices and optional ink-shape cue | Timed and self-paced | Hardware timing and comprehension of non-color cues with users |
| MAT01 | Localized expression, numeric answer field, keyboard submission and correction | Self-paced | Screen reader reading order and input method behavior on physical devices |
| SPA01 | Shape geometry and coordinate descriptions, reduced-motion reveal | Self-paced | Usability without vision and meaningful alternative mechanics |
| SPD01 | Word and symbol signal, touch and keyboard, untimed practice | Scored mode requires timing | Physical timing and audio/sensory alternatives |
| LAN01 | Localized tile labels, explicit feedback and Vietnamese graphemes | Self-paced | Screen readers, native vocabulary review and keyboard traversal |
| PRB02 | Shape-coded liquid layers, labeled tube contents and undo | Self-paced | Screen reader ordering and expanded-text navigation on devices |
| PAT01 | Shape, quantity and fill, coordinate descriptions and named options | Self-paced | Row/column traversal with assistive technology and full feedback review |
| MUL01 | Position labels, number labels, distinct response controls and independent outcome text | Untimed by default, optional timed cues | Accessibility of simultaneous cues, native timing and input latency |

Reference widget tests cover 200% text for multiple games. Browser captures include narrow dark Vietnamese language paths. Shared high contrast can be enabled in Settings and honors a supported device request. Six shared text pairs and one outline pair passed the enhanced palette checks in both brightness modes. Individual game colors, sound alternatives, compatible timed controls and complete device evidence remain open. [Prioritized findings](PRODUCTION_AUDIT.md#aud-038) · [Contrast tests](../test/high_contrast_theme_test.dart) · [Playwright and emulator harnesses](../tools/qa/)
