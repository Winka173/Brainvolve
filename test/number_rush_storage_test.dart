import 'package:cognivia/core/storage/game_history.dart';
import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/core/storage/progress_backup.dart';
import 'package:cognivia/games/framework/game_definition.dart';
import 'package:cognivia/games/speed/number_rush_rules.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('v18 restores self-paced fields and the chosen numbers', () async {
    final source = MemorySqlStore(NativeDatabase.memory());
    final target = MemorySqlStore(NativeDatabase.memory());
    addTearDown(source.close);
    addTearDown(target.close);
    var session = await source.startNumberRush(
      seed: 61,
      tier: NumberRushTier.advanced,
      mode: TimedChoiceMode.untimed,
    );
    var clock = 0;
    Future<void> send(MemorySqlStore store, String action, int gap) async {
      clock += gap;
      session = await store.saveNumberRush(session, action, activeMs: clock);
    }

    String answer({required bool right}) {
      final field = session.replay().problem;
      return NumberRushRun.answerAction(
        right ? field.answerIndex : (field.answerIndex + 2) % RushField.size,
      );
    }

    await send(source, NumberRushRun.showAction, 30);
    await send(source, answer(right: false), 5000);
    await send(source, answer(right: true), 1200);
    final archive = ProgressBackup.decode(
      (await source.exportProgress()).encode(),
    );
    await target.restoreProgress(archive, RestoreMode.merge);
    session = (await target.activeNumberRush())!;
    expect(archive.version, 18);
    expect(archive.numberRushSessions!.single.toRow(), session.toRow());
    final responses = session.replay().responses;
    expect(responses.map((item) => item.responseMs), [5000, 1200]);
    expect(responses.first.answer, isNot(responses.first.expected));
    while (!session.replay().complete) {
      final run = session.replay();
      if (run.reviewing) {
        await send(target, NumberRushRun.advanceAction, 20);
      } else if (!run.showing) {
        await send(target, NumberRushRun.showAction, 20);
      } else {
        await send(target, answer(right: true), 900);
      }
    }
    final run = session.replay();
    expect(run.wrong, 1);
    final history = (await target.completedHistory(
      game: GameDefinition.numberRush,
    )).entries.single;
    expect(history.score, run.points);
    expect(history.timing, HistoryTiming.selfPaced);
  });
}
