# Production audit handoff

## Current state

The supplied workspace contained two identical copies of the Cognivia directive and no application. Memory Grid is now playable and saves each scored round in a local SQLite database. Android process restart and Chrome reload recovered the correct round and saved result. One game is playable. Zero are production-accepted. The release decision is no-go. [Audit](PRODUCTION_AUDIT.md) · [Task manifest](task_manifest.json) · [Storage and migrations](STORAGE_AND_MIGRATIONS.md)

Application entry is `lib/main.dart`. The app shell is in `lib/app/`. Memory Grid rules and rendering live in `lib/games/memory/`. EN and VI catalogs live in `lib/l10n/`. Flutter generates the ignored `lib/l10n/generated/` files from the checked-in ARB files. Original launcher artwork is reproducible with `python tools/asset_pipeline/render_app_icons.py`. [Asset provenance](../assets/manifest.json)

## Resume with AUD-004

1. Run `flutter pub get --offline`, `flutter gen-l10n`, and `flutter test --no-pub --coverage --reporter expanded` at the workspace root. Use ordinary `flutter pub get` if the pub cache is empty. The verified versions are Flutter 3.44.9 and Dart 3.12.2. Keep the Windows release build and the Flutter native test run sequential because both use the SQLite native asset staging directory.
2. Implement the §18 backup and restore contract using the existing `memory_sessions` schema as the first payload. Start with a bounded, versioned, checksummed format and a validated preview. Keep the read and validation stages separate from the write transaction. Test malformed and oversized payloads, schema mismatch, duplicate imports, idempotent merge, and rollback on failure.
3. Exercise the first actual schema upgrade against a saved v1 fixture. Verify Web can reopen after the app origin becomes unreachable once app asset caching is in place. Browser persistence and app asset availability are separate requirements. [Cross-platform Drift guidance](https://drift.simonbinder.eu/platforms/web/)
4. Continue the remaining nine reference games in §23 where their work is independent. Keep acceptance evidence per game. Review English and Vietnamese copy and device accessibility before counting MEM01 toward release.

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

Chromium smoke needs Chrome and Python Playwright 1.64.0. Art regeneration needs Pillow. The Android smoke script toggles networking on the selected emulator for the test and restores it afterward. Use an emulator profile with no unfinished Memory Grid session. Captures go to `build/audit-evidence/` by default. The 19-test suite and both smoke harnesses passed. Windows launch created a native window. iOS build and runtime require a macOS/Xcode environment.

## Release blockers still open

- Catalog and modes are incomplete. One playable game leaves 154 required mechanics and 24 more free games.
- Android and Chrome recovered saved rounds and results. Migrations, backup/import, Web offline relaunch, and broader storage recovery are still open.
- Subscription products, sandbox accounts, owner-approved identifiers, production signing, trademark/legal materials, and store submissions remain external release steps. The project uses the Flutter template's local debug signing path for Android QA.
- Physical device audio, screen readers, input timing, frame profiles, native-speaker review, end-to-end progression and garden verification, and the production coverage matrix are pending.
