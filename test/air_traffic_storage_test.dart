import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/core/storage/progress_backup.dart';
import 'package:cognivia/games/framework/game_definition.dart';
import 'package:cognivia/games/multitasking/air_traffic_rules.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('v18 restores holds mid-sky', () async {
    final source = MemorySqlStore(NativeDatabase.memory());
    final target = MemorySqlStore(NativeDatabase.memory());
    addTearDown(source.close);
    addTearDown(target.close);
    var session = await source.startAirTraffic(
      seed: 61,
      tier: AirTrafficTier.standard,
    );
    var elapsed = 0;
    Future<void> send(MemorySqlStore store, String action) async {
      elapsed += 40;
      session = await store.saveAirTraffic(session, action, activeMs: elapsed);
    }

    await send(source, AirTrafficRun.holdAction(0));
    await send(source, AirTrafficRun.holdAction(1));
    final archive = ProgressBackup.decode(
      (await source.exportProgress()).encode(),
    );
    await target.restoreProgress(archive, RestoreMode.merge);
    session = (await target.activeAirTraffic())!;
    expect(archive.version, 18);
    expect(archive.airTrafficSessions!.single.toRow(), session.toRow());
    expect(session.replay().holds, [1, 1, 0, 0]);
    for (var round = 0; round < AirTrafficTier.standard.rounds; round++) {
      if (round > 0) await send(target, AirTrafficRun.advanceAction);
      final space = session.replay().space;
      final plan = space.plans.firstWhere(space.safe);
      for (final (i, h) in plan.indexed) {
        while (session.replay().holds[i] != h) {
          await send(target, AirTrafficRun.holdAction(i));
        }
      }
      await send(target, AirTrafficRun.checkAction);
      expect(session.replay().correct, isTrue);
    }
    expect(session.replay().complete, isTrue);
    final history = (await target.completedHistory(
      game: GameDefinition.airTraffic,
    )).entries.single;
    expect(history.score, 100);
  });
}
