import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/core/storage/progress_backup.dart';
import 'package:cognivia/games/framework/game_definition.dart';
import 'package:cognivia/games/patterns/mosaic_match_rules.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('v18 restores turned tiles partway through a mosaic', () async {
    final source = MemorySqlStore(NativeDatabase.memory());
    final target = MemorySqlStore(NativeDatabase.memory());
    addTearDown(source.close);
    addTearDown(target.close);
    var session = await source.startMosaicMatch(
      seed: 61,
      tier: MosaicMatchTier.advanced,
    );
    var elapsed = 0;
    Future<void> send(MemorySqlStore store, String action) async {
      elapsed += 60;
      session = await store.saveMosaicMatch(session, action, activeMs: elapsed);
    }

    for (final cell in [0, 0, 5]) {
      await send(source, MosaicMatchRun.turnAction(cell));
    }
    final archive = ProgressBackup.decode(
      (await source.exportProgress()).encode(),
    );
    await target.restoreProgress(archive, RestoreMode.merge);
    session = (await target.activeMosaicMatch())!;
    expect(archive.version, 18);
    expect(archive.mosaicMatchSessions!.single.toRow(), session.toRow());
    final restored = session.replay();
    expect(restored.tiles[0], 2);
    expect(restored.tiles[5], 1);
    expect(restored.edits, 3);

    await send(target, MosaicMatchRun.clearAction);
    final goal = session.replay().puzzle.goal;
    for (final (cell, tile) in goal.indexed) {
      for (var turn = 0; turn < tile; turn++) {
        await send(target, MosaicMatchRun.turnAction(cell));
      }
    }
    await send(target, MosaicMatchRun.checkAction);
    expect(session.replay().correct, isTrue);
    for (var round = 1; round < MosaicMatchTier.advanced.rounds; round++) {
      await send(target, MosaicMatchRun.advanceAction);
      await send(target, MosaicMatchRun.checkAction);
    }
    expect(session.replay().complete, isTrue);
    final history = (await target.completedHistory(
      game: GameDefinition.mosaicMatch,
    )).entries.single;
    expect(history.score, 17);
    expect(history.activeMs, session.activeMs);
  });
}
