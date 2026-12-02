import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/core/storage/progress_backup.dart';
import 'package:cognivia/games/framework/game_definition.dart';
import 'package:cognivia/games/logic/order_puzzle_rules.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('v18 preserves adjacent moves and all qualified clue scores', () async {
    final source = MemorySqlStore(NativeDatabase.memory());
    addTearDown(source.close);
    var active = await source.startOrderPuzzle(
      seed: 61,
      tier: OrderPuzzleTier.advanced,
    );
    final moved = OrderPuzzleRun.move(0, up: false);
    active = await source.saveOrderPuzzle(active, moved, activeMs: 71);
    final archive = ProgressBackup.decode(
      (await source.exportProgress()).encode(),
    );
    expect(archive.version, 18);
    expect(archive.orderPuzzleSessions!.single.toRow(), active.toRow());
    final target = MemorySqlStore(NativeDatabase.memory());
    addTearDown(target.close);
    await target.restoreProgress(archive, RestoreMode.merge);
    var recovered = (await target.activeOrderPuzzle())!;
    expect(recovered.toRow(), active.toRow());
    expect(recovered.replay().order, active.replay().order);
    while (recovered.completedMs == null) {
      final run = recovered.replay();
      final firstDifferent = run.puzzle.example.indexed
          .where((item) => run.order[item.$1] != item.$2)
          .firstOrNull;
      final action = run.reviewing
          ? OrderPuzzleRun.advanceAction
          : firstDifferent == null
          ? OrderPuzzleRun.gradeAction
          : OrderPuzzleRun.move(run.order.indexOf(firstDifferent.$2), up: true);
      recovered = await target.saveOrderPuzzle(
        recovered,
        action,
        activeMs: recovered.activeMs + 13,
      );
    }
    final history = (await target.completedHistory(
      game: GameDefinition.orderPuzzle,
    )).entries.single;
    expect(history.score, 100);
    expect(history.activeMs, recovered.activeMs);
  });
}
