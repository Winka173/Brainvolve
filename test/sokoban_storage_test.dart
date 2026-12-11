import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/core/storage/progress_backup.dart';
import 'package:cognivia/games/framework/game_definition.dart';
import 'package:cognivia/games/problem_solving/sokoban_rules.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('v18 restores positions and undo history mid-level', () async {
    final source = MemorySqlStore(NativeDatabase.memory());
    final target = MemorySqlStore(NativeDatabase.memory());
    addTearDown(source.close);
    addTearDown(target.close);
    var session = await source.startSokoban(
      seed: 61,
      tier: SokobanTier.starter,
    );
    var elapsed = 0;
    Future<void> send(MemorySqlStore store, String action) async {
      elapsed += 40;
      session = await store.saveSokoban(session, action, activeMs: elapsed);
    }

    final legal = [
      for (final move in Move.values)
        if (session.replay().canApply(SokobanRun.moveAction(move))) move,
    ];
    await send(source, SokobanRun.moveAction(legal.first));
    final moved = session.replay().player;
    final archive = ProgressBackup.decode(
      (await source.exportProgress()).encode(),
    );
    await target.restoreProgress(archive, RestoreMode.merge);
    session = (await target.activeSokoban())!;
    expect(archive.version, 18);
    expect(archive.sokobanSessions!.single.toRow(), session.toRow());
    expect(session.replay().player, moved);
    expect(session.replay().moves, 1);
    await send(target, SokobanRun.undoAction);
    expect(session.replay().player, session.replay().level.player);
    for (var round = 0; round < SokobanTier.starter.rounds; round++) {
      if (round > 0) await send(target, SokobanRun.advanceAction);
      await send(target, SokobanRun.giveUpAction);
    }
    expect(session.replay().complete, isTrue);
    final history = (await target.completedHistory(
      game: GameDefinition.sokoban,
    )).entries.single;
    expect(history.score, 0);
  });
}
