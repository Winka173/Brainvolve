import 'package:cognivia/core/storage/game_history.dart';
import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/core/storage/progress_backup.dart';
import 'package:cognivia/games/framework/game_definition.dart';
import 'package:cognivia/games/math/quick_addition_rules.dart';
import 'package:cognivia/games/memory/memory_grid_rules.dart';
import 'package:cognivia/games/memory/memory_session_store.dart';
import 'package:cognivia/games/multitasking/dual_task_rules.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'history paginates across schemas with colliding timestamps and preserves raw scores',
    () async {
      final store = MemorySqlStore(NativeDatabase.memory());
      addTearDown(store.close);
      final memory = MemoryRun(seed: 18, tier: MemoryTier.standard);
      final rounds = <Set<int>>[];
      for (var round = 0; round < MemoryRun.roundCount; round++) {
        final selection = round == 0 ? <int>{} : memory.board.targets;
        rounds.add(selection);
        memory.submit(selection);
      }
      var addition = await store.startAddition(
        seed: 32,
        tier: AdditionTier.starter,
      );
      while (addition.completedMs == null) {
        addition = await store.saveAddition(addition, null);
      }
      final completedMs = addition.completedMs!;
      final recordedMemory = MemorySession(
        id: 'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa',
        seed: 18,
        tier: MemoryTier.standard,
        selfPaced: true,
        rounds: rounds,
      );
      await store.restoreProgress(
        ProgressBackup([(session: recordedMemory, completedMs: completedMs)]),
        RestoreMode.merge,
      );
      await store.startDual(seed: 19, tier: DualTier.starter, timed: true);
      final first = await store.completedHistory(limit: 1);
      expect(first.next, isNotNull);
      expect(first.entries.single.game, GameDefinition.addition);
      expect(first.entries.single.score, 0);
      expect(first.entries.single.maximum, 100);
      final second = await store.completedHistory(limit: 1, after: first.next);
      expect(second.next, isNull);
      final saved = second.entries.single;
      expect(saved.id, recordedMemory.id);
      expect(saved.score, 400);
      expect(saved.maximum, 500);
      expect(saved.tier, 'standard');
      expect(saved.timing, HistoryTiming.selfPaced);
      expect(saved.completedAt.isUtc, isTrue);
      expect(
        (await store.completedHistory(game: GameDefinition.dual)).entries,
        isEmpty,
      );
      expect(
        (await store.completedHistory(
          game: GameDefinition.addition,
        )).entries.single.id,
        addition.id,
      );
    },
  );
}
