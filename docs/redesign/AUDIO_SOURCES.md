# Audio sources

| File | Source file | Author | Licence | Source |
| --- | --- | --- | --- | --- |
| `assets/audio/skill_memory.wav` | `glass_002.wav` | Kenney (kenney.nl) | CC0 1.0 | [Calinou/kenney-interface-sounds@4596a49](https://github.com/Calinou/kenney-interface-sounds/blob/4596a49eaf5a533948d49a47467f606bcdea70ff/addons/kenney_interface_sounds/glass_002.wav) |
| `assets/audio/skill_logic.wav` | `confirmation_001.wav` | Kenney (kenney.nl) | CC0 1.0 | [Calinou/kenney-interface-sounds@4596a49](https://github.com/Calinou/kenney-interface-sounds/blob/4596a49eaf5a533948d49a47467f606bcdea70ff/addons/kenney_interface_sounds/confirmation_001.wav) |
| `assets/audio/skill_attention.wav` | `select_003.wav` | Kenney (kenney.nl) | CC0 1.0 | [Calinou/kenney-interface-sounds@4596a49](https://github.com/Calinou/kenney-interface-sounds/blob/4596a49eaf5a533948d49a47467f606bcdea70ff/addons/kenney_interface_sounds/select_003.wav) |
| `assets/audio/skill_math.wav` | `drop_002.wav` | Kenney (kenney.nl) | CC0 1.0 | [Calinou/kenney-interface-sounds@4596a49](https://github.com/Calinou/kenney-interface-sounds/blob/4596a49eaf5a533948d49a47467f606bcdea70ff/addons/kenney_interface_sounds/drop_002.wav) |
| `assets/audio/skill_spatial.wav` | `maximize_003.wav` | Kenney (kenney.nl) | CC0 1.0 | [Calinou/kenney-interface-sounds@4596a49](https://github.com/Calinou/kenney-interface-sounds/blob/4596a49eaf5a533948d49a47467f606bcdea70ff/addons/kenney_interface_sounds/maximize_003.wav) |
| `assets/audio/skill_speed.wav` | `tick_002.wav` | Kenney (kenney.nl) | CC0 1.0 | [Calinou/kenney-interface-sounds@4596a49](https://github.com/Calinou/kenney-interface-sounds/blob/4596a49eaf5a533948d49a47467f606bcdea70ff/addons/kenney_interface_sounds/tick_002.wav) |
| `assets/audio/skill_language.wav` | `pluck_001.wav` | Kenney (kenney.nl) | CC0 1.0 | [Calinou/kenney-interface-sounds@4596a49](https://github.com/Calinou/kenney-interface-sounds/blob/4596a49eaf5a533948d49a47467f606bcdea70ff/addons/kenney_interface_sounds/pluck_001.wav) |
| `assets/audio/skill_problem_solving.wav` | `confirmation_003.wav` | Kenney (kenney.nl) | CC0 1.0 | [Calinou/kenney-interface-sounds@4596a49](https://github.com/Calinou/kenney-interface-sounds/blob/4596a49eaf5a533948d49a47467f606bcdea70ff/addons/kenney_interface_sounds/confirmation_003.wav) |
| `assets/audio/skill_patterns.wav` | `glass_005.wav` | Kenney (kenney.nl) | CC0 1.0 | [Calinou/kenney-interface-sounds@4596a49](https://github.com/Calinou/kenney-interface-sounds/blob/4596a49eaf5a533948d49a47467f606bcdea70ff/addons/kenney_interface_sounds/glass_005.wav) |
| `assets/audio/skill_multitasking.wav` | `switch_002.wav` | Kenney (kenney.nl) | CC0 1.0 | [Calinou/kenney-interface-sounds@4596a49](https://github.com/Calinou/kenney-interface-sounds/blob/4596a49eaf5a533948d49a47467f606bcdea70ff/addons/kenney_interface_sounds/switch_002.wav) |
| `assets/audio/miss.wav` | `error_006.wav` | Kenney (kenney.nl) | CC0 1.0 | [Calinou/kenney-interface-sounds@4596a49](https://github.com/Calinou/kenney-interface-sounds/blob/4596a49eaf5a533948d49a47467f606bcdea70ff/addons/kenney_interface_sounds/error_006.wav) |

All files come from Kenney's Interface Sounds 1.0 pack (https://kenney.nl/assets/interface-sounds), in the lossless WAV conversion published by Calinou. They are unmodified apart from renaming. The CC0 licence text is bundled as `assets/audio/LICENSE-Kenney-Interface-Sounds.txt`; credit is optional and given here. Each file's SHA-256 is pinned in `assets/manifest.json`.

## Ambient music

| File | Author | Licence | Source |
| --- | --- | --- | --- |
| `assets/audio/ambient_relaxing_loop.ogg` | isaiah658 | CC0 1.0 | [Ambient Relaxing Loop on OpenGameArt](https://opengameart.org/content/ambient-relaxing-loop), file `Ambient-Loop-isaiah658.ogg`, unmodified and renamed |
| `assets/audio/ambient_calm_loop.mp3` | wipics | CC0 1.0 | [Calm Loop on OpenGameArt](https://opengameart.org/content/calm-loop), file `Relaxing.mp3`, unmodified and renamed |
| `assets/audio/ambient_relax_background.ogg` | joaquinton | CC0 1.0 | [relax_background1 on OpenGameArt](https://opengameart.org/content/relaxbackground1), file `relax_background1.ogg`, unmodified and renamed |
| `assets/audio/ambient_heavenly_loop.ogg` | isaiah658 | CC0 1.0 | [Heavenly Loop on OpenGameArt](https://opengameart.org/content/heavenly-loop), file `Heavenly Loop.ogg`, unmodified and renamed |

Used as optional loops in Zen (the player picks one), off by default, at 35% volume. Credit is not required by the author but is given here.

The same four loops serve as optional in-game music, one per group of skills: memory and patterns use Heavenly Loop; logic and problem solving use Calm Loop; attention, speed and multitasking use Ambient Relaxing Loop; math, spatial and language use relax_background1. In-game music is off by default and plays at 25% volume.

## Drum Beat sounds (generated)

`assets/audio/drum_hit.wav` and `assets/audio/drum_click.wav` were synthesised for Brainvolve with a short Python script (a pitch-swept sine with decay, and a 1.6 kHz tick). No recordings or third-party samples were used.

- miss.wav (Dec 2026): replaced Kenney error_006 with an in-repo synthesised soft two-note 'bong' (G4 -> Eb4, 0.36 s, 24 kHz mono, peak ~9.5k), CC0, no third-party material.
