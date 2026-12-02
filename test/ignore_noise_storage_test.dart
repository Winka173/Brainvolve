import 'package:cognivia/core/storage/game_history.dart';
import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/core/storage/progress_backup.dart';
import 'package:cognivia/games/attention/ignore_noise_rules.dart';
import 'package:cognivia/games/framework/game_definition.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'v18 restores a live cue and turns an exact-deadline input into a timeout',
    () async {
      final source = MemorySqlStore(NativeDatabase.memory());
      final target = MemorySqlStore(NativeDatabase.memory());
      addTearDown(source.close);
      addTearDown(target.close);
      var session = await source.startIgnoreNoise(
        seed: 61,
        tier: IgnoreNoiseTier.starter,
        mode: IgnoreNoiseMode.timed,
      );
      session = await source.saveIgnoreNoise(
        session,
        IgnoreNoiseRun.showAction,
        activeMs: 500,
      );
      final cue = session.replay().cue;
      session = await source.saveIgnoreNoiseTime(session, 1700);
      final backup = ProgressBackup.decode(
        (await source.exportProgress()).encode(),
      );
      await target.restoreProgress(backup, RestoreMode.merge);
      session = (await target.activeIgnoreNoise())!;
      final recovered = session.replay();
      expect(backup.version, 18);
      expect(recovered.cue.arrows, cue.arrows);
      expect(recovered.remainingMs, 3200);
      session = await target.saveIgnoreNoise(
        session,
        cue.target.action,
        activeMs: 4900,
      );
      expect(session.replay().timedOut, isTrue);
      expect(session.replay().selected, isNull);
      for (var round = 1; round < recovered.roundCount; round++) {
        session = await target.saveIgnoreNoise(
          session,
          IgnoreNoiseRun.advanceAction,
          activeMs: session.activeMs,
        );
        session = await target.saveIgnoreNoise(
          session,
          IgnoreNoiseRun.showAction,
          activeMs: session.activeMs + 50,
        );
        session = await target.saveIgnoreNoise(
          session,
          session.replay().cue.target.action,
          activeMs: session.activeMs + 200,
        );
      }
      final history = (await target.completedHistory(
        game: GameDefinition.ignoreNoise,
      )).entries.single;
      expect(history.timing, HistoryTiming.timed);
      expect(history.score, 88);
      expect(history.activeMs, session.activeMs);
    },
  );
}
