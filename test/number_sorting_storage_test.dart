import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/core/storage/progress_backup.dart';
import 'package:cognivia/games/framework/game_definition.dart';
import 'package:cognivia/games/math/number_sorting_rules.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'v18 round-trips Unicode actions and the exact displayed permutation',
    () async {
      final source = MemorySqlStore(NativeDatabase.memory());
      final target = MemorySqlStore(NativeDatabase.memory());
      addTearDown(source.close);
      addTearDown(target.close);
      var session = await source.startNumberSorting(
        seed: 61,
        tier: NumberSortingTier.advanced,
      );
      for (final (from, to) in [(8, 2), (2, 0), (5, 8)]) {
        session = await source.saveNumberSorting(
          session,
          NumberSortingRun.moveAction(from, to),
          activeMs: session.activeMs + 210,
        );
      }
      final order = session.replay().order;
      final backup = ProgressBackup.decode(
        (await source.exportProgress()).encode(),
      );
      await target.restoreProgress(backup, RestoreMode.merge);
      session = (await target.activeNumberSorting())!;
      expect(backup.version, 18);
      expect(backup.numberSortingSessions!.single.toRow(), session.toRow());
      expect(session.replay().order, order);
      for (var stage = 0; stage < NumberSortingTier.advanced.rounds; stage++) {
        if (stage > 0) {
          session = await target.saveNumberSorting(
            session,
            NumberSortingRun.advanceAction,
            activeMs: session.activeMs,
          );
        }
        final run = session.replay();
        final sorted = run.order.toList()
          ..sort((a, b) => run.board[a].compareValue(run.board[b]));
        for (final (to, id) in sorted.indexed) {
          final from = session.replay().order.indexOf(id);
          if (from == to) continue;
          session = await target.saveNumberSorting(
            session,
            NumberSortingRun.moveAction(from, to),
            activeMs: session.activeMs + 125,
          );
        }
        session = await target.saveNumberSorting(
          session,
          NumberSortingRun.checkAction,
          activeMs: session.activeMs + 150,
        );
      }
      expect(session.replay().complete, isTrue);
      final history = (await target.completedHistory(
        game: GameDefinition.numberSorting,
      )).entries.single;
      expect(history.score, 100);
      expect(history.activeMs, session.activeMs);
    },
  );
}
