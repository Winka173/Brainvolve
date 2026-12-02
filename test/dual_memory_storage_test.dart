import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/core/storage/progress_backup.dart';
import 'package:cognivia/games/framework/game_definition.dart';
import 'package:cognivia/games/memory/dual_memory_rules.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'v18 transfers exact tag order and exact bindings into completed history',
    () async {
      final source = MemorySqlStore(NativeDatabase.memory());
      addTearDown(source.close);
      var active = await source.startDualMemory(
        seed: 61,
        tier: DualMemoryTier.standard,
      );
      for (final action in [
        DualMemoryRun.hideAction,
        DualMemoryRun.beginAction,
      ]) {
        active = await source.saveDualMemory(
          active,
          action,
          activeMs: active.activeMs + 10,
        );
      }
      final first = active.replay().current;
      final binding = active.replay().board.bindings[first.tag];
      active = await source.saveDualMemory(
        active,
        first.options.indexOf(binding).toString(),
        activeMs: 135,
      );
      final archive = ProgressBackup.decode(
        (await source.exportProgress()).encode(),
      );
      expect(archive.version, 18);
      expect(archive.dualMemorySessions!.single.toRow(), active.toRow());
      final target = MemorySqlStore(NativeDatabase.memory());
      addTearDown(target.close);
      await target.restoreProgress(archive, RestoreMode.merge);
      var recovered = (await target.activeDualMemory())!;
      expect(recovered.toRow(), active.toRow());
      expect(recovered.replay().current.tag, active.replay().current.tag);
      expect(
        recovered.replay().current.options,
        active.replay().current.options,
      );
      while (recovered.completedMs == null) {
        final run = recovered.replay();
        final next = switch (run.phase) {
          DualMemoryPhase.study => DualMemoryRun.hideAction,
          DualMemoryPhase.delay => DualMemoryRun.beginAction,
          DualMemoryPhase.recall =>
            run.current.options
                .indexOf(run.board.bindings[run.current.tag])
                .toString(),
          DualMemoryPhase.review => DualMemoryRun.advanceAction,
        };
        recovered = await target.saveDualMemory(
          recovered,
          next,
          activeMs: recovered.activeMs + 100,
        );
      }
      final history = (await target.completedHistory(
        game: GameDefinition.dualMemory,
      )).entries.single;
      expect(history.score, 100);
      expect(history.activeMs, recovered.activeMs);
    },
  );
}
