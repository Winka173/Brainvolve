import 'dart:io';

import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/core/storage/progress_backup.dart';
import 'package:cognivia/features/journey/training_progress.dart';
import 'package:cognivia/games/math/quick_addition_rules.dart';
import 'package:cognivia/games/memory/memory_grid_rules.dart';
import 'package:cognivia/games/memory/memory_session_store.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

MemorySession savedMemory(int seed) {
  final run = MemoryRun(seed: seed, tier: MemoryTier.starter);
  final rounds = <Set<int>>[];
  while (!run.isComplete) {
    final selection = run.board.targets;
    rounds.add(selection);
    run.submit(selection);
  }
  return MemorySession(
    id: seed.toRadixString(16).padLeft(32, '0'),
    seed: seed,
    tier: MemoryTier.starter,
    selfPaced: true,
    rounds: rounds,
  );
}

void main() {
  test(
    'completed sessions credit both storage paths once, with no XP before completion',
    () async {
      final store = MemorySqlStore(NativeDatabase.memory());
      addTearDown(store.close);
      var memory = await store.start(
        seed: 111,
        tier: MemoryTier.starter,
        selfPaced: true,
      );
      for (var i = 0; i < 4; i++) {
        memory = await store.saveAnswer(memory, memory.toRun().board.targets);
      }
      expect((await store.loadTrainingProgress()).experience, 0);
      final choice = memory.toRun().board.targets;
      await store.saveAnswer(memory, choice);
      await store.saveAnswer(memory, choice);
      expect((await store.loadTrainingProgress()).experience, 10);
      var addition = await store.startAddition(
        seed: 42,
        tier: AdditionTier.starter,
      );
      while (addition.completedMs == null) {
        addition = await store.saveAddition(addition, null);
      }
      final progress = await store.loadTrainingProgress();
      expect(progress.experience, 20);
      expect(progress.creditedSessions, 2);
      expect(progress.skillFamilies, 2);
    },
  );

  test(
    'daily cap and UTC rollover remain stable across retries and historical imports',
    () async {
      final store = MemorySqlStore(NativeDatabase.memory());
      addTearDown(store.close);
      final midnight = DateTime.utc(2026, 12, 2).millisecondsSinceEpoch;
      final history = ProgressBackup([
        for (var i = 1; i <= 8; i++)
          (session: savedMemory(i), completedMs: midnight - 100 + i),
        (session: savedMemory(9), completedMs: midnight),
      ]);
      await store.restoreProgress(history, RestoreMode.merge);
      final first = await store.loadTrainingProgress();
      expect(first.experience, 60);
      expect(first.creditedSessions, 6);
      expect(first.level, 2);
      expect(first.levelExperience, 10);
      expect(first.levelRequirement, 70);
      await store.restoreProgress(history, RestoreMode.merge);
      await store.restoreProgress(
        ProgressBackup(const []),
        RestoreMode.replace,
      );
      expect((await store.loadTrainingProgress()).experience, first.experience);
    },
  );

  test(
    'schema v7 upgrade grants earlier completions once and preserves garden',
    () async {
      final directory = await Directory.systemTemp.createTemp(
        'cognivia-journey-',
      );
      final path = File.fromUri(directory.uri.resolve('legacy.sqlite'));
      var store = MemorySqlStore(NativeDatabase(path));
      addTearDown(() async {
        await store.close();
        await path.delete();
        await directory.delete();
      });
      await store.restoreProgress(
        ProgressBackup([
          (
            session: savedMemory(12),
            completedMs: DateTime.utc(2026, 12, 1).millisecondsSinceEpoch,
          ),
        ]),
        RestoreMode.merge,
      );
      expect((await store.openGarden()).skills, 1);
      await store.close();
      store = MemorySqlStore(
        NativeDatabase(
          path,
          setup: (legacy) {
            legacy.execute('DROP TABLE training_rewards');
            legacy.execute('DROP TABLE daily_training');
            for (final column in [
              'high_contrast',
              'training_setup_seen',
              'training_goal',
              'training_duration',
            ]) {
              legacy.execute('ALTER TABLE app_settings DROP COLUMN $column');
            }
            legacy.execute('DROP TABLE addition_assessment_v1_sessions');
            legacy.execute('ALTER TABLE memory_sessions DROP COLUMN active_ms');
            legacy.execute('PRAGMA user_version = 7');
          },
        ),
      );
      expect((await store.loadTrainingProgress()).experience, 10);
      expect((await store.openGarden()).skills, 1);
      await store.close();
      store = MemorySqlStore(NativeDatabase(path));
      expect((await store.loadTrainingProgress()).experience, 10);
      expect(TrainingProgress.dayOf(86400000 - 1), 0);
      expect(TrainingProgress.dayOf(86400000), 1);
    },
  );
}
