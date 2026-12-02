import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/core/storage/progress_backup.dart';
import 'package:cognivia/games/framework/game_definition.dart';
import 'package:cognivia/games/memory/hidden_objects_rules.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'partial placements and the exact completed result survive v18 transfer',
    () async {
      final source = MemorySqlStore(NativeDatabase.memory());
      final target = MemorySqlStore(NativeDatabase.memory());
      addTearDown(source.close);
      addTearDown(target.close);
      final started = await source.startHiddenObjects(
        seed: 61,
        tier: HiddenObjectsTier.advanced,
      );
      final hidden = await source.saveHiddenObjects(
        started,
        HiddenObjectsRun.hideAction,
        activeMs: 200,
      );
      final shown = await source.saveHiddenObjects(
        hidden,
        HiddenObjectsRun.revealAction,
        activeMs: 3200,
      );
      final firstCell = shown.replay().current.cell;
      final picked = await source.saveHiddenObjects(
        shown,
        firstCell.toRadixString(36),
        activeMs: 3220,
      );
      final decoded = ProgressBackup.decode(
        (await source.exportProgress()).encode(),
      );
      expect(decoded.version, 18);
      await target.restoreProgress(decoded, RestoreMode.merge);
      var session = (await target.activeHiddenObjects())!;
      expect(session.toRow(), picked.toRow());
      expect(session.replay().selected, [firstCell]);
      expect(
        session.replay().current.object.id,
        picked.replay().current.object.id,
      );
      while (session.completedMs == null) {
        final run = session.replay();
        final action = switch (run.phase) {
          HiddenObjectsPhase.study => HiddenObjectsRun.hideAction,
          HiddenObjectsPhase.delay => HiddenObjectsRun.revealAction,
          HiddenObjectsPhase.review => HiddenObjectsRun.advanceAction,
          HiddenObjectsPhase.recall when run.answeredAll =>
            HiddenObjectsRun.gradeAction,
          HiddenObjectsPhase.recall => run.current.cell.toRadixString(36),
        };
        session = await target.saveHiddenObjects(
          session,
          action,
          activeMs: session.activeMs + 16,
        );
      }
      expect(await target.activeHiddenObjects(), isNull);
      final completed = (await target.latestHiddenObjects())!;
      expect(completed.toRow(), session.toRow());
      final history = (await target.completedHistory(
        game: GameDefinition.hiddenObjects,
      )).entries.single;
      expect(history.score, 100);
      expect(history.activeMs, session.activeMs);
    },
  );
}
