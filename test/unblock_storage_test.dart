import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/core/storage/progress_backup.dart';
import 'package:cognivia/games/framework/game_definition.dart';
import 'package:cognivia/games/problem_solving/unblock_rules.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('v18 restores the board, selection and undo history', () async {
    final source = MemorySqlStore(NativeDatabase.memory());
    final target = MemorySqlStore(NativeDatabase.memory());
    addTearDown(source.close);
    addTearDown(target.close);
    var session = await source.startUnblock(
      seed: 61,
      tier: UnblockTier.starter,
    );
    var elapsed = 0;
    Future<void> send(MemorySqlStore store, String action) async {
      elapsed += 40;
      session = await store.saveUnblock(session, action, activeMs: elapsed);
    }

    final run = session.replay();
    final movable = [
      for (var i = 0; i < run.blocks.length; i++)
        for (final by in const [-1, 1])
          if (canSlide(run.blocks, i, by)) (i, by),
    ].first;
    if (movable.$1 != 0) {
      await send(source, UnblockRun.selectAction(movable.$1));
    }
    await send(
      source,
      movable.$2 > 0 ? UnblockRun.forwardAction : UnblockRun.backAction,
    );
    final archive = ProgressBackup.decode(
      (await source.exportProgress()).encode(),
    );
    await target.restoreProgress(archive, RestoreMode.merge);
    session = (await target.activeUnblock())!;
    expect(archive.version, 18);
    expect(archive.unblockSessions!.single.toRow(), session.toRow());
    expect(session.replay().selected, movable.$1);
    expect(session.replay().moves, 1);
    await send(target, UnblockRun.undoAction);
    expect(
      boardKey(session.replay().blocks),
      boardKey(session.replay().puzzle.blocks),
    );
    for (var round = 0; round < UnblockTier.starter.rounds; round++) {
      if (round > 0) await send(target, UnblockRun.advanceAction);
      await send(target, UnblockRun.giveUpAction);
    }
    expect(session.replay().complete, isTrue);
    final history = (await target.completedHistory(
      game: GameDefinition.unblock,
    )).entries.single;
    expect(history.score, 0);
  });
}
