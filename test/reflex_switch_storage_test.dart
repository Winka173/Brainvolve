import 'package:cognivia/core/storage/game_history.dart';
import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/core/storage/progress_backup.dart';
import 'package:cognivia/games/framework/game_definition.dart';
import 'package:cognivia/games/speed/reflex_switch_rules.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('v18 restores switched cues and records self-paced history', () async {
    final source = MemorySqlStore(NativeDatabase.memory());
    final target = MemorySqlStore(NativeDatabase.memory());
    addTearDown(source.close);
    addTearDown(target.close);
    var session = await source.startReflexSwitch(
      seed: 61,
      tier: ReflexSwitchTier.advanced,
      mode: TimedChoiceMode.untimed,
    );
    var clock = 0;
    Future<void> send(MemorySqlStore store, String action, int gap) async {
      clock += gap;
      session = await store.saveReflexSwitch(session, action, activeMs: clock);
    }

    String answer({required bool right}) {
      final item = session.replay().problem;
      return ReflexSwitchRun.answerAction(
        right ? item.answerIndex : 1 - item.answerIndex,
      );
    }

    await send(source, ReflexSwitchRun.showAction, 30);
    for (var i = 0; i < 6; i++) {
      await send(source, answer(right: i != 2), 800);
    }
    final archive = ProgressBackup.decode(
      (await source.exportProgress()).encode(),
    );
    await target.restoreProgress(archive, RestoreMode.merge);
    session = (await target.activeReflexSwitch())!;
    expect(archive.version, 18);
    expect(archive.reflexSwitchSessions!.single.toRow(), session.toRow());
    expect(session.replay().index, 6);
    expect(session.replay().wrong, 1);
    while (!session.replay().complete) {
      final run = session.replay();
      if (run.reviewing) {
        await send(target, ReflexSwitchRun.advanceAction, 20);
      } else if (!run.showing) {
        await send(target, ReflexSwitchRun.showAction, 20);
      } else {
        await send(target, answer(right: true), 700);
      }
    }
    final run = session.replay();
    expect(run.correctCount, run.questionCount - 1);
    final history = (await target.completedHistory(
      game: GameDefinition.reflexSwitch,
    )).entries.single;
    expect(history.score, run.points);
    expect(history.timing, HistoryTiming.selfPaced);
  });
}
