import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/core/storage/progress_backup.dart';
import 'package:cognivia/games/framework/game_definition.dart';
import 'package:cognivia/games/logic/boolean_challenge_rules.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('v18 preserves the expression, assignment and graded answer', () async {
    final source = MemorySqlStore(NativeDatabase.memory());
    addTearDown(source.close);
    var active = await source.startBooleanChallenge(
      seed: 61,
      tier: BooleanChallengeTier.advanced,
    );
    final puzzle = active.replay().puzzle;
    active = await source.saveBooleanChallenge(
      active,
      (1 - puzzle.answerIndex).toString(),
      activeMs: 700,
    );
    final archive = ProgressBackup.decode(
      (await source.exportProgress()).encode(),
    );
    final target = MemorySqlStore(NativeDatabase.memory());
    addTearDown(target.close);
    await target.restoreProgress(archive, RestoreMode.merge);
    var recovered = (await target.activeBooleanChallenge())!;
    expect(archive.version, 18);
    expect(archive.booleanChallengeSessions!.single.toRow(), active.toRow());
    final run = recovered.replay();
    expect(run.selected, 1 - puzzle.answerIndex);
    expect(run.correct, isFalse);
    expect(run.puzzle.assignment, puzzle.assignment);
    expect(
      List.generate(32, (mask) => run.puzzle.expression.evaluate(mask)),
      List.generate(32, (mask) => puzzle.expression.evaluate(mask)),
    );
    while (recovered.completedMs == null) {
      final run = recovered.replay();
      final next = run.reviewing
          ? BooleanChallengeRun.advanceAction
          : run.puzzle.answerIndex.toString();
      recovered = await target.saveBooleanChallenge(
        recovered,
        next,
        activeMs: recovered.activeMs + 10,
      );
    }
    final history = (await target.completedHistory(
      game: GameDefinition.booleanChallenge,
    )).entries.single;
    expect(history.score, 90);
    expect(history.activeMs, recovered.activeMs);
  });
}
