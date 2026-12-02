import 'dart:io';

import 'package:cognivia/core/storage/app_settings.dart';
import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/core/storage/progress_backup.dart';
import 'package:cognivia/features/garden/garden_layout.dart';
import 'package:cognivia/features/training/daily_training.dart';
import 'package:cognivia/games/memory/memory_grid_rules.dart';
import 'package:cognivia/games/speed/reaction_tap_rules.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> seedProgress(MemorySqlStore store) async {
  var session = await store.start(
    seed: 17,
    tier: MemoryTier.starter,
    selfPaced: true,
  );
  while (!session.isComplete) {
    session = await store.saveAnswer(session, const <int>{});
  }
  await store.loadDailyTraining(DateTime(2026, 12, 2));
  final garden = await store.openGarden();
  await store.saveGarden(
    garden,
    GardenLayout(const [
      (decor: GardenDecor.fern, anchor: (row: 0, column: 0), turned: false),
    ]),
  );
}

void main() {
  test(
    'local reset deletes every progress domain and preserves preferences',
    () async {
      final store = MemorySqlStore(NativeDatabase.memory());
      addTearDown(store.close);
      await seedProgress(store);
      await store.updateSettings(
        const SettingsChange(
          appearance: AppAppearance.dark,
          reduceMotion: true,
          soundEffects: true,
        ),
      );
      final date = DateTime(2026, 12, 2);
      final daily = await store.loadDailyTraining(date);
      await store.editDailyActivity(
        daily.activities.first,
        DailyActivityEdit.skip,
      );
      final stale = await store.startReaction(
        seed: 51,
        tier: ReactionTier.starter,
      );
      expect(
        (await store.exportProgress()).version,
        ProgressBackup.latestVersion,
      );

      await store.resetLocalProgress();
      await store.resetLocalProgress();
      final backup = await store.exportProgress();
      expect(backup.completedCount, 0);
      expect(backup.activeCount, 0);
      expect(backup.garden, isNull);
      expect(backup.progression, isNull);
      expect((await store.loadTrainingProgress()).experience, 0);
      expect(
        (await store.loadDailyTraining(
          date,
        )).activities.every((entry) => entry.state == DailyActivityState.ready),
        isTrue,
      );
      expect((await store.openGarden()).layout.placements, isEmpty);
      final preferences = await store.readSettings();
      expect(preferences.appearance, AppAppearance.dark);
      expect(preferences.reduceMotion, isTrue);
      expect(preferences.soundEffects, isTrue);
      await expectLater(
        store.saveReaction(stale, (kind: ReactionOutcome.early, elapsed: null)),
        throwsException,
      );
      expect(await store.activeReaction(), isNull);
    },
  );

  test(
    'a failed reset keeps every prior change in the same transaction',
    () async {
      final directory = await Directory.systemTemp.createTemp(
        'cognivia-reset-test',
      );
      addTearDown(() => directory.delete(recursive: true));
      final database = File('${directory.path}/progress.db');
      var store = MemorySqlStore(NativeDatabase(database));
      addTearDown(() => store.close());
      await seedProgress(store);
      final original = (await store.exportProgress()).encode();
      await store.close();
      store = MemorySqlStore(
        NativeDatabase(
          database,
          setup: (db) {
            db.execute('''
        CREATE TRIGGER reject_reset BEFORE DELETE ON memory_sessions
        BEGIN SELECT RAISE(ABORT, 'test reset rejection'); END
      ''');
          },
        ),
      );
      await expectLater(store.resetLocalProgress(), throwsException);
      expect((await store.exportProgress()).encode(), original);
    },
  );
}
