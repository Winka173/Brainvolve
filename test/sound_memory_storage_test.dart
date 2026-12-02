import 'package:cognivia/core/storage/game_history.dart';
import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/core/storage/progress_backup.dart';
import 'package:cognivia/features/insights/personal_records.dart';
import 'package:cognivia/games/framework/cue_recall_run.dart';
import 'package:cognivia/games/framework/game_definition.dart';
import 'package:cognivia/games/memory/sound_memory_rules.dart';
import 'package:cognivia/games/memory/sound_memory_session.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'the audible cue transfers and visual and audible history stay distinct',
    () async {
      final source = MemorySqlStore(NativeDatabase.memory());
      final target = MemorySqlStore(NativeDatabase.memory());
      addTearDown(source.close);
      addTearDown(target.close);
      final initial = await source.startSoundMemory(
        seed: 99,
        tier: SoundMemoryTier.advanced,
        mode: SoundMemoryMode.audio,
      );
      final checkpoint = await source.saveSoundMemory(
        initial,
        CueRecallRun.nextCue,
        activeMs: 770,
      );
      final archive = ProgressBackup.decode(
        (await source.exportProgress()).encode(),
      );
      expect(archive.version, 18);
      await target.restoreProgress(archive, RestoreMode.merge);
      final current = (await target.activeSoundMemory())!;
      expect(current.toRow(), checkpoint.toRow());
      expect(current.mode, SoundMemoryMode.audio);
      expect(current.replay().currentCue, checkpoint.replay().currentCue);
      expect(current.replay().cueIndex, 1);
      final audible = await _complete(target, current);
      final visual = await _complete(
        target,
        await target.startSoundMemory(
          seed: 99,
          tier: SoundMemoryTier.advanced,
          mode: SoundMemoryMode.visual,
        ),
      );
      expect(audible.replay().points, 100);
      expect(visual.replay().points, 100);
      final entries = (await target.completedHistory(
        game: GameDefinition.soundMemory,
      )).entries;
      expect(
        entries.map((entry) => entry.variant),
        unorderedEquals([
          HistoryVariant.soundCues,
          HistoryVariant.visualPitchCues,
        ]),
      );
      expect(
        await personalRecords(target, GameDefinition.soundMemory),
        hasLength(2),
      );
    },
  );
}

Future<SoundMemorySession> _complete(
  MemorySqlStore store,
  SoundMemorySession checkpoint,
) async {
  var session = checkpoint;
  while (session.completedMs == null) {
    final run = session.replay();
    final count = run.answer.length;
    final action = switch (run.phase) {
      CueRecallPhase.show => CueRecallRun.nextCue,
      CueRecallPhase.review => CueRecallRun.advanceAction,
      CueRecallPhase.recall when count == run.puzzle.cues.length =>
        CueRecallRun.submitAction,
      CueRecallPhase.recall =>
        run.puzzle.pad.indexOf(run.puzzle.cues[count]).toString(),
    };
    session = await store.saveSoundMemory(
      session,
      action,
      activeMs: session.activeMs + 40,
    );
  }
  return session;
}
