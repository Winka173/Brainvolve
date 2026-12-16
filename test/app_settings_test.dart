import 'dart:io';

import 'package:cognivia/core/storage/app_settings.dart';
import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/core/storage/progress_backup.dart';
import 'package:cognivia/features/settings/settings_controller.dart';
import 'package:cognivia/games/memory/memory_grid_rules.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void _removeTrainingSettings(void Function(String) execute) {
  for (final column in [
    'training_setup_seen',
    'training_goal',
    'training_duration',
  ]) {
    execute('ALTER TABLE app_settings DROP COLUMN $column');
  }
}

void main() {
  test('a version 16 database learns every interface language', () async {
    final folder = await Directory.systemTemp.createTemp('settings-languages');
    addTearDown(() => folder.delete(recursive: true));
    final file = File('${folder.path}/progress.sqlite');
    var store = MemorySqlStore(NativeDatabase(file));
    await store.updateSettings(
      const SettingsChange(language: AppLanguage.vietnamese),
    );
    await store.close();
    store = MemorySqlStore(
      NativeDatabase(
        file,
        setup: (database) {
          if (database.userVersion != 17) return;
          // Rebuild the version 16 table, which allowed only three values.
          final sql =
              database
                      .select(
                        "SELECT sql FROM sqlite_master WHERE name = 'app_settings'",
                      )
                      .single['sql']
                  as String;
          final narrow = sql.replaceFirst(
            RegExp(r"language IN \([^)]*\)"),
            "language IN ('system', 'english', 'vietnamese')",
          );
          database.execute('ALTER TABLE app_settings RENAME TO s16');
          database.execute(narrow);
          database.execute('INSERT INTO app_settings SELECT * FROM s16');
          database.execute('DROP TABLE s16');
          database.execute('PRAGMA user_version = 16');
        },
      ),
    );
    addTearDown(store.close);
    expect((await store.readSettings()).language, AppLanguage.vietnamese);
    await store.updateSettings(
      const SettingsChange(language: AppLanguage.german),
    );
    expect((await store.readSettings()).language, AppLanguage.german);
  });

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
        store.updateSettings(
          const SettingsChange(trainingGoal: TrainingGoal.logic),
        ),
        store.updateSettings(
          const SettingsChange(
            trainingSetupSeen: true,
            trainingDuration: TrainingDuration.brief,
          ),
        ),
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
      expect(values.trainingSetupSeen, isTrue);
      expect(values.trainingGoal, TrainingGoal.logic);
      expect(values.trainingDuration, TrainingDuration.brief);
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
            legacy.execute('DROP TABLE addition_assessment_v1_sessions');
            legacy.execute('ALTER TABLE memory_sessions DROP COLUMN active_ms');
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
          _removeTrainingSettings(legacy.execute);
          legacy.execute('DROP INDEX reference_history_by_time');
          legacy.execute('DROP TABLE garden_state');
          legacy.execute('DROP TABLE training_rewards');
          legacy.execute('DROP TABLE daily_training');
          legacy.execute('DROP TABLE addition_assessment_v1_sessions');
          legacy.execute('ALTER TABLE memory_sessions DROP COLUMN active_ms');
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
    'schema v10 settings and checkpoint survive training setup migration',
    () async {
      final directory = await Directory.systemTemp.createTemp(
        'cognivia-settings-v10-',
      );
      final file = File.fromUri(directory.uri.resolve('legacy.sqlite'));
      var store = MemorySqlStore(NativeDatabase(file));
      addTearDown(() async {
        await store.close();
        await file.delete();
        await directory.delete();
      });
      await store.updateSettings(
        const SettingsChange(
          language: AppLanguage.vietnamese,
          highContrast: true,
        ),
      );
      final saved = await store.start(
        seed: 23,
        tier: MemoryTier.starter,
        selfPaced: true,
      );
      await store.close();
      store = MemorySqlStore(
        NativeDatabase(
          file,
          setup: (legacy) {
            _removeTrainingSettings(legacy.execute);
            legacy.execute('DROP TABLE addition_assessment_v1_sessions');
            legacy.execute('ALTER TABLE memory_sessions DROP COLUMN active_ms');
            legacy.execute('PRAGMA user_version = 10');
          },
        ),
      );
      final settings = await store.readSettings();
      expect(settings.trainingSetupSeen, isFalse);
      expect(settings.trainingGoal, TrainingGoal.none);
      expect(settings.trainingDuration, TrainingDuration.none);
      expect(settings.language, AppLanguage.vietnamese);
      expect(settings.highContrast, isTrue);
      expect((await store.active())?.id, saved.id);
    },
  );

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
