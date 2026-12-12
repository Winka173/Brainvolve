import 'package:cognivia/core/storage/game_history.dart';
import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/core/storage/progress_backup.dart';
import 'package:cognivia/games/attention/target_counting_rules.dart';
import 'package:cognivia/games/framework/game_definition.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'v18 and SQL preserve visible time, numeric drafts and timed scoring',
    () async {
      final source = MemorySqlStore(NativeDatabase.memory());
      addTearDown(source.close);
      var active = await source.startTargetCounting(
        seed: 61,
        tier: TargetCountingTier.starter,
        mode: TargetCountingMode.timed,
      );
      active = await source.saveTargetCounting(
        active,
        TargetCountingRun.showAction,
        activeMs: 750,
      );
      active = await source.saveTargetCountingTime(active, 2750);
      final archive = ProgressBackup.decode(
        (await source.exportProgress()).encode(),
      );
      final target = MemorySqlStore(NativeDatabase.memory());
      addTearDown(target.close);
      await target.restoreProgress(archive, RestoreMode.merge);
      var restored = (await target.activeTargetCounting())!;
      expect(archive.version, 18);
      expect(archive.targetCountingSessions!.single.toRow(), active.toRow());
      expect(restored.replay().remainingMs, 3200);
      expect(restored.replay().phase, CountingPhase.shown);
      expect(restored.replay().puzzle.scene, active.replay().puzzle.scene);
      restored = await target.saveTargetCounting(
        restored,
        TargetCountingRun.hideAction,
        activeMs: 5950,
      );
      restored = await target.saveTargetCounting(restored, '9', activeMs: 6120);
      expect((await target.activeTargetCounting())!.replay().typed, '9');
      expect(
        (await target.activeTargetCounting())!.replay().phase,
        CountingPhase.answer,
      );
      restored = await target.saveTargetCounting(
        restored,
        TargetCountingRun.submitAction,
        activeMs: 6220,
      );
      expect(restored.replay().puzzle.count, isNot(9));
      while (restored.completedMs == null) {
        final run = restored.replay();
        final action = switch (run.phase) {
          CountingPhase.ready => TargetCountingRun.showAction,
          CountingPhase.shown => TargetCountingRun.hideAction,
          CountingPhase.answer when run.typed == '${run.puzzle.count}' =>
            TargetCountingRun.submitAction,
          CountingPhase.answer => '${run.puzzle.count}'[run.typed.length],
          CountingPhase.review => TargetCountingRun.advanceAction,
        };
        restored = await target.saveTargetCounting(
          restored,
          action,
          activeMs:
              restored.activeMs +
              (run.phase == CountingPhase.shown ? run.remainingMs : 50),
        );
      }
      expect(restored.replay().hits, 5);
      final history = (await target.completedHistory(
        game: GameDefinition.targetCounting,
      )).entries.single;
      expect(history.score, 83);
      expect(history.timing, HistoryTiming.timed);
      expect(history.activeMs, restored.activeMs);
    },
  );
}
