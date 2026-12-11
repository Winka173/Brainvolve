import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/core/storage/progress_backup.dart';
import 'package:cognivia/games/framework/game_definition.dart';
import 'package:cognivia/games/patterns/fractal_pattern_rules.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('v18 restores answered rows and the open one', () async {
    final source = MemorySqlStore(NativeDatabase.memory());
    final target = MemorySqlStore(NativeDatabase.memory());
    addTearDown(source.close);
    addTearDown(target.close);
    var session = await source.startFractalPattern(
      seed: 61,
      tier: FractalPatternTier.advanced,
    );
    var elapsed = 0;
    Future<void> send(MemorySqlStore store, String action) async {
      elapsed += 80;
      session = await store.saveFractalPattern(
        session,
        action,
        activeMs: elapsed,
      );
    }

    Future<void> answer(MemorySqlStore store, {required bool right}) async {
      if (session.replay().reviewing) {
        await send(store, FractalPatternRun.advanceAction);
      }
      final puzzle = session.replay().puzzle;
      await send(
        store,
        FractalPatternRun.answerAction(
          right
              ? puzzle.answerIndex
              : (puzzle.answerIndex + 1) % puzzle.optionCount,
        ),
      );
    }

    await answer(source, right: true);
    await answer(source, right: false);
    await send(source, FractalPatternRun.advanceAction);
    final archive = ProgressBackup.decode(
      (await source.exportProgress()).encode(),
    );
    await target.restoreProgress(archive, RestoreMode.merge);
    session = (await target.activeFractalPattern())!;
    expect(archive.version, 18);
    expect(archive.fractalPatternSessions!.single.toRow(), session.toRow());
    expect(session.replay().round, 2);
    expect(session.replay().totalCorrect, 1);
    for (var round = 2; round < FractalPatternTier.advanced.rounds; round++) {
      await answer(target, right: true);
    }
    expect(session.replay().complete, isTrue);
    final history = (await target.completedHistory(
      game: GameDefinition.fractalPattern,
    )).entries.single;
    expect(history.score, 92);
    expect(history.activeMs, session.activeMs);
  });
}
