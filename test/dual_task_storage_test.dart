import 'dart:io';

import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/core/storage/progress_backup.dart';
import 'package:cognivia/games/multitasking/dual_task_rules.dart';
import 'package:cognivia/games/multitasking/dual_task_session.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

DualResult _correct(DualCue cue) => (
  spatial: DualAttempt(cue.target == cue.signal ? 1 : 0, latencyMs: 245),
  number: DualAttempt(cue.number.isOdd ? 1 : 0, latencyMs: 671),
);

void main() {
  test(
    'checkpoint and result recover both channel metrics from SQLite',
    () async {
      final directory = await Directory.systemTemp.createTemp('cognivia-dual-');
      final file = File.fromUri(directory.uri.resolve('play.sqlite'));
      var store = MemorySqlStore(NativeDatabase(file));
      addTearDown(() async {
        await store.close();
        await file.delete();
        await directory.delete();
      });
      final initial = await store.startDual(
        seed: 79,
        tier: DualTier.standard,
        timed: true,
      );
      final round = _correct(initial.replay().cue);
      final first = await store.saveDual(initial, round);
      expect((await store.saveDual(initial, round)).revision, 1);
      await expectLater(
        store.saveDual(initial, (
          spatial: const DualAttempt(null),
          number: round.number,
        )),
        throwsA(isA<DualSessionConflict>()),
      );
      await store.close();
      store = MemorySqlStore(NativeDatabase(file));
      var restored = (await store.activeDual())!;
      expect(restored.replay().cue, first.replay().cue);
      expect(restored.rounds.single, round);
      while (restored.completedMs == null) {
        restored = await store.saveDual(
          restored,
          _correct(restored.replay().cue),
        );
      }
      await store.close();
      store = MemorySqlStore(NativeDatabase(file));
      expect(await store.activeDual(), isNull);
      final result = (await store.latestDualResult())!.replay();
      expect(result.points, 100);
      expect(result.stats(DualChannel.spatial), (
        correct: 10,
        missed: 0,
        medianMs: 245,
      ));
      expect(result.stats(DualChannel.number), (
        correct: 10,
        missed: 0,
        medianMs: 671,
      ));
    },
  );

  test(
    'v4 imports dual choices, validates timing and preserves the older scope',
    () async {
      final original = MemorySqlStore(NativeDatabase.memory());
      final restored = MemorySqlStore(NativeDatabase.memory());
      addTearDown(original.close);
      addTearDown(restored.close);
      final initial = await original.startDual(
        seed: 79,
        tier: DualTier.starter,
        timed: true,
      );
      final saved = await original.saveDual(
        initial,
        _correct(initial.replay().cue),
      );
      final backup = ProgressBackup.decode(
        (await original.exportProgress()).encode(),
      );
      expect(backup.coveredGames, contains(DualRun.gameId));
      await restored.restoreProgress(backup, RestoreMode.replace);
      await restored.restoreProgress(
        ProgressBackup(const [], patternSessions: const []),
        RestoreMode.replace,
      );
      expect((await restored.activeDual())?.toRow(), saved.toRow());
      expect(
        () => DualSession.decode({
          ...saved.toRow(),
          'rounds': [
            [1, 5200, 0, 30],
          ],
        }),
        throwsFormatException,
      );
      expect(
        () => DualSession.decode({
          ...saved.toRow(),
          'rounds': [
            [null, 50, 0, 30],
          ],
        }),
        throwsFormatException,
      );
      expect(
        () => DualSession.decode({...saved.toRow(), 'timed': false}),
        throwsFormatException,
      );
    },
  );
}
