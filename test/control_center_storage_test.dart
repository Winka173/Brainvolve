import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/core/storage/progress_backup.dart';
import 'package:cognivia/games/framework/game_definition.dart';
import 'package:cognivia/games/multitasking/control_center_rules.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('v18 restores serviced ticks and undo', () async {
    final source = MemorySqlStore(NativeDatabase.memory());
    final target = MemorySqlStore(NativeDatabase.memory());
    addTearDown(source.close);
    addTearDown(target.close);
    var session = await source.startControlCenter(
      seed: 61,
      tier: ControlCenterTier.standard,
    );
    var elapsed = 0;
    Future<void> send(MemorySqlStore store, String action) async {
      elapsed += 40;
      session = await store.saveControlCenter(
        session,
        action,
        activeMs: elapsed,
      );
    }

    final first = session.replay().room.plan()!;
    await send(source, ControlCenterRun.serviceAction(first[0]));
    await send(source, ControlCenterRun.serviceAction(first[1]));
    final archive = ProgressBackup.decode(
      (await source.exportProgress()).encode(),
    );
    await target.restoreProgress(archive, RestoreMode.merge);
    session = (await target.activeControlCenter())!;
    expect(archive.version, 18);
    expect(archive.controlCenterSessions!.single.toRow(), session.toRow());
    expect(session.replay().picks, first.take(2).toList());
    await send(target, ControlCenterRun.undoAction);
    expect(session.replay().tick, 1);
    await send(target, ControlCenterRun.restartAction);
    expect(session.replay().tick, 0);
    for (var round = 0; round < ControlCenterTier.standard.rounds; round++) {
      if (round > 0) await send(target, ControlCenterRun.advanceAction);
      for (final pick in session.replay().room.plan()!) {
        await send(target, ControlCenterRun.serviceAction(pick));
      }
    }
    expect(session.replay().complete, isTrue);
    final history = (await target.completedHistory(
      game: GameDefinition.controlCenter,
    )).entries.single;
    expect(history.score, session.replay().points);
  });
}
