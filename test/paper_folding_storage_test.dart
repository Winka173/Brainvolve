import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/core/storage/progress_backup.dart';
import 'package:cognivia/games/framework/game_definition.dart';
import 'package:cognivia/games/spatial/paper_folding_rules.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'v18 recovers the fold state and marked cells before computing exact history',
    () async {
      final source = MemorySqlStore(NativeDatabase.memory());
      final target = MemorySqlStore(NativeDatabase.memory());
      addTearDown(source.close);
      addTearDown(target.close);
      var session = await source.startPaperFolding(
        seed: 61,
        tier: PaperFoldingTier.advanced,
      );
      final first = session.replay().puzzle;
      for (final action in [
        for (var step = 0; step <= first.folds.length; step++)
          PaperFoldingRun.foldAction,
        PaperFoldingRun.markAction(first.solution.first, first.size),
        PaperFoldingRun.previousFoldAction,
      ]) {
        session = await source.savePaperFolding(
          session,
          action,
          activeMs: session.activeMs + 117,
        );
      }
      final backup = ProgressBackup.decode(
        (await source.exportProgress()).encode(),
      );
      await target.restoreProgress(backup, RestoreMode.merge);
      session = (await target.activePaperFolding())!;
      expect(backup.version, 18);
      expect(backup.paperFoldingSessions!.single.toRow(), session.toRow());
      expect(session.replay().punching, isTrue);
      expect(session.replay().marked, {first.solution.first});

      Future<void> send(String action) async {
        session = await target.savePaperFolding(
          session,
          action,
          activeMs: session.activeMs + 100,
        );
      }

      for (var round = 0; round < PaperFoldingTier.advanced.rounds; round++) {
        if (round > 0) await send(PaperFoldingRun.advanceAction);
        final run = session.replay();
        for (var step = run.step; step <= run.puzzle.folds.length; step++) {
          await send(PaperFoldingRun.foldAction);
        }
        for (final cell in run.puzzle.solution.difference(run.marked)) {
          await send(PaperFoldingRun.markAction(cell, run.puzzle.size));
        }
        await send(PaperFoldingRun.checkAction);
      }
      expect(session.replay().complete, isTrue);
      final entry = (await target.completedHistory(
        game: GameDefinition.paperFolding,
      )).entries.single;
      expect(entry.score, 100);
      expect(entry.activeMs, session.activeMs);
    },
  );
}
