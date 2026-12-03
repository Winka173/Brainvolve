import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/core/storage/progress_backup.dart';
import 'package:cognivia/games/framework/game_definition.dart';
import 'package:cognivia/games/spatial/three_d_rotation_rules.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'v18 retains fractional dragging, move order, undo and final grade',
    () async {
      final source = MemorySqlStore(NativeDatabase.memory());
      final target = MemorySqlStore(NativeDatabase.memory());
      addTearDown(source.close);
      addTearDown(target.close);
      var session = await source.startThreeDRotation(
        seed: 61,
        tier: ThreeDRotationTier.advanced,
      );
      final turn = ThreeDRotationRun.turnAction(RotationAxis.z, positive: true);
      session = await source.saveThreeDRotation(session, turn, activeMs: 170);
      session = await source.saveThreeDRotation(
        session,
        ThreeDRotationRun.dragAction(-7, 14),
        activeMs: 530,
      );
      final saved = session.replay().orientation;
      final archive = ProgressBackup.decode(
        (await source.exportProgress()).encode(),
      );
      await target.restoreProgress(archive, RestoreMode.merge);
      session = (await target.activeThreeDRotation())!;
      expect(archive.version, 18);
      expect(archive.threeDRotationSessions!.single.toRow(), session.toRow());
      expect(session.replay().orientation.distance(saved), closeTo(0, 1e-6));
      expect(session.replay().moveCount, 2);

      Future<void> send(String action) async {
        session = await target.saveThreeDRotation(
          session,
          action,
          activeMs: session.activeMs + 150,
        );
      }

      await send(ThreeDRotationRun.undoAction);
      final quarter = SpatialRotation.around(RotationAxis.z, 90);
      expect(session.replay().orientation.distance(quarter), closeTo(0, 1e-6));
      await send(ThreeDRotationRun.resetAction);
      for (var index = 0; index < ThreeDRotationTier.advanced.rounds; index++) {
        if (index > 0) await send(ThreeDRotationRun.advanceAction);
        await send(ThreeDRotationRun.checkAction);
      }
      expect(session.replay().complete, isTrue);
      final history = (await target.completedHistory(
        game: GameDefinition.threeDRotation,
      )).entries.single;
      expect(history.score, 0);
      expect(history.activeMs, session.activeMs);
    },
  );
}
