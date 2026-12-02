import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/core/storage/progress_backup.dart';
import 'package:cognivia/games/framework/game_definition.dart';
import 'package:cognivia/games/memory/visual_snapshot_rules.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'v18 retains editable placement and rotation, then the final exact grade',
    () async {
      final source = MemorySqlStore(NativeDatabase.memory());
      addTearDown(source.close);
      var active = await source.startVisualSnapshot(
        seed: 61,
        tier: VisualSnapshotTier.standard,
      );
      final object = active.replay().tray.last;
      final targetPlacement = active.replay().scene.targets[object]!;
      for (final action in [
        VisualSnapshotRun.hideAction,
        VisualSnapshotRun.beginAction,
        VisualSnapshotRun.place(object, targetPlacement.cell, 0),
        VisualSnapshotRun.place(object, targetPlacement.cell, 1),
      ]) {
        active = await source.saveVisualSnapshot(
          active,
          action,
          activeMs: active.activeMs + 10,
        );
      }
      final archive = ProgressBackup.decode(
        (await source.exportProgress()).encode(),
      );
      expect(archive.version, 18);
      expect(archive.visualSnapshotSessions!.single.toRow(), active.toRow());
      final target = MemorySqlStore(NativeDatabase.memory());
      addTearDown(target.close);
      await target.restoreProgress(archive, RestoreMode.merge);
      var recovered = (await target.activeVisualSnapshot())!;
      expect(recovered.toRow(), active.toRow());
      expect(recovered.replay().placed, {
        object: (cell: targetPlacement.cell, turns: 1),
      });
      while (recovered.completedMs == null) {
        final run = recovered.replay();
        final next = switch (run.phase) {
          VisualSnapshotPhase.study => VisualSnapshotRun.hideAction,
          VisualSnapshotPhase.delay => VisualSnapshotRun.beginAction,
          VisualSnapshotPhase.review => VisualSnapshotRun.advanceAction,
          VisualSnapshotPhase.build => _nextPlacement(run),
        };
        recovered = await target.saveVisualSnapshot(
          recovered,
          next,
          activeMs: recovered.activeMs + 13,
        );
      }
      final history = (await target.completedHistory(
        game: GameDefinition.visualSnapshot,
      )).entries.single;
      expect(history.score, 100);
      expect(history.activeMs, recovered.activeMs);
    },
  );
}

String _nextPlacement(VisualSnapshotRun run) {
  final missing = run.scene.targets.entries
      .where((item) => run.placed[item.key] != item.value)
      .firstOrNull;
  if (missing == null) return VisualSnapshotRun.gradeAction;
  return VisualSnapshotRun.place(
    missing.key,
    missing.value.cell,
    missing.value.turns,
  );
}
