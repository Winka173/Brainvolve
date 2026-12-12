# Redesign illustrations

All skill and game illustrations in `assets/art/` were generated with OpenAI image generation through Codex CLI 0.177.3 (`codex exec`), then downscaled to 384 px WebP. No third-party images were used as input; later images used the first generated `memory` image as the style reference. Release still needs owner art review and legal sign-off (see `assets/manifest.json`).

Shared style prompt: soft 3D clay-like rounded geometric shapes, gentle studio lighting, subtle shadows, centred balanced composition, plain solid background in the skill colour, no characters, no text, no letters, no digits, no logos.

Skill colours: memory violet #8b5cf6, logic blue #3b82f6, attention orange #f97316, math yellow #eab308, spatial teal #14b8a6, speed red #ef4444, language pink #ec4899, problem solving green #22c55e, patterns indigo #6366f1, multitasking cyan #06b6d4.

Each skill and game image adds one motif to that prompt, for example "a 3x3 grid of rounded tiles where three tiles glow white" (memory), "three rounded pegs with stacked rounded discs of decreasing size" (Tower of Hanoi) or "rounded glass test tubes holding layered coloured liquid" (Water Sort). The 25 free games have their own image; premium games use their skill image until they get one.
