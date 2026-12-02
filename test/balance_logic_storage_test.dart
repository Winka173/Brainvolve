import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/core/storage/progress_backup.dart';
import 'package:cognivia/games/framework/game_definition.dart';
import 'package:cognivia/games/logic/balance_logic_rules.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('v18 preserves the shown scales and graded weight', () async {
    final source = MemorySqlStore(NativeDatabase.memory());
    addTearDown(source.close);
    var active = await source.startBalanceLogic(
      seed: 61,
      tier: BalanceLogicTier.advanced,
    );
    final puzzle = active.replay().puzzle;
    active = await source.saveBalanceLogic(
      active,
      puzzle.answerIndex.toString(),
      activeMs: 700,
    );
    final archive = ProgressBackup.decode(
      (await source.exportProgress()).encode(),
    );
    final target = MemorySqlStore(NativeDatabase.memory());
    addTearDown(target.close);
    await target.restoreProgress(archive, RestoreMode.merge);
    var recovered = (await target.activeBalanceLogic())!;
    expect(archive.version, 18);
    expect(archive.balanceLogicSessions!.single.toRow(), active.toRow());
    expect(recovered.replay().selected, puzzle.answerIndex);
    expect(
      recovered.replay().puzzle.equations.map(
        (row) => [...row.coefficients, row.units],
      ),
      puzzle.equations.map((row) => [...row.coefficients, row.units]),
    );
    while (recovered.completedMs == null) {
      final run = recovered.replay();
      final next = run.reviewing
          ? BalanceLogicRun.advanceAction
          : run.puzzle.answerIndex.toString();
      recovered = await target.saveBalanceLogic(
        recovered,
        next,
        activeMs: recovered.activeMs + 10,
      );
    }
    final history = (await target.completedHistory(
      game: GameDefinition.balanceLogic,
    )).entries.single;
    expect(history.score, 100);
    expect(history.activeMs, recovered.activeMs);
  });
}
