import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/core/storage/progress_backup.dart';
import 'package:cognivia/games/framework/game_definition.dart';
import 'package:cognivia/games/logic/symbol_sequence_rules.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'v18 restores a graded symbol, examples and the correct history value',
    () async {
      final source = MemorySqlStore(NativeDatabase.memory());
      addTearDown(source.close);
      var active = await source.startSymbolSequence(
        seed: 61,
        tier: SymbolSequenceTier.advanced,
      );
      final puzzle = active.replay().puzzle;
      active = await source.saveSymbolSequence(
        active,
        puzzle.answerIndex.toString(),
        activeMs: 1000,
      );
      final archive = ProgressBackup.decode(
        (await source.exportProgress()).encode(),
      );
      final target = MemorySqlStore(NativeDatabase.memory());
      addTearDown(target.close);
      await target.restoreProgress(archive, RestoreMode.merge);
      var recovered = (await target.activeSymbolSequence())!;
      expect(archive.version, 18);
      expect(archive.symbolSequenceSessions!.single.toRow(), active.toRow());
      expect(recovered.replay().puzzle.shown, puzzle.shown);
      expect(recovered.replay().puzzle.pattern, puzzle.pattern);
      expect(recovered.replay().selected, puzzle.answerIndex);
      while (recovered.completedMs == null) {
        final run = recovered.replay();
        final action = run.reviewing
            ? SymbolSequenceRun.advanceAction
            : run.puzzle.answerIndex.toString();
        recovered = await target.saveSymbolSequence(
          recovered,
          action,
          activeMs: recovered.activeMs + 13,
        );
      }
      final history = (await target.completedHistory(
        game: GameDefinition.symbolSequence,
      )).entries.single;
      expect(history.score, 100);
      expect(history.activeMs, recovered.activeMs);
    },
  );
}
