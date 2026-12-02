import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/core/storage/progress_backup.dart';
import 'package:cognivia/games/framework/game_definition.dart';
import 'package:cognivia/games/logic/domino_logic_rules.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'v18 restores orientation and the first half of an unfinished domino',
    () async {
      final source = MemorySqlStore(NativeDatabase.memory());
      addTearDown(source.close);
      var active = await source.startDominoLogic(
        seed: 61,
        tier: DominoLogicTier.advanced,
      );
      final puzzle = active.replay().puzzle;
      final chosen = puzzle.tiles.indexWhere((tile) => tile.$1 != tile.$2);
      final placement = puzzle.witness[chosen];
      for (final action in [
        DominoLogicRun.chooseTile(chosen),
        DominoLogicRun.flipAction,
        DominoLogicRun.chooseCell(placement.second),
      ]) {
        active = await source.saveDominoLogic(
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
      var recovered = (await target.activeDominoLogic())!;
      expect(archive.version, 18);
      expect(archive.dominoLogicSessions!.single.toRow(), active.toRow());
      expect(recovered.replay().tile, chosen);
      expect(recovered.replay().first, placement.second);
      expect(recovered.replay().flipped, isTrue);
      expect(recovered.replay().placements, isEmpty);
      recovered = await target.saveDominoLogic(
        recovered,
        DominoLogicRun.chooseCell(placement.first),
        activeMs: recovered.activeMs + 10,
      );
      while (recovered.completedMs == null) {
        var run = recovered.replay();
        if (run.reviewing) {
          recovered = await target.saveDominoLogic(
            recovered,
            DominoLogicRun.advanceAction,
            activeMs: recovered.activeMs + 10,
          );
          run = recovered.replay();
        }
        for (final (tile, move) in run.puzzle.witness.indexed) {
          if (run.placements.containsKey(tile)) continue;
          for (final action in [
            DominoLogicRun.chooseTile(tile),
            DominoLogicRun.chooseCell(move.first),
            DominoLogicRun.chooseCell(move.second),
          ]) {
            recovered = await target.saveDominoLogic(
              recovered,
              action,
              activeMs: recovered.activeMs + 10,
            );
          }
        }
        recovered = await target.saveDominoLogic(
          recovered,
          DominoLogicRun.gradeAction,
          activeMs: recovered.activeMs + 10,
        );
      }
      final history = (await target.completedHistory(
        game: GameDefinition.dominoLogic,
      )).entries.single;
      expect(history.score, 100);
      expect(history.activeMs, recovered.activeMs);
    },
  );
}
