# Production audit handoff

## Current state

The supplied workspace contained two identical copies of the Cognivia directive and no application. Five free reference games are playable. Memory Grid, Logic Grid, Color Conflict and Quick Addition have durable checkpoints and manual backups. Mental Rotation has an exact geometry oracle, a reduced-motion reveal and a verified full round flow. Its durable recovery is open. Zero games are production-accepted. The release decision is no-go. [Audit](PRODUCTION_AUDIT.md) · [Task manifest](task_manifest.json) · [Storage and migrations](STORAGE_AND_MIGRATIONS.md)

Application entry is `lib/main.dart`. The app shell is in `lib/app/`. Memory Grid rules and rendering live in `lib/games/memory/`. EN and VI catalogs live in `lib/l10n/`. Flutter generates the ignored `lib/l10n/generated/` files from the checked-in ARB files. Original launcher artwork is reproducible with `python tools/asset_pipeline/render_app_icons.py`. [Asset provenance](../assets/manifest.json)

## Resume with SPA01 recovery and Reaction Tap

1. Run `flutter pub get --offline`, `flutter gen-l10n`, and `flutter test --no-pub --coverage --reporter expanded` at the workspace root. Use ordinary `flutter pub get` if the pub cache is empty. The verified versions are Flutter 3.44.9 and Dart 3.12.2. Keep the Windows release build and the Flutter native test run sequential because both use the SQLite native asset staging directory.
2. Persist Mental Rotation's seed, tier and committed choices in the reference table. Extend backup v4's declared game scope and preserve SPA01 when importing older files. Verify Android and Chrome restart, latest score, and replay.
3. Build SPD01 Reaction Tap with deterministic foreperiods, false-start handling and an injected monotonic clock. Test focus loss, race boundaries and scoring before real Web and Android QA.
4. Review the playable games against the §23 reference acceptance gates before expanding beyond the ten reference titles. Keep acceptance evidence per game. Cover native-speaker review, physical-device accessibility, and storage failure. [v1 storage fixture](../test/fixtures/memory_storage_v1.sql)

## Reproduce verified checks

```powershell
flutter analyze --no-pub lib test tools
flutter test --no-pub --coverage --reporter expanded
dart run tools/validation/replay_memory_grid.dart 1 starter
dart run tools/validation/replay_logic_grid.dart 23 advanced
dart run tools/validation/replay_color_conflict.dart 81 starter
dart run tools/validation/replay_quick_addition.dart 85 advanced
dart run tools/validation/replay_mental_rotation.dart 23 starter
flutter build apk --release --no-pub --target-platform android-arm64,android-x64
adb -s emulator-5558 install -r build/app/outputs/flutter-apk/app-release.apk
python tools/qa/android_smoke.py --emulator emulator-5558
python tools/qa/logic_grid_smoke.py --emulator emulator-5558
python tools/qa/color_conflict_smoke.py --emulator emulator-5558
python tools/qa/quick_addition_smoke.py --emulator emulator-5558
python tools/qa/mental_rotation_smoke.py --emulator emulator-5558
python tools/qa/android_backup_smoke.py --emulator emulator-5558 --require-logic --require-color --require-addition
python tools/build_web.py
python tools/qa/web_smoke.py
python tools/qa/web_offline_smoke.py
python tools/qa/logic_grid_smoke.py
python tools/qa/color_conflict_smoke.py
python tools/qa/quick_addition_smoke.py
python tools/qa/mental_rotation_smoke.py
flutter build windows --release --no-pub
```

Chromium smoke needs Chrome and Python Playwright 1.64.0. Art regeneration needs Pillow. The Android gameplay harness toggles networking on the selected emulator and restores it afterward. Use an emulator profile with no unfinished Memory Grid session. For the backup harness, complete a session first and choose Downloads as the system picker location. Captures go to `build/audit-evidence/` by default. Windows built and opened its native window from an isolated source copy because an older executable was in use in the original build directory. Native file-picker runtime and iOS verification remain pending on their respective environments.

## Release blockers still open

- Catalog and modes are incomplete. Five playable games leave 150 required mechanics and 20 more free games.
- Four games passed backup and recovery. Migration to schema v3, scoped backup v4 and Chrome offline relaunch passed. Mental Rotation recovery is tracked under AUD-017. Broader browser and physical-device coverage remains open.
- Subscription products, sandbox accounts, owner-approved identifiers, production signing, trademark/legal materials, and store submissions remain external release steps. The project uses the Flutter template's local debug signing path for Android QA.
- Physical device audio, screen readers, input timing, frame profiles, native-speaker review, end-to-end progression and garden verification, and the production coverage matrix are pending.
