import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/core/storage/progress_backup.dart';
import 'package:cognivia/games/framework/game_definition.dart';
import 'package:cognivia/games/memory/color_recall_rules.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'v18 preserves the automatic playback position, pad order and repeated picks',
    () async {
      final source = MemorySqlStore(NativeDatabase.memory());
      final target = MemorySqlStore(NativeDatabase.memory());
      addTearDown(source.close);
      addTearDown(target.close);
      final initial = await source.startColorRecall(
        seed: 86,
        tier: ColorRecallTier.starter,
      );
      final progressed = await source.saveColorRecall(
        initial,
        ColorRecallRun.nextCue,
        activeMs: 1430,
      );
      final archive = ProgressBackup.decode(
        (await source.exportProgress()).encode(),
      );
      expect(archive.version, 18);
      await target.restoreProgress(archive, RestoreMode.merge);
      var next = (await target.activeColorRecall())!;
      expect(next.toRow(), progressed.toRow());
      expect(next.replay().cueIndex, 1);
      expect(next.replay().currentCue, progressed.replay().currentCue);
      expect(next.replay().puzzle.pad, progressed.replay().puzzle.pad);

      while (next.completedMs == null) {
        final run = next.replay();
        final entered = run.answer.length;
        final action = switch (run.phase) {
          ColorRecallPhase.show => ColorRecallRun.nextCue,
          ColorRecallPhase.review => ColorRecallRun.advanceAction,
          ColorRecallPhase.recall when entered == run.puzzle.cues.length =>
            ColorRecallRun.submitAction,
          ColorRecallPhase.recall =>
            run.puzzle.pad.indexOf(run.puzzle.cues[entered]).toString(),
        };
        next = await target.saveColorRecall(
          next,
          action,
          activeMs: next.activeMs + 10,
        );
      }
      expect(await target.activeColorRecall(), isNull);
      expect((await target.latestColorRecall())!.toRow(), next.toRow());
      final history = (await target.completedHistory(
        game: GameDefinition.colorRecall,
      )).entries.single;
      expect(history.score, 100);
      expect(history.activeMs, next.activeMs);
    },
  );
}
