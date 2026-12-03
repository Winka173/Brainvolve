import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/core/storage/progress_backup.dart';
import 'package:cognivia/games/framework/game_definition.dart';
import 'package:cognivia/games/math/estimation_rules.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'v18 restores the exact operands and picked estimate before advancing',
    () async {
      final source = MemorySqlStore(NativeDatabase.memory());
      final target = MemorySqlStore(NativeDatabase.memory());
      addTearDown(source.close);
      addTearDown(target.close);
      var session = await source.startEstimation(
        seed: 61,
        tier: EstimationTier.advanced,
      );
      final first = session.replay().question;
      final wrong = (first.answerIndex + 1) % first.options.length;
      session = await source.saveEstimation(session, '$wrong', activeMs: 410);
      final backup = ProgressBackup.decode(
        (await source.exportProgress()).encode(),
      );
      await target.restoreProgress(backup, RestoreMode.merge);
      session = (await target.activeEstimation())!;
      expect(backup.version, 18);
      expect(backup.estimationSessions!.single.toRow(), session.toRow());
      expect(session.replay().selected, wrong);
      expect(session.replay().correct, isFalse);
      expect(session.replay().question.exact, first.exact);
      expect(session.replay().question.options, first.options);
      for (final exercise in session.replay().deck.questions.skip(1)) {
        session = await target.saveEstimation(
          session,
          EstimationRun.advanceAction,
          activeMs: session.activeMs,
        );
        session = await target.saveEstimation(
          session,
          '${exercise.answerIndex}',
          activeMs: session.activeMs + 110,
        );
      }
      final history = (await target.completedHistory(
        game: GameDefinition.estimation,
      )).entries.single;
      expect(session.replay().hits, 9);
      expect(history.score, 90);
      expect(history.activeMs, session.activeMs);
    },
  );
}
