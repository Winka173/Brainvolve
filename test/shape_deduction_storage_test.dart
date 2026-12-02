import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/core/storage/progress_backup.dart';
import 'package:cognivia/games/framework/game_definition.dart';
import 'package:cognivia/games/logic/shape_deduction_rules.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'v18 restores partially reconstructed designs and partial scoring',
    () async {
      final source = MemorySqlStore(NativeDatabase.memory());
      addTearDown(source.close);
      var active = await source.startShapeDeduction(
        seed: 61,
        tier: ShapeDeductionTier.advanced,
      );
      final firstDesign = active.replay().puzzle.target;
      final wrongShape = (firstDesign.first + 1) % 4;
      active = await source.saveShapeDeduction(
        active,
        ShapeDeductionRun.select(ShapeTrait.shape, wrongShape),
        activeMs: 720,
      );
      final archive = ProgressBackup.decode(
        (await source.exportProgress()).encode(),
      );
      final target = MemorySqlStore(NativeDatabase.memory());
      addTearDown(target.close);
      await target.restoreProgress(archive, RestoreMode.merge);
      var recovered = (await target.activeShapeDeduction())!;
      expect(archive.version, 18);
      expect(archive.shapeDeductionSessions!.single.toRow(), active.toRow());
      expect(recovered.replay().puzzle.target, firstDesign);
      expect(recovered.replay().getChoice(ShapeTrait.shape), wrongShape);
      expect(recovered.replay().getChoice(ShapeTrait.texture), isNull);
      while (recovered.completedMs == null) {
        var run = recovered.replay();
        if (run.reviewing) {
          recovered = await target.saveShapeDeduction(
            recovered,
            ShapeDeductionRun.advanceAction,
            activeMs: recovered.activeMs + 10,
          );
          run = recovered.replay();
        }
        for (final trait in ShapeTrait.values.where(
          (trait) => run.getChoice(trait) == null,
        )) {
          recovered = await target.saveShapeDeduction(
            recovered,
            ShapeDeductionRun.select(trait, run.puzzle.target[trait.index]),
            activeMs: recovered.activeMs + 10,
          );
        }
        recovered = await target.saveShapeDeduction(
          recovered,
          ShapeDeductionRun.gradeAction,
          activeMs: recovered.activeMs + 10,
        );
      }
      final history = (await target.completedHistory(
        game: GameDefinition.shapeDeduction,
      )).entries.single;
      expect(recovered.replay().hits, 27);
      expect(history.score, 96);
      expect(history.activeMs, recovered.activeMs);
    },
  );
}
