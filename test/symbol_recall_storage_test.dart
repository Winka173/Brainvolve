import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/core/storage/progress_backup.dart';
import 'package:cognivia/games/framework/game_definition.dart';
import 'package:cognivia/games/memory/symbol_recall_rules.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'v18 transfers the current classification, cue and stored grade',
    () async {
      final source = MemorySqlStore(NativeDatabase.memory());
      final target = MemorySqlStore(NativeDatabase.memory());
      addTearDown(source.close);
      addTearDown(target.close);
      final initial = await source.startSymbolRecall(
        seed: 61,
        tier: SymbolRecallTier.advanced,
      );
      final hidden = await source.saveSymbolRecall(
        initial,
        SymbolRecallRun.hideAction,
        activeMs: 4900,
      );
      final run = hidden.replay();
      final observed = run.puzzle.target.contains(run.current);
      final picked = await source.saveSymbolRecall(
        hidden,
        observed ? 'y' : 'n',
        activeMs: 5000,
      );
      final archive = ProgressBackup.decode(
        (await source.exportProgress()).encode(),
      );
      expect(archive.version, 18);
      await target.restoreProgress(archive, RestoreMode.merge);
      var checkpoint = (await target.activeSymbolRecall())!;
      expect(checkpoint.toRow(), picked.toRow());
      expect(checkpoint.replay().answers, [observed]);
      expect(checkpoint.replay().current, picked.replay().current);
      while (checkpoint.completedMs == null) {
        final run = checkpoint.replay();
        final action = switch (run.phase) {
          SymbolRecallPhase.study => SymbolRecallRun.hideAction,
          SymbolRecallPhase.review => SymbolRecallRun.advanceAction,
          SymbolRecallPhase.recall when run.allAnswered =>
            SymbolRecallRun.gradeAction,
          SymbolRecallPhase.recall =>
            run.puzzle.target.contains(run.current) ? 'y' : 'n',
        };
        checkpoint = await target.saveSymbolRecall(
          checkpoint,
          action,
          activeMs: checkpoint.activeMs + 12,
        );
      }
      expect(await target.activeSymbolRecall(), isNull);
      final score = (await target.completedHistory(
        game: GameDefinition.symbolRecall,
      )).entries.single;
      expect(score.score, 100);
      expect(score.activeMs, checkpoint.activeMs);
    },
  );
}
