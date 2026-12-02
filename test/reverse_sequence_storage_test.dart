import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/core/storage/progress_backup.dart';
import 'package:cognivia/games/framework/cue_recall_run.dart';
import 'package:cognivia/games/framework/game_definition.dart';
import 'package:cognivia/games/memory/reverse_sequence_rules.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'v18 retains the cue index and exact reverse output after restoration',
    () async {
      final source = MemorySqlStore(NativeDatabase.memory());
      final target = MemorySqlStore(NativeDatabase.memory());
      addTearDown(source.close);
      addTearDown(target.close);
      final initial = await source.startReverseSequence(
        seed: 71,
        tier: ReverseSequenceTier.standard,
      );
      final saved = await source.saveReverseSequence(
        initial,
        CueRecallRun.nextCue,
        activeMs: 1230,
      );
      final archive = ProgressBackup.decode(
        (await source.exportProgress()).encode(),
      );
      expect(archive.version, 18);
      await target.restoreProgress(archive, RestoreMode.merge);
      var checkpoint = (await target.activeReverseSequence())!;
      expect(checkpoint.toRow(), saved.toRow());
      expect(checkpoint.replay().cueIndex, 1);
      while (checkpoint.completedMs == null) {
        final run = checkpoint.replay();
        final count = run.answer.length;
        final action = switch (run.phase) {
          CueRecallPhase.show => CueRecallRun.nextCue,
          CueRecallPhase.review => CueRecallRun.advanceAction,
          CueRecallPhase.recall when count == run.puzzle.cues.length =>
            CueRecallRun.submitAction,
          CueRecallPhase.recall =>
            run.puzzle.pad
                .indexOf(run.puzzle.cues.reversed.elementAt(count))
                .toString(),
        };
        checkpoint = await target.saveReverseSequence(
          checkpoint,
          action,
          activeMs: checkpoint.activeMs + 11,
        );
      }
      expect(await target.activeReverseSequence(), isNull);
      expect(
        (await target.latestReverseSequence())!.toRow(),
        checkpoint.toRow(),
      );
      final entry = (await target.completedHistory(
        game: GameDefinition.reverseSequence,
      )).entries.single;
      expect(entry.score, 100);
      expect(entry.activeMs, checkpoint.activeMs);
    },
  );
}
