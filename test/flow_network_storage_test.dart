import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/core/storage/progress_backup.dart';
import 'package:cognivia/games/framework/game_definition.dart';
import 'package:cognivia/games/problem_solving/flow_network_rules.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('v18 restores half-drawn paths and the selected pair', () async {
    final source = MemorySqlStore(NativeDatabase.memory());
    final target = MemorySqlStore(NativeDatabase.memory());
    addTearDown(source.close);
    addTearDown(target.close);
    var session = await source.startFlowNetwork(
      seed: 61,
      tier: FlowNetworkTier.standard,
    );
    var elapsed = 0;
    Future<void> send(MemorySqlStore store, String action) async {
      elapsed += 40;
      session = await store.saveFlowNetwork(session, action, activeMs: elapsed);
    }

    final first = session.replay().puzzle.solution.first;
    for (final cell in first.take(3)) {
      await send(source, FlowNetworkRun.cellAction(cell));
    }
    final archive = ProgressBackup.decode(
      (await source.exportProgress()).encode(),
    );
    await target.restoreProgress(archive, RestoreMode.merge);
    session = (await target.activeFlowNetwork())!;
    expect(archive.version, 18);
    expect(archive.flowNetworkSessions!.single.toRow(), session.toRow());
    expect(session.replay().paths.first, first.take(3).toList());
    expect(session.replay().selected, 0);
    for (var round = 0; round < FlowNetworkTier.standard.rounds; round++) {
      if (round > 0) await send(target, FlowNetworkRun.advanceAction);
      final puzzle = session.replay().puzzle;
      for (final path in puzzle.solution) {
        for (final cell in path) {
          await send(target, FlowNetworkRun.cellAction(cell));
        }
      }
      await send(target, FlowNetworkRun.checkAction);
      expect(session.replay().correct, isTrue);
    }
    expect(session.replay().complete, isTrue);
    final history = (await target.completedHistory(
      game: GameDefinition.flowNetwork,
    )).entries.single;
    expect(history.score, 100);
  });
}
