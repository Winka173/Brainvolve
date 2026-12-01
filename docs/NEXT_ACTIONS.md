# Production audit handoff

## Current state

The supplied workspace contained two identical copies of the Cognivia directive and no application. The first increment initialized a local Git repository and four Flutter runners, implemented the free MEM01 Memory Grid reference game, and resolved the Web font fetch and the moving-board defect. One game is playable. Zero are production-accepted. The release decision is no-go. [Audit](PRODUCTION_AUDIT.md) · [Task manifest](task_manifest.json)

Application entry is `lib/main.dart`. The app shell is in `lib/app/`. Memory Grid rules and rendering live in `lib/games/memory/`. EN and VI catalogs live in `lib/l10n/`. Flutter generates the ignored `lib/l10n/generated/` files from the checked-in ARB files. Original launcher artwork is reproducible with `python tools/asset_pipeline/render_app_icons.py`. [Asset provenance](../assets/manifest.json)

## Resume with AUD-004

1. Run `flutter pub get --offline`, `flutter gen-l10n`, and `flutter test --no-pub --coverage --reporter expanded` at the workspace root. Use ordinary `flutter pub get` if the pub cache is empty. The verified versions are Flutter 3.44.9 and Dart 3.12.2.
2. Add a versioned local attempt and checkpoint store behind an injected interface. Start with the first scored Memory Grid session and record game ID, seed and generator version, tier, preview mode, completed round index, raw metrics, scoring version, and stable session ID. Save at round boundaries and make completion retries idempotent within a transaction. Keep practice excluded from scored history.
3. Confirm the session survives a process restart after the first scored round. The current Android release-mode build returns to the landing screen when force-stopped on round two and relaunched. Add duplicate completion, malformed checkpoint, and transaction failure cases. For Web, pin the SQLite WASM and worker to their package versions, exercise browser storage fallbacks and distinct tabs, and disclose an unavailable durable store in the interface. [Cross-platform Drift guidance](https://drift.simonbinder.eu/platforms/web/)
4. Resume the remaining nine reference games in §23 after the shared persistence and game contracts are ready. Keep acceptance evidence per game. Review English and Vietnamese copy and device accessibility before counting MEM01 toward release.

## Reproduce verified checks

```powershell
flutter analyze --no-pub
flutter test --no-pub --coverage --reporter expanded
dart run tools/validation/replay_memory_grid.dart 1 starter
flutter build apk --release --no-pub --target-platform android-arm64,android-x64
adb -s emulator-5558 install -r build/app/outputs/flutter-apk/app-release.apk
python tools/qa/android_smoke.py --emulator emulator-5558
flutter build web --no-pub --no-web-resources-cdn
python tools/qa/web_smoke.py
flutter build windows --release --no-pub
```

Chromium smoke needs Chrome and Python Playwright 1.64.0. Art regeneration needs Pillow. The Android smoke script toggles networking on the selected emulator for the test and restores it afterward. Captures go to `build/audit-evidence/` by default. Pass `--evidence docs/audit-evidence` to replace the audited captures. The 11-test suite and both smoke harnesses passed. Windows launch created a native window. iOS build and runtime require a macOS/Xcode environment.

## Release blockers still open

- Catalog and modes are incomplete. One playable game leaves 154 required mechanics and 24 more free games.
- Native gameplay works offline before process termination. Checkpoints, durable results, migrations, backup/import, Web offline relaunch, and storage recovery are still open.
- Subscription products, sandbox accounts, owner-approved identifiers, production signing, trademark/legal materials, and store submissions remain external release steps. The project uses the Flutter template's local debug signing path for Android QA.
- Physical device audio, screen readers, input timing, frame profiles, native-speaker review, end-to-end progression and garden verification, and the production coverage matrix are pending.
