import 'package:cognivia/core/storage/game_history.dart';
import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/core/storage/progress_backup.dart';
import 'package:cognivia/games/framework/game_definition.dart';
import 'package:cognivia/games/multitasking/memory_reaction_rules.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('v18 restores answered items and records self-paced history', () async {
    final source = MemorySqlStore(NativeDatabase.memory());
    final target = MemorySqlStore(NativeDatabase.memory());
    addTearDown(source.close);
    addTearDown(target.close);
    var session = await source.startMemoryReaction(
      seed: 61,
      tier: MemoryReactionTier.advanced,
      mode: TimedChoiceMode.untimed,
    );
    var clock = 0;
    Future<void> send(MemorySqlStore store, String action, int gap) async {
      clock += gap;
      session = await store.saveMemoryReaction(
        session,
        action,
        activeMs: clock,
      );
    }

    String answer({required bool right}) {
      final item = session.replay().problem;
      return MemoryReactionRun.answerAction(
        right ? item.answerIndex : (item.answerIndex + 1) % item.optionCount,
      );
    }

    await send(source, MemoryReactionRun.showAction, 30);
    for (var i = 0; i < 6; i++) {
      await send(source, answer(right: i != 2), 800);
    }
    final archive = ProgressBackup.decode(
      (await source.exportProgress()).encode(),
    );
    await target.restoreProgress(archive, RestoreMode.merge);
    session = (await target.activeMemoryReaction())!;
    expect(archive.version, 18);
    expect(archive.memoryReactionSessions!.single.toRow(), session.toRow());
    expect(session.replay().index, 6);
    expect(session.replay().wrong, 1);
    while (!session.replay().complete) {
      final run = session.replay();
      if (run.reviewing) {
        await send(target, MemoryReactionRun.advanceAction, 20);
      } else if (!run.showing) {
        await send(target, MemoryReactionRun.showAction, 20);
      } else {
        await send(target, answer(right: true), 700);
      }
    }
    final run = session.replay();
    expect(run.correctCount, run.questionCount - 1);
    final history = (await target.completedHistory(
      game: GameDefinition.memoryReaction,
    )).entries.single;
    expect(history.score, run.points);
    expect(history.timing, HistoryTiming.selfPaced);
  });
}
