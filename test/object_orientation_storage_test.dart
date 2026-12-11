import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/core/storage/progress_backup.dart';
import 'package:cognivia/games/framework/game_definition.dart';
import 'package:cognivia/games/spatial/object_orientation_rules.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('v18 restores answered maps and the open question', () async {
    final source = MemorySqlStore(NativeDatabase.memory());
    final target = MemorySqlStore(NativeDatabase.memory());
    addTearDown(source.close);
    addTearDown(target.close);
    var session = await source.startObjectOrientation(
      seed: 61,
      tier: ObjectOrientationTier.advanced,
    );
    var elapsed = 0;
    Future<void> answer(MemorySqlStore store, {required bool right}) async {
      Future<void> send(String action) async {
        elapsed += 90;
        session = await store.saveObjectOrientation(
          session,
          action,
          activeMs: elapsed,
        );
      }

      if (session.replay().reviewing) {
        await send(ObjectOrientationRun.advanceAction);
      }
      final puzzle = session.replay().puzzle;
      await send(
        ObjectOrientationRun.answerAction(
          right
              ? puzzle.answerIndex
              : (puzzle.answerIndex + 1) % puzzle.optionCount,
        ),
      );
    }

    await answer(source, right: true);
    await answer(source, right: false);
    final archive = ProgressBackup.decode(
      (await source.exportProgress()).encode(),
    );
    await target.restoreProgress(archive, RestoreMode.merge);
    session = (await target.activeObjectOrientation())!;
    expect(archive.version, 18);
    expect(archive.objectOrientationSessions!.single.toRow(), session.toRow());
    expect(session.replay().round, 1);
    expect(session.replay().totalCorrect, 1);
    for (
      var round = 2;
      round < ObjectOrientationTier.advanced.rounds;
      round++
    ) {
      await answer(target, right: round.isEven);
    }
    expect(session.replay().complete, isTrue);
    final history = (await target.completedHistory(
      game: GameDefinition.objectOrientation,
    )).entries.single;
    expect(history.score, 50);
    expect(history.activeMs, session.activeMs);
  });
}
