import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/core/storage/progress_backup.dart';
import 'package:cognivia/games/framework/game_definition.dart';
import 'package:cognivia/games/logic/truth_lies_rules.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('v18 restores roles, edits and the unique solved assignments', () async {
    final source = MemorySqlStore(NativeDatabase.memory());
    addTearDown(source.close);
    var active = await source.startTruthLies(
      seed: 61,
      tier: TruthLiesTier.advanced,
    );
    final solution = active.replay().puzzle.solution;
    final first = TruthPuzzle.isTruthful(solution, 0);
    for (final picked in [!first, first]) {
      active = await source.saveTruthLies(
        active,
        TruthLiesRun.label(0, picked),
        activeMs: active.activeMs + 10,
      );
    }
    final archive = ProgressBackup.decode(
      (await source.exportProgress()).encode(),
    );
    expect(archive.version, 18);
    expect(archive.truthLiesSessions!.single.toRow(), active.toRow());
    final target = MemorySqlStore(NativeDatabase.memory());
    addTearDown(target.close);
    await target.restoreProgress(archive, RestoreMode.merge);
    var recovered = (await target.activeTruthLies())!;
    expect(recovered.toRow(), active.toRow());
    expect(recovered.replay().answers, {0: first});
    expect(recovered.replay().puzzle.solution, solution);
    while (recovered.completedMs == null) {
      final run = recovered.replay();
      final label = run.reviewing
          ? TruthLiesRun.advanceAction
          : run.answers.length == run.puzzle.speakerCount
          ? TruthLiesRun.gradeAction
          : _nextRole(run);
      recovered = await target.saveTruthLies(
        recovered,
        label,
        activeMs: recovered.activeMs + 100,
      );
    }
    final history = (await target.completedHistory(
      game: GameDefinition.truthLies,
    )).entries.single;
    expect(history.score, 100);
    expect(history.activeMs, recovered.activeMs);
  });
}

String _nextRole(TruthLiesRun run) {
  final index = Iterable<int>.generate(
    run.puzzle.speakerCount,
  ).firstWhere((speaker) => !run.answers.containsKey(speaker));
  return TruthLiesRun.label(
    index,
    TruthPuzzle.isTruthful(run.puzzle.solution, index),
  );
}
