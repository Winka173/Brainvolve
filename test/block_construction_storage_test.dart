import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/core/storage/progress_backup.dart';
import 'package:cognivia/games/framework/game_definition.dart';
import 'package:cognivia/games/spatial/block_construction_rules.dart';
import 'package:cognivia/games/spatial/block_construction_session.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'v18 restores the unfinished build, layer, view and edit history',
    () async {
      final source = MemorySqlStore(NativeDatabase.memory());
      final target = MemorySqlStore(NativeDatabase.memory());
      addTearDown(source.close);
      addTearDown(target.close);
      var session = await source.startBlockConstruction(
        seed: 61,
        tier: BlockConstructionTier.advanced,
      );
      var elapsed = 0;
      for (final action in [
        BlockConstructionRun.cellAction(5),
        BlockConstructionRun.cellAction(6),
        BlockConstructionRun.layerAction(2),
        BlockConstructionRun.cellAction(5),
        BlockConstructionRun.turnAction,
        BlockConstructionRun.cellAction(6),
        BlockConstructionRun.undoAction,
      ]) {
        elapsed += 120;
        session = await source.saveBlockConstruction(
          session,
          action,
          activeMs: elapsed,
        );
      }
      final saved = session.replay();
      expect(saved.built.blocks, 3);
      final archive = ProgressBackup.decode(
        (await source.exportProgress()).encode(),
      );
      await target.restoreProgress(archive, RestoreMode.merge);
      session = (await target.activeBlockConstruction())!;
      expect(archive.version, 18);
      expect(
        archive.blockConstructionSessions!.single.toRow(),
        session.toRow(),
      );
      final restored = session.replay();
      expect(restored.built.heights, saved.built.heights);
      expect(restored.layer, 2);
      expect(restored.turn, 1);
      expect(restored.edits, 7);

      Future<void> send(String action) async {
        session = await target.saveBlockConstruction(
          session,
          action,
          activeMs: session.activeMs + 150,
        );
      }

      await send(BlockConstructionRun.undoAction);
      expect(session.replay().built.blocks, 2);
      await send(BlockConstructionRun.clearAction);
      final first = session.replay().puzzle.target;
      for (var layer = 1; layer <= first.height; layer++) {
        if (session.replay().layer != layer) {
          await send(BlockConstructionRun.layerAction(layer));
        }
        for (final (index, height) in first.heights.indexed) {
          if (height >= layer) {
            await send(BlockConstructionRun.cellAction(index));
          }
        }
      }
      for (
        var index = 0;
        index < BlockConstructionTier.advanced.rounds;
        index++
      ) {
        if (index > 0) await send(BlockConstructionRun.advanceAction);
        await send(BlockConstructionRun.checkAction);
      }
      expect(session.replay().complete, isTrue);
      expect(session.replay().totalCorrect, 1);
      final history = (await target.completedHistory(
        game: GameDefinition.blockConstruction,
      )).entries.single;
      expect(history.score, 10);
      expect(history.activeMs, session.activeMs);
      expect(
        () => BlockConstructionSession.decode({
          ...session.toRow(),
          'actions': '${session.actions}+',
          'revision': session.revision + 1,
        }),
        throwsFormatException,
      );
    },
  );
}
