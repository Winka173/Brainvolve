import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/core/storage/progress_backup.dart';
import 'package:cognivia/games/framework/game_definition.dart';
import 'package:cognivia/games/problem_solving/pipe_connect_rules.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('v18 restores turned pipes and records each board', () async {
    final source = MemorySqlStore(NativeDatabase.memory());
    final target = MemorySqlStore(NativeDatabase.memory());
    addTearDown(source.close);
    addTearDown(target.close);
    var session = await source.startPipeConnect(
      seed: 61,
      tier: PipeConnectTier.starter,
    );
    var elapsed = 0;
    Future<void> send(MemorySqlStore store, String action) async {
      elapsed += 40;
      session = await store.savePipeConnect(session, action, activeMs: elapsed);
    }

    final start = session.replay().pipes;
    for (final cell in [0, 0, 3]) {
      await send(source, PipeConnectRun.turnAction(cell));
    }
    final archive = ProgressBackup.decode(
      (await source.exportProgress()).encode(),
    );
    await target.restoreProgress(archive, RestoreMode.merge);
    session = (await target.activePipeConnect())!;
    expect(archive.version, 18);
    expect(archive.pipeConnectSessions!.single.toRow(), session.toRow());
    final restored = session.replay();
    expect(restored.pipes[0], turn(turn(start[0])));
    expect(restored.pipes[3], turn(start[3]));
    expect(restored.edits, 3);
    await send(target, PipeConnectRun.resetAction);
    expect(session.replay().pipes, start);
    for (var round = 0; round < PipeConnectTier.starter.rounds; round++) {
      if (round > 0) await send(target, PipeConnectRun.advanceAction);
      await send(target, PipeConnectRun.checkAction);
    }
    expect(session.replay().complete, isTrue);
    final history = (await target.completedHistory(
      game: GameDefinition.pipeConnect,
    )).entries.single;
    expect(history.score, 0);
    expect(history.activeMs, session.activeMs);
  });
}
