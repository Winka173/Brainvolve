import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/core/storage/progress_backup.dart';
import 'package:cognivia/games/framework/game_definition.dart';
import 'package:cognivia/games/multitasking/train_dispatcher_rules.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('v18 restores switches, parked trains and flips', () async {
    final source = MemorySqlStore(NativeDatabase.memory());
    final target = MemorySqlStore(NativeDatabase.memory());
    addTearDown(source.close);
    addTearDown(target.close);
    var session = await source.startTrainDispatcher(
      seed: 61,
      tier: TrainDispatcherTier.standard,
    );
    var elapsed = 0;
    Future<void> send(MemorySqlStore store, String action) async {
      elapsed += 40;
      session = await store.saveTrainDispatcher(
        session,
        action,
        activeMs: elapsed,
      );
    }

    await send(source, TrainDispatcherRun.flipAction(0));
    await send(source, TrainDispatcherRun.flipAction(1));
    final archive = ProgressBackup.decode(
      (await source.exportProgress()).encode(),
    );
    await target.restoreProgress(archive, RestoreMode.merge);
    session = (await target.activeTrainDispatcher())!;
    expect(archive.version, 18);
    expect(archive.trainDispatcherSessions!.single.toRow(), session.toRow());
    expect(session.replay().on.take(2), [true, true]);
    expect(session.replay().flips, 2);
    await send(target, TrainDispatcherRun.undoAction);
    expect(session.replay().flips, 1);
    await send(target, TrainDispatcherRun.restartAction);
    expect(session.replay().flips, 0);
    for (var round = 0; round < TrainDispatcherTier.standard.rounds; round++) {
      if (round > 0) await send(target, TrainDispatcherRun.advanceAction);
      final yard = session.replay().yard;
      // Follow a plan with the fewest flips, so the budget is never short.
      var best = <int>[];
      var bestCost = 1 << 30;
      void search(int t, List<bool> on, List<int> chosen, int cost) {
        if (cost >= bestCost) return;
        if (t == yard.trains.length) {
          bestCost = cost;
          best = [...chosen];
          return;
        }
        for (var q = 0; q < yard.platforms.length; q++) {
          if (yard.platforms[q] != yard.trains[t] || chosen.contains(q)) {
            continue;
          }
          final next = [...on];
          var extra = 0;
          for (final e in yard.path(q).entries) {
            if (next[e.key] != e.value) extra++;
            next[e.key] = e.value;
          }
          search(t + 1, next, [...chosen, q], cost + extra);
        }
      }

      search(0, List.filled(yard.switches, false), [], 0);
      for (final p in best) {
        for (final e in yard.path(p).entries) {
          if (session.replay().on[e.key] != e.value) {
            await send(target, TrainDispatcherRun.flipAction(e.key));
          }
        }
        await send(target, TrainDispatcherRun.dispatchAction);
      }
    }
    expect(session.replay().complete, isTrue);
    final history = (await target.completedHistory(
      game: GameDefinition.trainDispatcher,
    )).entries.single;
    expect(history.score, session.replay().points);
  });
}
