import 'dart:io';

import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/features/training/daily_training.dart';
import 'package:cognivia/games/framework/game_definition.dart';
import 'package:cognivia/games/math/quick_addition_rules.dart';
import 'package:cognivia/games/memory/memory_grid_rules.dart';
import 'package:cognivia/games/memory/memory_session_store.dart';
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

Future<MemorySession> finishMemory(
  MemorySqlStore store,
  MemorySession session,
) async {
  while (!session.isComplete) {
    session = await store.saveAnswer(session, <int>{});
  }
  return session;
}

void main() {
  test(
    'only the exact linked session completes a daily activity after restart',
    () async {
      final directory = await Directory.systemTemp.createTemp(
        'cognivia-daily-test',
      );
      addTearDown(() => directory.delete(recursive: true));
      final file = File('${directory.path}/training.db');
      var store = MemorySqlStore(NativeDatabase(file));
      addTearDown(() => store.close());
      final date = memoryDay();
      final plan = await store.loadDailyTraining(date);
      final entry = plan.activities.first;
      final unrelated = await store.start(
        seed: 70,
        tier: MemoryTier.advanced,
        selfPaced: false,
      );
      await expectLater(
        store.startDailyActivity(entry, vietnameseWords: false),
        throwsA(isA<DailyTrainingActiveGame>()),
      );
      expect((await store.active())!.id, unrelated.id);
      await finishMemory(store, unrelated);
      expect((await store.loadDailyTraining(date)).completed, 0);

      await store.startDailyActivity(entry, vietnameseWords: false);
      final linked = (await store.active())!;
      expect(linked.seed, entry.seed);
      expect(linked.selfPaced, isTrue);
      await store.saveAnswer(linked, <int>{});
      await store.close();
      store = MemorySqlStore(NativeDatabase(file));

      final reopened = await store.loadDailyTraining(date);
      expect(reopened.activities.first.sessionId, linked.id);
      expect(reopened.activities.first.state, DailyActivityState.started);
      await store.startDailyActivity(
        reopened.activities.first,
        vietnameseWords: false,
      );
      final resumed = (await store.active())!;
      expect(resumed.completedRounds, 1);
      expect(resumed.id, linked.id);
      await finishMemory(store, resumed);
      final after = await store.loadDailyTraining(date);
      expect(after.completed, 1);
      expect(after.activities.first.sessionId, linked.id);
      await expectLater(
        store.editDailyActivity(
          reopened.activities.first,
          DailyActivityEdit.skip,
        ),
        throwsA(isA<DailyTrainingChanged>()),
      );
      expect((await store.loadTrainingProgress()).experience, 20);
    },
  );

  test(
    'replacement keeps a checkpoint and date rollback reopens the same plan',
    () async {
      final store = MemorySqlStore(NativeDatabase.memory());
      addTearDown(store.close);
      final date = memoryDay();
      final plan = await store.loadDailyTraining(date);
      expect(plan.activities.map((entry) => entry.game).toSet(), hasLength(3));
      final entry = plan.activities.first;
      await store.startDailyActivity(entry, vietnameseWords: false);
      final active = (await store.active())!;
      final started = await store.loadDailyTraining(date);
      await store.editDailyActivity(
        started.activities.first,
        DailyActivityEdit.replace,
      );
      expect((await store.active())!.id, active.id);
      final replaced = await store.loadDailyTraining(date);
      expect(replaced.activities.first.game, isNot(GameDefinition.memory));
      expect(replaced.activities.first.sessionId, isNull);
      expect(
        replaced.activities.map((entry) => entry.game).toSet(),
        hasLength(3),
      );
      await finishMemory(store, active);
      for (final item in replaced.activities) {
        await store.editDailyActivity(item, DailyActivityEdit.skip);
      }
      final past = await store.loadDailyTraining(
        date.subtract(const Duration(days: 1)),
      );
      expect(past.day, plan.day);
      expect(past.completed, 0);
      expect(past.skipped, 3);
      expect(past.closed, isTrue);
      final next = await store.loadDailyTraining(
        date.add(const Duration(days: 1)),
      );
      expect(next.day, plan.day + 1);
      expect(
        next.activities.every((item) => item.state == DailyActivityState.ready),
        isTrue,
      );
    },
  );

  test('a reference game credits the exact completed checkpoint', () async {
    final store = MemorySqlStore(NativeDatabase.memory());
    addTearDown(store.close);
    final date = List.generate(9, (i) => DateTime(2026, 12, 2 + i)).firstWhere(
      (date) => DailyTrainingPlan.scheduledGames(
        DailyTrainingPlan.calendarDay(date),
      ).contains(GameDefinition.addition),
    );
    final plan = await store.loadDailyTraining(date);
    final entry = plan.activities.singleWhere(
      (item) => item.game == GameDefinition.addition,
    );
    await store.startDailyActivity(entry, vietnameseWords: false);
    var checkpoint = (await store.activeAddition())!;
    expect(checkpoint.seed, entry.seed);
    expect(checkpoint.tier, AdditionTier.starter);
    final id = checkpoint.id;
    while (checkpoint.completedMs == null) {
      checkpoint = await store.saveAddition(checkpoint, null);
    }
    final completed = (await store.loadDailyTraining(
      date,
    )).activities[entry.position];
    expect(completed.state, DailyActivityState.completed);
    expect(completed.sessionId, id);
  });
}
