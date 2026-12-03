import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/core/storage/progress_backup.dart';
import 'package:cognivia/games/framework/game_definition.dart';
import 'package:cognivia/games/spatial/tangram_rules.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'v18 preserves the placement, active piece, orientation and preview anchor',
    () async {
      final source = MemorySqlStore(NativeDatabase.memory());
      final target = MemorySqlStore(NativeDatabase.memory());
      addTearDown(source.close);
      addTearDown(target.close);
      var session = await source.startTangram(
        seed: 61,
        tier: TangramTier.advanced,
      );
      final first = session.replay().panel.witness.first;
      for (final action in [
        for (var turn = 0; turn < first.turns; turn++) TangramRun.rotateAction,
        TangramRun.anchorAction(
          first.row,
          first.column,
          TangramTier.advanced.size,
        ),
        TangramRun.placeAction,
        TangramRun.rotateAction,
        TangramRun.anchorAction(2, 3, TangramTier.advanced.size),
      ]) {
        session = await source.saveTangram(
          session,
          action,
          activeMs: session.activeMs + 120,
        );
      }
      final backup = ProgressBackup.decode(
        (await source.exportProgress()).encode(),
      );
      await target.restoreProgress(backup, RestoreMode.merge);
      session = (await target.activeTangram())!;
      expect(backup.version, 18);
      expect(backup.tangramSessions!.single.toRow(), session.toRow());
      expect(session.replay().active, 1);
      expect(session.replay().turns, 1);
      expect(session.replay().trying!.row, 2);
      expect(session.replay().trying!.column, 3);
      expect(session.replay().placed.keys, [0]);

      Future<void> send(String action) async {
        session = await target.saveTangram(
          session,
          action,
          activeMs: session.activeMs + 100,
        );
      }

      for (var round = 0; round < TangramTier.advanced.rounds; round++) {
        if (round > 0) await send(TangramRun.advanceAction);
        final panel = session.replay().panel;
        for (final (index, position) in panel.witness.indexed) {
          if (session.replay().placed.containsKey(index)) continue;
          if (session.replay().active != index) {
            await send(TangramRun.pieceAction(index));
          }
          final turns = (position.turns - session.replay().turns) % 4;
          for (var angle = 0; angle < turns; angle++) {
            await send(TangramRun.rotateAction);
          }
          if (position.flipped != session.replay().flipped) {
            await send(TangramRun.reflectAction);
          }
          await send(
            TangramRun.anchorAction(position.row, position.column, panel.size),
          );
          await send(TangramRun.placeAction);
        }
        await send(TangramRun.checkAction);
      }
      expect(session.replay().complete, isTrue);
      final history = (await target.completedHistory(
        game: GameDefinition.tangram,
      )).entries.single;
      expect(history.score, 100);
      expect(history.activeMs, session.activeMs);
    },
  );
}
