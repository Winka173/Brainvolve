import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/core/storage/progress_backup.dart';
import 'package:cognivia/games/framework/game_definition.dart';
import 'package:cognivia/games/logic/detective_logic_rules.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'v18 restores the exact case, cited proof and partially entered verdict',
    () async {
      final source = MemorySqlStore(NativeDatabase.memory());
      addTearDown(source.close);
      var active = await source.startDetectiveLogic(
        seed: 61,
        tier: DetectiveLogicTier.advanced,
      );
      final first = active.replay().puzzle;
      final citation = first.minimumProof.first;
      for (final action in [
        DetectiveLogicRun.choose(first.solution),
        DetectiveLogicRun.cite(citation),
      ]) {
        active = await source.saveDetectiveLogic(
          active,
          action,
          activeMs: active.activeMs + 10,
        );
      }
      final archive = ProgressBackup.decode(
        (await source.exportProgress()).encode(),
      );
      final target = MemorySqlStore(NativeDatabase.memory());
      addTearDown(target.close);
      await target.restoreProgress(archive, RestoreMode.merge);
      var recovered = (await target.activeDetectiveLogic())!;
      expect(archive.version, 18);
      expect(archive.detectiveLogicSessions!.single.toRow(), active.toRow());
      expect(recovered.replay().proof, {citation});
      expect(recovered.replay().suspect, first.solution);
      expect(recovered.replay().puzzle.file, first.file);
      expect(recovered.replay().puzzle.suspects, first.suspects);
      expect(recovered.replay().puzzle.clues, first.clues);
      while (recovered.completedMs == null) {
        var run = recovered.replay();
        if (run.reviewing) {
          recovered = await target.saveDetectiveLogic(
            recovered,
            DetectiveLogicRun.advanceAction,
            activeMs: recovered.activeMs + 10,
          );
          run = recovered.replay();
        }
        final actions = [
          if (run.suspect == null)
            DetectiveLogicRun.choose(run.puzzle.solution),
          for (final index in run.puzzle.minimumProof)
            if (!run.proof.contains(index)) DetectiveLogicRun.cite(index),
          DetectiveLogicRun.gradeAction,
        ];
        for (final action in actions) {
          recovered = await target.saveDetectiveLogic(
            recovered,
            action,
            activeMs: recovered.activeMs + 10,
          );
        }
      }
      final history = (await target.completedHistory(
        game: GameDefinition.detectiveLogic,
      )).entries.single;
      expect(history.score, 100);
      expect(history.activeMs, recovered.activeMs);
    },
  );
}
