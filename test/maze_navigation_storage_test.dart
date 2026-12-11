import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/core/storage/progress_backup.dart';
import 'package:cognivia/games/framework/game_definition.dart';
import 'package:cognivia/games/spatial/maze_navigation_rules.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('v18 restores the position and trail partway along a route', () async {
    final source = MemorySqlStore(NativeDatabase.memory());
    final target = MemorySqlStore(NativeDatabase.memory());
    addTearDown(source.close);
    addTearDown(target.close);
    var session = await source.startMazeNavigation(
      seed: 61,
      tier: MazeNavigationTier.advanced,
    );
    final maze = session.replay().maze;
    final route = maze.route;
    String toward(int from, int to) =>
        MazeDirection.values.firstWhere((d) => maze.step(from, d) == to).action;
    for (var i = 0; i < 5; i++) {
      session = await source.saveMazeNavigation(
        session,
        toward(route[i], route[i + 1]),
        activeMs: 100 * (i + 1),
      );
    }
    final archive = ProgressBackup.decode(
      (await source.exportProgress()).encode(),
    );
    await target.restoreProgress(archive, RestoreMode.merge);
    session = (await target.activeMazeNavigation())!;
    expect(archive.version, 18);
    expect(archive.mazeNavigationSessions!.single.toRow(), session.toRow());
    expect(session.replay().position, route[5]);
    expect(session.replay().trail, route.take(5).toList());

    Future<void> send(String action) async {
      session = await target.saveMazeNavigation(
        session,
        action,
        activeMs: session.activeMs + 120,
      );
    }

    for (var i = 5; i + 1 < route.length; i++) {
      await send(toward(route[i], route[i + 1]));
    }
    expect(session.replay().correct, isTrue);
    for (var round = 1; round < MazeNavigationTier.advanced.rounds; round++) {
      await send(MazeNavigationRun.advanceAction);
      await send(MazeNavigationRun.forfeitAction);
    }
    expect(session.replay().complete, isTrue);
    final history = (await target.completedHistory(
      game: GameDefinition.mazeNavigation,
    )).entries.single;
    expect(history.score, 17);
    expect(history.activeMs, session.activeMs);
  });
}
