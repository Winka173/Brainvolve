import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/core/storage/progress_backup.dart';
import 'package:cognivia/games/framework/game_definition.dart';
import 'package:cognivia/games/problem_solving/limited_moves_rules.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('v18 restores lights and the move budget mid-board', () async {
    final source = MemorySqlStore(NativeDatabase.memory());
    final target = MemorySqlStore(NativeDatabase.memory());
    addTearDown(source.close);
    addTearDown(target.close);
    var session = await source.startLimitedMoves(
      seed: 61,
      tier: LimitedMovesTier.advanced,
    );
    var elapsed = 0;
    Future<void> send(MemorySqlStore store, String action) async {
      elapsed += 40;
      session = await store.saveLimitedMoves(
        session,
        action,
        activeMs: elapsed,
      );
    }

    await send(source, LimitedMovesRun.pressAction(0));
    final board = session.replay().lit;
    final archive = ProgressBackup.decode(
      (await source.exportProgress()).encode(),
    );
    await target.restoreProgress(archive, RestoreMode.merge);
    session = (await target.activeLimitedMoves())!;
    expect(archive.version, 18);
    expect(archive.limitedMovesSessions!.single.toRow(), session.toRow());
    expect(session.replay().lit, board);
    expect(session.replay().left, session.replay().board.budget - 1);
    expect(session.replay().moves, 1);
    await send(target, LimitedMovesRun.restartAction);
    expect(session.replay().lit, session.replay().board.lit);
    for (var round = 0; round < LimitedMovesTier.advanced.rounds; round++) {
      if (round > 0) await send(target, LimitedMovesRun.advanceAction);
      await send(target, LimitedMovesRun.giveUpAction);
    }
    expect(session.replay().complete, isTrue);
    final history = (await target.completedHistory(
      game: GameDefinition.limitedMoves,
    )).entries.single;
    expect(history.score, 0);
  });
}
