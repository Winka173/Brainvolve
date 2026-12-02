import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/core/storage/progress_backup.dart';
import 'package:cognivia/games/framework/game_definition.dart';
import 'package:cognivia/games/memory/memory_path_rules.dart';
import 'package:cognivia/games/memory/memory_path_session.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'a partial route restores exactly and retains its portable score',
    () async {
      final source = MemorySqlStore(NativeDatabase.memory());
      final target = MemorySqlStore(NativeDatabase.memory());
      addTearDown(source.close);
      addTearDown(target.close);
      final original = await source.startMemoryPath(
        seed: 52,
        tier: MemoryPathTier.advanced,
      );
      final hidden = await source.saveMemoryPath(
        original,
        MemoryPathRun.hideAction,
        activeMs: 3400,
      );
      final route = hidden.replay().puzzle.route;
      final checkpoint = await source.saveMemoryPath(
        hidden,
        route[1].toRadixString(36),
        activeMs: 3430,
      );
      final archive = ProgressBackup.decode(
        (await source.exportProgress()).encode(),
      );
      expect(archive.version, 18);
      await target.restoreProgress(archive, RestoreMode.merge);
      var active = (await target.activeMemoryPath())!;
      expect(active.toRow(), checkpoint.toRow());
      expect(active.replay().route, route.take(2));
      expect(
        () => MemoryPathSession.decode({
          ...active.toRow(),
          'actions': 'H${route.first.toRadixString(36)}',
        }),
        throwsFormatException,
      );

      while (active.completedMs == null) {
        final run = active.replay();
        final action = switch (run.phase) {
          MemoryPathPhase.show => MemoryPathRun.hideAction,
          MemoryPathPhase.review => MemoryPathRun.advanceAction,
          MemoryPathPhase.recall
              when run.route.length == run.puzzle.route.length =>
            MemoryPathRun.gradeAction,
          MemoryPathPhase.recall =>
            run.puzzle.route[run.route.length].toRadixString(36),
        };
        active = await target.saveMemoryPath(
          active,
          action,
          activeMs: active.activeMs + 20,
        );
      }
      expect(await target.activeMemoryPath(), isNull);
      expect((await target.latestMemoryPath())!.toRow(), active.toRow());
      final entry = (await target.completedHistory(
        game: GameDefinition.memoryPath,
      )).entries.single;
      expect(entry.score, 100);
      expect(entry.activeMs, active.activeMs);
    },
  );
}
