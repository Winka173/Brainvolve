import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/core/storage/progress_backup.dart';
import 'package:cognivia/games/framework/game_definition.dart';
import 'package:cognivia/games/math/ratio_puzzle_rules.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'v18 restores the fractional draft and writes exact completed history',
    () async {
      final source = MemorySqlStore(NativeDatabase.memory());
      final target = MemorySqlStore(NativeDatabase.memory());
      addTearDown(source.close);
      addTearDown(target.close);
      var session = await source.startRatioPuzzle(
        seed: 61,
        tier: RatioPuzzleTier.advanced,
      );
      for (final action in ['1', '5', RatioPuzzleRun.slashAction]) {
        session = await source.saveRatioPuzzle(
          session,
          action,
          activeMs: session.activeMs + 113,
        );
      }
      final backup = ProgressBackup.decode(
        (await source.exportProgress()).encode(),
      );
      await target.restoreProgress(backup, RestoreMode.merge);
      session = (await target.activeRatioPuzzle())!;
      expect(backup.version, 18);
      expect(backup.ratioPuzzleSessions!.single.toRow(), session.toRow());
      expect(session.replay().written(0), '15/');

      Future<void> send(String action) async {
        session = await target.saveRatioPuzzle(
          session,
          action,
          activeMs: session.activeMs + 100,
        );
      }

      await send(RatioPuzzleRun.clearAction);
      for (var index = 0; index < RatioPuzzleTier.advanced.rounds; index++) {
        if (index > 0) await send(RatioPuzzleRun.advanceAction);
        final items = session.replay().board.answers;
        for (final (position, value) in items.indexed) {
          if (position > 0) await send(RatioPuzzleRun.selectAction(position));
          for (final action in value.toString().split('')) {
            await send(action);
          }
        }
        await send(RatioPuzzleRun.checkAction);
      }
      expect(session.replay().complete, isTrue);
      final history = (await target.completedHistory(
        game: GameDefinition.ratioPuzzle,
      )).entries.single;
      expect(history.score, 100);
      expect(history.activeMs, session.activeMs);
    },
  );
}
