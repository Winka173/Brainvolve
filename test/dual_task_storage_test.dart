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
    'portable backup preserves activity and independent metrics for both modes',
    () async {
      final source = MemorySqlStore(NativeDatabase.memory());
      final target = MemorySqlStore(NativeDatabase.memory());
      addTearDown(source.close);
      addTearDown(target.close);
      for (final timed in [true, false]) {
        final started = await source.startDual(
          seed: 79,
          tier: DualTier.starter,
          timed: timed,
          measureActiveTime: true,
        );
        var session = await source.saveDualActiveTime(started, 650);
        while (session.completedMs == null) {
          final correct = _correct(session.replay().cue);
          final result = timed
              ? correct
              : (
                  spatial: DualAttempt(correct.spatial.choice),
                  number: DualAttempt(correct.number.choice),
                );
          session = await source.saveDual(
            session,
            result,
            activeMs: session.activeMs! + 700,
          );
        }
      }
      final archive = ProgressBackup.decode(
        (await source.exportProgress()).encode(),
      );
      expect(archive.version, ProgressBackup.latestVersion);
      final previousFormat = ProgressBackup(
        const [],
        dualSessions: archive.dualSessions,
      );
      expect(previousFormat.version, 17);
      expect(
        ProgressBackup.decode(previousFormat.encode()).dualSessions,
        hasLength(2),
      );
      await target.restoreProgress(archive, RestoreMode.merge);
      expect(
        (await target.restoreProgress(archive, RestoreMode.merge)).updated,
        0,
      );
      final restored = (await target.exportProgress()).dualSessions!;
      expect(restored.length, 2);
      for (final session in restored) {
        expect(session.activeMs, 6250);
        final replay = session.replay();
        expect(replay.points, 100);
        expect(
          replay.stats(DualChannel.spatial).medianMs,
          session.timed ? 245 : null,
        );
        expect(
          replay.stats(DualChannel.number).medianMs,
          session.timed ? 671 : null,
        );
      }
    },
  );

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
