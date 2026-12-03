import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/core/storage/progress_backup.dart';
import 'package:cognivia/games/framework/game_definition.dart';
import 'package:cognivia/games/math/math_matrix_rules.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'v18 restores two independent drafts, signs and the active coordinate',
    () async {
      final source = MemorySqlStore(NativeDatabase.memory());
      final target = MemorySqlStore(NativeDatabase.memory());
      addTearDown(source.close);
      addTearDown(target.close);
      var session = await source.startMathMatrix(
        seed: 61,
        tier: MathMatrixTier.advanced,
      );
      final first = session.replay().panel.holes.first;
      final second = session.replay().panel.holes.elementAt(1);
      for (final action in [
        MathMatrixRun.signAction,
        '1',
        '3',
        MathMatrixRun.cellAction(second),
        '7',
      ]) {
        session = await source.saveMathMatrix(
          session,
          action,
          activeMs: session.activeMs + 101,
        );
      }
      final backup = ProgressBackup.decode(
        (await source.exportProgress()).encode(),
      );
      await target.restoreProgress(backup, RestoreMode.merge);
      session = (await target.activeMathMatrix())!;
      expect(backup.version, 18);
      expect(backup.mathMatrixSessions!.single.toRow(), session.toRow());
      expect(session.replay().entered(first), -13);
      expect(session.replay().entered(second), 7);
      expect(session.replay().active, second);

      Future<void> send(String action) async {
        session = await target.saveMathMatrix(
          session,
          action,
          activeMs: session.activeMs + 100,
        );
      }

      for (var index = 0; index < MathMatrixTier.advanced.rounds; index++) {
        if (index > 0) await send(MathMatrixRun.advanceAction);
        final panel = session.replay().panel;
        for (final cell in panel.holes) {
          if (session.replay().active != cell) {
            await send(MathMatrixRun.cellAction(cell));
          }
          if (session.replay().draft.isNotEmpty) {
            await send(MathMatrixRun.clearAction);
          }
          final number = panel.solution[cell];
          if (number < 0) await send(MathMatrixRun.signAction);
          for (final digit in '${number.abs()}'.split('')) {
            await send(digit);
          }
        }
        await send(MathMatrixRun.checkAction);
      }
      expect(session.replay().complete, isTrue);
      final history = (await target.completedHistory(
        game: GameDefinition.mathMatrix,
      )).entries.single;
      expect(history.score, 100);
      expect(history.activeMs, session.activeMs);
    },
  );
}
