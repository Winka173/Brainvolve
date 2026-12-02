import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/core/storage/progress_backup.dart';
import 'package:cognivia/games/framework/game_definition.dart';
import 'package:cognivia/games/language/word_builder_rules.dart';
import 'package:cognivia/games/memory/face_name_rules.dart';
import 'package:cognivia/games/memory/face_name_session.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'v18 preserves Vietnamese associations and already assigned names',
    () async {
      final source = MemorySqlStore(NativeDatabase.memory());
      final target = MemorySqlStore(NativeDatabase.memory());
      addTearDown(source.close);
      addTearDown(target.close);
      var active = await source.startFaceName(
        seed: 84,
        tier: FaceNameTier.standard,
        language: WordLanguage.vietnamese,
      );
      active = await source.saveFaceName(
        active,
        FaceNameRun.hideAction,
        activeMs: 40,
      );
      active = await source.saveFaceName(
        active,
        FaceNameRun.revealAction,
        activeMs: 2040,
      );
      final run = active.replay();
      final first = run.current.name;
      final slot = run.puzzle.options.indexOf(first);
      active = await source.saveFaceName(active, '$slot', activeMs: 2200);
      final transfer = ProgressBackup.decode(
        (await source.exportProgress()).encode(),
      );
      expect(transfer.version, 18);
      await target.restoreProgress(transfer, RestoreMode.merge);
      var restored = (await target.activeFaceName())!;
      expect(restored.toRow(), active.toRow());
      expect(restored.language, WordLanguage.vietnamese);
      expect(restored.replay().answers, [first]);
      expect(restored.replay().canApply('$slot'), isFalse);
      expect(
        () =>
            FaceNameSession.decode({...restored.toRow(), 'language': 'other'}),
        throwsFormatException,
      );
      while (restored.completedMs == null) {
        final run = restored.replay();
        final action = switch (run.phase) {
          FaceNamePhase.study => FaceNameRun.hideAction,
          FaceNamePhase.delay => FaceNameRun.revealAction,
          FaceNamePhase.review => FaceNameRun.advanceAction,
          FaceNamePhase.matching when run.hasAll => FaceNameRun.submitAction,
          FaceNamePhase.matching =>
            run.puzzle.options.indexOf(run.current.name).toString(),
        };
        restored = await target.saveFaceName(
          restored,
          action,
          activeMs: restored.activeMs + 14,
        );
      }
      expect(await target.activeFaceName(), isNull);
      expect((await target.latestFaceName())!.toRow(), restored.toRow());
      final entry = (await target.completedHistory(
        game: GameDefinition.faceName,
      )).entries.single;
      expect(entry.score, 100);
      expect(entry.activeMs, restored.activeMs);
    },
  );
}
