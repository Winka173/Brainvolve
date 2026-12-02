import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/core/storage/progress_backup.dart';
import 'package:cognivia/games/framework/game_definition.dart';
import 'package:cognivia/games/math/number_balance_rules.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'v18 restores an assigned tile and the current side before exact grading',
    () async {
      final source = MemorySqlStore(NativeDatabase.memory());
      final target = MemorySqlStore(NativeDatabase.memory());
      addTearDown(source.close);
      addTearDown(target.close);
      var session = await source.startNumberBalance(
        seed: 61,
        tier: NumberBalanceTier.advanced,
      );
      final puzzle = session.replay().puzzle;
      session = await source.saveNumberBalance(
        session,
        NumberBalanceRun.tileAction(puzzle.solution.left),
        activeMs: 250,
      );
      final backup = ProgressBackup.decode(
        (await source.exportProgress()).encode(),
      );
      expect(backup.version, 18);
      await target.restoreProgress(backup, RestoreMode.merge);
      session = (await target.activeNumberBalance())!;
      expect(backup.numberBalanceSessions!.single.toRow(), session.toRow());
      expect(session.replay().side, BalanceSide.right);
      expect(session.replay().left, puzzle.solution.left);
      expect(session.replay().right, isNull);
      expect(session.replay().puzzle.tiles, puzzle.tiles);
      for (final (index, board) in session.replay().deck.puzzles.indexed) {
        final right = index == 0
            ? List.generate(board.tiles.length, (index) => index).firstWhere(
                (index) =>
                    index != board.solution.left &&
                    index != board.solution.right,
              )
            : board.solution.right;
        for (final action in [
          if (index > 0) NumberBalanceRun.advanceAction,
          if (index > 0) NumberBalanceRun.tileAction(board.solution.left),
          NumberBalanceRun.tileAction(right),
          NumberBalanceRun.checkAction,
        ]) {
          session = await target.saveNumberBalance(
            session,
            action,
            activeMs: session.activeMs + 95,
          );
        }
      }
      expect(session.replay().hits, 5);
      final entry = (await target.completedHistory(
        game: GameDefinition.numberBalance,
      )).entries.single;
      expect(entry.score, 83);
      expect(entry.activeMs, session.activeMs);
    },
  );
}
