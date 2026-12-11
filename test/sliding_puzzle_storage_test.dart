import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/core/storage/progress_backup.dart';
import 'package:cognivia/games/framework/game_definition.dart';
import 'package:cognivia/games/problem_solving/sliding_puzzle_rules.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('v18 restores the board and move count mid-puzzle', () async {
    final source = MemorySqlStore(NativeDatabase.memory());
    final target = MemorySqlStore(NativeDatabase.memory());
    addTearDown(source.close);
    addTearDown(target.close);
    var session = await source.startSlidingPuzzle(
      seed: 61,
      tier: SlidingPuzzleTier.advanced,
    );
    var elapsed = 0;
    Future<void> send(MemorySqlStore store, String action) async {
      elapsed += 40;
      session = await store.saveSlidingPuzzle(
        session,
        action,
        activeMs: elapsed,
      );
    }

    final first = SlidingPuzzleDeck.slidable(session.replay().board, 4).first;
    await send(source, SlidingPuzzleRun.slideAction(first));
    final board = session.replay().board;
    final archive = ProgressBackup.decode(
      (await source.exportProgress()).encode(),
    );
    await target.restoreProgress(archive, RestoreMode.merge);
    session = (await target.activeSlidingPuzzle())!;
    expect(archive.version, 18);
    expect(archive.slidingPuzzleSessions!.single.toRow(), session.toRow());
    expect(session.replay().board, board);
    expect(session.replay().moves, 1);
    await send(target, SlidingPuzzleRun.restartAction);
    expect(session.replay().board, session.replay().puzzle.start);
    for (var round = 0; round < SlidingPuzzleTier.advanced.rounds; round++) {
      if (round > 0) await send(target, SlidingPuzzleRun.advanceAction);
      await send(target, SlidingPuzzleRun.giveUpAction);
    }
    expect(session.replay().complete, isTrue);
    final history = (await target.completedHistory(
      game: GameDefinition.slidingPuzzle,
    )).entries.single;
    expect(history.score, 0);
  });
}
