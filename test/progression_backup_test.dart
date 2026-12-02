import 'dart:convert';

import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/core/storage/progress_backup.dart';
import 'package:cognivia/core/storage/progression_backup.dart';
import 'package:cognivia/features/training/daily_training.dart';
import 'package:cognivia/games/framework/game_definition.dart';
import 'package:cognivia/games/memory/memory_grid_rules.dart';
import 'package:crypto/crypto.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

DateTime memoryDay() =>
    List.generate(9, (i) => DateTime(2026, 12, 2 + i)).firstWhere(
      (date) =>
          DailyTrainingPlan.scheduledGames(
            DailyTrainingPlan.calendarDay(date),
          ).first ==
          GameDefinition.memory,
    );

void main() {
  test(
    'merging two ledgers preserves existing awards and obeys the UTC cap',
    () async {
      final store = MemorySqlStore(NativeDatabase.memory());
      addTearDown(store.close);
      ProgressBackup archive(Iterable<int> ids) => ProgressBackup(
        const [],
        progression: ProgressionBackup(
          rewards: [
            for (final n in ids)
              (
                game: GameDefinition.memory,
                id: n.toRadixString(16).padLeft(32, '0'),
                completedMs: 1796176800000 + n,
                points: 10,
              ),
          ],
          activities: const [],
        ),
      );
      await store.restoreProgress(archive([1, 2, 3, 4, 5]), RestoreMode.merge);
      await store.restoreProgress(archive([4, 5, 6]), RestoreMode.merge);
      await store.restoreProgress(archive([4, 5, 6]), RestoreMode.replace);
      expect((await store.loadTrainingProgress()).experience, 50);
      final rewards = (await store.exportProgress()).progression!.rewards;
      expect(rewards.map((entry) => entry.points), [10, 10, 10, 10, 10, 0]);
    },
  );

  test(
    'v6 transfers a completed plan and earned XP after legacy replace erased its replay',
    () async {
      final source = MemorySqlStore(NativeDatabase.memory());
      final target = MemorySqlStore(NativeDatabase.memory());
      addTearDown(source.close);
      addTearDown(target.close);
      final date = memoryDay();
      final plan = await source.loadDailyTraining(date);
      await source.startDailyActivity(
        plan.activities.first,
        vietnameseWords: false,
      );
      var checkpoint = (await source.active())!;
      while (!checkpoint.isComplete) {
        checkpoint = await source.saveAnswer(checkpoint, const <int>{});
      }
      await source.editDailyActivity(
        plan.activities[1],
        DailyActivityEdit.skip,
      );
      await source.restoreProgress(
        ProgressBackup(const []),
        RestoreMode.replace,
      );
      expect((await source.completedHistory()).entries, isEmpty);

      final archive = ProgressBackup.decode(
        (await source.exportProgress()).encode(),
      );
      expect(archive.version, ProgressBackup.latestVersion);
      expect(archive.progression?.rewards.single.id, checkpoint.id);
      expect(archive.progression?.planCount, 1);
      expect(archive.entries, isEmpty);
      final original = await target.loadDailyTraining(date);
      await target.restoreProgress(archive, RestoreMode.merge);
      final imported = await target.loadDailyTraining(date);
      expect(imported.completed, 1);
      expect(imported.skipped, 1);
      expect(imported.activities.first.sessionId, checkpoint.id);
      expect(
        imported.activities.first.revision,
        greaterThan(original.activities.first.revision),
      );
      expect((await target.loadTrainingProgress()).experience, 10);
      await target.restoreProgress(archive, RestoreMode.merge);
      expect((await target.loadTrainingProgress()).experience, 10);
      expect(
        (await target.loadDailyTraining(date)).activities[1].revision,
        imported.activities[1].revision,
      );
      await target.restoreProgress(
        ProgressBackup(const []),
        RestoreMode.replace,
      );
      expect((await target.loadDailyTraining(date)).completed, 1);
    },
  );

  test(
    'running linked session transfers and an edited local plan survives merge',
    () async {
      final source = MemorySqlStore(NativeDatabase.memory());
      final target = MemorySqlStore(NativeDatabase.memory());
      addTearDown(source.close);
      addTearDown(target.close);
      final date = memoryDay();
      final plan = await source.loadDailyTraining(date);
      await source.startDailyActivity(
        plan.activities.first,
        vietnameseWords: false,
      );
      final checkpoint = await source.saveAnswer(
        (await source.active())!,
        const <int>{},
      );
      final backup = ProgressBackup.decode(
        (await source.exportProgress()).encode(),
      );
      final original = await target.loadDailyTraining(date);
      await target.editDailyActivity(
        original.activities.first,
        DailyActivityEdit.skip,
      );
      // An independent session stays open in merge and the local decision survives.
      final local = await target.start(
        seed: 77,
        tier: MemoryTier.starter,
        selfPaced: true,
      );
      await target.restoreProgress(backup, RestoreMode.merge);
      expect((await target.loadDailyTraining(date)).skipped, 1);
      expect((await target.active())?.id, local.id);
      await target.restoreProgress(backup, RestoreMode.replace);
      final imported = await target.loadDailyTraining(date);
      expect(imported.activities.first.state, DailyActivityState.started);
      expect(imported.activities.first.sessionId, checkpoint.id);
      expect((await target.active())?.completedRounds, 1);
      expect((await target.active())?.id, checkpoint.id);
    },
  );

  test('version 6 rejects a recomputed checksum over over-cap awards', () {
    final points = ProgressionBackup(
      rewards: [
        for (var n = 1; n <= 5; n++)
          (
            game: GameDefinition.memory,
            id: n.toRadixString(16).padLeft(32, '0'),
            completedMs: 1796176800000 + n,
            points: 10,
          ),
      ],
      activities: [],
    );
    final archive = ProgressBackup(const [], progression: points);
    final envelope =
        jsonDecode(utf8.decode(archive.encode())) as Map<String, dynamic>;
    final payload =
        jsonDecode(envelope['payload'] as String) as Map<String, dynamic>;
    final rewards = payload['progression']['rewards'] as List<dynamic>;
    rewards.add({
      ...rewards.last as Map<String, dynamic>,
      'id': 'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa',
    });
    final rewritten = jsonEncode(payload);
    envelope['payload'] = rewritten;
    envelope['sha256'] = sha256.convert(utf8.encode(rewritten)).toString();
    expect(
      () => ProgressBackup.decode(utf8.encode(jsonEncode(envelope))),
      throwsFormatException,
    );
  });
}
