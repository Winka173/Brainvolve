import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/core/storage/progress_backup.dart';
import 'package:cognivia/games/framework/game_definition.dart';
import 'package:cognivia/games/problem_solving/route_optimizer_rules.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('v18 restores a half-built route', () async {
    final source = MemorySqlStore(NativeDatabase.memory());
    final target = MemorySqlStore(NativeDatabase.memory());
    addTearDown(source.close);
    addTearDown(target.close);
    var session = await source.startRouteOptimizer(
      seed: 61,
      tier: RouteOptimizerTier.standard,
    );
    var elapsed = 0;
    Future<void> send(MemorySqlStore store, String action) async {
      elapsed += 40;
      session = await store.saveRouteOptimizer(
        session,
        action,
        activeMs: elapsed,
      );
    }

    final map = session.replay().map;
    final first = map.neighbours(map.start).first;
    await send(source, RouteOptimizerRun.placeAction(first));
    final archive = ProgressBackup.decode(
      (await source.exportProgress()).encode(),
    );
    await target.restoreProgress(archive, RestoreMode.merge);
    session = (await target.activeRouteOptimizer())!;
    expect(archive.version, 18);
    expect(archive.routeOptimizerSessions!.single.toRow(), session.toRow());
    expect(session.replay().route, [map.start, first]);
    await send(target, RouteOptimizerRun.clearAction);
    expect(session.replay().route, [map.start]);
    for (var round = 0; round < RouteOptimizerTier.standard.rounds; round++) {
      if (round > 0) await send(target, RouteOptimizerRun.advanceAction);
      final m = session.replay().map;
      // Walk to the goal along any route, then check it.
      final path = <int>[m.start];
      bool walk() {
        if (path.last == m.goal) return true;
        for (final n in m.neighbours(path.last)) {
          if (path.contains(n)) continue;
          path.add(n);
          if (walk()) return true;
          path.removeLast();
        }
        return false;
      }

      walk();
      for (final place in path.skip(1)) {
        await send(target, RouteOptimizerRun.placeAction(place));
      }
      await send(target, RouteOptimizerRun.checkAction);
    }
    expect(session.replay().complete, isTrue);
    final history = (await target.completedHistory(
      game: GameDefinition.routeOptimizer,
    )).entries.single;
    expect(history.score, session.replay().points);
  });
}
