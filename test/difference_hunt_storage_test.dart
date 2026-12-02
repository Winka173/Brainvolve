import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/core/storage/progress_backup.dart';
import 'package:cognivia/games/attention/difference_hunt_rules.dart';
import 'package:cognivia/games/framework/game_definition.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'v18 restores both scenes, shared selection and partial score',
    () async {
      final source = MemorySqlStore(NativeDatabase.memory());
      addTearDown(source.close);
      var active = await source.startDifferenceHunt(
        seed: 61,
        tier: DifferenceHuntTier.advanced,
      );
      final puzzle = active.replay().puzzle;
      final unchanged = Iterable.generate(
        puzzle.slots,
      ).firstWhere((cell) => !puzzle.changes.containsKey(cell));
      active = await source.saveDifferenceHunt(
        active,
        DifferenceHuntRun.pick(unchanged),
        activeMs: 500,
      );
      final archive = ProgressBackup.decode(
        (await source.exportProgress()).encode(),
      );
      final target = MemorySqlStore(NativeDatabase.memory());
      addTearDown(target.close);
      await target.restoreProgress(archive, RestoreMode.merge);
      var recovered = (await target.activeDifferenceHunt())!;
      expect(archive.version, 18);
      expect(archive.differenceHuntSessions!.single.toRow(), active.toRow());
      expect(recovered.replay().picked, {unchanged});
      expect(recovered.replay().puzzle.before, puzzle.before);
      expect(recovered.replay().puzzle.after, puzzle.after);
      while (recovered.completedMs == null) {
        var run = recovered.replay();
        if (run.reviewing) {
          recovered = await target.saveDifferenceHunt(
            recovered,
            DifferenceHuntRun.advanceAction,
            activeMs: recovered.activeMs + 10,
          );
          run = recovered.replay();
        }
        final actions = [
          for (final cell in run.puzzle.changes.keys.take(
            run.puzzle.changes.length - run.picked.length,
          ))
            DifferenceHuntRun.pick(cell),
          DifferenceHuntRun.gradeAction,
        ];
        for (final action in actions) {
          recovered = await target.saveDifferenceHunt(
            recovered,
            action,
            activeMs: recovered.activeMs + 10,
          );
        }
      }
      final history = (await target.completedHistory(
        game: GameDefinition.differenceHunt,
      )).entries.single;
      expect(recovered.replay().hits, 27);
      expect(history.score, 96);
      expect(history.activeMs, recovered.activeMs);
    },
  );
}
