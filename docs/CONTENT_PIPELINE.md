# Procedural and authored content

The playable catalog uses pure Dart game rules and deterministic integer seeds. Game definitions point to stable generator and score versions. The game registry links each rule source, replay command and independent verification. Word Builder additionally records an independent lexicon version. [Game registry](GAME_REGISTRY.md) · [Typed catalog](../lib/games/framework/game_definition.dart)

For a changed generator, preserve the published version's exact replay or migrate the saved state deliberately. Add a deterministic seed regression, validate the complete generated result before counting it, and test the declared difficulty bands and user-facing dimensions. The current suite combines enumeration, path replay, exact word and arithmetic checks, schedule balance, and independent browser solvers. Keep single-answer fixtures within the game's constrained hypothesis grammar or accept all legal solutions.

Run the pure Dart replay scripts under `tools/validation/`, the Flutter suite, and the corresponding Chrome and Android harnesses. The handoff lists exact commands. Preserve a reported failing seed or minimized fixture with its game ID and generator version. [Replay commands](NEXT_ACTIONS.md) · [Current measured sample sizes](QA_REPORT.md)

The bilingual Word Builder source contains independently authored reference lists. The current volume, coverage and review state are documented in the localization guide. The production content factory still needs curated fallback catalogs, broader content metadata, batch diversity and generation-cost checks, and sustained performance measurements on target devices. [Localization](LOCALIZATION_GUIDE.md)

Run `python tools/asset_pipeline/validate_assets.py` to check registered provenance, pinned files, and iOS launch image dimensions and visible alpha. `render_app_icons.py` produces the launcher variants and the iOS launch mark from the original generator. The audio generator writes the three reviewed reference clips. [Asset manifest](../assets/manifest.json) · [Audio sources](AUDIO_GUIDE.md)
