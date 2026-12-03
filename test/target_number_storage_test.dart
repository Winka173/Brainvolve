import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/core/storage/progress_backup.dart';
import 'package:cognivia/games/framework/game_definition.dart';
import 'package:cognivia/games/math/equation_builder_rules.dart';
import 'package:cognivia/games/math/target_number_rules.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'v18 preserves an unfinished calculation, active operands and durable undo',
    () async {
      final source = MemorySqlStore(NativeDatabase.memory());
      final target = MemorySqlStore(NativeDatabase.memory());
      addTearDown(source.close);
      addTearDown(target.close);
      var session = await source.startTargetNumber(
        seed: 61,
        tier: TargetNumberTier.advanced,
      );
      final initial = session.replay().puzzle.tiles;
      for (final action in [
        TargetNumberRun.tileAction(0),
        TargetNumberRun.tileAction(1),
        TargetNumberRun.operationAction(EquationOperator.add),
        TargetNumberRun.tileAction(0),
        TargetNumberRun.tileAction(2),
      ]) {
        session = await source.saveTargetNumber(
          session,
          action,
          activeMs: session.activeMs + 110,
        );
      }
      final backup = ProgressBackup.decode(
        (await source.exportProgress()).encode(),
      );
      await target.restoreProgress(backup, RestoreMode.merge);
      session = (await target.activeTargetNumber())!;
      expect(backup.version, 18);
      expect(backup.targetNumberSessions!.single.toRow(), session.toRow());
      expect(session.replay().first, 0);
      expect(session.replay().second, 2);
      expect(
        session.replay().lanes[0]!.value.toString(),
        '${initial[0] + initial[1]}',
      );

      Future<void> send(String action) async {
        session = await target.saveTargetNumber(
          session,
          action,
          activeMs: session.activeMs + 100,
        );
      }

      await send(TargetNumberRun.undoAction);
      expect(session.replay().remaining, 6);
      expect(session.replay().first, isNull);
      for (var round = 0; round < TargetNumberTier.advanced.rounds; round++) {
        if (round > 0) await send(TargetNumberRun.advanceAction);
        final used = <int>{};
        Future<int> follow(TargetExpression proof) async {
          if (proof.isLeaf) {
            final tiles = session.replay().puzzle.tiles;
            final lane = tiles.indexed
                .firstWhere(
                  (entry) =>
                      !used.contains(entry.$1) && '${entry.$2}' == proof.label,
                )
                .$1;
            used.add(lane);
            return lane;
          }
          final left = await follow(proof.left!);
          final right = await follow(proof.right!);
          await send(TargetNumberRun.tileAction(left));
          await send(TargetNumberRun.tileAction(right));
          await send(TargetNumberRun.operationAction(proof.operator!));
          return left;
        }

        await follow(session.replay().puzzle.witness);
        await send(TargetNumberRun.checkAction);
      }
      expect(session.replay().complete, isTrue);
      final history = (await target.completedHistory(
        game: GameDefinition.targetNumber,
      )).entries.single;
      expect(history.score, 100);
      expect(history.activeMs, session.activeMs);
    },
  );
}
