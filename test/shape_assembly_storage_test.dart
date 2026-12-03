import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/core/storage/progress_backup.dart';
import 'package:cognivia/games/framework/game_definition.dart';
import 'package:cognivia/games/spatial/shape_assembly_rules.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'v18 preserves a placed piece and the next orientation without losing coverage',
    () async {
      final source = MemorySqlStore(NativeDatabase.memory());
      final target = MemorySqlStore(NativeDatabase.memory());
      addTearDown(source.close);
      addTearDown(target.close);
      var session = await source.startShapeAssembly(
        seed: 61,
        tier: ShapeAssemblyTier.advanced,
      );
      final first = session.replay().panel.witness.first;
      final size = ShapeAssemblyTier.advanced.size;
      for (final action in [
        for (var turn = 0; turn < first.turns; turn++)
          ShapeAssemblyRun.rotateAction,
        ShapeAssemblyRun.placeAction(first.row, first.column, size),
        ShapeAssemblyRun.rotateAction,
      ]) {
        session = await source.saveShapeAssembly(
          session,
          action,
          activeMs: session.activeMs + 100,
        );
      }
      final reconstructed = session.replay().reconstructed;
      final backup = ProgressBackup.decode(
        (await source.exportProgress()).encode(),
      );
      await target.restoreProgress(backup, RestoreMode.merge);
      session = (await target.activeShapeAssembly())!;
      expect(backup.version, 18);
      expect(backup.shapeAssemblySessions!.single.toRow(), session.toRow());
      expect(session.replay().reconstructed, reconstructed);
      expect(session.replay().turns, 1);

      Future<void> send(String action) async {
        session = await target.saveShapeAssembly(
          session,
          action,
          activeMs: session.activeMs + 100,
        );
      }

      for (var round = 0; round < ShapeAssemblyTier.advanced.rounds; round++) {
        if (round > 0) await send(ShapeAssemblyRun.advanceAction);
        final panel = session.replay().panel;
        for (final (index, assembly) in panel.witness.indexed) {
          if (session.replay().placed.containsKey(index)) continue;
          final turns = (assembly.turns - session.replay().turns) % 4;
          for (var turn = 0; turn < turns; turn++) {
            await send(ShapeAssemblyRun.rotateAction);
          }
          await send(
            ShapeAssemblyRun.placeAction(assembly.row, assembly.column, size),
          );
        }
        await send(ShapeAssemblyRun.checkAction);
      }
      expect(session.replay().complete, isTrue);
      final history = (await target.completedHistory(
        game: GameDefinition.shapeAssembly,
      )).entries.single;
      expect(history.score, 100);
      expect(history.activeMs, session.activeMs);
    },
  );
}
