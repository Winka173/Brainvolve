import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/core/storage/progress_backup.dart';
import 'package:cognivia/games/framework/game_definition.dart';
import 'package:cognivia/games/memory/location_recall_rules.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'v18 restores the exact map orientation, occupied site and next landmark',
    () async {
      final source = MemorySqlStore(NativeDatabase.memory());
      addTearDown(source.close);
      var active = await source.startLocationRecall(
        seed: 61,
        tier: LocationRecallTier.standard,
      );
      final first = active.replay().map.placements.first;
      for (final action in [
        LocationRecallRun.hideAction,
        LocationRecallRun.beginAction,
        LocationRecallRun.choose(first.anchor),
      ]) {
        active = await source.saveLocationRecall(
          active,
          action,
          activeMs: active.activeMs + 10,
        );
      }
      final archive = ProgressBackup.decode(
        (await source.exportProgress()).encode(),
      );
      expect(archive.version, 18);
      expect(archive.locationRecallSessions!.single.toRow(), active.toRow());
      final target = MemorySqlStore(NativeDatabase.memory());
      addTearDown(target.close);
      await target.restoreProgress(archive, RestoreMode.merge);
      var recovered = (await target.activeLocationRecall())!;
      expect(recovered.toRow(), active.toRow());
      expect(recovered.replay().map.reflected, active.replay().map.reflected);
      expect(recovered.replay().map.placements, active.replay().map.placements);
      expect(recovered.replay().answers, [first.anchor]);
      expect(recovered.replay().current, active.replay().current);
      while (recovered.completedMs == null) {
        final run = recovered.replay();
        final next = switch (run.phase) {
          LocationRecallPhase.study => LocationRecallRun.hideAction,
          LocationRecallPhase.delay => LocationRecallRun.beginAction,
          LocationRecallPhase.review => LocationRecallRun.advanceAction,
          LocationRecallPhase.locate =>
            run.allPlaced
                ? LocationRecallRun.gradeAction
                : LocationRecallRun.choose(
                    run.map.placements[run.answers.length].anchor,
                  ),
        };
        recovered = await target.saveLocationRecall(
          recovered,
          next,
          activeMs: recovered.activeMs + 10,
        );
      }
      final history = (await target.completedHistory(
        game: GameDefinition.locationRecall,
      )).entries.single;
      expect(history.score, 100);
      expect(history.activeMs, recovered.activeMs);
    },
  );
}
