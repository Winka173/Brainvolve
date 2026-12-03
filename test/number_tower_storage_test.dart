import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/core/storage/progress_backup.dart';
import 'package:cognivia/games/framework/game_definition.dart';
import 'package:cognivia/games/math/number_tower_rules.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'v18 preserves the selected slot, tile identity, and the graded tower',
    () async {
      final source = MemorySqlStore(NativeDatabase.memory());
      final target = MemorySqlStore(NativeDatabase.memory());
      addTearDown(source.close);
      addTearDown(target.close);
      var session = await source.startNumberTower(
        seed: 61,
        tier: NumberTowerTier.advanced,
      );
      final panel = session.replay().panel;
      final needed = panel.holes.map((cell) => panel.solution[cell]).toSet();
      final decoy = panel.tiles.indexWhere((value) => !needed.contains(value));
      final originalCell = session.replay().active;
      session = await source.saveNumberTower(
        session,
        NumberTowerRun.tileAction(decoy),
        activeMs: 300,
      );
      final backup = ProgressBackup.decode(
        (await source.exportProgress()).encode(),
      );
      await target.restoreProgress(backup, RestoreMode.merge);
      session = (await target.activeNumberTower())!;
      expect(backup.version, 18);
      expect(backup.numberTowerSessions!.single.toRow(), session.toRow());
      expect(session.replay().filled, {originalCell: decoy});
      expect(session.replay().panel.solution, panel.solution);
      for (final (index, exercise) in session.replay().deck.panels.indexed) {
        if (index > 0) {
          session = await target.saveNumberTower(
            session,
            NumberTowerRun.advanceAction,
            activeMs: session.activeMs,
          );
        }
        for (final cell in exercise.holes) {
          final run = session.replay();
          if (run.filled.containsKey(cell)) continue;
          expect(run.active, cell);
          final tile = exercise.tiles.indexed
              .firstWhere(
                (entry) =>
                    entry.$2 == exercise.solution[cell] &&
                    !run.filled.containsValue(entry.$1),
              )
              .$1;
          session = await target.saveNumberTower(
            session,
            NumberTowerRun.tileAction(tile),
            activeMs: session.activeMs + 100,
          );
        }
        session = await target.saveNumberTower(
          session,
          NumberTowerRun.checkAction,
          activeMs: session.activeMs + 110,
        );
      }
      final run = session.replay();
      final history = (await target.completedHistory(
        game: GameDefinition.numberTower,
      )).entries.single;
      expect((run.wins, run.rightCells, run.scoredCells), (5, 47, 48));
      expect(history.score, 83);
      expect(history.activeMs, session.activeMs);
    },
  );
}
