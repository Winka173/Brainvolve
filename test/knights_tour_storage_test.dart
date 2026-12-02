import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/core/storage/progress_backup.dart';
import 'package:cognivia/games/framework/game_definition.dart';
import 'package:cognivia/games/logic/knights_tour_rules.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('v18 preserves the numbered trail, obstacles and undo effort', () async {
    final source = MemorySqlStore(NativeDatabase.memory());
    addTearDown(source.close);
    var active = await source.startKnightsTour(
      seed: 61,
      tier: KnightsTourTier.starter,
    );
    final first = active.replay().puzzle;
    for (final action in [
      KnightsTourRun.visit(first.witness[1]),
      KnightsTourRun.visit(first.witness[2]),
      KnightsTourRun.undoAction,
    ]) {
      active = await source.saveKnightsTour(
        active,
        action,
        activeMs: active.activeMs + 10,
      );
    }
    final archive = ProgressBackup.decode(
      (await source.exportProgress()).encode(),
    );
    final target = MemorySqlStore(NativeDatabase.memory());
    addTearDown(target.close);
    await target.restoreProgress(archive, RestoreMode.merge);
    var recovered = (await target.activeKnightsTour())!;
    expect(archive.version, 18);
    expect(archive.knightsTourSessions!.single.toRow(), active.toRow());
    expect(recovered.replay().path, first.witness.take(2));
    expect(recovered.replay().puzzle.open, first.open);
    expect(recovered.replay().effort, 2);
    while (recovered.completedMs == null) {
      final run = recovered.replay();
      final action = run.reviewing
          ? KnightsTourRun.advanceAction
          : KnightsTourRun.visit(run.puzzle.witness[run.path.length]);
      recovered = await target.saveKnightsTour(
        recovered,
        action,
        activeMs: recovered.activeMs + 10,
      );
    }
    final history = (await target.completedHistory(
      game: GameDefinition.knightsTour,
    )).entries.single;
    expect(history.score, 98);
    expect(history.activeMs, recovered.activeMs);
  });
}
