import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/core/storage/progress_backup.dart';
import 'package:cognivia/games/framework/game_definition.dart';
import 'package:cognivia/games/memory/memory_matrix_rules.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'v18 preserves completed position and shape layers plus a partial texture',
    () async {
      final source = MemorySqlStore(NativeDatabase.memory());
      addTearDown(source.close);
      var active = await source.startMemoryMatrix(
        seed: 61,
        tier: MemoryMatrixTier.standard,
      );
      while (active.replay().phase != MemoryMatrixPhase.textures) {
        active = await source.saveMemoryMatrix(
          active,
          _next(active.replay()),
          activeMs: active.activeMs + 10,
        );
      }
      active = await source.saveMemoryMatrix(
        active,
        _next(active.replay()),
        activeMs: active.activeMs + 10,
      );
      final archive = ProgressBackup.decode(
        (await source.exportProgress()).encode(),
      );
      expect(archive.version, 18);
      expect(archive.memoryMatrixSessions!.single.toRow(), active.toRow());
      final target = MemorySqlStore(NativeDatabase.memory());
      addTearDown(target.close);
      await target.restoreProgress(archive, RestoreMode.merge);
      var recovered = (await target.activeMemoryMatrix())!;
      expect(recovered.toRow(), active.toRow());
      final run = recovered.replay();
      expect(run.phase, MemoryMatrixPhase.textures);
      expect(run.marks, hasLength(5));
      expect(run.shapes, hasLength(5));
      expect(run.textures, hasLength(1));
      while (recovered.completedMs == null) {
        recovered = await target.saveMemoryMatrix(
          recovered,
          _next(recovered.replay()),
          activeMs: recovered.activeMs + 10,
        );
      }
      final history = (await target.completedHistory(
        game: GameDefinition.memoryMatrix,
      )).entries.single;
      expect(history.score, 100);
      expect(history.activeMs, recovered.activeMs);
    },
  );
}

String _next(MemoryMatrixRun run) {
  const nextLayer = MemoryMatrixRun.nextLayerAction;
  final tiles = run.board.tiles;
  return switch (run.phase) {
    MemoryMatrixPhase.study => MemoryMatrixRun.hideAction,
    MemoryMatrixPhase.review => MemoryMatrixRun.advanceAction,
    MemoryMatrixPhase.positions =>
      run.filled == tiles.length
          ? nextLayer
          : MemoryMatrixRun.mark(
              tiles.keys.firstWhere((cell) => !run.marks.contains(cell)),
            ),
    MemoryMatrixPhase.shapes =>
      run.filled == tiles.length
          ? nextLayer
          : _missing(tiles, run.shapes, (tile) => tile.shape.index),
    MemoryMatrixPhase.textures =>
      run.filled == tiles.length
          ? nextLayer
          : _missing(tiles, run.textures, (tile) => tile.texture.index),
  };
}

String _missing(
  Map<int, MatrixTile> tiles,
  Map<int, Object> entered,
  int Function(MatrixTile) index,
) {
  final cell = tiles.keys.firstWhere((cell) => !entered.containsKey(cell));
  return MemoryMatrixRun.setAttribute(cell, index(tiles[cell]!));
}
