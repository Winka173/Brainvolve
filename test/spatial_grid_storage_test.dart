import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/core/storage/progress_backup.dart';
import 'package:cognivia/games/framework/game_definition.dart';
import 'package:cognivia/games/spatial/spatial_grid_rules.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('v18 restores a partial arrangement and the selected shape', () async {
    final source = MemorySqlStore(NativeDatabase.memory());
    final target = MemorySqlStore(NativeDatabase.memory());
    addTearDown(source.close);
    addTearDown(target.close);
    var session = await source.startSpatialGrid(
      seed: 61,
      tier: SpatialGridTier.advanced,
    );
    var elapsed = 0;
    Future<void> send(MemorySqlStore store, String action) async {
      elapsed += 110;
      session = await store.saveSpatialGrid(session, action, activeMs: elapsed);
    }

    final solution = session.replay().puzzle.solution;
    await send(source, SpatialGridRun.cellAction(solution[0]));
    await send(source, SpatialGridRun.selectAction(2));
    await send(source, SpatialGridRun.cellAction(solution[2]));
    final archive = ProgressBackup.decode(
      (await source.exportProgress()).encode(),
    );
    await target.restoreProgress(archive, RestoreMode.merge);
    session = (await target.activeSpatialGrid())!;
    expect(archive.version, 18);
    expect(archive.spatialGridSessions!.single.toRow(), session.toRow());
    final restored = session.replay();
    expect(restored.cells, [solution[0], -1, solution[2], -1]);
    expect(restored.selected, 1);
    expect(restored.edits, 3);

    await send(target, SpatialGridRun.cellAction(solution[1]));
    await send(target, SpatialGridRun.cellAction(solution[3]));
    await send(target, SpatialGridRun.checkAction);
    expect(session.replay().correct, isTrue);
    for (var round = 1; round < SpatialGridTier.advanced.rounds; round++) {
      await send(target, SpatialGridRun.advanceAction);
      final wrong = session.replay().puzzle.solution.reversed.toList();
      for (final cell in wrong) {
        await send(target, SpatialGridRun.cellAction(cell));
      }
      await send(target, SpatialGridRun.checkAction);
    }
    expect(session.replay().complete, isTrue);
    final history = (await target.completedHistory(
      game: GameDefinition.spatialGrid,
    )).entries.single;
    expect(history.score, 17);
    expect(history.activeMs, session.activeMs);
  });
}
