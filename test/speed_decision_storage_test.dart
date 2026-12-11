import 'package:cognivia/core/storage/game_history.dart';
import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/core/storage/progress_backup.dart';
import 'package:cognivia/games/framework/game_definition.dart';
import 'package:cognivia/games/speed/speed_decision_rules.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('v18 restores decisions between blocks', () async {
    final source = MemorySqlStore(NativeDatabase.memory());
    final target = MemorySqlStore(NativeDatabase.memory());
    addTearDown(source.close);
    addTearDown(target.close);
    var session = await source.startSpeedDecision(
      seed: 61,
      tier: SpeedDecisionTier.advanced,
      mode: TimedChoiceMode.timed,
    );
    var clock = 0;
    Future<void> send(MemorySqlStore store, String action, int gap) async {
      clock += gap;
      session = await store.saveSpeedDecision(session, action, activeMs: clock);
    }

    String answer({required bool right}) {
      final item = session.replay().problem;
      return SpeedDecisionRun.answerAction(
        right ? item.answerIndex : 1 - item.answerIndex,
      );
    }

    await send(source, SpeedDecisionRun.showAction, 30);
    for (var i = 0; i < SpeedDecisionTier.advanced.items; i++) {
      await send(source, answer(right: i != 4), 700);
    }
    expect(session.replay().reviewing, isTrue);
    final archive = ProgressBackup.decode(
      (await source.exportProgress()).encode(),
    );
    await target.restoreProgress(archive, RestoreMode.merge);
    session = (await target.activeSpeedDecision())!;
    expect(archive.version, 18);
    expect(archive.speedDecisionSessions!.single.toRow(), session.toRow());
    expect(session.replay().reviewing, isTrue);
    expect(session.replay().wrong, 1);
    while (!session.replay().complete) {
      final run = session.replay();
      if (run.reviewing) {
        await send(target, SpeedDecisionRun.advanceAction, 20);
      } else if (!run.showing) {
        await send(target, SpeedDecisionRun.showAction, 20);
      } else {
        await send(target, answer(right: true), 600);
      }
    }
    final run = session.replay();
    expect(run.correctCount, run.questionCount - 1);
    final history = (await target.completedHistory(
      game: GameDefinition.speedDecision,
    )).entries.single;
    expect(history.score, run.points);
    expect(history.timing, HistoryTiming.timed);
  });
}
