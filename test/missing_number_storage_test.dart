import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/core/storage/progress_backup.dart';
import 'package:cognivia/games/framework/game_definition.dart';
import 'package:cognivia/games/math/missing_number_rules.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'v18 retains a signed draft, exact equation and scored history',
    () async {
      final source = MemorySqlStore(NativeDatabase.memory());
      final target = MemorySqlStore(NativeDatabase.memory());
      addTearDown(source.close);
      addTearDown(target.close);
      var session = await source.startMissingNumber(
        seed: 61,
        tier: MissingNumberTier.advanced,
      );
      const check = MissingNumberRun.checkAction;
      const advance = MissingNumberRun.advanceAction;
      const negative = MissingNumberRun.negativeAction;
      final question = session.replay().question;
      session = await source.saveMissingNumber(
        session,
        negative,
        activeMs: 130,
      );
      session = await source.saveMissingNumber(session, '9', activeMs: 260);
      final backup = ProgressBackup.decode(
        (await source.exportProgress()).encode(),
      );
      await target.restoreProgress(backup, RestoreMode.merge);
      session = (await target.activeMissingNumber())!;
      expect(backup.version, 18);
      expect(backup.missingNumberSessions!.single.toRow(), session.toRow());
      expect(
        session.replay().question.expression('?'),
        question.expression('?'),
      );
      expect(session.replay().draft, '−9');
      final incorrect = question.answer == -9 ? negative : '9';
      session = await target.saveMissingNumber(
        session,
        incorrect,
        activeMs: 390,
      );
      session = await target.saveMissingNumber(session, check, activeMs: 500);
      expect(session.replay().correct, isFalse);
      for (final question in session.replay().deck.questions.skip(1)) {
        for (final action in [
          advance,
          if (question.answer < 0) negative,
          ...'${question.answer.abs()}'.split(''),
          check,
        ]) {
          session = await target.saveMissingNumber(
            session,
            action,
            activeMs: session.activeMs + 80,
          );
        }
      }
      expect(session.replay().hits, 11);
      final history = (await target.completedHistory(
        game: GameDefinition.missingNumber,
      )).entries.single;
      expect(history.score, 92);
      expect(history.activeMs, session.activeMs);
    },
  );
}
