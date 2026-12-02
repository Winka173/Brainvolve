import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/core/storage/progress_backup.dart';
import 'package:cognivia/games/framework/game_definition.dart';
import 'package:cognivia/games/memory/object_recall_rules.dart';
import 'package:cognivia/games/memory/object_recall_session.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'a partial recognition round transfers and completes at the same score',
    () async {
      final source = MemorySqlStore(NativeDatabase.memory());
      final reopened = MemorySqlStore(NativeDatabase.memory());
      addTearDown(source.close);
      addTearDown(reopened.close);
      var checkpoint = await source.startObjectRecall(
        seed: 91,
        tier: ObjectRecallTier.starter,
      );
      checkpoint = await source.saveObjectRecall(
        checkpoint,
        ObjectRecallRun.hideAction,
        activeMs: 40,
      );
      checkpoint = await source.saveObjectRecall(
        checkpoint,
        ObjectRecallRun.revealAction,
        activeMs: 1040,
      );
      final run = checkpoint.replay();
      final available = run.puzzle.options.indexWhere(run.puzzle.contains);
      final selected = await source.saveObjectRecall(
        checkpoint,
        available.toRadixString(16),
        activeMs: 1080,
      );

      final archive = ProgressBackup.decode(
        (await source.exportProgress()).encode(),
      );
      expect(archive.version, 18);
      await reopened.restoreProgress(archive, RestoreMode.merge);
      await reopened.restoreProgress(archive, RestoreMode.merge);
      var resume = (await reopened.activeObjectRecall())!;
      expect(resume.toRow(), selected.toRow());
      expect(resume.replay().selected, {available});
      while (resume.completedMs == null) {
        final run = resume.replay();
        final action = switch (run.phase) {
          ObjectRecallPhase.study => ObjectRecallRun.hideAction,
          ObjectRecallPhase.delay => ObjectRecallRun.revealAction,
          ObjectRecallPhase.review => ObjectRecallRun.advanceAction,
          ObjectRecallPhase.recognition
              when run.selected.length == run.puzzle.targets.length =>
            ObjectRecallRun.submitAction,
          ObjectRecallPhase.recognition =>
            run.puzzle.options.indexed
                .firstWhere(
                  (option) =>
                      run.puzzle.contains(option.$2) &&
                      !run.selected.contains(option.$1),
                )
                .$1
                .toRadixString(16),
        };
        resume = await reopened.saveObjectRecall(
          resume,
          action,
          activeMs: resume.activeMs + 20,
        );
      }
      expect(await reopened.activeObjectRecall(), isNull);
      expect((await reopened.latestObjectRecall())!.toRow(), resume.toRow());
      final history = (await reopened.completedHistory(
        game: GameDefinition.objectRecall,
      )).entries;
      expect(history.single.score, 100);
      expect(history.single.activeMs, resume.activeMs);
      expect(
        () => ObjectRecallSession.decode({
          ...resume.toRow(),
          'actions': 'h',
          'revision': 1,
        }),
        throwsFormatException,
      );
    },
  );
}
