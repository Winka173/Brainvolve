import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/core/storage/progress_backup.dart';
import 'package:cognivia/games/attention/trail_connect_rules.dart';
import 'package:cognivia/games/attention/trail_connect_session.dart';
import 'package:cognivia/games/framework/game_definition.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'v18 retrieves precise links, rejected nodes and the score across five trails',
    () async {
      final source = MemorySqlStore(NativeDatabase.memory());
      final target = MemorySqlStore(NativeDatabase.memory());
      addTearDown(source.close);
      addTearDown(target.close);
      var current = await source.startTrailConnect(
        seed: 61,
        tier: TrailConnectTier.advanced,
      );
      final board = current.replay().board;
      final decoy = board.nodes.keys.firstWhere(
        (cell) => !board.path.contains(cell),
      );
      current = await source.saveTrailConnect(
        current,
        TrailConnectRun.select(board.path.first),
        activeMs: 200,
      );
      current = await source.saveTrailConnect(
        current,
        TrailConnectRun.select(decoy),
        activeMs: 400,
      );
      expect(
        () => source.saveTrailConnect(
          current,
          TrailConnectRun.select(decoy),
          activeMs: 500,
        ),
        throwsA(isA<TrailConnectConflict>()),
      );
      final backup = ProgressBackup.decode(
        (await source.exportProgress()).encode(),
      );
      await target.restoreProgress(backup, RestoreMode.merge);
      current = (await target.activeTrailConnect())!;
      expect(backup.version, 18);
      expect(backup.trailConnectSessions!.single.toRow(), current.toRow());
      expect(current.replay().path, [board.path.first]);
      expect(current.replay().wrong, decoy);
      expect(current.replay().rejected(decoy), isTrue);
      while (current.completedMs == null) {
        final run = current.replay();
        current = await target.saveTrailConnect(
          current,
          run.reviewing
              ? TrailConnectRun.advanceAction
              : TrailConnectRun.select(run.board.path[run.position]),
          activeMs: current.activeMs + 80,
        );
      }
      expect((current.replay().moves, current.replay().mistakes), (50, 1));
      final entry = (await target.completedHistory(
        game: GameDefinition.trailConnect,
      )).entries.single;
      expect(entry.score, 98);
      expect(entry.activeMs, current.activeMs);
    },
  );
}
