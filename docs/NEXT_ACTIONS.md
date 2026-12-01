# Production audit handoff

## Current state

The supplied workspace contained two identical copies of the Cognivia directive and no application. Memory Grid, Logic Grid and Color Conflict are playable. The first two have deterministic difficulty tiers, scored checkpoints and checksummed export and restore. Color Conflict has its own interactive tutorial, timed or self-paced scoring and shape cues. Its results currently live in the session. Three games are playable. Zero are production-accepted. The release decision is no-go. [Audit](PRODUCTION_AUDIT.md) · [Task manifest](task_manifest.json) · [Storage and migrations](STORAGE_AND_MIGRATIONS.md)

Application entry is `lib/main.dart`. The app shell is in `lib/app/`. Memory Grid rules and rendering live in `lib/games/memory/`. EN and VI catalogs live in `lib/l10n/`. Flutter generates the ignored `lib/l10n/generated/` files from the checked-in ARB files. Original launcher artwork is reproducible with `python tools/asset_pipeline/render_app_icons.py`. [Asset provenance](../assets/manifest.json)

## Resume with ATT02 recovery and MAT01

1. Run `flutter pub get --offline`, `flutter gen-l10n`, and `flutter test --no-pub --coverage --reporter expanded` at the workspace root. Use ordinary `flutter pub get` if the pub cache is empty. The verified versions are Flutter 3.44.9 and Dart 3.12.2. Keep the Windows release build and the Flutter native test run sequential because both use the SQLite native asset staging directory.
2. Resolve AUD-014 by persisting ATT02's seed, pace, difficulty, shape mode and each committed raw response. Validate timeouts and interrupted timings from replayed data. Use the existing reference-session transaction boundary. Extend backup compatibility and prove clean process-death recovery.
3. Implement MAT01 Quick Addition using bounded magnitude and carry profiles with independent integer scoring validation. Include accessible number entry, a short tutorial and rendered QA in both locales.
4. Review the playable games against the §23 reference acceptance gates before expanding beyond the ten reference titles. Keep acceptance evidence per game. Cover native-speaker review, physical-device accessibility, and storage failure. [v1 storage fixture](../test/fixtures/memory_storage_v1.sql)

## Reproduce verified checks

```powershell
flutter analyze --no-pub
flutter test --no-pub --coverage --reporter expanded
dart run tools/validation/replay_memory_grid.dart 1 starter
dart run tools/validation/replay_logic_grid.dart 23 advanced
dart run tools/validation/replay_color_conflict.dart 81 starter
flutter build apk --release --no-pub --target-platform android-arm64,android-x64
adb -s emulator-5558 install -r build/app/outputs/flutter-apk/app-release.apk
python tools/qa/android_smoke.py --emulator emulator-5558
python tools/qa/logic_grid_smoke.py --emulator emulator-5558
python tools/qa/android_backup_smoke.py --emulator emulator-5558 --require-logic
python tools/qa/color_conflict_smoke.py --emulator emulator-5558
python tools/build_web.py
python tools/qa/web_smoke.py
python tools/qa/web_offline_smoke.py
python tools/qa/logic_grid_smoke.py
python tools/qa/color_conflict_smoke.py
flutter build windows --release --no-pub
```

Chromium smoke needs Chrome and Python Playwright 1.64.0. Art regeneration needs Pillow. The Android gameplay harness toggles networking on the selected emulator and restores it afterward. Use an emulator profile with no unfinished Memory Grid session. For the backup harness, complete a session first and choose Downloads as the system picker location. Captures go to `build/audit-evidence/` by default. Windows built and opened its native window from an isolated source copy because an older executable was in use in the original build directory. Native file-picker runtime and iOS verification remain pending on their respective environments.

## Release blockers still open

- Catalog and modes are incomplete. Three playable games leave 152 required mechanics and 22 more free games.
- Memory Grid and Logic Grid backup and recovery, migration to v3, and Chrome offline relaunch now pass. Remaining AUD-004 work includes storage for the rest of the app, physical-device recovery, and wider browser and platform coverage.
- Subscription products, sandbox accounts, owner-approved identifiers, production signing, trademark/legal materials, and store submissions remain external release steps. The project uses the Flutter template's local debug signing path for Android QA.
- Physical device audio, screen readers, input timing, frame profiles, native-speaker review, end-to-end progression and garden verification, and the production coverage matrix are pending.
