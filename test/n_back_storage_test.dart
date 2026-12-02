import 'package:cognivia/core/storage/game_history.dart';
import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/core/storage/progress_backup.dart';
import 'package:cognivia/games/framework/game_definition.dart';
import 'package:cognivia/games/memory/n_back_rules.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'v18 recovers the partial dual-channel cue exactly and verifies the balanced result',
    () async {
      final source = MemorySqlStore(NativeDatabase.memory());
      addTearDown(source.close);
      var active = await source.startNBack(seed: 61, tier: NBackTier.advanced);
      for (var cue = 0; cue < 3; cue++) {
        active = await source.saveNBack(
          active,
          NBackRun.timeoutAction,
          activeMs: active.activeMs + 3900,
        );
      }
      active = await source.saveNBack(
        active,
        _answer(active.replay(), NBackChannel.shape),
        activeMs: active.activeMs + 120,
      );
      final archive = ProgressBackup.decode(
        (await source.exportProgress()).encode(),
      );
      expect(archive.version, 18);
      expect(archive.nBackSessions!.single.toRow(), active.toRow());
      final target = MemorySqlStore(NativeDatabase.memory());
      addTearDown(target.close);
      await target.restoreProgress(archive, RestoreMode.merge);
      var recovered = (await target.activeNBack())!;
      expect(recovered.toRow(), active.toRow());
      final first = recovered.replay();
      expect(first.index, 3);
      expect(first.cue, active.replay().cue);
      expect(first.answer(NBackChannel.shape), isNotNull);
      expect(first.answer(NBackChannel.position), isNull);
      while (recovered.completedMs == null) {
        final run = recovered.replay();
        final next = run.deck.channels
            .where((channel) => run.answer(channel) == null)
            .firstOrNull;
        recovered = await target.saveNBack(
          recovered,
          next == null ? NBackRun.timeoutAction : _answer(run, next),
          activeMs: recovered.activeMs + 100,
        );
      }
      final history = (await target.completedHistory(
        game: GameDefinition.nBack,
      )).entries.single;
      expect(history.score, 100);
      expect(history.activeMs, recovered.activeMs);
      expect(history.timing, HistoryTiming.timed);
    },
  );
}

String _answer(NBackRun run, NBackChannel channel) =>
    NBackRun.respond(channel, run.deck.matches(run.index, channel));
