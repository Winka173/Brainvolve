import 'package:cognivia/core/storage/game_history.dart';
import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/core/storage/progress_backup.dart';
import 'package:cognivia/games/framework/game_definition.dart';
import 'package:cognivia/games/speed/rapid_sorting_rules.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'v18 restores self-paced sorting and keeps it out of timed history',
    () async {
      final source = MemorySqlStore(NativeDatabase.memory());
      final target = MemorySqlStore(NativeDatabase.memory());
      addTearDown(source.close);
      addTearDown(target.close);
      var session = await source.startRapidSorting(
        seed: 61,
        tier: RapidSortingTier.advanced,
        mode: TimedChoiceMode.untimed,
      );
      var clock = 0;
      Future<void> send(MemorySqlStore store, String action, int gap) async {
        clock += gap;
        session = await store.saveRapidSorting(
          session,
          action,
          activeMs: clock,
        );
      }

      String answer({required bool right}) {
        final item = session.replay().problem;
        return RapidSortingRun.answerAction(
          right ? item.answerIndex : (item.answerIndex + 1) % item.optionCount,
        );
      }

      await send(source, RapidSortingRun.showAction, 40);
      await send(source, answer(right: true), 9000);
      await send(source, answer(right: false), 800);
      final archive = ProgressBackup.decode(
        (await source.exportProgress()).encode(),
      );
      await target.restoreProgress(archive, RestoreMode.merge);
      session = (await target.activeRapidSorting())!;
      expect(archive.version, 18);
      expect(archive.rapidSortingSessions!.single.toRow(), session.toRow());
      expect(session.replay().responses.map((item) => item.responseMs), [
        9000,
        800,
      ]);
      while (!session.replay().complete) {
        final run = session.replay();
        if (run.reviewing) {
          await send(target, RapidSortingRun.advanceAction, 20);
        } else if (!run.showing) {
          await send(target, RapidSortingRun.showAction, 20);
        } else {
          await send(target, answer(right: true), 600);
        }
      }
      final run = session.replay();
      expect(run.wrong, 1);
      expect(run.timeouts, 0);
      final history = (await target.completedHistory(
        game: GameDefinition.rapidSorting,
      )).entries.single;
      expect(history.score, run.points);
      expect(history.timing, HistoryTiming.selfPaced);
    },
  );
}
