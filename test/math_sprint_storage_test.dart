import 'package:cognivia/core/storage/game_history.dart';
import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/core/storage/progress_backup.dart';
import 'package:cognivia/games/framework/game_definition.dart';
import 'package:cognivia/games/math/math_sprint_rules.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'v18 retains the live numeric draft and exact timeout without losing the next cue',
    () async {
      final source = MemorySqlStore(NativeDatabase.memory());
      final target = MemorySqlStore(NativeDatabase.memory());
      addTearDown(source.close);
      addTearDown(target.close);
      var session = await source.startMathSprint(
        seed: 61,
        tier: MathSprintTier.starter,
        mode: MathSprintMode.timed,
      );
      const expire = MathSprintRun.expireAction;
      const show = MathSprintRun.showAction;
      const submit = MathSprintRun.submitAction;
      const next = MathSprintRun.advanceAction;
      session = await source.saveMathSprint(session, show, activeMs: 350);
      final first = session.replay().problem;
      session = await source.saveMathSprint(session, '9', activeMs: 570);
      session = await source.saveMathSprintTime(session, 1790);
      final archive = ProgressBackup.decode(
        (await source.exportProgress()).encode(),
      );
      await target.restoreProgress(archive, RestoreMode.merge);
      session = (await target.activeMathSprint())!;
      final resumed = session.replay();
      expect(archive.version, 18);
      expect(archive.mathSprintSessions!.single.toRow(), session.toRow());
      expect(
        (
          resumed.problem.left,
          resumed.problem.operation,
          resumed.problem.right,
        ),
        (first.left, first.operation, first.right),
      );
      expect(resumed.draft, '9');
      expect(resumed.remainingMs, 4760);
      session = await target.saveMathSprint(session, submit, activeMs: 6550);
      expect(session.actions.last.input, expire);
      expect(session.replay().index, 1);
      expect(session.replay().review.single.timedOut, isTrue);
      for (final (index, block) in resumed.deck.blocks.indexed) {
        if (index > 0) {
          session = await target.saveMathSprint(
            session,
            next,
            activeMs: session.activeMs,
          );
          session = await target.saveMathSprint(
            session,
            show,
            activeMs: session.activeMs + 200,
          );
        }
        for (final cue in block.skip(index == 0 ? 1 : 0)) {
          for (final action in [...'${cue.answer}'.split(''), submit]) {
            session = await target.saveMathSprint(
              session,
              action,
              activeMs: session.activeMs + 90,
            );
          }
        }
      }
      expect(
        (session.replay().correctCount, session.replay().timeouts),
        (11, 1),
      );
      final entry = (await target.completedHistory(
        game: GameDefinition.mathSprint,
      )).entries.single;
      expect(entry.score, 92);
      expect(entry.timing, HistoryTiming.timed);
      expect(entry.activeMs, session.activeMs);
    },
  );
}
