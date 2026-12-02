import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/core/storage/progress_backup.dart';
import 'package:cognivia/games/framework/game_definition.dart';
import 'package:cognivia/games/problem_solving/tower_hanoi_rules.dart';
import 'package:cognivia/games/problem_solving/tower_hanoi_session.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'checkpoint transfer preserves undo and charges legal operations exactly once',
    () async {
      final primary = MemorySqlStore(NativeDatabase.memory());
      final restored = MemorySqlStore(NativeDatabase.memory());
      addTearDown(primary.close);
      addTearDown(restored.close);

      final initial = await primary.startHanoi(
        seed: 12,
        tier: HanoiTier.starter,
      );
      final puzzle = initial.replay().puzzle;
      final via = 3 - puzzle.start - puzzle.goal;
      final move = HanoiRun.command(puzzle.start, via);
      final moved = await primary.saveHanoi(initial, move, activeMs: 150);
      expect(
        (await primary.saveHanoi(initial, move, activeMs: 150)).toRow(),
        moved.toRow(),
      );
      await expectLater(
        primary.saveHanoi(initial, move, activeMs: 200),
        throwsA(isA<HanoiConflict>()),
      );

      final file = ProgressBackup.decode(
        (await primary.exportProgress()).encode(),
      );
      expect(file.hanoiSessions!.single.toRow(), moved.toRow());
      await restored.restoreProgress(file, RestoreMode.merge);
      var checkpoint = (await restored.activeHanoi())!;
      expect(checkpoint.replay().pegs[via], [1]);
      checkpoint = await restored.saveHanoi(
        checkpoint,
        HanoiRun.undo,
        activeMs: 245,
      );
      expect(checkpoint.replay().pegs, initial.replay().pegs);
      expect(checkpoint.replay().moves, 2);
      expect(checkpoint.replay().undoCount, 1);
      for (final (from, to) in _solve(
        puzzle.disks,
        puzzle.start,
        puzzle.goal,
      )) {
        checkpoint = await restored.saveHanoi(
          checkpoint,
          HanoiRun.command(from, to),
          activeMs: checkpoint.activeMs + 20,
        );
      }
      expect(await restored.activeHanoi(), isNull);
      expect((await restored.latestHanoi())!.toRow(), checkpoint.toRow());
      final result = (await restored.completedHistory(
        game: GameDefinition.hanoi,
      )).entries.single;
      expect(result.score, 78);
      expect(result.activeMs, checkpoint.activeMs);
    },
  );

  test('a move from an empty peg cannot be replayed', () {
    final initial = HanoiSession(
      id: 'c' * 32,
      seed: 12,
      tier: HanoiTier.starter,
      actions: '',
      activeMs: 100,
    );
    final run = initial.replay();
    final invalid = HanoiRun.command(run.puzzle.goal, run.puzzle.start);
    expect(
      () => HanoiSession.decode({
        ...initial.toRow(),
        'actions': invalid,
        'revision': 1,
      }),
      throwsFormatException,
    );
    expect(
      () => HanoiSession.decode({...initial.toRow(), 'completedMs': 100}),
      throwsFormatException,
    );
  });
}

List<(int, int)> _solve(int count, int from, int to) {
  if (count == 1) return [(from, to)];
  final via = 3 - from - to;
  return [
    ..._solve(count - 1, from, via),
    (from, to),
    ..._solve(count - 1, via, to),
  ];
}
