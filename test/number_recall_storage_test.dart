import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/core/storage/progress_backup.dart';
import 'package:cognivia/games/framework/game_definition.dart';
import 'package:cognivia/games/memory/number_recall_rules.dart';
import 'package:cognivia/games/memory/number_recall_session.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'checkpoint and v18 files preserve leading zero, graded cue and later history',
    () async {
      final source = MemorySqlStore(NativeDatabase.memory());
      final target = MemorySqlStore(NativeDatabase.memory());
      addTearDown(source.close);
      addTearDown(target.close);
      const tier = NumberRecallTier.starter;
      final firstZeroSeed = Iterable<int>.generate(1000, (index) => index + 1)
          .firstWhere(
            (seed) => NumberRecallDeck(
              seed: seed,
              tier: tier,
            ).strings.first.startsWith('0'),
          );
      var checkpoint = await source.startNumberRecall(
        seed: firstZeroSeed,
        tier: tier,
      );
      checkpoint = await source.saveNumberRecall(
        checkpoint,
        NumberRecallRun.hideAction,
        activeMs: 4600,
      );
      final hidden = checkpoint;
      final digits = hidden.replay().digits;
      checkpoint = await source.saveNumberRecall(
        hidden,
        digits,
        activeMs: 5000,
      );
      expect(
        (await source.saveNumberRecall(hidden, digits, activeMs: 5000)).toRow(),
        checkpoint.toRow(),
      );
      final exported = ProgressBackup.decode(
        (await source.exportProgress()).encode(),
      );
      expect(exported.version, 18);
      await target.restoreProgress(exported, RestoreMode.merge);
      var restored = (await target.activeNumberRecall())!;
      expect(restored.toRow(), checkpoint.toRow());
      expect(restored.replay().answer, digits);
      expect(restored.actions, ['h', digits]);
      expect(
        () => NumberRecallSession.decode({
          ...restored.toRow(),
          'actions': ['h', digits.substring(1)],
        }),
        throwsFormatException,
      );
      while (restored.completedMs == null) {
        final run = restored.replay();
        final action = switch (run.phase) {
          NumberRecallPhase.study => NumberRecallRun.hideAction,
          NumberRecallPhase.entry => run.digits,
          NumberRecallPhase.review => NumberRecallRun.advanceAction,
        };
        restored = await target.saveNumberRecall(
          restored,
          action,
          activeMs: restored.activeMs + 12,
        );
      }
      expect(await target.activeNumberRecall(), isNull);
      expect((await target.latestNumberRecall())!.toRow(), restored.toRow());
      final result = (await target.completedHistory(
        game: GameDefinition.numberRecall,
      )).entries.single;
      expect(result.score, 100);
      expect(result.activeMs, restored.activeMs);
    },
  );
}
