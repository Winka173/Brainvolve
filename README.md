# Brainvolve

Brainvolve (working title Cognivia, still the Dart package name) is the product specified in this workspace. Memory Grid and Logic Grid are playable reference games.

Use Flutter 3.44.9 and Dart 3.12.2 for the verified development baseline.

```powershell
flutter pub get
flutter gen-l10n
flutter analyze --no-pub
flutter test --no-pub --coverage
flutter run -d chrome
```

See the [production audit](docs/PRODUCTION_AUDIT.md), [game registry](docs/GAME_REGISTRY.md), and [handoff](docs/NEXT_ACTIONS.md) for verified scope, platform build commands, and release blockers.

Use `python tools/build_web.py` to create the offline Web release in `build/web`. Its first visit caches the bundled application assets. From Home, **Progress backup** exports or restores saved Memory Grid sessions. [Storage and offline Web](docs/STORAGE_AND_MIGRATIONS.md)
