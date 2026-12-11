import 'package:cognivia/core/storage/game_history.dart';
import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/core/storage/progress_backup.dart';
import 'package:cognivia/games/framework/game_definition.dart';
import 'package:cognivia/games/speed/color_rush_rules.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('v18 restores timed responses and records a timed score', () async {
    final source = MemorySqlStore(NativeDatabase.memory());
    final target = MemorySqlStore(NativeDatabase.memory());
    addTearDown(source.close);
    addTearDown(target.close);
    var session = await source.startColorRush(
      seed: 61,
      tier: ColorRushTier.starter,
      mode: TimedChoiceMode.timed,
    );
    var clock = 0;
    Future<void> send(MemorySqlStore store, String action, int gap) async {
      clock += gap;
      session = await store.saveColorRush(session, action, activeMs: clock);
    }

    String right() =>
        ColorRushRun.answerAction(session.replay().problem.answerIndex);

    await send(source, ColorRushRun.showAction, 50);
    await send(source, right(), 700);
    await send(source, right(), 650);
    final archive = ProgressBackup.decode(
      (await source.exportProgress()).encode(),
    );
    await target.restoreProgress(archive, RestoreMode.merge);
    session = (await target.activeColorRush())!;
    expect(archive.version, 18);
    expect(archive.colorRushSessions!.single.toRow(), session.toRow());
    expect(session.mode, TimedChoiceMode.timed);
    expect(session.replay().responses.map((item) => item.responseMs), [
      700,
      650,
    ]);

    await send(target, right(), ColorRushTier.starter.windowMs + 10);
    expect(session.replay().timeouts, 1);
    while (!session.replay().complete) {
      final run = session.replay();
      if (run.reviewing) {
        await send(target, ColorRushRun.advanceAction, 20);
      } else if (!run.showing) {
        await send(target, ColorRushRun.showAction, 20);
      } else {
        await send(target, right(), 500);
      }
    }
    final run = session.replay();
    expect(run.correctCount, run.questionCount - 1);
    final history = (await target.completedHistory(
      game: GameDefinition.colorRush,
    )).entries.single;
    expect(history.score, run.points);
    expect(history.timing, HistoryTiming.timed);
    expect(history.activeMs, session.activeMs);
  });
}
