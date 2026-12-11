import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/core/storage/progress_backup.dart';
import 'package:cognivia/games/framework/game_definition.dart';
import 'package:cognivia/games/problem_solving/resource_planner_rules.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('v18 restores a partial plan and grades every plan', () async {
    final source = MemorySqlStore(NativeDatabase.memory());
    final target = MemorySqlStore(NativeDatabase.memory());
    addTearDown(source.close);
    addTearDown(target.close);
    var session = await source.startResourcePlanner(
      seed: 61,
      tier: ResourcePlannerTier.standard,
    );
    var elapsed = 0;
    Future<void> send(MemorySqlStore store, String action) async {
      elapsed += 40;
      session = await store.saveResourcePlanner(
        session,
        action,
        activeMs: elapsed,
      );
    }

    await send(source, ResourcePlannerRun.doorAction(0));
    await send(source, ResourcePlannerRun.doorAction(2));
    final before = session.replay().plan;
    final archive = ProgressBackup.decode(
      (await source.exportProgress()).encode(),
    );
    await target.restoreProgress(archive, RestoreMode.merge);
    session = (await target.activeResourcePlanner())!;
    expect(archive.version, 18);
    expect(archive.resourcePlannerSessions!.single.toRow(), session.toRow());
    expect(session.replay().plan, before);
    expect(before[0], isNotNull);
    for (var round = 0; round < ResourcePlannerTier.standard.rounds; round++) {
      if (round > 0) await send(target, ResourcePlannerRun.advanceAction);
      final run = session.replay();
      final plan = run.puzzle.feasible()!;
      for (final (door, helper) in plan.indexed) {
        while (session.replay().plan[door] != helper) {
          await send(target, ResourcePlannerRun.doorAction(door));
        }
      }
      await send(target, ResourcePlannerRun.checkAction);
      expect(session.replay().correct, isTrue);
    }
    expect(session.replay().complete, isTrue);
    final history = (await target.completedHistory(
      game: GameDefinition.resourcePlanner,
    )).entries.single;
    expect(history.score, 100);
  });
}
