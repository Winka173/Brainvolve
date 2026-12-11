import 'package:cognivia/core/storage/game_history.dart';
import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/core/storage/progress_backup.dart';
import 'package:cognivia/games/framework/game_definition.dart';
import 'package:cognivia/games/speed/direction_rush_rules.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('v18 restores timed arrows and their response times', () async {
    final source = MemorySqlStore(NativeDatabase.memory());
    final target = MemorySqlStore(NativeDatabase.memory());
    addTearDown(source.close);
    addTearDown(target.close);
    var session = await source.startDirectionRush(
      seed: 61,
      tier: DirectionRushTier.advanced,
      mode: TimedChoiceMode.timed,
    );
    var clock = 0;
    Future<void> send(MemorySqlStore store, String action, int gap) async {
      clock += gap;
      session = await store.saveDirectionRush(session, action, activeMs: clock);
    }

    String right() =>
        DirectionRushRun.answerAction(session.replay().problem.answerIndex);

    await send(source, DirectionRushRun.showAction, 30);
    for (final gap in [420, 510, 380]) {
      await send(source, right(), gap);
    }
    final archive = ProgressBackup.decode(
      (await source.exportProgress()).encode(),
    );
    await target.restoreProgress(archive, RestoreMode.merge);
    session = (await target.activeDirectionRush())!;
    expect(archive.version, 18);
    expect(archive.directionRushSessions!.single.toRow(), session.toRow());
    expect(session.replay().responses.map((item) => item.responseMs), [
      420,
      510,
      380,
    ]);
    expect(session.replay().medianMs, 420);
    while (!session.replay().complete) {
      final run = session.replay();
      if (run.reviewing) {
        await send(target, DirectionRushRun.advanceAction, 20);
      } else if (!run.showing) {
        await send(target, DirectionRushRun.showAction, 20);
      } else {
        await send(target, right(), 400);
      }
    }
    final history = (await target.completedHistory(
      game: GameDefinition.directionRush,
    )).entries.single;
    expect(history.score, 100);
    expect(history.timing, HistoryTiming.timed);
  });
}
