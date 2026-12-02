import 'package:cognivia/core/storage/game_history.dart';
import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/core/storage/progress_backup.dart';
import 'package:cognivia/games/attention/moving_target_rules.dart';
import 'package:cognivia/games/attention/moving_target_session.dart';
import 'package:cognivia/games/framework/game_definition.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'v18 preserves a stepped trajectory and history separates presentations',
    () async {
      final source = MemorySqlStore(NativeDatabase.memory());
      addTearDown(source.close);
      var active = await source.startMovingTarget(
        seed: 61,
        tier: MovingTargetTier.starter,
        mode: MovingTargetMode.stepByStep,
      );
      for (final action in '!??'.split('')) {
        active = await source.saveMovingTarget(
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
      final recovered = (await target.activeMovingTarget())!;
      expect(archive.version, 18);
      expect(archive.movingTargetSessions!.single.toRow(), active.toRow());
      expect(recovered.replay().phase, MovingTargetPhase.track);
      expect(recovered.replay().segment, 2);
      expect(recovered.mode, MovingTargetMode.stepByStep);
      expect(recovered.replay().puzzle.swaps, active.replay().puzzle.swaps);
      final stepped = await _finish(target, recovered);
      final motion = await _finish(
        target,
        await target.startMovingTarget(
          seed: 61,
          tier: MovingTargetTier.starter,
          mode: MovingTargetMode.motion,
        ),
      );
      final history = (await target.completedHistory(
        game: GameDefinition.movingTarget,
      )).entries;
      final steppedEntry = history.singleWhere((item) => item.id == stepped.id);
      final motionEntry = history.singleWhere((item) => item.id == motion.id);
      expect(steppedEntry.score, 100);
      expect(motionEntry.score, 100);
      expect(steppedEntry.variant, HistoryVariant.stepTracking);
      expect(motionEntry.variant, HistoryVariant.continuousTracking);
    },
  );
}

Future<MovingTargetSession> _finish(
  MemorySqlStore store,
  MovingTargetSession session,
) async {
  while (session.completedMs == null) {
    final run = session.replay();
    final action = switch (run.phase) {
      MovingTargetPhase.mark => MovingTargetRun.startAction,
      MovingTargetPhase.track =>
        run.mode == MovingTargetMode.stepByStep &&
                run.segment < run.puzzle.swaps.length
            ? MovingTargetRun.nextSwapAction
            : MovingTargetRun.selectAction,
      MovingTargetPhase.select =>
        run.picked.isEmpty
            ? MovingTargetRun.pick(run.puzzle.targetSlots.single)
            : MovingTargetRun.gradeAction,
      MovingTargetPhase.review => MovingTargetRun.advanceAction,
    };
    session = await store.saveMovingTarget(
      session,
      action,
      activeMs: session.activeMs + 10,
    );
  }
  return session;
}
