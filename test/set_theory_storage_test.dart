import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/core/storage/progress_backup.dart';
import 'package:cognivia/games/framework/game_definition.dart';
import 'package:cognivia/games/logic/set_theory_rules.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'v18 restores an unchecked selection and history distinguishes exact sets',
    () async {
      final source = MemorySqlStore(NativeDatabase.memory());
      addTearDown(source.close);
      var active = await source.startSetTheory(
        seed: 61,
        tier: SetTheoryTier.advanced,
      );
      final puzzle = active.replay().puzzle;
      final extra = Iterable.generate(
        puzzle.elements,
        (index) => index + 1,
      ).firstWhere((index) => !SetTheoryPuzzle.has(puzzle.target, index));
      active = await source.saveSetTheory(
        active,
        SetTheoryRun.toggle(extra),
        activeMs: 600,
      );
      final archive = ProgressBackup.decode(
        (await source.exportProgress()).encode(),
      );
      final target = MemorySqlStore(NativeDatabase.memory());
      addTearDown(target.close);
      await target.restoreProgress(archive, RestoreMode.merge);
      var recovered = (await target.activeSetTheory())!;
      expect(archive.version, 18);
      expect(archive.setTheorySessions!.single.toRow(), active.toRow());
      expect(recovered.replay().puzzle.members(recovered.replay().selected), [
        extra,
      ]);
      expect(recovered.replay().puzzle.sets, puzzle.sets);
      while (recovered.completedMs == null) {
        final run = recovered.replay();
        final remaining = run.puzzle.target & ~run.selected;
        final next = run.reviewing
            ? SetTheoryRun.advanceAction
            : remaining == 0
            ? SetTheoryRun.gradeAction
            : SetTheoryRun.toggle(run.puzzle.members(remaining).first);
        recovered = await target.saveSetTheory(
          recovered,
          next,
          activeMs: recovered.activeMs + 10,
        );
      }
      final history = (await target.completedHistory(
        game: GameDefinition.setTheory,
      )).entries.single;
      expect(history.score, 90);
      expect(history.activeMs, recovered.activeMs);
    },
  );
}
