# Rive sources

All three files come from the Rive Marketplace, where every file is shared under CC BY 4.0. They are used unmodified (only renamed), credited in the app under Settings > Credits, and their SHA-256 digests are pinned in `assets/manifest.json`.

| File | Title | Author | Licence | Changes |
| --- | --- | --- | --- | --- |
| `assets/rive/gummo.riv` | [Gummo: interactive blob mascot with 10 moods](https://rive.app/marketplace/29301-55491-gummo-interactive-blob-mascot-with-10-moods/) | charmotion | [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/) | Unmodified, renamed |
| `assets/rive/streak_fire.riv` | [Fire](https://rive.app/marketplace/16671-31362-fire/) | margaritas | [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/) | Unmodified, renamed |
| `assets/rive/confetti.riv` | [Confetti Animation](https://rive.app/marketplace/15318-28910-confetti-animation/) | sergeyz-GVQH4 | [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/) | Unmodified, renamed |

Use in the app:
- Gummo plays Dot (state machine `CharacterViewModelMachine`, view-model number `mood`: 2 wave, 1 happy, 4 sad, 9 attention; bool `accents`).
- Fire replaces the lit flame on the streak pill.
- Confetti plays for about 2.4 seconds over a perfect-score result.

Every Rive asset has a code-drawn fallback, used when the Rive runtime cannot start (including widget tests), while a file loads or fails, and whenever motion is reduced or the Effects setting is off.

"States of success" by Thommik was considered and dropped because its artboard includes demo text and buttons.

Rive runs on Android and iOS only. The web build keeps the code-drawn versions because the web runtime downloads its WebAssembly from a CDN, which the offline build must not do. Android needs `dart run rive_native:setup --platform android` once per machine before building.
