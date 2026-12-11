import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/core/storage/progress_backup.dart';
import 'package:cognivia/games/framework/game_definition.dart';
import 'package:cognivia/games/problem_solving/traffic_control_rules.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('v18 restores signal steps mid-scenario', () async {
    final source = MemorySqlStore(NativeDatabase.memory());
    final target = MemorySqlStore(NativeDatabase.memory());
    addTearDown(source.close);
    addTearDown(target.close);
    var session = await source.startTrafficControl(
      seed: 61,
      tier: TrafficControlTier.standard,
    );
    var elapsed = 0;
    Future<void> send(MemorySqlStore store, String action) async {
      elapsed += 40;
      session = await store.saveTrafficControl(
        session,
        action,
        activeMs: elapsed,
      );
    }

    final plan = session.replay().scenario.plans.first;
    await send(source, TrafficControlRun.phaseAction(plan[0]));
    await send(source, TrafficControlRun.phaseAction(plan[1]));
    final archive = ProgressBackup.decode(
      (await source.exportProgress()).encode(),
    );
    await target.restoreProgress(archive, RestoreMode.merge);
    session = (await target.activeTrafficControl())!;
    expect(archive.version, 18);
    expect(archive.trafficControlSessions!.single.toRow(), session.toRow());
    expect(session.replay().phases, plan.take(2).toList());
    for (var round = 0; round < TrafficControlTier.standard.rounds; round++) {
      if (round > 0) await send(target, TrafficControlRun.advanceAction);
      final steps = session.replay().scenario.plans.first;
      for (final phase in steps.skip(session.replay().tick)) {
        await send(target, TrafficControlRun.phaseAction(phase));
      }
      expect(session.replay().correct, isTrue);
    }
    expect(session.replay().complete, isTrue);
    final history = (await target.completedHistory(
      game: GameDefinition.trafficControl,
    )).entries.single;
    expect(history.score, 100);
  });
}
