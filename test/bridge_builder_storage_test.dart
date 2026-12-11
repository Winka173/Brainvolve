import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/core/storage/progress_backup.dart';
import 'package:cognivia/games/framework/game_definition.dart';
import 'package:cognivia/games/problem_solving/bridge_builder_rules.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('v18 restores built bridges mid-map', () async {
    final source = MemorySqlStore(NativeDatabase.memory());
    final target = MemorySqlStore(NativeDatabase.memory());
    addTearDown(source.close);
    addTearDown(target.close);
    var session = await source.startBridgeBuilder(
      seed: 61,
      tier: BridgeBuilderTier.standard,
    );
    var elapsed = 0;
    Future<void> send(MemorySqlStore store, String action) async {
      elapsed += 40;
      session = await store.saveBridgeBuilder(
        session,
        action,
        activeMs: elapsed,
      );
    }

    await send(source, BridgeBuilderRun.linkAction(0));
    await send(source, BridgeBuilderRun.linkAction(0));
    final archive = ProgressBackup.decode(
      (await source.exportProgress()).encode(),
    );
    await target.restoreProgress(archive, RestoreMode.merge);
    session = (await target.activeBridgeBuilder())!;
    expect(archive.version, 18);
    expect(archive.bridgeBuilderSessions!.single.toRow(), session.toRow());
    expect(session.replay().counts.first, 2);
    await send(target, BridgeBuilderRun.clearAction);
    expect(session.replay().counts.every((n) => n == 0), isTrue);
    for (var round = 0; round < BridgeBuilderTier.standard.rounds; round++) {
      if (round > 0) await send(target, BridgeBuilderRun.advanceAction);
      await send(target, BridgeBuilderRun.linkAction(0));
      await send(target, BridgeBuilderRun.checkAction);
    }
    expect(session.replay().complete, isTrue);
    final history = (await target.completedHistory(
      game: GameDefinition.bridgeBuilder,
    )).entries.single;
    expect(history.score, session.replay().points);
  });
}
