import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/core/storage/progress_backup.dart';
import 'package:cognivia/games/framework/game_definition.dart';
import 'package:cognivia/games/logic/logic_gates_rules.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'v18 resumes an unfinished wire and retains the graded circuit',
    () async {
      final source = MemorySqlStore(NativeDatabase.memory());
      addTearDown(source.close);
      var active = await source.startLogicGates(
        seed: 61,
        tier: LogicGatesTier.advanced,
      );
      for (final action in 'a0'.split('')) {
        active = await source.saveLogicGates(
          active,
          action,
          activeMs: active.activeMs + 10,
        );
      }
      final archive = ProgressBackup.decode(
        (await source.exportProgress()).encode(),
      );
      final target = MemorySqlStore(NativeDatabase.memory());
      addTearDown(target.close);
      await target.restoreProgress(archive, RestoreMode.merge);
      var recovered = (await target.activeLogicGates())!;
      expect(archive.version, 18);
      expect(archive.logicGatesSessions!.single.toRow(), recovered.toRow());
      expect(recovered.replay().pendingGate, LogicGateKind.and);
      expect(recovered.replay().first, 0);
      expect(recovered.replay().gates, isEmpty);

      final puzzles = recovered.replay().deck.puzzles;
      var matches = 0;
      for (final (index, puzzle) in puzzles.indexed) {
        for (final action in (index == 0 ? '1n3?4+' : '-a01n3?4+').split('')) {
          recovered = await target.saveLogicGates(
            recovered,
            action,
            activeMs: recovered.activeMs + 10,
          );
        }
        final run = recovered.replay();
        for (var row = 0; row < puzzle.rowCount; row++) {
          final nand = row % 4 != 3;
          expect(run.outputAt(row), nand);
          if (nand == puzzle.target(row)) matches++;
        }
      }
      final history = (await target.completedHistory(
        game: GameDefinition.logicGates,
      )).entries.single;
      expect(history.score, (100 * matches / (puzzles.length * 8)).round());
      expect(history.activeMs, recovered.activeMs);
    },
  );
}
