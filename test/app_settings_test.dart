import 'dart:io';

import 'package:cognivia/core/storage/app_settings.dart';
import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/core/storage/progress_backup.dart';
import 'package:cognivia/features/settings/settings_controller.dart';
import 'package:cognivia/games/memory/memory_grid_rules.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'preferences update independently and survive a database reopen',
    () async {
      final directory = await Directory.systemTemp.createTemp(
        'cognivia-settings-',
      );
      final file = File.fromUri(directory.uri.resolve('settings.sqlite'));
      var store = MemorySqlStore(NativeDatabase(file));
      addTearDown(() async {
        await store.close();
        await file.delete();
        await directory.delete();
      });
      expect((await store.readSettings()).appearance, AppAppearance.system);
      await Future.wait([
        store.updateSettings(
          const SettingsChange(appearance: AppAppearance.dark),
        ),
        store.updateSettings(
          const SettingsChange(language: AppLanguage.vietnamese),
        ),
        store.updateSettings(
          const SettingsChange(textSize: AppTextSize.large, reduceMotion: true),
        ),
        store.updateSettings(const SettingsChange(highContrast: true)),
      ]);
      await store.restoreProgress(
        ProgressBackup(const []),
        RestoreMode.replace,
      );
      await store.close();
      store = MemorySqlStore(NativeDatabase(file));
      final values = await store.readSettings();
      expect(values.appearance, AppAppearance.dark);
      expect(values.language, AppLanguage.vietnamese);
      expect(values.textSize, AppTextSize.large);
      expect(values.reduceMotion, isTrue);
      expect(values.highContrast, isTrue);
    },
  );

  test(
    'schema v3 migration adds defaults and preserves an existing game',
    () async {
      final directory = await Directory.systemTemp.createTemp(
        'cognivia-settings-v3-',
      );
      final file = File.fromUri(directory.uri.resolve('legacy.sqlite'));
      var store = MemorySqlStore(NativeDatabase(file));
      addTearDown(() async {
        await store.close();
        await file.delete();
        await directory.delete();
      });
      final started = await store.start(
        seed: 12,
        tier: MemoryTier.starter,
        selfPaced: true,
      );
      await store.close();
      store = MemorySqlStore(
        NativeDatabase(
          file,
          setup: (legacy) {
            legacy.execute('DROP TABLE app_settings');
            legacy.execute('DROP INDEX reference_history_by_time');
            legacy.execute('DROP TABLE garden_state');
            legacy.execute('DROP TABLE training_rewards');
            legacy.execute('DROP TABLE daily_training');
            legacy.execute('PRAGMA user_version = 3');
          },
        ),
      );
      expect((await store.readSettings()).language, AppLanguage.system);
      expect((await store.active())?.id, started.id);
      await store.updateSettings(
        const SettingsChange(textSize: AppTextSize.comfortable),
      );
      expect((await store.readSettings()).textSize, AppTextSize.comfortable);
    },
  );

  test('v4 appearance settings survive the addition of sound', () async {
    final directory = await Directory.systemTemp.createTemp(
      'cognivia-settings-v4-',
    );
    final file = File.fromUri(directory.uri.resolve('legacy.sqlite'));
    var store = MemorySqlStore(NativeDatabase(file));
    addTearDown(() async {
      await store.close();
      await file.delete();
      await directory.delete();
    });
    await store.updateSettings(
      const SettingsChange(appearance: AppAppearance.dark),
    );
    await store.close();
    store = MemorySqlStore(
      NativeDatabase(
        file,
        setup: (legacy) {
          legacy.execute('ALTER TABLE app_settings DROP COLUMN sound_effects');
          legacy.execute('ALTER TABLE app_settings DROP COLUMN high_contrast');
          legacy.execute('DROP INDEX reference_history_by_time');
          legacy.execute('DROP TABLE garden_state');
          legacy.execute('DROP TABLE training_rewards');
          legacy.execute('DROP TABLE daily_training');
          legacy.execute('PRAGMA user_version = 4');
        },
      ),
    );
    final defaults = await store.readSettings();
    expect(defaults.appearance, AppAppearance.dark);
    expect(defaults.soundEffects, isFalse);
    await store.updateSettings(const SettingsChange(soundEffects: true));
    await store.close();
    store = MemorySqlStore(NativeDatabase(file));
    expect((await store.readSettings()).soundEffects, isTrue);
  });

  test(
    'failed writes preserve local preferences and can retry both changes',
    () async {
      final store = _RecoveringStore();
      final controller = SettingsController(store);
      addTearDown(controller.dispose);
      await controller.load();
      expect(controller.available, isFalse);
      await controller.change(
        const SettingsChange(appearance: AppAppearance.dark),
      );
      await controller.change(const SettingsChange(reduceMotion: true));
      expect(controller.values.appearance, AppAppearance.dark);
      expect(controller.values.reduceMotion, isTrue);
      expect(controller.available, isFalse);
      store.failing = false;
      await controller.retry();
      expect(controller.available, isTrue);
      expect(store.saved.appearance, AppAppearance.dark);
      expect(store.saved.reduceMotion, isTrue);
    },
  );
}

class _RecoveringStore implements AppSettingsStore {
  AppSettings saved = const AppSettings();
  bool failing = true;

  @override
  Future<AppSettings> readSettings() async {
    if (failing) throw const FormatException('Unavailable test database.');
    return saved;
  }

  @override
  Future<AppSettings> updateSettings(SettingsChange change) async {
    if (failing) throw const FormatException('Unavailable test database.');
    return saved = saved.apply(change);
  }
}
