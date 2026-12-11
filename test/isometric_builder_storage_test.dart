import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/core/storage/progress_backup.dart';
import 'package:cognivia/games/framework/game_definition.dart';
import 'package:cognivia/games/spatial/isometric_builder_rules.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('v18 restores the unfinished build and its layer', () async {
    final source = MemorySqlStore(NativeDatabase.memory());
    final target = MemorySqlStore(NativeDatabase.memory());
    addTearDown(source.close);
    addTearDown(target.close);
    var session = await source.startIsometricBuilder(
      seed: 61,
      tier: IsometricBuilderTier.advanced,
    );
    var elapsed = 0;
    Future<void> send(MemorySqlStore store, String action) async {
      elapsed += 95;
      session = await store.saveIsometricBuilder(
        session,
        action,
        activeMs: elapsed,
      );
    }

    Future<void> build(MemorySqlStore store, List<int> heights) async {
      final top = heights.reduce((a, b) => a > b ? a : b);
      for (var layer = 1; layer <= top; layer++) {
        if (session.replay().layer != layer) {
          await send(store, IsometricBuilderRun.layerAction(layer));
        }
        for (final (cell, height) in heights.indexed) {
          if (height >= layer) {
            await send(store, IsometricBuilderRun.cellAction(cell));
          }
        }
      }
    }

    final first = session.replay().puzzle.target;
    final firstLayer = [for (final h in first) h > 0 ? 1 : 0];
    await build(source, firstLayer);
    await send(source, IsometricBuilderRun.layerAction(2));
    final archive = ProgressBackup.decode(
      (await source.exportProgress()).encode(),
    );
    await target.restoreProgress(archive, RestoreMode.merge);
    session = (await target.activeIsometricBuilder())!;
    expect(archive.version, 18);
    expect(archive.isometricBuilderSessions!.single.toRow(), session.toRow());
    expect(session.replay().built, firstLayer);
    expect(session.replay().layer, 2);

    await send(target, IsometricBuilderRun.clearAction);
    await build(target, first);
    await send(target, IsometricBuilderRun.checkAction);
    expect(session.replay().correct, isTrue);
    for (var round = 1; round < IsometricBuilderTier.advanced.rounds; round++) {
      await send(target, IsometricBuilderRun.advanceAction);
      await send(target, IsometricBuilderRun.checkAction);
    }
    expect(session.replay().complete, isTrue);
    final history = (await target.completedHistory(
      game: GameDefinition.isometricBuilder,
    )).entries.single;
    expect(history.score, 17);
    expect(history.activeMs, session.activeMs);
  });
}
