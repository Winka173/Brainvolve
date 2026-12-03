import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/core/storage/progress_backup.dart';
import 'package:cognivia/games/framework/game_definition.dart';
import 'package:cognivia/games/math/arithmetic_path_rules.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'v18 restores the exact route and permits the same undo after transfer',
    () async {
      final source = MemorySqlStore(NativeDatabase.memory());
      final target = MemorySqlStore(NativeDatabase.memory());
      addTearDown(source.close);
      addTearDown(target.close);
      var session = await source.startArithmeticPath(
        seed: 61,
        tier: ArithmeticPathTier.advanced,
      );
      final initial = session.replay().panel.witness.take(4).toList();
      for (final cell in initial.skip(1)) {
        session = await source.saveArithmeticPath(
          session,
          ArithmeticPathRun.cellAction(cell),
          activeMs: session.activeMs + 113,
        );
      }
      final value = session.replay().value;
      final backup = ProgressBackup.decode(
        (await source.exportProgress()).encode(),
      );
      await target.restoreProgress(backup, RestoreMode.merge);
      session = (await target.activeArithmeticPath())!;
      expect(backup.version, 18);
      expect(backup.arithmeticPathSessions!.single.toRow(), session.toRow());
      expect(session.replay().route, initial);
      expect(session.replay().value, value);

      Future<void> send(String action) async {
        session = await target.saveArithmeticPath(
          session,
          action,
          activeMs: session.activeMs + 100,
        );
      }

      await send(ArithmeticPathRun.undoAction);
      expect(session.replay().route, initial.take(3));
      for (var index = 0; index < ArithmeticPathTier.advanced.rounds; index++) {
        if (index > 0) await send(ArithmeticPathRun.advanceAction);
        final run = session.replay();
        for (final cell in run.panel.witness.skip(run.route.length)) {
          await send(ArithmeticPathRun.cellAction(cell));
        }
        await send(ArithmeticPathRun.checkAction);
      }
      expect(session.replay().complete, isTrue);
      final history = (await target.completedHistory(
        game: GameDefinition.arithmeticPath,
      )).entries.single;
      expect(history.score, 100);
      expect(history.activeMs, session.activeMs);
    },
  );
}
