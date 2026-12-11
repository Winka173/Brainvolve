import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/core/storage/progress_backup.dart';
import 'package:cognivia/games/framework/game_definition.dart';
import 'package:cognivia/games/multitasking/kitchen_manager_rules.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('v18 restores station plans mid-service', () async {
    final source = MemorySqlStore(NativeDatabase.memory());
    final target = MemorySqlStore(NativeDatabase.memory());
    addTearDown(source.close);
    addTearDown(target.close);
    var session = await source.startKitchenManager(
      seed: 61,
      tier: KitchenManagerTier.standard,
    );
    var elapsed = 0;
    Future<void> send(MemorySqlStore store, String action) async {
      elapsed += 40;
      session = await store.saveKitchenManager(
        session,
        action,
        activeMs: elapsed,
      );
    }

    await send(source, KitchenManagerRun.orderAction(0));
    await send(source, KitchenManagerRun.orderAction(1));
    final archive = ProgressBackup.decode(
      (await source.exportProgress()).encode(),
    );
    await target.restoreProgress(archive, RestoreMode.merge);
    session = (await target.activeKitchenManager())!;
    expect(archive.version, 18);
    expect(archive.kitchenManagerSessions!.single.toRow(), session.toRow());
    expect(session.replay().plan.take(2), [1, 1]);
    for (var round = 0; round < KitchenManagerTier.standard.rounds; round++) {
      if (round > 0) await send(target, KitchenManagerRun.advanceAction);
      final kitchen = session.replay().kitchen;
      final plan = kitchen.plans.firstWhere(kitchen.onTime);
      for (final (i, h) in plan.indexed) {
        while (session.replay().plan[i] != h) {
          await send(target, KitchenManagerRun.orderAction(i));
        }
      }
      await send(target, KitchenManagerRun.checkAction);
      expect(session.replay().correct, isTrue);
    }
    expect(session.replay().complete, isTrue);
    final history = (await target.completedHistory(
      game: GameDefinition.kitchenManager,
    )).entries.single;
    expect(history.score, 100);
  });
}
