import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/core/storage/progress_backup.dart';
import 'package:cognivia/games/framework/game_definition.dart';
import 'package:cognivia/games/spatial/shape_transformation_rules.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('v18 restores answered shapes and the open puzzle', () async {
    final source = MemorySqlStore(NativeDatabase.memory());
    final target = MemorySqlStore(NativeDatabase.memory());
    addTearDown(source.close);
    addTearDown(target.close);
    var session = await source.startShapeTransformation(
      seed: 61,
      tier: ShapeTransformationTier.advanced,
    );
    var elapsed = 0;
    Future<void> send(MemorySqlStore store, String action) async {
      elapsed += 75;
      session = await store.saveShapeTransformation(
        session,
        action,
        activeMs: elapsed,
      );
    }

    Future<void> answer(MemorySqlStore store, {required bool right}) async {
      if (session.replay().reviewing) {
        await send(store, ShapeTransformationRun.advanceAction);
      }
      final puzzle = session.replay().puzzle;
      await send(
        store,
        ShapeTransformationRun.answerAction(
          right
              ? puzzle.answerIndex
              : (puzzle.answerIndex + 1) % puzzle.optionCount,
        ),
      );
    }

    await answer(source, right: true);
    await answer(source, right: true);
    await send(source, ShapeTransformationRun.advanceAction);
    final archive = ProgressBackup.decode(
      (await source.exportProgress()).encode(),
    );
    await target.restoreProgress(archive, RestoreMode.merge);
    session = (await target.activeShapeTransformation())!;
    expect(archive.version, 18);
    expect(
      archive.shapeTransformationSessions!.single.toRow(),
      session.toRow(),
    );
    expect(session.replay().round, 2);
    expect(session.replay().reviewing, isFalse);
    expect(session.replay().totalCorrect, 2);
    for (
      var round = 2;
      round < ShapeTransformationTier.advanced.rounds;
      round++
    ) {
      await answer(target, right: round < 7);
    }
    expect(session.replay().complete, isTrue);
    final history = (await target.completedHistory(
      game: GameDefinition.shapeTransformation,
    )).entries.single;
    expect(history.score, 58);
    expect(history.activeMs, session.activeMs);
  });
}
