import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/core/storage/progress_backup.dart';
import 'package:cognivia/games/framework/game_definition.dart';
import 'package:cognivia/games/logic/constraint_puzzle_rules.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'scoped v18 preserves a swap, the original constraints and the correct grade',
    () async {
      final source = MemorySqlStore(NativeDatabase.memory());
      addTearDown(source.close);
      var active = await source.startConstraintPuzzle(
        seed: 61,
        tier: ConstraintPuzzleTier.advanced,
      );
      final expected = active.replay().puzzle.positions;
      for (final move in ['00', '11', '01']) {
        active = await source.saveConstraintPuzzle(
          active,
          move,
          activeMs: active.activeMs + 10,
        );
      }
      final archive = ProgressBackup.decode(
        (await source.exportProgress()).encode(),
      );
      expect(archive.version, 18);
      expect(archive.constraintPuzzleSessions!.single.toRow(), active.toRow());
      final target = MemorySqlStore(NativeDatabase.memory());
      addTearDown(target.close);
      await target.restoreProgress(archive, RestoreMode.merge);
      var recovered = (await target.activeConstraintPuzzle())!;
      expect(recovered.toRow(), active.toRow());
      expect(recovered.replay().placed, {0: 1, 1: 0});
      expect(recovered.replay().puzzle.positions, expected);
      while (recovered.completedMs == null) {
        final run = recovered.replay();
        final wrong = run.puzzle.positions.indexed
            .where((item) => run.placed[item.$1] != item.$2)
            .firstOrNull;
        final move = run.reviewing
            ? ConstraintPuzzleRun.advanceAction
            : wrong == null
            ? ConstraintPuzzleRun.gradeAction
            : ConstraintPuzzleRun.place(wrong.$1, wrong.$2);
        recovered = await target.saveConstraintPuzzle(
          recovered,
          move,
          activeMs: recovered.activeMs + 10,
        );
      }
      final history = (await target.completedHistory(
        game: GameDefinition.constraintPuzzle,
      )).entries.single;
      expect(history.score, 100);
      expect(history.activeMs, recovered.activeMs);
    },
  );
}
