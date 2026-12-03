import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/core/storage/progress_backup.dart';
import 'package:cognivia/games/framework/game_definition.dart';
import 'package:cognivia/games/math/fraction_match_rules.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'v18 retains the exact displayed fractions, selection and score history',
    () async {
      final source = MemorySqlStore(NativeDatabase.memory());
      final target = MemorySqlStore(NativeDatabase.memory());
      addTearDown(source.close);
      addTearDown(target.close);
      var session = await source.startFractionMatch(
        seed: 61,
        tier: FractionMatchTier.advanced,
      );
      final before = session.replay().panel;
      final incorrect = before.cards.indexWhere(
        (card) => card.value != before.target.value,
      );
      session = await source.saveFractionMatch(
        session,
        '$incorrect',
        activeMs: 130,
      );
      final backup = ProgressBackup.decode(
        (await source.exportProgress()).encode(),
      );
      await target.restoreProgress(backup, RestoreMode.merge);
      session = (await target.activeFractionMatch())!;
      expect(backup.version, 18);
      expect(backup.fractionMatchSessions!.single.toRow(), session.toRow());
      expect(
        session.replay().panel.cards.map((card) => card.label()),
        before.cards.map((card) => card.label()),
      );
      expect(session.replay().marked, {incorrect});
      for (final (index, panel) in session.replay().deck.panels.indexed) {
        for (final action in [
          if (index > 0) FractionMatchRun.advanceAction,
          ...panel.answers.map((position) => '$position'),
          FractionMatchRun.checkAction,
        ]) {
          session = await target.saveFractionMatch(
            session,
            action,
            activeMs: session.activeMs + 70,
          );
        }
      }
      final run = session.replay();
      expect((run.hits, run.matches, run.extras, run.misses), (7, 24, 1, 0));
      final history = (await target.completedHistory(
        game: GameDefinition.fractionMatch,
      )).entries.single;
      expect(history.score, 88);
      expect(history.activeMs, session.activeMs);
    },
  );
}
