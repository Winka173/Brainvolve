import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/core/storage/progress_backup.dart';
import 'package:cognivia/games/framework/game_definition.dart';
import 'package:cognivia/games/math/percentage_challenge_rules.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'v18 preserves a partial decimal and its exact exercise through scoring',
    () async {
      final source = MemorySqlStore(NativeDatabase.memory());
      final target = MemorySqlStore(NativeDatabase.memory());
      addTearDown(source.close);
      addTearDown(target.close);
      var session = await source.startPercentageChallenge(
        seed: 61,
        tier: PercentageChallengeTier.advanced,
      );
      final first = session.replay().question;
      for (final action in ['0', '.', '0', '1']) {
        session = await source.savePercentageChallenge(
          session,
          action,
          activeMs: session.activeMs + 80,
        );
      }
      final backup = ProgressBackup.decode(
        (await source.exportProgress()).encode(),
      );
      await target.restoreProgress(backup, RestoreMode.merge);
      session = (await target.activePercentageChallenge())!;
      expect(backup.version, 18);
      expect(
        backup.percentageChallengeSessions!.single.toRow(),
        session.toRow(),
      );
      expect(session.replay().question.calculation, first.calculation);
      expect(session.replay().draft, '0.01');
      session = await target.savePercentageChallenge(
        session,
        PercentageChallengeRun.checkAction,
        activeMs: session.activeMs + 95,
      );
      expect(session.replay().correct, isFalse);
      for (final question in session.replay().deck.questions.skip(1)) {
        for (final action in [
          PercentageChallengeRun.advanceAction,
          ...PercentageChallengeRun.format(
            question.roundedHundredths,
            '.',
          ).split(''),
          PercentageChallengeRun.checkAction,
        ]) {
          session = await target.savePercentageChallenge(
            session,
            action,
            activeMs: session.activeMs + 95,
          );
        }
      }
      final history = (await target.completedHistory(
        game: GameDefinition.percentageChallenge,
      )).entries.single;
      expect(session.replay().hits, 11);
      expect(history.score, 92);
      expect(history.activeMs, session.activeMs);
    },
  );
}
