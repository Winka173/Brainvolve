# Production audit handoff

## Current state

The supplied workspace contained two identical copies of the Cognivia directive and no application. Seven free reference games are playable. Six have durable checkpoints, verified restart and manual backups. Word Builder has rendered English and Vietnamese evidence. Its durable recovery and independent vocabulary review are open. Zero games are production-accepted. The release decision is no-go. [Audit](PRODUCTION_AUDIT.md) · [Task manifest](task_manifest.json) · [Reference acceptance](REFERENCE_ACCEPTANCE.md)

Application entry is `lib/main.dart`. The app shell is in `lib/app/`. Memory Grid rules and rendering live in `lib/games/memory/`. EN and VI catalogs live in `lib/l10n/`. Flutter generates the ignored `lib/l10n/generated/` files from the checked-in ARB files. Original launcher artwork is reproducible with `python tools/asset_pipeline/render_app_icons.py`. [Asset provenance](../assets/manifest.json)

## Resume with LAN01 recovery and Water Sort

1. Run `flutter pub get --offline`, `flutter gen-l10n`, and `flutter test --no-pub --coverage --reporter expanded` at the workspace root. Use ordinary `flutter pub get` if the pub cache is empty. The verified versions are Flutter 3.44.9 and Dart 3.12.2. Keep the Windows release build and the Flutter native test run sequential because both use the SQLite native asset staging directory.
2. Persist LAN01's language, seed, tier, accepted words and finished trays. Verify an accepted word survives a restart before finishing its tray, then verify the result and scoped backup. Record independent native-speaker review when available.
3. Build PRB02 Water Sort with independently checked legal pours and complete solution paths, an undo flow and non-color-only labels.
4. Review the playable games against the §23 reference acceptance gates before expanding beyond the ten reference titles. [Reference review matrix](REFERENCE_ACCEPTANCE.md)

## Reproduce verified checks

```powershell
flutter analyze --no-pub lib test tools
flutter test --no-pub --coverage --reporter expanded
dart run tools/validation/replay_memory_grid.dart 1 starter
dart run tools/validation/replay_logic_grid.dart 23 advanced
dart run tools/validation/replay_color_conflict.dart 81 starter
dart run tools/validation/replay_quick_addition.dart 85 advanced
dart run tools/validation/replay_mental_rotation.dart 23 starter
dart run tools/validation/replay_reaction_tap.dart 25 starter
dart run tools/validation/replay_word_builder.dart 7 vietnamese starter
flutter build apk --release --no-pub --target-platform android-arm64,android-x64
adb -s emulator-5558 install -r build/app/outputs/flutter-apk/app-release.apk
python tools/qa/android_smoke.py --emulator emulator-5558
python tools/qa/logic_grid_smoke.py --emulator emulator-5558
python tools/qa/color_conflict_smoke.py --emulator emulator-5558
python tools/qa/quick_addition_smoke.py --emulator emulator-5558
python tools/qa/mental_rotation_smoke.py --emulator emulator-5558
python tools/qa/reaction_tap_smoke.py --emulator emulator-5558
python tools/qa/word_builder_smoke.py --emulator emulator-5558
python tools/qa/android_backup_smoke.py --emulator emulator-5558 --require-logic --require-color --require-addition --require-rotation --require-reaction
python tools/build_web.py
python tools/qa/web_smoke.py
python tools/qa/web_offline_smoke.py
python tools/qa/logic_grid_smoke.py
python tools/qa/color_conflict_smoke.py
python tools/qa/quick_addition_smoke.py
python tools/qa/mental_rotation_smoke.py
python tools/qa/reaction_tap_smoke.py
python tools/qa/word_builder_smoke.py
flutter build windows --release --no-pub
```

Chromium smoke needs Chrome and Python Playwright 1.64.0. Art regeneration needs Pillow. The Android gameplay harness toggles networking on the selected emulator and restores it afterward. Use an emulator profile with no unfinished Memory Grid session. For the backup harness, complete a session first and choose Downloads as the system picker location. Captures go to `build/audit-evidence/` by default. Windows built and opened its native window from an isolated source copy because an older executable was in use in the original build directory. Native file-picker runtime and iOS verification remain pending on their respective environments.

## Release blockers still open

- Catalog and modes are incomplete. Seven playable games leave 148 required mechanics and 18 more free games.
- Six games passed backup and recovery. Migration to schema v3, scoped backup v4 and Chrome offline relaunch passed. Word Builder recovery is AUD-019. Broader browser and physical-device coverage remains open.
- Subscription products, sandbox accounts, owner-approved identifiers, production signing, trademark/legal materials, and store submissions remain external release steps. The project uses the Flutter template's local debug signing path for Android QA.
- Physical device audio, screen readers, input timing, frame profiles, native-speaker review, end-to-end progression and garden verification, and the production coverage matrix are pending.
