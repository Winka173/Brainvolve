import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/core/storage/progress_backup.dart';
import 'package:cognivia/games/framework/game_definition.dart';
import 'package:cognivia/games/multitasking/task_switching_rules.dart';
import 'package:cognivia/games/multitasking/task_switching_session.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'portable checkpoints retain the rule, response and separate counts',
    () async {
      final source = MemorySqlStore(NativeDatabase.memory());
      final target = MemorySqlStore(NativeDatabase.memory());
      addTearDown(source.close);
      addTearDown(target.close);

      final initial = await source.startTaskSwitching(
        seed: 71,
        tier: SwitchingTier.standard,
      );
      final question = initial.replay().puzzle;
      final answer = question.answerIndex.toString();
      final first = await source.saveTaskSwitching(
        initial,
        answer,
        activeMs: 75,
      );
      expect(
        (await source.saveTaskSwitching(initial, answer, activeMs: 75)).toRow(),
        first.toRow(),
      );
      await expectLater(
        source.saveTaskSwitching(initial, answer, activeMs: 77),
        throwsA(isA<TaskSwitchingConflict>()),
      );
      final paused = await source.saveTaskSwitchingTime(first, 128);
      final archive = ProgressBackup.decode(
        (await source.exportProgress()).encode(),
      );
      expect(archive.version, 18);
      expect(archive.coversAllGames, isTrue);
      await target.restoreProgress(archive, RestoreMode.merge);
      await target.restoreProgress(
        ProgressBackup(const [], shapeSequenceSessions: const []),
        RestoreMode.replace,
      );
      var session = (await target.activeTaskSwitching())!;
      expect(session.toRow(), paused.toRow());
      expect(session.replay().puzzle, question);
      expect(session.replay().selected, question.answerIndex);

      while (session.completedMs == null) {
        final run = session.replay();
        final action = run.reviewing
            ? SwitchingRun.advanceAction
            : (run.puzzle.switched
                      ? run.puzzle.answerIndex
                      : 1 - run.puzzle.answerIndex)
                  .toString();
        session = await target.saveTaskSwitching(
          session,
          action,
          activeMs: session.activeMs + 12,
        );
      }
      expect(await target.activeTaskSwitching(), isNull);
      final result = (await target.latestTaskSwitching())!.replay();
      expect(result.switchCorrect, 8);
      expect(result.repeatCorrect, 1);
      final history = (await target.completedHistory(
        game: GameDefinition.taskSwitching,
      )).entries;
      expect(history.single.score, 64);
      expect(history.single.activeMs, session.activeMs);
    },
  );
}
